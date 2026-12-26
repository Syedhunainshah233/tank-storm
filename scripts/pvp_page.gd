class_name PvpPage
extends RefCounted
## MENU KA "1 VS 1" PAGE: online (koi bhi khiladi, warna computer), dost ka code, aur Bluetooth.

var menu: Node
var page: Control
var _box: Control = null                 # khula hua dabba (dhoondna, code, keypad)
var _text: Label
var _big: Label
var _list: Control
var _phones := {}
var _name: Label
var _record: Label
var _badge: RankBadge
var _typed := ""
var _left := 0.0
var _going := false


func _init(m: Node, c: Control, frame: Panel) -> void:
	menu = m
	page = c
	# naam aur rank
	var top := UI.panel(Color(0.05, 0.065, 0.07, 0.75), 16)
	frame.add_child(top)
	top.position = Vector2(24, 20)
	top.size = Vector2(1152, 92)
	_badge = RankBadge.make(Game.rank(), Vector2(72, 72))
	_badge.position = Vector2(14, 10)
	top.add_child(_badge)
	_name = UI.label("", 34, UI.YELLOW)
	_name.position = Vector2(104, 8)
	top.add_child(_name)
	_record = UI.label("", 20, UI.SOFT, false)
	_record.position = Vector2(104, 52)
	top.add_child(_record)
	var ch := UI.button("NEW NAME", 24, "steel", func() -> void:
		Game.new_callsign()
		Game.save_game()
		refresh())
	top.add_child(ch)
	ch.position = Vector2(930, 12)
	ch.size = Vector2(206, 68)
	var cards := [["ONLINE", "swords", "Quick 1 VS 1 battle.\nA new opponent every time", [["FIND BATTLE", "orange", _find]]],
		["FRIEND CODE", "soldier", "Online with your friend.\nOne makes a code, the other types it", [["MAKE CODE", "green", _make_code], ["TYPE CODE", "blue", _keypad]]],
		["BLUETOOTH", "", "Two phones close to each other.\nNo internet needed", [["HOST", "green", _host], ["JOIN", "blue", _join]]]]
	for i in 3:
		var f := Panel.new()
		f.add_theme_stylebox_override("panel", UI.skin("card", 18))
		frame.add_child(f)
		f.position = Vector2(24 + i * 389, 128)
		f.size = Vector2(374, 320)
		if cards[i][1] == "":
			var ph := Control.new()
			ph.position = Vector2(187, 62)
			ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ph.draw.connect(_draw_phones.bind(ph))
			f.add_child(ph)
		else:
			var ic := UI.image("res://assets/icons/%s.png" % cards[i][1], Vector2(84, 84))
			ic.position = Vector2(145, 18)
			f.add_child(ic)
		var t := UI.center(UI.label(cards[i][0], 32))
		f.add_child(t)
		t.position = Vector2(0, 106)
		t.size = Vector2(374, 40)
		var a := UI.center(UI.label(cards[i][2], 19, UI.SOFT, false))
		f.add_child(a)
		a.position = Vector2(10, 146)
		a.size = Vector2(354, 56)
		var b: Array = cards[i][3]
		var w := (350.0 - (b.size() - 1) * 10.0) / b.size()
		for k in b.size():
			var go := UI.button(b[k][0], 32 if b.size() == 1 else 25, b[k][1], b[k][2])
			f.add_child(go)
			go.position = Vector2(12 + k * (w + 10.0), 216)
			go.size = Vector2(w, 90)
	Duel.news.connect(_news)
	Duel.found.connect(_found)
	Duel.failed.connect(_failed)
	refresh()


## Do phone aur beech mein lehrein (apni tasveer)
func _draw_phones(c: Control) -> void:
	for d: float in [-1.0, 1.0]:
		c.draw_style_box(UI.box(Color("dfe8ec"), 7), Rect2(d * 52.0 - 18.0, -34, 36, 66))
		c.draw_style_box(UI.box(Color("24404f"), 3), Rect2(d * 52.0 - 14.0, -27, 28, 48))
		c.draw_circle(Vector2(d * 52.0, 26.5), 2.6, Color("24404f"))
		for i in 2:
			c.draw_arc(Vector2(d * 30.0, -4), 12.0 + i * 9.0, (0.0 if d < 0 else PI) - 0.75, (0.0 if d < 0 else PI) + 0.75, 12, Color("6fc3ff"), 4.0, true)


func refresh() -> void:
	_name.text = Game.callsign
	_badge.rank = Game.rank()
	_record.text = "%s     Battles won: %d of %d" % [Game.RANKS[Game.rank()].name, Game.duel_won, Game.duel_played]


# ------------------------------------------------------------- DABBA
func _open(title: String, size: Vector2) -> Control:
	close(false)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.03, 0.82)
	page.add_child(dim)
	UI.full(dim)
	for s: String in ["offset_left", "offset_top"]:
		dim.set(s, -200)
	dim.offset_right = 200
	dim.offset_bottom = 200
	var p := UI.frame()
	UI.place(dim, p, -size * 0.5, size, 0.5, 0.5)
	var t := UI.center(UI.label(title, 40, UI.YELLOW))
	p.add_child(t)
	t.position = Vector2(0, 14)
	t.size = Vector2(size.x, 50)
	_box = dim
	return p


func _line(p: Control, y: float, size: int, color: Color, h := 40.0) -> Label:
	var l := UI.center(UI.label("", size, color))
	p.add_child(l)
	l.position = Vector2(16, y)
	l.size = Vector2(p.offset_right - p.offset_left - 32, h)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _cancel_button(p: Control, y: float, text := "CANCEL") -> Button:
	var b := UI.button(text, 28, "steel", close)
	p.add_child(b)
	var w := p.offset_right - p.offset_left
	b.position = Vector2(w * 0.5 - 130, y)
	b.size = Vector2(260, 78)
	return b


## Dabba band. stop = dhoondna bhi rok do
func close(stop := true) -> void:
	if is_instance_valid(_box):
		_box.queue_free()
	_box = null
	_text = null
	_big = null
	_list = null
	_left = 0.0
	_phones.clear()
	if stop and not _going:
		Duel.stop()
		Ads.in_battle = false


func busy() -> bool:
	return is_instance_valid(_box)


func tick(delta: float) -> void:
	if _left > 0.0 and is_instance_valid(_big):
		_left = maxf(_left - delta, 0.0)
		_big.text = str(ceili(_left))
	if is_instance_valid(_list):
		for id: String in _phones.keys():
			if Cloud.now() - float(_phones[id].at) > 5.0:       # phone door chala gaya
				_phones[id].button.queue_free()
				_phones.erase(id)
				_arrange()


func _news(text: String) -> void:
	if is_instance_valid(_text):
		_text.text = text
		if _left > 0.0 and not text.begins_with("SEARCHING"):
			_left = 0.0
			_big.text = ""


func _failed(why: String) -> void:
	if _going:
		return
	Ads.in_battle = false
	Sfx.ui("ui_error", -5.0)
	if menu.page != "pvp":
		return
	var p := _open("SORRY", Vector2(620, 300))
	_line(p, 78, 25, UI.CREAM, 100).text = why
	_cancel_button(p, 196, "OK")


func _found() -> void:
	if _going:
		return
	_going = true
	Ads.in_battle = true
	Sfx.ui("ui_go", -2.0)
	_left = 0.0
	if is_instance_valid(_big):
		_big.text = ""
	if is_instance_valid(_text):
		_text.text = "OPPONENT FOUND!"
	if is_instance_valid(_box):               # ab wapsi nahi
		for b in _box.find_children("*", "Button", true, false):
			b.visible = false
	Ads.banner(false)
	await menu.get_tree().create_timer(0.7, true, false, true).timeout
	Loader.go("duel")


## Match se pehle ek ad (net on ho to), phir dhoondna. false = khiladi ne page chhor diya
func _ad_first() -> bool:
	await Ads.interstitial()
	Ads.in_battle = true
	return is_instance_valid(menu) and menu.is_inside_tree() and menu.page == "pvp" and not Loader.busy


var _pressed := false


func _need_net() -> bool:
	if _pressed or _going:
		return false
	_pressed = true
	var ok: bool = Net.online or await Net.check_now()
	if not ok:
		_failed("Online battle needs internet. Turn on Wi-Fi or mobile data")
	elif not await _ad_first():
		Ads.in_battle = false
		ok = false
	_pressed = false
	return ok


# ------------------------------------------------------------- ONLINE
func _find() -> void:
	if not await _need_net():
		return
	var p := _open("ONLINE 1 VS 1", Vector2(620, 380))
	_text = _line(p, 70, 26, UI.CREAM, 76)
	_big = _line(p, 150, 84, UI.YELLOW, 100)
	_cancel_button(p, 272)
	_left = Duel.SEARCH
	Duel.search()


func _make_code() -> void:
	if not await _need_net():
		return
	var p := _open("FRIEND CODE", Vector2(660, 420))
	_text = _line(p, 70, 24, UI.CREAM, 60)
	_big = _line(p, 134, 92, UI.YELLOW, 110)
	_big.text = "....."
	var copy := UI.button("COPY CODE", 26, "blue", func() -> void: pass)
	p.add_child(copy)
	copy.position = Vector2(60, 300)
	copy.size = Vector2(260, 84)
	copy.disabled = true
	var no := _cancel_button(p, 300)
	no.position.x = 340
	no.size.y = 84
	var code := await Duel.make_code()
	if code == "" or not is_instance_valid(_big):
		return
	_big.text = "%s  %s" % [code.left(2), code.substr(2)]
	_text.text = "Tell this code to your friend.\nWaiting for him to join..."
	copy.disabled = false
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set("Tank Storm 1 VS 1 code: " + code)
		copy.text = "COPIED!")


func _keypad() -> void:
	if not await _need_net():
		return
	_typed = ""
	var p := _open("TYPE THE CODE", Vector2(560, 560))
	_big = _line(p, 56, 62, UI.YELLOW, 76)
	_text = _line(p, 140, 21, UI.SOFT, 30)
	_text.text = "Ask your friend for his 5 numbers"
	var show_it := func() -> void: _big.text = (_typed + "_____").left(5)
	show_it.call()
	var join := UI.button("JOIN", 32, "orange", func() -> void:
		if _typed.length() == 5:
			var code := _typed
			var q := _open("FRIEND CODE", Vector2(620, 280))
			_text = _line(q, 84, 27, UI.CREAM, 60)
			_cancel_button(q, 170)
			Duel.use_code(code))
	join.disabled = true
	for i in 12:
		var k: String = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "DEL", "0", ""][i]
		if k == "":
			continue
		var b := UI.button(k, 32, "steel", func() -> void:
			_typed = _typed.left(-1) if k == "DEL" else (_typed + k).left(5)
			join.disabled = _typed.length() != 5
			show_it.call())
		p.add_child(b)
		b.position = Vector2(36 + (i % 3) * 112, 180 + (i / 3) * 88)
		b.size = Vector2(104, 80)
	p.add_child(join)
	join.position = Vector2(384, 180)
	join.size = Vector2(140, 168)
	var x := UI.button("CANCEL", 23, "steel", close)
	p.add_child(x)
	x.position = Vector2(384, 356)
	x.size = Vector2(140, 168)


# ------------------------------------------------------------- BLUETOOTH
func _radio(as_host: bool) -> void:
	if _pressed or _going:
		return
	_pressed = true
	var ok := await _ad_first()
	_pressed = false
	if not ok:
		Ads.in_battle = false
		return
	var p := _open("BLUETOOTH: HOST" if as_host else "BLUETOOTH: JOIN", Vector2(680, 460))
	_text = _line(p, 66, 23, UI.CREAM, 62)
	_text.text = "Allow Bluetooth if the phone asks"
	_big = _line(p, 150, 40, UI.YELLOW, 60)
	var help := UI.button("PHONE SETTINGS", 24, "blue", func() -> void: Duel.radio().settings())
	p.add_child(help)
	help.position = Vector2(60, 356)
	help.size = Vector2(270, 78)
	help.visible = false
	var no := _cancel_button(p, 356)
	if not as_host:
		_list = Control.new()
		_list.position = Vector2(40, 136)
		_list.size = Vector2(600, 210)
		p.add_child(_list)
	var r := Duel.radio()
	var bad := func(why: String) -> void:
		if is_instance_valid(help) and is_instance_valid(_text):
			_text.text = why
			if r.status in ["permission_denied", "permission_needed", "bluetooth_off", "location_off"]:
				help.visible = true
				no.position.x = 350
			if is_instance_valid(_big):
				_big.text = ""
	r.trouble.connect(bad)
	no.tree_exiting.connect(func() -> void: r.trouble.disconnect(bad))
	if not as_host and not r.seen.is_connected(_phone_seen):
		r.seen.connect(_phone_seen)
	var started: bool = (await Duel.blue_host()) if as_host else (await Duel.blue_join())
	if not started or not is_instance_valid(_text):
		return
	_text.text = "Press JOIN on the other phone and pick your name:" if as_host else "Press HOST on the other phone.\nThen tap its name here"
	if as_host:
		_big.text = Game.callsign
	else:
		_big.text = "SEARCHING..."


func _host() -> void:
	_radio(true)


func _join() -> void:
	_radio(false)


func _phone_seen(id: String, c: Dictionary) -> void:
	if not is_instance_valid(_list):
		return
	if _phones.has(id):
		_phones[id].at = Cloud.now()
		return
	if _phones.size() >= 3:
		return
	var b := UI.button("%s    %s" % [c.n, Game.TANKS[int(c.k)].name], 27, "orange", func() -> void:
		for o: Dictionary in _phones.values():
			o.button.disabled = true
		if is_instance_valid(_text):
			_text.text = "CONNECTING..."
		Duel.radio().pick(id)
		await menu.get_tree().create_timer(14.0).timeout
		for o: Dictionary in _phones.values():
			if is_instance_valid(o.button):
				o.button.disabled = false)
	_list.add_child(b)
	_phones[id] = {"at": Cloud.now(), "button": b}
	_arrange()


func _arrange() -> void:
	var i := 0
	for o: Dictionary in _phones.values():
		o.button.position = Vector2(0, i * 72)
		o.button.size = Vector2(600, 66)
		i += 1
	if is_instance_valid(_big):
		_big.text = "" if i > 0 else "SEARCHING..."
