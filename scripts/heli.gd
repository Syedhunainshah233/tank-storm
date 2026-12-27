class_name Heli
extends EnemyBase
## DUSHMAN KA HELICOPTER: hawa mein thehra rehta hai, apni bari mein jagah badalta hai, phir gun, pod ke rockets ya missile.
## Har mission ke doosre marhale mein aata hai, aur kabhi kabhi madad ban kar.
## Tabahi 5 tarah ki: 1 hawa mein phatna, 2 gir kar dhamaka, 3 utar jana (2 pilot nikal kar larte hain), 4 dum tootna, 5 pilot parachute se kood jate hain

const ATLAS := preload("res://assets/air/heli.png")
const S := 0.29                          # tasveer -> maidan
const C0 := Vector2(-450, 295)           # wazan ka markaz (tasveer mein, naak = 0)
const BOXES := [Rect2(-692, 188, 684, 198), Rect2(-1046, 262, 366, 118), Rect2(-1036, 158, 132, 160), Rect2(-486, 140, 108, 60)]
const CRASH := {"id": "inferno", "damage": 18.0, "radius": 115.0, "crater": 62.0, "size": 1.7, "fx": "fire"}
const HIGH := 235.0                      # zameen se itna oopar

static var _bag: Array = []              # tabahi ki 5 qismein: sab chal jayein tab dobara
var dir := -1.0                          # munh kis taraf (tasveer ka naak daayein hai)
var vel := Vector2.ZERO
var goal := Vector2.ZERO
var power := 1.0                         # upar ke pankhe 0..1
var tail_power := 1.0
var mode := "wait"                       # wait (screen se bahar), fly, fall, land (naram utarna), still, wreck, gone
var tip := 0.0
var downed := false                      # HP khatam, magar pilot abhi nikle nahi
var guiding := false                     # missile raaste mein hai
var passed := ""                         # aap ka rocket "over" ya "under" guzra
var jammed := false                      # TankLabel yeh teeno dekhta hai
var frozen := false
var burn_turns := 0
var rig := Node2D.new()
var body: Sprite2D
var tail: Sprite2D
var gun: Sprite2D
var disc: Sprite2D
var tdisc: Sprite2D
var tblade: Sprite2D
var blades: Array[Sprite2D] = []
var missiles: Array[Sprite2D] = []
var hurt_level := 0                      # 1 dhuan, 2 aag
var _touch := Callable()                 # zameen lagte hi
var _aim := 0.12
var _aim_want := 0.12
var _jolt := 0.0
var _a := 0.0
var _t := 0.0
var _spots := {}
var _smoke: CPUParticles2D
var _fire: CPUParticles2D
var _wash: Array[CPUParticles2D] = []
var _sound: AudioStreamPlayer
var _last := ""
var _busy_end := false


# ------------------------------------------------------------- BANANA
func join(t: Terrain, m: Node2D, lv: int, x: float, backup := false) -> void:
	terrain = t
	main = m
	data = {"name": "HELICOPTER"}
	z_index = 3
	max_hp = roundf(minf(44.0 + lv * 4.4, 200.0) * (0.75 if backup else 1.0))
	hp = max_hp
	strength = minf(0.75 + lv * 0.022, 1.3)
	error = maxf(110.0 - lv * 2.0, 60.0)
	add_child(rig)
	var at: Dictionary = UnitArt.HELI_AT
	for i in 4:
		blades.append(_part("blade", at.mast))
	disc = _part("disc", at.mast)
	gun = _part("gun", at.gun)
	tail = _part("tail", Vector2.ZERO)
	body = _part("body", Vector2.ZERO)
	for q: Vector2 in at.mis:
		missiles.append(_part("missile", q))
	tdisc = _part("tdisc", at.tail)
	tblade = _part("tblade", at.tail)
	var k := clampf(Game.quality(), 0.35, 1.0)
	_smoke = FX.stream("smoke", int(50 * k), 2.0, Color(0.10, 0.09, 0.09, 0.75), 6.0, 34.0, Vector2(0, -46), 0.16, 0.85)
	_fire = FX.stream("flame", int(30 * k), 0.55, Color(1, 0.62, 0.22, 0.95), 20.0, 70.0, Vector2(0, -90), 0.30, 0.07, true)
	_fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fire.emission_rect_extents = Vector2(26, 5)
	for p: CPUParticles2D in [_smoke, _fire]:
		p.emitting = false
		add_child(p)
	for i in 2:                               # pankhon ki hawa se urti dhool
		var w := FX.stream("smoke", int(36 * k), 0.95, Color(Color(t.map.dust), 0.45), 150.0, 330.0, Vector2(0, -26), 0.10, 0.55)
		w.direction = Vector2(-1.0 if i == 0 else 1.0, -0.12)
		w.spread = 9.0
		w.top_level = true
		w.emitting = false
		add_child(w)
		_wash.append(w)
	_sound = Sfx.looped("heli_loop", self)
	goal = Vector2(x, _sky(x))
	position = goal + Vector2(1500.0, -120.0)
	visible = false
	_pose(0.0)


func _part(n: String, at: Vector2) -> Sprite2D:
	var r: Array = UnitArt.HELI[n]
	var s := Sprite2D.new()
	s.texture = ATLAS
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.offset = Vector2(r[4], r[5])
	s.position = at - C0
	rig.add_child(s)
	return s


## Is jagah par kitni oonchai: aas paas ke sab se oonche teele se oopar
func _sky(x: float) -> float:
	var top := INF
	for i in range(-5, 6):
		top = minf(top, terrain.height_at(x + i * 36.0))
	return top - HIGH


## Daayein se urta hua aata hai
func arrive() -> void:
	goal.y = _sky(goal.x)
	position = goal + Vector2(1180.0, -150.0)
	vel = Vector2(-600.0, 0.0)
	mode = "fly"
	visible = true
	Sfx.play("heli_pass", goal, -5.0, 1.1)


func near() -> bool:
	return position.distance_to(goal) < 60.0 and vel.length() < 90.0


# ------------------------------------------------------------- main.gd ISE BHI BASE KI TARAH PARHTA HAI
func center() -> Vector2:
	return position


func edges() -> Vector2:
	return Vector2(position.x - 135.0, position.x + 165.0)


## Tasveer ki jagah -> maidan
func at_px(q: Vector2) -> Vector2:
	return rig.to_global(q - C0)


func hit_test(p: Vector2) -> bool:
	if not alive or downed or mode != "fly":
		return false
	var q := rig.to_local(p) + C0
	return BOXES.any(func(r: Rect2) -> bool: return r.has_point(q))


func hit_zone(p: Vector2) -> String:
	return "heli" if hit_test(p) else ""


# ------------------------------------------------------------- HAR FRAME
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	var loud := -60.0
	match mode:
		"fly":
			_fly(delta)
			_watch_rockets()
		"fall", "land":
			_drop(delta)
		"wreck":
			var r: Vector2 = terrain.rest(position.x, -70.0, 70.0, 0.5, 0.35)
			position.y = lerpf(position.y, r.x - 25.0, 1.0 - exp(-10.0 * delta))
	if mode != "gone" and mode != "wait":
		_jolt = maxf(_jolt - delta * 2.2, 0.0)
		if _jolt > 0.0:
			rotation += sin(_t * 46.0) * 0.03 * _jolt
		_pose(delta)
		if power > 0.02 and alive or mode == "fall":
			loud = linear_to_db(maxf(power, 0.02)) * 0.8 - (12.0 if main.state != main.State.OVER else 20.0)
	Sfx.tune(_sound, loud, clampf(lerpf(0.42, 1.0, power), 0.3, 1.2), position)


func _fly(d: float) -> void:
	var a := ((goal - position) * 1.7 - vel * 2.0).limit_length(520.0)
	vel += a * d
	position += vel * d
	tip = lerpf(tip, clampf(a.x * 0.00062 + vel.x * 0.00052, -0.36, 0.36), 1.0 - exp(-4.0 * d))
	rotation = tip + sin(_t * 1.9) * 0.010
	rig.position.y = sin(_t * 1.7) * 3.2 + sin(_t * 2.9) * 1.4


func _drop(d: float) -> void:
	var gap: float = terrain.height_at(position.x) - position.y
	var foot := (UnitArt.HELI_AT.wheel.y - C0.y) * S
	if mode == "fall":
		vel.y += 330.0 * d
	else:
		vel.y = move_toward(vel.y, 118.0 if gap > foot + 90.0 else 74.0, 130.0 * d)
	vel.x = lerpf(vel.x, 0.0, 1.0 - exp(-0.25 * d))
	position += vel * d
	rotation = lerp_angle(rotation, tip, 1.0 - exp(-2.2 * d))
	if position.y + foot * cos(rotation) * 0.96 >= terrain.height_at(position.x) and _touch.is_valid():
		var c := _touch
		_touch = Callable()
		c.call()


## Aap ka rocket oopar se guzra ya neeche se: chook jane par bataya jata hai
func _watch_rockets() -> void:
	if main.state != main.State.FLY:
		return
	for s: Node in main.shells.get_children():
		if s is Projectile and s.shooter == main.player:
			var was: float = s.get_meta("hx", s.position.x)
			if (was - position.x) * (s.position.x - position.x) < 0.0:
				passed = "over" if s.position.y < position.y else "under"
			s.set_meta("hx", s.position.x)


func _pose(d: float) -> void:
	rig.scale = Vector2(S * dir, S)
	_a += d * lerpf(0.0, 27.0, power)
	var fast := smoothstep(0.35, 0.9, power)
	for i in 4:
		var a := _a + i * PI * 0.5
		var cone := -0.022 * power + 0.030 * (1.0 - power)
		blades[i].transform = Transform2D(Vector2(cos(a), sin(a) * 0.045 + absf(cos(a)) * cone), Vector2(0, 1), blades[i].position)
		blades[i].modulate.a = lerpf(1.0, 0.42, fast)
	disc.modulate.a = fast
	tblade.rotation += d * 31.0 * tail_power
	tdisc.rotation += d * 9.0 * tail_power
	var tf := smoothstep(0.35, 0.9, tail_power)
	tblade.modulate.a = lerpf(1.0, 0.30, tf)
	tdisc.modulate.a = tf
	_aim = lerp_angle(_aim, _aim_want, 1.0 - exp(-7.0 * d))
	gun.rotation = _aim
	var hot := to_local(at_px(Vector2(-540, 250)))
	_smoke.position = hot
	_fire.position = hot + Vector2(0, -3)
	_smoke.emitting = hurt_level > 0
	_fire.emitting = hurt_level > 1
	var h: float = terrain.height_at(position.x) - position.y
	var close := clampf(1.0 - (h - 60.0) / 330.0, 0.0, 1.0) * power
	for i in 2:
		var x := position.x + (-46.0 if i == 0 else 46.0)
		_wash[i].emitting = close > 0.04
		_wash[i].position = Vector2(x, terrain.height_at(x) - 5.0)
		_wash[i].modulate.a = close


# ------------------------------------------------------------- NUQSAAN
## Nishan: surakh, jala hua. where = tasveer ki jagah
func _mark(pic: String, where: Vector2, size: float) -> void:
	var s := tail if where.x < -680.0 else body
	if not is_instance_valid(s) or not s.visible:
		return
	if s.material == null:
		s.material = TankDamage.new_material()
		_spots[s] = []
	var box := Rect2(s.offset, s.region_rect.size)
	where = where.clamp(box.position + box.size * 0.1, box.end - box.size * 0.1)
	TankDamage.paint(s, _spots[s], (TankDamage.PICS[pic] as Array).pick_random(), Vector4(where.x, where.y, randf_range(-0.6, 0.6), size * 0.5))


func _burnt(v: float) -> void:
	for s: Sprite2D in [body, tail]:
		if is_instance_valid(s):
			if s.material == null:
				s.material = TankDamage.new_material()
				_spots[s] = []
			s.material.set_shader_parameter("burnt", v)


func blast(pos: Vector2, damage: float, radius: float, spec: Dictionary) -> float:
	if not alive or downed or mode != "fly":
		return 0.0
	var q := rig.to_local(pos) + C0
	var k := 1.0
	if not BOXES.any(func(r: Rect2) -> bool: return r.grow(6.0).has_point(q)):
		var b: Rect2 = BOXES[0]
		var far := q.distance_to(Vector2(clampf(q.x, b.position.x, b.end.x), clampf(q.y, b.position.y, b.end.y))) * S
		k = 0.8 * clampf(1.0 - far / radius, 0.0, 1.0)
	if damage * k < 1.0:                      # dhamaka bohat door (HP se mat naapo: 0.7 HP bacha ho to har rocket bekaar ho jata tha)
		return 0.0
	var real := minf(damage * k, hp)
	_mark("scorch_big", q, 1.2)
	_mark("hole_big", q, 0.8)
	_mark("crack", q + Vector2(35, 15), 0.9)
	vel += (position - pos).normalized() * minf(real, 40.0) * 3.0
	match String(spec.get("fx", "fire")):
		"ice":
			stun = 1
			frozen = true
		"emp":
			stun = 1
			jammed = true
		"napalm":
			burning = 3
			burn_turns = 3
	_lose(real, pos)
	return real


## Goli lagi
func nick(damage: float, p: Vector2) -> void:
	if not alive or downed:
		return
	FX.sparks(p, Vector2.UP, 4, 260.0)
	Sfx.play("bullet", p, -8.0, randf_range(0.9, 1.15))
	_lose(minf(damage, hp), p)


func burn_tick() -> float:
	if burning <= 0 or not alive or downed:
		return 0.0
	burning -= 1
	burn_turns = burning
	var real := minf(max_hp * 0.09, hp)
	_lose(real, position)
	return real


func _lose(real: float, from: Vector2) -> void:
	hp = maxf(hp - real, 0.0)
	_jolt = clampf(real / 25.0, 0.25, 1.0)
	_burnt((1.0 - hp / max_hp) * 0.4)
	hurt_level = 0 if hp > max_hp * 0.65 else (1 if hp > max_hp * 0.3 else 2)
	hurt.emit(real)
	if hp < 1.0:                              # 1 se kam HP nahi bachta
		hp = 0.0
		_go_down(from)


# ------------------------------------------------------------- APNI BARI
func attack(target: Node2D) -> void:
	_turn += 1
	_hits = 0.0
	var weak := stun > 0
	stun = 0
	if weak:
		for i in 2:
			FX.arc(position + Vector2(-60 + i * 70, -20), position + Vector2(-10 + i * 60, 10), 0.6)
	# nayi jagah
	var lo := maxf(main.camps[1].x + 190.0, main._our_front() + 560.0)
	var hi := maxf(main.camps[1].y - 260.0, lo)
	var x := clampf(position.x + randf_range(-430.0, 430.0) * (0.3 if weak else 1.0), lo, hi)
	goal = Vector2(x, _sky(x) - randf_range(0.0, 45.0))
	await main.wait(1.5)
	if not _can(target):
		return
	var arms: Array[String] = ["gun", "gun", "pod"]
	if main.level >= 3:
		arms.append_array(["pod", "missile"])
	arms.assign(arms.filter(func(a: String) -> bool: return a != _last))
	_last = "gun" if weak else arms.pick_random()
	match _last:
		"gun":
			await _fire_gun(target, 8 if weak else 16)
		"pod":
			for i in 4:
				if _can(target):
					_fire_rocket(target)
					await main.wait(0.3)
		_:
			await _fire_missile(target)
	while main.busy():
		await main.tick
	jammed = false
	frozen = false
	_aim_want = 0.12
	error = maxf(error * 0.88, 34.0)
	if _hits >= 1.0 and is_instance_valid(target):
		FX.float_text(main.spot_of(target) + Vector2(0, -120), "-%d" % roundi(_hits), Color("ffb35c"), 34)


func _can(target: Node2D) -> bool:
	return alive and not downed and is_instance_valid(target) and target.alive


func _fire_gun(target: Node2D, n: int) -> void:
	Sfx.play("heli_gun", position, 1.0)
	for i in n:
		if not _can(target):
			return
		var muzzle := gun.to_global(Vector2(102, 0))
		var want: float = (main.spot_of(target) - gun.global_position).angle()
		_aim_want = clampf(wrapf((want if dir > 0 else PI - want) - rotation * dir, -PI, PI), -0.15, 1.0)
		if i > 1:
			FX.small_flash(muzzle, Vector2.from_angle(want), 0.55)
			bullet(muzzle, target, 0.95 * strength, 0.60)
		await main.wait(0.075)
	await main.wait(0.4)


## Pod ke chhote rockets
func _fire_rocket(target: Node2D) -> void:
	var from := at_px(UnitArt.HELI_AT.pod) + Vector2(dir * 8.0, randf_range(-5, 5))
	var to: Vector2 = main.spot_of(target) + Vector2(randfn(0.0, error), -18.0)
	var time := clampf(from.distance_to(to) / 1150.0, 0.55, 1.5)
	var v := Vector2((to.x - from.x) / time - 0.5 * main.wind * time, (to.y - from.y) / time - 0.5 * Projectile.GRAVITY * time)
	var r: Array = UnitArt.HELI.rocket
	var spec := {"id": "viper", "tex": ATLAS, "region": Rect2(r[0], r[1], r[2], r[3]), "scale": S * 1.3, "damage": 4.5 * strength, "radius": 60.0, "crater": 28.0,
		"size": 0.8, "fx": "fire", "glow": "ffb45a", "smoke": "ebe6db"}
	main.launch(spec, from, v, self)
	Sfx.play("rpg", from, 0.0, randf_range(0.95, 1.15))
	FX.small_flash(from, v.normalized(), 0.8)
	FX.puff(from, Color(0.9, 0.88, 0.84, 0.7), 1.2)
	_jolt = 0.15


## Bara missile: pehle zara neeche girta hai, phir jalta hua seedha nishane par
func _fire_missile(target: Node2D) -> void:
	var s: Sprite2D = missiles[_turn % 2]
	s.visible = false
	var from := s.global_position
	var to: Vector2 = main.spot_of(target) + Vector2(randfn(0.0, error * 0.6), -26.0)
	Sfx.play("heli_missile", from, 2.0, randf_range(0.96, 1.04))
	FX.puff(from, Color(0.9, 0.88, 0.84, 0.8), 1.8)
	_jolt = 0.25
	var m := Node2D.new()
	main.shells.add_child(m)
	m.position = from
	m.rotation = PI if dir < 0.0 else 0.0
	var pic := Sprite2D.new()
	pic.texture = ATLAS
	pic.centered = false
	pic.region_enabled = true
	pic.region_rect = s.region_rect
	pic.offset = s.offset
	pic.scale = Vector2(S, S * dir) * 1.05
	m.add_child(pic)
	var smoke := FX.stream("smoke", int(80 * clampf(Game.quality(), 0.35, 1.0)), 1.4, Color(0.93, 0.91, 0.87, 0.8), 2.0, 16.0, Vector2(0, -9), 0.10, 0.44)
	smoke.position = Vector2(-16, 0)
	m.add_child(smoke)
	var flame := FX.stream("flame", 14, 0.14, Color(1, 0.75, 0.4, 1), 60.0, 150.0, Vector2.ZERO, 0.20, 0.05, true)
	flame.position = Vector2(-16, 0)
	m.add_child(flame)
	main.watching = null
	guiding = true
	var bend := from + Vector2(dir * from.distance_to(to) * 0.35, 26.0)
	for i in 10:                              # beech mein pahari ho to us ke oopar se
		if _clear_way(from, bend, to):
			break
		bend.y -= 70.0
	var time := clampf(from.distance_to(to) / 1000.0, 0.6, 1.5)
	var t := 0.0
	var hit: Node2D = null
	var marks: Array[Node2D] = [main.player]
	marks.append_array(main.allies)
	while t < 1.35 and hit == null:
		t += get_process_delta_time() / time
		var k := pow(t, 1.55)
		var p := from.lerp(bend, k).lerp(bend.lerp(to, k), k)
		var move := p - m.position
		for i in range(1, maxi(ceili(move.length() / 12.0), 1) + 1):       # raaste mein teela ya tank aa jaye to wahin
			var q := m.position + move * (float(i) / maxi(ceili(move.length() / 12.0), 1))
			if q.y >= terrain.height_at(q.x):
				p = q
				t = 9.0
				break
			for n in marks:
				if is_instance_valid(n) and n.alive and n.hit_test(q):
					hit = n
					p = q
					break
			if hit:
				break
		if move.length() > 0.5:
			m.rotation = move.angle()
			flame.direction = Vector2(-1, 0)
		m.position = p
		if main.state == main.State.ENEMY and not main._hold:
			main.camera.look_at_point(p.lerp(to, 0.35) + Vector2(0, -60), 0.75, 6.0)
		await main.tick
	var at := m.position
	smoke.emitting = false
	FX.adopt(smoke, 1.6)
	m.queue_free()
	Sfx.play("heli_boom2", at, -3.0, 1.1)
	main.blast(at, {"id": "titan", "damage": 18.0 * strength, "radius": 92.0, "crater": 46.0, "size": 1.1, "fx": "fire"}, hit, self)
	await main.wait(0.9)
	guiding = false
	if is_instance_valid(s) and alive:            # agli dafa ke liye naya missile
		s.visible = true


func _clear_way(from: Vector2, bend: Vector2, to: Vector2) -> bool:
	for i in range(1, 27):
		var k := i / 30.0
		var p := from.lerp(bend, k).lerp(bend.lerp(to, k), k)
		if p.y > terrain.height_at(p.x) - 24.0:
			return false
	return true


# ------------------------------------------------------------- TABAHI
func _go_down(from: Vector2) -> void:
	if _busy_end:
		return
	_busy_end = true
	set_meta("no_bar", true)
	if _bag.is_empty():
		_bag = [1, 2, 3, 4, 5]
		_bag.shuffle()
	var men := 0
	for f: Node2D in main.foes:
		if f is Squad and f.alive:
			men += f.men.size()
	var kind: int = _bag.pop_back()
	if kind == 3 and men > 5:                     # soldiers pehle hi bohat hain
		kind = 2
	main._blasting += 1                           # manzar poora hone tak bari nahi badalti
	Sfx.play("heli_warn", position, -8.0)
	if kind == 3:
		downed = true
	else:
		alive = false
		died.emit()
	match kind:
		1: await _end_air()
		2: await _end_crash()
		3: await _end_landed()
		4: await _end_tail(from)
		_: await _end_bail()
	main._blasting -= 1


## Ek frame. Wapas: kitna waqt guzra
func _beat() -> float:
	await main.film
	return minf(get_process_delta_time(), 0.05)


func _look(off: Vector2, zoom: float, speed: float) -> void:
	if main.state in [main.State.FLY, main.State.ENEMY] and not main._hold and not is_instance_valid(main.watching):
		main.camera.look_at_point(position + off, zoom, speed)


func _big_boom(p: Vector2, size: float) -> void:
	FX.explosion(p, size, terrain.map.dust, "")
	Sfx.play("heli_boom", p, 3.0)
	FX.screen_flash(Color(1, 0.86, 0.6, 0.45), 0.3)
	FX.shake(0.9)
	Game.vibrate(180)


## Zameen par phatna: aas paas walon ko bhi lagta hai
func _ground_boom() -> void:
	Sfx.play("heli_boom", position, 3.0)
	FX.screen_flash(Color(1, 0.86, 0.6, 0.45), 0.3)
	FX.boom(position + Vector2(0, -30), 1.9, terrain.map.dust, "fire")
	main.blast(Vector2(position.x, terrain.height_at(position.x) - 4.0), CRASH, null, null)
	FX.shake(0.9)
	Game.vibrate(220)


func _fling(s: Sprite2D, push := Vector2.ZERO, tumble := 1.0, dark := 0.6) -> void:
	if is_instance_valid(s) and s.visible:
		FX.fling(s, terrain, push, tumble, dark)
		s.visible = false


func _fling_blades(push := Vector2.ZERO) -> void:
	disc.visible = false
	for b in blades:
		b.modulate.a = 1.0
		_fling(b, push + Vector2(randf_range(-260, 260), randf_range(-160, 60)), 1.4, 0.8)


func _lose_tail(push: Vector2) -> void:
	tail_power = 0.0
	tdisc.visible = false
	tblade.modulate.a = 1.0
	_fling(tblade, push * 1.3 + Vector2(0, -120), 2.0, 0.9)
	_fling(tail, push, 0.7, 0.75)


func _shatter(from: Vector2) -> void:
	_lose_tail(vel * 0.5)
	_fling_blades(vel * 0.4)
	_fling(gun, vel * 0.3)
	for m in missiles:
		_fling(m, vel * 0.3)
	_burnt(0.55)
	body.modulate = Color(0.6, 0.56, 0.52)
	FX.shatter(body, terrain, from)
	body.visible = false
	_off()
	mode = "gone"


func _off() -> void:
	hurt_level = 0
	power = 0.0
	for p: CPUParticles2D in [_smoke, _fire] + _wash:
		p.emitting = false


## Malba zameen par: kuch der dhuan
func _wreck() -> void:
	mode = "wreck"
	z_index = -1
	for w in _wash:
		w.emitting = false
	for i in 5:
		await get_tree().create_timer(1.1, false).timeout
		if not is_inside_tree():
			return
		FX.smolder(position + Vector2(randf_range(-60, 50), 4), 1.8)
	hurt_level = 0


## 1. Hawa mein hi phat jata hai
func _end_air() -> void:
	hurt_level = 2
	var t := 0.0
	while t < 0.4:
		t += await _beat()
		_look(Vector2(0, 30), 1.15, 4.0)
	_big_boom(position, 2.3)
	_shatter(position)
	var bits := [0.25, 0.5, 1.05, 1.35, 1.6]
	t = 0.0
	while t < 2.1:
		t += await _beat()
		_look(Vector2(0, clampf(t * 45.0, 0.0, 90.0)), 1.15, 4.0)
		if not bits.is_empty() and t > bits[0]:
			var i: int = 5 - bits.size()
			bits.pop_front()
			if i < 2:
				FX.boom(position + Vector2(randf_range(-70, 70), randf_range(0, 70)), 1.1, terrain.map.dust, "fire")
			else:                                     # jalte tukre zameen par
				var x: float = position.x + [-90.0, 80.0, 10.0][i - 2]
				FX.explosion(Vector2(x, terrain.height_at(x)), 0.7, terrain.map.dust, "ground_ranger")
				terrain.crater(Vector2(x, terrain.height_at(x)), 24.0)


## Girna shuru. Zameen lagne tak (ya zyada se zyada 7 second)
func _fall_until_ground(each: Callable) -> void:
	var down := [false]
	_touch = func() -> void: down[0] = true
	var t := 0.0
	while not down[0] and t < 7.0:
		var d := await _beat()
		t += d
		each.call(t, d)
	_touch = Callable()


## 2. Gir kar takrata hai, phisalta hai, phir dhamaka
func _end_crash() -> void:
	hurt_level = 2
	mode = "fall"
	vel = Vector2(dir * 78.0, -46.0)
	tail_power = 0.7
	var beep := [0.5]
	await _fall_until_ground(func(t: float, d: float) -> void:
		tip = dir * 0.13 + sin(t * 4.8) * 0.05
		power = maxf(power - 0.18 * d, 0.4)
		vel.y = minf(vel.y, 215.0)
		if t > beep[0]:
			beep[0] += 0.53
			Sfx.play("heli_warn", position, -9.0)
			FX.boom(at_px(Vector2(-540, 240)), 0.45, terrain.map.dust, "fire")
		_look(Vector2(0, 34), 1.15, 6.0))
	mode = "still"
	z_index = -1
	Sfx.play("heli_boom2", position, -8.0, 0.8)
	Sfx.play("land_heavy", position, 5.0)
	Sfx.play("collapse", position, 2.0)
	FX.shake(0.8)
	for i in 5:
		FX.dust(Vector2(position.x - 90 + i * 44, terrain.height_at(position.x) - 2.0), 12, terrain.map.dust)
	_fling_blades(Vector2(-60, -120))
	power = 0.0
	tail_power = 0.1
	FX.sparks(position + Vector2(0, 26), Vector2(dir, -0.5), 30, 620.0)
	var speed := dir * 105.0
	var t := 0.0
	while t < 1.5:
		var d := await _beat()
		t += d
		speed *= exp(-3.2 * d)
		position.x += speed * d
		var r: Vector2 = terrain.rest(position.x, -90.0, 90.0, 0.5, 0.35)
		position.y = lerpf(position.y, r.x - 27.0, 1.0 - exp(-20.0 * d))
		rotation = lerp_angle(rotation, r.y + dir * 0.06, 1.0 - exp(-9.0 * d))
		_look(Vector2(0, -30), 1.15, 5.0)
	_blow_wreck()
	t = 0.0
	while t < 0.9:
		t += await _beat()
		_look(Vector2(0, -30), 1.1, 5.0)


## Zameen par para jism phat kar jalta reh jata hai
func _blow_wreck() -> void:
	_lose_tail(Vector2(-dir * 240.0, -160.0))
	_fling(gun, Vector2(dir * 200.0, -200.0))
	for m in missiles:
		_fling(m, Vector2(randf_range(-300, 300), -260), 1.6)
	_burnt(0.62)
	body.modulate = Color(0.74, 0.68, 0.64)
	_ground_boom()
	_wreck()


## 3. Naram utar jata hai: dono pilot nikal kar larte hain, cockpit khaali
func _end_landed() -> void:
	hurt_level = 1
	mode = "land"
	vel = Vector2(clampf(vel.x, -120.0, 120.0), -20.0)
	var spot := _landing_spot()
	var beep := [0.6, 1.2, 1.8]
	await _fall_until_ground(func(t: float, d: float) -> void:
		vel.x = move_toward(vel.x, clampf((spot - position.x) * 1.3, -200.0, 200.0), 280.0 * d)
		tip = dir * lerpf(0.07, -0.10, smoothstep(0.7, 2.0, t))
		if not beep.is_empty() and t > beep[0]:
			beep.pop_front()
			Sfx.play("heli_warn", position, -11.0)
		_look(Vector2(0, 26), 1.2, 6.0))
	mode = "still"
	Sfx.play("land_heavy", position, 4.0)
	Sfx.play("part", position, 0.0)
	FX.shake(0.6)
	for i in 5:
		FX.dust(Vector2(position.x - 90 + i * 44, terrain.height_at(position.x) - 2.0), 12, terrain.map.dust)
	var foot: float = (UnitArt.HELI_AT.wheel.y - C0.y) * S
	var speed := clampf(vel.x, -80.0, 80.0)
	var out: Array[Soldier] = []
	var squad: Squad = null
	var t := 0.0
	while t < 5.5:
		var d := await _beat()
		t += d
		speed *= exp(-2.2 * d)
		position.x += speed * d
		var r: Vector2 = terrain.rest(position.x, -60.0, 60.0, 0.4)
		position.y = r.x - foot + 2.0 - absf(sin(t * 6.6)) * 9.0 * exp(-t * 2.7)
		rotation = lerp_angle(rotation, r.y, 1.0 - exp(-10.0 * d))
		power = maxf(power - 0.23 * d, 0.0)
		tail_power = maxf(tail_power - 0.27 * d, 0.0)
		if out.size() < 2 and t > [1.3, 2.3][out.size()]:
			var i := out.size()
			var r1: Array = UnitArt.HELI[["body1", "body0"][i]]        # seat khaali
			body.region_rect = Rect2(r1[0], r1[1], r1[2], r1[3])
			squad = main._foe_squad()
			var door := at_px(Vector2([-235.0, -165.0][i], 315.0))
			var s := squad.add_man(door.x, _pilot_post(i), ["g_rpg", "g_rifle"][i], "red")
			s.position = door
			s.z_index = 3
			s._sit = 0.8
			s._air = Vector2(dir * 70.0, -62.0)
			out.append(s)
			main.hud.set_foes(main.foes, false)
			Sfx.play("hatch", door, -4.0, 1.2)
		if out.size() == 2 and out.all(func(s: Soldier) -> bool: return not is_instance_valid(s) or not s.alive or s._air == Vector2.INF and absf(s.position.x - s.post) < 5.0):
			break
		_look(Vector2(dir * 60.0, -16.0), 1.5, 3.5)
	alive = false
	downed = false
	died.emit()
	main.hud.set_foes(main.foes, false)
	for s in out:
		if is_instance_valid(s):
			s.z_index = 0
	_slow_down()


## Utarne ki jagah: aas paas ki sab se hamwar zameen, kisi tank ke upar nahi, aur pilots ke liye aage jagah ho
func _landing_spot() -> float:
	var zone: Vector2 = main.camps[1]
	var lo := maxf(zone.x + 330.0, main._our_front() + 480.0)
	var hi := maxf(zone.y - 160.0, lo)
	var best := clampf(position.x, lo, hi)
	var low := INF
	for i in range(-14, 19):
		var x := position.x + i * 30.0
		if x < lo or x > hi:
			continue
		var cost := absf(terrain.height_at(x + 80.0) - terrain.height_at(x - 80.0)) * 3.0 + absf(x - position.x) * 0.5
		for u in [-80.0, -40.0, 0.0, 40.0, 80.0]:               # gadha ya teela
			cost += absf(terrain.height_at(x + u) - lerpf(terrain.height_at(x - 80.0), terrain.height_at(x + 80.0), (u + 80.0) / 160.0)) * 2.0
		for u in [110.0, 140.0, 165.0]:                           # dum pahari mein na ghuse
			var line := lerpf(terrain.height_at(x - 80.0), terrain.height_at(x + 80.0), (80.0 - dir * u) / 160.0)
			cost += maxf(line - terrain.height_at(x - dir * u), 0.0) * 4.0
		for f: Node2D in main.foes:
			if f is Tank and absf(f.position.x - x) < 240.0 or f is EnemyBase and f is not Squad and f is not Heli and x > f.edges().x - 230.0 and x < f.edges().y + 200.0:
				cost += 900.0
		if cost < low:
			low = cost
			best = x
	return best


## Pilot kahan khara ho: helicopter ke aage, kisi tank ya soldier ke upar nahi
func _pilot_post(i: int) -> float:
	var taken: Array[float] = []
	for f: Node2D in main.foes:
		if f is Tank:
			taken.append_array([f.position.x - 56.0, f.position.x, f.position.x + 56.0])
		elif f is Squad:
			for s: Soldier in f.men:
				taken.append(s.post)
	var zone: Vector2 = main.camps[1]
	var room := Vector2(maxf(zone.x + 50.0, main._our_front() + 150.0), 0.0)
	room.y = maxf(zone.y - 60.0, room.x + 400.0)
	return main._post_near(position.x + dir * (240.0 - i * 62.0), room, taken, 54.0)


## Khara helicopter: pankhe dheere dheere rukte hain, dhuan kam hota jata hai
func _slow_down() -> void:
	z_index = -1
	var t := 0.0
	while t < 9.0:
		t += await _beat()
		if not is_inside_tree():
			return
		power = maxf(power - 0.15 * get_process_delta_time(), 0.0)
		tail_power = maxf(tail_power - 0.2 * get_process_delta_time(), 0.0)
		var r: Vector2 = terrain.rest(position.x, -60.0, 60.0, 0.4)
		position.y = r.x - (UnitArt.HELI_AT.wheel.y - C0.y) * S + 2.0
	hurt_level = 0
	_smoke.emitting = false


## 4. Dum toot kar alag, naak ke bal takrata hai, phir pet par phisalta hai aur jalta hai. Koi chakkar nahi
func _end_tail(from: Vector2) -> void:
	var cut := at_px(Vector2(-700, 310))
	FX.explosion(cut, 1.1, terrain.map.dust, "")
	Sfx.play("heli_boom2", cut, -2.0, 1.2)
	hurt_level = 1
	_mark("hole_big", Vector2(-650, 320), 1.4)
	_mark("scorch_big", Vector2(-610, 300), 1.6)
	_lose_tail(Vector2(-dir * 150.0, -90.0))
	mode = "fall"
	vel = Vector2(dir * 40.0, -40.0)
	var beep := [0.4]
	var nose := [false]
	var time := 0.0
	while time < 7.0 and not nose[0]:
		var d := await _beat()
		time += d
		tip = dir * lerpf(-0.05, 0.46, smoothstep(0.2, 1.5, time))
		vel.y = minf(vel.y, 245.0)
		vel.x = move_toward(vel.x, dir * 120.0, 42.0 * d)
		power = maxf(power - 0.12 * d, 0.5)
		if time > beep[0]:
			beep[0] += 0.5
			Sfx.play("heli_warn", position, -9.0)
			FX.sparks(at_px(Vector2(-680, 310)), Vector2(-dir, -0.2), 8, 320.0)
		_look(Vector2(0, 30), 1.15, 6.0)
		var p := at_px(Vector2(-35, 325))
		nose[0] = p.y >= terrain.height_at(p.x) - 3.0 or position.y + 26.0 >= terrain.height_at(position.x)
	mode = "still"
	z_index = -1
	var tipped := at_px(Vector2(-35, 325))
	Sfx.play("heli_boom", position, -2.0, 1.05)
	Sfx.play("collapse", position, 4.0)
	FX.explosion(tipped + Vector2(-dir * 10.0, -6.0), 1.0, terrain.map.dust, "ground_tiger")
	terrain.crater(Vector2(tipped.x, terrain.height_at(tipped.x)), 34.0)
	FX.shake(0.9)
	Game.vibrate(200)
	_fling_blades(Vector2(dir * 80.0, -140.0))
	power = 0.0
	var slide := dir * 190.0
	var spin := 0.0
	var pops := [1.9, 2.6]
	var t := 0.0
	while t < 3.3:
		var d := await _beat()
		t += d
		slide *= exp(-1.7 * d)
		position.x += slide * d
		var r: Vector2 = terrain.rest(position.x, -80.0, 80.0, 0.5, 0.35)
		var want := r.y + dir * 0.05
		var was := rotation
		spin += (angle_difference(rotation, want) * 60.0 - spin * 5.2) * d       # peeche ka hissa dhap se neeche
		rotation += spin * d
		position.y = lerpf(position.y, r.x - 29.0 - absf(angle_difference(rotation, r.y)) * 34.0, 1.0 - exp(-16.0 * d))
		if signf(was - want) != signf(rotation - want) and t < 1.4 and absf(spin) > 0.4:
			Sfx.play("land_heavy", position, 4.0)
			FX.shake(0.5)
			FX.dust(position + Vector2(-dir * 60.0, 26), 14, terrain.map.dust)
		if absf(slide) > 24.0 and randf() < d * 10.0:
			FX.sparks(position + Vector2(dir * 70.0, 24), Vector2(dir, -0.4), 5, 360.0)
			FX.dust(position + Vector2(dir * 80.0, 24), 4, terrain.map.dust)
		if not pops.is_empty() and t > pops[0]:
			pops.pop_front()
			Sfx.play("heli_boom2", position, -7.0, 1.1)
			FX.boom(position + Vector2(20.0 * pops.size(), -8), 0.9, terrain.map.dust, "fire")
			FX.shake(0.4)
			hurt_level = 2
			_burnt(0.4 + 0.15 * (2 - pops.size()))
			body.modulate = body.modulate.darkened(0.1)
		_look(Vector2(0, -30), 1.15, 5.0)
	_wreck()


## 5. Pilot parachute se kood jate hain, khaali helicopter gir kar phatta hai
func _end_bail() -> void:
	hurt_level = 2
	goal = position + Vector2(-dir * 30.0, -20.0)
	var jumps := [0.75, 1.3]
	var t := 0.0
	while t < 1.8:
		t += await _beat()
		_look(Vector2(0, 0), 1.3, 5.0)
		if not jumps.is_empty() and t > jumps[0]:
			jumps.pop_front()
			var i := 1 - jumps.size()
			var r1: Array = UnitArt.HELI[["body1", "body0"][i]]
			body.region_rect = Rect2(r1[0], r1[1], r1[2], r1[3])
			var p := HeliPilot.new()
			main.units.add_child(p)
			p.setup(terrain, at_px(Vector2([-250.0, -190.0][i], 215.0)), -dir)
			p.vel = Vector2(-dir * [46.0, 14.0][i], -230.0)
			FX.sparks(at_px(Vector2(-210, 210)), Vector2(0.3, -1), 16, 420.0, Color(0.75, 0.92, 1.0))
			Sfx.play("part", position, 1.0, 1.3)
			Sfx.play("ui_whoosh", position, 0.0)
	mode = "fall"
	vel = Vector2(dir * 70.0, -14.0)
	var pop := [0.4]
	await _fall_until_ground(func(tt: float, d: float) -> void:
		tip = lerpf(tip, dir * 0.36, 1.0 - exp(-0.9 * d)) if tt > 0.05 else dir * 0.26
		vel.x = move_toward(vel.x, dir * 330.0, 250.0 * d) if position.x + dir * 260.0 > main._our_front() + 260.0 else move_toward(vel.x, 0.0, 300.0 * d)
		vel.y = minf(vel.y, 235.0)
		if tt > pop[0]:
			pop[0] += 0.4
			FX.boom(at_px(Vector2(-540, 240)), 0.4, terrain.map.dust, "fire")
		_look(Vector2(dir * 40.0, 10), 1.05, 7.0))
	vel = Vector2(dir * 200.0, -60.0)
	_ground_boom()
	_shatter(position + Vector2(-dir * 60.0, 40))
	t = 0.0
	while t < 1.3:
		t += await _beat()
		_look(Vector2(0, -50), 1.05, 5.0)
