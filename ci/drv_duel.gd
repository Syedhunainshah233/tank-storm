extends Node
## TEST ONLY (probe branch): bot battle, then the test script turns the internet off and on. Never contacts the match server
func fr() -> void: await get_tree().process_frame
func say(s: String) -> void: print("HTEST ", s, "  net ", Net.online, " sees_ip ", Net._sees_ip, " no_address ", Net._no_address(), " t ", Time.get_ticks_msec() / 1000.0)
func label(t: String) -> bool:
	for l in get_tree().root.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text.contains(t): return true
	return false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Game.seen = true; Game.gift_shown = true; Ads.in_battle = true
	while get_tree().current_scene == null or get_tree().current_scene.name != "Menu" or Loader.busy: await fr()
	while not Net.online: await fr()
	Ads.in_battle = true; get_tree().current_scene._open("pvp"); Duel.mode = "online"; Duel._busy += 1; Duel._versus_computer()
	while not (get_tree().current_scene is DuelBattle) or Loader.busy: await fr()
	say("BATTLE OPEN"); var t0 := Time.get_ticks_msec()
	while not label("YOU ARE OFFLINE"): await fr()
	say("OFFLINE SCREEN")
	while not label("DEFEATED"): await fr()
	say("DEFEATED"); await get_tree().create_timer(4.0, true, false, true).timeout; say("record %d/%d" % [Game.duel_won, Game.duel_played]); say("ALL DONE")
