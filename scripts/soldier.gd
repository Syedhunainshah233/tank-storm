class_name Soldier
extends Node2D
## DUSHMAN SOLDIER: sar, dhar, bazu, tangein aur gun alag alag hisse hain.
## Bazu khud gun ko pakarte hain (IK), saans lete hain, nishana lete hain, fire par jhatka lagta hai.

const ATLAS := preload("res://assets/units/soldiers.png")
const SIZE := 0.2
## fore = doosra haath kahan, muzzle = goli kahan se nikalti hai, rest = grip kandhe se kitni door
const GUNS := {
	"g_rifle": {"fore": Vector2(40, 8), "muzzle": Vector2(132, -8), "rest": Vector2(34, 12), "sound": "rifle", "shots": 4, "gap": 0.13, "damage": 0.5},
	"g_smg": {"fore": Vector2(28, 14), "muzzle": Vector2(68, -7), "rest": Vector2(34, 14), "sound": "rifle", "shots": 6, "gap": 0.08, "damage": 0.3},
	"g_lmg": {"fore": Vector2(30, 16), "muzzle": Vector2(158, -8), "rest": Vector2(34, 12), "sound": "mg", "shots": 8, "gap": 0.08, "damage": 0.45},
	"g_sniper": {"fore": Vector2(46, 4), "muzzle": Vector2(182, -8), "rest": Vector2(38, 12), "sound": "sniper", "shots": 1, "gap": 0.5, "damage": 4.5},
	"g_rpg": {"fore": Vector2(34, 16), "muzzle": Vector2(142, -6), "rest": Vector2(26, 0), "sound": "rpg", "shots": 1, "gap": 0.5, "damage": 0.0},
}
const HIP := Vector2(0, -80)
const SHOULDER := Vector2(4, -146)
const NECK := Vector2(0, -154)
const GUN_SCALE := 0.70

var gun := "g_rifle"
var facing := -1
var alive := true
var aim := 0.0                       # gun ka angle (radian, upar = manfi)
var want_aim := 0.12
var velocity := Vector2.ZERO
var hp := 10.0
var post := 0.0                      # kahan khara hona hai (dasta)
var pace := 170.0
var mark := Color.TRANSPARENT        # sar par chhota nishan: hara = aap ka, narangi = dushman
var prone := false                   # sniper: zameen par lait kar nishana leta hai
var tilt := 0.0                      # pairon ke neeche ki dhalan
var laser := Vector2.INF             # sniper ka laal laser kahan tak (duniya mein)
var ride: Node2D = null              # is tank ya car par baitha hai
var seat := 0
var _sit := 0.0                      # 1 = baitha hua
var _hop := 0.0                      # chhalang: 0 -> 1
var _hop_from := Vector2.ZERO
var _air := Vector2.INF              # tank se kood raha hai: raftaar
var _lie := 0.0                      # 0 = khara, 1 = poora laita hua
var _run := 0.0                      # 0 = khara, 1 = daur raha hai
var _step := 0.0
var _puff := 0.0
var terrain: Node2D
var _spin := 0.0
var _time := randf() * 10.0
var _recoil := 0.0
var _crouch := 0.0
var _scared := 0.0
var _life := 4.0
var _landed := false
var _p := {}


func setup(uniform: String, weapon: String) -> void:
	gun = weapon
	var order := [["arm_b", "arm"], ["fore_b", "fore"], ["thigh_b", "thigh"], ["shin_b", "shin"], ["thigh_f", "thigh"], ["shin_f", "shin"],
		["torso", "torso"], ["head", "head"], ["gun", ""], ["arm_f", "arm"], ["fore_f", "fore"]]
	for o: Array in order:
		var r: Array = UnitArt.MEN[gun if o[0] == "gun" else uniform + "_" + o[1]]
		var s := Sprite2D.new()
		s.texture = ATLAS
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.offset = Vector2(r[4], r[5])
		if String(o[0]).ends_with("_b"):
			s.modulate = Color(0.72, 0.72, 0.74)
		add_child(s)
		_p[o[0]] = s
	(_p.gun as Sprite2D).scale = Vector2.ONE * GUN_SCALE
	scale = Vector2(SIZE * facing, SIZE)


# ------------------------------------------------------------- TANK PAR SAWARI
## Tank ki taraf daurta hai, chhalang laga kar upar baith jata hai. now = pehle se baitha hua
func board(t: Node2D, i: int, now := false) -> void:
	ride = t
	seat = i
	_hop = 1.0 if now else 0.0
	_sit = 1.0 if now else 0.0
	_air = Vector2.INF
	if now:
		_ride(0.0)


func seated() -> bool:
	return ride != null and _hop >= 1.0


## Tank se kood kar zameen par
func leave() -> void:
	if ride == null:
		return
	var v: float = ride.speed if is_instance_valid(ride) else 0.0
	ride = null
	_air = Vector2(v * 0.5 + signf(post - position.x) * randf_range(50.0, 90.0), -randf_range(120.0, 165.0))


func _ride(delta: float) -> void:
	if not is_instance_valid(ride) or not ride.alive:
		leave()
		return
	var to: Vector2 = ride.seat(seat)
	prone = false
	if _hop <= 0.0 and absf(position.x - to.x) > 16.0:          # tank tak daur
		_run = move_toward(_run, 1.0, delta * 5.0)
		position.x = move_toward(position.x, to.x, pace * delta)
		position.y = lerpf(position.y, terrain.height_at(position.x) + 1.0, 1.0 - exp(-22.0 * delta))
		_step += pace * delta / 9.5
		scale.x = SIZE * signf(to.x - position.x)
		rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-12.0 * delta))
		return
	if _hop < 1.0:
		if _hop <= 0.0:
			_hop_from = position
		_hop = minf(_hop + delta / 0.42, 1.0)
		_run = move_toward(_run, 0.0, delta * 4.0)
		position = _hop_from.lerp(to, _hop) + Vector2(0, -26.0 * sin(_hop * PI))
		if _hop >= 1.0:
			ride.rock(position, 0.10)                           # wazan se tank zara sa dabta hai
			Sfx.play("land", position, -16.0, 1.35)
	else:
		position = to
		_run = 0.0
	scale.x = SIZE * facing
	_sit = move_toward(_sit, smoothstep(0.55, 1.0, _hop), delta * 6.0)
	rotation = lerp_angle(rotation, ride.seat_angle(), 1.0 if _hop >= 1.0 else 0.2)


## Hawa mein: wazan se girta hai, zameen par ghutne mor kar rukta hai
func _fall(delta: float) -> void:
	_sit = move_toward(_sit, 0.0, delta * 5.0)
	_air.y += 620.0 * delta
	position += _air * delta
	rotation = lerp_angle(rotation, 0.0, 1.0 - exp(-10.0 * delta))
	var y: float = terrain.height_at(position.x) + 1.0
	if position.y >= y:
		position.y = y
		_air = Vector2.INF
		_scared = maxf(_scared, 0.22)
		FX.dust(position, 3, terrain.map.dust)
		Sfx.play("land", position, -15.0, randf_range(1.25, 1.4))


## Dasta: apni jagah tak daurna. Zameen ke sath upar neeche
func walk(delta: float) -> void:
	if ride != null:
		_ride(delta)
		return
	if _air != Vector2.INF:
		_fall(delta)
		return
	_sit = move_toward(_sit, 0.0, delta * 5.0)
	var gap := post - position.x
	var going := absf(gap) > 3.0
	_run = move_toward(_run, 1.0 if going else 0.0, delta * 5.0)
	if going:
		position.x += signf(gap) * minf(pace * delta, absf(gap))
		_step += pace * delta / 9.5
		scale.x = SIZE * signf(gap)
		_puff -= delta
		if _puff <= 0.0:
			_puff = randf_range(0.16, 0.3)
			FX.dust(position, 1, terrain.map.dust)
	else:
		scale.x = SIZE * facing
	position.y = lerpf(position.y, terrain.height_at(position.x) + 1.0, 1.0 - exp(-22.0 * delta))
	prone = gun == "g_sniper" and not going
	# laita hua: jism zameen ki dhalan ke sath
	var slope := atan2(terrain.height_at(position.x + 16.0) - terrain.height_at(position.x - 16.0), 32.0)
	tilt = clampf(tan(slope), -1.0, 1.0) * signf(scale.x)
	rotation = lerp_angle(rotation, slope * _lie, 1.0 - exp(-12.0 * delta))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if not alive:
		_ragdoll(delta)
	aim = lerp_angle(aim, want_aim, 1.0 - exp(-6.0 * delta))
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-16.0 * delta))
	_scared = maxf(_scared - delta, 0.0)
	_lie = move_toward(_lie, 1.0 if prone and alive else 0.0, delta * 2.6)
	if mark.a > 0.0 or gun == "g_sniper":
		queue_redraw()
	_crouch = lerpf(_crouch, 1.0 if _scared > 0.0 and _lie < 0.5 else 0.0, 1.0 - exp(-9.0 * delta))
	_pose()


func _pose() -> void:
	var breath := sin(_time * 2.4) * 1.4
	var drop := _crouch * 30.0
	var hip := HIP + Vector2(0, drop - absf(sin(_step)) * 7.0 * _run)
	var lean := _crouch * 0.35 + 0.05 - _recoil * 0.05 + _run * 0.26
	var lie := smoothstep(0.0, 1.0, _lie)
	if lie > 0.0:                             # lait jana: jism aage gir kar zameen ke barabar, tangein peeche seedhi
		hip = hip.lerp(Vector2(-58, -17), lie)
		lean = lerpf(lean, 1.33 - _recoil * 0.05, lie)
		breath *= 1.0 - lie * 0.75
	var sit := smoothstep(0.0, 1.0, _sit) if alive else 0.0
	if sit > 0.0:                             # tank par baitha: kamar seedhi, tangein latakti hui
		hip = hip.lerp(Vector2(-8, -16), sit)
		lean = lerpf(lean, 0.10 + sin(_time * 3.1) * 0.02, sit)
	if not alive:
		lean = sin(_time * 11.0) * 0.4
	# tangein: paon zameen par, ghutne khud murte hain
	_leg("thigh_b", "shin_b", hip + Vector2(5, 0), Vector2(20, -6 + 20.0 * tilt).lerp(_foot(_step), _run).lerp(Vector2(-133, -9), lie).lerp(Vector2(34, 26), sit), 1.0)
	_leg("thigh_f", "shin_f", hip + Vector2(-4, 0), Vector2(-14, -6 - 14.0 * tilt).lerp(_foot(_step + PI), _run).lerp(Vector2(-126, -4), lie).lerp(Vector2(26, 32), sit), 1.0)
	var up := Transform2D(lean, hip)
	_p.torso.position = hip + Vector2(0, breath * 0.4)
	_p.torso.rotation = lean
	var neck := up * (NECK - HIP) + Vector2(0, breath)
	_p.head.position = neck
	_p.head.rotation = lerpf(lean * 0.4, 0.16, lie) + clampf(aim * 0.5, -0.4, 0.3)
	var shoulder := up * (SHOULDER - HIP) + Vector2(0, breath)
	var g: Dictionary = GUNS[gun]
	var turn := Transform2D(aim, shoulder)
	var grip: Vector2 = turn * (g.rest + Vector2(-_recoil * 12.0, 0))
	_p.gun.position = grip
	_p.gun.rotation = aim - _recoil * 0.06
	var hold := Transform2D(_p.gun.rotation, grip)
	_arm("arm_f", "fore_f", shoulder + Vector2(-2, 0), grip + hold.basis_xform(Vector2(-2, 7)))
	_arm("arm_b", "fore_b", shoulder + Vector2(7, 2), grip + hold.basis_xform(g.fore * GUN_SCALE))


## Daurte hue paon ka chakkar: zameen par peeche, hawa mein aage
func _foot(a: float) -> Vector2:
	return Vector2(cos(a) * 34.0 + 4.0, -6.0 - maxf(-sin(a), 0.0) * 30.0)


## Do hisson wala bazu jo haath ko thik jagah pohanchata hai
func _arm(up: String, low: String, from: Vector2, to: Vector2) -> void:
	var a := 27.0
	var b := 31.0
	var d := clampf(from.distance_to(to), 8.0, a + b - 0.5)
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var ang := (to - from).angle() + bend
	if not alive:
		ang = 1.2 + sin(_time * 14.0 + a) * 1.3
	var elbow := from + Vector2.from_angle(ang) * a
	_p[up].position = from
	_p[up].rotation = ang - PI * 0.5
	_p[low].position = elbow
	_p[low].rotation = (to - elbow).angle() if alive else ang - 0.6


func _leg(up: String, low: String, from: Vector2, foot: Vector2, side: float) -> void:
	var a := 34.0
	var b := 44.0
	var to := foot
	var d := clampf(from.distance_to(to), 12.0, a + b - 0.5)
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var ang := (to - from).angle() - bend * side
	if not alive:
		ang = PI * 0.5 + sin(_time * 12.0 + from.x) * 0.8
	var knee := from + Vector2.from_angle(ang) * a
	_p[up].position = from
	_p[up].rotation = ang - PI * 0.5
	_p[low].position = knee
	_p[low].rotation = ((to - knee).angle() if alive else ang + 0.5) - PI * 0.5


## Duniya mein goli kahan se nikalti hai
func muzzle() -> Vector2:
	return (_p.gun as Sprite2D).to_global(GUNS[gun].muzzle)


func look_at_point(p: Vector2) -> void:
	var d := to_local(p) - (Vector2(5, -31) if _lie > 0.5 else SHOULDER)
	want_aim = clampf(d.angle(), -1.1, 0.7) if _lie < 0.5 else clampf(d.angle(), -0.55, 0.22)


func kick() -> void:
	_recoil = 1.0
	FX.small_flash(muzzle(), Vector2(facing * cos(aim), sin(aim)), 0.34)


func scare(seconds: float) -> void:
	_scared = maxf(_scared, seconds)


## Jism ka dabba (duniya ke hisab se): khara = lamba, laita hua = chaura
func body_box() -> Rect2:
	return Rect2(-30, -15, 56, 17) if _lie > 0.5 else Rect2(-11, -36, 22, 38)


## Dhamake ne ura diya
func die(from: Vector2) -> void:
	if not alive:
		return
	alive = false
	ride = null
	laser = Vector2.INF
	var out := (global_position + Vector2(0, -20) - from).normalized()
	velocity = Vector2(out.x * randf_range(120, 260), -randf_range(190, 340))
	_spin = signf(velocity.x) * randf_range(5.0, 10.0)
	z_index = 1


func _ragdoll(delta: float) -> void:
	if not _landed:
		velocity.y += 720.0 * delta
		position += velocity * delta
		rotation += _spin * delta
		var ground: float = terrain.height_at(global_position.x) if terrain else 0.0
		if global_position.y > ground - 4.0 and velocity.y > 0.0:
			global_position.y = ground - 4.0
			velocity = Vector2(velocity.x * 0.45, -velocity.y * 0.25)
			_spin *= 0.4
			FX.dust(global_position, 4, terrain.map.dust if terrain else "bd9160")
			if absf(velocity.y) < 45.0:
				_landed = true
				rotation = signf(velocity.x if velocity.x != 0.0 else 1.0) * PI * 0.5
	else:
		_time = 1.0
	_life -= delta
	modulate.a = clampf(_life, 0.0, 1.0)
	if _life <= 0.0:
		queue_free()


## Sar par chhota teer (hara = aap ka soldier). Sniper ka laser aur scope ki chamak
func _draw() -> void:
	if not alive:
		return
	if mark.a > 0.0:
		var y := lerpf(-246.0, -112.0, _lie) + sin(_time * 3.0) * 5.0
		draw_primitive(PackedVector2Array([Vector2(-27, y - 14), Vector2(27, y - 14), Vector2(0, y + 22)]), PackedColorArray([mark, mark, mark]), PackedVector2Array())
	if laser != Vector2.INF:
		var a := to_local(muzzle())
		var b := to_local(laser)
		var glow := 0.55 + 0.25 * sin(_time * 40.0)
		draw_line(a, b, Color(1.0, 0.18, 0.12, glow * 0.35), 16.0)
		draw_line(a, b, Color(1.0, 0.35, 0.25, glow), 5.0)
		draw_circle(b, 16.0, Color(1.0, 0.3, 0.2, glow))
