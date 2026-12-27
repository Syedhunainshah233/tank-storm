extends Node
## SFX (autoload): saari awazein.   Sfx.play("explosion", pos)
## GROUPS wali awaz ki kai qismein hain, har baar alag chalti hai.
## Daayein/baayein ke liye 5 "PAN" bus hain: awaz chalte waqt sahi bus chuni jati hai.
## (AudioStreamPlayer2D har frame audio thread ko chherta hai, isliye istemal nahi kiya.)

const DIR := "res://assets/sound/"
const GROUPS := {"explosion": 4, "armor": 4, "casing": 3, "ricochet": 3, "rifle": 3, "mg": 2, "bullet": 2, "part": 3, "collapse": 3, "thunder": 3, "heli_gun": 3}
## Har rocket ki 4 apni awazein: fire_, ground_ (zameen), hit_ (tank par), kill_ (tank tabah)
const ROCKET_SOUNDS := ["fire_", "ground_", "hit_", "kill_"]
const SINGLE := ["jet", "bomb_fall", "shell_fly", "reload", "tree", "dirt", "land", "land_heavy", "alarm", "wheel_off", "equip", "unequip", "hatch", "tiger_scene",
	"hmg", "sniper", "rpg", "mortar", "tesla", "cargo", "parachute", "radio", "slowmo", "split", "steer", "ui_click", "ui_hover",
	"cookoff", "heli_missile", "heli_boom", "heli_boom2", "heli_pass", "heli_warn", "ui_error", "ui_buy", "ui_whoosh", "ui_go", "ui_beep", "coin", "coin_tick", "diamond", "win", "lose"]
const LOOPS := ["engine_idle", "engine_drive", "tracks", "turret", "fire_loop", "siren", "heli_loop", "amb_birds", "amb_wind", "amb_night", "amb_rain",
	"distant_battle"]
var _streams := {}
var _bags := {}
var _last := {}
var _world: Array[AudioStreamPlayer] = []
var _flat: Array[AudioStreamPlayer] = []
var _amb: AudioStreamPlayer
var _far: AudioStreamPlayer


func _ready() -> void:
	for b: String in ["SFX", "AMB", "PAN0", "PAN1", "PAN2", "PAN3", "PAN4"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b)
		if b.begins_with("PAN"):
			AudioServer.set_bus_send(i, "SFX")
			if b != "PAN2":
				var fx := AudioEffectPanner.new()
				fx.pan = (int(b.right(1)) - 2) * 0.33
				AudioServer.add_bus_effect(i, fx)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())   # bohat si awazein mil kar phatti nahi
	for i in 18:
		var p := AudioStreamPlayer.new()
		p.bus = "PAN2"
		add_child(p)
		_world.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_flat.append(p)
	_amb = _make_amb()
	_far = _make_amb()


## Saari awazon ke naam (loading screen inhein thora thora kar ke load karti hai)
func all_names() -> Array[String]:
	var out: Array[String] = []
	for g: String in GROUPS:
		for i in int(GROUPS[g]):
			out.append("%s_%d" % [g, i + 1])
	for t: Dictionary in Game.TANKS:
		for k: String in ROCKET_SOUNDS:
			out.append(k + String(t.id))
	out.append_array(SINGLE + LOOPS)
	return out


## Pehli dafa mangne par load, us ke baad yaad se
func stream(n: String) -> AudioStream:
	if not _streams.has(n):
		var s: AudioStream = load(DIR + n + ".ogg")
		if s is AudioStreamOggVorbis and LOOPS.has(n):
			s.loop = true
		_streams[n] = s
	return _streams[n]


func _make_amb() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "AMB"
	p.volume_db = -60.0
	add_child(p)
	return p


## Duniya mein kisi jagah ki awaz (daayein / baayein aur door / qareeb)
func play(sound: String, pos: Vector2, volume := 0.0, pitch := 1.0) -> void:
	var p := _free_world()
	p.stop()
	p.stream = _pick(sound)
	p.bus = "PAN%d" % (clampi(roundi(_side(pos) * 2.0), -2, 2) + 2)
	p.volume_db = volume + _far_db(pos)
	p.pitch_scale = pitch
	p.play()


## -1 = screen ka baayan kinara, +1 = daayan
func _side(pos: Vector2) -> float:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return 0.0
	return (pos.x - cam.global_position.x) * cam.zoom.x / (get_viewport().get_visible_rect().size.x * 0.5)


## Door ki awaz halki
func _far_db(pos: Vector2) -> float:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return 0.0
	return -clampf((pos.distance_to(cam.global_position) - 500.0) / 1000.0 * 6.0, 0.0, 20.0)


## Screen ki awaz (button, coin, jeet)
func ui(sound: String, volume := 0.0, pitch := 1.0) -> void:
	var best := _flat[0]
	for p in _flat:
		if not p.playing:
			best = p
			break
	best.stream = _pick(sound)
	best.volume_db = volume
	best.pitch_scale = pitch
	best.play()


## Musalsal awaz (engine, chain) jo `parent` ke sath chalti hai
func looped(sound: String, parent: Node) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "PAN2"
	p.volume_db = -60.0
	p.stream = stream(sound)
	parent.add_child(p)
	p.play(randf() * p.stream.get_length() * 0.9)
	return p


## Chalti awaz ka volume/pitch. Sirf tab badalta hai jab farq sunai de
func tune(p: AudioStreamPlayer, db: float, pitch: float, pos: Vector2) -> void:
	db = maxf(db + _far_db(pos), -60.0)
	if absf(p.volume_db - db) > 0.6 or (db <= -59.0 and p.volume_db > -59.0):
		p.volume_db = db
	if absf(p.pitch_scale - pitch) > 0.012:
		p.pitch_scale = maxf(pitch, 0.05)


func ambience(sound: String, battle_volume := -14.0) -> void:
	if _amb.stream != stream(sound) or not _amb.playing:
		_amb.stream = stream(sound)
		_amb.volume_db = -60.0
		_amb.play()
	if not _far.playing:
		_far.stream = stream("distant_battle")
		_far.play()
	var tw := create_tween().set_parallel()
	tw.tween_method(_ease_to.bind(_amb), _amb.volume_db, -9.0, 1.2)
	tw.tween_method(_ease_to.bind(_far), _far.volume_db, battle_volume, 1.5)


## Volume bare qadmon mein badalta hai: har frame audio thread ko na chhera jaye
func _ease_to(db: float, p: AudioStreamPlayer) -> void:
	if absf(p.volume_db - db) >= 3.0 or (db > -30.0 and absf(p.volume_db - db) >= 1.5):
		p.volume_db = db


func stop_world() -> void:
	for p in _world:
		p.stop()


## Game band hone se pehle har awaz rokna (engine aur chain bhi)
func stop_all() -> void:
	for p: Node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		p.call("stop")


func set_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.01)


## Bag: jab tak saari qismein na chal jayein koi dobara nahi chalti
func _pick(sound: String) -> AudioStream:
	if not GROUPS.has(sound):
		return stream(sound)
	var bag: Array = _bags.get(sound, [])
	if bag.is_empty():
		bag = range(1, int(GROUPS[sound]) + 1)
		bag.shuffle()
		if bag.back() == _last.get(sound, 0):
			bag.push_front(bag.pop_back())
		_bags[sound] = bag
	var n: int = bag.pop_back()
	_last[sound] = n
	return stream("%s_%d" % [sound, n])


func _free_world() -> AudioStreamPlayer:
	var oldest := _world[0]
	var most := -1.0
	for p in _world:
		if not p.playing:
			return p
		var done := p.get_playback_position() / maxf(p.stream.get_length(), 0.01)
		if done > most:
			most = done
			oldest = p
	return oldest
