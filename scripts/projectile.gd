class_name Projectile
extends Node2D
## ROCKET / GOLA. Jagah seedha formula se nikalti hai (p = start + v*t + a*t*t/2),
## isliye FPS kam zyada ho to bhi raasta bilkul smooth aur ek jaisa rehta hai.
## Khaas kaam: homing (nishane ki taraf murna), cluster (5 tukre), ricochet (chhu kar mur jana)

signal landed(pos: Vector2, hit: Node2D)
signal lost
signal split(pos: Vector2, vel: Vector2)
signal grazed(pos: Vector2, tank: Tank, out: Vector2)

const GRAVITY := 520.0
const MAX_SPEED := 1560.0           # power 100 par raftaar
var velocity := Vector2.ZERO
var wind := 0.0
var spec := {}                      # Game.ROCKETS jaisi maloomat
var terrain: Terrain
var targets: Array[Node2D] = []     # tanks, base aur drum
var shooter: Node2D
var seek: Node2D = null             # homing ka nishana
var cluster := false
var bounced := false
var size := 1.0
var whistle := ""
var book: ShotBook = null           # 1 vs 1: is shot ki kitaab (likhna ya parhna)
var number := 0                     # kitaab mein is rocket ka number
var who_is := Callable()            # 1 vs 1: 0 zameen, 1 fire karne wala, 2 saamne wala  <->  tank
var _page := 0                      # kitne waqiat ho chuke
var _when := 0.0
var _start := Vector2.ZERO
var _v0 := Vector2.ZERO
var _pull := 0.0                    # homing ka zor (x)
var _age := 0.0
var _life := 0.0
var _done := false
var _skip: Node2D = null            # jis tank se abhi takra kar mura
var _sprite := Sprite2D.new()
var _glow := Sprite2D.new()
var _trail := Line2D.new()
var _smoke: CPUParticles2D
var _flame: CPUParticles2D
var _whistled := false


func setup(s: Dictionary) -> void:
	spec = s
	size = s.size
	_sprite.texture = s.tex
	if s.has("region"):
		_sprite.region_enabled = true
		_sprite.region_rect = s.region
	_sprite.scale = Vector2.ONE * float(s.get("scale", 0.36)) * size


func _ready() -> void:
	_start = position
	_v0 = velocity
	var hot := Color(spec.get("glow", "ffb45a"))
	_trail.top_level = true
	_trail.width = 9.0 * size
	_trail.gradient = FX.cached_ramp("trail" + hot.to_html(), [Color(hot, 0), Color(hot, 0.4), Color(hot.lightened(0.6), 0.95)])
	_trail.width_curve = FX.cached_curve(0.1, 1.0)
	_trail.material = FX.add_material
	_smoke = FX.stream("smoke", maxi(int(60 * Game.quality()), 20), 1.1, Color(Color(spec.get("smoke", "ebe6db")), 0.55), 2.0, 14.0, Vector2(0, -10), 0.07 * size, 0.30 * size)
	_smoke.spread = 180.0
	_flame = FX.stream("flame", 12, 0.16, Color(hot.lightened(0.25), 0.95), 60.0, 140.0, Vector2.ZERO, 0.13 * size, 0.04 * size, true)
	_flame.spread = 7.0
	_glow.texture = FX.TEX.glow
	_glow.material = FX.add_material
	_glow.modulate = Color(hot, 0.75)
	_glow.scale = Vector2.ONE * 0.55 * size
	add_child(_smoke)
	add_child(_trail)
	add_child(_glow)
	add_child(_flame)
	add_child(_sprite)
	_turn_sprite()


func at(t: float) -> Vector2:
	return _start + _v0 * t + Vector2(wind + _pull, GRAVITY) * 0.5 * t * t


func _turn_sprite() -> void:
	if not bounced:
		_sprite.rotation = velocity.angle()
	_flame.direction = -velocity.normalized()
	_flame.position = -velocity.normalized() * 15.0 * size
	_glow.position = _flame.position


func _process(delta: float) -> void:
	if _done:
		return
	delta = minf(delta, 0.05)
	if book and book.reading:
		_follow(delta)
		return
	var from := _age
	_age += delta
	_life += delta
	var steps := maxi(ceili(at(from).distance_to(at(_age)) / 9.0), 1)
	for i in range(1, steps + 1):
		var t := lerpf(from, _age, float(i) / steps)
		if _check(at(t), lerpf(from, _age, float(i - 1) / steps), t):
			return
	position = at(_age)
	velocity = _v0 + Vector2(wind + _pull, GRAVITY) * _age
	if bounced:                               # chhu kar mura hua rocket ulat pulat hota hai
		_sprite.rotation += 21.0 * delta
	_turn_sprite()
	_trail.add_point(position)
	if _trail.get_point_count() > 11:
		_trail.remove_point(0)
	if seek and _pull == 0.0 and velocity.y > 0.0:
		_steer()
	if cluster and velocity.y > 60.0 and _life > 0.45 and terrain.height_at(position.x) - position.y < 330.0:
		_done = true
		_let_go_smoke()
		if book:
			book.note(number, "s", _life, position, velocity.x, velocity.y)
		split.emit(position, velocity)
		queue_free()
		return
	if whistle != "" and not _whistled and velocity.y > 260.0:
		_whistled = true
		Sfx.play(whistle, position, -7.0, randf_range(0.92, 1.08))


## Jagah aur waqt ko yahin se dobara shuru karna (raasta badalne ke liye)
func _rebase(p: Vector2, v: Vector2) -> void:
	_start = p
	_v0 = v
	_age = 0.0
	position = p
	velocity = v


## Homing: girte waqt target qareeb ho to halka sa us ki taraf murna
func _steer() -> void:
	if not is_instance_valid(seek) or not seek.get("alive"):
		seek = null
		return
	var goal: Vector2 = seek.global_position + Vector2(0, -28)
	var fall := goal.y - position.y
	if fall < 70.0 or fall > 700.0:
		return
	var t := (-velocity.y + sqrt(velocity.y * velocity.y + 2.0 * GRAVITY * fall)) / GRAVITY
	var miss := goal.x - (position.x + velocity.x * t + 0.5 * wind * t * t)
	if absf(miss) > 330.0:
		return
	var need := 2.0 * miss / (t * t)
	_rebase(position, velocity)
	_pull = clampf(need, -520.0, 520.0)
	if _pull == 0.0:
		_pull = 0.01
	if absf(miss) > 25.0:
		Sfx.play("steer", position, -4.0)
		FX.sparks(position, Vector2(-signf(miss), 0), 8, 260.0, Color(spec.get("glow", "ffb45a")))


func _check(p: Vector2, t0: float, t1: float) -> bool:
	_when = _life - _age + t1
	for n in targets:
		if not is_instance_valid(n) or (n == shooter and _life < 0.35) or (n == _skip and _age < 0.6):
			continue
		if not n.hit_test(p):
			continue
		if n is Tank and n.alive and not bounced and (spec.get("fx", "fire") != "plasma" or Game.TANKS[n.skin].id == "tiger"):
			var out: Vector2 = n.graze(p, (at(t1) - at(t0)).normalized())
			if out != Vector2.ZERO:
				_ricochet(p, out, n)
				return true
		_finish(p, n)
		return true
	if p.x < Terrain.X0 + 200.0 or p.x > Terrain.width + Terrain.PAD - 200.0:
		_leave()
		return true
	if p.y >= terrain.height_at(p.x):
		for k in 8:                            # bilkul zameen ki satah dhoondna
			var m := (t0 + t1) * 0.5
			var q := at(m)
			if q.y >= terrain.height_at(q.x): t1 = m
			else: t0 = m
		_finish(at(t1), null)
		return true
	return false


## Tank ko sirf chhua: phata nahi, chingariyan de kar mur gaya
func _ricochet(p: Vector2, out: Vector2, tank: Tank) -> void:
	if book and not book.reading:
		book.note(number, "g", _when, p, out.x, out.y)
	bounced = true
	cluster = false
	seek = null
	_pull = 0.0
	_skip = tank
	_whistled = true
	_rebase(p + out * 4.0, out * clampf(velocity.length() * 0.62, 300.0, 640.0))
	_trail.clear_points()
	_trail.width *= 0.6
	_flame.emitting = false
	grazed.emit(p, tank, out)


func _finish(p: Vector2, hit: Node2D) -> void:
	if book and not book.reading:
		book.note(number, "l", _when, p, who_is.call(hit))
	_done = true
	position = p
	_let_go_smoke()
	landed.emit(p, hit)
	queue_free()


## Maidan se bahar nikal gaya
func _leave() -> void:
	if book and not book.reading:
		book.note(number, "x", _when, position)
	_done = true
	_let_go_smoke()
	lost.emit()
	queue_free()


## 1 VS 1, doosre phone ka rocket: raasta wohi formula, magar girna / murna / khulna kitaab se.
## Kitaab abhi raaste mein ho aur rocket kisi se takrane wala ho to ek lamha hawa mein rukta hai
func _follow(delta: float) -> void:
	var e := book.event(number, _page)
	var left := INF if e.is_empty() else float(e[2]) - _life
	if left > delta:
		if e.is_empty():
			if book.closed:                       # kitaab poori hai magar is ka zikr nahi: chup chaap ghayab
				_leave()
				return
			var p := at(_age + delta)
			if p.y >= terrain.height_at(p.x) - 4.0 or p.x < Terrain.X0 + 200.0 or p.x > Terrain.width + Terrain.PAD - 200.0 \
					or cluster and velocity.y > 60.0 and _life > 0.45 and terrain.height_at(position.x) - position.y < 330.0 \
					or targets.any(func(n: Node2D) -> bool: return is_instance_valid(n) and (n != shooter or _life > 0.35) and n != _skip and n.hit_test(p)):
				return
		_age += delta
		_life += delta
		position = at(_age)
		velocity = _v0 + Vector2(wind + _pull, GRAVITY) * _age
		if left < 0.2:                                 # zara sa farq ho to aakhri lamhe mein milta jata hai
			position = position.lerp(Vector2(e[3], e[4]), pow(1.0 - left / 0.2, 2.0))
		if bounced:
			_sprite.rotation += 21.0 * delta
		_turn_sprite()
		_trail.add_point(position)
		if _trail.get_point_count() > 11:
			_trail.remove_point(0)
		if seek and _pull == 0.0 and velocity.y > 0.0:
			_steer()
		if whistle != "" and not _whistled and velocity.y > 260.0:
			_whistled = true
			Sfx.play(whistle, position, -7.0, randf_range(0.92, 1.08))
		return
	_page += 1
	_life = float(e[2])
	book.now = e
	var p := Vector2(e[3], e[4])
	match String(e[1]):
		"g":
			var tank: Tank = who_is.call(int(e[7][0][0]) if not e[7].is_empty() else 2)
			_ricochet(p, Vector2(e[5], e[6]).normalized(), tank)
		"s":
			_done = true
			position = p
			_let_go_smoke()
			split.emit(p, Vector2(e[5], e[6]))
			queue_free()
		"x":
			_leave()
		_:
			_finish(p, who_is.call(int(e[5])))


## Gola khatam ho to dhuan ek dum ghayab na ho, hawa mein reh kar mite
func _let_go_smoke() -> void:
	_smoke.emitting = false
	FX.adopt(_smoke, 1.3)
