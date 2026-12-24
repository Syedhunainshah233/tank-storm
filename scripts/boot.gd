extends Node
## GAME KHULNA: pehli loading screen. Awazein aur menu load, ads ki ijazat, phir menu.

func _ready() -> void:
	Loader.show_screen()
	Loader.busy = true
	await get_tree().process_frame
	await get_tree().process_frame
	Ads.start()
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
	await Loader.load_all(Loader._needs("menu"), 0.6, 0.95)
	Loader.set_progress(1.0)
	await get_tree().create_timer(0.5).timeout
	await Ads.app_open()
	Loader.finish("menu")
