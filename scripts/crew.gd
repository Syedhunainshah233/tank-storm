class_name Crew
extends Node2D
## COMMANDER: apni bari mein turret ka darwaza khol kar bahar nikalta hai, doorbeen se dekhta hai,
## fire ke baad andar chala jata hai aur darwaza band. Turret ke peeche banta hai, is liye neeche ka hissa khud chhup jata hai.

const ATLAS := preload("res://assets/units/soldiers.png")
const BITS := preload("res://assets/units/crew.png")
const DOWN := 92.0                   # andar: itna neeche
var tank: Tank
var out := false                     # bahar aana hai?
var _up := 0.0                       # 0 = andar, 1 = bahar
var _lid := 0.0                      # 0 = band, 1 = khula
var _time := randf() * 9.0
var _duck := 0.0
var _p := {}
var _man: Node2D
var _cover: Sprite2D


func setup(t: Tank, uniform: String) -> void:
	tank = t
	if _man:
		_man.queue_free()
		_cover.queue_free()
		_p.clear()
	_cover = _bit(Rect2(0, 0, 250, 96), Vector2(32, 68))     # darwaza: cupola ke peeche hinge
	_cover.position = Vector2(-120, -186)
	add_child(_cover)
	_man = Node2D.new()
	_man.scale = Vector2.ONE * 1.16
	add_child(_man)
	for o: Array in [["arm_b", "arm"], ["fore_b", "fore"], ["torso", "torso"], ["head", "head"], ["glass", ""], ["arm", "arm"], ["fore", "fore"]]:
		if o[0] == "glass":
			var g := _bit(Rect2(256, 0, 128, 96), Vector2(24, 48))
			_man.add_child(g)
			_p.glass = g
			continue
		var r: Array = UnitArt.MEN[uniform + "_" + o[1]]
		var s := Sprite2D.new()
		s.texture = ATLAS
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.offset = Vector2(r[4], r[5])
		if String(o[0]).ends_with("_b"):
			s.modulate = Color(0.7, 0.7, 0.72)
		_man.add_child(s)
		_p[o[0]] = s
	_pose()


## yes = darwaza khol kar bahar, no = andar
func show_up(yes: bool) -> void:
	if yes and not tank.alive:
		return
	if out != yes:
		out = yes
		Sfx.play("hatch", tank.global_position, -9.0 if yes else -7.0, 1.0 if yes else 0.88)


## Fire ya chot: ek dam jhuk jata hai
func duck(amount := 1.0) -> void:
	_duck = maxf(_duck, amount)


func _process(delta: float) -> void:
	_time += delta
	_duck = move_toward(_duck, 0.0, delta * 1.5)
	if out:                               # pehle darwaza, phir commander
		_lid = move_toward(_lid, 1.0, delta * 3.2)
		if _lid > 0.7:
			_up = move_toward(_up, 1.0, delta * 1.9)
	else:                                 # pehle commander andar, phir darwaza
		_up = move_toward(_up, 0.0, delta * 2.6)
		if _up < 0.25:
			_lid = move_toward(_lid, 0.0, delta * 3.6)
	visible = _lid > 0.0
	if visible:
		_pose()


func _pose() -> void:
	var k := smoothstep(0.0, 1.0, _up)
	_cover.rotation = -1.95 * _lid * _lid * (3.0 - 2.0 * _lid)
	_man.visible = _up > 0.02
	var low := clampf(_duck, 0.0, 1.0) * 46.0
	_man.position = Vector2(-66, -148 + DOWN * (1.0 - k) + low + sin(_time * 2.2) * 1.4)
	var lean := 0.06 + sin(_time * 0.9) * 0.03 - tank._pitch * 0.5
	_p.torso.position = Vector2.ZERO
	_p.torso.rotation = lean
	# kabhi doorbeen se dekhta hai, kabhi haath se ishara
	var look := 1.0 if fmod(_time, 7.0) < 4.6 else 0.0
	_p.glass.set_meta("k", lerpf(_p.glass.get_meta("k", 1.0), look, 0.12))
	var g: float = _p.glass.get_meta("k")
	var neck := Vector2(3, -78).rotated(lean)
	_p.head.position = neck
	_p.head.rotation = -deg_to_rad(tank.elevation) * 0.28 + sin(_time * 0.7) * 0.06
	var eye := neck + Vector2(24, -30).rotated(_p.head.rotation)
	_p.glass.position = eye.lerp(neck + Vector2(20, 14), 1.0 - g)
	_p.glass.rotation = _p.head.rotation + (1.0 - g) * 0.9
	var point := Vector2(66, -84 + sin(_time * 5.0) * 3.0)
	_arm("arm", "fore", Vector2(-4, -68).rotated(lean), _p.glass.position + Vector2(6, 10))
	_arm("arm_b", "fore_b", Vector2(8, -66).rotated(lean), (_p.glass.position + Vector2(10, 8)).lerp(point, 1.0 - g))


func _arm(up: String, low: String, from: Vector2, to: Vector2) -> void:
	const A := 27.0
	const B := 31.0
	var d := clampf(from.distance_to(to), 8.0, A + B - 0.5)
	var ang := (to - from).angle() + acos(clampf((A * A + d * d - B * B) / (2.0 * A * d), -1.0, 1.0))
	var elbow := from + Vector2.from_angle(ang) * A
	_p[up].position = from
	_p[up].rotation = ang - PI * 0.5
	_p[low].position = elbow
	_p[low].rotation = (to - elbow).angle()


## crew.png ka tukra (2x bara bana hua); at = uska dhura
func _bit(r: Rect2, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = BITS
	s.centered = false
	s.region_enabled = true
	s.region_rect = r
	s.offset = -at
	s.scale = Vector2.ONE * 0.5
	return s
