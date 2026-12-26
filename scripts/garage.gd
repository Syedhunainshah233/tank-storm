extends Node2D
## GARAGE + MODIFY ROOM: tank workshop ke platform par khara hai.
## TANKS: 11 tanks dekhna, khareedna, chunna.   MODIFY: 6 slots x 5 parts, lagte hi tank par nazar aate hain.

const CLOSE_Y := 500.0
var mode := "tanks"
var look := 0                        # kaunsa tank dekh rahe hain
var slot := 0
var pick := 0                        # MODIFY mein kaunsa part chuna hua
var _root: Control
var _strip: HBoxContainer
var _scroll: ScrollContainer
var _tabs: Array[Button] = []
var _left: Control
var _right: Control
var _ui := {}
var _cards: Array[Button] = []
var _open := 0.0
var _exploded := false
var _toast: Label
var _toast_tw: Tween
var _time := 0.0
var _labels := Node2D.new()

@onready var tank: Tank = $Tank


func _ready() -> void:
	get_tree().paused = false
	Ads.in_battle = false
	Ads.banner(false)
	FX.clear()
	Sfx.stop_world()
	Voice.hush()
	Sfx.ambience("amb_night", -26.0)
	mode = Game.garage_mode
	look = Game.selected
	tank.treadmill = true
	tank.engine_volume = 0.35
	tank.elevation = 9.0
	add_child(_labels)
	_labels.z_index = 20
	_labels.draw.connect(_draw_labels)
	_build()
	_show_mode()
	_place()
	get_viewport().size_changed.connect(_place)


func _place() -> void:
	var v := get_viewport_rect().size
	var s := maxf(v.x / 2000.0, 0.82)
	$Room.scale = Vector2.ONE * s
	$Room.position = Vector2((v.x - 2000.0 * s) * 0.5, CLOSE_Y - 690.0 * s)
	$Lift.position = Vector2(v.x * 0.5 - 10.0, CLOSE_Y - 34.0)
	for i in 3:
		var l: Sprite2D = $Lamps.get_child(i)
		l.position = Vector2(v.x * (0.27 + 0.23 * i), 96)


## Tabs hamesha screen ke andar, chhoti aur bari dono screens par
func _fit_tabs() -> void:
	var wide := floorf(clampf((_root.size.x - 28.0) / _tabs.size() - 8.0, 150.0, 214.0))
	for b in _tabs:
		b.custom_minimum_size.x = wide


func _process(delta: float) -> void:
	_time += delta
	_open = lerpf(_open, 1.0 if _exploded else 0.0, 1.0 - exp(-5.0 * delta))
	tank.explode = _open if _open > 0.002 else 0.0
	var v := get_viewport_rect().size
	tank.scale = Vector2.ONE * lerpf(2.55, 2.0, _open)
	tank.position = Vector2(v.x * 0.5 - lerpf(34.0, 60.0, _open), CLOSE_Y - 74.0 * _open)
	tank.elevation = lerpf(9.0 + sin(_time * 0.6) * 2.5, 0.0, _open)
	for i in 3:
		$Lamps.get_child(i).rotation = sin(_time * 0.8 + i) * 0.02
	_labels.queue_redraw()


# ------------------------------------------------------------- BANANA
func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UI.add_child(_root)
	UI.safe(_root)
	var back := UI.icon_button("back", "steel", _leave)
	UI.place(_root, back, Vector2(16, 12), Vector2(76, 76), 0, 0)
	_ui.title = UI.outline(UI.label("", 44), 14)
	_ui.title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER      # teer ke barabar
	UI.place(_root, _ui.title, Vector2(108, 9), Vector2(420, 70), 0, 0)
	UI.money(_root, Vector2(-318, 18), 1, 0)
	# mode badalna aur parts khol kar dekhna
	_ui.swap = UI.button("", 26, "green", func() -> void:
		mode = "modify" if mode == "tanks" else "tanks"
		_show_mode())
	UI.place(_root, _ui.swap, Vector2(-200, 12), Vector2(230, 76), 0.5, 0)
	_ui.view = UI.icon_button("explode_view", "steel", func() -> void:
		_exploded = not _exploded
		UI.style(_ui.view, "blue" if _exploded else "steel", 14)
		Sfx.ui("unequip", -4.0))
	UI.place(_root, _ui.view, Vector2(42, 12), Vector2(76, 76), 0.5, 0)
	var fire := UI.icon_button("fire", "red", func() -> void:
		if tank._since_fire > 0.7:
			tank.fire_kick(1.0))
	UI.place(_root, fire, Vector2(128, 12), Vector2(76, 76), 0.5, 0)
	# baayan: tank ki taqat
	_left = UI.frame()
	UI.place(_root, _left, Vector2(16, 100), Vector2(296, 392), 0, 0)
	_ui.name = UI.label("", 34, UI.YELLOW)
	_ui.name.position = Vector2(20, 8)
	_left.add_child(_ui.name)
	_ui.about = UI.label("", 18, UI.SOFT, false)
	_ui.about.position = Vector2(20, 52)
	_left.add_child(_ui.about)
	_ui.bars = Control.new()
	_ui.bars.position = Vector2(20, 86)
	_ui.bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_ui.bars)
	_ui.bars.draw.connect(_draw_stats)
	# daayan: rocket ya part ki tafseel + khareedne ka button
	_right = UI.frame()
	UI.place(_root, _right, Vector2(-312, 100), Vector2(296, 392), 1, 0)
	_ui.head = UI.center(UI.label("", 19, UI.SOFT))
	_ui.head.position = Vector2(10, 8)
	_ui.head.size = Vector2(276, 26)
	_right.add_child(_ui.head)
	_ui.pic = UI.image("res://assets/icons/fire.png", Vector2(240, 110))
	_ui.pic.position = Vector2(28, 36)
	_right.add_child(_ui.pic)
	_ui.what = UI.center(UI.label("", 26, UI.YELLOW))
	_ui.what.position = Vector2(10, 148)
	_ui.what.size = Vector2(276, 34)
	_right.add_child(_ui.what)
	_ui.text = UI.center(UI.label("", 19, UI.CREAM, false))
	_ui.text.position = Vector2(16, 182)
	_ui.text.size = Vector2(264, 108)
	_ui.text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right.add_child(_ui.text)
	_ui.buy = UI.button("", 28, "orange", _buy)
	_ui.buy.position = Vector2(18, 298)
	_ui.buy.size = Vector2(260, 82)
	_right.add_child(_ui.buy)
	# neeche: cards ki patti
	var floor_box := ColorRect.new()
	floor_box.color = Color(0.03, 0.04, 0.045, 0.84)
	floor_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(floor_box)
	floor_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	floor_box.offset_top = -218
	floor_box.offset_bottom = 80
	floor_box.offset_left = -200
	floor_box.offset_right = 200
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(tabs)
	tabs.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tabs.offset_left = 0
	tabs.offset_right = 0
	tabs.offset_top = -228
	tabs.offset_bottom = -160
	_ui.tabs = tabs
	for i in Game.SLOTS.size():
		var s: Dictionary = Game.SLOTS[i]
		var b := UI.with_icon(UI.button(s.name, 24, "steel", _set_slot.bind(i), Vector2(190, 68)), s.icon, 36)
		tabs.add_child(b)
		_tabs.append(b)
	_root.resized.connect(_fit_tabs)
	_fit_tabs()
	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 12
	_root.add_child(_scroll)
	_scroll.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 10)
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_scroll.add_child(_strip)
	_toast = UI.center(UI.outline(UI.label("", 28, Color("ffe9a8"))))
	UI.place(_root, _toast, Vector2(-320, 112), Vector2(640, 40), 0.5, 0)
	_toast.modulate.a = 0.0


func _say(text: String) -> void:
	_toast.text = text
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.7)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _show_mode() -> void:
	Game.garage_mode = mode
	var modify := mode == "modify"
	if modify and not Game.owned.has(look):
		look = Game.selected
	_ui.title.text = "MODIFY ROOM" if modify else "GARAGE"
	_ui.swap.text = "ALL TANKS" if modify else "MODIFY"
	UI.with_icon(_ui.swap, "garage" if modify else "engine", 38)
	_ui.tabs.visible = modify
	_scroll.offset_left = 14
	_scroll.offset_right = -14
	_scroll.offset_top = -152 if modify else -206
	_scroll.offset_bottom = -10
	if modify:
		_set_slot(slot)
	else:
		_fill_tanks()


func _clear() -> void:
	for c in _strip.get_children():
		_strip.remove_child(c)
		c.queue_free()
	_cards.clear()


func _new_card(size: Vector2, on_press: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = size
	b.mouse_filter = Control.MOUSE_FILTER_PASS          # taake ungli se patti khisak sake
	b.pressed.connect(func() -> void:
		Sfx.ui("ui_click", -5.0)
		Game.vibrate(10)
		on_press.call())
	_strip.add_child(b)
	_cards.append(b)
	return b


func _skin(b: Button, n: String) -> void:
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, UI.skin(n, 18))


func _text(b: Control, text: String, size: int, color: Color, y: float, h := 26.0) -> Label:
	var l := UI.center(UI.label(text, size, color))
	b.add_child(l)
	l.position = Vector2(0, y)
	l.size = Vector2(b.custom_minimum_size.x, h)
	return l


## Card par qeemat: coin ya diamond
func _price(b: Control, coins: int, gems: int, y: float) -> void:
	var w := b.custom_minimum_size.x
	var ic := UI.image("res://assets/icons/%s.png" % ("diamond" if gems > 0 else "coin"), Vector2(28, 28))
	ic.position = Vector2(w * 0.5 - 46, y)
	b.add_child(ic)
	var l := UI.label(str(gems) if gems > 0 else Game.money(coins), 22, UI.CREAM if Game.can_pay(coins, gems) else Color("ff8a70"))
	l.position = Vector2(w * 0.5 - 12, y)
	b.add_child(l)


# ------------------------------------------------------------- TANKS
func _fill_tanks() -> void:
	_clear()
	for i in Game.TANKS.size():
		var t: Dictionary = Game.TANKS[i]
		var own: bool = Game.owned.has(i)
		var b := _new_card(Vector2(206, 190), func() -> void:
			look = i
			_wake()
			_refresh())
		var pic := UI.image("res://assets/portraits/%s.png" % t.id, Vector2(190, 95))
		pic.position = Vector2(8, 8)
		pic.modulate = Color.WHITE if own else Color(0.55, 0.58, 0.62)
		b.add_child(pic)
		_text(b, t.name, 23, UI.CREAM, 106)
		if own:
			_text(b, "SELECTED" if i == Game.selected else "OWNED", 19, Color("9be36a") if i == Game.selected else UI.SOFT, 142)
		else:
			_price(b, t.price, t.gems, 142)
	_refresh()
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.scroll_horizontal = int(look * 216 - _scroll.size.x * 0.5 + 103)


func _wake() -> void:
	tank._bob_v = -170.0
	FX.dust(tank.global_position, 8, "8a8f92")


# ------------------------------------------------------------- MODIFY
func _set_slot(i: int) -> void:
	slot = i
	pick = Game.part_on(look, Game.SLOTS[slot].id)
	for k in _tabs.size():
		UI.style(_tabs[k], "orange" if k == slot else "steel", 8)
	_fill_parts()


func _fill_parts() -> void:
	_clear()
	var s: Dictionary = Game.SLOTS[slot]
	var own := Game.part_owned(look, s.id)
	var on := Game.part_on(look, s.id)
	for i in 6:
		var b := _new_card(Vector2(200, 136), func() -> void:
			pick = i
			_wake()
			_refresh())
		var pic := TextureRect.new()
		pic.texture = _part_picture(s.id, i)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.position = Vector2(12, 8)
		pic.size = Vector2(176, 62)
		pic.modulate = Color.WHITE if i <= own else Color(0.6, 0.62, 0.66)
		b.add_child(pic)
		_text(b, String(s.parts[i]).to_upper(), 19, UI.CREAM, 72)
		if i == on:
			_text(b, "EQUIPPED", 18, Color("9be36a"), 99)
		elif i <= own:
			_text(b, "OWNED", 18, UI.SOFT, 99)
		elif i == own + 1:
			var p := Game.part_price(look, i)
			_price(b, p[0], p[1], 98)
		else:
			var l := UI.image("res://assets/icons/lock.png", Vector2(26, 26))
			l.position = Vector2(87, 100)
			b.add_child(l)
	_refresh()


## Card ke liye part ki tasveer, tank ki apni atlas se
func _part_picture(id: String, tier: int) -> Texture2D:
	var t: String = Game.TANKS[look].id
	if id == "fuel":
		return UI.piece(load(Tank.FUEL_ART), TankArt.FUEL["fuel_%d" % tier])
	var art: Dictionary = TankArt.PARTS[t]
	var key: String = {"engine": "eng_%d", "tracks": "wheel_%d", "barrel": "bar_%d", "turret": "top_%d", "armor": "sk%d_2"}[id] % tier
	if not art.has(key):
		key = "turret"
	return UI.piece(load("res://assets/tanks/%s.png" % t), art[key])


# ------------------------------------------------------------- DIKHANA
func _wanted() -> Dictionary:
	var on := Game.parts_on(look)
	if mode == "modify":
		on[Game.SLOTS[slot].id] = pick
	return on


func _refresh() -> void:
	var t: Dictionary = Game.TANKS[look]
	var own: bool = Game.owned.has(look)
	tank.dress(look, _wanted())
	tank.rig.modulate = Color.WHITE if own else Color(0.72, 0.74, 0.8)
	_ui.name.text = t.name
	_ui.about.text = t.about
	_ui.bars.queue_redraw()
	for i in _cards.size():
		var sel := i == (pick if mode == "modify" else look)
		var locked := (i > Game.part_owned(look, Game.SLOTS[slot].id) + 1) if mode == "modify" else not Game.owned.has(i)
		_skin(_cards[i], "card_on" if sel else ("card_lock" if locked else "card"))
	var b: Button = _ui.buy
	b.disabled = false
	UI.with_icon(b, "")
	if mode == "tanks":
		var r := Game.rocket_of(look)
		_ui.head.text = "ROCKET"
		_ui.pic.texture = UI.piece(load("res://assets/tanks/%s.png" % t.id), TankArt.PARTS[t.id]["rocket"])
		_ui.what.text = r.name
		_ui.text.text = "%s\nPower %d    Blast %d" % [r.about, roundi(r.damage * r.shots * (4 if t.id == "viper" else 1)), roundi(r.radius)]
		if own:
			var now := look == Game.selected
			b.text = "SELECTED" if now else "SELECT"
			b.disabled = now
			UI.style(b, "green")
		else:
			b.text = str(t.gems) if t.gems > 0 else Game.money(t.price)
			UI.with_icon(b, "diamond" if t.gems > 0 else "coin", 38)
			UI.style(b, "orange" if Game.can_pay(t.price, t.gems) else "red")
		return
	var s: Dictionary = Game.SLOTS[slot]
	var have := Game.part_owned(look, s.id)
	var on := Game.part_on(look, s.id)
	_ui.head.text = "%s   MK %d" % [s.name, pick]
	_ui.pic.texture = _part_picture(s.id, pick)
	_ui.what.text = String(s.parts[pick]).to_upper()
	_ui.text.text = _gain_text(s, pick)
	if pick == on:
		b.text = "EQUIPPED"
		b.disabled = true
		UI.style(b, "green")
	elif pick <= have:
		b.text = "EQUIP"
		UI.style(b, "green")
	elif pick == have + 1:
		var p := Game.part_price(look, pick)
		b.text = str(p[1]) if p[1] > 0 else Game.money(p[0])
		UI.with_icon(b, "diamond" if p[1] > 0 else "coin", 38)
		UI.style(b, "orange" if Game.can_pay(p[0], p[1]) else "red")
	else:
		b.text = "LOCKED"
		b.disabled = true


func _gain_text(s: Dictionary, tier: int) -> String:
	if tier == 0:
		return "Factory part"
	const NAMES := {"speed": "speed", "fuel": "fuel", "grip": "wheel strength", "damage": "damage", "aim": "aim line", "hp": "HP", "block": "armour"}
	var k := 1.5 if Game.TANKS[look].best == s.id else 1.0
	var lines := []
	for g: String in s.gain:
		lines.append("+%d%% %s" % [roundi(s.gain[g] * tier * k * 100.0), NAMES[g]])
	if k > 1.0:
		lines.append("%s speciality: x1.5" % Game.TANKS[look].name)
	return "\n".join(lines)


## HP, damage ... aur chune hue part se kitna barhega (hara) ya ghatega (laal)
func _draw_stats() -> void:
	var c: Control = _ui.bars
	var now := Game.stats_with(look, Game.parts_on(look))
	var new := Game.stats_with(look, _wanted())
	var rows := [["HP", "hp", 330.0], ["DAMAGE", "damage", 2.4], ["SPEED", "speed", 2.6], ["FUEL", "fuel", 3.2], ["ARMOUR", "block", 0.25], ["AIM", "aim", 2.3]]
	for i in rows.size():
		var y := i * 48.0
		var a: float = now[rows[i][1]]
		var b: float = new[rows[i][1]]
		c.draw_string(UI.F8, Vector2(0, y + 16), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.CREAM)
		var text := str(roundi(b)) if rows[i][1] == "hp" else "%d%%" % roundi(b * 100.0)
		var diff := b - a
		if absf(diff) > 0.004:
			text += "  (%s%d%s)" % ["+" if diff > 0 else "", roundi(diff) if rows[i][1] == "hp" else roundi(diff * 100.0), "" if rows[i][1] == "hp" else "%"]
		c.draw_string(UI.F8, Vector2(70, y + 16), text, HORIZONTAL_ALIGNMENT_RIGHT, 186, 18, UI.CREAM if absf(diff) < 0.004 else (Color("9be36a") if diff > 0 else Color("ff8a70")))
		c.draw_rect(Rect2(0, y + 22, 256, 14), Color("0d1113"))
		var lo := minf(a, b)
		c.draw_rect(Rect2(2, y + 24, 252.0 * clampf(lo / rows[i][2], 0.0, 1.0), 10), UI.YELLOW)
		if absf(diff) > 0.004:
			var x0 := 252.0 * clampf(lo / rows[i][2], 0.0, 1.0)
			var x1 := 252.0 * clampf(maxf(a, b) / rows[i][2], 0.0, 1.0)
			c.draw_rect(Rect2(2 + x0, y + 24, x1 - x0, 10), Color("9be36a") if diff > 0 else Color("ff6a4a"))


# ------------------------------------------------------------- KHAREEDNA / LAGANA
func _buy() -> void:
	if mode == "tanks":
		_buy_tank()
		return
	var id: String = Game.SLOTS[slot].id
	if pick <= Game.part_owned(look, id):
		Game.equip_part(look, id, pick)
	elif Game.buy_part(look, id, pick):
		Sfx.ui("ui_buy", -4.0)
	else:
		_poor(Game.part_price(look, pick)[1] > 0)
		return
	_install()
	_fill_parts()


## Part lagne ka maza: ratchet ki awaz, chingariyan, tank ka jhatka
func _install() -> void:
	Sfx.ui("equip", 0.0)
	Game.vibrate(60)
	var spot: Vector2 = {"engine": Vector2(-400, -290), "tracks": Vector2(0, -80), "barrel": Vector2(330, -350), "turret": Vector2(-60, -420), "armor": Vector2(0, -180), "fuel": Vector2(-540, -180)}[Game.SLOTS[slot].id]
	var p := tank.rig.to_global(spot)
	FX._pop("glow", p, 0.5, 2.4, 0.3, Color(1, 0.85, 0.5), true)
	for i in 3:
		FX.sparks(p + Vector2(randf_range(-50, 50), randf_range(-20, 20)), Vector2.UP, 14, 460.0)
	tank._bob_v = 240.0
	tank._pitch_v = 0.5
	_say("%s INSTALLED!" % String(Game.SLOTS[slot].parts[pick]).to_upper())


func _buy_tank() -> void:
	if Game.owned.has(look):
		Game.selected = look
		Game.save_game()
		Sfx.ui("ui_go", -4.0)
		_say("%s READY FOR BATTLE!" % Game.TANKS[look].name)
	elif Game.buy_tank(look):
		Sfx.ui("ui_buy", -1.0)
		Sfx.ui("win", -8.0, 1.2)
		tank.fire_kick(1.0)
		_say("%s IS YOURS!" % Game.TANKS[look].name)
	else:
		_poor(Game.TANKS[look].gems > 0)
		return
	_fill_tanks()


func _poor(gems: bool) -> void:
	Sfx.ui("ui_error", -4.0)
	_say("Not enough diamonds" if gems else "Not enough coins")


# ------------------------------------------------------------- PARTS KE NAAM (exploded view)
func _draw_labels() -> void:
	var a := clampf(_open * 1.6 - 0.6, 0.0, 1.0)
	if a <= 0.0:
		return
	var on := tank.on
	var info := [["turret", tank.part("Turret"), Vector2(-150, -110), Vector2(-60, -50)], ["barrel", tank.barrel, Vector2(300, -20), Vector2(10, -48)],
		["engine", tank.part("Engine"), Vector2(-60, -40), Vector2(16, -56)], ["armor", tank.part("Skirt5"), Vector2(80, 30), Vector2(56, 34)],
		["tracks", tank.road_wheels[4], Vector2(40, 20), Vector2(110, 10)], ["fuel", tank.part("Fuel"), Vector2(-40, 0), Vector2(20, 62)]]
	for i: Array in info:
		var s: Dictionary = Game.SLOTS.filter(func(x: Dictionary) -> bool: return x.id == i[0])[0]
		var text := String(s.parts[int(on.get(i[0], 0))]).to_upper()
		var from: Vector2 = i[1].to_global(i[2])
		var to: Vector2 = from + i[3]
		var w := UI.F8.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_labels.draw_line(from, to, Color(UI.CREAM, a * 0.8), 2.0, true)
		_labels.draw_circle(from, 5.0, Color(UI.YELLOW, a))
		var left := to.x if i[3].x >= 0 else to.x - w
		_labels.draw_rect(Rect2(left - 8, to.y - 16, w + 16, 29), Color(0.07, 0.09, 0.10, a * 0.92))
		_labels.draw_string(UI.F8, Vector2(left, to.y + 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(UI.CREAM, a))


func _leave() -> void:
	Loader.go("menu")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: _leave()
			KEY_LEFT, KEY_A: _step(-1)
			KEY_RIGHT, KEY_D: _step(1)


func _step(d: int) -> void:
	if mode == "tanks":
		look = posmod(look + d, Game.TANKS.size())
		_scroll.scroll_horizontal = int(look * 216 - _scroll.size.x * 0.5 + 103)
	else:
		pick = posmod(pick + d, 6)
	_wake()
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()
