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
	"g_sniper": {"fore": Vector2(46, 4), "muzzle": Vector2(182, -8), "rest": Vector2(38, 12), "sound": "sniper", "shots": 1, "gap": 0.5, "damage": 3.0},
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


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if not alive:
		_ragdoll(delta)
	aim = lerp_angle(aim, want_aim, 1.0 - exp(-6.0 * delta))
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-16.0 * delta))
	_scared = maxf(_scared - delta, 0.0)
	_crouch = lerpf(_crouch, 1.0 if _scared > 0.0 else 0.0, 1.0 - exp(-9.0 * delta))
	_pose()


func _pose() -> void:
	var breath := sin(_time * 2.4) * 1.4
	var drop := _crouch * 30.0
	var hip := HIP + Vector2(0, drop)
	var lean := _crouch * 0.35 + 0.05 - _recoil * 0.05
	if not alive:
		lean = sin(_time * 11.0) * 0.4
	# tangein: paon zameen par, ghutne khud murte hain
	_leg("thigh_b", "shin_b", hip + Vector2(5, 0), Vector2(20, -6), 1.0)
	_leg("thigh_f", "shin_f", hip + Vector2(-4, 0), Vector2(-14, -6), 1.0)
	var up := Transform2D(lean, hip)
	_p.torso.position = hip + Vector2(0, breath * 0.4)
	_p.torso.rotation = lean
	var neck := up * (NECK - HIP) + Vector2(0, breath)
	_p.head.position = neck
	_p.head.rotation = lean * 0.4 + clampf(aim * 0.5, -0.4, 0.3)
	var shoulder := up * (SHOULDER - HIP) + Vector2(0, breath)
	var g: Dictionary = GUNS[gun]
	var turn := Transform2D(aim, shoulder)
	var grip: Vector2 = turn * (g.rest + Vector2(-_recoil * 12.0, 0))
	_p.gun.position = grip
	_p.gun.rotation = aim - _recoil * 0.06
	var hold := Transform2D(_p.gun.rotation, grip)
	_arm("arm_f", "fore_f", shoulder + Vector2(-2, 0), grip + hold.basis_xform(Vector2(-2, 7)))
	_arm("arm_b", "fore_b", shoulder + Vector2(7, 2), grip + hold.basis_xform(g.fore * GUN_SCALE))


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
	var d := p - to_global(SHOULDER)
	want_aim = clampf(atan2(d.y, d.x * facing), -1.1, 0.7)


func kick() -> void:
	_recoil = 1.0
	FX.small_flash(muzzle(), Vector2(facing * cos(aim), sin(aim)), 0.34)


func scare(seconds: float) -> void:
	_scared = maxf(_scared, seconds)


## Dhamake ne ura diya
func die(from: Vector2) -> void:
	if not alive:
		return
	alive = false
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
