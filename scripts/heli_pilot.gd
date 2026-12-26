class_name HeliPilot
extends Node2D
## Helicopter se parachute par utarta hua pilot. Zameen par aa kar peeche ko bhaag jata hai

var man: Soldier
var vel := Vector2.ZERO
var terrain: Terrain
var _chute := Sprite2D.new()
var _open := 0.0
var _t := 0.0
var _sway := 0.3
var _swing := 0.0
var _down := false
var _side := 1.0


func setup(t: Terrain, at: Vector2, side: float) -> void:
	terrain = t
	_side = side
	position = at
	z_index = 4
	var r: Array = UnitArt.AIR["chute"]
	_chute.texture = AirUnit.ATLAS
	_chute.centered = false
	_chute.region_enabled = true
	_chute.region_rect = Rect2(r[0], r[1], r[2], r[3])
	_chute.offset = Vector2(r[4], r[5])
	_chute.scale = Vector2.ZERO
	add_child(_chute)
	man = Soldier.new()
	man.facing = -1
	man.setup("red", "g_smg")
	man.terrain = t
	man._sit = 0.35
	if Color(t.map.tint).get_luminance() < 0.8:
		man.modulate = Color(1.28, 1.28, 1.28)
	add_child(man)
	man.position = Vector2(0, 20)


func _process(d: float) -> void:
	d = minf(d, 0.05)
	_t += d
	if _down:
		_run(d)
		return
	if _t > 0.45:
		_open = minf(_open + d * 1.7, 1.0)
	vel.y += 520.0 * d
	vel.y = lerpf(vel.y, minf(vel.y, lerpf(520.0, 62.0, _open)), 1.0 - exp(-6.0 * d * maxf(_open, 0.05)))
	vel.x = lerpf(vel.x, _side * 26.0, 1.0 - exp(-1.2 * d))
	position += vel * d
	_swing += (-_sway * 8.0 - _swing * 0.5) * d
	_sway += _swing * d
	rotation = _sway * 0.5
	_chute.position = Vector2(-_sway * 30.0, -62.0)
	_chute.scale = Vector2(0.175 * _open * (1.0 + 0.03 * sin(_t * 6.0)), 0.175 * minf(_open * 1.25, 1.0))
	man._sit = 0.35
	if position.y + 20.0 >= terrain.height_at(position.x):
		_down = true
		_t = 0.0
		rotation = 0.0
		FX.dust(man.global_position, 8, terrain.map.dust)
		Sfx.play("land", man.global_position, -4.0)
		man.top_level = true
		man.position = Vector2(position.x, terrain.height_at(position.x))
		man.z_index = 4
		man.post = position.x + _side * 1500.0
		man.pace = 230.0
	queue_redraw()


## Chhatri gir jati hai, pilot daur kar maidan se nikal jata hai
func _run(d: float) -> void:
	_chute.scale.y = move_toward(_chute.scale.y, 0.03, d * 0.16)
	if _chute.position.y < 14.0:
		_chute.position += Vector2(16, 56) * d
	_chute.modulate.a = maxf(_chute.modulate.a - d * 0.4, 0.0)
	man.walk(d)
	man.modulate.a = clampf((5.5 - _t) / 0.8, 0.0, 1.0)
	if _t > 5.5:
		queue_free()


func _draw() -> void:
	if _down or _open < 0.05:
		return
	for x: float in [-290.0, -100.0, 100.0, 290.0]:
		draw_line(_chute.position + Vector2(x, 0) * _chute.scale, Vector2(-4.0 if x < 0 else 4.0, -10), Color(0.12, 0.13, 0.10, 0.9), 0.9, true)
