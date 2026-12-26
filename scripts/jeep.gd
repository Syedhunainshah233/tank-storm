class_name Jeep
extends Node2D
## MILITARY CAR: jab madad mein sirf soldiers hon to is mein baith kar aate hain. Soldiers utar jate hain, car wahin khari rehti hai.
## Rocket se tabah hoti hai (phat-ti hai), aur aap ka tank is ke upar se guzre to kuchal jati hai.

const TEX := preload("res://assets/units/jeep.png")
const S := 0.17                                  # tank jitna paimana
const FRONT := 190.0
const REAR := -165.0
const R := 62.0
const SEATS := [Vector2(0, -152), Vector2(-138, -200), Vector2(-226, -200), Vector2(-62, -160)]
const TOP_SPEED := 150.0
const BRAKE := 260.0
signal exploded(j: Jeep)

var terrain: Terrain
var facing := -1
var speed := 0.0
var drive := 0.0
var autopilot := 1.0
var alive := true                                # jal gayi ya kuchli gayi to false
var parked := false
var hp := 34.0
var _fall := 0.0
var _pitch := 0.0
var _pitch_v := 0.0
var _bob := 0.0
var _bob_v := 0.0
var _dust := 0.0
var _seen := -1
var _db := -40.0
var _flat := 0.0
var _parts := {}
var _snd: AudioStreamPlayer


func setup(t: Terrain, x: float) -> void:
	terrain = t
	scale = Vector2(S * facing, S)
	for o: Array in [["back", Rect2(4, 4, 660, 250), Vector2(-330, -320)], ["front", Rect2(700, 4, 660, 250), Vector2(-330, -320)],
			["w0", Rect2(4, 270, 136, 136), Vector2(-68, -68)], ["w1", Rect2(4, 270, 136, 136), Vector2(-68, -68)]]:
		var s := Sprite2D.new()
		s.texture = TEX
		s.centered = false
		s.region_enabled = true
		s.region_rect = o[1]
		s.offset = o[2]
		if o[0] != "back":                       # soldiers (z 1) back aur front ke beech baithte hain
			s.z_index = 2
		add_child(s)
		_parts[o[0]] = s
	_snd = Sfx.looped("engine_drive", self)
	position = Vector2(x, 0.0)
	_place()


## Dono pahiye zameen par: x = beech ki oonchai, y = jhukao
func _ground() -> Vector2:
	if not alive:                                 # pahiye gaye: dhancha zameen par pet ke bal
		return terrain.rest(position.x, -44.0, 44.0)
	var a := terrain.height_at(position.x + FRONT * S * facing)
	var b := terrain.height_at(position.x + REAR * S * facing)
	var mid := terrain.height_at(position.x) - 5.0                # paet zameen mein na dhanse
	return Vector2(minf((a + b) * 0.5, mid + 9.0), atan2((a - b) * facing, (FRONT - REAR) * S))


func _place() -> void:
	var g := _ground()
	position.y = g.x
	rotation = g.y
	_draw_parts()


func seat(i: int) -> Vector2:
	return to_global(SEATS[i % SEATS.size()] + Vector2(0, _bob))


func seat_angle() -> float:
	return rotation + _pitch * facing         # global_rotation nahi: ulti (facing -1) gaari mein woh 180 degree ghoom jata hai


func rock(from: Vector2, force: float) -> void:
	_pitch_v += signf(global_position.x - from.x) * facing * force * 2.2
	_bob_v += force * 500.0


## Tank jaisa: rukne ki jagah dekh kar raftaar
func cruise(left: float, _pace: float) -> void:
	autopilot = clampf(sqrt(BRAKE * 1.2 * maxf(left, 0.0)) / TOP_SPEED, 0.3, 2.6)


func stop_gap() -> float:
	return speed * speed / (2.0 * BRAKE) + 4.0


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var was := speed
	if alive:
		var want := drive * TOP_SPEED * autopilot
		speed = move_toward(speed, want, (BRAKE if absf(want) < absf(speed) else 210.0) * delta)
	else:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	if absf(speed) > 0.5 or terrain.version != _seen or _fall > 0.0:
		_seen = terrain.version
		position.x += speed * delta
		var g := _ground()
		if position.y < g.x - 3.0 and absf(speed) < 30.0:          # neeche ki zameen ur gayi: wazan se girti hai
			_fall += 900.0 * delta
			position.y = minf(position.y + _fall * delta, g.x)
			if position.y >= g.x:
				_bob_v += _fall * 0.9
				Sfx.play("land", position, -9.0, 0.8)
				_fall = 0.0
		else:
			position.y = g.x
			_fall = 0.0
		rotation = lerp_angle(rotation, g.y, 1.0 - exp(-16.0 * delta))
	# suspension
	_pitch_v += (-_pitch * 150.0 - _pitch_v * 9.0 - (speed - was) / delta * facing * 0.012) * delta
	_pitch = clampf(_pitch + _pitch_v * delta, -0.16, 0.16)
	_bob_v += (-_bob * 190.0 - _bob_v * 10.0 + (sin(position.x * 0.16) * 260.0 if absf(speed) > 40.0 else 0.0)) * delta
	_bob = clampf(_bob + _bob_v * delta, -16.0, 20.0)
	for k: String in ["w0", "w1"]:
		(_parts[k] as Sprite2D).rotation += speed * delta * facing / (R * S)
	_draw_parts()
	_dust -= delta
	if absf(speed) > 60.0 and _dust <= 0.0:
		_dust = 0.10
		FX.dust(position + Vector2(REAR * S * facing, -2), 3, terrain.map.dust)
	_db = lerpf(_db, -12.0 if alive and not parked and absf(speed) > 12.0 else -60.0, 1.0 - exp(-5.0 * delta))
	Sfx.tune(_snd, _db, 1.5, global_position)          # raftaar kuch bhi ho, awaz ek level par


func _draw_parts() -> void:
	var k := 1.0 - _flat * 0.55                      # kuchli hui: body neeche dab jati hai
	for n: String in ["back", "front"]:
		var s: Sprite2D = _parts[n]
		s.position = Vector2(0, _bob if alive else _bob + 80.0 * k)
		s.rotation = _pitch
		s.scale.y = k
	_parts.w0.position = Vector2(FRONT, -R)
	_parts.w1.position = Vector2(REAR, -R)


## Sab utar gaye: ab ye maidan ka hissa hai
func park() -> void:
	parked = true
	drive = 0.0
	for n: String in ["front", "w0", "w1"]:
		(_parts[n] as Sprite2D).z_index = 0


func hit_test(p: Vector2) -> bool:
	var q := to_local(p)
	return Rect2(-300, -205, 600, 195).has_point(q) or Rect2(30, -300, 80, 100).has_point(q)


## Dhamake ka asar
func blast(from: Vector2, radius: float, damage: float) -> void:
	var d := global_position.distance_to(from + Vector2(0, 14))
	if d > radius * 1.25:
		return
	var f := 1.0 - d / (radius * 1.3)
	rock(from, 0.4 + f)
	if not alive or not parked:
		return
	hp -= damage * (0.35 + f)
	_parts.front.modulate = Color.WHITE.lerp(Color(0.5, 0.45, 0.4), clampf(1.0 - hp / 34.0, 0.0, 0.8))
	if hp <= 0.0:
		alive = false
		exploded.emit(self)


## Jal kar koyla: pahiye alag, lohe ka dhancha wahin para rehta hai
func burn() -> void:
	alive = false
	for k: String in ["w0", "w1"]:
		if _parts[k].visible:
			FX.fling(_parts[k], terrain, Vector2(randf_range(-60, 60), -120), 0.0, 0.5)
			_parts[k].visible = false
	for n: String in ["back", "front"]:
		_parts[n].modulate = Color(0.2, 0.18, 0.17)
	_flat = 0.45
	_seen = -1
	FX.smolder(position + Vector2(0, -12), 1.0)


## Tank upar se guzar gaya
func crush(side: float) -> void:
	if _flat >= 1.0:
		return
	var fresh := alive
	alive = false
	if fresh:
		for k: String in ["w0", "w1"]:
			FX.fling(_parts[k], terrain, Vector2(side * randf_range(60, 160), -90), 0.0, 0.8)
			_parts[k].visible = false
		FX.sparks(position + Vector2(0, -14), Vector2(side, -0.6), 18, 420.0)
	Sfx.play("part", position, -3.0 if fresh else -8.0, 0.8)
	FX.dust(position, 10, terrain.map.dust)
	FX.shake(0.18)
	_flat = 1.0
	_seen = -1
