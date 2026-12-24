class_name TankLabel
extends Node2D
## Tank ke upar chhota HP bar. Zoom kuch bhi ho, screen par size wahi rehta hai.

var tank: Node2D
var _shown := 1.0
var _ghost := 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(tank):
		return
	visible = tank.alive
	var r: float = tank.hp / tank.max_hp
	_shown = lerpf(_shown, r, 1.0 - exp(-16.0 * delta))
	_ghost = maxf(move_toward(_ghost, r, delta * 0.4), r)
	var z := get_viewport().get_canvas_transform().get_scale().x
	var s := 1.0 / maxf(z, 0.05)
	scale = Vector2.ONE * s
	global_position = tank.global_position + Vector2(0, -92.0 - 14.0 * s)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-37, -5, 74, 11), Color("0d100b"))
	draw_rect(Rect2(-35, -3, 70, 7), Color("33392d"))
	draw_rect(Rect2(-35, -3, 70 * _ghost, 7), Color("fff1b8"))
	draw_rect(Rect2(-35, -3, 70 * _shown, 7), HealthBar.health_color(_shown))
