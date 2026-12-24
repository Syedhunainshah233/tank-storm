extends CanvasLayer
## Mausam: barf, ret ki aandhi ya raat ki chingariyan

var wind := 0.0
var _p: CPUParticles2D
var _kind := ""


func setup(kind: String) -> void:
	_kind = kind
	layer = 1
	if _p:
		_p.queue_free()
		_p = null
	if kind == "":
		return
	_p = CPUParticles2D.new()
	_p.texture = preload("res://assets/fx/glow.png")
	_p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p.lifetime = 7.0
	_p.preprocess = 7.0
	_p.spread = 12.0
	_p.gravity = Vector2.ZERO
	match kind:
		"snow":
			_p.amount = 110
			_p.scale_amount_min = 0.03; _p.scale_amount_max = 0.09
			_p.color = Color(1, 1, 1, 0.95)
		"sand":
			_p.amount = 70
			_p.lifetime = 3.0
			_p.scale_amount_min = 0.02; _p.scale_amount_max = 0.06
			_p.color = Color(1.0, 0.9, 0.65, 0.7)
		"rain":
			_p.texture = preload("res://assets/fx/drop.png")
			_p.amount = int(230 * Game.quality())
			_p.lifetime = 0.9
			_p.preprocess = 0.9
			_p.spread = 2.0
			_p.particle_flag_align_y = true
			_p.scale_amount_min = 0.35; _p.scale_amount_max = 0.8
			_p.color = Color(0.75, 0.85, 1.0, 0.42)
		"embers":
			_p.amount = 34
			_p.scale_amount_min = 0.03; _p.scale_amount_max = 0.07
			_p.color = Color(1.0, 0.62, 0.25, 0.9)
	add_child(_p)
	_aim(true)


func _process(_delta: float) -> void:
	if _p:
		_aim(false)


func _aim(_first: bool) -> void:
	var s := _p.get_viewport_rect().size
	_p.position = s * 0.5
	_p.emission_rect_extents = s * Vector2(0.75, 0.75)
	match _kind:
		"snow":
			_p.direction = Vector2(wind * 0.012, 1.0).normalized()
			_p.initial_velocity_min = 50.0; _p.initial_velocity_max = 115.0
		"sand":
			_p.direction = Vector2(1.0 if wind >= 0.0 else -1.0, 0.06)
			_p.initial_velocity_min = 140.0 + absf(wind) * 2.0; _p.initial_velocity_max = 300.0 + absf(wind) * 4.0
		"rain":
			_p.position = Vector2(s.x * 0.5 - wind * 2.0, -s.y * 0.1)
			_p.emission_rect_extents = Vector2(s.x * 0.85, s.y * 0.25)
			_p.direction = Vector2(wind * 0.006, 1.0).normalized()
			_p.initial_velocity_min = s.y * 1.15; _p.initial_velocity_max = s.y * 1.6
		"embers":
			_p.direction = Vector2(wind * 0.01, -1.0).normalized()
			_p.initial_velocity_min = 14.0; _p.initial_velocity_max = 46.0
