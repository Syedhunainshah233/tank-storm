extends Node2D
## TANK KI CHAIN (track). Har kari (link) alag draw hoti hai aur pahiyon ke gird ghoomti hai.
## tank.gd har frame `circles` aur `travel` deta hai. Nuqsaan par kariyan nikalti hain, aakhir mein chain toot jati hai.

const LINK_COUNT := 66
var atlas: Texture2D
var region := Rect2()
var circles: Array[Vector3] = []   # x, y, radius (aage se peeche, neeche ki taraf se)
var travel := 0.0                  # chain kitni chal chuki hai
var missing := {}                  # kaunsi kariyan gir chuki hain
var snapped := false               # poori chain toot gayi
var dirt := 0.0
var _old: Array[Vector3] = []
var _old_travel := INF


func reset() -> void:
	missing.clear()
	snapped = false
	dirt = 0.0
	_old_travel = INF


func lose_link() -> void:
	for i in 3:
		missing[randi() % LINK_COUNT] = true
	_old_travel = INF


## Sirf tab dobara banao jab kuch hila ho
func refresh() -> void:
	var same := absf(travel - _old_travel) < 0.15 and _old.size() == circles.size()
	if same:
		for i in circles.size():
			if circles[i].distance_squared_to(_old[i]) > 0.09:
				same = false
				break
	if same:
		return
	_old = circles.duplicate()
	_old_travel = travel
	queue_redraw()


func _draw() -> void:
	if circles.size() < 3 or atlas == null:
		return
	var path := _belt()
	var lens := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		lens.append(lens[i - 1] + path[i].distance_to(path[i - 1]))
	var total := lens[lens.size() - 1]
	var gap := total / LINK_COUNT
	var start := fposmod(travel, gap)
	var turned := posmod(floori(travel / gap), LINK_COUNT)     # taake gayab kari bhi sath ghoome
	var box := Rect2(-region.size * 0.5, region.size)
	var stretch := gap / 32.0
	var tint := Color.WHITE.lerp(Color(0.55, 0.48, 0.42), dirt)
	var seg := 1
	for n in LINK_COUNT:
		var id := posmod(n - turned, LINK_COUNT)
		if missing.has(id) or (snapped and n < 43):   # toota hua hissa neeche gir chuka
			continue
		var d := start + n * gap
		while seg < lens.size() - 1 and lens[seg] < d:
			seg += 1
		var a := path[seg - 1]
		var b := path[seg]
		var t := (d - lens[seg - 1]) / maxf(lens[seg] - lens[seg - 1], 0.001)
		draw_set_transform(a.lerp(b, t), (a - b).angle(), Vector2(stretch, 1.0))
		draw_texture_rect_region(atlas, box, region, tint)
	draw_set_transform(Vector2.ZERO)


## Sab pahiyon ke gird lipti hui belt ka rasta
func _belt() -> PackedVector2Array:
	var n := circles.size()
	var normals: Array[Vector2] = []
	for i in n:
		var a := circles[i]
		var b := circles[(i + 1) % n]
		var d := Vector2(b.x - a.x, b.y - a.y)
		var dir := d.normalized()
		var s := clampf((a.z - b.z) / maxf(d.length(), 1.0), -0.95, 0.95)
		normals.append(Vector2(dir.y, -dir.x) * sqrt(1.0 - s * s) + dir * s)
	var out := PackedVector2Array()
	for i in n:
		var c := Vector2(circles[i].x, circles[i].y)
		var r := circles[i].z
		var a0 := normals[(i + n - 1) % n].angle()
		var turn := wrapf(normals[i].angle() - a0, -PI, PI)
		if turn > 0.02:
			var steps := ceili(turn / 0.22)
			for k in steps + 1:
				out.append(c + Vector2.from_angle(a0 + turn * k / steps) * r)
		else:
			out.append(c + Vector2.from_angle(a0 + turn * 0.5) * r)
	out.append(out[0])
	return out
