extends Node
## FX (autoload): saare effects ek jagah. Kahin se bhi: FX.explosion(pos, 1.0)
## Particles dobara istemal hote hain (pool), isliye dhamake par game nahi atakta.

var camera: Node = null             # jis mein shake(amount) ho
var add_material := CanvasItemMaterial.new()
var TEX := {}
var _layer := Node2D.new()          # saare effects yahan (zameen ke peeche, taake aag mitti ke andar na dikhe)
var _texts := Node2D.new()          # "-34" jaisi likhai, sab se aage
var _free: Array[CPUParticles2D] = []
var _ramps := {}
var _curves := {}
var _sheet_mix := CanvasItemMaterial.new()
var _sheet_add := CanvasItemMaterial.new()
var _debris: Script
const PUFFS := 40                   # chhote dhuan ke tukre (pehle se bane hue)
const MAX_DEBRIS := 34              # is se zyada malba ho to sab se purana ghayab
var _slow_tw: Tween
var _screen: ColorRect              # bijli / bara dhamaka: poori screen ki chamak
var _screen_tw: Tween
var _puffs: Array[Sprite2D] = []
var _puff_i := 0


func _ready() -> void:
	for n: String in ["smoke_sheet", "flame_sheet", "glow", "ring", "spark", "clod", "metal", "muzzle", "casing", "snowflake", "arc"]:
		TEX[n] = load("res://assets/fx/%s.png" % n)
	_debris = load("res://scripts/debris.gd")
	add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for m: CanvasItemMaterial in [_sheet_mix, _sheet_add]:
		m.particles_animation = true
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.particles_anim_loop = false
	_sheet_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cached_ramp("fire", [Color(1, 0.97, 0.82), Color(1, 0.66, 0.2, 0.95), Color(0.95, 0.28, 0.05, 0.6), Color(0.35, 0.05, 0.02, 0)])
	cached_ramp("icefire", [Color(1, 1, 1), Color(0.6, 0.9, 1, 0.9), Color(0.2, 0.6, 1, 0.5), Color(0.05, 0.2, 0.5, 0)])
	cached_ramp("empfire", [Color(1, 1, 1), Color(0.4, 0.95, 1, 0.95), Color(0.1, 0.4, 1, 0.5), Color(0.02, 0.05, 0.4, 0)])
	cached_ramp("plasmafire", [Color(1, 1, 1), Color(0.95, 0.5, 1, 0.95), Color(0.5, 0.1, 0.9, 0.55), Color(0.15, 0.0, 0.3, 0)])
	cached_ramp("rocks", [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_layer.z_index = 1
	add_child(_layer)
	var words := CanvasLayer.new()          # likhai raat ke andhere mein bhi roshan rahe
	words.layer = 2
	words.follow_viewport_enabled = true
	add_child(words)
	words.add_child(_texts)
	var top := CanvasLayer.new()
	top.layer = 3
	add_child(top)
	_screen = ColorRect.new()
	_screen.color = Color(1, 1, 1, 0)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.visible = false
	top.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 28:
		_free.append(_new_particles())
	for i in PUFFS:
		var s := Sprite2D.new()
		s.texture = TEX.smoke_sheet
		s.hframes = 2
		s.vframes = 2
		s.frame = i % 4
		s.visible = false
		_layer.add_child(s)
		_puffs.append(s)


## Naya scene khulne par purane effects saaf
func clear() -> void:
	camera = null
	if _slow_tw:
		_slow_tw.kill()
	Engine.time_scale = 1.0
	_screen.visible = false
	for c in _layer.get_children():
		if c is CPUParticles2D and c.has_meta("pool"):
			c.emitting = false
			c.visible = false
			if not _free.has(c):
				_free.append(c)
		elif c is Sprite2D and _puffs.has(c):
			c.visible = false
		else:
			c.queue_free()
	for c in _texts.get_children():
		c.queue_free()


## Pehli dafa dhamake par atakna na ho, isliye shuru mein ek dafa chupke se chala lena
func prewarm(pos: Vector2) -> void:
	var keep := camera
	camera = null
	_layer.modulate = Color(1, 1, 1, 0.01)
	for style: String in ["fire", "ice", "emp", "plasma"]:
		boom(pos, 0.4, "bd9160", style)
	_flash_parts(pos, Vector2.RIGHT, 0.5, Color("ffb45a"))
	metal_hit(pos, Vector2.UP)
	dust(pos, 4)
	# garam barrel aur chot ke shader bhi abhi tayyar: pehle fire ya pehli chot par atak na ho
	var warm: Array[Sprite2D] = []
	for i in 5:                              # 2 se 4: tank ki tabahi (dararein, shola, gola)
		var s := Sprite2D.new()
		s.texture = TEX.glow
		s.scale = Vector2.ONE * 0.2
		s.position = pos
		if i == 0:
			s.material = ShaderMaterial.new()
			s.material.shader = preload("res://scripts/hot.gdshader")
		elif i > 1:
			s.material = ShaderMaterial.new()
			s.material.shader = [TankEnd.SH, TankEnd.JET, TankEnd.BALL][i - 2]
			s.material.set_shader_parameter("noise", TankEnd.NOISE)
			s.material.set_shader_parameter("plates", TankEnd.PLATES)
		else:
			s.material = TankDamage.new_material()
		_layer.add_child(s)
		warm.append(s)
	camera = keep
	await get_tree().create_timer(0.5).timeout
	for s in warm:
		s.queue_free()
	_layer.modulate = Color.WHITE


# ----------------------------------------------------- DHAMAKA
## style: "fire", "ice", "emp", "napalm", "plasma"  (har rocket ka apna rang)
func explosion(pos: Vector2, size := 1.0, dirt := "bd9160", sound := "explosion", style := "fire") -> void:
	if sound != "":
		Sfx.play(sound, pos, 1.5 if sound.begins_with("kill") else -3.0 + size * 2.5, randf_range(0.95, 1.05) / pow(size, 0.2))
	shake(0.30 + size * 0.30)
	Game.vibrate(int(40 + size * 60))
	boom(pos, size, dirt, style)


const HOT := {
	"fire": [Color(1, 0.95, 0.8), Color(1, 0.5, 0.15), "fire"],
	"napalm": [Color(1, 0.85, 0.5), Color(1, 0.35, 0.05), "fire"],
	"ice": [Color(0.85, 0.97, 1), Color(0.35, 0.75, 1.0), "icefire"],
	"emp": [Color(0.85, 1, 1), Color(0.15, 0.75, 1.0), "empfire"],
	"plasma": [Color(1, 0.85, 1), Color(0.7, 0.2, 1.0), "plasmafire"],
}


func boom(pos: Vector2, size: float, dirt := "bd9160", style := "fire") -> void:
	heat(pos + Vector2(0, -70.0 * size), 420.0 * size, 2.4)
	var soil := Color(dirt)
	var hot: Array = HOT[style]
	# 1. chamak
	_pop("glow", pos, 1.4 * size, 4.6 * size, 0.16, hot[0], true)
	_pop("glow", pos, 1.8 * size, 3.4 * size, 0.55, Color(hot[1], 0.55), true)
	_pop("ring", pos, 0.25 * size, (1.3 if style == "fire" else 1.9) * size, 0.28 if style == "fire" else 0.42, Color(hot[0], 0.30 if style == "fire" else 0.6), true)
	# 2. mitti ka fawwara
	var plume := burst("smoke", pos, int(12 * size) + 4, 1.3, 90, 430 * size, 0.22 * size, 0.85 * size, Vector2(0, 330))
	plume.direction = Vector2.UP
	plume.spread = 30
	plume.damping_min = 60; plume.damping_max = 150
	plume.color_ramp = cached_ramp("plume" + dirt, [Color(soil.darkened(0.45), 0.95), Color(soil.darkened(0.25), 0.7), Color(soil, 0.0)])
	# 3. dhuan jo dheere uthta hai (barf ka safed, baaqi kaala)
	var smoke := burst("smoke", pos + Vector2(0, -10 * size), int(12 * size) + 4, 2.3, 16, 95 * size, 0.45 * size, 1.45 * size, Vector2(0, -62))
	smoke.explosiveness = 0.75
	smoke.damping_min = 30; smoke.damping_max = 70
	if style == "ice":
		smoke.color_ramp = cached_ramp("icemist", [Color(0.8, 0.95, 1, 0.0), Color(0.86, 0.96, 1, 0.75), Color(0.9, 0.97, 1, 0.4), Color(1, 1, 1, 0)])
	else:
		smoke.color_ramp = cached_ramp("boomsmoke", [Color(0.30, 0.17, 0.09, 0.0), Color(0.16, 0.13, 0.12, 0.85), Color(0.26, 0.24, 0.23, 0.55), Color(0.42, 0.40, 0.38, 0)])
	# 4. aag ka gola
	var fire := burst("flame", pos, int(16 * size) + 6, 0.62 if style != "napalm" else 1.0, 24, 210 * size, 0.55 * size, 1.25 * size, Vector2(0, -150), true)
	fire.damping_min = 150; fire.damping_max = 330
	fire.color_ramp = cached_ramp(hot[2], [])
	# 5. patthar aur chingariyan
	var rocks := burst("clod", pos, int(16 * size) + 4, 1.4, 160, 500 * size, 0.5, 0.32, Vector2(0, 780))
	rocks.direction = Vector2.UP
	rocks.spread = 60
	rocks.angular_velocity_min = -500; rocks.angular_velocity_max = 500
	rocks.color_ramp = cached_ramp("rocks", [])
	_sparks(pos, Vector2.UP, 85.0, int(12 * size) + 4, 640 * size, hot[1])
	# 6. har qisam ki apni khaas cheez
	match style:
		"ice":
			var f := burst("snowflake", pos, int(20 * size), 2.2, 60, 330 * size, 0.10, 0.34, Vector2(0, 90))
			f.damping_min = 80; f.damping_max = 160
			f.angular_velocity_min = -160; f.angular_velocity_max = 160
			f.color_ramp = cached_ramp("flakes", [Color.WHITE, Color(0.8, 0.95, 1, 0.9), Color(0.8, 0.95, 1, 0)])
		"emp":
			for i in 7:
				arc(pos, pos + Vector2.from_angle(randf() * TAU) * randf_range(60, 150) * size, 0.12 + i * 0.05)
		"plasma":
			_pop("glow", pos, 3.6 * size, 0.2, 0.5, Color(0.9, 0.5, 1.0, 0.9), true)
			_pop("ring", pos, 2.2 * size, 0.2, 0.34, Color(1, 0.8, 1, 0.7), true)
		"napalm":
			for side: float in [-1.0, 1.0]:
				var n := burst("flame", pos, 16, 1.1, 90, 330 * size, 0.30 * size, 0.85 * size, Vector2(0, 200), true)
				n.direction = Vector2(side, -0.45)
				n.spread = 24
				n.damping_min = 120; n.damping_max = 240
				n.color_ramp = cached_ramp("fire", [])


## Bijli ki lakeer do points ke beech
func arc(a: Vector2, b: Vector2, life := 0.2, color := Color(0.6, 0.95, 1.0)) -> void:
	var s := Sprite2D.new()
	s.texture = TEX.arc
	s.material = add_material
	s.centered = false
	s.offset = Vector2(0, -32)
	s.position = a
	s.rotation = (b - a).angle()
	s.scale = Vector2(a.distance_to(b) / 256.0, randf_range(0.6, 1.1) * (1.0 if randf() < 0.5 else -1.0))
	s.modulate = color
	_layer.add_child(s)
	var tw := s.create_tween()
	for i in 3:
		tw.tween_property(s, "modulate:a", 0.25, life / 6.0)
		tw.tween_property(s, "modulate:a", 1.0, life / 6.0)
	tw.tween_property(s, "modulate:a", 0.0, life * 0.5)
	tw.tween_callback(s.queue_free)


## Goli ki lakeer (soldier aur machine gun)
func tracer(a: Vector2, b: Vector2, color := Color(1, 0.85, 0.5)) -> void:
	var l := Line2D.new()
	l.width = 2.6
	l.material = add_material
	l.gradient = cached_ramp("tracer" + color.to_html(), [Color(color, 0.0), color])
	l.points = PackedVector2Array([Vector2.ZERO, Vector2(46, 0)])
	l.position = a
	l.rotation = (b - a).angle()
	_layer.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position", b - (b - a).normalized() * 46.0, a.distance_to(b) / 4200.0)
	tw.tween_callback(l.queue_free)


## Dheema waqt (ricochet, aakhri dhamaka). Asli seconds mein, naram wapsi
func slowmo(speed: float, seconds: float) -> void:
	if _slow_tw:
		_slow_tw.kill()
	Engine.time_scale = speed
	_slow_tw = create_tween().set_ignore_time_scale(true)
	_slow_tw.tween_interval(seconds)
	_slow_tw.tween_method(func(v: float) -> void: Engine.time_scale = v, speed, 1.0, 0.35)


func screen_flash(color: Color, seconds := 0.3) -> void:
	if _screen_tw:
		_screen_tw.kill()
	_screen.visible = true
	_screen.color = color
	_screen_tw = create_tween()
	_screen_tw.tween_property(_screen, "color:a", 0.0, seconds)
	_screen_tw.tween_callback(_screen.hide)


## Zameen par jalti hui aag (napalm)
func ground_fire(pos: Vector2, terrain: Node2D, seconds := 5.0) -> void:
	for i in 5:
		var x := pos.x + (i - 2) * 30.0
		var f := stream("flame", 9, 0.8, Color(1.0, 0.5, 0.14, 0.85), 12.0, 40.0, Vector2(0, -100), 0.12, 0.34, true)
		f.position = Vector2(x, terrain.height_at(x) - 2.0)
		f.direction = Vector2.UP
		f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		f.emission_rect_extents = Vector2(13, 2)
		_layer.add_child(f)
		var tw := f.create_tween()
		tw.tween_interval(seconds + randf())
		tw.tween_callback(func() -> void: f.emitting = false)
		tw.tween_interval(1.0)
		tw.tween_callback(f.queue_free)


## Gadhe mein thori der sulagti aag
func smolder(pos: Vector2, size := 1.0) -> void:
	var s := burst("smoke", pos, 14, 1.9, 14, 34, 0.12 * size, 0.62 * size, Vector2(0, -46))
	s.explosiveness = 0.0
	s.direction = Vector2.UP
	s.spread = 18
	s.color_ramp = cached_ramp("smolder", [Color(0.2, 0.18, 0.17, 0.0), Color(0.24, 0.22, 0.21, 0.5), Color(0.4, 0.38, 0.36, 0)])
	var f := burst("flame", pos, 12, 1.0, 8, 30, 0.10 * size, 0.30 * size, Vector2(0, -60), true)
	f.explosiveness = 0.0
	f.direction = Vector2.UP
	f.spread = 25
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(24 * size, 3)
	f.color_ramp = cached_ramp("smallfire", [Color(1, 0.8, 0.4, 0), Color(1, 0.55, 0.15, 0.8), Color(0.8, 0.15, 0.02, 0)])


# ----------------------------------------------------- FIRE
## Har tank ki fire ki apni awaz aur apna rang
func muzzle_flash(pos: Vector2, dir: Vector2, size := 1.0, heavy := false, sound := "fire_ranger", glow := Color("ffb45a")) -> void:
	Sfx.play(sound, pos, 3.0, randf_range(0.97, 1.03) * (0.84 if heavy else 1.0))
	shake(0.42 if heavy else 0.32)
	Game.vibrate(70 if heavy else 45)
	_flash_parts(pos, dir, size, glow)


## Chhoti gun ki chamak
func small_flash(pos: Vector2, dir: Vector2, size := 0.3) -> void:
	_pop("glow", pos + dir * 5.0, 0.5 * size, 1.5 * size, 0.07, Color(1, 0.8, 0.4), true)
	_sparks(pos, dir, 12.0, 3, 300.0)


func _flash_parts(pos: Vector2, dir: Vector2, size: float, glow: Color) -> void:
	var f := Sprite2D.new()
	f.texture = TEX.muzzle
	f.material = add_material
	f.centered = false
	f.offset = Vector2(-4, -128)
	f.position = pos
	f.rotation = dir.angle()
	f.modulate = glow.lightened(0.45)
	f.scale = Vector2(0.10, 0.16) * size
	_layer.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "scale", Vector2(0.36, 0.30) * size, 0.045)
	tw.tween_property(f, "scale", Vector2(0.46, 0.10) * size, 0.10)
	tw.parallel().tween_property(f, "modulate:a", 0.0, 0.10)
	tw.tween_callback(f.queue_free)
	_pop("glow", pos + dir * 14 * size, 1.0 * size, 2.9 * size, 0.20, glow, true)
	# aag ki zubaan
	var fl := burst("flame", pos, 14, 0.26, 90 * size, 460 * size, 0.14 * size, 0.46 * size, Vector2.ZERO, true)
	fl.direction = dir
	fl.spread = 9
	fl.damping_min = 500 * size; fl.damping_max = 900 * size
	fl.color_ramp = cached_ramp("fire", [])
	# dhuan jo aage nikal kar thehar jata hai
	var sm := burst("smoke", pos, 16, 1.7, 20 * size, 260 * size, 0.14 * size, 0.72 * size, Vector2(0, -26))
	sm.direction = dir
	sm.spread = 15
	sm.damping_min = 150 * size; sm.damping_max = 260 * size
	sm.color_ramp = cached_ramp("gunsmoke", [Color(1, 0.86, 0.62, 0.85), Color(0.78, 0.76, 0.73, 0.55), Color(0.72, 0.71, 0.69, 0)])
	for side: float in [-1.0, 1.0]:           # muzzle brake ke dono taraf
		var j := burst("smoke", pos - dir * 8 * size, 7, 0.6, 60 * size, 170 * size, 0.08 * size, 0.34 * size, Vector2.ZERO)
		j.direction = dir.rotated(side * 1.85)
		j.spread = 11
		j.damping_min = 120; j.damping_max = 240
		j.color_ramp = cached_ramp("jet", [Color(1, 0.9, 0.7, 0.8), Color(0.8, 0.78, 0.74, 0)])
	_sparks(pos, dir, 13.0, 10, 560 * size, glow)


func dust(pos: Vector2, amount := 10, color := "bd9160") -> void:
	var c := Color(color)
	var d := burst("smoke", pos, amount, 1.0, 20, 115, 0.12, 0.5, Vector2(0, -18))
	d.direction = Vector2.UP
	d.spread = 85
	d.damping_min = 60; d.damping_max = 110
	d.color_ramp = cached_ramp("dust" + color, [Color(c, 0.65), Color(c, 0)])


func metal_hit(pos: Vector2, dir: Vector2) -> void:
	_sparks(pos, dir, 55.0, 26, 580)
	var m := burst("metal", pos, 9, 1.3, 140, 400, 0.38, 0.24, Vector2(0, 720))
	m.direction = dir
	m.spread = 60
	m.angular_velocity_min = -700; m.angular_velocity_max = 700
	m.color_ramp = cached_ramp("rocks", [])


func puff(pos: Vector2, color: Color, size := 1.0) -> void:
	var s := _puffs[_puff_i]
	_puff_i = (_puff_i + 1) % PUFFS
	if s.has_meta("tw") and is_instance_valid(s.get_meta("tw")):
		(s.get_meta("tw") as Tween).kill()
	s.visible = true
	s.position = pos
	s.modulate = color
	s.rotation = randf() * TAU
	s.scale = Vector2.ONE * 0.10 * size
	var tw := s.create_tween().set_parallel()
	s.set_meta("tw", tw)
	tw.tween_property(s, "scale", Vector2.ONE * 0.42 * size, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(s, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(s.hide)


## Hawa mein uthta hua lafz: "-34", "+20", "CRITICAL!"
func float_text(pos: Vector2, text: String, color := Color("ffd34d"), size := 42) -> void:
	var l := UI.label(text, size, color)
	l.add_theme_color_override("font_outline_color", Color("2a120a"))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(400, 60)
	l.pivot_offset = Vector2(200, 30)
	var z := 1.0
	var cam := get_viewport().get_camera_2d()
	if cam:
		z = clampf(1.0 / cam.zoom.x, 0.7, 2.2)
	l.position = pos - Vector2(200, 30)
	# do likhaiyan ek doosre par na charhein: naya wala upar khisak jata hai
	for i in 6:
		var free := true
		for o in _texts.get_children():
			if not o.is_queued_for_deletion() and o.modulate.a > 0.5 and absf(o.position.x - l.position.x) < 230.0 * z and absf(o.position.y - l.position.y) < 40.0 * z:
				free = false
				break
		if free:
			break
		l.position.y -= 42.0 * z
	l.scale = Vector2.ONE * 0.3 * z
	_texts.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * z, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y - 46 * z, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


## Kisi sprite ki copy ko hawa mein uchalna.  tumble 0 = pahiya: gir kar lurhakta hai
func fling(part: Sprite2D, terrain: Node2D, push := Vector2.ZERO, tumble := 1.0, dark := 0.55) -> void:
	var d := _debris_node()
	d.texture = part.texture
	d.region_enabled = part.region_enabled
	d.region_rect = part.region_rect
	d.flip_h = part.flip_h
	d.centered = false
	var size := part.region_rect.size if part.region_enabled else part.texture.get_size()
	var mid := part.offset + size * 0.5 if not part.centered else part.offset
	d.offset = -size * 0.5                    # beech se ghoome
	if part.material is ShaderMaterial:       # zakhm ke nishan bhi sath jayein
		var m: ShaderMaterial = part.material.duplicate()
		m.set_shader_parameter("shift", mid)
		d.material = m
	var t := part.global_transform
	d.global_transform = Transform2D(t.x, t.y, t * mid)
	d.velocity = Vector2(randf_range(-190, 190), randf_range(-520, -230)) + push
	d.spin = randf_range(-9, 9) * tumble
	d.terrain = terrain
	var sc := absf(t.get_scale().y)
	if tumble <= 0.0:
		d.roll = true
		d.radius = size.y * sc * 0.46
		d.velocity.x *= 1.5
		d.clang = "wheel_off"
	else:
		d.radius = clampf(minf(size.x, size.y) * sc * 0.42, 3.0, 16.0)
		d.smoking = size.x * sc > 34.0
		d.clang = "part"
	d.modulate = Color(dark, dark * 0.93, dark * 0.86) if dark < 1.0 else Color.WHITE


## Chhota tukra (chain ki kari waghera)
func scrap(tex: Texture2D, region: Rect2, pos: Vector2, size: float, terrain: Node2D) -> void:
	var d := _debris_node()
	d.texture = tex
	d.region_enabled = true
	d.region_rect = region
	d.scale = Vector2.ONE * size
	d.global_position = pos
	d.velocity = Vector2(randf_range(-160, 160), randf_range(-300, -90))
	d.spin = randf_range(-16, 16)
	d.terrain = terrain
	d.radius = 2.0
	d.life = 9.0


## Imarat ka tootna: tasveer be-tarteeb tukron mein bat kar girti hai
func shatter(part: Sprite2D, terrain: Node2D, from: Vector2) -> void:
	var size := part.region_rect.size
	var nx := clampi(roundi(size.x / 90.0), 2, 4)
	var ny := clampi(roundi(size.y / 90.0), 2, 4)
	var tex := part.texture.get_size()
	var grid: Array[Vector2] = []
	for y in ny + 1:
		for x in nx + 1:
			var p := Vector2(float(x) / nx, float(y) / ny)
			if x > 0 and x < nx: p.x += randf_range(-0.32, 0.32) / nx
			if y > 0 and y < ny: p.y += randf_range(-0.32, 0.32) / ny
			grid.append(p * size)
	for y in ny:
		for x in nx:
			var i := y * (nx + 1) + x
			var quad := PackedVector2Array([grid[i], grid[i + 1], grid[i + nx + 2], grid[i + nx + 1]])
			var mid := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
			var poly := Polygon2D.new()
			poly.texture = part.texture
			var uv := PackedVector2Array()
			var pts := PackedVector2Array()
			for q in quad:
				uv.append(part.region_rect.position + q)
				pts.append(q - mid)
			poly.polygon = pts
			poly.uv = uv
			var d := _debris_node()
			d.add_child(poly)
			var t := part.global_transform
			d.global_transform = Transform2D(t.x, t.y, t * (part.offset + mid))
			var out := (d.global_position - from).normalized()
			d.velocity = out * randf_range(90, 260) + Vector2(0, randf_range(-260, -60))
			d.spin = randf_range(-4, 4)
			d.terrain = terrain
			d.radius = 7.0
			d.smoking = randf() < 0.35
			d.clang = "dirt" if x == 0 and y == 0 else ""
			d.life = randf_range(4.0, 7.0)
			d.modulate = Color(0.62, 0.58, 0.54)


func _debris_node() -> Sprite2D:
	var alive := get_tree().get_nodes_in_group("debris")
	if alive.size() >= int(MAX_DEBRIS * maxf(Game.quality(), 0.5)):
		alive[0].life = minf(alive[0].life, 0.5)
		alive[0].remove_from_group("debris")
	var d := Sprite2D.new()
	d.set_script(_debris)
	d.add_to_group("debris")
	_layer.add_child(d)
	return d


## Fire ke baad khaali khol bahar girta hai
func casing(pos: Vector2, side: float, terrain: Node2D) -> void:
	if terrain == null:
		return
	var d := Sprite2D.new()
	d.set_script(_debris)
	d.texture = TEX.casing
	d.scale = Vector2.ONE * 0.36
	_layer.add_child(d)
	d.global_position = pos
	d.velocity = Vector2(side * randf_range(50, 90), -210)
	d.spin = side * 14
	d.terrain = terrain
	d.radius = 3.0
	d.life = 3.0
	d.clang = "casing"


func sparks(pos: Vector2, dir: Vector2, amount := 8, speed := 420.0, color := Color(1, 0.6, 0.15)) -> void:
	_sparks(pos, dir, 28.0, amount, speed, color)


func shake(amount: float) -> void:
	if is_instance_valid(camera):
		camera.shake(amount)


## Kisi khatam hone wali cheez ka dhuan apne paas le lena
func adopt(p: CPUParticles2D, seconds: float) -> void:
	p.reparent(_layer)
	var tw := p.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(p.queue_free)


# ----------------------------------------------------- chhote helpers
func cached_ramp(key: String, colors: Array) -> Gradient:
	if not _ramps.has(key):
		var g := Gradient.new()
		var offs := PackedFloat32Array()
		for i in colors.size():
			offs.append(float(i) / (colors.size() - 1))
		g.offsets = offs
		g.colors = PackedColorArray(colors)
		_ramps[key] = g
	return _ramps[key]


func cached_curve(from: float, to: float) -> Curve:
	var r := snappedf(from / maxf(maxf(from, to), 0.0001), 0.05)
	var q := snappedf(to / maxf(maxf(from, to), 0.0001), 0.05)
	var key := "%.2f_%.2f" % [r, q]
	if not _curves.has(key):
		var c := Curve.new()
		c.add_point(Vector2(0, r), 0, (q - r) * 2.2)
		c.add_point(Vector2(1, q))
		_curves[key] = c
	return _curves[key]


func _new_particles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.local_coords = false
	p.visible = false
	p.set_meta("pool", true)
	_layer.add_child(p)
	p.finished.connect(func() -> void:
		p.visible = false
		if not _free.has(p):
			_free.append(p))
	return p


func _setup(p: CPUParticles2D, tex: String, amount: int, life: float, v0: float, v1: float, s0: float, s1: float,
		grav: Vector2, glow: bool) -> void:
	var sheet := tex == "smoke" or tex == "flame"
	p.texture = TEX[tex + "_sheet"] if sheet else TEX[tex]
	p.material = (_sheet_add if glow else _sheet_mix) if sheet else (add_material if glow else null)
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0 if sheet else 0.0
	if p.amount != amount:
		p.amount = amount
	p.lifetime = life
	p.gravity = grav
	p.direction = Vector2.RIGHT
	p.spread = 180.0
	p.initial_velocity_min = v0; p.initial_velocity_max = v1
	p.damping_min = 0.0; p.damping_max = 0.0
	p.angle_min = 0.0; p.angle_max = 360.0
	p.angular_velocity_min = -40.0; p.angular_velocity_max = 40.0
	p.scale_amount_min = maxf(s0, s1) * 0.7; p.scale_amount_max = maxf(s0, s1)
	p.scale_amount_curve = cached_curve(s0, s1)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINT
	p.particle_flag_align_y = false


## Musalsal chalne wala dhuan/mitti (exhaust, dust, aag)
func stream(tex: String, amount: int, life: float, color: Color, v0: float, v1: float,
		grav: Vector2, s0: float, s1: float, glow := false) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.local_coords = false
	_setup(p, tex, amount, life, v0, v1, s0, s1, grav, glow)
	p.spread = 22
	p.color_ramp = cached_ramp("s" + color.to_html(), [color, Color(color, color.a * 0.55), Color(color, 0)])
	return p


func burst(tex: String, pos: Vector2, amount: int, life: float, v0: float, v1: float,
		s0: float, s1: float, grav: Vector2, glow := false) -> CPUParticles2D:
	var p: CPUParticles2D = _free.pop_back() if not _free.is_empty() else _new_particles()
	_setup(p, tex, maxi(roundi(amount * Game.quality()), 1), life, v0, v1, s0, s1, grav, glow)
	p.explosiveness = 0.95
	p.lifetime_randomness = 0.35
	p.color_ramp = null
	p.position = pos
	p.visible = true
	p.restart()
	p.emitting = true
	return p


func _sparks(pos: Vector2, dir: Vector2, spread: float, amount: int, v: float, color := Color(1, 0.6, 0.15)) -> void:
	var s := burst("spark", pos, amount, 0.55, v * 0.3, v, 0.5, 0.1, Vector2(0, 520), true)
	s.direction = dir
	s.spread = spread
	s.angle_max = 0
	s.angular_velocity_min = 0; s.angular_velocity_max = 0
	s.particle_flag_align_y = true
	s.color_ramp = cached_ramp("sparks" + color.to_html(), [Color(1, 0.97, 0.8), color, Color(color.darkened(0.3), 0)])


func _pop(tex: String, pos: Vector2, s0: float, s1: float, t: float, color: Color, glow: bool) -> void:
	var s := Sprite2D.new()
	s.texture = TEX[tex]
	s.position = pos
	s.scale = Vector2.ONE * s0
	s.modulate = color
	if glow:
		s.material = add_material
	_layer.add_child(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2.ONE * s1, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tw.tween_property(s, "modulate:a", 0.0, t).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(s.queue_free)


# ------------------------------------------------------------- GARAM HAWA
const HAZE := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float power = 1.0;
varying float z;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec2 q = UV * vec2(7.0, 5.0) + vec2(0.0, TIME * 3.2);
	vec2 d = vec2(n(q) - 0.5, n(q + 37.0) - 0.5);
	float m = 1.0 - smoothstep(0.25, 0.5, length(UV - 0.5));
	COLOR = vec4(textureLod(screen, SCREEN_UV + d * SCREEN_PIXEL_SIZE * 15.0 * power * m, 0.0).rgb, m * min(power * 3.0, 1.0));
}"""
var _haze_shader: Shader
var _hazes := 0


## Garam hawa jo peeche ki tasveer lehrati hai. Ek waqt mein 3 se zyada nahi (phone par halka)
func heat(pos: Vector2, size: float, seconds: float) -> void:
	if Game.quality() < 0.6:
		return
	if Game.mobile and int(Game.settings.quality) != 2:     # phone par AUTO: halki garam lehar. Screen ko mor dene wala effect sirf HIGH par
		for i in 2:
			_pop("glow", pos + Vector2(randf_range(-0.2, 0.2), -0.15 * i) * size, size / 420.0, size / 210.0, seconds * (0.35 + 0.2 * i), Color(1.0, 0.45, 0.16, 0.16), true)
		return
	if _hazes >= 3:
		return
	if _haze_shader == null:
		_haze_shader = Shader.new()
		_haze_shader.code = HAZE
	var s := Sprite2D.new()
	s.texture = preload("res://assets/fx/glow.png")
	s.material = ShaderMaterial.new()
	s.material.shader = _haze_shader
	s.scale = Vector2(1.0, 1.25) * size / s.texture.get_width()
	s.position = pos
	s.z_index = 2
	_layer.add_child(s)
	_hazes += 1
	s.tree_exited.connect(func() -> void: _hazes -= 1)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position:y", pos.y - size * 0.45, seconds)
	tw.tween_method(func(v: float) -> void: s.material.set_shader_parameter("power", v), 1.0, 0.0, seconds)
	tw.chain().tween_callback(s.queue_free)
