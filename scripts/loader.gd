extends CanvasLayer
## LOADING SCREEN (autoload):  Loader.go("battle"), Loader.go("menu"), Loader.go("garage")
## Tasveerein peeche se (thread mein) load hoti hain, is liye screen kabhi nahi atakti.
## Tank asli progress ke sath aage chalta hai. Battle se pehle VS screen.

const SCENES := {"battle": "res://scenes/main.tscn", "menu": "res://scenes/menu.tscn", "garage": "res://scenes/garage.tscn", "duel": "res://scenes/duel.tscn"}
const TIPS := ["Hit the wheels to slow the enemy down.", "Turret hits deal 30% more damage.", "Wind bends your rocket. Check the arrow before you fire.",
	"A rocket that only touches a tank can ricochet and still hurt someone.", "Repair kits fix broken wheels, tracks and barrels.",
	"Move up and down hills to change your firing angle.", "Every tank has its own rocket. Try them all.", "Upgrade the turret to see further along the aim line.",
	"Two phones, no internet: play 1 VS 1 over Bluetooth.", "Win missions and 1 VS 1 battles to rise from SOLDIER to GENERAL.", "You have 25 seconds to fire. Watch the ring around the FIRE button.", "Enemy cars explode. Hit one to hurt the soldiers near it.", "Destroy fuel tanks and drums to hit everything near them.", "A burning engine makes a tank slower every turn.", "Out of fuel too soon? Upgrade FUEL in the Modify Room.", "Zoom out to scout the battlefield, then tap AIM."]

var busy := false
var booting := false                 # game abhi khul rahi hai
var _keep := []                      # jo tasveerein is waqt chahiye
var _root: Control
var _sky: TextureRect
var _hills: TextureRect
var _art: TextureRect
var _shade: TextureRect
var _dark: ColorRect
var _track: Control
var _tip: Label
var _head: Label
var _versus: Control
var _logo: TextureRect
var _value := 0.0
var _shown := 0.0
var _portrait: Texture2D
var _time := 0.0
var _duel := false


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	UI.full(_root)
	_root.visible = false
	_sky = UI.image("res://assets/map_storm/sky.png", Vector2.ZERO)
	_sky.stretch_mode = TextureRect.STRETCH_SCALE
	_root.add_child(_sky)
	UI.full(_sky)
	var hills := UI.image("res://assets/map_storm/hills_near.png", Vector2.ZERO)
	hills.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_root.add_child(hills)
	hills.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hills.offset_left = 0
	hills.offset_right = 0
	hills.offset_top = -420
	hills.offset_bottom = 60
	hills.modulate = Color(0.75, 0.78, 0.85)
	_hills = hills
	# asli poster: sirf aam loading mein (VS wali screen par nahi)
	_art = UI.image("res://assets/ui/key_art.jpg", Vector2.ZERO)
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_root.add_child(_art)
	UI.full(_art)
	_shade = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.74, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.03, 0.03, 0.03, 0.72), Color(0.02, 0.02, 0.02, 0.95)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2.ZERO
	gt.fill_to = Vector2(0, 1)
	_shade.texture = gt
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	UI.full(_shade)
	var dark := ColorRect.new()
	_dark = dark
	dark.color = Color(0.03, 0.045, 0.06, 0.45)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dark)
	UI.full(dark)
	_logo = UI.image("res://assets/ui/menu_logo.png", Vector2(620, 285))
	UI.place(_root, _logo, Vector2(-310, -448), Vector2(620, 285), 0.5, 1)
	_versus = Control.new()
	_versus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_versus)
	UI.full(_versus)
	_head = UI.center(UI.outline(UI.label("LOADING", 26, UI.YELLOW), 10))
	UI.place(_root, _head, Vector2(-300, -218), Vector2(600, 36), 0.5, 1)
	_track = Control.new()
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_root, _track, Vector2(-380, -170), Vector2(760, 90), 0.5, 1)
	_track.draw.connect(_draw_track)
	_tip = UI.center(UI.outline(UI.label("", 22, UI.CREAM, false), 8))
	UI.place(_root, _tip, Vector2(-500, -64), Vector2(1000, 32), 0.5, 1)


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_time += delta
	_shown = move_toward(_shown, _value, delta * maxf(1.4, absf(_value - _shown) * 6.0))
	_track.queue_redraw()


## Tank ki chain jaisi progress bar, us par aap ka tank chalta hai
func _draw_track() -> void:
	var w := _track.size.x
	var y := 66.0
	_track.draw_style_box(UI.box(Color(0.04, 0.05, 0.05, 0.9), 11), Rect2(0, y, w, 22))
	var n := 38
	for i in n:
		var on := float(i) / n < _shown
		var x := 5.0 + i * (w - 10.0) / n
		_track.draw_rect(Rect2(x, y + 4, (w - 10.0) / n - 3.0, 14), Color("ffc02e").lerp(Color("ff7a1f"), float(i) / n) if on else Color(0.2, 0.24, 0.25))
	if _portrait:
		var px := clampf(_shown, 0.0, 1.0) * (w - 130.0)
		_track.draw_texture_rect(_portrait, Rect2(px, y - 66.0 + sin(_time * 22.0) * 1.3, 136, 68), false)


func show_screen(versus := false) -> void:
	_portrait = load("res://assets/portraits/%s.png" % Game.TANKS[Game.selected].id)
	_value = 0.0
	_shown = 0.0
	_tip.text = "TIP:  " + TIPS.pick_random()
	_head.text = "LOADING"
	for c in _versus.get_children():
		c.queue_free()
	for c: CanvasItem in [_logo, _art, _shade]:
		c.visible = not versus
	for c: CanvasItem in [_sky, _hills, _dark, _head]:
		c.visible = versus
	if versus:
		_make_versus()
	_root.visible = true


func set_progress(v: float) -> void:
	_value = maxf(_value, v)


func hide_screen() -> void:
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.3)
	await tw.finished
	_root.visible = false
	_root.modulate.a = 1.0


## Aap ka tank  VS  dushman (tank ya base)
func _make_versus() -> void:
	if _duel:
		_draw_versus("1 VS 1", DuelBattle.map_of(Duel.match_seed).name, Game.callsign, int(Duel.rival.k), str(Duel.rival.n))
		return
	var lv := Game.level
	var stages := Game.stages_for(lv)
	var foe := Game.enemy_for(lv)
	var map := Game.map_for(lv)
	var text: String = foe.name
	if stages.size() > 1 or stages[0] != "tank":
		text = "%d TANKS" % Game.tanks_in(lv) if Game.tanks_in(lv) > 1 else foe.name
		if stages.has("base"):
			text += " + BASE"
	_draw_versus("MISSION %d" % lv, map.name, Game.TANKS[Game.selected].name, foe.skin, text)


func _draw_versus(title: String, place_name: String, mine: String, skin: int, text: String) -> void:
	var t := UI.center(UI.outline(UI.label(title, 52, UI.YELLOW), 16))
	UI.place(_versus, t, Vector2(-400, 60), Vector2(800, 60), 0.5, 0)
	var s := UI.center(UI.outline(UI.label(place_name, 24, UI.CREAM), 10))
	UI.place(_versus, s, Vector2(-400, 118), Vector2(800, 32), 0.5, 0)
	var me := UI.image("res://assets/portraits/%s.png" % Game.TANKS[Game.selected].id, Vector2(440, 220))
	UI.place(_versus, me, Vector2(-520, -190), Vector2(440, 220), 0.5, 0.5)
	var you := UI.center(UI.outline(UI.label(mine, 32, Color("b9da6c")), 12))
	UI.place(_versus, you, Vector2(-520, 34), Vector2(440, 44), 0.5, 0.5)
	var them := UI.image("res://assets/portraits/%s.png" % Game.TANKS[skin].id, Vector2(440, 220))
	them.flip_h = true
	UI.place(_versus, them, Vector2(80, -190), Vector2(440, 220), 0.5, 0.5)
	var name_label := UI.center(UI.outline(UI.label(text, 32, Color("ff9b52")), 12))
	UI.place(_versus, name_label, Vector2(80, 34), Vector2(440, 44), 0.5, 0.5)
	var vs := UI.center(UI.outline(UI.label("VS", 92, Color("ffe14d")), 26))
	UI.place(_versus, vs, Vector2(-90, -140), Vector2(180, 110), 0.5, 0.5)
	vs.pivot_offset = Vector2(90, 55)
	vs.scale = Vector2.ONE * 3.0
	vs.modulate.a = 0.0
	for pair: Array in [[me, -260.0], [them, 260.0]]:
		var c: Control = pair[0]
		var x := c.offset_left
		c.offset_left += pair[1]
		c.offset_right += pair[1]
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "offset_left", x, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "offset_right", x + 440.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var v := vs.create_tween()
	v.tween_interval(0.3)
	v.tween_property(vs, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	v.parallel().tween_property(vs, "modulate:a", 1.0, 0.12)
	v.tween_callback(func() -> void: Sfx.ui("ui_go", -4.0))


func _needs(where: String) -> Array[String]:
	var out: Array[String] = [SCENES[where], "res://assets/tanks/%s.png" % Game.TANKS[Game.selected].id]
	if where == "battle":
		var lv := Game.level
		var map := Game.map_for(lv)
		for n: String in ["sky", "hills_far", "hills_mid", "hills_near"]:
			out.append("res://assets/map_%s/%s.png" % [map.id, n])
		for i in Game.tanks_in(lv):
			var id: String = Game.TANKS[Game.enemy_for(lv, i).skin].id
			out.append("res://assets/tanks/%s.png" % id)
			out.append("res://assets/portraits/%s.png" % id)
		for p: String in map.props:
			out.append("res://assets/props/%s.png" % p)
		if Game.stages_for(lv).has("base"):
			out.append_array(["res://assets/bases/base_%02d.png" % (Game.base_for(lv) + 1), "res://assets/units/soldiers.png", "res://assets/units/weapons.png"])
	elif where == "duel":
		var map := DuelBattle.map_of(Duel.match_seed)
		for n: String in ["sky", "hills_far", "hills_mid", "hills_near"]:
			out.append("res://assets/map_%s/%s.png" % [map.id, n])
		for p: String in map.props:
			out.append("res://assets/props/%s.png" % p)
		for i: int in [Game.selected, int(Duel.rival.k)]:
			out.append("res://assets/tanks/%s.png" % Game.TANKS[i].id)
			out.append("res://assets/portraits/%s.png" % Game.TANKS[i].id)
	elif where == "garage":
		out.append_array(["res://assets/room/room.png", "res://assets/room/lift.png", "res://assets/room/lamp.png"])
		for t: Dictionary in Game.TANKS:
			out.append("res://assets/portraits/%s.png" % t.id)
	var unique: Array[String] = []
	for p in out:
		if not unique.has(p):
			unique.append(p)
	return unique


func go(where: String) -> void:
	if busy:
		return
	busy = true
	var battle := where == "battle" or where == "duel"
	_duel = where == "duel"
	Sfx.ui("ui_whoosh", -6.0)
	show_screen(battle)
	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.22)
	await tw.finished
	get_tree().paused = false
	FX.clear()
	Sfx.stop_world()
	Voice.hush()
	var start := Time.get_ticks_msec()
	await load_all(_needs(where), 0.0, 0.9)
	var least := 2300 if battle else 500
	while Time.get_ticks_msec() - start < least:
		_value = 0.9 * minf(float(Time.get_ticks_msec() - start) / least, 1.0)
		await get_tree().process_frame
	set_progress(1.0)
	finish(where)


## Scene badalna aur parda uthana
func finish(where: String) -> void:
	get_tree().change_scene_to_packed(load(SCENES[where]))
	for i in 3:
		await get_tree().process_frame
	await get_tree().create_timer(0.25, true, false, true).timeout
	busy = false
	hide_screen()


## Files ko thread mein load karna, progress a se b tak
func load_all(paths: Array[String], a: float, b: float) -> void:
	var fresh := []
	for p in paths:
		ResourceLoader.load_threaded_request(p)
	for i in paths.size():
		while ResourceLoader.load_threaded_get_status(paths[i]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		fresh.append(ResourceLoader.load_threaded_get(paths[i]))
		set_progress(lerpf(a, b, float(i + 1) / paths.size()))
	_keep = fresh                        # purani tasveerein yahan chhoot jati hain (phone ki memory bachti hai)
