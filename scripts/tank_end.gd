class_name TankEnd
extends Node2D
## TANK KI TABAHI KI 5 QISMEIN (tank tabah hone par bari bari, be-tarteeb):
##   1 = foran phat jata hai (tank.gd)          2 = top se aag ka lamba shola, phir BOOM
##   3 = turret hawa mein ur kar girta hai      4 = tank do tukre            5 = crew kood kar bhagta hai, phir ek ke baad ek dhamaka
## Manzar poora hone tak bari nahi badalti (main._blasting). Naya tank milne par clear() sab wapas theek karta hai.

const SH := preload("res://scripts/tank_end.gdshader")
const JET := preload("res://scripts/fire_jet.gdshader")
const BALL := preload("res://scripts/fire_ball.gdshader")
const NOISE := preload("res://assets/fx/noise.png")
const PLATES := preload("res://assets/fx/plates.png")
const BURN := preload("res://assets/fx/burn_sheet.png")
const DOT := preload("res://assets/fx/glow.png")
const OUT := 11.0                        # dhamake ke itne second baad aag aahista bujh jati hai

static var _bag: Array = []
static var _busy_now := 0                # kitne manzar abhi chal rahe hain
static var _trail_mat: CanvasItemMaterial = null


## Is tank ke liye kaunsi qism
static func pick(t: Tank) -> int:
	var main: Node = t.terrain.get_parent() if t.terrain else null
	if main == null or not "_blasting" in main or main.state in [main.State.AIM, main.State.ADVANCE, main.State.DOWN, main.State.OVER] or t.airborne:
		return 1
	if main is DuelBattle:                 # dono phone par wohi manzar
		var mine: bool = (t == main.player) == Duel.host
		return 1 if _busy_now > 0 else 1 + posmod(Duel.match_seed + (0 if mine else 2), 5)
	if _busy_now > 0:                      # do tank ek sath: doosra foran phat jata hai
		return 1
	if _bag.is_empty():
		_bag = [1, 2, 3, 4, 5]
		_bag.shuffle()
	return _bag.pop_back()


## Aag ka shola: want = lambai (0..1), rate = kitni jaldi barhta hai
class Jet extends Node2D:
	var power := 0.0
	var want := 0.0
	var rate := 0.6
	var tall := 340.0
	var wide := 130.0
	var s := Sprite2D.new()
	var glow := Sprite2D.new()
	var clock := randf() * 40.0
	var flick := 0.0

	func _init(h: float, w: float, neck: float) -> void:
		tall = h
		wide = w
		s.texture = DOT
		s.material = ShaderMaterial.new()
		s.material.shader = JET
		s.scale = Vector2(wide, tall) / 128.0
		s.position.y = -tall * 0.5
		s.material.set_shader_parameter("noise", NOISE)
		s.material.set_shader_parameter("aspect", tall / wide)
		s.material.set_shader_parameter("seed", randf() * 50.0)
		s.material.set_shader_parameter("neck", neck)
		glow.texture = DOT
		glow.material = FX.add_material
		add_child(glow)
		add_child(s)
		visible = false                      # pehle frame mein poora shola na chamke

	func _process(d: float) -> void:
		clock += d
		power = move_toward(power, want, rate * d)
		visible = power > 0.012
		if not visible:
			return
		flick = lerpf(flick, randf(), 1.0 - exp(-13.0 * d))
		var p := power * (0.94 + 0.12 * flick)
		s.material.set_shader_parameter("t", clock)
		s.material.set_shader_parameter("power", p)
		glow.position.y = -tall * p * 0.34
		glow.scale = Vector2(wide * 0.022 + p * wide * 0.022, 0.6 + p * tall / 72.0)
		glow.modulate = Color(1.0, 0.46, 0.14, 0.30 * minf(p * 3.0, 1.0) * (0.8 + 0.3 * flick))


## Aag ka gola: phailta hai, thanda ho kar kaala dhuan ban jata hai
class Ball extends Sprite2D:
	var v := Vector2.ZERO
	var r0 := 10.0
	var r1 := 90.0
	var life := 1.7
	var age := 0.0
	var wait := 0.0

	func setup(at_: Vector2, v_: Vector2, r_: float, life_: float, cool := 1.0, wait_ := 0.0) -> void:
		texture = DOT
		material = ShaderMaterial.new()
		material.shader = BALL
		material.set_shader_parameter("noise", NOISE)
		material.set_shader_parameter("seed", randf() * 90.0)
		material.set_shader_parameter("cool", cool)
		position = at_
		v = v_
		r1 = r_
		r0 = r_ * 0.22
		life = life_
		wait = wait_
		rotation = randf() * TAU
		visible = false

	func _process(d: float) -> void:
		if wait > 0.0:
			wait -= d
			return
		visible = true
		age += d
		var k := age / life
		if k >= 1.0:
			queue_free()
			return
		v = v * exp(-3.2 * d) + Vector2(9.0, -46.0) * d * 1.6
		position += v * d
		scale = Vector2.ONE * lerpf(r0, r1, 1.0 - exp(-7.5 * age)) * (1.0 + 0.28 * k) / 64.0
		material.set_shader_parameter("age", k)


## Jalta hua tukra: peeche aag aur dhuan ki lakeer
class Chunk extends Sprite2D:
	var v := Vector2.ZERO
	var spin := 0.0
	var terrain: Node2D
	var life := 3.4
	var fire := Sprite2D.new()
	var trail: CPUParticles2D

	func setup(at_: Vector2, v_: Vector2, tr: Node2D, size: float, puffs: CPUParticles2D) -> void:
		texture = FX.TEX.metal
		scale = Vector2.ONE * 0.22 * size
		position = at_
		v = v_
		terrain = tr
		spin = randf_range(-7, 7)
		modulate = Color(0.55, 0.42, 0.36)
		fire.texture = DOT
		fire.material = FX.add_material
		fire.modulate = Color(1.0, 0.5, 0.12, 0.95)
		fire.scale = Vector2.ONE * 0.55
		add_child(fire)
		trail = puffs
		trail.position = at_

	func _process(d: float) -> void:
		life -= d
		if life <= 0.0:
			queue_free()
			return
		modulate.a = minf(life, 1.0)
		fire.modulate.a = clampf(life - 1.6, 0.0, 1.0)
		var y: float = terrain.height_at(position.x) - 2.0
		var flying := position.y < y or v.y < 0.0
		if flying:
			v.y += 520.0 * d
			position += v * d
			rotation += spin * d
		else:
			position.y = y
			v = Vector2(v.x * 0.4, -absf(v.y) * 0.22) if v.length() > 60.0 else Vector2.ZERO
			spin *= 0.4
		if is_instance_valid(trail):
			trail.position = position
			trail.emitting = flying and life > 1.0


## Tank ka aadha hissa: apne aakhri pahiye par tika hua, toota sira neeche girta hai
class Half extends Node2D:
	var side := 1.0
	var pivot := Vector2.ZERO
	var ang := 0.0
	var w := 0.0
	var v := Vector2.ZERO
	var home: Transform2D
	var shift := Vector2.ZERO
	var goal := 0.3
	var landed := false
	var terrain: Terrain

	func _process(d: float) -> void:
		d = minf(d, 0.05)
		v.y += 640.0 * d
		shift += v * d
		if shift.y > 0.0:
			if v.y > 90.0 and not landed:
				landed = true
				Sfx.play("land_heavy", position, 3.0)
				FX.shake(0.6)
				for i in 5:
					FX.dust(home * pivot + Vector2((i - 2) * 22.0, 0), 9, terrain.map.dust)
			shift.y = 0.0
			v.y = -v.y * 0.18 if v.y > 80.0 else 0.0
			v.x *= exp(-7.0 * d)
		w += 5.2 * d
		ang += w * d
		if ang > goal:
			if w > 0.7:
				Sfx.play("collapse", position, 0.0)
				FX.shake(0.5)
				for i in 4:
					FX.dust(home * Vector2(0, -10) + shift + Vector2(randf_range(-20, 20), 0), 9, terrain.map.dust)
			ang = goal
			w = -w * 0.24 if w > 0.35 else 0.0
		transform = Transform2D(0.0, shift) * home * Transform2D(0.0, pivot) * Transform2D(-ang * side, Vector2.ZERO) * Transform2D(0.0, -pivot)


var t: Tank
var main: Node
var kind := 2
var T := 0.0
var boom_at := INF                       # bare dhamake ka waqt
var let_go := INF                        # is ke baad bari aage barh sakti hai
var done := {}
var mats: Array[ShaderMaterial] = []
var embers: Array[Vector4] = []          # dahakti dararein: rig mein x, y, ghera, taqat
var want_ember := [0.0, 0.0, 0.0, 0.0]
var soot := 0.0
var want_soot := 0.0
var lamp := Vector3(-60, -470, 0)
var want_lamp := 0.0
var jets := {}
var back: Node2D                         # tank ke peeche wali cheezein
var front: Node2D                        # tank ke aage wali
var smoke: CPUParticles2D
var smoke_at := Vector2(-60, -300)
var spit: CPUParticles2D
var fly: Node2D                          # ura hua turret
var fly_v := Vector2.ZERO
var fly_a := 0.0
var fly_w := 0.0
var fly_down := -1.0
var tail: CPUParticles2D                 # urte turret ke peeche dhuan
var halves: Array[Half] = []
var men: Array[Soldier] = []
var drop := 0.0                          # rig kitna neeche baith gaya
var tremble := 0.0
var burning := false                     # malba jal raha hai (aag ki awaz)
var odd := false                         # STORM MARK 1: dhancha alag, jagahein alag
var _held := false
var _over := false
var _q := 1.0


static func start(tank: Tank, which: int) -> TankEnd:
	var e := TankEnd.new()
	e.t = tank
	e.kind = which
	e.main = tank.terrain.get_parent()
	tank.get_parent().add_child(e)
	return e


func _ready() -> void:
	_q = clampf(Game.quality(), 0.45, 1.0)
	odd = not t.lay.is_empty()
	main._blasting += 1
	_busy_now += 1
	_held = true
	var up := t.get_parent()
	back = Node2D.new()
	up.add_child(back)
	up.move_child(back, t.get_index())
	front = Node2D.new()
	up.add_child(front)
	front.z_index = 1
	t.tree_exiting.connect(_tank_gone)
	t.drive = 0.0
	if t.last_side == 0.0:
		t.last_side = 1.0
	for n: Sprite2D in t.rig.find_children("*", "Sprite2D", true, false):
		if not t.crew.is_ancestor_of(n):
			_dress(n, t.hurts._mat(n))
	var m := TankDamage.new_material()
	t.tracks.material = m
	_dress(t.tracks, m)
	embers = [Vector4(-150, -330, 125, 0), Vector4(-10, -215, 150, 0), Vector4(-385, -250, 110, 0), Vector4(200, -230, 100, 0)]
	if odd:
		embers = [Vector4(-15, -300, 120, 0), Vector4(128, -160, 150, 0), Vector4(-400, -225, 95, 0), Vector4(270, -170, 80, 0)]
		lamp = Vector3(-37, -400, 0)


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if _held:
		_held = false
		_busy_now = maxi(_busy_now - 1, 0)
		if is_instance_valid(main):
			main._blasting -= 1


## Har hisse par tabahi wala shader (dararein, kaalak, aag ki roshni). Hissa rig mein kahan hai yeh bhi batao
func _dress(n: Node2D, m: ShaderMaterial) -> void:
	m.shader = SH
	var x := t.rig.global_transform.affine_inverse() * n.global_transform
	m.set_shader_parameter("noise", NOISE)
	m.set_shader_parameter("plates", PLATES)
	m.set_shader_parameter("ro", x.origin)
	m.set_shader_parameter("rx", x.x)
	m.set_shader_parameter("ry", x.y)
	mats.append(m)


# ------------------------------------------------------------- SAFAI
## Tank ka malba maidan se hataya gaya (agla ilaqa)
func _tank_gone() -> void:
	if _over:
		return
	_over = true
	_release()
	var all: Array = [back, front, fly, self]
	all.append_array(halves)
	all.append_array(men)
	for n: Variant in all:
		if is_instance_valid(n):
			n.queue_free()


## Naya tank mil raha hai: har cheez wapas apni jagah
func clear() -> void:
	if _over:
		return
	t.tree_exiting.disconnect(_tank_gone)
	if is_instance_valid(fly):
		t.turret_pivot.reparent(t.body, false)
		t.body.move_child(t.turret_pivot, 0)
		t.turret_pivot.transform = Transform2D(0.0, t._stock[t.turret_pivot])
		t._base[t.turret_pivot] = t._stock[t.turret_pivot]
	t.rig.visible = true
	t.rig.position = Vector2.ZERO
	t.rig.modulate = Color.WHITE
	t.tracks.visible = true
	t.tracks.material = null
	for n: Sprite2D in t.rig.find_children("*", "Sprite2D", true, false):
		if n.material is ShaderMaterial and n.material.shader == SH:
			n.material = null
	t.hurts.spots.clear()
	t.crew.set_process(true)
	t._fire.modulate.a = 1.0
	t._smoke.modulate.a = 1.0
	t.end = null
	_tank_gone()


# ------------------------------------------------------------- CHHOTE KAAM
func rp(x: float, y: float) -> Vector2:
	return t.rig.to_global(Vector2(x, y))


## Commander ka darwaza (us ke oopar)
func roof() -> Vector2:
	return t.turret_pivot.to_global(Vector2(4, -98) if odd else Vector2(-66, -196))


func once(k: String, at_: float) -> bool:
	if T >= at_ and not done.has(k):
		done[k] = true
		return true
	return false


func jet(k: String, h: float, wd: float, neck: float, ahead := false) -> Jet:
	if not jets.has(k):
		jets[k] = Jet.new(h, wd, neck)
		(front if ahead else back).add_child(jets[k])
	return jets[k]


func ball(p: Vector2, v: Vector2, r: float, life: float, cool := 1.0, wait := 0.0, ahead := true) -> void:
	var b := Ball.new()
	(front if ahead else back).add_child(b)
	b.setup(p, v, r, life, cool, wait)


func chunk(p: Vector2, v: Vector2, size := 1.0) -> void:
	var c := Chunk.new()
	front.add_child(c)
	c.setup(p, v, t.terrain, size, _trail(front, 10.0 * size, 0.62))


## Jalte dhuan ki lakeer: ek hi node, chhoti tasveeron se (phone par halki)
func _trail(up: Node2D, r: float, life: float) -> CPUParticles2D:
	if _trail_mat == null:
		_trail_mat = CanvasItemMaterial.new()
		_trail_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		_trail_mat.particles_animation = true
		_trail_mat.particles_anim_h_frames = 4
		_trail_mat.particles_anim_v_frames = 4
		_trail_mat.particles_anim_loop = false
	var p := CPUParticles2D.new()
	p.texture = BURN
	p.material = _trail_mat
	p.amount = maxi(int(34 * _q), 10)
	p.lifetime = life
	p.lifetime_randomness = 0.3
	p.local_coords = false
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector2(8, -34)
	p.angle_max = 360.0
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = r * 0.25
	p.scale_amount_min = r / 48.0 * 0.75
	p.scale_amount_max = r / 48.0 * 1.25
	p.scale_amount_curve = FX.cached_curve(0.55, 1.3)
	up.add_child(p)
	up.move_child(p, 0)
	return p


## Bara dhamaka: golay, chingari, mitti, jaltay tukray. ahead = 6 mein se kitne golay tank ke aage
func blast(p: Vector2, s: float, n := 6, chunks := 7, ahead := 3) -> void:
	FX.boom(p, 0.75 * s, t.terrain.map.dust)
	FX._pop("glow", p, 1.6 * s, 5.0 * s, 0.13, Color(1, 0.9, 0.7, 0.8), true)
	n = maxi(roundi(n * lerpf(0.55, 1.0, _q)), 2)
	for i in n:
		var a := -PI * 0.5 + (float(i) / maxf(n - 1, 1) - 0.5) * 2.5
		ball(p + Vector2.from_angle(a) * 12.0 * s, Vector2.from_angle(a) * randf_range(120, 290) * s, randf_range(40, 64) * s, randf_range(1.5, 2.3), randf_range(0.75, 1.05), randf() * 0.05, i % 6 < ahead)
	ball(p + Vector2(0, -8 * s), Vector2(0, -150 * s), 74.0 * s, 2.5, 0.8)
	for i in maxi(roundi(chunks * _q), 1):
		chunk(p, Vector2.from_angle(randf_range(-2.75, -0.4)) * randf_range(210, 430) * sqrt(s), randf_range(0.7, 1.3))
	for i in 5:
		var x := p.x + (i - 2) * 32.0 * s
		FX.dust(Vector2(x, t.terrain.height_at(x) - 2.0), 8, t.terrain.map.dust)
	FX.sparks(p, Vector2.UP, 30, 640.0)


func throw(names: Array, push := Vector2.ZERO, tumble := 0.6) -> void:
	for n: String in names:
		var s: Sprite2D = t._parts[n]
		if t.hurts.gone.has(n) or not s.visible:
			continue
		t.hurts.gone[n] = true
		FX.fling(s, t.terrain, push, tumble, 0.8)
		s.visible = false


## 0 = peeche ka garari wala, 1..5 pahiye, 6 = sab se aage wala
func wheel(i: int, push: float) -> void:
	var s: Sprite2D = [t.sprocket, t.road_wheels[0], t.road_wheels[1], t.road_wheels[2], t.road_wheels[3], t.road_wheels[4], t.idler][i]
	if not s.visible:
		return
	t.hurts.gone[String(s.name)] = true
	FX.fling(s, t.terrain, Vector2(push, 120), 0.0, 0.62)
	s.visible = false


## Bara dhamaka ho gaya: ab sab ko pata chalta hai ke tank gaya (inaam, awaz, likhai)
func dead(hold: float, sound: String, pitch := 1.0) -> void:
	boom_at = T
	let_go = T + hold
	burning = true
	t.tracks.snapped = true
	t.tracks._old_travel = INF
	t._fire.modulate.a = 0.0
	t._smoke.modulate.a = 0.0
	t.crew.visible = false
	Sfx.play("kill_" + t.killer, t.global_position, 2.0, randf_range(0.92, 1.0))
	Sfx.play(sound, t.global_position, 2.0, pitch)
	FX.screen_flash(Color(1, 0.9, 0.7, 0.42), 0.10)
	FX.shake(1.0)
	Game.vibrate(350)
	FX.slowmo(0.4, 0.5)
	t.died.emit()


func start_spit() -> void:
	spit = FX.stream("spark", maxi(int(60 * _q), 16), 0.85, Color(1, 0.8, 0.35), 260.0, 620.0, Vector2(0, 420), 0.42, 0.12, true)
	spit.direction = Vector2.UP
	spit.spread = 13
	spit.angle_max = 0.0
	spit.angular_velocity_min = 0.0
	spit.angular_velocity_max = 0.0
	spit.particle_flag_align_y = true
	spit.color_ramp = FX.cached_ramp("spit", [Color(1, 0.98, 0.85, 0.9), Color(1, 0.72, 0.22, 0.95), Color(0.9, 0.25, 0.04, 0)])
	spit.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spit.emission_rect_extents = Vector2(4, 8)
	front.add_child(spit)


func start_smoke(at_: Vector2, thick := 1.0) -> void:
	smoke_at = at_
	if smoke:
		smoke.queue_free()
	smoke = FX.stream("smoke", maxi(int(44 * thick * _q), 14), 4.2, Color.WHITE, 30.0, 92.0, Vector2(15, -20), 0.10, 1.10 * thick)
	smoke.color_ramp = FX.cached_ramp("wreck", [Color(0.55, 0.20, 0.05, 0.0), Color(0.16, 0.10, 0.07, 0.85), Color(0.09, 0.085, 0.08, 0.80), Color(0.17, 0.16, 0.155, 0.42), Color(0.3, 0.29, 0.28, 0)])
	smoke.direction = Vector2(0.10, -1)
	smoke.spread = 13
	smoke.lifetime_randomness = 0.4
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(10, 4)
	back.add_child(smoke)
	back.move_child(smoke, 0)


## Camera manzar par (nishana lagane ke waqt nahi)
func _look(p: Vector2, zoom: float, speed := 3.0) -> void:
	if T < let_go and main.state in [main.State.FLY, main.State.ENEMY] and not main._hold and not is_instance_valid(main.watching) and not main.viewing:
		main.camera.look_at_point(p, zoom, speed)


# ------------------------------------------------------------- HAR FRAME
func _process(d: float) -> void:
	if _over:
		return
	d = minf(d, 0.05)
	T += d
	match kind:
		2: _jet_then_boom(d)
		3: _turret_off(d)
		4: _in_two(d)
		_: _crew_out(d)
	if boom_at == INF:                       # tank ka apna dhuan halka, taake sirf yeh manzar nazar aye
		t._smoke.modulate.a = move_toward(t._smoke.modulate.a, 0.0, d * 1.6)
	if T >= let_go:
		_release()
	if T > boom_at + OUT and not done.has("out"):      # aag bujh gayi, sirf halka dhuan
		done["out"] = true
		burning = false
		for j: Jet in jets.values():
			j.want = 0.0
			j.rate = 0.4
		if smoke:
			smoke.emitting = false
		want_lamp = 0.0
		want_ember = [0.0, 0.0, 0.0, 0.0]
		t._smoke.modulate.a = 0.6
	for i in 4:
		embers[i].w = lerpf(embers[i].w, want_ember[i], 1.0 - exp(-2.2 * d))
	soot = lerpf(soot, want_soot, 1.0 - exp(-7.0 * d))
	lamp.z = lerpf(lamp.z, want_lamp * randf_range(0.86, 1.14), 1.0 - exp(-14.0 * d))
	var e := PackedVector4Array()
	var hot := false
	for i in 4:
		var a := embers[i]
		a.w *= 0.90 + 0.10 * sin(T * 11.0 + i * 2.0)
		e.append(a)
		hot = hot or embers[i].w > 0.01
	for m in mats:
		m.set_shader_parameter("ember", e)
		m.set_shader_parameter("embers", 4 if hot else 0)
		m.set_shader_parameter("now", T)
		m.set_shader_parameter("soot", soot)
		m.set_shader_parameter("lamp", lamp)
	if smoke:
		smoke.position = rp(smoke_at.x, smoke_at.y)
	t.rig.position.y = move_toward(t.rig.position.y, drop, d * 60.0)
	if tremble > 0.0:
		t._bob_v += randf_range(-1, 1) * 160.0 * tremble
		t._pitch_v += randf_range(-1, 1) * 0.10 * tremble
	for s in men:
		if is_instance_valid(s):
			s.walk(d)


# ------------------------------------------------------------- 2. TOP SE LAMBA SHOLA, PHIR BOOM
func _jet_then_boom(d: float) -> void:
	var top := roof()
	var before := boom_at == INF
	var main_jet := jet("top", 420.0, 215.0, 0.085)
	main_jet.position = top if before else t.turret_pivot.to_global(Vector2(-10, -28) if odd else Vector2(-60, -72))
	main_jet.rotation = 0.05 + sin(T * 0.7) * 0.02
	var rear := jet("rear", 96.0, 56.0, 0.14)
	rear.position = t.turret_pivot.to_global(Vector2(-262, -38) if odd else Vector2(-250, -110))
	rear.rotation = 0.95 * t.facing
	var deck := jet("deck", 96.0, 58.0, 0.16)
	deck.position = rp(-410, -244) if odd else rp(-392, -286)
	deck.rotation = 0.12
	var mouth := jet("mouth", 92.0, 42.0, 0.13, true)
	mouth.position = t.muzzle_pos()
	mouth.rotation = t.aim_dir().angle() + PI * 0.5
	if once("wisp", 0.35):
		start_smoke(Vector2(-37, -400) if odd else Vector2(-100, -470), 0.55)
	if once("open", 0.55):
		t.crew.set_process(false)
		Sfx.play("hatch", top, -2.0)
	if done.has("open") and before:        # dhakkan jhatke se khulta hai
		t.crew.visible = true
		t.crew._lid = minf(1.0, (T - 0.55) * 4.0)
		t.crew._up = 0.0
		t.crew._pose()
	if once("crack", 0.7): want_ember = [0.35, 0.6, 0.2, 0.0]
	if once("lick", 1.2):
		main_jet.rate = 0.12
		main_jet.want = 0.13
		Sfx.play("cookoff", top, 2.0)
	if once("grow", 2.2):
		main_jet.rate = 0.105
		main_jet.want = 0.62
		want_ember = [0.7, 0.9, 0.5, 0.0]
	if once("rear", 3.0):
		rear.rate = 0.5
		rear.want = 0.8
	if once("deck", 3.7):
		deck.rate = 0.5
		deck.want = 0.8
	if once("full", 5.0):
		main_jet.rate = 0.26
		main_jet.want = 1.0
	if once("mouth", 5.3):
		mouth.rate = 0.9
		mouth.want = 0.9
		want_ember = [1.0, 1.0, 1.0, 0.6]
	if before:
		var k := main_jet.power
		want_lamp = k * 1.25
		tremble = k * 0.55
		want_soot = k * 0.30
		if smoke:
			smoke_at.y = (-400.0 if odd else -470.0) - k * 1500.0
			smoke.emission_rect_extents = Vector2(12 + 26 * k, 6 + k * 60.0)
			smoke.scale_amount_max = 0.6 + k * 0.95
			smoke.scale_amount_min = smoke.scale_amount_max * 0.7
		if k > 0.05 and spit == null:
			start_spit()
		if spit:
			spit.position = top + Vector2(0, -6)
			spit.initial_velocity_max = 260.0 + 620.0 * k
			spit.initial_velocity_min = 120.0 + 260.0 * k
			spit.modulate.a = clampf(k * 4.0, 0.0, 1.0)
		if k > 0.25 and randf() < d * 0.75:
			chunk(top, Vector2(randf_range(-150, 150), -randf_range(260, 420)), randf_range(0.4, 0.8))
		if k > 0.45 and randf() < d * 6.0:  # andar ke round phat rahe hain
			FX.tracer(top, top + Vector2.from_angle(randf_range(-2.7, -0.45)) * 520.0, Color(1, 0.8, 0.4))
			Sfx.play("bullet", top, -9.0, randf_range(0.7, 1.0))
			t._pitch_v += randf_range(-0.12, 0.12)
		FX.shake(k * d * 3.0)
		_look(t.position + Vector2(0, -60.0 - 120.0 * k), lerpf(1.7, 1.12, smoothstep(0.1, 0.9, k)), 2.5)
	if once("pinch", 7.5):                  # aag andar khinchti hai
		main_jet.rate = 3.2
		main_jet.want = 0.16
		for j: Jet in [rear, deck, mouth]:
			j.want = 0.08
			j.rate = 3.0
	if once("boom", 7.85):
		var c := t.turret_pivot.to_global(Vector2(-60, -90))
		main_jet.rate = 9.0
		main_jet.want = 0.0
		for j: Jet in [rear, deck, mouth]:
			j.want = 0.0
		if spit:
			spit.emitting = false
		dead(2.6, "heli_boom", 0.82)
		blast(c, 1.75, 8, 11)
		t.toss(70.0)
		throw(["Cupola", "Scope", "Top", "Dish"], Vector2(-30, -330))
		throw(["Launch", "Basket", "Antenna"], Vector2(120, -180))
		throw(["Box", "Skirt2", "Skirt5" if odd else "Skirt4", "MudR"], Vector2(60, -60))
		wheel(3, -120.0)
		var h := t.hurts
		h.stamp(t._parts["Turret"], "bite", 1.9, Vector2(-120, -430))
		h.stamp(t._parts["Turret"], "bite", 1.5, Vector2(20, -430))
		h.stamp(t._parts["Turret"], "hole_big", 1.2, Vector2(-60, -350))
		h.stamp(t._parts["Skirt4" if odd else "Hull"], "hole_big", 1.0, Vector2(140, -150) if odd else Vector2(-20, -240))
		want_soot = 0.80
		want_ember = [0.7, 0.8, 0.4, 0.2]
		tremble = 0.0
		want_lamp = 0.8
		start_smoke(Vector2(-40, -330) if odd else Vector2(-80, -365), 1.2)
		t.rig.modulate = Color(0.82, 0.8, 0.78)
	if boom_at < INF:
		var q := T - boom_at
		t.elevation = move_toward(t.elevation, -7.0, d * (4.0 + q * 60.0))      # barrel jhuk gaya
		if once("b2", boom_at + 0.35):
			blast(rp(-380, -270), 0.7, 3, 3)
			Sfx.play("explosion", rp(-380, -270), -4.0)
		if once("fire2", boom_at + 1.75):
			main_jet.rate = 0.6
			main_jet.want = 0.24
			deck.rate = 0.6
			deck.want = 0.7
			want_lamp = 0.5
		if once("cool", boom_at + 2.0): want_ember = [0.35, 0.4, 0.2, 0.0]
		_look(t.position + Vector2(0, -110), 1.2)


# ------------------------------------------------------------- 3. TURRET HAWA MEIN
## Turret kahan giray: wahan koi aur tank ya base na ho
func _clear_side() -> float:
	for s: float in [-1.0, 1.0]:            # pehle tank ke peeche ki taraf
		var x := t.position.x + s * t.facing * 210.0
		var free := x > Terrain.X0 + 260.0 and x < Terrain.width + Terrain.PAD - 260.0
		for o: Node2D in main._tanks() + main.foes:
			if is_instance_valid(o) and o != t and o.alive and o is not Heli:
				var at_x: float = main.spot_of(o).x
				free = free and absf(at_x - x) > (330.0 if o is EnemyBase and o is not Squad else 170.0)
		if free:
			return s * t.facing
	return 0.0


func _turret_off(d: float) -> void:
	var ring := rp(-30, -262) if odd else rp(-30, -286)
	var j := jet("ring", 190.0, 120.0, 0.34)
	j.position = ring
	if once("crack", 0.1):
		want_ember = [0.5, 0.9, 0.3, 0.6]
		want_lamp = 0.7
		tremble = 0.5
	if once("hiss", 0.25):
		start_smoke(Vector2(-40, -270) if odd else Vector2(-40, -300), 0.6)
		var slit := jet("slit", 60.0, 30.0, 0.3, true)
		slit.position = rp(180, -256) if odd else rp(120, -290)
		slit.want = 1.0
		slit.rate = 5.0
		slit.rotation = 0.5 * t.facing
		Sfx.play("rpg", ring, -6.0, 0.7)
	if once("boom", 0.85):
		tremble = 0.0
		jets.slit.want = 0.0
		jets.slit.rate = 9.0
		var way := _clear_side()
		_lift(1)
		fly_v = Vector2((100.0 if way != 0.0 else 0.0) * way, -665.0)
		fly_w = 0.46 * t.facing
		dead(3.4, "heli_boom2", 0.8)
		blast(ring + Vector2(0, -6), 1.45, 7, 9)
		throw(["Antenna", "Launch", "Basket", "Box", "Skirt1", "Skirt5"], Vector2(0, -120))
		wheel(5, -90.0)
		t._bob_v += 420.0
		t.hurts.stamp(t._parts["Hull"], "scorch_big", 1.6, Vector2(-20, -250))
		want_soot = 0.8
		want_lamp = 1.1
		j.power = 0.8
		j.want = 1.0
		j.rate = 3.0
		want_ember = [0.4, 1.0, 0.5, 0.7]
		t.rig.modulate = Color(0.85, 0.82, 0.8)
	if fly == null:
		_look(t.position + Vector2(-20, -70), 1.5, 4.0)
		return
	var ground: float = t.terrain.height_at(fly.position.x)
	if once("tail", boom_at + 1.8):
		tail.emitting = false
	if fly_down < 0.0:
		fly_v.y += 640.0 * d
		fly.position += fly_v * d
		fly_a += fly_w * d
		fly_w *= exp(-0.25 * d)
		fly.rotation = fly_a
		if fly_v.y > 0.0 and fly.position.y >= ground - 24.0:
			fly.position.y = ground - 24.0
			fly_down = T
			fly.set_meta("vy", -0.16 * fly_v.y)
			Sfx.play("land_heavy", fly.position, 5.0)
			Sfx.play("collapse", fly.position, 2.0)
			FX.shake(0.95)
			Game.vibrate(160)
			t.terrain.crater(Vector2(fly.position.x, ground), 20.0)
			for i in 6:
				FX.dust(Vector2(fly.position.x + (i - 3) * 19.0, ground - 6.0), 12, t.terrain.map.dust)
			FX.sparks(fly.position + Vector2(0, 12), Vector2.UP, 24, 420.0)
	else:                                    # wazni: ek chhota uchaal, phir zameen ke sath lait jata hai
		var vy: float = fly.get_meta("vy") + 640.0 * d
		fly.position.y += vy * d
		fly.position.x += fly_v.x * 0.5 * exp(-(T - fly_down) * 4.0) * d
		var low := ground - 20.0
		if fly.position.y > low or absf(vy) < 1.0 and T - fly_down > 1.0:
			fly.position.y = low
			vy = -vy * 0.25 if vy > 60.0 else 0.0
		fly.set_meta("vy", vy)
		var slope := atan2(t.terrain.height_at(fly.position.x + 30.0) - t.terrain.height_at(fly.position.x - 30.0), 60.0)
		fly_a = lerp_angle(fly_a, slope + 0.05 * t.facing, 1.0 - exp(-7.0 * d))
		fly.rotation = fly_a
		t.elevation = move_toward(t.elevation, 0.0, d * 60.0)
		if once("burn", fly_down + 0.3):
			var tur := jet("tur", 62.0, 44.0, 0.3)
			tur.want = 0.8
			tur.rate = 0.8
		if jets.has("tur"):
			jets.tur.position = fly.position + Vector2(-10 * t.facing, -8)
	if once("calm", boom_at + 0.9):
		j.rate = 0.5
		j.want = 0.42
		want_lamp = 0.6
		start_smoke(Vector2(-40, -270) if odd else Vector2(-40, -300), 1.15)
	if once("b2", boom_at + 3.3):
		blast(rp(-390, -240), 0.6, 3, 2)
		Sfx.play("explosion", rp(-390, -240), -5.0)
	var span: float = maxf(t.position.y - fly.position.y, 0.0)
	_look(Vector2(lerpf(t.position.x, fly.position.x, 0.5), t.position.y - 60.0 - span * 0.5), clampf(430.0 / (span + 190.0), 0.8, 1.45), 6.0 if fly_down < 0.0 else 2.5)


## Turret ko tank se alag karna (rukh qaim rehta hai)
func _lift(z: int) -> void:
	var c := t.turret_pivot.global_position + Vector2(0, -18)
	var was := t.turret_pivot.transform
	fly = Node2D.new()
	t.get_parent().add_child(fly)
	fly.z_index = z
	fly.position = c
	var h := Node2D.new()
	fly.add_child(h)
	h.transform = Transform2D(0.0, c).affine_inverse() * t.body.global_transform
	t.turret_pivot.reparent(h, false)
	t.turret_pivot.transform = was
	t._base.erase(t.turret_pivot)
	if z > 0:                                # urte hue peeche jalta dhuan
		var p := _trail(fly, 17.0, 0.95)
		p.position = Vector2(0, 12)
		p.emitting = true
		tail = p


# ------------------------------------------------------------- 4. DO TUKRE
func _in_two(d: float) -> void:
	if once("crack", 0.0):
		embers[1] = Vector4(0, -210, 240, 0.4)
		want_ember = [0.0, 1.0, 0.0, 0.0]
		want_lamp = 0.5
	if once("boom", 0.30):
		var mid := rp(0, -150)
		_split()
		dead(3.2, "heli_boom", 0.9)
		blast(mid, 1.4, 8, 8, 1)
		t.terrain.crater(Vector2(mid.x, t.terrain.height_at(mid.x)), 36.0)
		want_soot = 0.72
		want_lamp = 1.2
		lamp = Vector3(0, -160, 1.2)
		want_ember = [0.5, 0.8, 0.3, 0.3]
	if halves.is_empty():
		_look(t.position + Vector2(-20, -70), 1.5, 4.0)
		return
	var q := T - boom_at
	var x := halves[0].home.origin.x
	var j := jet("gap", 150.0, 110.0, 0.30)
	j.position = Vector2(x, t.terrain.height_at(x) - 4.0)
	var j2 := jet("gap2", 70.0, 90.0, 0.42, true)
	j2.position = j.position + Vector2(4, 3)
	if once("burn", boom_at + 0.25):
		j.rate = 2.0
		j.want = 0.85
		j2.rate = 1.2
		j2.want = 0.7
		start_smoke(Vector2(0, -120), 1.2)
	if q > 0.25:
		want_lamp = 0.75
	# turret beech mein girta hai aur agle tukre par tik jata hai
	fly_v.y += 640.0 * d
	fly.position += fly_v * d
	var f := halves[1]
	var rest: Vector2 = f.transform * (Vector2(110, -330) if odd else Vector2(120, -372))
	if fly_v.y > 0.0 and fly.position.y > rest.y:
		if fly_down < 0.0:
			fly_down = T
			Sfx.play("land_heavy", fly.position, 3.0)
			FX.shake(0.5)
			FX.sparks(fly.position, Vector2.UP, 16, 380.0)
		fly.position.y = rest.y
		fly_v.y = -fly_v.y * 0.15 if fly_v.y > 80.0 else 0.0
	if fly_down > 0.0:
		fly.position.x = lerpf(fly.position.x, rest.x, 1.0 - exp(-6.0 * d))
		fly_a = lerp_angle(fly_a, f.ang * -t.facing, 1.0 - exp(-7.0 * d))
	else:
		fly_a += fly_w * d
	fly.rotation = fly_a
	t.elevation = move_toward(t.elevation, -3.0 if fly_down > 0.0 else 20.0, d * 40.0)
	if once("b2", boom_at + 1.5):
		blast(halves[0].transform * Vector2(-390, -250), 0.95, 5, 6)
		Sfx.play("heli_boom2", t.global_position, 0.0)
		FX.shake(0.7)
		halves[0].w = -1.1
		halves[0].v = Vector2(12.0 * -t.facing, -60)
	if once("b3", boom_at + 1.7):
		var eng := jet("eng", 100.0, 62.0, 0.26)
		eng.want = 0.8
		eng.rate = 1.5
	if jets.has("eng"):
		jets.eng.position = halves[0].transform * (Vector2(-400, -230) if odd else Vector2(-400, -262))
	_look(t.position + Vector2(0, -80), 1.45, 3.5)


func _split() -> void:
	throw(["Skirt2", "Skirt3", "Skirt4", "Box", "Launch", "Basket", "Antenna", "Headlight"], Vector2(0, -140))
	wheel(3, 150.0)
	wheel(2, 170.0)
	wheel(4, -170.0)
	_lift(0)
	fly_v = Vector2(14.0 * t.facing, -250.0)
	fly_w = -0.25 * t.facing
	var whole: Array[Node2D] = [t._parts["Chassis"], t.tracks]
	whole.append_array(t.road_wheels)
	for n: String in ["Sprocket", "Idler", "MudR", "Fuel", "Hull", "MudF", "Engine", "Spade", "Skirt1", "Skirt5", "Nose"]:
		whole.append(t._parts[n])
	for side: float in [-1.0, 1.0]:
		var h := Half.new()
		h.side = side
		h.terrain = t.terrain
		h.home = t.rig.global_transform
		h.pivot = Vector2((290.0 if odd else 256.0) * side, 0)
		h.v = Vector2(46.0 * side * t.facing, -150.0)
		h.w = -1.6
		h.goal = 0.27 if side < 0.0 else 0.24
		t.get_parent().add_child(h)
		t.get_parent().move_child(h, t.get_index())
		h.transform = h.home
		halves.append(h)
		for n in whole:
			if not n.visible:
				continue
			var x := t.rig.global_transform.affine_inverse() * n.global_transform
			var k: Node2D
			if n == t.tracks:
				k = Node2D.new()
				k.set_script(t.tracks.get_script())
				for v: String in ["atlas", "region", "travel", "missing"]:
					k.set(v, t.tracks.get(v))
				k.circles = t.tracks.circles.duplicate()
			else:
				var bx := x * Rect2(n.offset, n.region_rect.size)
				if bx.end.x < -40.0 and side > 0.0 or bx.position.x > 40.0 and side < 0.0:
					continue
				k = Sprite2D.new()
				for v: String in ["texture", "region_enabled", "region_rect", "centered", "offset"]:
					k.set(v, n.get(v))
			var m := TankDamage.new_material() if n.material == null else n.material.duplicate() as ShaderMaterial
			m.set_shader_parameter("cut", Vector3(0.0, side, 1.0))
			if m.shader != SH:
				_dress(n, m)
			else:
				mats.append(m)
			k.material = m
			h.add_child(k)
			k.transform = x
	t.rig.visible = false


# ------------------------------------------------------------- 5. CREW BHAGTI HAI, PHIR EK KE BAAD EK DHAMAKA
func _crew_out(d: float) -> void:
	var deck := jet("deck", 135.0, 74.0, 0.22)
	deck.position = rp(-410, -226) if odd else rp(-400, -262)
	if once("fire", 0.15):
		deck.rate = 0.35
		deck.want = 0.45
		want_ember = [0.0, 0.25, 0.9, 0.0]
		start_smoke(Vector2(-400, -290), 0.9)
		want_lamp = 0.35
		lamp = Vector3(-400, -300, 0.2)
		burning = true
	for i in 3:                              # teen aadmi: dhakkan se nikal kar kood jate hain
		var a := 0.7 + i * 0.78
		if once("up%d" % i, a):
			t.crew.set_process(false)
			t.crew._up = 0.0
			if i == 0:
				Sfx.play("hatch", t.position, -3.0)
		if T > a and T < a + 0.42 and boom_at == INF:
			t.crew.visible = true
			t.crew._lid = 1.0 if i > 0 else minf((T - a) * 6.0, 1.0)
			t.crew._up = clampf((T - a - 0.08) / 0.32, 0.0, 1.0)
			t.crew._pose()
		if once("out%d" % i, a + 0.42):
			t.crew._up = 0.0
			t.crew._pose()
			_man_out(i)
	if T > 3.2 and boom_at == INF:
		deck.want = 0.9
		want_ember = [0.3, 0.7, 1.0, 0.4]
		tremble = 0.35
		want_lamp = 0.7
	const CHAIN := [[3.9, -400, -245, 0.75], [4.25, -190, -200, 0.65], [4.6, 90, -210, 0.7], [4.95, 330, -190, 0.75]]
	for i in 4:                              # peeche se aage: ek, do, teen, char
		var o: Array = CHAIN[i]
		if once("c%d" % i, o[0]):
			blast(rp(o[1], o[2]), o[3], 4, 3)
			Sfx.play("explosion", rp(o[1], o[2]), 1.0, 0.95 + i * 0.05)
			FX.shake(0.55)
			Game.vibrate(90)
			t._pitch_v += [-0.5, -0.2, 0.3, 0.6][i]
			t._bob_v -= 90.0
			throw([["Engine", "Fuel", "MudR", "Skirt1"], ["Skirt2", "Box", "Basket"], ["Skirt4", "Skirt3"], ["Skirt5", "MudF", "Headlight"]][i], Vector2([90, 40, -40, -110][i] * -t.facing, -80))
			want_soot = 0.25 + i * 0.12
			for s in men:
				if is_instance_valid(s):
					s.scare(0.9)
	if once("boom", 5.6):
		tremble = 0.0
		dead(2.6, "heli_boom", 0.9)
		blast(rp(-30, -270) if odd else rp(-30, -300), 1.7, 8, 11)
		throw(["Cupola", "Scope", "Top", "Dish", "Launch", "Antenna", "Barrel", "Mantlet", "Nose"], Vector2(0, -260), 0.45)
		t.toss(60.0)
		for i in 7:
			wheel(i, [150, 190, 90, 20, -60, -150, -190][i])
		if t.road_wheels.size() > 5:
			t.road_wheels[5].visible = false
		drop = 9.0 if odd else 13.0
		want_soot = 0.95
		want_ember = [0.8, 0.8, 0.6, 0.5]
		want_lamp = 1.0
		t.rig.modulate = Color(0.82, 0.8, 0.78)
		t.tracks.visible = false
		for i in 14:
			t.throw_link(Vector2(randf_range(-380, 380), -30))
		var h := t.hurts
		h.stamp(t._parts["Turret"], "bite", 1.8, Vector2(60, -420))
		h.stamp(t._parts["Turret"], "hole_big", 1.2, Vector2(-80, -350))
		h.stamp(t._parts["Hull"], "hole_big", 1.0, Vector2(-160, -240))
		h.stamp(t._parts["Hull"], "hole_big", 1.0, Vector2(160, -240))
		for s in men:
			if is_instance_valid(s):
				s.scare(1.6)
	if boom_at < INF:
		if once("fire2", boom_at + 0.5):
			var w := jet("wreck", 120.0, 120.0, 0.36)
			w.rate = 0.8
			w.want = 0.7
			deck.want = 0.5
			start_smoke(Vector2(-40, -330) if odd else Vector2(-40, -360), 1.25)
			want_lamp = 0.6
		if jets.has("wreck"):
			jets.wreck.position = rp(-40, -300) if odd else rp(-40, -330)
		if once("land", boom_at + 0.55):
			Sfx.play("land_heavy", t.position, 4.0)
			Sfx.play("collapse", t.position, 1.0)
			FX.shake(0.6)
			for i in 6:
				FX.dust(t.position + Vector2((i - 3) * 26.0, 2), 10, t.terrain.map.dust)
		if once("cool", boom_at + 2.2):
			want_ember = [0.4, 0.4, 0.3, 0.2]
			for s in men:                      # maidan se bahar bhag jate hain
				if is_instance_valid(s):
					s.post = clampf(s.position.x - t.facing * 700.0, Terrain.X0 + 120.0, Terrain.width + Terrain.PAD - 120.0)
					var tw := s.create_tween()
					tw.tween_interval(1.6)
					tw.tween_property(s, "modulate:a", 0.0, 0.9)
					tw.tween_callback(s.queue_free)
	_look(t.position + Vector2(-30.0 * t.facing, -80), 1.35)


## Ek aadmi dhakkan se kood kar peeche bhagta hai (larta nahi, kisi ka nishana nahi)
func _man_out(i: int) -> void:
	var s := Soldier.new()
	s.facing = -t.facing
	s.setup("red" if main._side(t) == -1 else "olive", "g_smg")
	s.terrain = t.terrain
	t.get_parent().add_child(s)
	s.z_index = 1
	s.position = t.turret_pivot.to_global(Vector2(4, -62) if odd else Vector2(-66, -150))
	s._sit = 0.7
	s._air = Vector2(-t.facing * randf_range(84, 100), -128.0)
	s.post = clampf(t.position.x - t.facing * (350.0 - i * 52.0), Terrain.X0 + 120.0, Terrain.width + Terrain.PAD - 120.0)
	s.pace = 205.0
	men.append(s)
	Sfx.play("land", s.position, -10.0, 1.3)
