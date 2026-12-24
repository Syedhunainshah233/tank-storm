class_name EnemyBase
extends Node2D
## DUSHMAN KA BASE: BaseData.BASES mein se ek. Kai imaratein, un par hathyar aur soldiers.
## Har imarat ka apna HP hai, nishan parte hain, aakhir mein tukre tukre ho kar girti hai.
## 75% tabah ho jaye to poora base phat jata hai.

signal died
signal hurt(amount: float)
signal reward(coins: int, pos: Vector2)

class Mod:
	var node: Node2D
	var art: Sprite2D
	var hp := 1.0
	var max_hp := 1.0
	var alive := true
	var box := Rect2()               # world size mein, node ke hisab se
	var spots := []
	var stage := 0
	var weapons: Array[BaseWeapon] = []
	var smoke: CPUParticles2D
	var fire: CPUParticles2D
	var fall := 0.0
	var foot := Vector2(-40, 40)     # neeche se kahan se kahan tak
	var seen := -1
	var rest := Vector2.ZERO
	var stone: Node2D                # buniyad: gadha ban jaye to imarat hawa mein nahi, isi par khari dikhti hai

var number := 0
var data := {}
var terrain: Terrain
var main: Node2D
var alive := true
var hp := 1.0
var max_hp := 1.0
var speed := 0.0                     # main.gd tank ki tarah parhta hai
var strength := 1.0
var stun := 0                        # EMP ya barf: kitni bari kamzor
var burning := 0
var error := 90.0                    # golon ki ghalti (pixel), har bari kam
var mods: Array[Mod] = []
var men: Array[Soldier] = []
var _turn := 0
var _total := 0.0
var _hits := 0.0
var _siren: AudioStreamPlayer
var _siren_db := -60.0


func setup(which: int, t: Terrain, x: float, lv: int, m: Node2D) -> void:
	number = which % BaseData.BASES.size()
	data = BaseData.BASES[number]
	terrain = t
	main = m
	position = Vector2(x, 0)
	strength = minf(0.75 + lv * 0.022, 1.3)
	var unit := 40.0 * minf(1.0 + lv * 0.05, 2.6)
	var tex: Texture2D = load("res://assets/bases/base_%02d.png" % (number + 1))
	for d: Dictionary in data.mods:
		_add_mod(d, tex, unit)
	max_hp = maxf(roundf(_total * 0.75), 1.0)
	_total = max_hp / 0.75
	hp = max_hp
	_siren = Sfx.looped("siren", self)


func _add_mod(d: Dictionary, tex: Texture2D, unit: float) -> void:
	var m := Mod.new()
	m.node = Node2D.new()
	m.foot = Vector2(d.foot[0], d.foot[1])
	var r := terrain.rest(position.x + d.x, m.foot.x, m.foot.y, 0.18, 0.6)
	m.node.position = Vector2(d.x, r.x + 1.0)
	m.node.rotation = r.y
	add_child(m.node)
	m.stone = Node2D.new()
	m.node.add_child(m.stone)
	m.stone.draw.connect(_draw_stone.bind(m))
	m.art = Sprite2D.new()
	m.art.texture = tex
	m.art.centered = false
	m.art.region_enabled = true
	m.art.region_rect = Rect2(d.art[0], d.art[1], d.art[2], d.art[3])
	m.art.offset = Vector2(d.art[4], d.art[5])
	m.art.scale = Vector2.ONE * 0.5
	m.node.add_child(m.art)
	m.box = Rect2(d.art[4] * 0.5, d.art[5] * 0.5, d.art[2] * 0.5, d.art[3] * 0.5)
	m.max_hp = d.hp * unit
	m.hp = m.max_hp
	_total += m.max_hp
	for g: Array in d.guns:
		var w := BaseWeapon.new()
		w.setup(g[0])
		w.position = Vector2(g[1], g[2])
		m.node.add_child(w)
		m.weapons.append(w)
		var top := w.position.y - 26.0
		m.box = m.box.merge(Rect2(w.position.x - 34, top, 68, 26))
	var guns := ["g_rifle", "g_rifle", "g_smg", "g_lmg", "g_sniper", "g_rpg"]
	for p: Array in d.men:
		var s := Soldier.new()
		var weapon: String = guns[(men.size() * 5 + number) % 6]
		s.setup(data.men, weapon)
		s.position = Vector2(p[0], p[1])
		s.terrain = terrain
		s.prone = weapon == "g_sniper" and p[0] - 34.0 > m.box.position.x and p[0] + 34.0 < m.box.end.x      # chhat par jagah ho to lait kar
		m.node.add_child(s)
		s.set_meta("mod", mods.size())
		s.set_meta("ground", p[1] > -6)          # zameen par khara hai (chhat par nahi)
		men.append(s)
	mods.append(m)


## Beech ke sab se qareeb wali khari imarat (camera, fasla aur nishana isi par)
func center() -> Vector2:
	var x := position.x
	var best := INF
	for m in mods:
		if m.alive:
			var mx: float = position.x + m.node.position.x + m.box.get_center().x
			if absf(mx - position.x) < best:
				best = absf(mx - position.x)
				x = mx
	return Vector2(x, terrain.height_at(x))


## Baaqi khari imaraton ka baayan aur daayan kinara
func edges() -> Vector2:
	var a := INF
	var b := -INF
	for m in mods:
		if m.alive:
			a = minf(a, position.x + m.node.position.x + m.foot.x)
			b = maxf(b, position.x + m.node.position.x + m.foot.y)
	return Vector2(a, b) if a < INF else Vector2(position.x, position.x)


# ------------------------------------------------------------- HAR FRAME
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for m in mods:
		if not m.alive:
			continue
		var x: float = position.x + m.node.position.x
		if m.seen != terrain.version:
			m.seen = terrain.version
			m.rest = terrain.rest(x, m.foot.x, m.foot.y, 0.18, 0.6)
		var r := m.rest
		var g := r.x + 1.0
		if m.node.position.y < g - 2.0:          # neeche se zameen nikal gayi: imarat dhansti hai
			m.fall += 900.0 * delta
			m.node.position.y = minf(m.node.position.y + m.fall * delta, g)
			if m.node.position.y >= g and m.fall > 160.0:
				FX.dust(Vector2(x, g), 10, terrain.map.dust)
		else:
			m.fall = 0.0
			m.node.position.y = g
		m.node.rotation = lerpf(m.node.rotation, r.y, 1.0 - exp(-7.0 * delta))
	for s in men:                                  # zameen wale soldier: paon zameen par, imarat jhuke to bhi
		if s.alive and s.get_meta("ground"):
			var at := s.global_position.x
			var slope := (terrain.height_at(at + 8.0) - terrain.height_at(at - 8.0)) / 16.0
			s.global_position.y = terrain.height_at(at) + 1.0
			s.rotation = (atan(slope) if s.prone else 0.0) - s.get_parent().rotation
			s.tilt = clampf(slope, -1.0, 1.0) * s.facing
	if _siren:
		var want := -17.0 if alive and main.siren_on else -60.0
		_siren_db = lerpf(_siren_db, want, 1.0 - exp(-3.0 * delta))
		Sfx.tune(_siren, _siren_db, 1.0, center())


## Buniyad: pathar ki deewar imarat ke neeche. Seedhi zameen par mitti ke peeche chhupi rehti hai
func _draw_stone(m: Mod) -> void:
	var a := m.foot.x - 1.0
	var w := m.foot.y - m.foot.x + 2.0
	m.stone.draw_rect(Rect2(a, -3, w, 74), Color("3a3833"))
	for row in 5:
		var y := -1.0 + row * 14.0
		var x := a + 2.0
		var k := row
		while x < a + w - 4.0:
			var long := minf(18.0 + (k * 7) % 11, a + w - 2.0 - x)
			m.stone.draw_rect(Rect2(x, y, long, 12), Color("6d6a62").darkened(0.06 * ((k * 5) % 4) + row * 0.07))
			x += long + 2.0
			k += 1


# ------------------------------------------------------------- NUQSAAN
func hit_test(p: Vector2) -> bool:
	return _mod_at(p) != null


func hit_zone(p: Vector2) -> String:
	return "base" if _mod_at(p) else ""


func _mod_at(p: Vector2) -> Mod:
	for m in mods:
		if m.alive and m.box.grow_individual(-3.0, -5.0, -3.0, 0.0).has_point(m.node.to_local(p)):
			return m
	return null


## Dhamaka: qareeb ki sab imaraton par asar. Wapas: kul nuqsaan
func blast(pos: Vector2, damage: float, radius: float, spec: Dictionary) -> float:
	if not alive:
		return 0.0
	var dealt := 0.0
	var direct := _mod_at(pos)
	for m in mods:
		if not m.alive:
			continue
		var l := m.node.to_local(pos)
		var near := Vector2(clampf(l.x, m.box.position.x, m.box.end.x), clampf(l.y, m.box.position.y, m.box.end.y))
		var k := 1.0 if m == direct else 0.8 * clampf(1.0 - l.distance_to(near) / radius, 0.0, 1.0)
		if k * damage < 1.0:
			continue
		var real := minf(k * damage, m.hp)
		m.hp -= real
		dealt += real
		_scar(m, near, pos)
		if m.hp <= 0.5:
			_collapse(m, pos)
	for s in men:
		if s.alive:
			var d := s.global_position.distance_to(pos)
			if d < radius * 0.95:
				s.die(pos)
				reward.emit(5, s.global_position)
			elif d < radius * 3.0:
				s.scare(1.6)
	_forget_dead()
	match String(spec.get("fx", "fire")):
		"ice", "emp":
			stun = maxi(stun, 1)
		"napalm":
			burning = 3
	_sum(dealt)
	return dealt


## Mare hue soldiers list se nikalna (warna mit jane ke baad error aata hai)
func _forget_dead() -> void:
	men.assign(men.filter(func(s: Soldier) -> bool: return s.alive))


func _sum(dealt: float) -> void:
	var left := 0.0
	for m in mods:
		left += m.hp if m.alive else 0.0
	hp = clampf(left - _total * 0.25, 0.0, max_hp)
	hurt.emit(dealt)
	if hp <= 0.0 and alive:
		_fall_apart()


## Nishan: pehle jala hua, phir darar, surakh aur aag
func _scar(m: Mod, near: Vector2, pos: Vector2) -> void:
	if m.art.material == null:
		m.art.material = TankDamage.new_material()
	var p := near * 2.0
	var size := m.art.region_rect.size
	var left := m.hp / m.max_hp
	var kinds := ["scorch_big"]
	if left < 0.75: kinds.append("crack")
	if left < 0.6: kinds.append("hole_big")
	if left < 0.35: kinds.append_array(["hole_big", "peel"])
	for k: String in kinds:
		var pic: Vector4 = (TankDamage.PICS[k] as Array).pick_random()
		var at := p + Vector2(randf_range(-0.16, 0.16) * size.x, randf_range(-0.16, 0.16) * size.y)
		at = at.clamp(m.art.offset + size * 0.12, m.art.offset + size * 0.88)
		TankDamage.paint(m.art, m.spots, pic, Vector4(at.x, at.y, randf_range(-0.6, 0.6), randf_range(0.55, 0.9)))
	(m.art.material as ShaderMaterial).set_shader_parameter("burnt", (1.0 - left) * 0.55)
	if left < 0.6 and m.smoke == null and Game.quality() > 0.5:
		m.smoke = FX.stream("smoke", 16, 1.9, Color(0.1, 0.1, 0.1, 0.65), 16.0, 44.0, Vector2(10, -70), 0.18, 0.75)
		m.smoke.direction = Vector2.UP
		m.smoke.position = near
		m.node.add_child(m.smoke)
	if left < 0.35 and m.fire == null:
		m.fire = FX.stream("flame", 16, 0.8, Color(1.0, 0.52, 0.14, 0.85), 14.0, 46.0, Vector2(0, -100), 0.16, 0.42, true)
		m.fire.direction = Vector2.UP
		m.fire.position = near
		m.node.add_child(m.fire)
	Sfx.play("collapse", pos, -12.0, 1.4)


func _collapse(m: Mod, from: Vector2) -> void:
	if not m.alive:
		return
	m.alive = false
	m.hp = 0.0
	var mid := m.node.to_global(m.box.get_center())
	FX.explosion(mid, clampf(m.box.size.length() / 130.0, 0.7, 1.35), terrain.map.dust, "collapse")
	FX.shatter(m.art, terrain, from + Vector2(0, 40))
	for w in m.weapons:
		w.alive = false
		for s in w.parts():
			FX.fling(s, terrain, Vector2(0, -80), 0.6)
		w.queue_free()
	m.weapons.clear()
	for s in men:
		if s.alive and mods[s.get_meta("mod")] == m:
			var at := s.global_transform
			s.get_parent().remove_child(s)
			add_child(s)
			s.global_transform = at
			s.die(mid + Vector2(randf_range(-30, 30), 40))
			reward.emit(5, s.global_position)
	_forget_dead()
	m.art.visible = false
	m.stone.visible = false
	for p: CPUParticles2D in [m.smoke, m.fire]:
		if p:
			p.emitting = false
	# malba: neeche dhuan uthta rehta hai
	FX.dust(mid + Vector2(0, m.box.size.y * 0.4), 24, terrain.map.dust)
	FX.smolder(Vector2(mid.x, terrain.height_at(mid.x)), 1.5)


## Poora base khatam: ek ke baad ek dhamaka
func _fall_apart() -> void:
	alive = false
	hp = 0.0
	died.emit()
	var left := mods.filter(func(m: Mod) -> bool: return m.alive)
	left.shuffle()
	for m: Mod in left:
		await get_tree().create_timer(randf_range(0.16, 0.34), false).timeout
		if not is_inside_tree():
			return
		_collapse(m, m.node.to_global(m.box.get_center()) + Vector2(randf_range(-40, 40), 60))
	Sfx.play("kill_inferno", center(), -2.0)


## Napalm: har bari aag se thora nuqsaan
func burn_tick() -> float:
	if burning <= 0 or not alive:
		return 0.0
	burning -= 1
	var dealt := 0.0
	for m in mods:
		if m.alive:
			var d := minf(m.max_hp * 0.07, m.hp - 1.0)
			m.hp -= maxf(d, 0.0)
			dealt += maxf(d, 0.0)
	_sum(dealt)
	return dealt


## Goli (apne soldiers ki): sab se qareeb imarat ko thora nuqsaan
func nick(damage: float, p: Vector2) -> void:
	if not alive:
		return
	var best: Mod = null
	var far := INF
	for m in mods:
		if m.alive:
			var d := m.node.to_global(m.box.get_center()).distance_to(p)
			if d < far:
				far = d
				best = m
	if best == null:
		return
	var real := minf(damage, best.hp)
	best.hp -= real
	FX.sparks(p, Vector2.UP, 4, 260.0)
	Sfx.play("bullet", p, -8.0, randf_range(0.9, 1.15))
	if best.hp <= 0.5:
		_collapse(best, p)
	_sum(real)


# ------------------------------------------------------------- BASE KI BARI
func attack(target: Node2D) -> void:
	_turn += 1
	_hits = 0.0
	var weak := stun > 0
	if weak:
		stun -= 1
		for m in mods:
			for w in m.weapons:
				FX.arc(w.global_position + Vector2(-20, -10), w.global_position + Vector2(20, -30), 0.7)
	# 1. soldiers
	var shooters := men.duplicate()
	shooters.shuffle()
	for i in mini(shooters.size(), 5 if not weak else 2):
		_soldier_fire(shooters[i], target, i * 0.22)
	if not shooters.is_empty():
		await main.wait(1.9)
	if not target.alive:
		return
	# 2. bare hathyar, ek ek kar ke
	var guns: Array[BaseWeapon] = []
	for m in mods:
		if m.alive:
			guns.append_array(m.weapons)
	guns.shuffle()
	var most := 1 if weak else mini(2 + _turn / 3, 3)
	for i in mini(guns.size(), most):
		if not target.alive or not alive:
			break
		if is_instance_valid(guns[i]) and guns[i].alive:
			await _weapon_fire(guns[i], target)
	while main.busy():
		await main.tick
	error = maxf(error * 0.8, 26.0)
	if _hits >= 1.0:
		FX.float_text(main.spot_of(target) + Vector2(0, -120), "-%d" % roundi(_hits), Color("ffb35c"), 34)


func _soldier_fire(s: Soldier, target: Node2D, wait: float) -> void:
	var g: Dictionary = Soldier.GUNS[s.gun]
	s.look_at_point(main.spot_of(target) + Vector2(0, -30))
	await main.wait(0.35 + wait)
	if not is_instance_valid(s) or not s.alive or not target.alive:
		return
	if s.gun == "g_sniper":
		await _snipe(s, target)
		return
	if s.gun == "g_rpg":
		s.want_aim = -0.72
		await main.wait(0.4)
		if is_instance_valid(s) and s.alive:
			s.kick()
			Sfx.play("rpg", s.muzzle(), 1.5, randf_range(0.92, 1.1))
			var spec := _shell("rpg", 7.0 * strength, 0.65, "viper")
			main.launch(spec, s.muzzle(), _solve(s.muzzle(), target, 41.0), self)
		return
	if g.shots > 3:
		Sfx.play(g.sound, s.global_position, 1.0, randf_range(0.94, 1.08))
	for i in int(g.shots):
		if not is_instance_valid(s) or not s.alive:
			return
		if g.shots <= 3:
			Sfx.play(g.sound, s.global_position, 2.0, randf_range(0.94, 1.08))
		s.kick()
		bullet(s.muzzle(), target, g.damage * strength)
		await main.wait(g.gap)


## SNIPER: laser se nishana, saans roki, phir ek hi zordar goli
func _snipe(s: Soldier, target: Node2D) -> void:
	var goal: Vector2 = main.spot_of(target) + Vector2(randf_range(-16, 16), -34 if target is Tank else -20)
	var t := 0.0
	while t < 0.9:
		if not is_instance_valid(s) or not s.alive:
			return
		s.look_at_point(goal)
		var shaky := Vector2(sin(t * 9.0), cos(t * 7.0)) * 26.0 * (1.0 - t / 0.9)
		s.laser = goal + shaky
		t += get_process_delta_time()
		await main.tick
	if not is_instance_valid(s) or not s.alive:
		return
	s.laser = Vector2.INF
	if not target.alive:
		return
	s.kick()
	Sfx.play("sniper", s.global_position, 2.0, randf_range(0.95, 1.05))
	FX.dust(s.muzzle() + Vector2(0, 8), 5, terrain.map.dust)
	bullet(s.muzzle(), target, Soldier.GUNS.g_sniper.damage * strength, 0.88)
	await main.wait(0.4)


## Ek goli: lakeer, phir tank par chingari ya zameen par mitti
func bullet(from: Vector2, target: Node2D, damage: float, luck := 0.72) -> void:
	var hit := randf() < luck
	var to: Vector2 = main.spot_of(target) + (Vector2(randf_range(-60, 60), randf_range(-58, -10)) if hit else Vector2(randf_range(-190, 190), 0))
	if not hit:
		to.y = terrain.height_at(to.x)
	FX.tracer(from, to)
	await main.wait(from.distance_to(to) / 4200.0)
	if not is_instance_valid(target) or not is_inside_tree():
		return
	if hit and target.alive:
		var before: float = target.hp
		target.nick(damage, to)
		_hits += before - target.hp
	elif not hit:
		FX.dust(to, 3, terrain.map.dust)


func _shell(kind: String, damage: float, size: float, id: String) -> Dictionary:
	return {"tex": preload("res://assets/fx/shell.png"), "scale": 0.36, "damage": damage, "radius": 72.0 + size * 14.0, "crater": 30.0 + size * 18.0,
		"size": size, "fx": "fire", "id": id, "glow": "ffb45a", "smoke": "d8d2c6", "kind": kind}


## Gola kitni raftaar se nikle ke target par gire (hawa ka hisab bhi)
func _solve(from: Vector2, target: Node2D, angle: float) -> Vector2:
	var goal: Vector2 = main.spot_of(target) + Vector2(randfn(0.0, error), -20)
	var g := Projectile.GRAVITY
	for i in 8:
		var a := deg_to_rad(angle)
		var dx := absf(goal.x - from.x)
		var dy := goal.y - from.y                 # neeche = musbat
		var low := 2.0 * cos(a) * cos(a) * (dx * tan(a) + dy)
		if low > 1.0:
			var v := sqrt(g * dx * dx / low)
			if v < Projectile.MAX_SPEED * 1.15:
				var t := dx / (v * cos(a))
				var drift: float = 0.5 * main.wind * t * t
				var side := signf(goal.x - from.x)
				return Vector2(side * v * cos(a) - drift / t, -v * sin(a))
		angle = lerpf(angle, 45.0, 0.5)
	return Vector2(1000.0 * signf(goal.x - from.x), -1000)


func _weapon_fire(w: BaseWeapon, target: Node2D) -> void:
	var k: Dictionary = BaseWeapon.KINDS[w.kind]
	w.want = k.angle
	await main.wait(0.75)
	if not is_instance_valid(w) or not w.alive:
		return
	match w.kind:
		"hmg":
			Sfx.play("hmg", w.global_position, 0.0)
			for i in int(k.shots) * 2:
				if not is_instance_valid(w) or not w.alive:
					return
				w.recoil()
				bullet(w.muzzle(), target, k.damage * strength / (k.shots * 1.4))
				await main.wait(0.1)
		"tesla":
			for i in 5:
				w.recoil()
				FX.arc(w.muzzle(), w.muzzle() + Vector2.from_angle(randf_range(-2.8, -0.3)) * randf_range(50, 130), 0.25)
				await main.wait(0.09)
			Sfx.play("tesla", w.global_position, 0.0)
			var p: Vector2 = main.spot_of(target) + Vector2(randfn(0.0, error * 0.8), 0)
			p.y = terrain.height_at(p.x)
			main.sky_strike(p, k.damage * strength, self)
		_:
			for i in int(k.shots):
				if not is_instance_valid(w) or not w.alive:
					return
				var v := _solve(w.muzzle(), target, w.elevation)
				w.recoil()
				Sfx.play(k.sound, w.global_position, 0.0, randf_range(0.95, 1.05))
				var spec := _shell(w.kind, k.damage * strength, k.size, k.id)
				if w.kind == "sam":
					var r: Array = UnitArt.AIR["jet_missile"]
					spec.merge({"tex": load("res://assets/air/air.png"), "region": Rect2(r[0], r[1], r[2], r[3]), "scale": 0.32}, true)
				main.launch(spec, w.muzzle(), v, self)
				await main.wait(0.32)
	await main.wait(0.5)
	if is_instance_valid(w):
		w.want = k.angle * 0.3
