extends Camera2D
## Camera: naram chalta hai, zoom hota hai, dhamake par hilta hai.

const LEFT := Terrain.X0 + 60.0
var want_pos := Vector2(1500, 480)
var want_zoom := 0.8
var smooth := 3.5
var _trauma := 0.0
var _time := 0.0
var _z := 0.8
var _punch := 0.0


func _ready() -> void:
	process_priority = 100                 # gole aur tank ke BAAD chale, warna tasveer kaanpti hai
	_z = zoom.x


## Ek chhota sa zoom jhatka (ricochet, aakhri dhamaka)
func punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func shake(amount: float) -> void:
	if Game.settings.shake:
		_trauma = minf(_trauma + amount, 1.0)


func look_at_point(p: Vector2, z: float, s := 3.5) -> void:
	want_pos = p
	want_zoom = z
	smooth = s


## Fauran wahan pohanch jana
func jump(p: Vector2, z: float) -> void:
	look_at_point(p, z)
	_z = z
	zoom = Vector2.ONE * z
	position = _inside(p, z)


func _inside(p: Vector2, z: float) -> Vector2:
	var half := get_viewport_rect().size / z * 0.5
	var lo := LEFT + half.x
	var hi := Terrain.width + Terrain.PAD - 60.0 - half.x
	p.x = (lo + hi) * 0.5 if lo > hi else clampf(p.x, lo, hi)
	p.y = minf(p.y, Terrain.BASE + 1150.0 - half.y)
	return p


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	var k := 1.0 - exp(-smooth * delta)
	_z = exp(lerpf(log(_z), log(want_zoom), k))
	_punch = lerpf(_punch, 0.0, 1.0 - exp(-5.0 * delta))
	zoom = Vector2.ONE * _z * (1.0 + _punch)
	position = _inside(position.lerp(want_pos, k), _z)
	_trauma = maxf(_trauma - delta * 1.35, 0.0)
	# random jhatke nahi, balke naram lehr: aankh ko lag nahi lagta
	var s := _trauma * _trauma
	offset = Vector2(sin(_time * 47.0) + sin(_time * 31.0 + 1.3), sin(_time * 53.0 + 0.7) + sin(_time * 37.0)) * 9.0 * s / _z
	rotation = 0.0
