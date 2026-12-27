class_name Tank
extends Node2D
## TANK: har hissa alag node hai aur alag hilta hai.
##   Tracks (chain) -> Wheels (pahiye) -> Body (skirts, engine, nose) -> TurretPivot -> GunPivot -> Barrel
## dress(tank, parts) = kaunsa tank aur kaunse upgrade parts lage hain
## Bahar se yeh cheezen set karein: drive, elevation, power  aur  fire_kick()

signal died
signal hurt(amount: float)          # manfi = theek hua
signal limit_hit

@export_range(0, 9) var skin := 0
@export var facing := 1             # 1 = daayein dekh raha, -1 = baayein

# ---- yeh numbers badal kar tank ka feel badlein ----
const BASE_SPEED := 125.0
const ACCEL := 175.0                 # bhaari: raftaar ahista banti hai
const WEIGHT := {"storm": 1.7, "ranger": 1.0, "dune": 0.78, "frost": 1.05, "iron": 1.32, "volt": 1.05, "inferno": 1.1, "viper": 0.92, "titan": 1.45, "tsunami": 1.15, "phantom": 1.0, "tiger": 1.6}
const MIN_ELEV := -4.0
const MAX_ELEV := 80.0
const GRAVITY := 470.0
const BRAKE := 380.0                 # drive chhorne par kitni jaldi rukta hai
const TRACK := 50.0                  # chain zameen par kitni door tak lagi hai (/ 2)
const SPRING := 900.0                # suspension ka zor
const DAMP := 58.0
var GUN := Vector2(100.0, -344.0)    # barrel ka jor (rig ke andar)

var terrain: Terrain = null         # null = seedha farsh (garage)
var treadmill := false              # true = jagah par khare khare chale
var drive := 0.0                    # -1 baayein, +1 daayein
var elevation := 25.0
var power := 60.0
var max_hp := 100.0
var hp := 100.0
var max_fuel := 100.0
var fuel := 100.0
var max_speed := BASE_SPEED
var damage := 1.0
var aim := 1.0                      # nishane ki line kitni lambi
var block := 0.0                    # armour kitna nuqsaan rokta hai
var grip := 1.0                     # pahiye aur chain kitne mazboot
var alive := true
var explode := 0.0                  # 0 = jura hua, 1 = parts alag alag
var limits := Vector2(-INF, INF)    # kahan se kahan tak chal sakta hai
var engine_volume := 0.0
var bounce := 0.0                    # 100 mein se itne rocket takra kar mur jate hain (TIGER 60, STORM MARK 1 90)
var mass := 1.0                      # is tank ka wazan (1 = aam)
var slowed := 0                     # pahiye zakhmi: itni bari tak dheema
var cracked := false                # armour toot gaya: agla waar zyada lagta hai
var _note := Vector2(0.82, 0.75)      # engine aur chain ka sur (pitch)
var _heard := 0.0                   # engine ki awaz ki raftaar (ahista badalti hai)
var crew: Crew                      # turret ka commander
var hot := 0.0                      # barrel ki garmi: fire par 1, phir ahista thandi
var on := {}                        # laga hua part: {"engine": 2, ...}
var hurts: TankDamage
var error := 9.0                    # dushman: nishane ki ghalti (har bari kam)
var foe_name := ""
var killer := "ranger"              # kis rocket ne maara: tabahi ki awaz usi ki
var end: TankEnd = null             # tabahi ka lamba manzar chal raha hai (ya us ka malba para hai)
var airborne := false               # parachute par: zameen se nahi chipakta
var bend := 0.0                     # barrel kitna mura hua (degree)
var burn_turns := 0                 # napalm: kitni bari aur jalega
var burn_damage := 0.0
var frozen := false                 # cryo: is bari tank bohat dheema
var jammed := false                 # EMP: is bari nishane ki line kharab
var last_side := 1.0
var autopilot := 1.0                # 1 se zyada = aage ke ilaqe tak tez safar (fuel aur had nahi lagti)

var speed := 0.0
var fall_speed := 0.0               # upar neeche ki raftaar (neeche = musbat)
var in_air := 0.0                    # kitni der se hawa mein hai (0 = zameen par)
var _spin := 0.0                     # hawa mein ghoomne ki raftaar
var _rush := 0.0                     # chalte chalte raftaar banti hai: 0 -> 1
var _vx := 0.0
var _asleep := false
var _sleep_x := 0.0
var _seen := -1
var _time := 0.0
var _pitch := 0.0                   # body ka jhatka (spring)
var _pitch_v := 0.0
var _bob := 0.0
var _bob_v := 0.0
var _antenna := 0.0
var _antenna_v := 0.0
var _lean := 0.0                    # pahiye girne par tank ek taraf jhukta hai
var _drop := 0.0
var _since_fire := 9.0              # recoil isi waqt se nikalta hai
var _kick := 1.0
var _flip := 1.0
var _roll := 0.0
var _base := {}
var _stock := {}                     # har hisse ki aam jagah
var lay := {}                        # is tank ka apna dhancha (LAY), khaali = aam
var _sixth: Sprite2D                 # STORM MARK 1 ka chhata pahiya
var _shaped := ""
var _last_elev := 25.0
var _servo := 0.0
var _at_limit := false
var _db := [-60.0, -60.0, -60.0, -60.0]
var _sound_wait := 0.0
var _spark_wait := 0.0
var _pop_wait := 3.0
var _tint := Color.WHITE
var _flash: Tween = null            # goli lagne par chamak
var _art := {}
var _parts := {}                    # naam -> Sprite2D
var _exhaust: CPUParticles2D
var _dust: CPUParticles2D
var _smoke: CPUParticles2D          # zakhmi engine ka dhuan
var _fire: CPUParticles2D           # jalta engine ya napalm
var _jet: CPUParticles2D            # turbine / fusion engine ki aag
var _idle: AudioStreamPlayer
var _drive_snd: AudioStreamPlayer
var _track_snd: AudioStreamPlayer
var _servo_snd: AudioStreamPlayer
var _fire_snd: AudioStreamPlayer

@onready var rig: Node2D = $Rig
@onready var tracks: Node2D = $Rig/Tracks
@onready var body: Node2D = $Rig/Body
@onready var turret_pivot: Node2D = $Rig/Body/TurretPivot
@onready var gun: Node2D = $Rig/Body/TurretPivot/GunPivot
@onready var barrel: Sprite2D = $Rig/Body/TurretPivot/GunPivot/Barrel
@onready var muzzle: Marker2D = $Rig/Body/TurretPivot/GunPivot/Barrel/Muzzle
@onready var antenna: Sprite2D = $Rig/Body/TurretPivot/Antenna
@onready var exhaust_point: Marker2D = $Rig/Body/Exhaust
@onready var road_wheels: Array[Sprite2D] = [$Rig/Wheels/Wheel1, $Rig/Wheels/Wheel2,
		$Rig/Wheels/Wheel3, $Rig/Wheels/Wheel4, $Rig/Wheels/Wheel5]
@onready var sprocket: Sprite2D = $Rig/Wheels/Sprocket
@onready var idler: Sprite2D = $Rig/Wheels/Idler

## Node -> atlas mein hissa.  %d ki jagah lage hue part ka number (0 = stock) aata hai
const ART := {
	"Chassis": ["chassis", ""], "Sprocket": ["sprocket", ""], "Idler": ["idler", ""], "Antenna": ["antenna", ""], "Basket": ["basket", ""],
	"Barrel": ["bar_%d", "barrel"], "Mantlet": ["mantlet", ""], "Cupola": ["cupola", ""], "Scope": ["scope", ""], "Turret": ["turret", ""],
	"Top": ["top_%d", "turret"], "Dish": ["dish", ""], "Launch": ["launch", ""], "MudR": ["mud_r", ""], "Hull": ["hull", ""], "MudF": ["mud_f", ""],
	"Engine": ["eng_%d", "engine"], "Fuel": ["fuel_%d", "fuel"], "Box": ["box", ""], "Spade": ["spade", ""], "Headlight": ["headlight", ""], "Nose": ["nose_%d", "armor"],
	"Wheel1": ["wheel_%d", "tracks"], "Wheel2": ["wheel_%d", "tracks"], "Wheel3": ["wheel_%d", "tracks"], "Wheel4": ["wheel_%d", "tracks"], "Wheel5": ["wheel_%d", "tracks"],
	"Skirt1": ["sk%d_0", "armor"], "Skirt2": ["sk%d_1", "armor"], "Skirt3": ["sk%d_2", "armor"], "Skirt4": ["sk%d_3", "armor"], "Skirt5": ["sk%d_4", "armor"],
}
## Jin parts ka jor (hinge) apni jagah par hai: gen3.py se
const HINGE := {"MudR": Vector2(-464, -220), "MudF": Vector2(420, -220), "Engine": Vector2(-360, -284), "Fuel": Vector2(-500, -200), "Nose": Vector2(200, -276),
	"Skirt1": Vector2(-392, -194), "Skirt2": Vector2(-228, -194), "Skirt3": Vector2(-64, -194), "Skirt4": Vector2(100, -194), "Skirt5": Vector2(264, -194)}
const FUEL_ART := "res://assets/tanks/fuel.png"
## Jis tank ka dhancha alag hai: pahiye, barrel ka jor, commander ka darwaza, soldiers ki seat, chot ki jagahein
const LAY := {"storm": {"GunPivot": Vector2(268, 1), "Antenna": Vector2(-193, -95), "Idler": Vector2(409, -121), "Sprocket": Vector2(-402, -123), "Dish": Vector2(-108, -148),
	"wheels": [-290.0, -179.0, -68.0, 43.0, 153.0, 290.0], "wy": -62.0, "r": 47.5, "ri": 45.0, "rs": 57.0, "top": -181.0, "crew": Vector2(69, 87), "fuel": Vector2(-44, 12),
	"seats": [Vector2(-348, -243), Vector2(290, -205), Vector2(-430, -243), Vector2(376, -197), Vector2(-186, -347), Vector2(180, -322)],
	"exhaust": [Vector2(-505, -72), Vector2(-522, -52), Vector2(-528, -50), Vector2(-538, -56), Vector2(-556, -100), Vector2(-538, -62)],
	"zones": [Rect2(-56, -64, 98, 26), Rect2(-86, -46, 40, 20), Rect2(-83, -43, 170, 25), Rect2(-72, -21, 142, 23)],
	"eyes": [Vector2(462, -188), Vector2(66, -372)]}}
const ZONES := [Rect2(-48, -74, 82, 30), Rect2(-90, -52, 44, 26), Rect2(-84, -50, 168, 28), Rect2(-74, -23, 148, 25)]
const EXHAUST := [Vector2(-490, -96), Vector2(-520, -90), Vector2(-522, -92), Vector2(-534, -98), Vector2(-552, -150), Vector2(-534, -108)]
## Garage ke "exploded view" mein har hissa kis taraf khulega
const EXPLODE_DIR := {
	"Chassis": Vector2(0, -20), "Tracks": Vector2(0, 150), "Wheels": Vector2(0, 20),
	"Body": Vector2(0, -110), "TurretPivot": Vector2(-10, -130), "GunPivot": Vector2(110, 0),
	"Barrel": Vector2(110, 0), "Antenna": Vector2(-90, -20), "Engine": Vector2(-130, -20), "Fuel": Vector2(-130, 60), "Nose": Vector2(120, 0),
	"Top": Vector2(0, -90), "Dish": Vector2(0, -90), "Skirt1": Vector2(-24, 62), "Skirt2": Vector2(-12, 62), "Skirt3": Vector2(0, 62),
	"Skirt4": Vector2(12, 62), "Skirt5": Vector2(24, 62),
}


func _ready() -> void:
	for n: Node in rig.find_children("*", "Node2D", true, false):
		_base[n] = (n as Node2D).position
		if n is Sprite2D:
			_parts[String(n.name)] = n
	_stock = _base.duplicate()
	hurts = TankDamage.new(self)
	_flip = facing
	_time = randf() * 10.0
	_make_particles()
	dress(skin, {})
	_idle = Sfx.looped("engine_idle", self)
	_drive_snd = Sfx.looped("engine_drive", self)
	_track_snd = Sfx.looped("tracks", self)
	_servo_snd = Sfx.looped("turret", self)


func part(n: String) -> Sprite2D:
	return _parts[n]


## Tank ka model aur upgrade parts lagana. Purana nuqsaan bhi saaf ho jata hai.
func dress(which: int, with_parts: Dictionary) -> void:
	skin = which
	on = with_parts.duplicate()
	mass = WEIGHT.get(Game.TANKS[which].id, 1.0)
	if crew == null:
		crew = Crew.new()
		turret_pivot.add_child(crew)
		turret_pivot.move_child(crew, 0)
		crew.setup(self, "olive" if facing > 0 else "red")
	var id: String = Game.TANKS[which].id
	var atlas: Texture2D = load("res://assets/tanks/%s.png" % id)
	_art = TankArt.PARTS[id]
	_shape(id)
	hurts.reset()
	bend = 0.0
	for n: String in ART:
		var s: Sprite2D = _parts[n]
		var slot: String = ART[n][1]
		var tier := int(on.get(slot, 0)) if slot != "" else 0
		var key: String = ART[n][0]
		if key.contains("%d"):
			key = key % tier
		var art: Dictionary = TankArt.FUEL if slot == "fuel" else _art       # fuel ke hisse sab tanks ke ek hi hain
		s.visible = art.has(key) and not (n == "Fuel" and tier == 0 and not lay.is_empty()) and not (n == "Dish" and int(on.get("turret", 0)) != 3)
		if not s.visible:
			continue
		var r: Array = art[key]
		var hinge: Vector2 = HINGE.get(n, Vector2.ZERO)
		s.texture = load(FUEL_ART) if slot == "fuel" else atlas
		s.region_rect = Rect2(r[0], r[1], r[2], r[3])
		s.offset = Vector2(r[4], r[5]) - hinge + (lay.get("fuel", Vector2.ZERO) if slot == "fuel" else Vector2.ZERO)
		s.rotation = 0.0
		s.scale = Vector2.ONE
	muzzle.position.x = TankArt.MUZZLE[id][int(on.get("barrel", 0))]
	exhaust_point.position = lay.get("exhaust", EXHAUST)[int(on.get("engine", 0))]
	if _sixth and not lay.is_empty():
		var w := road_wheels[4]
		_sixth.visible = true
		_sixth.texture = w.texture
		_sixth.region_rect = w.region_rect
		_sixth.offset = w.offset
		_sixth.rotation = 0.0
		_sixth.scale = Vector2.ONE
		_sixth.material = null
	var l: Array = _art["link_%d" % int(on.get("tracks", 0))]
	tracks.atlas = atlas
	tracks.region = Rect2(l[0], l[1], l[2], l[3])
	tracks.reset()
	tracks.queue_redraw()
	if _jet:
		var tier := int(on.get("engine", 0))
		_jet.visible = tier >= 4
		var glow := Color("ff9a3c") if tier == 4 else Color(Game.ROCKETS[id].glow)
		_jet.color_ramp = FX.cached_ramp("enginejet" + glow.to_html(), [Color(glow.lightened(0.5), 0.9), Color(glow, 0.6), Color(glow, 0)])


## Tank ka dhancha: aam tank ka, ya LAY mein likha hua
func _shape(id: String) -> void:
	lay = LAY.get(id, {})
	if _shaped != id:                       # repair par nahi: 1 VS 1 mein yeh number alag hai
		bounce = {"tiger": 0.6, "storm": 0.9}.get(id, 0.0)
		_shaped = id
	for n: Node2D in _stock:
		_base[n] = _stock[n]
	for n: String in ["GunPivot", "Antenna", "Idler", "Sprocket", "Dish"]:
		if lay.has(n):
			_base[gun if n == "GunPivot" else _parts[n]] = lay[n]
	if _sixth == null and not lay.is_empty():
		_sixth = road_wheels[4].duplicate()
		road_wheels[4].add_sibling(_sixth)
	if _sixth:
		road_wheels.resize(5)
		_sixth.visible = false
		if not lay.is_empty():
			road_wheels.append(_sixth)
			for i in 6:
				_base[road_wheels[i]] = Vector2(lay.wheels[i], lay.wy)
	for n: Node2D in [gun, antenna, idler, sprocket, _parts["Dish"]] + road_wheels:
		n.position = _base[n]
	GUN = Vector2(-40, -280) + _base[gun]
	crew.position = lay.get("crew", Vector2.ZERO)


func set_stats(s: Dictionary) -> void:
	max_hp = s.hp
	hp = max_hp
	damage = s.damage
	max_speed = BASE_SPEED * s.speed
	max_fuel = 100.0 * s.fuel
	fuel = max_fuel
	aim = s.get("aim", 1.0)
	block = s.get("block", 0.0)
	grip = s.get("grip", 1.0)


func rocket() -> Dictionary:
	return Game.rocket_of(skin)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if alive:
		_move(delta)
	else:
		speed = move_toward(speed, 0.0, 200.0 * delta)
	_stick_to_ground(delta)
	_animate(delta)


# ------------------------------------------------------------- CHALNA
## Nuqsaan ka asar: kharab engine, gire hue pahiye, tooti chain
func speed_factor() -> float:
	var k := 1.0 - 0.05 * hurts.at("engine")
	k *= 1.0 - 0.09 * hurts.wheels_lost()
	if tracks.snapped:
		k *= 0.5
	if frozen:                              # baraf: hil nahi sakta (fire kar sakta hai)
		return 0.0
	if slowed > 0:
		k *= 0.5
	return maxf(k, 0.18)


func elevation_factor() -> float:
	return 0.45 if hurts.stage("turret") >= 10 else (0.7 if hurts.stage("turret") >= 7 else 1.0)


## Barrel ka muh toot jaye to gola kamzor
func fire_power() -> float:
	return damage * (0.8 if hurts.gone.has("muzzle") else 1.0)


func _move(delta: float) -> void:
	var fast := autopilot > 1.0
	var want := drive * max_speed * speed_factor() if fuel > 0.0 or treadmill else 0.0
	if fast:
		want = drive * BASE_SPEED * autopilot
	if terrain and want != 0.0:                 # charhai par dheema, dhalan par tez
		want *= clampf(1.0 - sin(rotation) * -signf(want) * (0.8 / grip), 0.45, 1.5)
	var old := speed
	# chalte raho to raftaar banti jati hai (1.75 guna tak), rukne par toot jati hai
	if want == 0.0 or signf(want) != signf(speed):
		_rush = 0.0
	else:
		_rush = minf(_rush + delta / 1.7, 1.0)
	if not fast:
		want *= 1.0 + 0.75 * _rush
	if in_air < 0.05 or (fast and absf(want) < absf(speed)):      # hawa mein na race lagti hai na brake (khud safar mein manzil par rukna zaroori hai)
		speed = move_toward(speed, want, delta * ((ACCEL / mass if not fast else 220.0) if want != 0.0 else BRAKE))
	# speed badalne par body aage/peeche jhukti hai
	var dv := (speed - old) * facing
	_pitch_v -= dv * 0.0135 / sqrt(mass)
	_bob_v += absf(dv) * 0.16
	_antenna_v -= dv * 0.05
	if treadmill:
		_roll += speed * delta
		return
	if terrain:
		# bohat khari charhai par nahi charh sakta
		var climb := position.y - terrain.height_at(position.x + signf(speed) * 40.0)
		if climb > 46.0 * minf(grip, 1.3) and speed != 0.0 and not fast and in_air < 0.05:
			speed = move_toward(speed, 0.0, 900.0 * delta)
		var new_x := position.x + speed * delta * cos(rotation)
		var stay := clampf(new_x, limits.x, limits.y)
		if stay != new_x:
			speed = 0.0
			if drive != 0.0 and not _at_limit:
				_at_limit = true
				limit_hit.emit()
		elif drive == 0.0 or absf(new_x - limits.x) > 6.0 and absf(new_x - limits.y) > 6.0:
			_at_limit = false
		_roll += stay - position.x
		_vx = clampf((stay - position.x) / maxf(delta, 0.001), -absf(speed), absf(speed))      # had ne khiskaya ho to wo raftaar nahi
		if drive != 0.0 and not fast:
			fuel = maxf(fuel - absf(stay - position.x) * 0.19, 0.0)
		position.x = stay
	else:
		position.x += speed * delta
		_roll += speed * delta


## Tank zameen par kaise tika hai: chain ke 9 nuqte dekh kar sab se oonche sahare.
## Wapas: x = y ki jagah, y = dhalan (tan), z = sirf beech tika hai to kinare kitne hawa mein
func _support() -> Vector3:
	var c := maxf(cos(rotation), 0.7) * TRACK
	var x := PackedFloat32Array()
	var h := PackedFloat32Array()
	for i in 9:
		x.append((i - 4) * 0.25 * c)
		h.append(terrain.height_at(position.x + x[i]))
	var top := h[4]
	var slope := 0.0
	var wide := 0.0
	for l in 4:
		for r in range(5, 9):
			var m := (h[r] - h[l]) / (x[r] - x[l])
			var y0 := h[l] - m * x[l]
			if y0 < top:
				top = y0
				slope = m
				wide = (x[r] - x[l]) / (2.0 * c)
	var even := (h[8] + h[7] - h[0] - h[1]) / (x[8] + x[7] - x[0] - x[1])
	slope = lerpf(even, slope, smoothstep(0.3, 0.75, wide))
	top = INF
	for i in 9:
		top = minf(top, h[i] - slope * x[i])
	var hang := maxf(maxf(h[0] - slope * x[0], h[8] - slope * x[8]) - top, 0.0)
	return Vector3(top + clampf(hang * 0.5, 0.0, 6.0), slope, hang)


## WAZAN: tank apni suspension par khara hai. Zameen sirf dhakelti hai, khenchti nahi:
## tez raftaar mein kinare se nikal jaye ya neeche gadha ho to hawa mein jata hai aur zor se girta hai.
func _stick_to_ground(delta: float) -> void:
	if terrain == null or airborne:
		return
	if _asleep and terrain.version == _seen and absf(position.x - _sleep_x) < 0.01 and absf(speed) < 0.5 and fall_speed == 0.0:
		return                                            # khara hai aur zameen nahi badli: koi hisab nahi
	_asleep = false
	_seen = terrain.version
	var s := _support()
	if s.z > 7.0 and in_air <= 0.0 and alive:             # nok par khara hai: mitti dab jati hai
		terrain.press(position.x, s.x, s.y, TRACK, 45.0 * delta)
	var ground_v := s.y * (_vx if alive else 0.0)
	var angle := atan(s.y)
	var hit := fall_speed - ground_v
	if position.y > s.x + 7.0:                            # zameen achanak upar aa gayi: tank us ke upar hi rehta hai
		position.y = s.x + 7.0
	var n := maxi(ceili(delta / 0.004), 1)
	var h := delta / n
	for i in n:
		var push := maxf(SPRING * (position.y - s.x) + GRAVITY + DAMP * (fall_speed - ground_v), 0.0) if position.y > s.x - 1.5 else 0.0
		fall_speed += (GRAVITY * (1.0 + maxf(s.x - position.y - 14.0, 0.0) / 30.0) - push) * h      # bhaari: zyada ooncha nahi jata
		if push > 0.0:                                    # suspension rokti hai, tank ko uchhalti nahi
			fall_speed = maxf(fall_speed, minf(ground_v, 0.0) - 30.0)
		fall_speed = clampf(fall_speed, -190.0, 900.0)
		position.y += fall_speed * h
		# chain jitni zameen ke qareeb, utna zameen ka rukh. Poora hawa mein: naak bhaari, aage ko jhukti hai
		var touch := clampf(1.0 - (s.x - position.y - 2.0) / 9.0, 0.0, 1.0)
		_spin += (angle_difference(rotation, angle) * 210.0 - _spin * 29.0) * touch * h
		_spin += (signf(speed) * minf(absf(speed) / 160.0, 1.4) * 1.5 - _spin * 1.2) * (1.0 - touch) * h
		rotation += _spin * h
	rotation = angle + clampf(angle_difference(angle, rotation), -0.6, 0.6)
	if position.y < s.x - 2.5:
		if in_air <= 0.0 and alive:                       # tez raftaar mein kinare se nikla: chhalang
			fall_speed -= clampf((absf(speed) - 160.0) * 0.6, 0.0, 95.0)
		in_air += delta
	elif in_air > 0.0:
		if in_air > 0.05 and hit > 60.0:
			_land(hit, angle)
		in_air = 0.0
	if position.y > s.x + 9.0:                            # zameen ke andar kabhi nahi
		position.y = s.x + 9.0
		fall_speed = minf(fall_speed, ground_v)
	# bilkul ruk gaya: nishana zara bhi na hile
	if absf(speed) < 0.5 and in_air == 0.0 and absf(position.y - s.x) < 0.12 and absf(fall_speed) < 4.0 and absf(_spin) < 0.02 and absf(angle_difference(rotation, angle)) < 0.002:
		position.y = s.x
		rotation = angle
		fall_speed = 0.0
		_spin = 0.0
		_asleep = s.z <= 7.0
		_sleep_x = position.x


## Bhaari tank wapas zameen par: jitni zor se gira utna jhatka, dhoor aur dhamak
func _land(hit: float, angle: float) -> void:
	_bob_v += minf(hit, 420.0) * 1.7
	_pitch_v += clampf(angle_difference(rotation, angle) * 9.0, -2.2, 2.2) * facing
	if hit < 95.0:
		return
	var k := clampf(hit / 320.0, 0.3, 1.0)
	for side: float in [-1.0, 1.0]:
		FX.dust(global_position + Vector2(side * 38.0, 0), int(6 + 12 * k), terrain.map.dust)
	FX.shake(0.10 + 0.26 * k)
	Sfx.play("land_heavy" if hit > 210.0 else "land", global_position, -9.0 + 8.0 * k, randf_range(0.9, 1.04))


## Qareeb ka dhamaka: hawa ka dhakka bhaari tank ko bhi hilata hai
func rock(from: Vector2, force: float) -> void:
	var side := signf(global_position.x - from.x)
	_pitch_v += side * facing * force * 0.9 / sqrt(mass)
	_bob_v += force * 80.0
	_antenna_v += side * facing * force * 7.0


## Dhamake ne neeche se uchala
func toss(up: float) -> void:
	_asleep = false
	fall_speed = -up
	in_air = maxf(in_air, 0.001)
	position.y -= 3.0


## Khud safar: manzil qareeb aaye to pehle se dheema, thik jagah par rukta hai
func cruise(left: float, pace: float) -> void:
	autopilot = clampf(minf(pace, sqrt(BRAKE * 0.7 * maxf(left, 0.0)) / BASE_SPEED), 1.05, pace)


## Is raftaar par rukne mein kitni jagah lagegi
func stop_gap() -> float:
	return speed * speed / (2.0 * BRAKE) + 6.0


# ------------------------------------------------------------- ANIMATION
func _animate(delta: float) -> void:
	# springs chhote barabar qadmon mein: FPS kam ho to bhi jhatka smooth rehta hai
	var n := maxi(ceili(delta / 0.004), 1)
	var h := delta / n
	for i in n:
		_pitch_v += (-_pitch * 72.0 / mass - _pitch_v * 6.6) * h
		_pitch += _pitch_v * h
		_bob_v += (-_bob * 118.0 / mass - _bob_v * 8.0) * h
		_bob += _bob_v * h
		_antenna_v += (-_antenna * 85.0 - _antenna_v * 2.8) * h
		_antenna = clampf(_antenna + _antenna_v * h, -0.7, 0.7)
	_since_fire += delta

	# dushman ke doosri taraf jane par tank mur jata hai
	_flip = move_toward(_flip, facing, delta * 6.0)
	var s := absf(rig.scale.y)
	rig.scale.x = s * (_flip if absf(_flip) > 0.08 else 0.08 * facing)

	var run := clampf(absf(speed) / BASE_SPEED, 0.0, 1.8)
	var sick := hurts.at("engine") / 10.0
	var shiver := (sin(_time * 52.0) * (0.8 + run * 1.4 + sick * 2.2) + sin(_time * 21.0) * run * 2.6) if alive else 0.0
	for nd: Node2D in _base:                  # parts alag karna (exploded view)
		if EXPLODE_DIR.has(String(nd.name)):
			nd.position = _base[nd] + EXPLODE_DIR[String(nd.name)] * explode
	var px := _roll * facing / s
	_wheels(delta, px, s, run)

	_lean = lerpf(_lean, _missing_lean(), 1.0 - exp(-5.0 * delta))
	_drop = lerpf(_drop, 5.0 * hurts.wheels_lost(), 1.0 - exp(-6.0 * delta))
	body.position.y += _bob + shiver + _drop
	body.rotation = _pitch + _lean
	gun.rotation = -deg_to_rad(elevation - bend)
	barrel.position.x -= _recoil() * 60.0 * _kick
	antenna.rotation = _antenna + sin(_time * 2.3) * 0.02
	_loose_parts(run)

	# dhuan aur mitti
	var front := signf(_flip)
	_exhaust.global_position = exhaust_point.global_position
	_exhaust.direction = Vector2(-front, -0.5)
	_exhaust.speed_scale = 0.8 + run
	_jet.global_position = exhaust_point.global_position
	_jet.direction = Vector2(-front, 0.0)
	_jet.emitting = _jet.visible and alive and sick < 0.9
	_jet.speed_scale = 0.7 + run
	_dust.emitting = run > 0.25 and explode < 0.05 and alive and terrain != null
	_dust.position = Vector2(-signf(speed) * 52.0, -4.0)
	_dust.direction = Vector2(-signf(speed), -0.7)
	_smoke.emitting = (sick >= 0.4 or hurts.at("hull") >= 8.0 or not alive) and _smoke.modulate.a > 0.0
	_fire.emitting = end == null and (not alive or sick >= 0.8 or burn_turns > 0)
	_smoke.position = rig.transform * (Vector2(-380, -290) if lay.is_empty() else Vector2(-410, -252))
	_fire.position = rig.transform * ((Vector2(-380, -280) if lay.is_empty() else Vector2(-410, -245)) if burn_turns <= 0 and alive else Vector2(-60, -290))
	_sounds(delta, run)


## Pahiye: ghoomna, suspension, aur nuqsaan par lachakna / terha hona
func _wheels(delta: float, px: float, s: float, run: float) -> void:
	var wr: float = lay.get("r", 60.0)
	for i in road_wheels.size():
		var w := road_wheels[i]
		var bad := hurts.at("wheel%d" % mini(i, 4))
		w.rotation = px / wr
		var base: Vector2 = _base[w]
		var lift := 0.0
		if airborne or in_air > 0.04:
			lift = 24.0                       # hawa mein pahiye latakte hain
		elif terrain:
			var p := to_global(Vector2(base.x * s * signf(_flip), 0.0))
			lift = clampf((terrain.height_at(p.x) - p.y) / s, -34.0, 26.0)
		w.position.y = lerpf(w.position.y, base.y + lift, 1.0 - exp(-25.0 * delta))
		w.position.x = base.x
		if bad >= 4.0:                        # wobble: beech se hat kar ghoomta hai
			var k := (bad - 3.0) / 7.0
			var off := Vector2(cos(px / wr), sin(px / wr)) * 8.0 * k
			w.position.x = base.x + off.x + (7.0 if bad >= 9.0 else 0.0)
			w.position.y += off.y * minf(run * 2.0, 1.0) * 0.5
			w.scale = Vector2(1.0 - (0.13 * k if bad >= 5.0 else 0.0), 1.0)
			w.skew = 0.16 * k if bad >= 5.0 else 0.0
		else:
			w.scale = Vector2.ONE
			w.skew = 0.0
	sprocket.rotation = px / float(lay.get("rs", 48.0))
	idler.rotation = px / float(lay.get("ri", 46.0))
	# chain
	var t := hurts.at("track")
	var rattle := run * (4.0 + t * 1.3)
	var c: Array[Vector3] = [Vector3(idler.position.x, idler.position.y, lay.get("ri", 43.0) + 7.0)]
	for i in range(road_wheels.size() - 1, -1, -1):
		var w := road_wheels[i]
		if w.visible:
			c.append(Vector3(w.position.x, w.position.y, wr + 7.0))
	c.append(Vector3(sprocket.position.x, sprocket.position.y, lay.get("rs", 52.0)))
	var sag := 22.0 if t >= 4.0 else 0.0
	c.append(Vector3(-130, lay.get("top", -176.0) + sag + sin(_time * 30.0) * rattle, 2.0))
	c.append(Vector3(130, lay.get("top", -176.0) + sag * 0.7 - sin(_time * 30.0) * rattle, 2.0))
	tracks.circles = c
	if not tracks.snapped:
		tracks.travel = px
	tracks.dirt = clampf(t / 10.0, 0.0, 1.0)
	tracks.refresh()
	# tooti chain aur loose pahiye chingariyan chhorte hain
	_spark_wait -= delta
	if run > 0.25 and _spark_wait <= 0.0 and terrain and alive:
		_spark_wait = 0.09
		for i in 5:
			var b := hurts.at("wheel%d" % i)
			if (b >= 8.0 and b < 10.0) or (t >= 8.0 and i == 0):
				FX.sparks(to_global(Vector2(_base[road_wheels[i]].x * s * signf(_flip), -3.0)), Vector2(-signf(speed), -0.6), 4)


func _missing_lean() -> float:
	var a := 0.0
	for i in 5:
		if hurts.at("wheel%d" % i) >= 10.0:
			a += (i - 2) * 0.016
	return a


## Dheele parts: skirt latakti hai, dish ghoomti hai, antenna murta hai
func _loose_parts(run: float) -> void:
	for i in 5:
		var bad := hurts.at("skirt%d" % i)
		var k: Sprite2D = _parts["Skirt%d" % (i + 1)]
		if bad >= 8.0:
			k.rotation = lerpf(k.rotation, 0.42 + sin(_time * 9.0 + i) * 0.05 * run, 0.12)
		elif bad >= 5.0:
			k.rotation = sin(_time * 34.0 + i) * 0.022 * (0.2 + run)
		else:
			k.rotation = 0.0
	turret_pivot.rotation = -0.05 if hurts.at("turret") >= 10.0 else 0.0
	_parts["Dish"].scale.x = cos(_time * 1.8)
	if int(on.get("turret", 0)) == 5 or int(on.get("engine", 0)) == 5:
		var g := 1.0 + 0.10 * sin(_time * 3.4)
		_parts["Top"].self_modulate = Color(g, g, g)
		_parts["Engine"].self_modulate = Color(g, g, g)


## 0 -> 1 bohat tez, phir naram wapas (barrel ka peeche jana)
func _recoil() -> float:
	var t := _since_fire
	if t < 0.05:
		return sin(t / 0.05 * PI * 0.5)
	if t < 0.62:
		var k := (t - 0.05) / 0.57
		return 1.0 - k * k * (3.0 - 2.0 * k)
	return 0.0


## Garam barrel: laal, phir ahista thanda. Upar garam hawa
func _cool(delta: float) -> void:
	if hot <= 0.0:
		return
	hot = maxf(hot - delta * 0.30, 0.0)
	hurts.barrel_glow(hot, muzzle.position.x)


func _sounds(delta: float, run: float) -> void:
	_cool(delta)
	# KHUD SAFAR (agla stage, dost tank ka aana, madad): raftaar badalti hai magar engine ki awaz ek hi level par rehti hai
	var travel := autopilot > 1.0 and absf(speed) > 12.0
	if autopilot > 1.0:
		run = 0.0
	_heard = 0.0 if travel else lerpf(_heard, run, 1.0 - exp(-3.5 * delta))
	run = _heard
	var live := alive and engine_volume > 0.0
	var gas := clampf(run * 1.3, 0.0, 1.0)
	var vol := linear_to_db(maxf(engine_volume, 0.001))
	var turning := absf(elevation - _last_elev) / maxf(delta, 0.001)
	_last_elev = elevation
	_servo = lerpf(_servo, 0.0 if autopilot > 1.0 else clampf(turning / 25.0, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
	var sick := hurts.at("engine")
	if live and sick >= 5.0:                 # kharab engine: misfire ke patakhe
		_pop_wait -= delta * (0.5 + gas)
		if _pop_wait <= 0.0:
			_pop_wait = randf_range(0.8, 2.6)
			_bob_v += 26.0
			FX.puff(exhaust_point.global_position, Color(0.12, 0.11, 0.1, 0.85), 1.2)
			Sfx.play("casing", global_position, -6.0, 0.5)
	var want := [lerpf(-13.0, -20.0, gas) + vol if live else -60.0,
		lerpf(-32.0, -6.0, gas) + vol if live and gas > 0.03 else -60.0,
		lerpf(-34.0, -10.0, gas) + vol if live and gas > 0.03 else -60.0,
		-15.0 if live and _servo > 0.12 else -60.0]
	if travel and live:
		want[0] = -13.0 + vol                 # khara engine jitna: ye level safar mein bilkul nahi badalta
		want[1] = -12.0 + vol
		want[2] = -15.0 + vol
	for i in 4:
		_db[i] = lerpf(_db[i], want[i], 1.0 - exp(-(18.0 if i == 3 else (5.0 if autopilot > 1.0 else 9.0)) * delta))
	_sound_wait -= delta
	if _sound_wait > 0.0:
		return
	_sound_wait = 0.05
	var deep: float = {"iron": 0.86, "titan": 0.8, "dune": 1.12, "phantom": 1.08, "tiger": 0.76, "storm": 0.78}.get(Game.TANKS[skin].id, 1.0)
	deep *= 1.0 - sick * 0.018 + (0.0 if autopilot > 1.0 else sin(_time * 13.0) * sick * 0.006)
	if travel:
		_note = Vector2(0.95, 0.90)
	elif gas > 0.03:                          # aam chalana. Rukne par sur neeche nahi girta, sirf awaz halki hoti hai
		_note = Vector2(0.82 + run * 0.28, 0.75 + run * 0.35)
	var ear := global_position
	if travel and facing > 0 and get_viewport().get_camera_2d():      # aap ki fauj: camera door ho to bhi level wahi
		ear = get_viewport().get_camera_2d().global_position
	Sfx.tune(_idle, _db[0], (0.95 + gas * 0.25) * deep, ear)
	Sfx.tune(_drive_snd, _db[1], _note.x * deep, ear)
	Sfx.tune(_track_snd, _db[2], _note.y, ear)
	Sfx.tune(_servo_snd, _db[3], 0.85 + _servo * 0.2, global_position)
	var blaze := _fire.emitting or end != null and end.burning
	if blaze and _fire_snd == null:
		_fire_snd = Sfx.looped("fire_loop", self)
	if _fire_snd:
		Sfx.tune(_fire_snd, (-7.0 if not alive else -13.0) if blaze else -60.0, 1.0, global_position)


func _make_particles() -> void:
	_exhaust = FX.stream("smoke", 16, 1.1, Color(0.32, 0.31, 0.28, 0.5), 14.0, 34.0, Vector2(0, -30), 0.08, 0.30)
	add_child(_exhaust)
	_jet = FX.stream("flame", 12, 0.24, Color(1, 0.6, 0.2, 0.8), 40.0, 95.0, Vector2.ZERO, 0.14, 0.05, true)
	_jet.spread = 6
	_jet.visible = false
	add_child(_jet)
	_dust = FX.stream("smoke", 26, 0.9, Color(0.74, 0.58, 0.40, 0.55), 25.0, 70.0, Vector2(0, -12), 0.10, 0.40)
	_dust.emitting = false
	add_child(_dust)
	_smoke = FX.stream("smoke", 26, 1.9, Color(0.1, 0.1, 0.1, 0.7), 20.0, 50.0, Vector2(8, -70), 0.18, 0.8)
	_smoke.direction = Vector2.UP
	_smoke.emitting = false
	add_child(_smoke)
	_fire = FX.stream("flame", 26, 0.9, Color(1.0, 0.52, 0.14, 0.85), 16.0, 52.0, Vector2(0, -110), 0.18, 0.46, true)
	_fire.direction = Vector2.UP
	_fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fire.emission_rect_extents = Vector2(20, 5)
	_fire.emitting = false
	add_child(_fire)


func set_dust_color(c: String) -> void:
	var k := Color(c)
	_dust.color_ramp = FX.cached_ramp("trackdust" + c, [Color(k, 0.6), Color(k, 0.35), Color(k, 0)])


# ------------------------------------------------------------- GOLA CHALANA
## Barrel ka rukh (zameen ki dhalan aur mura hua barrel samait)
func aim_dir() -> Vector2:
	var e := deg_to_rad(elevation - bend)
	return Vector2(facing * cos(e), -sin(e)).rotated(rotation)


## Barrel par koi jagah, rig ke andar (hit aur nuqsaan ke liye)
func gun_point(along: float) -> Vector2:
	var e := deg_to_rad(elevation - bend)
	return GUN + Vector2(cos(e), -sin(e)) * along


## Soldier tank par kahan baithta hai (art ke pixel). Peeche ka deck, aage ki dhalan, phir turret
const SEATS := [Vector2(-318, -300), Vector2(262, -266), Vector2(-408, -300), Vector2(338, -246), Vector2(20, -424), Vector2(-128, -424)]


func seat(i: int) -> Vector2:
	return (rig.global_transform * body.transform) * (Vector2(lay.get("seats", SEATS)[i % SEATS.size()]) - Vector2(_base.get(body, Vector2.ZERO)))


## Tank ka jhukao (baitha soldier us ke sath jhukta hai)
func seat_angle() -> float:
	return global_rotation + body.rotation * signf(rig.scale.x)


## Gola yahan se nikalta hai (body ke hilne ka asar is par nahi hota)
func muzzle_pos() -> Vector2:
	if explode > 0.001:                 # parts khule hue hain: barrel ka asli muh
		return muzzle.global_position
	var s := absf(rig.scale.y)
	return to_global(Vector2(GUN.x * facing, GUN.y) * s) + aim_dir() * muzzle.position.x * s * global_scale.y


## Fire ka jhatka: barrel peeche, body upar, tank thora sa sarakta hai
func fire_kick(strength := 1.0, heavy := false) -> void:
	hot = 1.0
	crew.duck(0.8)
	FX.heat(muzzle_pos() + aim_dir() * 30.0, 150.0 * global_scale.y, 1.6)
	_since_fire = 0.0
	_kick = strength
	# poora wazan peeche dabta hai, phir suspension wapas uthati hai
	_pitch_v -= 1.55 * strength / sqrt(mass)
	_bob_v += 95.0 * strength
	_antenna_v -= 7.0 * strength
	if not frozen:
		speed -= facing * 44.0 * strength / mass
	FX.muzzle_flash(muzzle_pos(), aim_dir(), minf(strength, 1.25) * global_scale.y, heavy, "fire_" + String(Game.TANKS[skin].id), Color(rocket().glow))
	if terrain:
		FX.dust(global_position + Vector2(facing * 50, -2), 9, terrain.map.dust)
	var tw := create_tween()
	tw.tween_interval(0.28)
	tw.tween_callback(func() -> void:
		FX.casing(turret_pivot.global_position + Vector2(-facing * 12, -14) * global_scale.y, -facing, terrain))
	tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		if alive:
			Sfx.play("reload", global_position, -6.0))


# ------------------------------------------------------------- NUQSAAN
func hit_test(p: Vector2) -> bool:
	return hit_zone(p) != ""


## Gola kahan laga: "turret" (zyada nuqsaan), "barrel", "engine", "hull" ya "track" (pahiye)
func hit_zone(p: Vector2) -> String:
	var l := to_local(p)
	l.x *= facing
	var z: Array = lay.get("zones", ZONES)
	if z[0].has_point(l):
		return "turret"
	if z[1].has_point(l):
		return "engine"
	if z[2].has_point(l):
		return "hull"
	if z[3].has_point(l):
		return "track"
	if not alive:
		return ""
	var a := gun_point(60.0) * absf(rig.scale.y)
	var b := gun_point(muzzle.position.x) * absf(rig.scale.y)
	if Geometry2D.get_closest_point_to_segment(l, a, b).distance_to(l) < 4.5:
		return "barrel"
	return ""


## Rocket ne sirf chhua hai? Agar aage ka raasta tank ke andar nahi jata to mur jane ka rukh, warna ZERO
func graze(p: Vector2, dir: Vector2) -> Vector2:
	# moti zirah: TIGER 100 mein se 60, STORM MARK 1 100 mein se 90 rocket phatte nahi, takra kar oopar phisal jate hain
	if bounce > 0.0 and randf() < bounce:
		return Vector2(signf(dir.x) * randf_range(0.5, 1.0), -randf_range(0.45, 0.95)).normalized()
	for k: float in [17.0, 24.0, 32.0]:
		if hit_zone(p + dir * k) != "":
			return Vector2.ZERO
	var n := Vector2.ZERO
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		if hit_zone(p + d * 10.0) == "":
			n += d
	if n.length() < 1.0:
		return Vector2.ZERO
	n = n.normalized()
	if dir.dot(n) < -0.72:               # seedhi takkar hai, chhuna nahi
		return Vector2.ZERO
	var out := (dir.bounce(n) if dir.dot(n) < 0.0 else dir) + n * 0.35
	out = out.normalized()
	if out.y > -0.05:
		out = Vector2(out.x, -0.22).normalized()
	return out


## Kharonch: garam lakeer, chingariyan, thora sa jhatka
func scrape(p: Vector2, dir: Vector2) -> void:
	var zone := hit_zone(p)
	var n: Sprite2D = _parts[{"turret": "Turret", "barrel": "Barrel", "engine": "Engine", "track": "Skirt3"}.get(zone, "Hull")]
	if n.visible:
		hurts.stamp(n, "scratch", 1.1, rig.to_local(p))
		hurts.stamp(n, "gash", 0.55, rig.to_local(p))
	_pitch_v += dir.x * facing * 0.5
	_bob_v += 60.0
	_antenna_v += dir.x * facing * 5.0
	_shine([Color(1.9, 1.7, 1.4)], 0.25)


## pierce = plasma: armour ka koi faida nahi.  Wapas: asal mein kitna HP gaya
func take_damage(amount: float, from: Vector2, zone := "", pierce := false) -> float:
	if not alive or amount < 0.5:
		return 0.0
	if not pierce:
		amount *= 1.0 - clampf(block, 0.0, 0.4)
	var real := minf(amount, hp)
	hp -= real
	var side := signf(global_position.x - from.x)
	last_side = side if side != 0.0 else 1.0
	if not frozen:
		speed += side * minf(amount, 40.0) * 1.9 / mass
	_pitch_v += side * facing * minf(amount, 45.0) * 0.046 / sqrt(mass)
	_bob_v -= minf(amount, 45.0) * 7.0
	_antenna_v += side * facing * 6.0
	if terrain and from.y > global_position.y - 26.0 and amount > 12.0 and in_air <= 0.0:
		toss(minf(amount, 45.0) * 3.2)      # neeche dhamaka: tank uchhalta hai
		position.y -= 0.1
	crew.duck(1.0)
	if not hurts.scripted:                # 1 vs 1: doosre phone ka hisab chalta hai
		hurts.hit(rig.to_local(from), amount / max_hp, zone)
	hurt.emit(real)
	Sfx.play("armor", global_position, -2.0, randf_range(0.92, 1.08))
	_shine([Color(2.6, 2.6, 2.6), Color(1.7, 0.75, 0.65)], 0.3)
	if hp <= 0.0:
		_break_apart(last_side)
	return real


## Chamak: pehle rang se shuru, aakhir mein tank ka apna rang. Ek waqt mein ek hi
func _shine(colors: Array, time: float) -> void:
	if _flash:
		_flash.kill()
	rig.modulate = colors[0]
	_flash = create_tween()
	for i in range(1, colors.size()):
		_flash.tween_property(rig, "modulate", colors[i], 0.07)
	_flash.tween_property(rig, "modulate", _tint, time)


## Goliyan: chhota nuqsaan, sirf kharonch aur chingari
func nick(amount: float, p: Vector2) -> void:
	if not alive:
		return
	var real := minf(amount * (1.0 - clampf(block, 0.0, 0.4)), hp)
	hp -= real
	_antenna_v += randf_range(-1.5, 1.5)
	FX.sparks(p, Vector2(-facing, -0.8).rotated(randf_range(-0.6, 0.6)) * -1.0, 5, 300.0)
	Sfx.play("bullet", p, -8.0, randf_range(0.9, 1.15))
	if randf() < 0.35 and not hurts.scripted:
		hurts.add(["hull", "turret", "skirt1", "skirt2", "skirt3"].pick_random(), 0.25, rig.to_local(p))
	hurt.emit(real)
	if hp <= 0.0:
		_break_apart(-facing)


## Aag: har bari thora HP
func burn_tick() -> float:
	if burn_turns <= 0 or not alive:
		return 0.0
	burn_turns -= 1
	var keep := block
	var real := minf(burn_damage, hp)
	hp -= real
	block = keep
	hurts.add("hull", 0.8, Vector2(-60, -250))
	hurt.emit(real)
	if hp <= 0.0:
		_break_apart(1.0)
	return real


func set_frozen(yes: bool) -> void:
	frozen = yes
	_tint = Color(0.66, 0.92, 1.25) if yes else Color.WHITE
	_shine([rig.modulate], 0.4)


## Repair kit: HP + saare parts wapas naye
func repair(amount: float) -> void:
	hp = minf(hp + amount, max_hp)
	dress(skin, on)
	burn_turns = 0
	slowed = 0
	cracked = false
	if frozen:
		set_frozen(false)
	_bob_v -= 120.0
	hurt.emit(-amount)


## Parachute se naya tank: sab kuch dobara naya
func revive() -> void:
	if end:
		end.clear()
	alive = true
	hp = max_hp
	fuel = max_fuel
	speed = 0.0
	fall_speed = 0.0
	in_air = 0.0
	_asleep = false
	_spin = 0.0
	_rush = 0.0
	_vx = 0.0
	if _flash:
		_flash.kill()
	rig.modulate = Color.WHITE
	_tint = Color.WHITE
	frozen = false
	slowed = 0
	cracked = false
	jammed = false
	burn_turns = 0
	elevation = 25.0
	_pitch = 0.0
	_lean = 0.0
	_drop = 0.0
	_exhaust.emitting = true
	_fire.emission_rect_extents = Vector2(20, 5)
	dress(skin, on)
	hurt.emit(-max_hp)


func damaged() -> bool:
	if hp < max_hp - 0.5 or burn_turns > 0:
		return true
	return hurts.wear.values().any(func(v: float) -> bool: return v >= 1.0)


## Barrel ka muh ud gaya: tasveer bhi chhoti, gola bhi kamzor
func blow_muzzle() -> void:
	hurts.gone["muzzle"] = true
	barrel.region_rect.size.x -= 84.0
	muzzle.position.x -= 84.0
	FX.sparks(muzzle_pos(), aim_dir(), 16)


## Chain ki ek kari zameen par girti hai
func throw_link(at: Vector2) -> void:
	if terrain:
		FX.scrap(tracks.atlas, tracks.region, rig.to_global(at), absf(rig.scale.y), terrain)


## Tank tabah: 5 qism ke manzar (TankEnd). died tab nikalta hai jab waqai phatta hai
func _break_apart(side: float) -> void:
	alive = false
	hp = 0.0
	drive = 0.0
	burn_turns = 0
	last_side = side
	crew.out = false
	if _flash:
		_flash.kill()
	_tint = Color.WHITE
	var kind := TankEnd.pick(self)
	if kind == 1:
		_blow_up(side)
	else:
		_shine([Color(1.8, 1.5, 1.3)], 0.2)
		end = TankEnd.start(self, kind)


## Pehli qism: foran turret, barrel aur pahiye alag alag ud jate hain (har rocket ki apni awaz)
func _blow_up(side: float) -> void:
	alive = false
	hp = 0.0
	drive = 0.0
	crew.out = false
	crew._up = 0.0
	crew._lid = 0.0
	burn_turns = 0
	last_side = side
	FX.explosion(global_position + Vector2(0, -36), 1.75, terrain.map.dust if terrain else "bd9160", "kill_" + killer)
	Game.vibrate(350)
	for n: String in ["Turret", "Barrel", "Mantlet", "Cupola", "Top", "Antenna", "Launch", "Basket", "Engine", "Fuel", "Nose", "MudF",
			"Skirt1", "Skirt3", "Skirt4", "Box"]:
		hurts.throw(_parts[n])
	for w: Sprite2D in [sprocket, road_wheels[0], road_wheels[2], road_wheels[4]]:
		hurts.throw(w, 0.0)
	for n: String in ["Dish", "Scope"]:
		_parts[n].visible = false
	tracks.snapped = true
	tracks._old_travel = INF
	rig.modulate = Color(0.32, 0.28, 0.26)
	_exhaust.emitting = false
	_fire.emission_rect_extents = Vector2(46, 6)
	# andar ka baarood: do chhote dhamake aur
	var tw := create_tween()
	for d: float in [0.75, 0.55]:
		tw.tween_interval(d)
		tw.tween_callback(func() -> void:
			FX.shake(0.22)
			FX.boom(global_position + Vector2(randf_range(-40, 40), -44), 0.55))
	died.emit()
