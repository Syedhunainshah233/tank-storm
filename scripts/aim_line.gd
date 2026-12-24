extends Node2D
## Nishane ke dots: rocket shuru mein kis taraf jayega. TURRET upgrade se line lambi hoti hai.
## Zoom / view mein yeh line chhup jati hai (main.gd: viewing)

var points := PackedVector2Array()
var jammed := false                  # EMP seedha laga: line chhoti aur neeli (lekin saaf aur theek)
var _t := 0.0
var _color := Color(1, 0.96, 0.82)


func _process(delta: float) -> void:
	_t = fposmod(_t + delta * 1.4, 1.0)
	if visible:
		queue_redraw()


func show_path(start: Vector2, vel: Vector2, wind: float, reach: float, color: Color) -> void:
	points.clear()
	_color = Color("6ff0ff") if jammed else color.lerp(Color(1, 0.96, 0.82), 0.55)
	var n := maxi(roundi(13.0 * reach * (0.5 if jammed else 1.0)), 5)
	for i in n:
		var t := (i + 0.5 + _t) * 0.062
		var p := start + vel * t + Vector2(wind, Projectile.GRAVITY) * 0.5 * t * t
		points.append(p)


func _draw() -> void:
	var z := 1.0 / maxf(get_viewport().get_canvas_transform().get_scale().x, 0.05)
	for i in points.size():
		var a := clampf(1.0 - (i + _t) / points.size(), 0.0, 1.0)
		var r := (2.0 + a * 4.0) * z
		draw_circle(points[i], r + 1.8 * z, Color(0.10, 0.11, 0.08, a * 0.7))
		draw_circle(points[i], r, Color(_color, a))
