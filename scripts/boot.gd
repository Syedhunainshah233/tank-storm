extends Node
## GAME KHULNA: loading screen -> awazein (internet ki jaanch sath sath; net na ho to bhi game khulti hai).
##   Pehli dafa ....... koi ad nahi, seedha mission 1. Jeeto ya haaro, phir home page.
##   Us ke baad ....... app open ad, phir home page.

func _ready() -> void:
	Loader.show_screen()
	Loader.busy = true
	Loader.booting = true
	await get_tree().process_frame
	await get_tree().process_frame
	Net.begin()
	var first := Game.first_time()
	Ads.in_battle = first                 # pehli jang khatam hone tak koi ad ya form nahi khulega
	# awazein: har frame mein 6 millisecond, taake screen chalti rahe
	var names := Sfx.all_names()
	var i := 0
	while i < names.size():
		var t := Time.get_ticks_msec()
		while i < names.size() and Time.get_ticks_msec() - t < 6:
			Sfx.stream(names[i])
			i += 1
		Loader.set_progress(0.6 * i / names.size())
		await get_tree().process_frame
	var where := "battle" if first else "menu"
	await Loader.load_all(Loader._needs(where), 0.6, 0.95)
	Loader.set_progress(1.0)
	await get_tree().create_timer(0.5).timeout
	await Net.settle(3.0)
	if not first and Net.online:
		await Ads.app_open()
	Loader.booting = false
	Loader.finish(where)
