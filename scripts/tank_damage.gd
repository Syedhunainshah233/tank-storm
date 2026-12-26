class_name TankDamage
extends RefCounted
## ASLI NUQSAAN. Har part ki ghisai 0 se 10 tak hai, aur HAR number par ek nayi cheez hoti hai
## (neeche STAGES dekhein): kharonch, jalna, dent, surakh, darar ... aakhir mein part toot kar gir jata hai.

signal event(part: String, what: String)     # "wheel", "off" waghera: HUD aur main.gd sunte hain

const SHEET := preload("res://assets/fx/decals.png")
const SHADER := preload("res://scripts/damage.gdshader")
const PICS := {
	"scorch_big": [Vector4(4, 4, 230, 170), Vector4(238, 4, 230, 170)], "hole_big": [Vector4(472, 4, 168, 168), Vector4(644, 4, 168, 168)],
	"soot": [Vector4(816, 4, 90, 150), Vector4(910, 4, 90, 150)], "crack": [Vector4(4, 178, 150, 130), Vector4(158, 178, 150, 130)],
	"scorch": [Vector4(312, 178, 130, 110), Vector4(446, 178, 130, 110)], "hole": [Vector4(580, 178, 96, 96), Vector4(804, 178, 96, 96)],
	"peel": [Vector4(680, 178, 120, 96), Vector4(4, 312, 120, 96)], "scratch": [Vector4(128, 312, 140, 90), Vector4(272, 312, 140, 90)],
	"dent": [Vector4(416, 312, 84, 84), Vector4(504, 312, 84, 84)], "gash": [Vector4(592, 312, 160, 66), Vector4(756, 312, 160, 66)],
}

## HAR PART KE 10 STAGE:  [nishan, us ka size, kya hota hai]
const STAGES := {
	"wheel": [["scratch", 0.5, ""], ["dent", 0.6, ""], ["scorch", 0.8, ""], ["peel", 0.7, "wobble"], ["dent", 0.8, "bent"],
		["crack", 0.75, ""], ["hole", 0.55, "puff"], ["bite", 0.5, "sparks"], ["scorch_big", 0.6, "loose"], ["", 1.0, "off"]],
	"track": [["", 1.0, "dirty"], ["", 1.0, "rattle"], ["", 1.0, "link"], ["", 1.0, "sag"], ["", 1.0, "link"],
		["", 1.0, "rattle"], ["", 1.0, "link"], ["", 1.0, "sparks"], ["", 1.0, "link"], ["", 1.0, "snap"]],
	"skirt": [["scratch", 0.8, ""], ["scorch", 0.8, ""], ["dent", 0.9, ""], ["peel", 0.9, ""], ["crack", 0.8, "rattle"],
		["hole", 0.8, ""], ["scorch_big", 0.8, ""], ["gash", 0.8, "hang"], ["bite", 0.7, ""], ["", 1.0, "off"]],
	"hull": [["scratch", 1.1, ""], ["scorch", 1.2, ""], ["dent", 1.3, "Headlight"], ["hole", 1.0, "Box"], ["scorch_big", 1.2, "Spade"],
		["crack", 1.2, "MudF"], ["gash", 1.1, ""], ["hole_big", 0.85, "smoke"], ["peel", 1.4, "Nose"], ["hole_big", 0.95, "MudR"]],
	"turret": [["scratch", 1.0, ""], ["scorch", 1.1, "Scope"], ["dent", 1.2, ""], ["hole", 0.9, "Launch"], ["crack", 1.1, "Basket"],
		["scorch_big", 1.0, "Antenna"], ["gash", 0.9, "slow"], ["hole_big", 0.8, "Top"], ["bite", 0.8, "Cupola"], ["hole_big", 0.9, "jam"]],
	"barrel": [["scratch", 0.6, ""], ["soot", 0.8, ""], ["dent", 0.6, ""], ["scorch", 0.8, "bend"], ["peel", 0.6, ""],
		["crack", 0.7, "bend"], ["hole", 0.5, "puff"], ["scorch_big", 0.7, "bend"], ["hole", 0.6, "hot"], ["bite", 0.5, "muzzle"]],
	"engine": [["scratch", 0.7, ""], ["scorch", 0.8, ""], ["dent", 0.8, ""], ["soot", 0.9, "smoke"], ["crack", 0.8, "misfire"],
		["hole", 0.7, "black"], ["scorch_big", 0.8, ""], ["gash", 0.7, "fire"], ["hole_big", 0.6, ""], ["bite", 0.8, "dead"]],
}
## Rig ke andar har part ki jagah (tasveer ke pixels)
const AREA := {
	"hull": Rect2(-440, -290, 880, 90), "turret": Rect2(-250, -430, 380, 150), "engine": Rect2(-530, -300, 200, 110), "track": Rect2(-430, -70, 860, 70),
}
const NODES := {"hull": ["Hull"], "turret": ["Turret", "Mantlet"], "barrel": ["Barrel"], "engine": ["Engine"]}

var tank: Tank
var scripted := false                # 1 vs 1: nuqsaan doosre phone se aata hai, yahan khud hisab nahi
var wear := {}                       # "wheel0".. "wheel4", "skirt0".., "track", "hull", "turret", "barrel", "engine"
var gone := {}                       # node ka naam: true
var spots := {}                      # node -> [[Vector4 spot, Vector4 pic], ...]


func _init(t: Tank) -> void:
	tank = t
	reset()


func reset() -> void:
	wear = {"track": 0.0, "hull": 0.0, "turret": 0.0, "barrel": 0.0, "engine": 0.0}
	for i in 5:
		wear["wheel%d" % i] = 0.0
		wear["skirt%d" % i] = 0.0
	gone.clear()
	for n: Node in spots:
		if is_instance_valid(n):
			n.material = null
	spots.clear()


func at(part: String) -> float:
	return wear.get(part, 0.0)


## 1 vs 1: saare hisson ki halat 15 chhote number mein (x10)
const PARTS := ["track", "hull", "turret", "barrel", "engine", "wheel0", "wheel1", "wheel2", "wheel3", "wheel4", "skirt0", "skirt1", "skirt2", "skirt3", "skirt4"]


func pack() -> Array:
	return PARTS.map(func(p: String) -> int: return floori(wear[p] * 10.0 + 0.001))


func unpack(a: Array, where: Vector2) -> void:
	for i in mini(a.size(), PARTS.size()):
		var more := clampf(float(a[i]) / 10.0, 0.0, 10.0) - float(wear[PARTS[i]])
		if more > 0.0:
			var r := _area(PARTS[i])
			add(PARTS[i], more, Vector2(clampf(where.x, r.position.x, r.end.x), clampf(where.y, r.position.y, r.end.y)))


func stage(part: String) -> int:
	return int(wear.get(part, 0.0))


func wheels_lost() -> int:
	var n := 0
	for i in 5:
		n += int(wear["wheel%d" % i] >= 10.0)
	return n


## HUD ke liye: 5 bare hisson ki halat, 0 = naya, 1 = khatam
func summary() -> Dictionary:
	var w := 0.0
	var k := 0.0
	for i in 5:
		w += wear["wheel%d" % i] / 50.0
		k += wear["skirt%d" % i] / 50.0
	return {"engine": wear.engine / 10.0, "tracks": maxf(w, wear.track / 10.0), "barrel": wear.barrel / 10.0,
		"turret": wear.turret / 10.0, "armor": maxf(k, wear.hull / 10.0)}


# ------------------------------------------------------------- CHOT
## l = dhamake ki jagah rig ke andar, force = nuqsaan / poora HP, zone = seedhi hit kahan lagi
func hit(l: Vector2, force: float, zone: String) -> void:
	var direct := zone != ""
	var reach := 330.0 if direct else 420.0
	var nearest := clampi(roundi((l.x + 256.0) / 128.0), 0, 4)
	for part: String in wear.keys():
		var r := _area(part)
		var near := Vector2(clampf(l.x, r.position.x, r.end.x), clampf(l.y, r.position.y, r.end.y))
		var k := clampf(1.0 - l.distance_to(near) / reach, 0.0, 1.0)
		var gain := force * 15.0 * k * k * randf_range(0.85, 1.15)
		if part.begins_with("wheel"):
			gain /= tank.grip * 0.5 + 0.5
			if zone == "track":           # tire par seedha rocket: wohi tire nikal jata hai
				gain *= 3.0 if part == "wheel%d" % nearest else 0.8
		elif part == "track":
			gain /= tank.grip * 0.5 + 0.5
			gain *= 1.3 if zone == "track" else 0.45
		elif part.begins_with("skirt") or part == "hull":
			gain *= 1.0 - tank.block * 1.5
			gain *= 1.25 if zone == "hull" else 0.8
		elif part == zone:
			gain *= 1.35
		add(part, gain, near)


func add(part: String, amount: float, where: Vector2) -> void:
	if amount < 0.05 or not wear.has(part):
		return
	var before := int(wear[part])
	wear[part] = minf(wear[part] + amount, 10.0)
	for s in range(before + 1, int(wear[part]) + 1):
		_stage(part, s, where)
	for n in _nodes(part):
		var m := n.material as ShaderMaterial
		if m:
			m.set_shader_parameter("burnt", clampf(wear[part] / 13.0, 0.0, 0.8))


func _area(part: String) -> Rect2:
	if part.begins_with("wheel"):
		return Rect2(-256 + 128 * int(part.right(1)) - 50, -130, 100, 100)
	if part.begins_with("skirt"):
		return Rect2(-404 + 164 * int(part.right(1)), -200, 150, 60)
	if part == "barrel":                     # barrel jhuka ya utha hua ho sakta hai
		var a := tank.gun_point(150.0)
		var b := tank.gun_point(tank.muzzle.position.x - 30.0)
		return Rect2(a, Vector2.ZERO).expand(b)
	return AREA[part]


func _nodes(part: String) -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	if part.begins_with("wheel"):
		out.append(tank.road_wheels[int(part.right(1))])
	elif part.begins_with("skirt"):
		out.append(tank.part("Skirt%d" % (int(part.right(1)) + 1)))
	elif NODES.has(part):
		for n: String in NODES[part]:
			out.append(tank.part(n))
	return out


# ------------------------------------------------------------- EK STAGE
func _stage(part: String, s: int, where: Vector2) -> void:
	var kind := part.rstrip("0123456789")
	var row: Array = STAGES[kind][s - 1]
	if row[0] != "":
		var list := _nodes(part)
		stamp(list[0], row[0], row[1], where)
		if part == "turret" and s % 3 == 0:
			stamp(list[1], "scorch", 0.7, where)
	var what: String = row[2]
	match what:
		"", "wobble", "bent", "rattle", "hang", "sparks", "loose", "sag", "dirty", "misfire", "smoke", "black", "slow":
			pass                                  # yeh cheezen tank.gd wear dekh kar khud dikhata hai
		"puff":
			FX.puff(tank.rig.to_global(where), Color(0.2, 0.18, 0.17, 0.8), 1.6)
		"link":
			tank.tracks.lose_link()
			tank.throw_link(where)
		"snap":
			tank.tracks.snapped = true
			for i in 9:
				tank.throw_link(Vector2(randf_range(-300, 360), -20))
			event.emit("track", "snap")
		"off":
			var n := _nodes(part)[0]
			throw(n, 0.0 if kind == "wheel" else 1.0)
			event.emit(kind, "off")
		"hot":
			_mat(tank.barrel).set_shader_parameter("heat", 0.55)
		"muzzle":
			tank.blow_muzzle()
			event.emit("barrel", "off")
		"bend":
			tank.bend += [2.2, 2.6, 3.2][clampi((s - 4) / 2, 0, 2)]
			if s == 8:
				event.emit("barrel", "bend")
		"jam":
			event.emit("turret", "jam")
		"fire":
			event.emit("engine", "fire")
		"dead":
			event.emit("engine", "dead")
			FX.explosion(tank.rig.to_global(Vector2(-420, -250)), 0.55, "6a5a4c", "")
		_:
			throw(tank.part(what))
			if what == "Top":
				throw(tank.part("Dish"))


## Part ko tank se alag karke hawa mein uchalna
func throw(n: Sprite2D, tumble := 1.0) -> void:
	if n == null or gone.has(String(n.name)) or not n.visible:
		return
	gone[String(n.name)] = true
	FX.fling(n, tank.terrain, Vector2(tank.last_side * 80.0, -40.0), tumble)
	n.visible = false


func _mat(n: Sprite2D) -> ShaderMaterial:
	if n.material == null or n.material == _hot:
		n.material = new_material()
		spots[n] = []
	return n.material


## Nishan ko part par us jagah chhapna jahan rocket laga (part ke kinare se bahar nahi)
func stamp(n: Sprite2D, kind: String, size: float, rig_pos: Vector2) -> void:
	var m := _mat(n)
	var bite := kind == "bite"
	var pic: Vector4 = (PICS["peel" if bite else kind] as Array).pick_random()
	var box := Rect2(n.offset, n.region_rect.size)
	var p := n.to_local(tank.rig.to_global(rig_pos)) + Vector2(randf_range(-42, 42), randf_range(-26, 26))
	var pad := box.size * 0.16
	p.x = clampf(p.x, box.position.x + pad.x, box.end.x - pad.x)
	p.y = clampf(p.y, box.position.y + pad.y, box.end.y - pad.y)
	if bite:                                      # tukra hamesha kinare se tootta hai
		p.y = box.position.y if randf() < 0.5 else box.end.y
	size *= randf_range(0.88, 1.15)
	paint(n, spots[n], pic, Vector4(p.x, p.y, randf_range(-0.5, 0.5), -size if bite else size))


## Shader ko nishano ki list dena (tank aur base dono istemal karte hain)
static func paint(n: Sprite2D, list: Array, pic: Vector4, where: Vector4) -> void:
	if list.size() >= 12:
		list.pop_front()
	list.append([where, pic])
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for i in 12:
		a.append(list[i][0] if i < list.size() else Vector4(0, 0, 0, 1))
		b.append(list[i][1] if i < list.size() else Vector4())
	var m: ShaderMaterial = n.material
	m.set_shader_parameter("spot", a)
	m.set_shader_parameter("pic", b)
	m.set_shader_parameter("count", list.size())


static func new_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("decals", SHEET)
	return m


var _hot: ShaderMaterial = null


## Barrel par nishan hon to wahi shader, warna halka wala; thandi hote hi hata diya jata hai
func barrel_glow(k: float, length: float) -> void:
	var n: Sprite2D = tank.barrel
	if n.material == null:
		if k <= 0.0:
			return
		if _hot == null:
			_hot = ShaderMaterial.new()
			_hot.shader = preload("res://scripts/hot.gdshader")
		n.material = _hot
	if k <= 0.0 and n.material == _hot:
		n.material = null
		return
	n.material.set_shader_parameter("glow", k)
	n.material.set_shader_parameter("tip", length)
