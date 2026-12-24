class_name TouchBtn
extends Control
## JANG KE BUTTONS: har ungli alag pehchani jati hai, isliye ek hath se chalna aur
## doosre se nishana ek sath ho sakta hai. PC par mouse se bhi chalta hai.

signal down
signal up

var icon: Texture2D
var skin := "round"                  # "round", "round_red", "round_blue"
var badge := ""                      # chhoti ginti
var selected := false
var disabled := false
var grow := 10.0                     # button se bahar bhi itna touch maana jaye
var _finger := -1                    # -1 = koi nahi, 99 = mouse
var _press := 0.0
var _tex: Texture2D


func _init(i := "", s := "round") -> void:
	skin = s
	if i != "":
		icon = load("res://assets/icons/%s.png" % i)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_tex = load("res://assets/ui/%s.png" % skin)


func set_icon(i: String) -> void:
	icon = load("res://assets/icons/%s.png" % i)


func set_skin(s: String) -> void:
	skin = s
	_tex = load("res://assets/ui/%s.png" % s)


func release() -> void:
	if _finger != -1:
		_finger = -1
		up.emit()


func _hit(p: Vector2) -> bool:
	return get_global_rect().grow(grow).has_point(p)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _hit(event.position):
			_begin(event.index)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _finger:
			release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _finger:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var fake: bool = event.device == InputEvent.DEVICE_ID_EMULATION
		if event.pressed and _hit(event.position):
			if not fake:
				_begin(99)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _finger == 99:
			release()


func _begin(finger: int) -> void:
	if disabled:
		if _finger == -1:
			Sfx.ui("ui_error", -14.0)
		return
	if _finger != -1:
		return
	_finger = finger
	Sfx.ui("ui_click", -7.0)
	Game.vibrate(14)
	down.emit()


func _process(delta: float) -> void:
	var want := 1.0 if _finger != -1 else 0.0
	if absf(_press - want) > 0.001 or selected:
		_press = lerpf(_press, want, 1.0 - exp(-22.0 * delta))
		queue_redraw()


func _draw() -> void:
	var s := size * (1.0 - 0.07 * _press)
	var o := (size - s) * 0.5 + Vector2(0, 2.0 * _press)
	var a := 0.45 if disabled else 0.94
	if selected:
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		draw_circle(size * 0.5, size.x * 0.5 + 3.0, Color(1, 0.75, 0.18, 0.9 * pulse))
	if _tex:
		draw_texture_rect(_tex, Rect2(o, s), false, Color(1.0 + _press * 0.25, 1.0 + _press * 0.25, 1.0 + _press * 0.25, a))
	if icon:
		var m := s * 0.25
		draw_texture_rect(icon, Rect2(o + m - Vector2(0, s.y * 0.015), s - m * 2.0), false, Color(1, 1, 1, 0.4 if disabled else 1.0))
	if badge != "":
		var r := 15.0
		var c := Vector2(size.x - r + 1.0, r)
		draw_circle(c, r + 2.0, Color("0b0e0f"))
		draw_circle(c, r, Color("d8452c") if badge != "0" else Color("4a5358"))
		draw_string(UI.F8, c + Vector2(-r, 7.0), badge, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 20, Color.WHITE)


func refresh() -> void:
	queue_redraw()
