extends Node2D
## START MENU: toofani raat, bijli, searchlight, door jang ki chamak, aur aap ka asli tank (tap karein to fire).
## Pages: home, shop, settings, daily, help

var page := "home"
var _pages := {}
var _root: Control
var _toast: Label
var _toast_tw: Tween
var _shop := {}
var _daily: Control
var _dot: Control
var _beams: Array[Sprite2D] = []
var _glows: Array[Sprite2D] = []
var _flash_wait := 1.0
var _jet_wait := 9.0
var _time := 0.0

@onready var tank: Tank = $Tank
@onready var terrain: Terrain = $Terrain
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	get_tree().paused = false
	Ads.in_battle = false
	FX.clear()
	Sfx.stop_world()
	Voice.hush()
	FX.camera = camera
	var map: Dictionary = Game.MAPS[4]
	terrain.generate(77, map, 1, [Vector2(1720, 2080)] as Array[Vector2])
	terrain.wind = 45.0
	$Sky/Background.setup(map)
	$Sky/Background.wind = 45.0
	$Tint.color = Color("c2cad8")
	$Weather.setup("rain")
	$Weather.wind = 45.0
	Sfx.ambience("amb_rain", -10.0)
	tank.terrain = terrain
	tank.set_dust_color(map.dust)
	tank.engine_volume = 0.4
	tank.position = Vector2(1880, terrain.height_at(1880))
	tank.elevation = 16.0
	tank.dress(Game.selected, Game.parts_on(Game.selected))
	_scatter(map)
	_searchlights()
	_fires()
	_build()
	camera.jump(_cam_target() + Vector2(260, -60), 1.5)
	_open("home")
	Ads.banner(true)


func _scatter(map: Dictionary) -> void:
	var x := 900.0
	while x < 3000.0:
		x += randf_range(80.0, 210.0)
		var kind: String = (map.props as Array).pick_random()
		if kind == "barrel" or absf(x - 1900.0) < 230.0:
			continue
		var p := Prop.new()
		$Props.add_child(p)
		p.setup(kind, terrain, x, randf_range(0.85, 1.2))


## Do search lights jo badalon mein ghoomti hain
func _searchlights() -> void:
	for i in 2:
		var b := Sprite2D.new()
		b.texture = load("res://assets/fx/beam.png")
		b.material = FX.add_material
		b.centered = false
		b.offset = Vector2(-128, 0)
		b.scale = Vector2(1.0, 1.7)
		b.modulate = Color(0.75, 0.85, 1.0, 0.30)
		$Sky.add_child(b)
		_beams.append(b)


## Jang ke nishan: jalti hui jagahen aur dhuan
func _fires() -> void:
	for spot: Array in [[1640.0, 1.0], [2150.0, 0.8], [2235.0, 1.3], [1480.0, 0.7]]:
		var x: float = spot[0]
		var k: float = spot[1]
		var y := terrain.height_at(x)
		terrain.crater(Vector2(x, y), 34.0 * k)
		var s := FX.stream("smoke", 22, 3.2, Color(0.09, 0.09, 0.10, 0.6), 14.0, 40.0, Vector2(16, -62), 0.22 * k, 1.2 * k)
		var f := FX.stream("flame", 20, 0.9, Color(1.0, 0.5, 0.14, 0.9), 12.0, 44.0, Vector2(6, -105), 0.18 * k, 0.5 * k, true)
		for p: CPUParticles2D in [s, f]:
			p.direction = Vector2.UP
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(20 * k, 3)
			p.position = Vector2(x, y + 10.0 * k)
			p.preprocess = 3.0
			add_child(p)
		var g := Sprite2D.new()
		g.texture = FX.TEX.glow
		g.material = FX.add_material
		g.modulate = Color(1, 0.45, 0.12, 0.35)
		g.scale = Vector2.ONE * 2.4 * k
		g.position = Vector2(x, y - 14)
		add_child(g)
		_glows.append(g)


# ------------------------------------------------------------- PEECHE KA MANZAR
func _process(delta: float) -> void:
	_time += delta
	var view := get_viewport_rect().size
	for i in _beams.size():
		_beams[i].position = Vector2(view.x * (0.46 + 0.42 * i), view.y * 0.80)
		_beams[i].rotation = PI + sin(_time * (0.32 + i * 0.11) + i * 2.0) * 0.55 + (0.25 if i == 0 else -0.2)
	camera.look_at_point(_cam_target() + Vector2(sin(_time * 0.35) * 14.0, sin(_time * 0.5) * 7.0), 1.95, 1.6)
	tank.elevation = 16.0 + sin(_time * 0.5) * 5.0
	tank.fuel = tank.max_fuel
	for i in _glows.size():
		_glows[i].modulate.a = 0.30 + 0.10 * sin(_time * 9.0 + i * 2.0) + 0.05 * sin(_time * 23.0 + i)
	# door jang: ufaq par chamak
	_flash_wait -= delta
	if _flash_wait <= 0.0:
		_flash_wait = randf_range(0.7, 3.2)
		var s := Sprite2D.new()
		s.texture = FX.TEX.glow
		s.material = FX.add_material
		s.position = Vector2(randf_range(0.3, 1.0) * view.x, view.y * randf_range(0.60, 0.68))
		s.scale = Vector2(2.6, 1.5) * randf_range(0.7, 1.5)
		s.modulate = Color(1, 0.55, 0.2, 0.0)
		$Sky.add_child(s)
		var tw := s.create_tween()
		tw.tween_property(s, "modulate:a", randf_range(0.3, 0.65), 0.06)
		tw.tween_property(s, "modulate:a", 0.0, 0.6)
		tw.tween_callback(s.queue_free)
	# kabhi kabhi jet guzarta hai
	_jet_wait -= delta
	if _jet_wait <= 0.0 and page == "home":
		_jet_wait = randf_range(24.0, 45.0)
		var jet := AirUnit.new()
		jet.setup("jet", 1.0)
		jet.speed = 720.0
		jet.position = camera.position + Vector2(-1500, -170)
		add_child(jet)
		Sfx.play("jet", camera.position, -10.0)
		var tw := create_tween()
		tw.tween_interval(4.6)
		tw.tween_callback(jet.leave)


## Tank screen ke daayein hisse mein
func _cam_target() -> Vector2:
	var view := get_viewport_rect().size / 1.95
	return tank.position + Vector2(-view.x * 0.20, -view.y * 0.17)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and page == "home":
		var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		if absf(p.x - tank.position.x) < 110.0 and absf(p.y - tank.position.y + 40.0) < 70.0 and tank._since_fire > 0.8:
			tank.fire_kick(1.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			_back()
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and page == "home":
			Briefing.open(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and not get_tree().root.has_node("Briefing"):
		_back()


var _exit_time := -9.0


## Phone ka back: page band, home par do dafa dabane se game band
func _back() -> void:
	if page != "home":
		_open("home")
	elif Game.mobile:
		if _time - _exit_time < 2.5:
			Game.quit()
		else:
			_exit_time = _time
			_say("Press back again to exit")


# ------------------------------------------------------------- SCREENS
func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(_root)
	UI.safe(_root)
	for p: String in ["home", "shop", "settings", "daily", "help", "credits"]:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(c)
		UI.full(c)
		_pages[p] = c
	_home(_pages.home)
	_make_shop(_pages.shop)
	_make_settings(_pages.settings)
	_make_daily(_pages.daily)
	_make_help(_pages.help)
	_make_credits(_pages.credits)
	_money = UI.money(_root, Vector2(-396, 20), 1, 0)
	_toast = UI.center(UI.outline(UI.label("", 27, Color("ffd9a8"))))
	UI.place(_root, _toast, Vector2(-450, -52), Vector2(900, 40), 0.5, 1)
	_toast.modulate.a = 0.0


func _open(p: String) -> void:
	page = p
	for k: String in _pages:
		_pages[k].visible = k == p
	var c: Control = _pages[p]
	if p == "settings":                   # "AD CHOICES" ka button baad mein bhi aa sakta hai
		for old in c.get_children():
			old.queue_free()
		_make_settings(c)
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.18)
	Ads.banner(p == "home")
	# home par upar beech mein banner ad hota hai: coins gear ke neeche, taake chhote phone par bhi na chhupein
	_money.offset_left = -316.0 if p == "home" else -396.0
	_money.offset_top = 100.0 if p == "home" else 20.0
	_money.offset_right = _money.offset_left + 300.0
	_money.offset_bottom = _money.offset_top + 50.0
	Ads.native(p == "shop")
	if p == "shop":
		_refresh_shop()
	elif p == "daily":
		_fill_daily()
	elif p == "home":
		_dot.visible = Game.gift_ready()
		_enter()
		_offer_gift()


## Din ka pehla aana: tohfa khud saamne aa jata hai (sirf ek dafa)
func _offer_gift() -> void:
	if Game.gift_shown or not Game.gift_ready():
		return
	Game.gift_shown = true
	await get_tree().create_timer(1.3).timeout
	if page == "home" and not Loader.busy and not Ads.showing and not get_tree().root.has_node("Briefing"):
		_open("daily")
	else:
		Game.gift_shown = false


func _say(text: String) -> void:
	_toast.text = text
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.8)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


## Page ka khaka: dhundla parda, panel, naam aur wapas button
func _page(c: Control, title: String, size: Vector2, y := 0.0) -> Panel:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.55)
	c.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["offset_left", "offset_top"]:
		dim.set(side, -200)
	dim.offset_right = 200
	dim.offset_bottom = 200
	var p := UI.frame()
	UI.place(c, p, Vector2(-size.x * 0.5, -size.y * 0.5 + y), size, 0.5, 0.5)
	var b := UI.icon_button("back", "steel", func() -> void: _open("home"))
	UI.place(c, b, Vector2(20, 16), Vector2(80, 80), 0, 0)
	var t := UI.outline(UI.label(title, 46), 14)
	UI.place(c, t, Vector2(116, 24), Vector2(500, 60), 0, 0)
	return p


# ------------------------------------------------------------- HOME
var _money: Control
var _movers := []                    # [control, kahan se aata hai, kitni der baad]


func _home(c: Control) -> void:
	var logo := UI.image("res://assets/ui/menu_logo.png", Vector2(500, 230))
	UI.place(c, logo, Vector2(12, 98), Vector2(500, 230), 0, 0)
	_movers.append([logo, Vector2(-560, 0), 0.0])
	var lv := UI.panel(UI.PANEL, 14)
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(c, lv, Vector2(20, 18), Vector2(290, 58), 0, 0)
	var star := UI.image("res://assets/icons/star.png", Vector2(42, 42))
	star.position = Vector2(8, 8)
	lv.add_child(star)
	var a := UI.label("MISSION %d" % Game.level, 24, UI.YELLOW)
	a.position = Vector2(58, 0)
	lv.add_child(a)
	var w := UI.label("%d mission%s won" % [Game.wins, "" if Game.wins == 1 else "s"], 17, UI.SOFT, false)
	w.position = Vector2(58, 29)
	lv.add_child(w)
	_movers.append([lv, Vector2(-320, 0), 0.1])
	var gear := UI.icon_button("gear", "steel", func() -> void: _open("settings"))
	UI.place(c, gear, Vector2(-88, 12), Vector2(72, 72), 1, 0)
	# BATTLE
	var play := UI.button("BATTLE", 62, "orange", func() -> void: Briefing.open(self))
	UI.place(c, play, Vector2(48, -86 + 60), Vector2(430, 150), 0, 0.5)
	play.pivot_offset = Vector2(215, 75)
	var goals := UI.center(UI.outline(UI.label(" + ".join(Game.goals_for(Game.level)), 20, Color("ffe9c4")), 8))
	UI.place(c, goals, Vector2(28, 66 + 60), Vector2(470, 30), 0, 0.5)
	_movers.append([play, Vector2(-560, 0), 0.18])
	_movers.append([goals, Vector2(-560, 0), 0.22])
	var pulse := play.create_tween().set_loops()
	pulse.tween_property(play, "self_modulate", Color(1.18, 1.14, 1.05), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "self_modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)
	# neeche: char bare tiles
	var tiles := [["GARAGE", "garage", "green", func() -> void: _garage("tanks")], ["MODIFY", "engine", "green", func() -> void: _garage("modify")],
		["SHOP", "shop", "blue", func() -> void: _open("shop")], ["DAILY", "calendar", "steel", func() -> void: _open("daily")]]
	for i in tiles.size():
		var b := UI.button("", 22, tiles[i][2], tiles[i][3])
		UI.place(c, b, Vector2(30 + i * 146, -152), Vector2(136, 132), 0, 1)
		var ic := UI.image("res://assets/icons/%s.png" % tiles[i][1], Vector2(66, 66))
		ic.position = Vector2(35, 14)
		b.add_child(ic)
		var l := UI.center(UI.outline(UI.label(tiles[i][0], 24), 7))
		b.add_child(l)
		l.position = Vector2(0, 80)
		l.size = Vector2(136, 32)
		_movers.append([b, Vector2(0, 220), 0.28 + i * 0.06])
		if i == 3:                            # laal nishan: tohfa tayyar hai
			_dot = UI.panel(Color("ff4a2c"), 14)
			_dot.position = Vector2(106, 4)
			_dot.size = Vector2(28, 28)
			_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(_dot)
			var ex := UI.center(UI.label("!", 22))
			_dot.add_child(ex)
			UI.full(ex)
	var t := UI.center(UI.outline(UI.label(Game.TANKS[Game.selected].name, 26, Color("dfe8c0")), 9))
	UI.place(c, t, Vector2(-520, -76), Vector2(460, 34), 1, 1)
	_movers.append([t, Vector2(0, 160), 0.4])


## Buttons bahar se phisal kar aate hain
func _enter() -> void:
	for m: Array in _movers:
		var c: Control = m[0]
		if not c.has_meta("home"):
			c.set_meta("home", [c.offset_left, c.offset_top, c.offset_right, c.offset_bottom])
		var h: Array = c.get_meta("home")
		var d: Vector2 = m[1]
		c.offset_left = h[0] + d.x
		c.offset_right = h[2] + d.x
		c.offset_top = h[1] + d.y
		c.offset_bottom = h[3] + d.y
		var tw := c.create_tween()
		tw.tween_interval(m[2])
		tw.tween_property(c, "offset_left", h[0], 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "offset_right", h[2], 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "offset_top", h[1], 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "offset_bottom", h[3], 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _garage(mode: String) -> void:
	Game.garage_mode = mode
	Ads.banner(false)
	Loader.go("garage")


# ------------------------------------------------------------- SHOP
func _make_shop(c: Control) -> void:
	var p := _page(c, "SHOP", Vector2(1200, 440), -40)
	# upar: ad dekh kar muft cheezen
	var free := [["coins", "coin", "+2,500 COINS"], ["gems", "diamond", "+1 DIAMOND"], ["heavy", "ammo_heavy", "+1 HEAVY ROUND"], ["air", "ammo_air", "+1 AIRSTRIKE"]]
	for i in 4:
		var x := 26.0 + i * 289.0
		var f := _card(p, Vector2(x, 24), Vector2(280, 158), free[i][1], free[i][2], "Free: watch one ad")
		var b := UI.with_icon(UI.button("WATCH", 24, "green", _free.bind(free[i][0])), "ad", 32)
		UI.style(b, "green", 5)
		f.add_child(b)
		b.position = Vector2(112, 92)
		b.size = Vector2(154, 58)
	for i in Game.SHOP.size():
		var item: Dictionary = Game.SHOP[i]
		var x := 26.0 + i * 289.0
		var f := _card(p, Vector2(x, 196), Vector2(280, 218), item.icon, item.name, item.about)
		var have := UI.label("", 20, UI.YELLOW)
		have.position = Vector2(112, 92)
		f.add_child(have)
		_shop[item.id] = have
		var b := UI.with_icon(UI.button(str(item.gems if item.gems > 0 else item.price), 28, "orange", _buy.bind(item)), "diamond" if item.gems > 0 else "coin", 34)
		f.add_child(b)
		b.position = Vector2(20, 134)
		b.size = Vector2(240, 72)


func _card(p: Control, pos: Vector2, size: Vector2, icon: String, title: String, about: String) -> Panel:
	var f := Panel.new()
	f.add_theme_stylebox_override("panel", UI.skin("card", 18))
	p.add_child(f)
	f.position = pos
	f.size = size
	var ic := UI.image("res://assets/icons/%s.png" % icon, Vector2(80, 80))
	ic.position = Vector2(16, 24)
	f.add_child(ic)
	var t := UI.label(title, 24)
	t.position = Vector2(112, 16)
	f.add_child(t)
	var a := UI.label(about, 16, UI.SOFT, false)
	a.position = Vector2(112, 48)
	a.size = Vector2(size.x - 122, 42)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.add_child(a)
	return f


func _refresh_shop() -> void:
	for id: String in _shop:
		_shop[id].text = "" if id == "coins" else "You have: %d" % Game.stock[id]


func _free(what: String) -> void:
	if await Ads.rewarded():
		Game.ad_reward(what)
		Sfx.ui("diamond" if what == "gems" else "ui_buy", -2.0)
		_say({"coins": "+2,500 coins!", "gems": "+1 diamond!", "heavy": "+1 heavy round!", "air": "+1 airstrike!"}[what])
	else:
		Sfx.ui("ui_error", -6.0)
		_say("No ad available right now, try again soon")
	_refresh_shop()


func _buy(item: Dictionary) -> void:
	if Game.buy_item(item):
		Sfx.ui("ui_buy", -2.0)
		_say("%s added!" % item.name)
	else:
		Sfx.ui("ui_error", -4.0)
		_say("Not enough diamonds" if item.gems > 0 else "Not enough coins. Win missions to earn more")
	_refresh_shop()


# ------------------------------------------------------------- DAILY CHECK-IN
func _make_daily(c: Control) -> void:
	_daily = _page(c, "DAILY CHECK-IN", Vector2(1160, 440), 50)


func _fill_daily() -> void:
	for k in _daily.get_children():
		k.queue_free()
	var ready := Game.gift_ready()
	var today := Game.gift_today() if ready else (Game.gift_streak - 1) % 7
	var t := UI.center(UI.label("Come back every day. Day 7 gives you a diamond!", 24, UI.SOFT))
	_daily.add_child(t)
	t.position = Vector2(0, 18)
	t.size = Vector2(1160, 36)
	for i in 7:
		var last := i == 6
		var got := i < today or (i == today and not ready)
		var f := Panel.new()
		f.add_theme_stylebox_override("panel", UI.skin("card_on" if i == today and ready else ("card_lock" if not got else "card"), 18))
		_daily.add_child(f)
		f.position = Vector2(24 + i * 150, 70)
		f.size = Vector2(142 if not last else 212, 200)
		var w := f.size.x
		var d := UI.center(UI.label("DAY %d" % (i + 1), 22, UI.YELLOW if i == today else UI.SOFT))
		f.add_child(d)
		d.position = Vector2(0, 6)
		d.size = Vector2(w, 30)
		var ic := UI.image("res://assets/icons/%s.png" % ("diamond" if last else "coin"), Vector2(84, 84))
		ic.position = Vector2(w * 0.5 - 42, 44)
		f.add_child(ic)
		var n := UI.center(UI.label(("1 + %s coins" if last else "%s") % Game.money(Game.DAILY[i][0]), 26 if not last else 24))
		f.add_child(n)
		n.position = Vector2(0, 142)
		n.size = Vector2(w, 40)
		if got:
			f.modulate = Color(0.6, 0.65, 0.65)
			var ok := UI.image("res://assets/icons/check.png", Vector2(90, 90))
			ok.position = Vector2(w * 0.5 - 45, 46)
			ok.modulate = Color("9be36a")
			f.add_child(ok)
	if ready:
		var a := UI.button("CLAIM", 34, "orange", _claim.bind(false))
		_daily.add_child(a)
		a.position = Vector2(280, 300)
		a.size = Vector2(280, 104)
		var b := UI.with_icon(UI.button("DOUBLE COINS", 28, "green", _claim.bind(true)), "ad", 40)
		_daily.add_child(b)
		b.position = Vector2(580, 300)
		b.size = Vector2(320, 104)
	else:
		var n := UI.center(UI.label("Claimed! Come back tomorrow", 30, Color("9be36a")))
		_daily.add_child(n)
		n.position = Vector2(0, 326)
		n.size = Vector2(1160, 44)


func _claim(double: bool) -> void:
	if double and not await Ads.rewarded():
		Sfx.ui("ui_error", -6.0)
		_say("No ad available right now, try again soon")
		return
	var g := Game.take_gift(double)
	Sfx.ui("diamond" if g[1] > 0 else "ui_buy", -1.0)
	_say("+%d coins%s" % [g[0], ("   +%d diamond" % g[1]) if g[1] > 0 else ""])
	_fill_daily()


# ------------------------------------------------------------- SETTINGS
func _make_settings(c: Control) -> void:
	var p := _page(c, "SETTINGS", Vector2(900, 520), 50)
	var rows := [["Sound effects", "sfx"], ["Ambience", "amb"]]
	for i in 2:
		var key: String = rows[i][1]
		var l := UI.label(rows[i][0], 25)
		l.position = Vector2(34, 24 + i * 72)
		p.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = Game.settings[key]
		s.focus_mode = Control.FOCUS_NONE
		s.position = Vector2(260, 22 + i * 72)
		s.size = Vector2(600, 44)
		s.add_theme_stylebox_override("slider", _bar(Color("12181b"), 9))
		s.add_theme_stylebox_override("grabber_area", _bar(UI.YELLOW, 9))
		s.add_theme_stylebox_override("grabber_area_highlight", _bar(UI.YELLOW, 9))
		var knob := _knob()
		for k: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
			s.add_theme_icon_override(k, knob)
		p.add_child(s)
		s.value_changed.connect(func(v: float) -> void:
			Game.settings[key] = v
			Game.apply_settings())
		s.drag_ended.connect(func(_c: bool) -> void:
			Game.save_game()
			Sfx.ui("coin", -4.0))
	_toggle(p, "Screen shake", "shake", Vector2(34, 172))
	_toggle(p, "Voices", "voice", Vector2(34, 262))
	_toggle(p, "Vibration" if Game.mobile else "Full screen", "vibrate" if Game.mobile else "fullscreen", Vector2(464, 172))
	var ql := UI.label("Graphics", 25)
	ql.position = Vector2(464, 278)
	p.add_child(ql)
	var qb: Array[Button] = []
	for i in 3:
		var b := UI.button(["AUTO", "LOW", "HIGH"][i], 21, "steel", func() -> void: pass)
		p.add_child(b)
		b.position = Vector2(578 + i * 96, 262)
		b.size = Vector2(90, 70)
		qb.append(b)
	var paint := func() -> void:
		for i in 3:
			UI.style(qb[i], "green" if int(Game.settings.quality) == i else "steel")
	paint.call()
	for i in 3:
		qb[i].pressed.connect(func() -> void:
			Game.settings.quality = i
			Game.save_game()
			paint.call())
	var links := [["HOW TO PLAY", func() -> void: _open("help")], ["PRIVACY", func() -> void: OS.shell_open(Game.SITE + "privacy.html")],
		["TERMS", func() -> void: OS.shell_open(Game.SITE + "terms.html")]]
	if Ads.has_choices():
		links.append(["AD CHOICES", Ads.show_choices])
	if not Game.mobile:
		links.append(["EXIT", Game.quit])
	var w := (832.0 - (links.size() - 1) * 12.0) / links.size()
	for i in links.size():
		var b := UI.button(links[i][0], 23, "steel", links[i][1])
		p.add_child(b)
		b.position = Vector2(34 + i * (w + 12.0), 372)
		b.size = Vector2(w, 76)
	var by := UI.label("© 2026 SyedTechdevelopers", 18, UI.SOFT, false)
	p.add_child(by)
	by.position = Vector2(38, 466)
	var cr := UI.button("CREDITS", 18, "steel", func() -> void: _open("credits"))
	p.add_child(cr)
	cr.position = Vector2(710, 456)
	cr.size = Vector2(156, 48)


func _bar(c: Color, r: int) -> StyleBoxFlat:
	var s := UI.box(c, r)
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	return s


## Slider ka gol daana (tasveer khud banti hai)
func _knob() -> ImageTexture:
	var i := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	for y in 44:
		for x in 44:
			var d := Vector2(x - 21.5, y - 21.5).length()
			var a := clampf(21.5 - d, 0.0, 1.0)
			i.set_pixel(x, y, Color(UI.CREAM if d < 17.5 else Color("0b0e0f"), a))
	return ImageTexture.create_from_image(i)


func _toggle(p: Control, text: String, key: String, pos: Vector2) -> void:
	var l := UI.label(text, 25)
	l.position = pos + Vector2(0, 16)
	p.add_child(l)
	var b := UI.button("", 25, "green", func() -> void: pass)
	p.add_child(b)
	b.position = pos + Vector2(226, 0)
	b.size = Vector2(170, 70)
	var show_it := func() -> void:
		b.text = "ON" if Game.settings[key] else "OFF"
		UI.style(b, "green" if Game.settings[key] else "steel")
	show_it.call()
	b.pressed.connect(func() -> void:
		Game.settings[key] = not Game.settings[key]
		Game.apply_settings()
		Game.save_game()
		show_it.call())


# ------------------------------------------------------------- CREDITS (awazon ke maalikon ke naam: license ki shart)
const CREDITS := """GAME AND ART:  SyedTechdevelopers

SOUNDS, CC BY (creativecommons.org/licenses/by/4.0 and /by/3.0), edited and mixed
WEL (machine gun), DoctorBoomstick (rifle), battlestar10 (M1 Garand), CGEffex (rocket), Yuval (crane idle),
BoilingSand (Bobcat idling), cliftonmcarlson (Jet Plane 6), mystiscool (fire), ducksingel (Birds of the Weerribben),
Halleck (vehicle hits), JoelAudio (metal hits), Glaneur de sons (fire ignition), FST180081 (brass eject)

VOICES: made with Kokoro-82M (Apache License 2.0)

SOUNDS, CC0
LeMudCrab, morganpurkis, Ali@k, chrscrwfrd18, daveincamas, Walter_Odington, C_Rogers, gevaroy, ngruber, m1a2t3z4,
UncleSigmund, Everard, unfa, klangfabrik, ianjuby, Soundscape_Leuphana, magnuswaker, kyles, rubberduck, Kenney

SOUNDS, PIXABAY
DennisH18, u_3rdmeaw7un, Alex_Jauk, Snoops_Audio, freesound_community, DRAGON-STUDIO

SOFTWARE
Godot Engine (MIT, godotengine.org/license), Godot AdMob plugin by Poing Studios (MIT), Saira Condensed font (SIL OFL)"""


func _make_credits(c: Control) -> void:
	var p := _page(c, "CREDITS", Vector2(1160, 540), 50)
	var l := UI.label(CREDITS, 18, UI.CREAM, false)
	l.add_theme_constant_override("line_spacing", -6)
	l.position = Vector2(34, 20)
	l.size = Vector2(1092, 496)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)


# ------------------------------------------------------------- HOW TO PLAY
func _make_help(c: Control) -> void:
	var p := _page(c, "HOW TO PLAY", Vector2(980, 540), 50)
	var rows := [["target", "AIM", "Drag one finger anywhere. Up and down is the angle, left and right is the power."],
		["fire", "FIRE", "Tap the red button. You and the enemy take turns."],
		["right", "MOVE", "Hold the arrows. Moving uses fuel, and broken wheels make you slower."],
		["zoom_in", "LOOK", "Pinch or use the zoom buttons to look around. Tap the blue button to go back to aiming."],
		["repair", "REPAIR", "A repair kit gives 35% HP and fixes every broken part."],
		["base", "MISSION", "Destroy the tanks, drive forward, then destroy the enemy base."],
		["clock", "TIMER", "Fire within 25 seconds, or you lose the turn. Clear each area in 2:30, or enemy backup arrives."],
		["help", "CALL HELP", "Call a soldier or a friend tank with coins, diamonds or an ad. They fire after your shot."]]
	if not Game.mobile:
		rows[2][2] = "A / D to move, W / S angle, Q / E power, Space to fire, 1 2 3 to change rocket."
	for i in rows.size():
		var y := 14.0 + i * 64.0
		var ic := UI.image("res://assets/icons/%s.png" % rows[i][0], Vector2(46, 46))
		ic.position = Vector2(34, y + 8)
		p.add_child(ic)
		var a := UI.label(rows[i][1], 27, UI.YELLOW)
		a.position = Vector2(104, y + 11)
		p.add_child(a)
		var b := UI.label(rows[i][2], 21, UI.CREAM, false)
		b.position = Vector2(262, y + 1)
		b.size = Vector2(690, 60)
		b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(b)
