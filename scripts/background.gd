extends Node2D
## Aasman, pahar aur badal. Camera hilne par door wali cheezen kam hilti hain (parallax).

const SPEED := [0.05, 0.11, 0.21]
const TOP := [0.28, 0.38, 0.46]
const CLOUDS := [preload("res://assets/world/cloud1.png"), preload("res://assets/world/cloud2.png"),
	preload("res://assets/world/cloud3.png")]
var wind := 0.0
var night := false
var storm := false
var _bolt := 0.0                    # bijli ki chamak (1 -> 0)
var _bolt_x := 0.5
var _bolt_wait := 3.0
var _bolt_tex: Texture2D
var _bolt_flip := 1.0
var _sky: Texture2D
var _hills: Array[Texture2D] = []
var _ground := Color.BLACK
var _drift := 0.0
var _cloud := Color.WHITE


func _ready() -> void:
	process_priority = 110                # camera ke baad
	if _sky == null:
		setup(Game.MAPS[0])


func setup(map: Dictionary) -> void:
	var dir := "res://assets/map_%s/" % map.id
	night = map.night
	_sky = load(dir + "sky.png")
	_hills = [load(dir + "hills_far.png"), load(dir + "hills_mid.png"), load(dir + "hills_near.png")]
	_ground = Color(map.ground)
	storm = map.id == "storm"
	_cloud = Color(0.28, 0.33, 0.52) if night else Color.WHITE
	if storm:
		_cloud = Color(0.20, 0.24, 0.30)
	queue_redraw()


func _process(delta: float) -> void:
	_drift += (6.0 + wind * 0.5) * delta
	if storm:
		_lightning(delta)
	queue_redraw()


## Toofan: bijli girti hai, thori der baad garaj (door ho to zyada der)
func _lightning(delta: float) -> void:
	_bolt = maxf(_bolt - delta * 2.6, 0.0)
	_bolt_wait -= delta
	if _bolt_wait > 0.0:
		return
	_bolt_wait = randf_range(4.0, 11.0)
	_bolt = 1.0
	_bolt_x = randf_range(0.08, 0.92)
	_bolt_flip = 1.0 if randf() < 0.5 else -1.0
	_bolt_tex = [preload("res://assets/fx/bolt_1.png"), preload("res://assets/fx/bolt_2.png")].pick_random()
	FX.screen_flash(Color(0.75, 0.85, 1.0, 0.22), 0.35)
	var far := randf_range(0.15, 0.9)
	var tw := create_tween()
	tw.tween_interval(far)
	tw.tween_callback(func() -> void: Sfx.ui("thunder", -5.0 - far * 8.0, randf_range(0.85, 1.1)))


func _draw() -> void:
	var size := get_viewport_rect().size
	var cam := get_viewport().get_camera_2d()
	var c := cam.get_screen_center_position() if cam else Vector2(1500, 480)
	var z := cam.zoom.x if cam else 1.0
	var up := (480.0 - c.y) * 0.10
	var far := (z - 0.8) * 0.10              # zoom par pahar bhi zara se bade
	draw_texture_rect(_sky, Rect2(Vector2.ZERO, size), false)
	if night and not storm:
		draw_texture_rect(preload("res://assets/world/stars.png"), Rect2(0, 0, size.x, size.y * 0.58), false, Color(1, 1, 1, 0.9))
	var sun: Texture2D = preload("res://assets/world/moon.png") if night else preload("res://assets/world/sun.png")
	if _bolt > 0.0 and _bolt_tex:
		var on := _bolt > 0.75 or (_bolt < 0.6 and _bolt > 0.35)      # do dafa chamakti hai
		draw_set_transform(Vector2(size.x * _bolt_x, -30.0), 0.0, Vector2(_bolt_flip, 1.0) * size.y / 720.0)
		draw_texture(_bolt_tex, Vector2(-180, 0), Color(1, 1, 1, _bolt if on else _bolt * 0.3))
		draw_set_transform(Vector2.ZERO)
	if not storm:
		draw_texture(sun, Vector2(size.x * 0.66 - 256 - (c.x - 2600.0) * 0.014, size.y * 0.30 - 256 + up * 0.4))
	for i in 7:
		var t: Texture2D = CLOUDS[i % 3]
		var k := 0.45 + 0.13 * (i % 4)
		var x := fposmod(i * 330.0 + _drift * k - c.x * 0.04 * k, size.x + 700.0) - 600.0
		draw_texture_rect(t, Rect2(Vector2(x, 100 + (i * 71) % 190 + up * k), t.get_size() * k), false,
			Color(_cloud, ((0.75 if storm else 0.30) if night else 0.55) + 0.1 * (i % 3)))
	for l in 3:
		var s: float = 1.0 + far * (l + 1)
		var w := 2048.0 * s
		var x := -fposmod(c.x * SPEED[l] * s, w)
		var y: float = size.y * TOP[l] - 110.0 + up * (1.0 + SPEED[l] * 5.0)
		while x < size.x:
			draw_texture_rect(_hills[l], Rect2(x, y, w + 1.0, 512.0 * s), false)
			x += w
		if l == 2:
			draw_rect(Rect2(0, y + 512.0 * s - 1.0, size.x, size.y * 2.0), _ground)
