class_name MiniMap
extends Control
## Poore maidan ka chhota naqsha: tank, had, gola aur camera

var terrain: Terrain
var player: Tank
var foes: Array[Node2D] = []
var allies: Array[Node2D] = []
var zones: Array[Vector2] = []
var shells: Node2D
var last_hit := Vector2.INF
var _line := PackedVector2Array()
var _lo := 200.0                     # sirf maujooda ilaqa dikhta hai
var _hi := 5000.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func watch(t: Terrain) -> void:
	terrain = t
	t.changed.connect(_refresh)
	_refresh()


## Agle ilaqe par naqsha bhi aage barhta hai
func set_area(stage: int, area: float) -> void:
	_lo = 200.0 + stage * area
	_hi = 5000.0 + stage * area
	if terrain:
		_refresh()


func _refresh() -> void:
	_line.clear()
	var n := 110
	for i in n + 1:
		var x := lerpf(_lo, _hi, float(i) / n)
		_line.append(_spot(Vector2(x, terrain.height_at(x))))
	queue_redraw()


func _spot(p: Vector2) -> Vector2:
	return Vector2((p.x - _lo) / (_hi - _lo) * size.x, size.y * 0.66 + (p.y - Terrain.BASE) * 0.075)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_style_box(UI.box(UI.PANEL, 10), Rect2(Vector2.ZERO, size))
	if terrain == null or _line.size() < 2:
		return
	for i in zones.size():
		var a := _spot(Vector2(zones[i].x, 0)).x
		var b := _spot(Vector2(zones[i].y, 0)).x
		draw_rect(Rect2(a, 4, b - a, size.y - 8), Color(0.55, 0.75, 0.3, 0.16) if i == 0 else Color(0.9, 0.55, 0.25, 0.16))
		for x: float in [a, b]:
			draw_line(Vector2(x, 6), Vector2(x, size.y - 6), Color(UI.RED, 0.8), 1.5)
	var soil := Color(terrain.map.soil[1])
	for i in _line.size() - 1:
		var p := _line[i]
		var q := _line[i + 1]
		draw_primitive(PackedVector2Array([p, q, Vector2(q.x, size.y - 3), Vector2(p.x, size.y - 3)]),
			PackedColorArray([soil, soil, soil.darkened(0.4), soil.darkened(0.4)]), PackedVector2Array())
	draw_polyline(_line, Color(terrain.map.grass[1]), 2.0)
	var cam := get_viewport().get_camera_2d()
	if cam:
		var w := get_viewport_rect().size.x / cam.zoom.x
		var cx := cam.get_screen_center_position().x
		var a := clampf(_spot(Vector2(cx - w * 0.5, 0)).x, 2.0, size.x - 2.0)
		var b := clampf(_spot(Vector2(cx + w * 0.5, 0)).x, 2.0, size.x - 2.0)
		draw_rect(Rect2(a, 3, maxf(b - a, 2.0), size.y - 6), Color(1, 1, 1, 0.55), false, 1.5)
	if last_hit != Vector2.INF:
		var h := _spot(last_hit)
		draw_line(h + Vector2(-4, -4), h + Vector2(4, 4), Color("ffd34d"), 2.0)
		draw_line(h + Vector2(4, -4), h + Vector2(-4, 4), Color("ffd34d"), 2.0)
	if is_instance_valid(player):
		_dot(_spot(player.position), Color("b9da6c") if player.alive else Color(0.3, 0.3, 0.3))
	for f in allies:
		if is_instance_valid(f) and f.alive:
			if f is Squad:
				_men(f, Color("7ee04a"))
			else:
				_dot(_spot(f.position), Color("7ee04a"))
	for f in foes:
		if not is_instance_valid(f):
			continue
		if f is Squad:
			_men(f, Color("ff9b52"))
			continue
		var c := Color("ff9b52") if f.alive else Color(0.3, 0.3, 0.3)
		if f is Heli:                        # helicopter: nuqta aur us ke oopar pankha
			if f.alive and f.visible:
				var h := _spot(f.position)
				h.y = maxf(h.y, 14.0)
				_dot(h, Color("ff5a3c"))
				draw_line(h + Vector2(-8, -12), h + Vector2(8, -12), Color("ffd0b8"), 2.0)
			continue
		if f is EnemyBase:
			var b := _spot(f.center())
			draw_rect(Rect2(b.x - 13, b.y - 13, 26, 12), Color("12150f"))
			draw_rect(Rect2(b.x - 11, b.y - 11, 22, 9), Color("ff5a3c") if f.alive else c)
		else:
			_dot(_spot(f.position), c)
	if shells:
		for s in shells.get_children():
			if s is Projectile:
				var p := _spot(s.position)
				draw_circle(Vector2(p.x, maxf(p.y, 5.0)), 3.0, Color.WHITE)


## Soldiers: chhote nuqte
func _men(s: Squad, c: Color) -> void:
	for m in s.men:
		if m.alive:
			var p := _spot(m.position) - Vector2(0, 3)
			draw_circle(p, 3.4, Color("12150f"))
			draw_circle(p, 2.3, c)


func _dot(p: Vector2, c: Color) -> void:
	p.y -= 5.0
	draw_circle(p, 6.0, Color("12150f"))
	draw_circle(p, 4.4, c)
