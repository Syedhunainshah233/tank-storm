class_name BaseWeapon
extends Node2D
## BASE KE HATHYAR: machine gun, cannon, howitzer, flak, missile, mortar, tesla, giant gun

const ATLAS := preload("res://assets/units/weapons.png")
## angle = kitna upar uthta hai, shell = kaisa gola (khaali = goliyan ya bijli)
const KINDS := {
	"hmg": {"muzzle": Vector2(97, -1), "angle": 6.0, "shots": 6, "damage": 5.0, "sound": "hmg"},
	"cannon": {"muzzle": Vector2(158, 0), "angle": 40.0, "shots": 1, "damage": 15.0, "sound": "fire_ranger", "size": 1.0, "id": "ranger"},
	"howitzer": {"muzzle": Vector2(150, 0), "angle": 57.0, "shots": 1, "damage": 17.0, "sound": "fire_iron", "size": 1.15, "id": "iron"},
	"flak": {"muzzle": Vector2(118, 0), "angle": 44.0, "shots": 2, "damage": 7.5, "sound": "fire_viper", "size": 0.75, "id": "viper"},
	"sam": {"muzzle": Vector2(78, -9), "angle": 52.0, "shots": 3, "damage": 6.5, "sound": "rpg", "size": 0.8, "id": "titan"},
	"mortar": {"muzzle": Vector2(54, 0), "angle": 68.0, "shots": 1, "damage": 11.0, "sound": "mortar", "size": 0.85, "id": "viper"},
	"tesla": {"muzzle": Vector2(0, -86), "angle": 0.0, "shots": 1, "damage": 9.0, "sound": "tesla"},
	"giant": {"muzzle": Vector2(268, 0), "angle": 42.0, "shots": 1, "damage": 24.0, "sound": "fire_iron", "size": 1.6, "id": "iron"},
}
var kind := "cannon"
var alive := true
var elevation := 0.0                 # degree
var want := 0.0
var _kick := 0.0
var _mount := Sprite2D.new()
var _barrel := Sprite2D.new()
var _glow: Sprite2D


func setup(k: String) -> void:
	kind = k
	for pair: Array in [[_mount, "_m"], [_barrel, "_b"]]:
		var r: Array = UnitArt.GUNS[k + pair[1]]
		var s: Sprite2D = pair[0]
		s.texture = ATLAS
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.offset = Vector2(r[4], r[5])
		s.scale = Vector2.ONE * 0.5
	if k == "hmg" or k == "tesla":
		add_child(_mount)
		add_child(_barrel)
	else:
		add_child(_barrel)
		add_child(_mount)
	scale.x = -1.0                      # base hamesha baayein (player ki taraf) dekhta hai
	elevation = KINDS[k].angle * 0.3
	want = elevation
	if k == "tesla":
		_glow = Sprite2D.new()
		_glow.texture = FX.TEX.glow
		_glow.material = FX.add_material
		_glow.position = Vector2(0, -86)
		_glow.modulate = Color(0.4, 0.9, 1.0, 0.6)
		add_child(_glow)


func _process(delta: float) -> void:
	elevation = move_toward(elevation, want, 46.0 * delta)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-6.0 * delta))
	_barrel.rotation = -deg_to_rad(elevation)
	_barrel.position = Vector2.from_angle(_barrel.rotation) * -_kick * (9.0 if kind != "hmg" else 3.0)
	if _glow:
		_glow.scale = Vector2.ONE * (0.7 + 0.12 * sin(Time.get_ticks_msec() * 0.02) + _kick * 2.0)


func dir() -> Vector2:
	return Vector2(-cos(deg_to_rad(elevation)), -sin(deg_to_rad(elevation)))


func muzzle() -> Vector2:
	if kind == "tesla":
		return to_global(Vector2(0, -86))
	return _barrel.to_global(KINDS[kind].muzzle * 2.0)


func recoil() -> void:
	_kick = 1.0
	if kind == "hmg":
		FX.small_flash(muzzle(), dir(), 0.5)
	elif kind != "tesla":
		FX._flash_parts(muzzle(), dir(), KINDS[kind].size * 0.8, Color("ffb45a"))
		FX.shake(0.14 * KINDS[kind].size)


func parts() -> Array[Sprite2D]:
	return [_barrel, _mount]
