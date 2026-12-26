extends Node
## TEST ONLY (probe branch): plays missions by itself without internet and presses every ad button
func fr() -> void: await get_tree().process_frame
func w(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func say(s: String) -> void: print("HTEST ", s, "  net ", Net.online, " fps ", Engine.get_frames_per_second())
func press(t: Array) -> String:
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and t.any(func(q): return b.text.contains(q)): var s: String = b.text; b.pressed.emit(); return s
	return ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Game.gift_shown = true
	var done := 0; var last = null; var ads := {}
	while done < 4:
		await w(0.3)
		var s = get_tree().current_scene
		if s == null or Loader.busy: continue
		if s.name == "Menu":
			if press(["START"]) != "": say("START pressed"); await w(2.0); continue
			if get_tree().root.has_node("Briefing"): continue
			if not ads.has("shop"): ads.shop = 1; s._open("shop"); await w(0.5); for k in 4: say("WATCH " + press(["WATCH"])); await w(0.6)
			if not ads.has("blue"): ads.blue = 1; s._open("pvp"); await w(0.5); say(press(["HOST"])); await w(4.0); press(["CANCEL"]); await w(0.5); say(press(["JOIN"])); await w(4.0); press(["CANCEL"]); await w(0.5); say(press(["FIND BATTLE"])); await w(5.0); say("find: " + press(["OK"]))
			s._open("home"); await w(0.5); say(press(["BATTLE"])); await w(0.8)
			if get_tree().root.has_node("Briefing"): say("briefing ad " + press(["+1"])); await w(0.8)
			continue
		if s.name != "Main": continue
		var m = s
		if m.state == 5:
			if not ads.has("rev%d" % done): ads["rev%d" % done] = 1; say("revive ad " + press(["WATCH AD"])); await w(1.5)
			press(["REVIVE", "GIVE UP"]); await w(1.0); continue
		if m.state == 6:
			if press(["DOUBLE REWARD"]) != "": say("DOUBLE pressed")
			await w(1.2)
			var go := press(["NEXT MISSION", "TRY AGAIN", "CONTINUE"])
			if go != "": done += 1; say("mission over %d, level now %d, %s" % [done, Game.level, go]); await w(2.0); if press(["START"]) != "": say("START pressed again")
			continue
		if m.state != 1: continue
		if not ads.has("help") and not m.first_run: ads.help = 1; m._open_help(); await w(0.6); m.hud._help_choice.emit("man_ad"); say("help ad"); await w(1.0); m.hud._help_choice.emit("")
		while m.state == 7: await fr()
		if m.state != 1: continue
		m.player.hp = maxf(m.player.hp, 60.0)
		var b: Vector2 = await m._find_shot(m.player, m._target())
		if m.state != 1: continue
		m.player.elevation = b.x; m.player.power = b.y; m._fire_button()
		while is_instance_valid(m) and m.state == 2: await fr()
	say("ALL DONE coins %d" % Game.coins)
