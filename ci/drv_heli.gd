extends Node
## TEST ONLY (probe branch): helicopter on a real Android renderer
func fr() -> void: await get_tree().process_frame
func w(t: float) -> void: await get_tree().create_timer(t, false).timeout
func say(s: String) -> void: print("HTEST ", s, "  fps ", Engine.get_frames_per_second(), " mem ", int(OS.get_static_memory_usage() / 1e6))
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.seen = true; Game.gift_shown = true; Game.owned = range(11); Game.stock = {"heavy": 3, "air": 3, "repair": 1}
	while get_tree().current_scene == null or get_tree().current_scene.name != "Menu" or Loader.busy: await fr()
	for k in 5:
		Game.level = [3, 2, 9, 5, 7][k]
		Loader.go("battle"); await w(1.0)
		while get_tree().current_scene == null or get_tree().current_scene.name != "Main" or Loader.busy: await fr()
		var m = get_tree().current_scene
		while m.state != 1: await fr()
		say("battle %d" % k)
		for f in m._living(): f.take_damage(9999, f.position, "")
		m.state = 2; m.hud.enable(false); m._end_turn()
		while m.stage < 1 or m.state != 1: await fr()
		var h: Heli = null
		for f in m.foes: if f is Heli: h = f
		say("helicopter hp %d" % h.max_hp)
		m.player.max_hp = 9999; m.player.hp = 9999; m.state = 3; m.hud.enable(false); await m._heli_turn(h, m.player); say("attack " + h._last)
		m.state = 1; m._take_aim(); await w(0.4); h.hp = 5; Heli._bag = [k + 1]; m.turn_left = 25.0
		for n in 4:
			if not h.alive: break
			while m.state != 1: await fr()
			var b: Vector2 = await m._find_shot(m.player, h)
			m.player.elevation = b.x; m.player.power = b.y; m._fire_button()
			while m.state == 2 and h.alive and not h.downed: await fr()
		say("end %d alive %s downed %s" % [k + 1, h.alive, h.downed])
		var t := 0.0
		while m.state != 1 and m.state < 5 and t < 40.0: t += get_process_delta_time(); await fr()
		say("after end %d state %d foes %d blasting %d" % [k + 1, m.state, m._living().size(), m._blasting])
	say("ALL DONE")
