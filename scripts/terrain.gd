class_name Terrain
extends Node2D
## ZAMEEN: har 8 pixel par ek height. Chhote tukron (chunks) mein bani hai,
## isliye gola girne par sirf wahi tukra dobara banta hai aur game nahi atakta.

signal changed

static var width := 5200.0           # maidan ki lambai (mission mein kai ilaqe hon to lamba)
const STEP := 8.0
const BASE := 560.0
const X0 := -1600.0                 # screen ke bahar tak zameen
const PAD := 1600.0
const CHUNK := 40                   # ek tukre mein columns
const DEPTH := [0.0, 5.0, 13.0, 13.0, 42.0, 100.0, 320.0, 1500.0]
const MAX_SLOPE := 6.6              # 8 pixel par itni se zyada dhalan ho to mitti khisakti hai

var heights := PackedFloat32Array()
var goal := PackedFloat32Array()    # gadha banne ke baad ki shakal (heights dheere yahan aati hai)
var burn := PackedFloat32Array()    # 0 = saaf, 1 = jali hui
var wind := 0.0
var map: Dictionary = Game.MAPS[0]
var _chunks: Array[MeshInstance2D] = []
var _grass: Array[MeshInstance2D] = []
var _index := PackedInt32Array()
var _clean := PackedColorArray()
var _burnt := PackedColorArray()
var _lo := -1                       # jo hissa abhi hil raha hai
var _hi := -1
var _slide_lo := -1                 # jahan mitti abhi khisak rahi hai
var _slide_hi := -1
var _grass_mat: ShaderMaterial
var _wind_shown := 0.0

const GRASS_SHADER := "shader_type canvas_item;
uniform float wind = 0.0;
void vertex() {
	float tip = UV.y;
	VERTEX.x += tip * (sin(TIME * 2.2 + VERTEX.x * 0.021) * 2.6 + sin(TIME * 5.1 + VERTEX.x * 0.13) * 0.7 + wind * 0.06);
}"


func _ready() -> void:
	z_index = 2                      # effects (z 1) ke aage
	if heights.is_empty():
		generate(randi())


## areas = kitne ilaqe (har ek 2600 lamba).  flats = jahan base banega wahan zameen seedhi
func generate(seed_value: int, new_map: Dictionary = Game.MAPS[0], areas := 1, flats: Array[Vector2] = []) -> void:
	map = new_map
	width = 5200.0 + 2600.0 * (areas - 1)
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = 0.0011
	n.fractal_octaves = 3
	n.fractal_gain = 0.38
	var count := int((width + PAD * 2.0) / STEP) + 1
	heights.resize(count)
	burn.resize(count)
	burn.fill(0.0)
	for i in count:
		var x := X0 + i * STEP
		var hill := 0.0
		for a in areas:                      # har ilaqe ke beech mein pahari
			hill += exp(-pow((x - 2600.0 * (a + 1)) / 420.0, 2.0)) * 120.0
		heights[i] = BASE - n.get_noise_1d(x) * 190.0 - hill
	for f in flats:
		var a0 := clampi(int((f.x - X0) / STEP), 0, count - 1)
		var b0 := clampi(int((f.y - X0) / STEP), 0, count - 1)
		var sum := 0.0
		for i in range(a0, b0 + 1):
			sum += heights[i]
		var level := sum / (b0 - a0 + 1)
		for i in range(maxi(a0 - 45, 0), mini(b0 + 45, count - 1) + 1):
			var k := 1.0
			if i < a0: k = smoothstep(0.0, 1.0, 1.0 - (a0 - i) / 45.0)
			elif i > b0: k = smoothstep(0.0, 1.0, 1.0 - (i - b0) / 45.0)
			heights[i] = lerpf(heights[i], level, k)
	goal = heights.duplicate()
	_lo = -1
	_hi = -1
	_slide_lo = -1
	_slide_hi = -1
	_make_colors()
	_make_chunks()
	changed.emit()


# ------------------------------------------------------------- POOCHNA
func height_at(x: float) -> float:
	var f := clampf((x - X0) / STEP, 0.0, heights.size() - 1.001)
	var i := int(f)
	return lerpf(heights[i], heights[i + 1], f - i)


## Zameen ka seedha upar wala rukh (malba isi se uchalta hai)
func normal_at(x: float) -> Vector2:
	return Vector2(height_at(x + 10.0) - height_at(x - 10.0), -20.0).normalized()


# ------------------------------------------------------------- GADHA
## Gol, naram gadha: beech gehra, kinare par uthi hui mitti. Koi seedha kat nahi.
func crater(pos: Vector2, radius: float) -> void:
	var reach := radius * 1.9
	var a := clampi(int((pos.x - reach - X0) / STEP), 0, heights.size() - 1)
	var b := clampi(int((pos.x + reach - X0) / STEP) + 1, 0, heights.size() - 1)
	for i in range(a, b + 1):
		var u := (X0 + i * STEP - pos.x) / radius
		var e := absf(u)
		var dig := 0.0
		if e < 1.0:
			var k := 1.0 - u * u
			dig = k * k * radius * 0.62
		var rim := exp(-pow((e - 1.12) / 0.24, 2.0)) * radius * 0.10
		goal[i] = clampf(goal[i] + dig - rim, 120.0, BASE + 300.0)
		var h := absf(sin(i * 12.9898) * 43758.5453)
		burn[i] = clampf(maxf(burn[i], 1.25 - e * 0.72 - (h - floorf(h)) * 0.12), 0.0, 1.0)
	# halki si polish, taake koi nok na rahe
	for pass_no in 6:
		var prev := goal[maxi(a - 1, 0)]
		for i in range(maxi(a, 1), mini(b, goal.size() - 2) + 1):
			var here := goal[i]
			goal[i] = here * 0.5 + (prev + goal[i + 1]) * 0.25
			prev = here
	_lo = mini(_lo, a) if _lo >= 0 else a
	_hi = maxi(_hi, b)
	_slide_lo = mini(_slide_lo, maxi(a - 2, 0)) if _slide_lo >= 0 else maxi(a - 2, 0)
	_slide_hi = maxi(_slide_hi, mini(b + 2, goal.size() - 2))
	_slide(30)
	_soften(12)


## Nokeeli jagah gol karna: do gadhe mil kar "V" na banayein, na koi tez kinara rahe
const MAX_BEND := 0.85
func _soften(passes: int) -> void:
	var a := maxi(_lo - 10, 1)
	var b := mini(_hi + 10, goal.size() - 2)
	for pass_no in passes:
		var calm := true
		for i in range(a, b + 1):
			var bend := (goal[i - 1] + goal[i + 1]) * 0.5 - goal[i]
			if absf(bend) > MAX_BEND:
				goal[i] += bend * 0.6
				calm = false
		if calm:
			return


## Zyada khari mitti khisak kar naram dhalan ban jati hai (har frame thora thora)
func _slide(passes: int) -> void:
	for pass_no in passes:
		if _slide_lo < 0:
			return
		var first := -1
		var last := -1
		for i in range(_slide_lo, _slide_hi):
			var d := goal[i + 1] - goal[i]
			var extra := absf(d) - MAX_SLOPE
			if extra > 0.05:
				var m := signf(d) * extra * 0.5
				goal[i] += m
				goal[i + 1] -= m
				if first < 0:
					first = i
				last = i
		if first < 0:
			_slide_lo = -1
			_slide_hi = -1
			return
		_slide_lo = maxi(first - 2, 0)
		_slide_hi = mini(last + 3, goal.size() - 2)
		_lo = mini(_lo, _slide_lo) if _lo >= 0 else _slide_lo
		_hi = maxi(_hi, _slide_hi)


func _process(delta: float) -> void:
	_wind_shown = lerpf(_wind_shown, wind, 1.0 - exp(-1.5 * delta))
	if _grass_mat:
		_grass_mat.set_shader_parameter("wind", _wind_shown)
	_slide(16)
	if _lo < 0:
		return
	_soften(3)
	# zameen jhatke se nahi, 0.3 second mein dhansti hai
	var k := 1.0 - exp(-13.0 * delta)
	var a := maxi(_lo - 14, 0)
	var b := mini(_hi + 14, heights.size() - 1)
	var biggest := 0.0
	for i in range(a, b + 1):
		var d := goal[i] - heights[i]
		biggest = maxf(biggest, absf(d))
		heights[i] += d * k
	var done := biggest < 0.25 and _slide_lo < 0
	if done:
		for i in range(a, b + 1):
			heights[i] = goal[i]
		_lo = -1
		_hi = -1
	for c in range(maxi((a - 1) / CHUNK, 0), mini(b / CHUNK, _chunks.size() - 1) + 1):
		_build_chunk(c)
	changed.emit()


# ------------------------------------------------------------- BANANA
func _make_colors() -> void:
	var s: Array = map.soil
	var g: Array = map.grass
	var r: Array = map.burn
	_clean = PackedColorArray([Color(g[1]), Color(g[0]), Color(g[2]), Color(s[0]), Color(s[1]), Color(s[1]).lerp(Color(s[2]), 0.4), Color(s[2]), Color(s[3])])
	_burnt = PackedColorArray([Color(r[0]), Color(r[1]), Color(r[1]), Color(r[1]), Color(r[2]), Color(s[1]).lerp(Color(s[2]), 0.4), Color(s[2]), Color(s[3])])


func _make_chunks() -> void:
	for m in _chunks + _grass:
		m.queue_free()
	_chunks.clear()
	_grass.clear()
	var rows := DEPTH.size()
	_index.clear()
	for c in range(1, CHUNK + 1):
		for r in range(1, rows):
			var a := c * rows + r
			_index.append_array([a, a - 1, a - rows, a - 1, a - rows - 1, a - rows])
	if _grass_mat == null:
		var sh := Shader.new()
		sh.code = GRASS_SHADER
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = sh
	var soil: Texture2D = preload("res://assets/world/soil.png")
	var n := ceili((heights.size() - 1) / float(CHUNK))
	for c in n:
		if map.blades:
			var gm := MeshInstance2D.new()
			gm.material = _grass_mat
			gm.mesh = ArrayMesh.new()
			add_child(gm)
			_grass.append(gm)
	for c in n:
		var m := MeshInstance2D.new()
		m.texture = soil
		m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		m.mesh = ArrayMesh.new()
		add_child(m)
		_chunks.append(m)
	for c in n:
		_build_chunk(c)


func _build_chunk(c: int) -> void:
	var rows := DEPTH.size()
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var total := (CHUNK + 1) * rows
	v.resize(total)
	uv.resize(total)
	col.resize(total)
	var last := heights.size() - 1
	var k := 0
	for j in CHUNK + 1:
		var i := mini(c * CHUNK + j, last)
		var x := X0 + i * STEP
		var y := heights[i]
		var bn := burn[i]
		for r in rows:
			var p := Vector2(x, y + DEPTH[r])
			v[k] = p
			uv[k] = p / 420.0
			var q := _clean[r].lerp(_burnt[r], bn)
			col[k] = Color(q.r * 1.18, q.g * 1.18, q.b * 1.18)
			k += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = _index
	var mesh: ArrayMesh = _chunks[c].mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if map.blades:
		_build_grass(c)


func _build_grass(c: int) -> void:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var g0 := Color(map.grass[0])
	var g1 := Color(map.grass[1]).lightened(0.12)
	var start := X0 + c * CHUNK * STEP
	for n in CHUNK * 2:
		var id := c * CHUNK * 2 + n
		var h := absf(sin(id * 12.9898) * 43758.5453)
		h -= floorf(h)
		var x := start + n * 4.0 + h * 4.0
		if h < 0.2 or burn[mini(int((x - X0) / STEP), burn.size() - 1)] > 0.22 + h * 0.25:
			continue
		var root := Vector2(x, height_at(x) + 2.5)
		var tall := 5.0 + h * 11.0
		var tint := g0.lerp(g1, h)
		v.append_array([root + Vector2(-1.5, 0), root + Vector2(1.5, 0), root + Vector2((h - 0.5) * 7.0, -tall)])
		uv.append_array([Vector2.ZERO, Vector2.ZERO, Vector2(0, 1)])
		col.append_array([tint.darkened(0.2), tint.darkened(0.2), tint])
	var mesh: ArrayMesh = _grass[c].mesh
	mesh.clear_surfaces()
	if v.size() < 3:
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
