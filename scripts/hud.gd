extends CanvasLayer
## JANG KI SCREEN: buttons aur bars. main.gd `held` parhta hai ke kaunsa button daba hua hai.
## Sab buttons TouchBtn hain (kai ungliyan ek sath).

signal fire_pressed
signal ammo_pressed(index: int)
signal repair_pressed
signal zoom_pressed(dir: int)
signal go(where: String)            # "next", "again", "menu"
signal help_pressed
signal _revive_choice(what: String)
signal _help_choice(what: String)

const CREAM := UI.CREAM
const SQUAD_PIC := preload("res://assets/portraits/squad.png")
var held := {}
var labels := {}
var player_bar: HealthBar
var foe_bars: Array[HealthBar] = []
var map: MiniMap
var fire_button: TouchBtn
var _turn_ring: Control
var _turn := 25.0
var _turn_all := 25.0
var repair_button: TouchBtn
var ammo_buttons: Array[TouchBtn] = []
var controls: Array[TouchBtn] = []   # sirf aap ki bari mein chalte hain
var paused := false
var duel := false                    # 1 vs 1: PAUSE nahi hota, sirf "chhorna hai?"
var _leave_box: Control
var helping := false                 # HELP ka panel khula hai
var help_button: TouchBtn
var _help_box: Control
var _help_info: Label
var _clock := -1.0
var _clock_box: Control
var _clock_icon: Texture2D
var _root: Control
var _power_bar: Control
var _power := 60.0
var _wind_box: Control
var _wind := 0.0
var _shown_wind := 0.0
var _huge: Control
var _banner: Label
var _banner_tw: Tween
var _hint: Label
var _note: Label                     # banner ke neeche chhoti line
var _note_tw: Tween
var _hint_time := 0.0
var _pause_box: Control
var _earned := 0.0
var _earned_goal := 0
var _arrow: Control
var _pointer := Vector2.INF
var _pointer_text := ""
var _on := false
var _player: Tank
var _parts: Control
var _part_icons: Array[Texture2D] = []
var _view_note: Control
var _view_time := 0.0
var _viewing := false
var _deck: Control                   # chalna, nishana, rockets
var _fire_box: Control
var _look_box: Control
var _top: Control                    # health bars, naqsha, hawa
var _over := false                   # nateeja khula hai
var _cinema := false                 # film jaisa manzar: sab kuch ghayab, upar neeche kaali patti
var _bars: Array[ColorRect] = []
var _info_time := 0.0                # mission ka naam aur maqsad kitni der dikhna hai
var aiming := false                  # ungli se nishana lag raha hai
var _advance: Control
var _counts := []
var _repairs := 0
var _hp_full := true
var _ammo := 0
var _box: Control                    # nateeja, revive waghera


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size.y = 0.0
		add_child(bar)
		_bars.append(bar)
	add_child(_root)
	UI.safe(_root)
	_make_top()
	_make_controls()
	_make_pointer()
	_make_texts()


func setup(player: Tank, t: Terrain) -> void:
	_player = player
	player_bar.tank = player
	player_bar.title = Game.TANKS[player.skin].name
	player_bar.portrait = load("res://assets/portraits/%s.png" % Game.TANKS[player.skin].id)
	player.hurt.connect(player_bar.hit)
	map.player = player
	map.watch(t)
	_counts = [-1, 0, 0]
	var r: Array = TankArt.PARTS[Game.TANKS[player.skin].id]["rocket"]
	ammo_buttons[0].icon = UI.piece(load("res://assets/tanks/%s.png" % Game.TANKS[player.skin].id), r)


## Mare hue dushman ke patle bar hatana (jab bohat sare hon)
func tidy_foes(foes: Array[Node2D]) -> void:
	if foe_bars.size() > 2 and foe_bars.any(func(b: HealthBar) -> bool: return not b.tank.alive):
		set_foes(foes, false)


## Dushmanon ke bars. fresh = naya marhala. 2 se zyada dushman hon to patle bar, taake maidan chhupe nahi
func set_foes(foes: Array[Node2D], fresh := true) -> void:
	for b in foe_bars:
		b.queue_free()
	foe_bars.clear()
	map.foes = foes
	map.set_area(get_parent().stage, 2600.0)
	var shown: Array[Node2D] = []
	shown.assign(foes.filter(func(f: Node2D) -> bool: return fresh or f.alive))
	var small := shown.size() > 2
	var step := 38.0 if small else 80.0
	for i in shown.size():
		var f := shown[i]
		var b := HealthBar.new()
		b.mirrored = true
		b.compact = small
		UI.place(_top, b, Vector2(-276 if small else -390, 12 + i * step), Vector2(262, 34) if small else Vector2(376, 74), 1, 0)
		b.tank = f
		if f is Tank:
			b.title = f.foe_name
			b.portrait = load("res://assets/portraits/%s.png" % Game.TANKS[f.skin].id)
		elif f is Squad:
			b.title = f.data.name
			b.portrait = SQUAD_PIC
		elif f is Heli:
			b.title = f.data.name
			b.portrait = load("res://assets/portraits/heli.png")
		else:
			b.title = f.data.name
			b.portrait = load("res://assets/icons/base.png")
		f.hurt.connect(b.hit)
		foe_bars.append(b)
	var y := 14.0 + shown.size() * step
	for c: Control in [labels.coin_box, labels.pause]:
		c.offset_bottom += y - c.offset_top
		c.offset_top = y
	if not fresh:
		return
	_info_time = 9.0
	labels.goal.text = "STAGE %d / %d   %s" % [get_parent().stage + 1, get_parent().stages.size(),
		_goal_text(foes)]


func _goal_text(foes: Array[Node2D]) -> String:
	var air := foes.any(func(f: Node2D) -> bool: return f is Heli)
	if foes[0] is EnemyBase:
		return "DESTROY THE BASE" + (" AND HELICOPTER" if air else "")
	if air:
		return "DESTROY THE TANK AND HELICOPTER"
	return "DESTROY THE ENEMY TANK" if foes.size() == 1 else "DESTROY BOTH TANKS"


func _process(delta: float) -> void:
	_shown_wind = lerpf(_shown_wind, _wind, 1.0 - exp(-4.0 * delta))
	_wind_box.queue_redraw()
	_earned = lerpf(_earned, _earned_goal, 1.0 - exp(-7.0 * delta))
	labels.earned.text = "+%d" % roundi(_earned)
	_hint_time -= delta
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_time > 0.0 else 0.0, delta * 5.0)
	_arrow.queue_redraw()
	_parts.queue_redraw()
	_fade_groups(delta)
	if _advance.visible:
		_advance.queue_redraw()


## Jahaz aur airstrike ke waqt poori screen manzar ke liye khaali
func cinema(on: bool) -> void:
	_cinema = on


# ------------------------------------------------------------- upar
func _make_top() -> void:
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top)
	UI.full(_top)
	player_bar = HealthBar.new()
	player_bar.show_fuel = true
	UI.place(_top, player_bar, Vector2(14, 12), Vector2(376, 92), 0, 0)
	# parts ki halat: engine, pahiye, barrel, turret, body
	_parts = Control.new()
	_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_top, _parts, Vector2(20, 110), Vector2(240, 38), 0, 0)
	for slot: Dictionary in Game.SLOTS:
		if slot.id == "fuel":                   # fuel ka hissa zakhmi nahi hota
			continue
		_part_icons.append(load("res://assets/icons/%s.png" % slot.icon))
	_parts.draw.connect(_draw_parts)
	map = MiniMap.new()
	UI.place(_top, map, Vector2(-206, 12), Vector2(412, 56), 0.5, 0)
	# hawa
	var w := UI.panel(UI.PANEL, 10)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_top, w, Vector2(-130, 74), Vector2(260, 34), 0.5, 0)
	var t := UI.label("WIND", 17, UI.SOFT)
	t.position = Vector2(12, 4)
	w.add_child(t)
	labels.wind = UI.label("0", 19)
	labels.wind.position = Vector2(212, 3)
	labels.wind.size = Vector2(38, 26)
	labels.wind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(labels.wind)
	_wind_box = Control.new()
	_wind_box.position = Vector2(134, 17)
	_wind_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_wind_box)
	_wind_box.draw.connect(_draw_wind)
	# ghari: is se pehle ilaqa saaf karo
	_clock_box = Control.new()
	_clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_top, _clock_box, Vector2(138, 74), Vector2(96, 34), 0.5, 0)
	_clock_icon = load("res://assets/icons/clock.png")
	_clock_box.draw.connect(_draw_clock)
	_clock_box.visible = false
	labels.goal = UI.center(UI.outline(UI.label("", 18, UI.YELLOW), 8))
	UI.place(_top, labels.goal, Vector2(-300, 110), Vector2(600, 26), 0.5, 0)
	# is jang ki kamai + pause
	var c := UI.panel(UI.PANEL, 21)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_top, c, Vector2(-222, 94), Vector2(136, 44), 1, 0)
	labels.coin_box = c
	var ic := UI.image("res://assets/icons/coin.png", Vector2(34, 34))
	ic.position = Vector2(6, 5)
	c.add_child(ic)
	labels.earned = UI.label("+0", 24, UI.YELLOW)
	labels.earned.position = Vector2(48, 5)
	c.add_child(labels.earned)
	var p := TouchBtn.new("pause")
	UI.place(_top, p, Vector2(-78, 94), Vector2(62, 62), 1, 0)
	p.down.connect(toggle_pause)
	labels.pause = p
	labels.level = UI.outline(UI.label("", 18, CREAM), 8)
	UI.place(_top, labels.level, Vector2(22, 222), Vector2(360, 26), 0, 0)


## Hara = theek, pila = zakhmi, laal = toota hua
func _draw_parts() -> void:
	if not is_instance_valid(_player):
		return
	var s := _player.hurts.summary()
	var i := 0
	for slot: Dictionary in Game.SLOTS:
		if not s.has(slot.id):
			continue
		var bad: float = clampf(s[slot.id], 0.0, 1.0)
		var r := Rect2(i * 48.0, 0, 38, 38)
		var col := HealthBar.health_color(1.0 - bad)
		if bad >= 0.99:
			col = Color("8a2a1e").lerp(Color("ff5a3c"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01))
		_parts.draw_style_box(UI.box(Color(0.05, 0.06, 0.06, 0.8), 9), r)
		_parts.draw_rect(Rect2(r.position + Vector2(4, 32), Vector2(30, 3)), Color(0, 0, 0, 0.6))
		_parts.draw_rect(Rect2(r.position + Vector2(4, 32), Vector2(30 * (1.0 - bad), 3)), col)
		_parts.draw_texture_rect(_part_icons[i], Rect2(r.position + Vector2(7, 4), Vector2(24, 24)), false, col.lightened(0.15))
		i += 1


## Baaqi waqt. Manfi = ghari ghayab
## Aap ki bari mein kitne second baaqi hain
func show_turn(left: float, all: float) -> void:
	_turn = left
	_turn_all = all
	_turn_ring.queue_redraw()


func _draw_turn() -> void:
	var k := clampf(_turn / _turn_all, 0.0, 1.0)
	var mid := Vector2(72.0, 112.0)          # FIRE button ka markaz
	var beat := (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.014)) if _turn <= 5.0 else 0.0
	var c := Color("8fe05a") if _turn > 10.0 else (Color("ffc83c") if _turn > 5.0 else Color("ff4a30").lerp(Color("ffd0c0"), beat * 0.6))
	_turn_ring.draw_arc(mid, 67.0, 0.0, TAU, 56, Color(0.03, 0.04, 0.04, 0.72), 11.0, true)
	if k > 0.0:
		_turn_ring.draw_arc(mid, 67.0, -PI * 0.5, -PI * 0.5 + TAU * k, 56, c, 7.0, true)
	var box := Rect2(38, 0, 68, 34)
	_turn_ring.draw_style_box(UI.box(Color(0.62, 0.1, 0.06, 0.92) if _turn <= 5.0 else UI.PANEL, 10), box)
	_turn_ring.draw_string(UI.F8, Vector2(box.position.x, 26), str(ceili(_turn)), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25 + int(beat * 3.0), Color("fff4dc") if _turn <= 5.0 else c)


func show_clock(t: float) -> void:
	_clock_box.visible = t >= 0.0
	if ceili(t) != ceili(_clock) or t < 31.0:
		_clock = t
		_clock_box.queue_redraw()


func _draw_clock() -> void:
	var low := _clock <= (5.5 if duel else 30.5)
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.018 if _clock <= 10.0 else 0.008))
	var back := Color(0.62, 0.1, 0.06, 0.9).lerp(UI.PANEL, beat * 0.8) if low else UI.PANEL
	_clock_box.draw_style_box(UI.box(back, 10), Rect2(Vector2.ZERO, _clock_box.size))
	var c := Color("ffb09a") if low else CREAM
	_clock_box.draw_texture_rect(_clock_icon, Rect2(7, 5, 24, 24), false, c)
	var t := ceili(_clock)
	_clock_box.draw_string(UI.F8, Vector2(36, 25), "%d:%02d" % [t / 60, t % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, c)


func _draw_wind() -> void:
	_wind_box.draw_line(Vector2(-66, 0), Vector2(66, 0), Color(0, 0, 0, 0.55), 9.0)
	var x := _shown_wind / 100.0 * 56.0
	_wind_box.draw_line(Vector2.ZERO, Vector2(x, 0), Color("8fd0dc"), 7.0)
	if absf(x) > 3.0:
		var d := signf(x)
		var k := Color("8fd0dc")
		_wind_box.draw_primitive(PackedVector2Array([Vector2(x, -9), Vector2(x + 11 * d, 0), Vector2(x, 9)]), PackedColorArray([k, k, k]), PackedVector2Array())
	_wind_box.draw_line(Vector2(0, -7), Vector2(0, 7), CREAM, 2.0)


func set_wind(w: float) -> void:
	_wind = w
	labels.wind.text = str(roundi(absf(w)))


func earned(total: int) -> void:
	_earned_goal = total


# ------------------------------------------------------------- neeche ke buttons
func _btn(where: Control, icon: String, pos: Vector2, size: float, ax: float, ay: float, skin := "round") -> TouchBtn:
	var b := TouchBtn.new(icon, skin)
	UI.place(where, b, pos, Vector2(size, size), ax, ay)
	return b


func _hold(where: Control, icon: String, action: String, pos: Vector2, size: float, ax: float, ay: float) -> TouchBtn:
	var b := _btn(where, icon, pos, size, ax, ay)
	b.down.connect(func() -> void: held[action] = true)
	b.up.connect(func() -> void: held[action] = false)
	controls.append(b)
	return b


## Sab controls neeche ki ek patli line mein (sirf zameen ke upar), taake maidan saaf nazar aaye.
## Rocket hawa mein ho ya dushman ki bari ho to poori line ghayab ho jati hai.
func _make_controls() -> void:
	_deck = _group()
	_fire_box = _group()
	_look_box = _group()
	# baayan angutha: chalna
	_hold(_deck, "left", "left", Vector2(16, -106), 90, 0, 1)
	_hold(_deck, "right", "right", Vector2(126, -106), 90, 0, 1)
	# beech: do alag dabbe.   [neeche] 25 ANGLE [upar]      [-] 60 POWER [+]
	var pa := _deck_box(-372.0, 236.0)
	_hold(_deck, "barrel_down", "down", Vector2(-363, -83), 64, 0.5, 1)
	_hold(_deck, "barrel_up", "up", Vector2(-209, -83), 64, 0.5, 1)
	labels.angle = UI.center(UI.label("25", 29))
	labels.angle.position = Vector2(76, 7)
	labels.angle.size = Vector2(84, 38)
	pa.add_child(labels.angle)
	var a := UI.center(UI.label("ANGLE", 15, UI.SOFT))
	pa.add_child(a)
	a.position = Vector2(76, 47)
	a.size = Vector2(84, 22)
	var pb := _deck_box(-112.0, 248.0)
	_hold(_deck, "minus", "less", Vector2(-103, -83), 64, 0.5, 1)
	_hold(_deck, "plus", "more", Vector2(63, -83), 64, 0.5, 1)
	labels.power = UI.center(UI.label("60", 29, UI.YELLOW))
	labels.power.position = Vector2(82, 0)
	labels.power.size = Vector2(84, 36)
	pb.add_child(labels.power)
	_power_bar = Control.new()
	_power_bar.position = Vector2(88, 38)
	_power_bar.size = Vector2(72, 10)
	_power_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.add_child(_power_bar)
	_power_bar.draw.connect(func() -> void:
		_power_bar.draw_rect(Rect2(0, 0, 72, 10), Color("0d100b"))
		for i in 10:
			var k := i / 10.0
			_power_bar.draw_rect(Rect2(2 + i * 6.9, 2, 5.4, 6), Color("f2d25c").lerp(Color("e5452d"), k) if _power / 100.0 > k + 0.001 else Color("2b3026")))
	var q := UI.center(UI.label("POWER", 15, UI.SOFT))
	pb.add_child(q)
	q.position = Vector2(82, 51)
	q.size = Vector2(84, 22)
	# daayan angutha: FIRE, us ke barabar rockets aur repair
	_turn_ring = Control.new()             # FIRE button ke gird 25 second ka ghera
	_turn_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	const EDGE := Vector2(-28, -20)        # screen ke kinare se fasla
	UI.place(_fire_box, _turn_ring, Vector2(-148, -186) + EDGE, Vector2(144, 184), 1, 1)
	_turn_ring.draw.connect(_draw_turn)
	fire_button = _btn(_fire_box, "fire", Vector2(-138, -136) + EDGE, 124, 1, 1, "round_red")
	fire_button.down.connect(func() -> void: fire_pressed.emit())
	for i in 3:
		var b := _btn(_deck, ["ammo_shell", "ammo_heavy", "ammo_air"][i], Vector2(-489 + i * 79, -81), 64, 1, 1)
		b.grow = 6.0
		b.down.connect(func() -> void: ammo_pressed.emit(i))
		ammo_buttons.append(b)
	repair_button = _btn(_deck, "repair", Vector2(-252, -81), 64, 1, 1)
	repair_button.grow = 6.0
	repair_button.down.connect(func() -> void: repair_pressed.emit())
	# zoom: sirf dekhne ke liye, upar kone mein
	var zi := _btn(_look_box, "zoom_in", Vector2(18, 160), 56, 0, 0)
	zi.down.connect(func() -> void: zoom_pressed.emit(1))
	var zo := _btn(_look_box, "zoom_out", Vector2(90, 160), 56, 0, 0)
	zo.down.connect(func() -> void: zoom_pressed.emit(-1))
	controls.append_array([zi, zo])
	_hold(_look_box, "eye", "look", Vector2(162, 160), 56, 0, 0)
	# HELP: soldier ya dost tank bulana (pehli mission mein nahi)
	help_button = _btn(_look_box, "help", Vector2(234, 160), 56, 0, 0)
	help_button.down.connect(func() -> void: help_pressed.emit())
	controls.append(help_button)
	help_button.visible = not Game.first_time()
	for b: TouchBtn in _look_box.get_children():
		b.grow = 6.0
	_view_note = UI.panel(Color(0.05, 0.16, 0.22, 0.85), 14)
	_view_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_root, _view_note, Vector2(-250, -58), Vector2(500, 44), 0.5, 1)
	var n := UI.center(UI.label("VIEW MODE   Drag to look around, tap the blue button to aim", 19, Color("bfeaff")))
	_view_note.add_child(n)
	UI.full(n)
	_view_note.modulate.a = 0.0


func _deck_box(x: float, w: float) -> Panel:
	var p := UI.panel(Color(0.06, 0.075, 0.08, 0.72), 18)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_deck, p, Vector2(x, -90), Vector2(w, 78), 0.5, 1)
	return p


## Buttons ka gucchha jo ek sath ghayab / zahir hota hai
func _group() -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(g)
	UI.full(g)
	g.modulate.a = 0.0
	return g


func _fade_groups(delta: float) -> void:
	_view_time -= delta
	var deck := 1.0 if _on and not _viewing else 0.0
	if deck > 0.0 and aiming:                 # ungli se nishana lagate waqt buttons halke
		deck = 0.3
	var speed := delta * 6.0
	for pair: Array in [[_deck, deck], [_fire_box, 1.0 if _on else 0.0], [_look_box, 0.9 if _on else 0.0]]:
		var g: Control = pair[0]
		g.modulate.a = move_toward(g.modulate.a, pair[1], speed)
		g.visible = g.modulate.a > 0.01
	_view_note.modulate.a = move_toward(_view_note.modulate.a, 1.0 if _viewing and _view_time > 0.0 else 0.0, speed)
	_top.modulate.a = move_toward(_top.modulate.a, 0.0 if _cinema or _over else 1.0, delta * 4.0)
	_top.visible = _top.modulate.a > 0.01
	for i in 2:
		_bars[i].size.y = move_toward(_bars[i].size.y, 54.0 if _cinema else 0.0, delta * 160.0)
		_bars[i].size.x = _root.get_viewport_rect().size.x
		_bars[i].position.y = 0.0 if i == 0 else _root.get_viewport_rect().size.y - _bars[i].size.y
	_info_time -= delta
	labels.goal.modulate.a = move_toward(labels.goal.modulate.a, 1.0 if _info_time > 0.0 else 0.0, delta * 2.0)
	labels.level.modulate.a = labels.goal.modulate.a


## Zoom ya ghoomna: FIRE ki jagah neela nishane wala button, line ghayab
func view_mode(on: bool) -> void:
	if on and not _viewing:
		_view_time = 3.0
	_viewing = on
	fire_button.set_skin("round_blue" if on else "round_red")
	fire_button.set_icon("crosshair" if on else "fire")
	fire_button.refresh()


func release_all() -> void:
	held.clear()
	for b in controls:
		b.release()
	held.clear()


func show_ammo(selected: int, counts: Array, repairs: int, hp_full: bool) -> void:
	_ammo = selected
	_counts = counts
	_repairs = repairs
	_hp_full = hp_full
	for i in 3:
		var b := ammo_buttons[i]
		b.badge = "" if counts[i] < 0 else str(counts[i])
		b.selected = i == selected and _on
		b.disabled = not _on or counts[i] == 0
		b.refresh()
	repair_button.badge = str(repairs)
	repair_button.disabled = not _on or repairs == 0 or hp_full
	repair_button.refresh()


func show_aim(elev: float, power: float) -> void:
	labels.angle.text = "%d°" % roundi(elev)
	labels.power.text = str(roundi(power))
	_power = power
	_power_bar.queue_redraw()


func enable(on: bool) -> void:
	_on = on
	if not on:
		release_all()
		view_mode(false)
	for b in controls:
		b.disabled = not on
		b.refresh()
	fire_button.disabled = not on
	fire_button.refresh()
	if not _counts.is_empty():
		show_ammo(_ammo, _counts, _repairs, _hp_full)


# ------------------------------------------------------------- dushman kis taraf hai
func _make_pointer() -> void:
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_arrow)
	UI.full(_arrow)
	_arrow.draw.connect(func() -> void:
		if _pointer == Vector2.INF:
			return
		var s := _arrow.size
		var right := _pointer.x > s.x * 0.5
		var x := s.x - 34.0 if right else 34.0
		var y := clampf(_pointer.y, 250.0, s.y - 256.0)      # FIRE ke gird timer se upar
		var d := 1.0 if right else -1.0
		var bob := sin(Time.get_ticks_msec() * 0.006) * 4.0
		var c := Color("ff9b52")
		_arrow.draw_primitive(PackedVector2Array([Vector2(x + bob * d, y - 15), Vector2(x + 20 * d + bob * d, y), Vector2(x + bob * d, y + 15)]),
			PackedColorArray([c, c, c]), PackedVector2Array())
		var w := UI.F8.get_string_size(_pointer_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var tx := x - w - 12.0 if right else x + 14.0
		_arrow.draw_string_outline(UI.F8, Vector2(tx, y + 8), _pointer_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color("12150f"))
		_arrow.draw_string(UI.F8, Vector2(tx, y + 8), _pointer_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c))


## Dushman screen se bahar ho to teer aur fasla
func point_to(screen_pos: Vector2, meters: int) -> void:
	if screen_pos.x > 0.0 and screen_pos.x < _root.get_viewport_rect().size.x:
		_pointer = Vector2.INF
	else:
		_pointer = screen_pos
		_pointer_text = "%d m" % meters


func no_pointer() -> void:
	_pointer = Vector2.INF


# ------------------------------------------------------------- likhai
func _make_texts() -> void:
	_banner = UI.center(UI.outline(UI.label("", 58), 18))
	UI.place(_root, _banner, Vector2(-500, 160), Vector2(1000, 84), 0.5, 0)
	_banner.pivot_offset = Vector2(500, 42)
	_banner.modulate.a = 0.0
	_note = UI.center(UI.outline(UI.label("", 30, UI.YELLOW), 12))
	UI.place(_root, _note, Vector2(-450, 236), Vector2(900, 40), 0.5, 0)
	_note.modulate.a = 0.0
	_hint = UI.center(UI.outline(UI.label("", 25, Color("ffd9a8"))))
	UI.place(_root, _hint, Vector2(-450, -148), Vector2(900, 36), 0.5, 1)
	_hint.modulate.a = 0.0
	# "aage barho" ke teer
	_advance = Control.new()
	_advance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_root, _advance, Vector2(-200, 170), Vector2(400, 120), 0.5, 0)
	_advance.visible = false
	_advance.draw.connect(func() -> void:
		var t := Time.get_ticks_msec() * 0.004
		_advance.draw_string_outline(UI.F8, Vector2(0, 40), "ADVANCE", HORIZONTAL_ALIGNMENT_CENTER, 400, 46, 14, Color("11150f"))
		_advance.draw_string(UI.F8, Vector2(0, 40), "ADVANCE", HORIZONTAL_ALIGNMENT_CENTER, 400, 46, UI.YELLOW)
		for i in 5:
			var a := 0.25 + 0.75 * maxf(0.0, sin(t - i * 0.7))
			var x := 90.0 + i * 46.0
			var pts := PackedVector2Array([Vector2(x, 62), Vector2(x + 22, 84), Vector2(x, 106)])
			_advance.draw_polyline(pts, Color("11150f"), 16.0)
			_advance.draw_polyline(pts, Color(UI.YELLOW, a), 9.0))


func advance(on: bool) -> void:
	_advance.visible = on


func banner(text: String, color := CREAM) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.scale = Vector2.ONE * 1.5
	_banner.modulate.a = 0.0
	if _banner_tw:
		_banner_tw.kill()
	_banner_tw = create_tween()
	_banner_tw.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tw.parallel().tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tw.tween_interval(1.0)
	_banner_tw.tween_property(_banner, "modulate:a", 0.0, 0.3)


## Film jaisa manzar: chalti hui likhai foran ghayab
func hush() -> void:
	for tw: Tween in [_banner_tw, _note_tw]:
		if tw:
			tw.kill()
	for l: Label in [_banner, _note, _hint]:
		create_tween().tween_property(l, "modulate:a", 0.0, 0.2)


## TIGER ki entry: poori screen par naam girta hai. Khaali = hatao
func big_title(text: String, below: String) -> void:
	if _huge == null:
		_huge = Control.new()
		_huge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(_root, _huge, Vector2(-600, 48), Vector2(1200, 250), 0.5, 0)
		_huge.pivot_offset = Vector2(600, 110)
		var a := UI.center(UI.outline(UI.label("", 190, Color("ff4a2a")), 34))
		var b := UI.center(UI.outline(UI.label("", 44, Color("ffd9a0")), 16))
		UI.place(_huge, a, Vector2.ZERO, Vector2(1200, 200), 0, 0)
		UI.place(_huge, b, Vector2(0, 196), Vector2(1200, 54), 0, 0)
	var tw := create_tween()
	if text == "":
		tw.tween_property(_huge, "modulate:a", 0.0, 0.25)
		return
	_huge.get_child(0).text = text
	_huge.get_child(0).add_theme_font_size_override("font_size", 190 if text.length() < 8 else 138)
	_huge.get_child(1).text = below
	_huge.scale = Vector2.ONE * 3.2
	_huge.modulate.a = 0.0
	tw.tween_property(_huge, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(_huge, "modulate:a", 1.0, 0.12)
	tw.tween_callback(func() -> void: FX.shake(0.6))
	tw.tween_property(_huge, "scale", Vector2.ONE * 1.06, 2.4)


## Banner ke neeche ek line (jaise "+4 SOLDIERS")
func note(text: String, seconds := 2.2) -> void:
	_note.text = text
	if _note_tw:
		_note_tw.kill()
	_note_tw = create_tween()
	_note_tw.tween_interval(0.25)
	_note_tw.tween_property(_note, "modulate:a", 1.0, 0.2)
	_note_tw.tween_interval(seconds)
	_note_tw.tween_property(_note, "modulate:a", 0.0, 0.3)


func hint(text: String, seconds := 1.6) -> void:
	_hint.text = text
	_hint_time = seconds


## Shuru mein: mission ka naam aur maqsad
func mission_card(level: int, place_name: String, goals: Array) -> void:
	var p := UI.frame()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := 116.0 + goals.size() * 38.0
	UI.place(_root, p, Vector2(-250, -h * 0.5 - 40), Vector2(500, h), 0.5, 0.5)
	p.pivot_offset = Vector2(250, h * 0.5)
	var t := UI.center(UI.label("MISSION %d" % level, 46, UI.YELLOW))
	p.add_child(t)
	t.position = Vector2(0, 10)
	t.size = Vector2(500, 50)
	var s := UI.center(UI.label(place_name, 21, UI.SOFT))
	p.add_child(s)
	s.position = Vector2(0, 58)
	s.size = Vector2(500, 28)
	for i in goals.size():
		var g := UI.center(UI.label(goals[i], 25))
		p.add_child(g)
		g.position = Vector2(0, 94 + i * 38)
		g.size = Vector2(500, 34)
	p.scale = Vector2(0.6, 0.0)
	Sfx.ui("ui_go", -6.0)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


# ------------------------------------------------------------- PAUSE
func toggle_pause() -> void:
	if duel:
		_ask_leave()
		return
	if helping or (_pause_box == null and get_tree().paused):
		return
	paused = not paused
	get_tree().paused = paused
	if not paused:
		_pause_box.queue_free()
		_pause_box = null
		return
	release_all()
	_pause_box = _overlay(Vector2(440, 440))
	var box: Control = _pause_box.get_node("Box")
	_title(box, "PAUSED", 46, UI.YELLOW, 14)
	_big(box, "RESUME", "orange", 84, toggle_pause)
	_big(box, "RESTART MISSION", "green", 168, func() -> void: _leave("again"))
	_big(box, _sound_text(), "steel", 252, _toggle_sound).name = "Sound"
	_big(box, "MAIN MENU", "steel", 336, func() -> void: _leave("menu"))


## 1 VS 1: jang nahi rukti, sirf poochta hai ke chhorna hai
func _ask_leave() -> void:
	if _over:
		return
	if is_instance_valid(_leave_box):
		close_leave()
		return
	release_all()
	_leave_box = _overlay(Vector2(480, 380))
	var box: Control = _leave_box.get_node("Box")
	_title(box, "LEAVE THE BATTLE?", 42, UI.YELLOW, 14)
	_title(box, "The battle does not stop. If you leave, you lose", 20, UI.SOFT, 68)
	_big(box, "KEEP FIGHTING", "orange", 112, close_leave)
	_big(box, _sound_text(), "steel", 196, func() -> void:
		Game.settings.sfx = 0.0 if Game.settings.sfx > 0.01 else 1.0
		Game.settings.amb = 0.0 if Game.settings.sfx < 0.01 else 0.8
		Game.apply_settings()
		Game.save_game()
		(_leave_box.get_node("Box/Sound") as Button).text = _sound_text()).name = "Sound"
	_big(box, "LEAVE", "red", 280, func() -> void: go.emit("leave"))


var _off_box: Control = null


func close_leave() -> void:
	if is_instance_valid(_leave_box):
		_leave_box.queue_free()
	_leave_box = null


## 1 VS 1: net chala gaya. Jang ruki hui hai (tree paused), sirf yeh dabba chalta hai
func show_offline() -> void:
	if is_instance_valid(_off_box):
		return
	release_all()
	_off_box = _overlay(Vector2(600, 330))
	var box: Control = _off_box.get_node("Box")
	_title(box, "YOU ARE OFFLINE", 50, Color("ff8a70"), 22)
	_title(box, "The battle has stopped", 26, CREAM, 92)
	_title(box, "Turn on Wi-Fi or mobile data", 22, UI.SOFT, 130)
	var dots := _title(box, "RECONNECTING...", 24, UI.YELLOW, 172)
	var tw := dots.create_tween().set_loops()
	tw.tween_property(dots, "modulate:a", 0.3, 0.6)
	tw.tween_property(dots, "modulate:a", 1.0, 0.6)
	_big(box, "LEAVE", "red", 232, func() -> void:
		get_tree().paused = false
		go.emit("leave"))


func close_offline() -> void:
	if is_instance_valid(_off_box):
		_off_box.queue_free()
	_off_box = null


func duel_setup(my_name: String) -> void:
	player_bar.title = my_name
	help_button.visible = false
	help_button.disabled = true
	labels.coin_box.visible = false
	labels.goal.text = "DESTROY THE ENEMY TANK"
	labels.level.text = ""


func duel_round(n: int, all: int) -> void:
	labels.goal.text = "ROUND %d / %d" % [n, all]
	_info_time = 4.0


## Shuru mein: dono ke naam, rank aur tank
func duel_card(me: Dictionary, him: Dictionary, place_name: String) -> void:
	var p := UI.frame()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_root, p, Vector2(-330, -140), Vector2(660, 220), 0.5, 0.5)
	p.pivot_offset = Vector2(330, 110)
	for i in 2:
		var c: Dictionary = [me, him][i]
		var x := 20.0 + i * 340.0
		var b := RankBadge.make(int(c.r), Vector2(56, 56))
		b.position = Vector2(x + 112, 16)
		p.add_child(b)
		var n := UI.center(UI.label(str(c.n), 27, Color("b9da6c") if i == 0 else Color("ff9b52")))
		p.add_child(n)
		n.position = Vector2(x, 76)
		n.size = Vector2(280, 36)
		var pic := UI.image("res://assets/portraits/%s.png" % Game.TANKS[int(c.k)].id, Vector2(150, 74))
		pic.flip_h = i == 1
		pic.position = Vector2(x + 65, 112)
		p.add_child(pic)
	var v := UI.center(UI.outline(UI.label("VS", 50, Color("ffe14d")), 14))
	p.add_child(v)
	v.position = Vector2(290, 74)
	v.size = Vector2(80, 60)
	var s := UI.center(UI.label(place_name, 19, UI.SOFT))
	p.add_child(s)
	s.position = Vector2(0, 186)
	s.size = Vector2(660, 26)
	p.scale = Vector2(0.6, 0.0)
	Sfx.ui("ui_go", -6.0)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)


func _sound_text() -> String:
	return "SOUND: " + ("ON" if Game.settings.sfx > 0.01 else "OFF")


## Ruki hui game mein main.gd ko keyboard nahi milta, isliye Esc yahan suna jata hai (phone ka back button main.gd hi sambhalta hai)
func _unhandled_key_input(event: InputEvent) -> void:
	if paused and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_P]:
		get_viewport().set_input_as_handled()
		toggle_pause()


func _toggle_sound() -> void:
	if _pause_box == null:
		return
	Game.settings.sfx = 0.0 if Game.settings.sfx > 0.01 else 1.0
	Game.settings.amb = 0.0 if Game.settings.sfx < 0.01 else 0.8
	Game.apply_settings()
	Game.save_game()
	(_pause_box.get_node("Box/Sound") as Button).text = _sound_text()


func _leave(where: String) -> void:
	paused = false
	get_tree().paused = false
	go.emit(where)


func _overlay(size: Vector2) -> Control:
	_hint_time = 0.0
	_info_time = 0.0
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.03, 0.66)
	add_child(dim)
	UI.full(dim)
	var p := UI.frame()
	p.name = "Box"
	UI.place(dim, p, -size * 0.5, size, 0.5, 0.5)
	p.pivot_offset = size * 0.5
	p.scale = Vector2.ONE * 0.8
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return dim


func _wide(box: Control) -> float:
	return box.offset_right - box.offset_left


func _title(box: Control, text: String, size: int, color: Color, y: float) -> Label:
	var t := UI.center(UI.label(text, size, color))
	box.add_child(t)
	t.position = Vector2(0, y)
	t.size = Vector2(_wide(box), size + 14)
	return t


func _big(box: Control, text: String, kind: String, y: float, f: Callable, icon := "") -> Button:
	var b := UI.button(text, 28, kind, f)
	if icon != "":
		UI.with_icon(b, icon, 40)
	box.add_child(b)
	b.position = Vector2(44, y)
	b.size = Vector2(_wide(box) - 88, 74)
	return b


# ------------------------------------------------------------- REVIVE
## Tank tabah: "ad", "gems" ya "no". main.gd isi ka intezar karta hai
func offer_revive(can_ad: bool, can_more: bool, free := false) -> String:
	if not can_more:
		return "no"
	if free:                              # pehli mission: ek dafa bilkul muft
		var d := _overlay(Vector2(560, 346))
		var bx: Control = d.get_node("Box")
		_title(bx, "TANK DESTROYED!", 50, Color("ff7a5c"), 14)
		_title(bx, "Don't give up! A cargo plane can drop a new tank", 22, UI.SOFT, 72)
		_big(bx, "FREE REVIVE", "green", 122, func() -> void: _revive_choice.emit("free"), "repair")
		_big(bx, "GIVE UP", "steel", 214, func() -> void: _revive_choice.emit("no"))
		var pick: String = await _revive_choice
		d.queue_free()
		return pick
	var dim := _overlay(Vector2(560, 430 if can_ad else 346))
	_box = dim
	var box: Control = dim.get_node("Box")
	_title(box, "TANK DESTROYED!", 50, Color("ff7a5c"), 14)
	_title(box, "Call a cargo plane to drop a new tank", 22, UI.SOFT, 72)
	var y := 118.0
	if can_ad:
		_big(box, "WATCH AD: REVIVE FREE", "green", y, func() -> void: _revive_choice.emit("ad"), "ad")
		y += 84.0
	_big(box, "5   REVIVE", "blue", y, func() -> void: _revive_choice.emit("gems"), "diamond")
	y += 84.0
	_big(box, "GIVE UP", "steel", y, func() -> void: _revive_choice.emit("no"))
	var l := _title(box, "You have %d diamonds" % Game.diamonds, 18, UI.SOFT, y + 82)
	l.add_theme_font_override("font", UI.F6)
	var what: String = await _revive_choice
	dim.queue_free()
	return what


# ------------------------------------------------------------- HELP: SAATHI BULANA
## "man_coins", "man_ad", "tank_coins", "tank_gems", "tank_ad" ya "" (band). Panel close_help() tak khula rehta hai
func offer_help(men: int, most: int, has_tank: bool) -> String:
	if not helping:
		helping = true
		_help_box = _overlay(Vector2(900, 470))
		var box: Control = _help_box.get_node("Box")
		_title(box, "CALL FOR HELP", 42, UI.YELLOW, 10)
		var full := men >= most
		var a := _help_card(box, 24, "SOLDIER", "man_%s" % ["rpg", "sniper", "rifle", "lmg"].pick_random(),
			"Random weapon: RPG, sniper\nor machine gun", "SQUAD FULL" if full else "IN YOUR SQUAD: %d / %d" % [men, most])
		_help_buy(a, 16, 188, Game.money(get_parent().SOLDIER_COINS), "coin", "orange", "man_coins", full, not Game.can_pay(get_parent().SOLDIER_COINS, 0))
		_help_buy(a, 212, 188, "FREE", "ad", "green", "man_ad", full)
		var b := _help_card(box, 456, "FRIEND TANK", Game.TANKS[(Game.selected + 3) % Game.TANKS.size()].id,
			"Fights beside you until\nhe is destroyed", "ALREADY WITH YOU" if has_tank else "READY")
		_help_buy(b, 14, 130, Game.money(get_parent().TANK_COINS), "coin", "orange", "tank_coins", has_tank, not Game.can_pay(get_parent().TANK_COINS, 0))
		_help_buy(b, 152, 108, "%d" % get_parent().TANK_GEMS, "diamond", "blue", "tank_gems", has_tank, not Game.can_pay(0, get_parent().TANK_GEMS))
		_help_buy(b, 268, 138, "FREE", "ad", "green", "tank_ad", has_tank)
		_help_info = _title(box, "", 21, UI.SOFT, 424)
		help_note("Green button = watch a short ad.   Damage grows with your level.   You have %s coins, %d diamonds" % [Game.money(Game.coins), Game.diamonds], UI.SOFT)
		var x := UI.icon_button("back", "steel", func() -> void: _help_choice.emit(""))
		box.add_child(x)
		x.position = Vector2(18, 12)
		x.size = Vector2(64, 60)
	return await _help_choice


func _help_card(box: Control, x: float, title: String, pic: String, about: String, status: String) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.skin("card", 18))
	box.add_child(p)
	p.position = Vector2(x, 84)
	p.size = Vector2(420, 328)
	var im := UI.image("res://assets/portraits/%s.png" % pic, Vector2(170, 150))
	im.position = Vector2(14, 18)
	p.add_child(im)
	var l := UI.label(title, 32, UI.YELLOW)
	l.position = Vector2(196, 24)
	p.add_child(l)
	var t := UI.label(about, 20, CREAM, false)
	t.position = Vector2(196, 70)
	p.add_child(t)
	var s := UI.center(UI.label(status, 19, Color("9be36a")))
	p.add_child(s)
	s.position = Vector2(14, 182)
	s.size = Vector2(392, 28)
	return p


func _help_buy(card: Panel, x: float, w: float, text: String, icon: String, kind: String, what: String, off: bool, poor := false) -> void:
	var b := UI.button(text, 26, kind, func() -> void: _help_choice.emit(what))
	UI.with_icon(b, icon, 34)
	card.add_child(b)
	b.position = Vector2(x, 224)
	b.size = Vector2(w, 82)
	b.disabled = off
	if poor and not off:                     # paise kam: button dabta hai aur wajah batata hai
		b.add_theme_color_override("font_color", Color("ffb09a"))
		b.modulate = Color(0.8, 0.8, 0.8)


func help_note(text: String, color := Color("ffb09a")) -> void:
	if is_instance_valid(_help_info):
		_help_info.text = text
		_help_info.add_theme_color_override("font_color", color)


func cancel_help() -> void:
	if helping:
		_help_choice.emit("")


func close_help() -> void:
	helping = false
	if is_instance_valid(_help_box):
		_help_box.queue_free()
	_help_box = null


# ------------------------------------------------------------- NATEEJA
## first = game ki pehli mission: sirf DOUBLE aur CONTINUE (home page)
func show_end(won: bool, stars: int, coins: int, gems: int, first := false) -> void:
	enable(false)
	no_pointer()
	_over = true
	var dim := _overlay(Vector2(640, 590))
	dim.color = Color(0.02, 0.03, 0.03, 0.62)
	var box: Control = dim.get_node("Box")
	_title(box, "MISSION COMPLETE!" if won else "MISSION FAILED", 54, UI.YELLOW if won else Color("ff8a70"), 10)
	for i in 3:
		var lit := i < stars
		var s := UI.image("res://assets/icons/%s.png" % ("star" if lit else "star_off"), Vector2(88, 88))
		s.position = Vector2(170 + i * 106, 80 - (10 if i == 1 else 0))
		s.pivot_offset = Vector2(44, 44)
		box.add_child(s)
		if lit:
			s.scale = Vector2.ZERO
			var tw := s.create_tween()
			tw.tween_interval(0.35 + i * 0.32)
			tw.tween_property(s, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_callback(func() -> void: Sfx.ui("coin", -2.0, 1.0 + i * 0.12))
	var prize := _prize(box, "coin", coins, Vector2(220 if gems <= 0 else 115, 180), 0.6)
	if gems > 0:
		_prize(box, "diamond", gems, Vector2(340, 180), 1.3)
	_double(box, coins, prize, 272, 548)
	# aage kahan
	if first:
		_big(box, "CONTINUE", "orange", 374, func() -> void: go.emit("menu")).size.y = 100
		return
	_big(box, "NEXT MISSION" if won else "TRY AGAIN", "orange", 374, func() -> void: go.emit("next" if won else "again")).size.y = 82
	var half := (_wide(box) - 100.0) * 0.5
	var g := _big(box, "UPGRADE", "blue", 466, func() -> void: go.emit("modify"), "engine")
	g.size.x = half
	var m := _big(box, "HOME", "steel", 466, func() -> void: go.emit("menu"), "home")
	m.position.x = 56 + half
	m.size.x = half


## 1 VS 1 ka nateeja
func show_duel_end(res: String, why: String, coins: int, xp: int, new_rank: bool) -> void:
	enable(false)
	no_pointer()
	_over = true
	var dim := _overlay(Vector2(640, 560))
	dim.color = Color(0.02, 0.03, 0.03, 0.62)
	var box: Control = dim.get_node("Box")
	_title(box, {"win": "VICTORY!", "lose": "DEFEATED", "draw": "DRAW", "none": "BATTLE STOPPED"}[res], 54, UI.YELLOW if res == "win" else (Color("ff8a70") if res == "lose" else CREAM), 10)
	_title(box, why, 22, UI.SOFT, 74)
	var r := Game.rank()
	var badge := RankBadge.make(r, Vector2(76, 76))
	badge.position = Vector2(46, 118)
	box.add_child(badge)
	var info: Dictionary = Game.RANKS[r]
	var n := UI.label(("NEW RANK: %s!" if new_rank else "%s") % info.name, 26, UI.YELLOW if new_rank else CREAM)
	n.position = Vector2(136, 116)
	box.add_child(n)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.box(Color("12181b"), 7))
	bar.add_theme_stylebox_override("fill", UI.box(UI.YELLOW, 7))
	var top: int = Game.RANKS[mini(r + 1, Game.RANKS.size() - 1)].xp
	bar.min_value = info.xp
	bar.max_value = maxi(top, int(info.xp) + 1)
	bar.value = Game.xp
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	bar.position = Vector2(138, 154)
	bar.size = Vector2(230, 14)
	var x := UI.label("+%d XP" % xp if xp > 0 else "", 21, Color("9be36a"))
	x.position = Vector2(138, 170)
	box.add_child(x)
	var prize := _prize(box, "coin", coins, Vector2(400, 118), 0.6)
	var y := 226.0
	if coins > 0:
		_double(box, coins, prize, 226, 522)
		y = 330.0
	elif res != "none":
		_title(box, "Bluetooth coins for today are finished. Come back tomorrow", 20, UI.SOFT, 236)
		y = 290.0
	_big(box, "NEW BATTLE", "orange", y, func() -> void: go.emit("pvp"), "swords").size.y = 86
	_big(box, "HOME", "steel", y + 96, func() -> void: go.emit("menu"), "home")
	if res != "none" and coins <= 0 or res == "none":
		dim.get_node("Box").offset_bottom -= 60


## DOUBLE REWARD: ad dekho, coins dugne
func _double(box: Control, coins: int, prize: Label, y: float, low: float) -> void:
	var twice: Button = _big(box, "DOUBLE REWARD   +%s" % Game.money(coins), "green", y, func() -> void: pass, "ad")
	twice.size.y = 90
	twice.pivot_offset = twice.size * 0.5
	var pulse := twice.create_tween().set_loops()
	pulse.tween_property(twice, "scale", Vector2.ONE * 1.03, 0.5).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(twice, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	var total := _title(box, "", 19, UI.SOFT, low)
	var show_total := func() -> void: total.text = ("NEW RANK! Claim your prize in DAILY.   " if Game.rank_ready() else "") + "You have  %s coins,  %d diamonds" % [Game.money(Game.coins), Game.diamonds]
	show_total.call()
	var state := {"busy": false}
	twice.pressed.connect(func() -> void:
		if state.busy:
			return
		state.busy = true
		var ok: bool = await Ads.double()
		if not is_instance_valid(box):
			return
		if not ok:
			state.busy = false
			twice.text = "NO AD RIGHT NOW, TRY AGAIN" if Net.online else "TURN ON THE INTERNET"
			Sfx.ui("ui_error", -6.0)
			return
		Game.earn(coins)
		pulse.kill()
		twice.scale = Vector2.ONE
		twice.disabled = true
		twice.text = "REWARD DOUBLED!"
		Sfx.ui("ui_buy", -1.0)
		_count(prize, coins, coins * 2, 0.1)
		show_total.call())


func _prize(box: Control, icon: String, amount: int, pos: Vector2, delay: float) -> Label:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UI.skin("card", 18))
	box.add_child(p)
	p.position = pos
	p.size = Vector2(200 if icon == "coin" else 170, 74)
	var ic := UI.image("res://assets/icons/%s.png" % icon, Vector2(52, 52))
	ic.position = Vector2(12, 11)
	p.add_child(ic)
	var l := UI.label("+0", 36)
	l.position = Vector2(76, 13)
	p.add_child(l)
	if amount > 0:
		_count(l, 0, amount, delay, icon)
	return l


## Ginti ek se doosre number tak chalti hai
func _count(l: Label, from: int, to: int, delay: float, icon := "coin") -> void:
	var state := [from]
	var tw := l.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float) -> void:
		var n := roundi(v)
		if n != state[0]:
			if icon == "coin" and n / 12 != int(state[0]) / 12:
				Sfx.ui("coin_tick", -8.0, randf_range(0.95, 1.1))
			state[0] = n
			l.text = "+%d" % n, float(from), float(to), 0.9 if icon == "coin" else 0.3)
	if icon == "diamond":
		tw.tween_callback(func() -> void: Sfx.ui("diamond", -3.0))
