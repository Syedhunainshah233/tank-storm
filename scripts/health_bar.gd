class_name HealthBar
extends Control
## NAYA HEALTH BAR: tukron mein, rang badalta hai, chot lagne par pila hissa
## dheere girta hai, bar hilta hai, kam HP par laal chamakta hai.

var tank: Node2D                    # Tank ya EnemyBase
var title := ""
var portrait: Texture2D
var mirrored := false              # dushman ke liye ulta
var show_fuel := false
var compact := false                # bohat dushman hon to patla bar
var _shown := 1.0                  # asli bar
var _ghost := 1.0                  # peeche wala pila hissa
var _wait := 0.0
var _shake := 0.0
var _heal := 0.0
var _time := 0.0
const SEG := 10
const W := 236.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func hit(amount: float) -> void:
	if amount < 0.0:
		_heal = 1.0
	else:
		_shake = clampf(amount / 30.0, 0.35, 1.0)
		_wait = 0.45


func _process(delta: float) -> void:
	if not is_instance_valid(tank):
		return
	_time += delta
	var r: float = tank.hp / tank.max_hp
	_shown = lerpf(_shown, r, 1.0 - exp(-16.0 * delta))
	_wait -= delta
	if _wait <= 0.0:
		_ghost = move_toward(_ghost, r, delta * 0.55)
	_ghost = maxf(_ghost, r)
	_shake = maxf(_shake - delta * 2.4, 0.0)
	_heal = maxf(_heal - delta * 1.4, 0.0)
	queue_redraw()


func _quad(x0: float, x1: float, y: float, h: float, c: Color, skew := 10.0, c2 := Color.TRANSPARENT) -> void:
	if x1 - x0 < 0.4:
		return
	var low := c if c2.a == 0.0 else c2
	draw_primitive(PackedVector2Array([Vector2(x0 + skew, y), Vector2(x1 + skew, y), Vector2(x1, y + h), Vector2(x0, y + h)]),
		PackedColorArray([c, c, low, low]), PackedVector2Array())


static func health_color(r: float) -> Color:
	var red := Color("e8432e")
	var yel := Color("f4b93a")
	var grn := Color("8cc63f")
	return red.lerp(yel, clampf(r / 0.45, 0, 1)) if r < 0.45 else yel.lerp(grn, clampf((r - 0.45) / 0.3, 0, 1))


func _draw() -> void:
	if not is_instance_valid(tank):
		return
	if compact:
		_draw_small()
		return
	var jit := Vector2(sin(_time * 71.0), cos(_time * 57.0)) * 6.0 * _shake * _shake
	var flip := -1.0 if mirrored else 1.0
	var origin := Vector2(size.x if mirrored else 0.0, 0.0) + jit
	draw_set_transform(origin, 0.0, Vector2(flip, 1.0))
	var tall := 92.0 if show_fuel else 74.0
	_quad(0, size.x - 14, 0, tall, UI.PANEL, 14)
	# tasveer
	_quad(6, 100, 6, tall - 12, Color("3b4634"), 10, Color("232a1f"))
	if portrait:
		draw_texture_rect(portrait, Rect2(4, (tall - 52) * 0.5 + 1, 104, 52), false, Color(1, 1, 1) if tank.alive else Color(0.35, 0.3, 0.3))
	# HP
	var x := 110.0
	var y := 36.0
	var h := 24.0
	var low: bool = _shown < 0.3 and tank.alive
	var pulse := 0.5 + 0.5 * sin(_time * 8.0)
	_quad(x - 4, x + W + 4, y - 4, h + 8, Color("e8432e").lerp(Color("5a1a12"), pulse) if low else Color("0d100b"), 12)
	_quad(x, x + W, y, h, Color("2b3026"), 10)
	_quad(x, x + W * _ghost, y, h, Color("fff1b8"), 10)
	var col := health_color(_shown)
	_quad(x, x + W * _shown, y, h, col.lightened(0.18 + _heal * 0.4), 10, col.darkened(0.28))
	_quad(x + 6, x + 6 + maxf(W * _shown - 6, 0), y + 2, 7, Color(1, 1, 1, 0.28), 3)   # chamak
	for i in range(1, SEG):
		var sx := x + W * i / SEG
		draw_line(Vector2(sx + 10, y), Vector2(sx, y + h), Color(0.05, 0.06, 0.04, 0.75), 2.5)
	if show_fuel:
		_quad(x, x + W, y + 34, 11, Color("0d100b"), 5)
		_quad(x, x + W * tank.fuel / tank.max_fuel, y + 34, 11, Color("ffd56b"), 5, Color("cf8a1f"))
	# likhai (ulti na ho, isliye transform wapas)
	draw_set_transform(origin)
	var font := UI.F8
	var num := "%d / %d" % [ceili(tank.hp), roundi(tank.max_hp)]
	var big := 23                             # lamba naam (1 vs 1) HP ke number par na charhe
	while big > 14 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > W - 22.0 - font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x:
		big -= 1
	if mirrored:
		draw_string(font, Vector2(-x - W - 6, 27), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, UI.CREAM)
		draw_string(font, Vector2(-x - W, 27), title, HORIZONTAL_ALIGNMENT_RIGHT, W - 8, big, Color("f0c27e"))
	else:
		draw_string(font, Vector2(x + 10, 27), title, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color("b9da6c"))
		draw_string(font, Vector2(x, 27), num, HORIZONTAL_ALIGNMENT_RIGHT, W + 6, 21, UI.CREAM)


## Patla bar (3 ya zyada dushman): naam, HP aur chhoti tasveer ek hi line mein
func _draw_small() -> void:
	var right := size.x + sin(_time * 71.0) * 5.0 * _shake * _shake
	draw_set_transform(Vector2(right, 0), 0.0, Vector2(-1, 1))
	_quad(0, size.x - 8, 0, size.y, UI.PANEL, 7)
	if portrait:
		draw_texture_rect(portrait, Rect2(6, 4, 52, 26), false, Color(1, 1, 1) if tank.alive else Color(0.35, 0.3, 0.3))
	var w := size.x - 82.0
	_quad(62, 62 + w, 22, 8, Color("0d100b"), 3)
	_quad(62, 62 + w * _ghost, 22, 8, Color("fff1b8"), 3)
	_quad(62, 62 + w * _shown, 22, 8, health_color(_shown), 3)
	draw_set_transform(Vector2(right, 0))
	draw_string(UI.F8, Vector2(-62 - w, 18), "%d / %d" % [ceili(tank.hp), roundi(tank.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.CREAM)
	draw_string(UI.F8, Vector2(-62 - w, 18), title, HORIZONTAL_ALIGNMENT_RIGHT, w, 16, Color("f0c27e"))
