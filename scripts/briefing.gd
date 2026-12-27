class_name Briefing
extends CanvasLayer
## MATCH SE PEHLE: mission ka maqsad, dushman, aur ad dekh kar extra rocket.
## START dabane par seedha loading screen aur jang. Yahan full screen ad MANA hai (Google Play: match ke shuru mein ad nahi).

var _labels := {}
var _going := false


static func open(host: Node) -> void:
	if host.get_tree().root.has_node("Briefing"):
		return
	var b := Briefing.new()
	b.name = "Briefing"
	host.get_tree().root.add_child(b)


func _ready() -> void:
	layer = 40
	Ads.banner(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.03, 0.72)
	add_child(dim)
	UI.full(dim)
	var p := UI.frame()
	var size := Vector2(880, 560)
	UI.place(dim, p, -size * 0.5, size, 0.5, 0.5)
	p.pivot_offset = size * 0.5
	p.scale = Vector2.ONE * 0.85
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var lv := Game.level
	var map := Game.map_for(lv)
	var t := UI.label("MISSION %d" % lv, 50, UI.YELLOW)
	t.position = Vector2(34, 14)
	p.add_child(t)
	var m := UI.label(map.name, 24, UI.SOFT)
	m.position = Vector2(36, 72)
	p.add_child(m)
	var x := UI.button("X", 28, "steel", close)
	p.add_child(x)
	x.position = Vector2(size.x - 92, 16)
	x.size = Vector2(72, 72)
	# maqsad
	var goals := Game.goals_for(lv)
	for i in goals.size():
		var many := goals.size() > 2                 # teen maqsad: qataarein zara qareeb
		var gap := 41.0 if many else 52.0
		var top := 108.0 if many else 118.0
		var pic := "base" if String(goals[i]).contains("base") else ("heli" if String(goals[i]).contains("helicopter") else "skull_tank")
		var ic := UI.image("res://assets/icons/%s.png" % pic, Vector2(38, 38) if many else Vector2(44, 44))
		ic.position = Vector2(36, top + i * gap)
		p.add_child(ic)
		var g := UI.label(goals[i], 25 if many else 27)
		g.position = Vector2(94, top + 3 + i * gap)
		p.add_child(g)
	# aage kaun hai: har marhale ka khaka
	var stages := Game.stages_for(lv)
	var n := 0
	for i in stages.size():
		var c := Panel.new()
		c.add_theme_stylebox_override("panel", UI.skin("card", 18))
		var w := (size.x - 68.0 - (stages.size() - 1) * 14.0) / stages.size()
		p.add_child(c)
		c.position = Vector2(34 + i * (w + 14.0), 236)
		c.size = Vector2(w, 128)
		var s := UI.label("STAGE %d" % (i + 1), 17, UI.SOFT)
		s.position = Vector2(12, 4)
		c.add_child(s)
		# is marhale mein kaun kaun: tank, base, helicopter (tasveerein barabar barabar)
		var who: Array = []
		if stages[i] == "base":
			who.append(["res://assets/icons/base.png", BaseData.BASES[Game.base_for(lv)].name])
		for k in Game.tanks_at(lv, i):
			var info := Game.enemy_for(lv, n)
			n += 1
			who.append(["res://assets/portraits/%s.png" % Game.TANKS[info.skin].id, String(info.name)])
		if Game.heli_at(lv, i):
			who.append(["res://assets/portraits/heli.png", "HELICOPTER"])
		var names: Array[String] = []
		for k in who.size():
			var box := Vector2(minf(w / who.size() - 10.0, 150.0), 74)
			if String(who[k][0]).contains("icons"):
				box = Vector2.ONE * minf(70.0, box.x)
			var pic := UI.image(who[k][0], box)
			pic.flip_h = true
			pic.position = Vector2(w * (k + 0.5) / who.size() - box.x * 0.5, 20)
			c.add_child(pic)
			names.append(who[k][1])
		_name(c, " + ".join(names), w)
	# extra rockets
	var e := UI.label("EXTRA AMMO", 20, UI.SOFT)
	e.position = Vector2(36, 374)
	p.add_child(e)
	var list := [["heavy", "ammo_heavy", "HEAVY ROUND"], ["air", "ammo_air", "AIRSTRIKE"]]
	for i in 2:
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", UI.skin("card", 18))
		p.add_child(row)
		row.position = Vector2(34, 404 + i * 70)
		row.size = Vector2(430, 64)
		var ic := UI.image("res://assets/icons/%s.png" % list[i][1], Vector2(46, 46))
		ic.position = Vector2(10, 9)
		row.add_child(ic)
		var l := UI.label("", 22)
		l.position = Vector2(66, 15)
		row.add_child(l)
		_labels[list[i][0]] = [l, list[i][2]]
		var b := UI.with_icon(UI.button("+1", 23, "green", _extra.bind(list[i][0])), "ad", 32)
		UI.style(b, "green", 5)
		row.add_child(b)
		b.position = Vector2(312, 5)
		b.size = Vector2(110, 54)
	_refresh()
	var go := UI.button("START", 46, "orange", _start)
	p.add_child(go)
	go.position = Vector2(500, 404)
	go.size = Vector2(346, 134)
	Sfx.ui("ui_whoosh", -8.0)


func _name(c: Control, text: String, w: float) -> void:
	var size := 19
	while size > 12 and UI.F8.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w - 12.0:
		size -= 1
	var l := UI.center(UI.label(text, size, Color("ffc98a")))
	c.add_child(l)
	l.position = Vector2(0, 94)
	l.size = Vector2(w, 28)


func _refresh() -> void:
	for id: String in _labels:
		_labels[id][0].text = "%s   x%d" % [_labels[id][1], int(Game.stock[id]) + int({"heavy": 3, "air": 1}[id])]


func _extra(id: String) -> void:
	if _going:
		return
	if await Ads.rewarded():
		Game.ad_reward(id)
		Sfx.ui("ui_buy", -2.0)
		_refresh()
	else:
		Sfx.ui("ui_error", -6.0)


func _start() -> void:
	if _going:
		return
	_going = true
	Loader.go("battle")
	await get_tree().create_timer(0.35, true, false, true).timeout
	queue_free()


func close() -> void:
	if _going:
		return
	queue_free()
	var s := get_tree().current_scene
	if s and s.name == "Main":           # jang khatam hone ke baad band kiya: menu
		Loader.go("menu")
	elif s and s.name == "Menu":
		Ads.banner(s.page == "home")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		close()
