extends Node2D
## HAD (limit): har tank apni had ke andar chal sakta hai. Kinare par nishan lage hain.

var terrain: Terrain
var player: Tank
var zones: Array[Vector2] = []      # x = shuru, y = aakhir
var last_hit := Vector2.INF         # pichla gola kahan gira tha
var _time := 0.0
var _glow := [0.0, 0.0, 0.0, 0.0]


func _process(delta: float) -> void:
	_time += delta
	var k := 0
	for z in zones:
		for x: float in [z.x, z.y]:
			var near := 0.0
			if is_instance_valid(player):
				near = clampf(1.0 - (absf(player.position.x - x) - 82.0) / 26.0, 0.0, 1.0)
			_glow[k] = lerpf(_glow[k], near, 1.0 - exp(-6.0 * delta))
			k += 1
	queue_redraw()


func _draw() -> void:
	if terrain == null:
		return
	var k := 0
	for z in zones:
		for x: float in [z.x, z.y]:
			if k < 2:
				_peg(x, _glow[k])                # aap ke tank ki 5 meter ki had: chhoti khoonti, nazar nahi rokti
			else:
				_post(x, 1.0 if x == z.x else -1.0, _glow[k])
			k += 1
	if last_hit != Vector2.INF:
		var y := terrain.height_at(last_hit.x)
		var up := 34.0 + sin(_time * 3.0) * 4.0
		draw_primitive(PackedVector2Array([Vector2(last_hit.x - 9, y - up - 16), Vector2(last_hit.x + 9, y - up - 16), Vector2(last_hit.x, y - up)]),
			PackedColorArray([Color("ffd34d"), Color("ffd34d"), Color("ffd34d")]), PackedVector2Array())


func _peg(x: float, glow: float) -> void:
	var y := terrain.height_at(x)
	for i in 3:
		if glow > 0.02:
			draw_line(Vector2(x, y - 26.0 - i * 16.0), Vector2(x, y - 36.0 - i * 16.0), Color(1.0, 0.25, 0.12, glow * (0.7 - i * 0.2)), 4.0)
	for i in 3:
		draw_rect(Rect2(x - 3, y - 24 + i * 9, 6, 9), Color("c8452f") if i % 2 == 0 else Color("f6efd9"))
	draw_rect(Rect2(x - 3, y - 24, 6, 30), Color("1d1f17"), false, 1.6)


func _post(x: float, inside: float, glow: float) -> void:
	var y := terrain.height_at(x)
	if glow > 0.02:                  # qareeb aane par laal deewar
		for i in 9:
			var h := i * 26.0
			var a := glow * (1.0 - i / 9.0) * (0.35 + 0.2 * sin(_time * 5.0 + i))
			draw_line(Vector2(x, y - h), Vector2(x, y - h - 16.0), Color(1.0, 0.25, 0.12, a), 5.0)
	for i in 6:
		draw_rect(Rect2(x - 4, y - 84 + i * 15, 8, 15), Color("f6efd9") if i % 2 else Color("c8452f"))
	draw_rect(Rect2(x - 4, y - 84, 8, 90), Color("1d1f17"), false, 2.0)
	var wave := sin(_time * 4.0 + x) * 3.0
	var f := PackedVector2Array([Vector2(x, y - 84), Vector2(x + inside * 40, y - 74 + wave), Vector2(x, y - 62)])
	draw_primitive(f, PackedColorArray([Color("e0523a"), Color("c8452f"), Color("e0523a")]), PackedVector2Array())
	f.append(f[0])
	draw_polyline(f, Color("1d1f17"), 2.0)
