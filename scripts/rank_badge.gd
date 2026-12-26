class_name RankBadge
extends Control
## Rank ka nishan: neeche pattiyan (chevron), upar sitare. Koi asli fauj ka nishan nahi, apna design.

var rank := 0:
	set(v):
		rank = v
		queue_redraw()


static func make(r: int, size: Vector2) -> RankBadge:
	var b := RankBadge.new()
	b.rank = r
	b.custom_minimum_size = size
	b.size = size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var pt := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var info: Dictionary = Game.RANKS[clampi(rank, 0, Game.RANKS.size() - 1)]
	var high := rank >= 6
	var shield := PackedVector2Array([pt.call(0.08, 0.08), pt.call(0.5, 0.0), pt.call(0.92, 0.08), pt.call(0.92, 0.62), pt.call(0.5, 1.0), pt.call(0.08, 0.62)])
	draw_colored_polygon(shield, Color("7a2a1c") if high else (Color("23415a") if rank >= 3 else Color("3f5227")))
	shield.append(shield[0])
	draw_polyline(shield, Color("ffcf5a") if high else Color("d8dcc8"), maxf(s * 0.05, 1.5), true)
	var gold := Color("ffd45e")
	var bars: int = info.bars
	var stars: int = info.stars
	var y := 0.76 if stars > 0 else 0.70
	for i in bars:
		var top := y - i * (0.095 if stars > 0 else 0.17)
		var a := PackedVector2Array([pt.call(0.24, top - 0.10), pt.call(0.5, top + 0.02), pt.call(0.76, top - 0.10)])
		draw_polyline(a, gold, s * (0.055 if stars > 0 else 0.085), true)
	var up := 0.30 if bars > 0 else 0.42
	for i in stars:
		var x := 0.5 + (i - (stars - 1) * 0.5) * (0.23 if stars < 4 else 0.19)
		_star(pt.call(x, up + (0.0 if stars < 3 or i == 0 or i == stars - 1 else -0.06)), s * (0.17 if stars == 1 else (0.125 if stars < 4 else 0.10)), gold)


func _star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.42))
	draw_colored_polygon(p, col)
