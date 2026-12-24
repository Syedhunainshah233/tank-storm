class_name AirUnit
extends Node2D
## HAWAI JAHAZ: "jet" (airstrike) aur "cargo" (naya tank utarta hai).
## Pankhe, afterburner, ramp aur missiles sab alag hisse hain.

const ATLAS := preload("res://assets/air/air.png")
var kind := "jet"
var speed := 1000.0
var dir := 1.0
var bombs: Array[Sprite2D] = []
var ramp: Sprite2D
var ramp_open := 0.0
var body: Sprite2D
var _props: Array[Sprite2D] = []
var _flames: Array[Sprite2D] = []
var _trails: Array[CPUParticles2D] = []
var _rig := Node2D.new()
var _time := 0.0


func setup(k: String, d: float) -> void:
	kind = k
	dir = d
	add_child(_rig)
	_rig.scale = Vector2(d, 1.0) * (0.34 if k == "jet" else 0.33)
	if k == "jet":
		for y: float in [-3.0]:
			var f := _sprite("jet_flame", Vector2(-474, y))
			f.material = FX.add_material
			_flames.append(f)
		body = _sprite("jet", Vector2.ZERO)
		for i in 5:
			var b := _sprite("jet_missile", Vector2(-70 + i * 26, 74 - i * 7))
			b.scale = Vector2.ONE * 0.9
			bombs.append(b)
		_trail(Vector2(-470, 0), Color(1, 1, 1, 0.45), 0.5)
		_trail(Vector2(-216, 106), Color(1, 1, 1, 0.22), 0.2)
	else:
		ramp = _sprite("ramp", Vector2(-600, 58))
		ramp.rotation = PI * 1.187
		body = _sprite("cargo", Vector2.ZERO)
		for p: Vector2 in [Vector2(400, -194), Vector2(182, -200)]:
			_props.append(_sprite("prop", p))
		_trail(Vector2(90, -190), Color(0.25, 0.25, 0.24, 0.3), 0.35)


func _sprite(n: String, at: Vector2) -> Sprite2D:
	var r: Array = UnitArt.AIR[n]
	var s := Sprite2D.new()
	s.texture = ATLAS
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(r[0], r[1], r[2], r[3])
	s.offset = Vector2(r[4], r[5])
	s.position = at
	_rig.add_child(s)
	return s


func _trail(at: Vector2, c: Color, size: float) -> void:
	var p := FX.stream("smoke", 34, 1.5, c, 0.0, 10.0, Vector2.ZERO, 0.10 * size, 0.42 * size)
	p.spread = 180.0
	p.position = at * _rig.scale
	add_child(p)
	_trails.append(p)


func _process(delta: float) -> void:
	_time += delta
	position.x += speed * dir * delta
	for i in _props.size():
		_props[i].scale = Vector2(1.0 + 0.1 * sin(_time * 90.0 + i), cos(_time * 47.0 + i * 1.3) * 0.35 + 0.72)
	for f in _flames:
		f.scale = Vector2(randf_range(0.85, 1.25), randf_range(0.9, 1.12))
	if ramp:
		ramp.rotation = lerpf(PI * 1.187, PI * 0.87, ramp_open)
	if kind == "cargo":                      # bara jahaz halka sa dolta hai
		_rig.rotation = sin(_time * 1.1) * 0.012 * dir
		_rig.position.y = sin(_time * 0.9) * 5.0
	else:
		_rig.rotation = (-0.05 + sin(_time * 2.6) * 0.02) * dir


## Agla bomb chhorna: par ke neeche se ghayab, wahan se asli rocket girta hai
func release() -> Vector2:
	if bombs.is_empty():
		return global_position
	var b: Sprite2D = bombs.pop_front()
	var p := b.global_position
	b.queue_free()
	return p


func leave() -> void:
	for t in _trails:
		t.emitting = false
		FX.adopt(t, 1.6)
	queue_free()
