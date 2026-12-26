class_name UI
## Buttons, panels aur likhai ka ek jaisa style (poori game mein yahin se)

static var F6: Font = load("res://assets/font/saira_condensed_600.woff2")
static var F8: Font = load("res://assets/font/saira_condensed_800.woff2")
const PANEL := Color(0.09, 0.115, 0.125, 0.88)
const CREAM := Color("f6efd9")
const YELLOW := Color("ffc02e")
const RED := Color("d8452c")
const GREEN := Color("6fae35")
const SOFT := Color("a9b8be")
static var _boxes := {}


static func box(color: Color, radius := 12, margin := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


## Tasveer wala box (9-patch): "btn_orange", "panel", "card" ...
static func skin(n: String, edge: float, margin := 10.0, tint := Color.WHITE) -> StyleBoxTexture:
	var key := "%s_%d_%d_%s" % [n, edge, margin, tint.to_html()]
	if not _boxes.has(key):
		var s := StyleBoxTexture.new()
		s.texture = load("res://assets/ui/%s.png" % n)
		s.set_texture_margin_all(edge)
		s.set_content_margin_all(margin)
		s.modulate_color = tint
		_boxes[key] = s
	return _boxes[key]


static func label(text: String, size: int, color := CREAM, bold := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", F8 if bold else F6)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func outline(l: Label, size := 10, color := Color("11150f")) -> Label:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", size)
	return l


static func center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func panel(color := PANEL, radius := 14) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(color, radius))
	return p


static func frame() -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", skin("panel", 24))
	return p


## kind: "orange", "green", "steel", "red", "blue"
static func style(b: Button, kind: String, margin := 10) -> void:
	var normal := skin("btn_" + kind, 26, margin)
	normal.content_margin_bottom = margin + 8
	var down := skin("btn_%s_down" % kind, 26, margin)
	down.content_margin_top = margin + 6
	down.content_margin_bottom = margin + 2
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	var off := skin("btn_steel", 26, margin, Color(0.62, 0.62, 0.62, 0.85))
	off.content_margin_bottom = margin + 8
	b.add_theme_stylebox_override("disabled", off)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.06, 0.07, 0.05, 0.85))
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.55))
	b.add_theme_color_override("icon_disabled_color", Color.TRANSPARENT if b.has_meta("own_icon") else Color(1, 1, 1, 0.45))


static func button(text: String, size: int, kind: String, on_press: Callable, min_size := Vector2(0, 0)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", F8)
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = min_size
	style(b, kind)
	_sounds(b)
	b.pressed.connect(on_press)
	return b


static func icon_button(icon: String, kind: String, on_press := Callable(), margin := 14) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.icon = load("res://assets/icons/%s.png" % icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	style(b, kind, margin)
	_sounds(b)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## Button par chhota icon (coin, diamond, ad)
static func with_icon(b: Button, icon: String, width := 32) -> Button:
	b.icon = load("res://assets/icons/%s.png" % icon) if icon != "" else null
	b.add_theme_constant_override("icon_max_width", width)
	b.add_theme_constant_override("h_separation", 10)
	if not b.has_meta("own_icon"):
		b.set_meta("own_icon", true)
		_hide_icon(b)
		b.draw.connect(_draw_icon.bind(b))
	b.queue_redraw()
	return b


## Button apna icon left kinare par rakhta hai. Hum khud banate hain: icon text ke bilkul sath, aur dono mil kar button ke beech mein
static func _hide_icon(b: Button) -> void:
	for c: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_color_override("icon_%s_color" % c, Color.TRANSPARENT)


static func _draw_icon(b: Button) -> void:
	if b.icon == null:
		return
	var box := b.get_theme_stylebox(["normal", "pressed", "hover", "disabled", "hover_pressed"][b.get_draw_mode()])
	var w := float(b.get_theme_constant("icon_max_width"))
	var h := w * b.icon.get_height() / b.icon.get_width()
	var left := box.get_margin(SIDE_LEFT)
	var top := box.get_margin(SIDE_TOP)
	var text := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
	var all := w + (text + b.get_theme_constant("h_separation") if b.text != "" else 0.0)
	var x := maxf((left + b.size.x - box.get_margin(SIDE_RIGHT) - all) * 0.5, left)
	var y := top + (b.size.y - top - box.get_margin(SIDE_BOTTOM) - h) * 0.5
	b.draw_texture_rect(b.icon, Rect2(roundf(x), roundf(y), w, h), false, Color(1, 1, 1, 0.45) if b.disabled else Color.WHITE)


static func _sounds(b: Button) -> void:
	b.button_down.connect(func() -> void:
		Sfx.ui("ui_click", -4.0)
		Game.vibrate(12))
	b.pivot_offset_ratio = Vector2(0.5, 0.5)
	b.button_down.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.95, 0.06))
	b.button_up.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


static func image(path: String, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Atlas ka ek tukra UI mein dikhana (parts ke cards)
static func piece(tex: Texture2D, r: Array) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(r[0], r[1], r[2], r[3])
	return a


## Screen ke kone ke hisab se jagah (ax, ay: 0 = baayein/upar, 0.5 = beech, 1 = daayein/neeche)
static func place(parent: Control, c: Control, pos: Vector2, size: Vector2, ax := 0.0, ay := 0.0) -> void:
	parent.add_child(c)
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y


static func full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## SAFE AREA: phone ke notch aur gol kono se buttons ko andar rakhna
static func safe(root: Control) -> void:
	full(root)
	var fit := func() -> void:
		if not Game.mobile or not is_instance_valid(root):
			return
		var win := Vector2(DisplayServer.window_get_size())
		var area := DisplayServer.get_display_safe_area()
		if win.x < 10.0 or area.size.x < 10:
			return
		var k := root.get_viewport_rect().size / win
		root.offset_left = clampf(area.position.x * k.x, 0.0, 120.0)
		root.offset_top = clampf(area.position.y * k.y, 0.0, 60.0)
		root.offset_right = -clampf((win.x - area.end.x) * k.x, 0.0, 120.0)
		root.offset_bottom = -clampf((win.y - area.end.y) * k.y, 0.0, 60.0)
	fit.call()
	root.get_viewport().size_changed.connect(fit)


## Coins aur diamonds ka counter
static func money(parent: Control, pos: Vector2, ax: float, ay: float) -> Control:
	var h := MoneyBar.new()
	place(parent, h, pos, Vector2(300, 50), ax, ay)
	return h


class MoneyBar extends Control:
	var coin_label: Label
	var gem_label: Label
	var _coins := 0.0
	var _gems := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 2:
			var p := UI.panel(UI.PANEL, 25)
			p.position = Vector2(0 if i == 0 else 172, 0)
			p.size = Vector2(164 if i == 0 else 128, 50)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(p)
			var ic := UI.image("res://assets/icons/%s.png" % ["coin", "diamond"][i], Vector2(40, 40))
			ic.position = Vector2(6, 5)
			p.add_child(ic)
			var l := UI.label("0", 27)
			l.position = Vector2(54, 5)
			p.add_child(l)
			if i == 0: coin_label = l
			else: gem_label = l
		_coins = Game.coins
		_gems = Game.diamonds

	func _process(delta: float) -> void:
		var k := 1.0 - exp(-7.0 * delta)
		_coins = lerpf(_coins, Game.coins, k)
		_gems = lerpf(_gems, Game.diamonds, k)
		coin_label.text = Game.money(roundi(_coins))
		gem_label.text = str(roundi(_gems))
