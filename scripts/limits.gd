extends Node2D
## HAD (limit): har tank apni had ke andar chal sakta hai. Kinare par nishan lage hain.

var terrain: Terrain
var player: Tank
var zones: Array[Vector2] = []      # x = shuru, y = aakhir
var last_hit := Vector2.INF         # pichla gola kahan gira tha
var _time := 0.0
var _glow := [0.0, 0.0, 0.0]
var _front := INF


func _process(delta: float) -> void:
	_time += delta
	if zones.size() == 2:
		if _front == INF or absf(zones[0].y - _front) > 1500.0:
			_front = zones[0].y
		_front = lerpf(_front, zones[0].y, 1.0 - exp(-5.0 * delta))      # dushman hila to jhanda bhi khisakta hai
		var at: Array[float] = [zones[0].x, _front, zones[1].y]
		for k in 3:
			var near := 0.0
			if is_instance_valid(player):
				near = clampf(1.0 - (absf(player.position.x - at[k]) - 76.0) / 90.0, 0.0, 1.0)
			_glow[k] = lerpf(_glow[k], near, 1.0 - exp(-6.0 * delta))
	queue_redraw()


## Teen jhande: aap ke peeche ki had, dushman se 5 meter pehle LAAL JHANDA, aur dushman ke peeche ki had
func _draw() -> void:
	if terrain == null:
		return
	if zones.size() == 2 and _front != INF:
		_post(zones[0].x, 1.0, _glow[0])
		_post(_front, -1.0, _glow[1])
		_post(zones[1].y, -1.0, _glow[2])
	if last_hit != Vector2.INF:
		var y := terrain.height_at(last_hit.x)
		var up := 34.0 + sin(_time * 3.0) * 4.0
		draw_primitive(PackedVector2Array([Vector2(last_hit.x - 9, y - up - 16), Vector2(last_hit.x + 9, y - up - 16), Vector2(last_hit.x, y - up)]),
			PackedColorArray([Color("ffd34d"), Color("ffd34d"), Color("ffd34d")]), PackedVector2Array())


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
