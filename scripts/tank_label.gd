class_name TankLabel
extends Node2D
## Tank ke upar chhota HP bar. Zoom kuch bhi ho, screen par size wahi rehta hai.

var tank: Node2D
var ally := false                    # aap ka dost: hara nishan
var _shown := 1.0
var _ghost := 1.0
var _lift := 0.0                     # commander bahar ho to bar us ke sar ke upar


func _process(delta: float) -> void:
	if not is_instance_valid(tank):
		return
	visible = tank.alive and not tank.has_meta("no_bar")
	var r: float = tank.hp / tank.max_hp
	_shown = lerpf(_shown, r, 1.0 - exp(-16.0 * delta))
	_ghost = maxf(move_toward(_ghost, r, delta * 0.4), r)
	_lift = move_toward(_lift, 32.0 if tank is Tank and tank.crew and tank.crew.out else 0.0, delta * 60.0)
	var z := get_viewport().get_canvas_transform().get_scale().x
	var s := 1.0 / maxf(z, 0.05)
	scale = Vector2.ONE * s
	global_position = tank.global_position + Vector2(0, -92.0 - _lift - 14.0 * s)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-37, -5, 74, 11), Color("0d100b"))
	draw_rect(Rect2(-35, -3, 70, 7), Color("33392d"))
	draw_rect(Rect2(-35, -3, 70 * _ghost, 7), Color("fff1b8"))
	draw_rect(Rect2(-35, -3, 70 * _shown, 7), HealthBar.health_color(_shown))
	# is bari tank par kya asar hai (EMP, barf, aag): bar ke upar likha rehta hai
	var x := -37.0
	for pair: Array in [["ALLY", ally, Color("9be36a")], ["AIM", tank.jammed, Color("6ff0ff")], ["ICE", tank.frozen, Color("bfeaff")], ["FIRE", tank.burn_turns > 0, Color("ff9a4a")]]:
		if pair[1]:
			var w := UI.F8.get_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0
			draw_rect(Rect2(x, -23, w, 16), Color(0.05, 0.06, 0.05, 0.85))
			draw_string(UI.F8, Vector2(x + 4, -10), pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, pair[2])
			x += w + 3.0
