extends Node2D
## JANG KA FLOW:
##   INTRO -> [ AIM (aap) -> FLY (rocket) -> ENEMY (har dushman baari baari) ] ... -> ADVANCE (aage ka ilaqa) -> ... -> OVER
##   Mission ke marhale Game.stages_for(level) se aate hain: "tank", "duo" (2 tank), "base"
##
## Phone:     ek ungli se kheenchein = nishana    do ungli = zoom/ghoomna (sirf dekhne ke liye)
## Keyboard:  A/D = chalna   W/S = barrel   Q/E = power   1/2/3 = rocket   R = repair   Space = fire
##            Z/X ya wheel = zoom   C = dushman ko dekhna   Esc = pause

signal tick                          # har frame; intezar isi par hota hai

enum State { INTRO, AIM, FLY, ENEMY, ADVANCE, DOWN, OVER }

const TANK := preload("res://scenes/tank.tscn")
const BOMB := {"id": "titan", "damage": 15.0, "radius": 80.0, "crater": 48.0, "size": 0.9, "fx": "fire", "glow": "ff9a3c", "smoke": "cfc8bb", "scale": 0.32}
const DRUM := {"id": "inferno", "damage": 22.0, "radius": 110.0, "crater": 50.0, "size": 1.05, "fx": "fire"}

## HAD: har tank kahan se kahan tak ja sakta hai (x). Agla ilaqa = +AREA
const PLAYER_ZONE := Vector2(620, 2180)
const ENEMY_ZONE := Vector2(3020, 4580)
const PLAYER_START := 1500.0
const AREA := 2600.0
const METER := 10.0                  # kitne pixel = 1 meter
const ZOOM_MIN := 0.30
const ZOOM_MAX := 1.8
const AIM_ZOOM := 0.85               # nishana lagate waqt ka zoom

var state := State.INTRO
var ammo := 0
var base_ammo := {"heavy": 3, "air": 1}
var wind := 0.0
var level := 1
var stages: Array = []
var stage := 0
var foes: Array[Node2D] = []         # is marhale ke zinda ya mare hue dushman (Tank ya EnemyBase)
var old_foes: Array[Node2D] = []
var siren_on := false
var watching: Node2D = null          # camera jis rocket ke peeche hai
var viewing := false                 # zoom / ghoomna: sirf dekhna, nishane ki line chhupi hui
var user_zoom := AIM_ZOOM
var revives := 0
var ad_used := false
var first_run := false               # game pehli dafa khuli hai: koi ad nahi, thori madad
var _pan := Vector2.ZERO
var _earned := 0
var _touches := {}
var _pinch := 0.0
var _drag := false
var _drag_moved := false
var _drag_from := Vector2.ZERO
var _drag_elev := 0.0
var _drag_power := 0.0
var _hold_time := 0.0
var _shot_dealt := 0.0
var _last_hit := Vector2.INF
var _alarmed := false
var _leaving := false
var _flying := 0                     # hawa mein kitne rocket
var _blasting := 0
var _tank_count := 0
var _kills := 0
var _turns := 0

@onready var player: Tank = $Player
@onready var terrain: Terrain = $Terrain
@onready var camera: Camera2D = $Camera
@onready var hud: CanvasLayer = $HUD
@onready var aim_line: Node2D = $AimLine
@onready var limits: Node2D = $Limits
@onready var props: Node2D = $Props
@onready var shells: Node2D = $Shells
@onready var units: Node2D = $Units


func _ready() -> void:
	get_tree().paused = false
	Ads.in_battle = true                  # jang ke andar koi ad nahi
	Ads.banner(false)
	FX.clear()
	Sfx.stop_world()
	FX.camera = camera
	level = Game.level
	first_run = Game.first_time()
	stages = Game.stages_for(level)
	var map := Game.map_for(level)
	var flats: Array[Vector2] = []
	for i in stages.size():
		if stages[i] == "base":
			flats.append(Vector2(3470, 4260) + Vector2.ONE * AREA * i)
	terrain.generate(randi(), map, stages.size(), flats)
	$Sky/Background.setup(map)
	$Tint.color = Color(map.tint)
	$Weather.setup(map.weather)
	Sfx.ambience(map.amb, -17.0)

	player.dress(Game.selected, Game.parts_on(Game.selected))
	player.set_stats(Game.stats_of(Game.selected))
	player.terrain = terrain
	player.engine_volume = 1.0
	player.set_dust_color(map.dust)
	_label(player)
	player.limit_hit.connect(func() -> void:
		if state == State.AIM:
			hud.hint("Border reached! Your tank can't go further")
			Sfx.ui("ui_error", -6.0))
	player.hurts.event.connect(_part_event.bind(player))
	limits.terrain = terrain
	limits.player = player
	hud.map.shells = shells
	_scatter(map)
	hud.setup(player, terrain)
	hud.labels.level.text = "MISSION %d   %s" % [level, map.name]
	hud.fire_pressed.connect(_fire_button)
	hud.ammo_pressed.connect(_select_ammo)
	hud.repair_pressed.connect(_repair)
	hud.zoom_pressed.connect(func(d: int) -> void: _zoom(1.3 if d > 0 else 1.0 / 1.3))
	hud.go.connect(_go)
	hud.enable(false)
	_set_zones()
	_spawn_stage()
	_show_ammo()
	_intro()


func _label(t: Node2D) -> void:
	var bar := TankLabel.new()
	bar.tank = t
	bar.z_index = 29
	add_child(bar)


func _set_zones() -> void:
	var shift := Vector2.ONE * AREA * stage
	var zones: Array[Vector2] = [PLAYER_ZONE + shift, ENEMY_ZONE + shift]
	player.limits = zones[0] + Vector2(72, -72)      # tank jhande se pehle ruk jaye
	limits.zones = zones
	hud.map.zones = zones


# ------------------------------------------------------------- DUSHMAN
func _spawn_stage() -> void:
	old_foes = foes
	foes = []
	var shift := AREA * stage
	match String(stages[stage]):
		"tank":
			_spawn_tank(3700.0 + shift)
		"duo":
			_spawn_tank(3330.0 + shift)
			_spawn_tank(4170.0 + shift)
		"base":
			var b := EnemyBase.new()
			units.add_child(b)
			b.setup(Game.base_for(level), terrain, 3880.0 + shift, level, self)
			b.reward.connect(func(c: int, p: Vector2) -> void:
				_reward(c)
				FX.float_text(p + Vector2(0, -40), "+%d" % c, UI.YELLOW, 24))
			b.died.connect(_foe_died.bind(b))
			foes.append(b)
	siren_on = false
	hud.set_foes(foes)


func _spawn_tank(x: float) -> void:
	var info := Game.enemy_for(level, _tank_count)
	_tank_count += 1
	var t: Tank = TANK.instantiate()
	t.facing = -1
	units.add_child(t)
	t.dress(info.skin, info.parts)
	t.set_stats(info)
	t.error = info.error
	t.foe_name = info.name
	t.terrain = terrain
	t.engine_volume = 0.7
	t.limits = ENEMY_ZONE + Vector2.ONE * AREA * stage + Vector2(72, -72)
	t.position = Vector2(x, terrain.height_at(x))
	t.set_dust_color(terrain.map.dust)
	t.died.connect(_foe_died.bind(t))
	t.hurts.event.connect(_part_event.bind(t))
	_label(t)
	foes.append(t)


func _living() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for f in foes:
		if f.alive:
			out.append(f)
	return out


## Jis dushman ki taraf nishana hai: sab se qareeb zinda
func _target() -> Node2D:
	var best: Node2D = null
	for f in _living():
		if best == null or absf(f.position.x - player.position.x) < absf(best.position.x - player.position.x):
			best = f
	return best


func _spot_of(f: Node2D) -> Vector2:
	return f.center() if f is EnemyBase else f.position


func _foe_died(f: Node2D) -> void:
	_kills += 1
	var last := _living().is_empty()
	if f is Tank:
		_reward(20 + level * 2)
		FX.float_text(f.position + Vector2(0, -190), "%s DESTROYED!" % f.foe_name, Color("ff7a3c"), 40)
	else:
		FX.float_text(_spot_of(f) + Vector2(0, -240), "BASE DESTROYED!", Color("ff7a3c"), 46)
		_reward(60 + level * 4)
	if last:                              # aakhri dhamaka dheeme waqt mein
		Sfx.ui("slowmo", -3.0)
		FX.slowmo(0.32, 0.75)
		camera.punch(0.16)


const PART_NEWS := {"wheel off": "WHEEL LOST!", "track snap": "TRACK BROKEN!", "barrel off": "MUZZLE DESTROYED!", "barrel bend": "BARREL BENT!",
	"turret jam": "TURRET JAMMED!", "engine fire": "ENGINE ON FIRE!", "engine dead": "ENGINE DEAD!"}


## Tank ka koi bara hissa toota: upar likha aata hai
func _part_event(part: String, what: String, t: Tank) -> void:
	var text: String = PART_NEWS.get(part + " " + what, "")
	if text != "" and t.hp > 0.0:
		FX.float_text(t.position + Vector2(randf_range(-30, 30), -165.0 - randf() * 30.0), text, Color("ffb35c"), 30)


## Darakht, pathar, drum
func _scatter(map: Dictionary) -> void:
	var list: Array = map.props
	var x := Terrain.X0 + 300.0
	var drums := 0
	var clear: Array[Vector2] = [Vector2(PLAYER_START, 230)]
	var posts: Array[float] = []
	for i in stages.size():
		var s := AREA * i
		posts.append_array([PLAYER_ZONE.x + s, PLAYER_ZONE.y + s, ENEMY_ZONE.x + s, ENEMY_ZONE.y + s])
		match String(stages[i]):
			"tank": clear.append(Vector2(3700 + s, 230))
			"duo": clear.append_array([Vector2(3330 + s, 200), Vector2(4170 + s, 200)])
			"base": clear.append(Vector2(3870 + s, 470))
	while x < Terrain.width + Terrain.PAD - 300.0:
		x += randf_range(70.0, 210.0) / maxf(Game.quality(), 0.6)
		var kind: String = list.pick_random()
		if clear.any(func(c: Vector2) -> bool: return absf(x - c.x) < c.y) or posts.any(func(p: float) -> bool: return absf(x - p) < 50.0):
			continue
		if kind == "barrel":
			if drums >= 4 + stages.size() or x < 300.0:
				continue
			drums += 1
		var p := Prop.new()
		props.add_child(p)
		p.setup(kind, terrain, x, randf_range(0.85, 1.2))
		p.exploded.connect(_drum_boom)
	for i in stages.size():
		for z: float in [PLAYER_ZONE.y + 60.0, ENEMY_ZONE.x - 60.0]:
			var s := Prop.new()
			props.add_child(s)
			s.setup("sign", terrain, z + AREA * i)


# ------------------------------------------------------------- 1. INTRO
func _intro() -> void:
	player.position.x = PLAYER_START - 300.0
	player.position.y = terrain.height_at(player.position.x)
	var first := foes[0]
	var focus := _spot_of(first)
	camera.jump(focus + Vector2(-160, -90), 1.0)
	FX.prewarm(focus + Vector2(0, -700))
	if first is Tank:
		first.position.x += 260.0
		first.drive = -1.0
	siren_on = first is EnemyBase
	await wait(0.4)
	hud.mission_card(level, terrain.map.name, Game.goals_for(level))
	await wait(1.6)
	player.drive = 1.0
	camera.look_at_point(_home(), AIM_ZOOM, 2.4)
	await wait(0.6)
	if first is Tank:
		first.drive = 0.0
	await wait(1.5)
	player.drive = 0.0
	siren_on = false
	await wait(0.5)
	_start_player_turn()


# ------------------------------------------------------------- 2. AAP KI BARI
func _start_player_turn() -> void:
	_burn(player)
	if not player.alive:
		await _player_down()
		return
	_new_wind()
	player.fuel = player.max_fuel
	state = State.AIM
	_aim_view()
	hud.enable(true)
	if ammo != 0 and _ammo_count(ammo) == 0:
		ammo = 0
	_show_ammo()
	hud.banner("YOUR TURN")
	if player.frozen:
		hud.hint("Tracks frozen! You move very slowly this turn", 3.0)
	elif player.jammed:
		hud.hint("EMP hit! Your aim line is shorter for this turn", 3.0)
	elif player.hurts.stage("track") >= 10:
		hud.hint("Track broken: use a REPAIR KIT to move faster", 3.0)
	elif first_run:
		_turns += 1
		hud.hint(["Drag on the screen to aim, then press the red button", "Drag up for a higher shot, right for more power",
			"Look at the wind arrow. It pushes your rocket"][mini(_turns, 3) - 1], 6.0)


func _process(delta: float) -> void:
	tick.emit()
	# tank hamesha dushman ki taraf munh rakhte hain
	var foe := _target()
	if player.alive and foe and state != State.ADVANCE:
		player.facing = 1 if _spot_of(foe).x > player.position.x else -1
	for f in foes:
		if f is Tank and f.alive and player.alive:
			f.facing = 1 if player.position.x > f.position.x else -1
	_push_trees()
	_move_camera()
	hud.aiming = _drag and _drag_moved and state == State.AIM and not viewing
	aim_line.visible = state == State.AIM and not viewing      # zoom mein aim nazar nahi aata
	if state != State.AIM:
		hud.no_pointer()
		return
	player.drive = _axis("left", "right", [KEY_A, KEY_LEFT], [KEY_D, KEY_RIGHT])
	var up := _axis("down", "up", [KEY_S, KEY_DOWN], [KEY_W, KEY_UP])
	var pw := _axis("less", "more", [KEY_Q], [KEY_E])
	if viewing and (player.drive != 0.0 or up != 0.0 or pw != 0.0):
		_aim_view()
	# button pehle dheere (bareek nishana), daba kar rakhein to tez
	_hold_time = _hold_time + delta if up != 0.0 or pw != 0.0 else 0.0
	var fast := smoothstep(0.15, 1.1, _hold_time)
	player.elevation = clampf(player.elevation + up * lerpf(7.0, 42.0, fast) * player.elevation_factor() * delta, Tank.MIN_ELEV, Tank.MAX_ELEV)
	player.power = clampf(player.power + pw * lerpf(7.0, 48.0, fast) * delta, 10.0, 100.0)
	if not viewing:
		var r := player.rocket()
		aim_line.jammed = player.jammed
		aim_line.show_path(player.muzzle_pos(), player.aim_dir() * _speed(player.power, r), wind * r.wind, player.aim, Color(r.glow))
	hud.show_aim(player.elevation, player.power)
	if foe and not viewing:
		var on_screen: Vector2 = get_viewport().get_canvas_transform() * (_spot_of(foe) + Vector2(0, -60))
		hud.point_to(on_screen, roundi(absf(_spot_of(foe).x - player.position.x) / METER))
	else:
		hud.no_pointer()


func _axis(neg: String, pos: String, neg_keys: Array, pos_keys: Array) -> float:
	var v := 0.0
	if hud.held.get(neg, false) or neg_keys.any(Input.is_physical_key_pressed): v -= 1.0
	if hud.held.get(pos, false) or pos_keys.any(Input.is_physical_key_pressed): v += 1.0
	return v


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_P:
				if state != State.OVER and state != State.DOWN:
					hud.toggle_pause()
			KEY_SPACE: _fire_button()
			KEY_1: _select_ammo(0)
			KEY_2: _select_ammo(1)
			KEY_3: _select_ammo(2)
			KEY_R: _repair()
			KEY_Z, KEY_EQUAL, KEY_KP_ADD: _zoom(1.18)
			KEY_X, KEY_MINUS, KEY_KP_SUBTRACT: _zoom(1.0 / 1.18)
	elif event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_touch_move(event.index, event.position, event.relative)
	elif event is InputEventMagnifyGesture:
		_zoom(event.factor)
	elif event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:      # ungli ka nakli mouse: upar sambhal liya
			return
		_mouse(event)


func _mouse(event: InputEventMouse) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / 1.1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_begin_drag(event.position, event.pressed)
	elif event is InputEventMouseMotion:
		if event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			_pan_by(event.relative)
		elif _drag:
			_drag_to(event.position, event.relative)


# ---- ungliyan: ek = nishana (ya view mein ghoomna), do = zoom aur ghoomna
func _touch(index: int, p: Vector2, down: bool) -> void:
	if down:
		_touches[index] = p
	else:
		_touches.erase(index)
	if _touches.size() == 1:
		_begin_drag(_touches.values()[0], true)
	else:
		_drag = false
		if _touches.size() == 2:
			var v := _touches.values()
			_pinch = maxf((v[0] as Vector2).distance_to(v[1]), 1.0)


func _touch_move(index: int, p: Vector2, rel: Vector2) -> void:
	if not _touches.has(index):
		return
	_touches[index] = p
	if _touches.size() == 1:
		if _drag:
			_drag_to(p, rel)
	elif _touches.size() == 2:
		var v := _touches.values()
		var d := maxf((v[0] as Vector2).distance_to(v[1]), 1.0)
		if absf(d - _pinch) > 2.0:
			_zoom(d / _pinch)
			_pinch = d
		_pan_by(rel * 0.5)


func _begin_drag(p: Vector2, down: bool) -> void:
	_drag = down and state == State.AIM
	_drag_from = p
	_drag_moved = false
	_drag_elev = player.elevation
	_drag_power = player.power


func _drag_to(p: Vector2, rel: Vector2) -> void:
	if state != State.AIM:
		return
	if viewing:
		_pan_by(rel)
		return
	var d := p - _drag_from
	if d.length() > 12.0:
		_drag_moved = true
	player.elevation = clampf(_drag_elev - d.y * 0.16, Tank.MIN_ELEV, Tank.MAX_ELEV)
	player.power = clampf(_drag_power + d.x * player.facing * 0.14, 10.0, 100.0)


# ------------------------------------------------------------- ZOOM = SIRF VIEW
func _zoom(k: float) -> void:
	if state != State.AIM:
		return
	_look_around()
	user_zoom = clampf(user_zoom * k, ZOOM_MIN, ZOOM_MAX)


func _pan_by(rel: Vector2) -> void:
	if state != State.AIM:
		return
	_look_around()
	_pan -= rel / camera.zoom.x
	_pan = Vector2(clampf(_pan.x, -3200.0, 3200.0), clampf(_pan.y, -900.0, 300.0))


## View mode: nishane ki line ghayab, sirf maidan dekhna
func _look_around() -> void:
	if not viewing:
		viewing = true
		aim_line.visible = false
		hud.view_mode(true)


## Wapas nishane par
func _aim_view() -> void:
	viewing = false
	user_zoom = AIM_ZOOM
	_pan = Vector2.ZERO
	_drag = false
	hud.view_mode(false)


# ------------------------------------------------------------- ROCKET KA CHUNAO
func _ammo_count(i: int) -> int:
	if i == 0:
		return -1                     # khatam nahi hota
	var id: String = ["", "heavy", "air"][i]
	return int(base_ammo[id]) + int(Game.stock[id])


func _spend_ammo(i: int) -> void:
	if i == 0:
		return
	var id: String = ["", "heavy", "air"][i]
	if base_ammo[id] > 0:
		base_ammo[id] -= 1
	else:
		Game.stock[id] -= 1
		Game.save_game()


func _show_ammo() -> void:
	hud.show_ammo(ammo, [-1, _ammo_count(1), _ammo_count(2)], Game.stock.repair, not player.damaged())


func _select_ammo(i: int) -> void:
	if state != State.AIM:
		return
	if _ammo_count(i) == 0:
		Sfx.ui("ui_error", -6.0)
		hud.hint("Out of ammo. Buy more in the SHOP")
		return
	ammo = i
	Sfx.ui("ui_click", -4.0)
	var r := player.rocket()
	hud.hint([r.name + ": " + r.about, "HEAVY " + r.name + ": 50% stronger", "AIRSTRIKE: mark the target for the jet"][i], 1.8)
	_show_ammo()


func _repair() -> void:
	if state != State.AIM:
		return
	if Game.stock.repair <= 0:
		Sfx.ui("ui_error", -6.0)
		hud.hint("No repair kits. Buy them in the SHOP")
	elif not player.damaged():
		hud.hint("Your tank is already in perfect shape")
	else:
		Game.stock.repair -= 1
		Game.save_game()
		player.repair(player.max_hp * 0.35)
		Sfx.ui("equip", -2.0)
		FX.sparks(player.position + Vector2(0, -40), Vector2.UP, 16)
		FX.float_text(player.position + Vector2(0, -110), "+%d HP" % roundi(player.max_hp * 0.35), Color("9be36a"))
		_show_ammo()


## View mode mein yehi button pehle nishane par wapas lata hai
func _fire_button() -> void:
	if state != State.AIM:
		return
	if viewing:
		_aim_view()
		return
	state = State.FLY
	_spend_ammo(ammo)
	hud.enable(false)
	_show_ammo()
	_drag = false
	_touches.clear()
	player.drive = 0.0
	_shot_dealt = 0.0
	await _shoot(player, ammo)
	if player.frozen:
		player.set_frozen(false)
	player.jammed = false
	if not player.alive:                  # apna hi rocket apne upar
		await _player_down()
	elif _living().is_empty():
		_stage_clear()
	else:
		_enemy_turns()


# ------------------------------------------------------------- 3. ROCKET
func _speed(power: float, rocket: Dictionary) -> float:
	return Projectile.MAX_SPEED * power / 100.0 * float(rocket.speed)


func rocket_spec(t: Tank, heavy: bool) -> Dictionary:
	var id: String = Game.TANKS[t.skin].id
	var s: Dictionary = t.rocket().duplicate()
	var r: Array = TankArt.PARTS[id]["rocket"]
	var k := 1.5 if heavy else 1.0
	s.merge({"id": id, "tex": load("res://assets/tanks/%s.png" % id), "region": Rect2(r[0], r[1], r[2], r[3]), "scale": 0.155,
		"damage": s.damage * t.fire_power() * k, "radius": s.radius * (1.25 if heavy else 1.0), "crater": s.crater * (1.3 if heavy else 1.0),
		"size": s.size * (1.35 if heavy else 1.0)}, true)
	return s


func busy() -> bool:
	return _flying > 0 or _blasting > 0


## Koi bhi rocket/gola hawa mein chhorna. Girne par khud blast() hota hai
func launch(spec: Dictionary, pos: Vector2, vel: Vector2, shooter: Node2D) -> Projectile:
	var p := Projectile.new()
	p.setup(spec)
	p.position = pos
	p.velocity = vel
	p.wind = wind * float(spec.get("wind", 1.0))
	p.terrain = terrain
	p.shooter = shooter
	var t: Array[Node2D] = [player]
	t.append_array(foes)
	for d in props.get_children():
		if d is Prop and d.solid:
			t.append(d)
	p.targets = t
	_flying += 1
	p.landed.connect(func(at: Vector2, who: Node2D) -> void:
		_flying -= 1
		if shooter == player:
			_last_hit = at
			limits.last_hit = at
			hud.map.last_hit = at
		if is_instance_valid(p) and p.bounced:
			spec = spec.duplicate()
			spec.damage *= 0.55
			spec.size *= 0.7
			spec.crater *= 0.7
		elif is_instance_valid(p) and p.cluster:
			spec = spec.duplicate()
			spec.damage *= 2.3
		if not spec.get("marker", false):
			blast(at, spec, who, shooter))
	p.lost.connect(func() -> void: _flying -= 1)
	p.grazed.connect(_on_graze.bind(spec, shooter))
	p.split.connect(func(at: Vector2, v: Vector2) -> void:
		_split(at, v, spec, shooter)
		_flying -= 1)
	shells.add_child(p)
	return p


## Cluster: ek rocket ke 5 tukre
func _split(at: Vector2, v: Vector2, spec: Dictionary, shooter: Node2D) -> void:
	Sfx.play("split", at, 1.0)
	FX.sparks(at, Vector2.UP, 14, 420.0, Color(spec.glow))
	FX.puff(at, Color(0.9, 0.95, 0.8, 0.8), 2.4)
	for i in 5:
		var s := spec.duplicate()
		s.size = spec.size * 0.62
		var c := launch(s, at, v + Vector2((i - 2) * 52.0, -40.0 + absf(i - 2) * 14.0), shooter)
		c.cluster = false
		if i == 2:
			watching = c


## Rocket tank ko chhu kar nikal gaya: dheema waqt, chingariyan, "ting"
func _on_graze(pos: Vector2, t: Tank, out: Vector2, spec: Dictionary, shooter: Node2D) -> void:
	Sfx.play("ricochet", pos, 4.0, randf_range(0.94, 1.06))
	FX.sparks(pos, out, 34, 760.0, Color(1, 0.75, 0.3))
	FX.sparks(pos, out.rotated(0.35), 14, 480.0, Color(1, 0.95, 0.7))
	FX._pop("glow", pos, 0.6, 2.6, 0.18, Color(1, 0.95, 0.75), true)
	FX._pop("ring", pos, 0.1, 0.7, 0.35, Color(1, 0.9, 0.6, 0.7), true)
	FX.slowmo(0.22, 0.5)
	camera.punch(0.24)
	Game.vibrate(60)
	t.scrape(pos, out)
	FX.float_text(pos + Vector2(0, -60), "RICOCHET!", Color("ffe08a"), 40)
	t.nick(spec.damage * 0.12, pos)
	if shooter == player:
		_shot_dealt += spec.damage * 0.12


## Tank ka fire: rocket(s) chala kar un ke phatne tak intezar
func _shoot(tank: Tank, kind: int) -> void:
	state = State.FLY
	var r := tank.rocket()
	var spec := rocket_spec(tank, kind == 1)
	if kind == 2:
		spec.merge({"marker": true, "smoke": "f0402a", "glow": "ff5a3c"}, true)
	_last_hit = Vector2.INF
	for i in (1 if kind == 2 else int(r.shots)):
		if i > 0:
			await wait(0.26)
		var p := launch(spec, tank.muzzle_pos(), tank.aim_dir() * _speed(tank.power, r), tank)
		p.whistle = "shell_fly"
		if kind != 2:
			p.cluster = Game.TANKS[tank.skin].id == "viper"
			if Game.TANKS[tank.skin].id == "tsunami":
				p.seek = _target() if tank == player else player
		tank.fire_kick(clampf(spec.size, 0.9, 1.4), kind == 1)
		if i == 0:
			watching = p
	var mark := [Vector2.INF]
	if is_instance_valid(watching):
		watching.landed.connect(func(at: Vector2, _w: Node2D) -> void: mark[0] = at)
	while _flying > 0:
		await tick
	watching = null
	if kind == 2 and mark[0] != Vector2.INF:
		await _airstrike(mark[0], tank)
	elif mark[0] == Vector2.INF and _last_hit == Vector2.INF and tank == player:
		hud.banner("OUT OF RANGE")
	await wait(0.6)
	while busy():
		await tick
	await wait(1.2)
	if tank == player and _shot_dealt < 1.0 and _last_hit != Vector2.INF and _target():
		var off := roundi((_last_hit.x - _spot_of(_target()).x) * player.facing / METER)
		hud.hint("%d m too %s" % [absi(off), "far" if off > 0 else "short"], 2.4)
		await wait(0.4)


## Dhamaka: effect + gadha + tank, base, darakht aur drum par asar
func blast(pos: Vector2, spec: Dictionary, direct: Node2D, by: Node2D) -> void:
	var fx: String = spec.get("fx", "fire")
	var id: String = spec.get("id", "ranger")
	var hit_tank := direct as Tank
	var hit_base := direct as EnemyBase
	FX.explosion(pos, spec.size, terrain.map.dust, ("hit_" if hit_tank else "ground_") + id, fx)
	if is_instance_valid(watching) or by == player:
		camera.look_at_point(pos + Vector2(0, -70), 1.0, 3.6)
	terrain.crater(pos if direct == null else Vector2(pos.x, terrain.height_at(pos.x)), spec.crater * (1.0 if direct == null else 0.6))
	if direct == null:
		FX.smolder(pos + Vector2(0, spec.crater * 0.45), spec.size)
		Sfx.play("dirt", pos, -8.0)
	if fx == "napalm":
		FX.ground_fire(pos, terrain)
	for p in props.get_children():
		if p is Prop:
			p.blast(pos, spec.radius)
	# tanks
	var tanks: Array[Tank] = [player]
	for f in foes:
		if f is Tank:
			tanks.append(f)
	for t in tanks:
		if t.alive:
			_hurt_tank(t, pos, spec, t == hit_tank, by)
	# base (apna gola apne base ko nahi lagta)
	for f in foes:
		if f is EnemyBase and f.alive and f != by:
			var dealt: float = f.blast(pos, spec.damage, spec.radius, spec)
			if dealt >= 1.0:
				FX.float_text(pos + Vector2(0, -90), "-%d" % roundi(dealt))
				if by == player:
					_shot_dealt += dealt
					_reward(roundi(dealt * 0.5))
	if hit_tank or hit_base:
		FX.metal_hit(pos, (pos - direct.global_position).normalized() if hit_tank else Vector2.UP)
	if player.alive and player.hp < player.max_hp * 0.3 and not _alarmed:
		_alarmed = true
		Sfx.ui("alarm", -8.0)
		hud.hint("Low HP! Use a repair kit", 2.0)


func _hurt_tank(t: Tank, pos: Vector2, spec: Dictionary, direct: bool, by: Node2D) -> void:
	var dmg: float = spec.damage
	var zone := ""
	if direct:
		zone = t.hit_zone(pos)
		if zone == "turret":
			dmg *= 1.3
			FX.float_text(t.position + Vector2(0, -165), "CRITICAL!", Color("ff7a3c"), 36)
		elif zone == "track" or zone == "barrel":
			dmg *= 0.85
	else:
		var d := maxf(pos.distance_to(t.global_position + Vector2(0, -28)) - 45.0, 0.0)
		dmg *= 0.85 * clampf(1.0 - d / spec.radius, 0.0, 1.0)
	if dmg < 1.0:
		return
	t.killer = spec.get("id", "ranger")
	var fx: String = spec.get("fx", "fire")
	var real := t.take_damage(dmg, pos, zone, fx == "plasma")
	FX.float_text(t.position + Vector2(0, -115), "-%d" % maxi(roundi(real), 1))
	if t != player and by == player:
		_shot_dealt += real
		_reward(roundi(real * 0.6))
	if not t.alive:
		return
	if direct:       # rocket ka khaas asar sirf seedha lagne par. Paas girne se aim, chain ya engine par kuch nahi hota
		match fx:
			"ice":
				t.set_frozen(true)
				FX.float_text(t.position + Vector2(0, -200), "FROZEN!", Color("9fe0ff"), 32)
			"emp":
				t.jammed = true
				t.error = minf(t.error + 7.0, 18.0)
				FX.float_text(t.position + Vector2(0, -200), "SYSTEMS JAMMED!", Color("6ff0ff"), 32)
			"napalm":
				t.burn_turns = 3
				t.burn_damage = spec.damage * 0.22
				FX.float_text(t.position + Vector2(0, -200), "BURNING!", Color("ff9a4a"), 32)


## Aag lagi ho to bari ke shuru mein thora nuqsaan
func _burn(f: Node2D) -> void:
	var real: float = f.burn_tick()
	if real >= 1.0:
		FX.float_text(_spot_of(f) + Vector2(0, -130), "-%d BURN" % roundi(real), Color("ff9a4a"), 32)
		if f != player:
			_reward(roundi(real * 0.6))


func _drum_boom(p: Prop) -> void:
	_blasting += 1
	await wait(0.16)
	if is_instance_valid(p) and not p.is_queued_for_deletion():
		var at := p.global_position + Vector2(0, -16)
		p.queue_free()
		blast(at, DRUM, null, null)
	_blasting -= 1


func _reward(c: int) -> void:
	if c <= 0:
		return
	_earned += c
	hud.earned(_earned)
	Sfx.ui("coin", -6.0, randf_range(0.95, 1.08))


## Tank ke raaste mein aane wale darakht gir jate hain
func _push_trees() -> void:
	var movers: Array[Tank] = [player]
	for f in foes:
		if f is Tank:
			movers.append(f)
	for t in movers:
		if absf(t.speed) < 25.0 or not t.alive:
			continue
		var nose := t.position.x + signf(t.speed) * 74.0
		var reach := 14.0 + absf(t.speed) * 0.05
		for p in props.get_children():
			if p is Prop and absf(p.position.x - nose) < reach:
				p.push(signf(t.speed))


## Jet aa kar 5 missiles girata hai
func _airstrike(pos: Vector2, shooter: Tank) -> void:
	FX.smolder(pos, 1.6)
	FX.puff(pos, Color(1, 0.3, 0.15, 0.9), 4.0)
	camera.look_at_point(pos + Vector2(0, -230), 0.72, 2.6)
	Sfx.ui("radio", -4.0)
	hud.cinema(true)
	hud.banner("AIRSTRIKE!", Color("ff9b52"))
	await wait(0.35)
	var dir := float(shooter.facing)
	const FLY := 1050.0
	var height := minf(terrain.height_at(pos.x), pos.y) - 560.0
	var jet := AirUnit.new()
	jet.setup("jet", dir)
	jet.speed = FLY
	jet.position = Vector2(pos.x - FLY * 1.75 * dir, height)
	jet.z_index = 5
	shells.add_child(jet)
	Sfx.play("jet", pos + Vector2(0, -400), 5.0)      # awaz ka zor us waqt jab jet sar par ho
	var spec := BOMB.duplicate()
	var r: Array = UnitArt.AIR["jet_missile"]
	spec.merge({"tex": AirUnit.ATLAS, "region": Rect2(r[0], r[1], r[2], r[3]), "wind": 0.0, "damage": BOMB.damage * (shooter.damage * 0.5 + 0.5)}, true)
	# missile girne mein kitna waqt aur kitna aage jata hai
	var fall := (-90.0 + sqrt(8100.0 + 2.0 * Projectile.GRAVITY * 530.0)) / Projectile.GRAVITY
	for i in 5:
		var x := pos.x + (i - 2) * 48.0 * dir - 230.0 * fall * dir
		while (jet.position.x - x) * dir < 0.0:
			await tick
		var from := jet.release()
		var b := launch(spec, Vector2(x, from.y), Vector2(230.0 * dir, 90.0), shooter)
		if i % 2 == 0:
			b.whistle = "bomb_fall"
	FX._pop("ring", jet.position, 0.2, 2.6, 0.5, Color(1, 1, 1, 0.35), true)      # sonic boom
	while busy():
		await tick
	hud.cinema(false)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(jet.leave)


## Aasman se bijli (tesla)
func sky_strike(p: Vector2, damage: float, by: Node2D) -> void:
	for i in 3:
		var a := p + Vector2(randf_range(-60, 60), -760)
		var m := p.lerp(a, 0.5) + Vector2(randf_range(-70, 70), 0)
		FX.arc(m, p, 0.35)
		FX.arc(a, m, 0.35)
	FX.screen_flash(Color(0.6, 0.9, 1.0, 0.25), 0.25)
	blast(p, {"id": "volt", "damage": damage, "radius": 90.0, "crater": 30.0, "size": 0.8, "fx": "emp"}, player if player.hit_test(p + Vector2(0, -20)) else null, by)


# ------------------------------------------------------------- 4. DUSHMAN KI BARI
func _enemy_turns() -> void:
	state = State.ENEMY
	_new_wind()
	var list := _living()
	for i in list.size():
		var f := list[i]
		if not f.alive:
			continue
		_burn(f)
		if not f.alive:
			await wait(1.4)
			continue
		if f is EnemyBase:
			await _base_turn(f)
		else:
			hud.banner("ENEMY TURN" if list.size() == 1 else "%s ATTACKS!" % f.foe_name, Color("ffc98a"))
			await _tank_turn(f)
		if not player.alive:
			await _player_down()
			return
	if _living().is_empty():
		_stage_clear()
	else:
		_start_player_turn()


func _base_turn(b: EnemyBase) -> void:
	hud.banner("BASE UNDER ALERT!", Color("ff9b52"))
	siren_on = true
	camera.look_at_point(_spot_of(b) + Vector2(-60, -100), 0.9, 2.8)
	await wait(1.3)
	state = State.ENEMY
	# pehle soldiers fire karte hue qareeb se, phir goliyan jahan ja rahi hain
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void:
		if watching == null:
			camera.look_at_point((_spot_of(b) + player.position) * 0.5 + Vector2(0, -160), 0.5, 2.6))
	await b.attack(player)
	await wait(0.7)
	siren_on = false


func _tank_turn(e: Tank) -> void:
	state = State.ENEMY
	watching = null
	camera.look_at_point(e.position + Vector2(-150, -90), 0.8, 2.6)
	e.fuel = e.max_fuel
	await wait(1.0)
	var middle := (e.limits.x + e.limits.y) * 0.5
	var away := clampf((middle - e.position.x) / 500.0, -1.0, 1.0)
	e.drive = 1.0 if randf() < 0.5 + away * 0.45 else -1.0      # thora sa hilta hai
	await wait(randf_range(0.4, 1.3))
	e.drive = 0.0
	await wait(0.7)
	var kind := 1 if level >= 3 and randf() < minf(0.10 + level * 0.02, 0.4) else 0
	var best: Vector2 = await _find_shot(e, player)
	var elev := clampf(best.x + randfn(0.0, e.error * 0.16), 5.0, Tank.MAX_ELEV)
	var pw := clampf(best.y + randfn(0.0, e.error * 0.24), 15.0, 100.0)
	e.error = maxf(e.error * 0.88, 4.5)
	var tw := create_tween().set_parallel()
	var time := clampf(absf(elev - e.elevation) / 32.0, 0.5, 1.6) / e.elevation_factor()
	tw.tween_property(e, "elevation", elev, time).set_trans(Tween.TRANS_SINE)
	tw.tween_property(e, "power", pw, time)
	await tw.finished
	await wait(0.35)
	await _shoot(e, kind)
	state = State.ENEMY
	if e.frozen:
		e.set_frozen(false)
	e.jammed = false


## Dushman bohat se angle/power aazma kar sab se qareeb wala chunta hai.
## Kaam kai frames mein banta hai taake game na atke.
func _find_shot(from: Tank, to: Node2D) -> Vector2:
	var goal := _spot_of(to) + Vector2(0, -25)
	var r := from.rocket()
	var w: float = wind * r.wind
	var keep := from.elevation
	var best := Vector2(45, 60)
	var best_d := INF
	for e in range(26, 71, 4):
		from.elevation = e
		var start := from.muzzle_pos()
		var dir := from.aim_dir()
		from.elevation = keep
		for pw in range(24, 101, 2):
			var d := _miss(start, dir * _speed(pw, r), goal, w)
			if d < best_d:
				best_d = d
				best = Vector2(e, pw)
			if pw % 14 == 0:
				await tick
	# us ke aas paas bareek talash
	from.elevation = best.x
	var s := from.muzzle_pos()
	var dr := from.aim_dir()
	from.elevation = keep
	var centre := best.y
	for i in range(-12, 13):
		var pw := clampf(centre + i * 0.16, 10.0, 100.0)
		var d := _miss(s, dr * _speed(pw, r), goal, w)
		if d < best_d:
			best_d = d
			best.y = pw
		if i % 8 == 0:
			await tick
	return best


## Yeh rocket nishane se kitna door girega
func _miss(start: Vector2, v: Vector2, goal: Vector2, w: float) -> float:
	var a := Vector2(w, Projectile.GRAVITY) * 0.5
	var closest := INF
	var t := 0.04
	while t < 9.0:
		var p := start + v * t + a * t * t
		if p.y > goal.y - 420.0 or v.y + a.y * 2.0 * t < 0.0:
			closest = minf(closest, p.distance_to(goal))
			if p.y >= terrain.height_at(p.x):
				return closest if closest < 30.0 else p.distance_to(goal)
		if p.x < Terrain.X0 or p.x > Terrain.width + Terrain.PAD:
			return INF
		t += 0.03
	return closest


# ------------------------------------------------------------- 5. ILAQA SAAF: AAGE BARHO
func _stage_clear() -> void:
	state = State.ADVANCE
	hud.enable(false)
	watching = null
	await wait(1.9)
	if stage + 1 >= stages.size():
		_win()
		return
	hud.banner("AREA CLEAR!", Color("9be36a"))
	Sfx.ui("win", -8.0, 1.3)
	var heal := player.max_hp * 0.3
	player.repair(heal)
	FX.float_text(player.position + Vector2(0, -110), "FIELD REPAIR +%d" % roundi(heal), Color("9be36a"), 30)
	await wait(1.3)
	stage += 1
	_spawn_stage()
	# agla ilaqa: tank khud tez chal kar jata hai, darakht girte jate hain
	var goal := PLAYER_START + AREA * stage
	hud.advance(true)
	Sfx.ui("advance", -2.0)
	player.limits = Vector2(-INF, INF)
	player.facing = 1
	player.elevation = 12.0
	player.autopilot = 3.6
	player.drive = 1.0
	var stuck := 0.0
	while player.position.x < goal - 150.0 and stuck < 20.0:
		camera.look_at_point(player.position + Vector2(260, -110), 0.72, 3.2)
		stuck += get_process_delta_time()
		await tick
	player.autopilot = 1.0
	player.drive = 0.0
	_set_zones()
	hud.advance(false)
	for f in old_foes:                    # purane malbe ab peeche reh gaye
		if is_instance_valid(f):
			f.queue_free()
	old_foes = []
	# samne kya hai?
	var is_base: bool = stages[stage] == "base"
	siren_on = is_base
	var focus := _spot_of(foes[0]) if foes.size() == 1 else (_spot_of(foes[0]) + _spot_of(foes[1])) * 0.5
	camera.look_at_point(focus + Vector2(0, -100), 0.85 if foes.size() == 1 else 0.7, 2.4)
	await wait(0.8)
	if is_base:
		hud.banner("DESTROY: %s" % foes[0].data.name, Color("ff9b52"))
	else:
		hud.banner("ENEMY AHEAD!" if foes.size() == 1 else "TWO ENEMIES AHEAD!", Color("ffc98a"))
	await wait(2.0)
	siren_on = false
	_start_player_turn()


# ------------------------------------------------------------- 6. TANK TABAH: AD / DIAMONDS SE WAPSI
func _player_down() -> void:
	state = State.DOWN
	hud.enable(false)
	watching = null
	camera.look_at_point(player.position + Vector2(0, -80), 1.1, 2.0)
	await wait(1.8)
	while true:
		var choice: String = await hud.offer_revive(not ad_used, revives < 3, first_run and revives == 0)
		if choice == "free":
			break
		if choice == "ad":
			Ads.in_battle = false
			var seen: bool = await Ads.rewarded()
			Ads.in_battle = true
			if seen:
				ad_used = true
				break
			hud.hint("No ad available right now, try again", 2.0)
		elif choice == "gems":
			if Game.pay(0, 5):
				Game.save_game()
				Sfx.ui("ui_buy", -2.0)
				break
			hud.hint("Not enough diamonds", 2.0)
			Sfx.ui("ui_error", -4.0)
		else:
			_lose()
			return
	revives += 1
	_alarmed = false
	var drop := Airdrop.new()
	add_child(drop)
	var zone: Vector2 = limits.zones[0]
	await drop.run(self, player, clampf(player.position.x, zone.x + 160.0, zone.y - 260.0))
	drop.queue_free()
	_set_zones()
	player.position.x = clampf(player.position.x, player.limits.x, player.limits.y)
	if _living().is_empty():
		_stage_clear()
	else:
		_start_player_turn()


func _win() -> void:
	state = State.OVER
	camera.look_at_point(player.position + Vector2(0, -80), 1.1, 2.0)
	await wait(0.8)
	var ratio := player.hp / player.max_hp
	var stars := 1 if revives > 0 or ratio < 0.3 else (3 if ratio > 0.6 else 2)
	var bonus := 110 + level * 25 + stars * 20 + (stages.size() - 1) * 60
	var gems := 1 if level % 5 == 0 and level >= Game.level else 0      # diamonds bohat rare: har 5th mission par ek
	Game.wins += 1
	Game.level = level + 1 if Game.unlocked else maxi(Game.level, level + 1)
	Game.seen = true
	Game.earn(_earned + bonus, gems)
	Sfx.ui("win", -2.0)
	hud.banner("VICTORY!", UI.YELLOW)
	await _finish(true, stars, _earned + bonus, gems)


func _lose() -> void:
	state = State.OVER
	await wait(0.4)
	Game.seen = true
	Game.earn(_earned + 50, 0)
	Sfx.ui("lose", -2.0)
	hud.banner("DEFEATED", Color("ff8a70"))
	await _finish(false, 0, _earned + 50, 0)


## Jang khatam -> ek ad -> nateeja (wahan DOUBLE REWARD ka button).
## Pehli mission ke baad ad khud nahi khulta, aur CONTINUE seedha home page le jata hai.
func _finish(won: bool, stars: int, reward: int, gems: int) -> void:
	await wait(1.5)
	Ads.in_battle = false
	if not first_run:
		await Ads.interstitial()
	hud.show_end(won, stars, reward, gems, first_run)


func _go(where: String) -> void:
	if _leaving:
		return
	_leaving = true
	Sfx.stop_world()
	Ads.in_battle = false
	if where == "again" or where == "next":
		_leaving = false
		Briefing.open(self)
	elif where == "modify":
		Game.garage_mode = "modify"
		Loader.go("garage")
	else:
		Loader.go(where)


func _new_wind() -> void:
	var most: float = terrain.map.wind
	wind = clampf(wind + randf_range(-0.7, 0.7) * most, -most, most)
	terrain.wind = wind
	$Sky/Background.wind = wind
	$Weather.wind = wind
	hud.set_wind(wind)


# ------------------------------------------------------------- CAMERA
## Aap ki bari mein camera kahan ho: qareeb zoom = aap ka tank, door zoom = poora maidan
func _home() -> Vector2:
	var view := get_viewport_rect().size / user_zoom
	var near := player.position + Vector2(player.facing * view.x * 0.24, -view.y * 0.10)
	var f := _target()
	if f == null:
		return near
	var mid := (player.position + _spot_of(f)) * 0.5 + Vector2(0, -view.y * 0.10)
	return near.lerp(mid, 1.0 - smoothstep(0.38, 0.62, user_zoom))


func _move_camera() -> void:
	match state:
		State.AIM:
			if hud.held.get("look", false) or Input.is_physical_key_pressed(KEY_C):
				_look_around()
				var f := _target()
				if f:
					camera.look_at_point(_spot_of(f) + Vector2(0, -80), 0.85, 5.0)
			else:
				camera.look_at_point(_home() + _pan, user_zoom, 6.0)
		State.FLY, State.ENEMY:
			if is_instance_valid(watching):
				var p := watching.position
				var floor_y := terrain.height_at(p.x)
				var z := clampf(720.0 / (absf(floor_y - p.y) + 640.0), 0.42, 0.9)
				camera.look_at_point(Vector2(p.x, lerpf(p.y, floor_y, 0.42)), z, 7.0)


func wait(t: float) -> void:
	var tw := create_tween()
	tw.tween_interval(t)
	await tw.finished


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	# phone: back button = pause.  App se bahar jana = pause + koi button "daba" na reh jaye
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state != State.OVER and state != State.DOWN:
			hud.toggle_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		hud.release_all()
		_drag = false
		_touches.clear()
		if Game.mobile and state != State.OVER and state != State.DOWN and not hud.paused:
			hud.toggle_pause()
