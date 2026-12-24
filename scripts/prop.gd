class_name Prop
extends Sprite2D
## Darakht, pathar, drum: hawa mein jhoomte hain, dhamake se girte ya ud jate hain.

var kind := "tree"
var terrain: Terrain
var tall := true                   # darakht (gir sakta hai)
var solid := false                 # drum (gola isse takrata hai)
var _state := 0                    # 0 khara, 1 gir raha, 2 gir chuka, 3 hawa mein
var _spin := 0.0
var _vel := Vector2.ZERO
var _fall_v := 0.0
var _time := randf() * 9.0
var _life := 5.0
var _sway := 0.02
var _seen := -1
var _rest := Vector2.ZERO
var _foot := 8.0                   # neeche se kitna chaura (/ 2)
var _lie := false                  # pathar, bori, drum: dhalan ke sath jhukte hain. Darakht seedha rehta hai
signal exploded(p: Prop)

const FOOT := {"rock": 62.0, "rock_desert": 62.0, "rock_snow": 62.0, "sandbags": 78.0, "bush": 52.0, "barrel": 30.0, "sign": 7.0, "tree": 20.0, "dead_tree": 19.0, "cactus": 20.0}
const SIZE := {"tree": 0.52, "pine": 0.56, "pine_snow": 0.56, "cactus": 0.46, "dead_tree": 0.5, "bush": 0.42,
	"rock": 0.42, "rock_desert": 0.42, "rock_snow": 0.42, "barrel": 0.40, "sandbags": 0.42, "sign": 0.42}


func setup(k: String, t: Terrain, x: float, grow := 1.0) -> void:
	kind = k
	terrain = t
	texture = load("res://assets/props/%s.png" % k)
	centered = false
	offset = Vector2(-texture.get_width() * 0.5, -texture.get_height() + 6.0)
	scale = Vector2.ONE * SIZE[k] * grow
	tall = k in ["tree", "pine", "pine_snow", "cactus", "dead_tree"]
	solid = k == "barrel"
	_sway = 0.022 if k in ["tree", "pine", "pine_snow"] else (0.012 if k == "bush" else 0.0)
	_foot = FOOT.get(k, 14.0) * scale.x
	_lie = k.begins_with("rock") or k in ["sandbags", "bush", "barrel"]
	var r := t.rest(x, -_foot, _foot, 1.0 if _lie else 0.0)
	position = Vector2(x, r.x + 2.0)
	rotation = r.y
	flip_h = randf() < 0.5 and k != "sign"


func top() -> float:
	return texture.get_height() * scale.y


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if _state == 3:
		_vel.y += 700.0 * delta
		position += _vel * delta
		rotation += _spin * delta
		var g := terrain.height_at(position.x)
		if position.y > g and _vel.y > 0.0:
			position.y = g
			_vel = Vector2(_vel.x * 0.55, -_vel.y * 0.3)
			_spin *= 0.5
			if absf(_vel.y) < 40.0:
				_state = 2
		return
	# zameen dhanse to neeche girna
	if _seen != terrain.version:             # zameen badli ho tabhi dobara naapna
		_seen = terrain.version
		_rest = terrain.rest(position.x, -_foot, _foot, 1.0 if _lie else 0.0)
	var ground := _rest.x + 2.0
	if _lie and _state == 0:
		rotation = lerp_angle(rotation, _rest.y, 1.0 - exp(-14.0 * delta))
	if position.y < ground - 2.0:
		_fall_v += 900.0 * delta
		position.y = minf(position.y + _fall_v * delta, ground)
	else:
		position.y = ground
		_fall_v = 0.0
	if _state == 0 and _sway > 0.0:
		rotation = sin(_time * 1.6 + position.x * 0.01) * _sway + terrain.wind * 0.0004
	elif _state == 1:
		_spin += signf(_spin) * (0.6 + absf(sin(rotation)) * 9.0) * delta
		rotation += _spin * delta
		var lean := atan2(terrain.height_at(position.x + 40.0) - terrain.height_at(position.x - 40.0), 80.0)
		var stop := signf(_spin) * deg_to_rad(86.0) + lean
		if (rotation - stop) * signf(_spin) >= 0.0:
			rotation = stop
			_state = 2
			FX.dust(position + Vector2(signf(_spin) * top() * 0.5, -4), 10, terrain.map.dust)
	elif _state == 2:
		_life -= delta
		modulate.a = clampf(_life, 0.0, 1.0)
		if _life <= 0.0:
			queue_free()


## Tank ne takkar maari: darakht gir jata hai
func push(side: float) -> void:
	if _state != 0 or not (tall or kind == "sign"):
		return
	_state = 1
	_spin = side * 0.8
	Sfx.play("tree", global_position, -5.0, randf_range(0.9, 1.15))


## Dhamake ka asar
func blast(from: Vector2, radius: float) -> void:
	var d := global_position.distance_to(from)
	if _state == 3 or d > radius * 2.1:
		return
	if kind == "barrel":
		if d < radius * 1.3 and solid:
			solid = false
			exploded.emit(self)
		return
	var side := 1.0 if global_position.x >= from.x else -1.0
	if d < radius * 0.95 and kind != "rock" and kind != "rock_snow" and kind != "rock_desert":
		_state = 3
		_vel = (global_position - from + Vector2(0, -60)).normalized() * randf_range(280.0, 460.0) + Vector2(0, -180)
		_spin = side * randf_range(3.0, 8.0)
		_life = 3.0
		modulate = Color(0.5, 0.45, 0.42)
		if tall:
			Sfx.play("tree", global_position, -6.0, randf_range(1.0, 1.25))
	elif tall and _state == 0:
		push(side)


func hit_test(p: Vector2) -> bool:
	return solid and _state == 0 and absf(p.x - global_position.x) < 17.0 and p.y > global_position.y - 42.0
