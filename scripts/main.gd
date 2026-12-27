extends Node2D
## JANG KA FLOW:
##   INTRO -> [ AIM (aap) -> FLY (rocket) -> ENEMY (har dushman baari baari) ] ... -> ADVANCE (aage ka ilaqa) -> ... -> OVER
##   EVENT = manzar: 2:30 mein ilaqa saaf na hua to dushman ki madad, ya aap ke bulaye hue saathi
##   Mission ke marhale Game.stages_for(level) se aate hain: "tank", "duo" (2 tank), "base"
##
## Phone:     ek ungli se kheenchein = nishana    do ungli = zoom/ghoomna (sirf dekhne ke liye)
## Keyboard:  A/D = chalna   W/S = barrel   Q/E = power   1/2/3 = rocket   R = repair   Space = fire
##            Z/X ya wheel = zoom   C = dushman ko dekhna   Esc = pause

signal tick                          # har frame; bari ka intezar isi par hota hai (dushman ki madad aate waqt ruk jata hai)
signal film                          # har frame, hamesha: manzar isi par chalte hain

enum State { INTRO, AIM, FLY, ENEMY, ADVANCE, DOWN, OVER, EVENT }

const TANK := preload("res://scenes/tank.tscn")
const BOMB := {"id": "titan", "damage": 15.0, "radius": 80.0, "crater": 48.0, "size": 0.9, "fx": "fire", "glow": "ff9a3c", "smoke": "cfc8bb", "scale": 0.32}
const DRUM := {"id": "inferno", "damage": 22.0, "radius": 110.0, "crater": 50.0, "size": 1.05, "fx": "fire"}

## HAD: har tank kahan se kahan tak ja sakta hai (x). Agla ilaqa = +AREA
const PLAYER_ZONE := Vector2(620, 2180)
const ENEMY_ZONE := Vector2(3020, 4580)
const PLAYER_START := 1500.0
const AREA := 2600.0
const METER := 10.0                  # kitne pixel = 1 meter
const GAP := 50.0                    # do tankon ke beech kam se kam 5 meter (laal jhanda isi had par)
const NOSE := 86.0                   # tank ke beech se us ke agle sire tak
const ZOOM_MIN := 0.30
const ZOOM_MAX := 1.8
const AIM_ZOOM := 0.85               # nishana lagate waqt ka zoom

const TIME := 150.0                  # itne seconds mein ilaqa saaf, warna dushman ki madad
const WAVES := 2                     # ek ilaqe mein madad zyada se zyada kitni dafa
const MAX_TANKS := 4                 # dushman ke tank ek waqt mein
const MAX_MEN := 7                   # dushman ke soldier ek waqt mein
const MAX_FRIENDS := 5               # aap ke soldier ek waqt mein
const SOLDIER_COINS := 2500
const TANK_COINS := 20000
const TANK_GEMS := 2

var state := State.INTRO
var ammo := 0
var base_ammo := {"heavy": 3, "air": 1}
var wind := 0.0
var level := 1
var stages: Array = []
var stage := 0
var foes: Array[Node2D] = []         # is marhale ke zinda ya mare hue dushman (Tank ya EnemyBase)
var old_foes: Array[Node2D] = []
var cars: Array[Jeep] = []             # dushman ki khari hui military cars
var old_cars: Array[Jeep] = []
var allies: Array[Node2D] = []       # aap ke saathi: soldiers ka dasta aur dost tank
var team: Squad = null               # aap ke soldiers
var friend: Tank = null              # dost tank
var clock := TIME
var _warm := {}
var _met_tiger := false               # is mission mein TIGER ya STORM MARK 1 aa chuka?
var _can_skip := true                 # entry chhune se aage barhti hai (1 VS 1 mein nahi: dono phone sath chalte hain)
var _scene_on := false               # TIGER ki entry chal rahi hai
var _scene_skip := false             # screen chhui: manzar jaldi khatam
const TIGER_ODDS := 0.7
const HELI_ODDS := 0.3                # dushman ki madad mein helicopter kitni dafa
const TURN := 25.0                    # itne second mein fire karo, warna bari dushman ki
var turn_left := TURN
var waves := 0                       # is ilaqe mein kitni dafa madad aa chuki
var camps: Array[Vector2] = []
var _hold := false                   # bari ruki hui hai: time khatam, dushman ki madad aa rahi hai
var _film := Node2D.new()            # manzar ke jets aur flares
var siren_on := false
var watching: Node2D = null          # camera jis rocket ke peeche hai
var trailing: Tank = null            # jis tank ki bari hai: camera us ke sath sath chalta hai
var _trail_time := 0.0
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
var _told_storm := false
var _alarmed := false
var _leaving := false
var _flying := 0                     # hawa mein kitne rocket
var _blasting := 0
var _tank_count := 0
var _kills := 0
var _fell: Array[String] = []            # is fire se kaun kaun gaya: commander usi ka naam leta hai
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


## Yeh jang kaunsi hai (1 vs 1 mein duel_battle.gd yeh sab badalta hai). Wapas: maidan
func _plan() -> Dictionary:
	level = Game.level
	first_run = Game.first_time()
	stages = Game.stages_for(level)
	return Game.map_for(level)


func _make_ground(map: Dictionary, flats: Array[Vector2]) -> void:
	terrain.generate(randi(), map, stages.size(), flats)


func _my_stats() -> Dictionary:
	return Game.stats_of(Game.selected)


func _ready() -> void:
	get_tree().paused = false
	Ads.in_battle = true                  # jang ke andar koi ad nahi
	Ads.banner(false)
	FX.clear()
	Sfx.stop_world()
	FX.camera = camera
	var map := _plan()
	var flats: Array[Vector2] = []
	for i in stages.size():
		if stages[i] == "base":
			flats.append(Vector2(3470, 4260) + Vector2.ONE * AREA * i)
	_make_ground(map, flats)
	$Sky/Background.setup(map)
	$Tint.color = Color(map.tint)
	$Weather.setup(map.weather)
	Sfx.ambience(map.amb, -17.0)

	player.dress(Game.selected, Game.parts_on(Game.selected))
	player.set_stats(_my_stats())
	player.terrain = terrain
	player.engine_volume = 1.0
	player.hurt.connect(_we_are_hit)
	Voice.say_later("move", 1.2)
	player.set_dust_color(map.dust)
	_label(player)
	player.limit_hit.connect(func() -> void:
		if state == State.AIM:
			hud.hint("Red flag: keep 5 m from the enemy" if player.position.x > player.limits.y - 4.0 else "You can't go back any further")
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
	hud.help_pressed.connect(_open_help)
	hud.map.allies = allies
	hud.enable(false)
	_film.z_index = 1
	add_child(_film)
	player.position.x = PLAYER_START
	_spawn_stage()
	_set_zones()
	_show_ammo()
	_intro()


func _label(t: Node2D, ally := false) -> void:
	var bar := TankLabel.new()
	bar.ally = ally
	bar.tank = t
	bar.z_index = 29
	add_child(bar)


## camps = dono fauj ka ilaqa (x = peeche ki had, y = aage). Aage ki had _fronts() lagata hai
func _set_zones() -> void:
	var shift := Vector2.ONE * AREA * stage
	camps = [PLAYER_ZONE + shift, ENEMY_ZONE + shift]
	_fronts()


## Kisi ka baayan aur daayan sira
func _edges(n: Node2D) -> Vector2:
	return n.edges() if n is EnemyBase else Vector2(n.position.x - NOSE, n.position.x + NOSE)


## Hamari sab se agli cheez / dushman ki sab se agli cheez
func _our_front() -> float:
	var x := _edges(player).y
	for a in allies:
		if is_instance_valid(a) and a.alive:
			x = maxf(x, _edges(a).y)
	return x


func _their_front() -> float:
	var x := INF
	for f in _living():
		x = minf(x, _edges(f).x)
	return x


## LAAL JHANDA: aap ka tank dushman ke 5 meter paas tak ja sakta hai, us se aage nahi
func _fronts() -> void:
	var front := _their_front() - GAP
	if front == INF:
		return
	camps[0].y = maxf(front, player.position.x + NOSE)
	player.limits = Vector2(minf(camps[0].x + 72.0, player.position.x), maxf(front - NOSE, player.position.x))
	var zones: Array[Vector2] = [Vector2(camps[0].x, front), Vector2(front + GAP, camps[1].y)]
	limits.zones = zones
	hud.map.zones = zones


## Dushman ka tank apni bari mein kahan tak hil sakta hai: apne saathi tankon aur base se hat kar, aur aap se 5 meter door
func _enemy_room(e: Tank) -> void:
	var a := maxf(camps[1].x + 72.0, _our_front() + GAP + NOSE)
	var b := camps[1].y - 72.0
	for f in _living():
		if f == e:
			continue
		if f is Tank:
			var mid := (f.position.x + e.position.x) * 0.5
			if f.position.x < e.position.x:
				a = maxf(a, mid + NOSE)
			else:
				b = minf(b, mid - NOSE)
		elif f is not Squad and f is not Heli:
			a = maxf(a, f.edges().y + NOSE + 20.0)      # base ke peeche hi
	e.limits = Vector2(minf(a, e.position.x), maxf(b, e.position.x))


# ------------------------------------------------------------- DUSHMAN
func _spawn_stage() -> void:
	old_foes = foes
	foes = []
	old_cars.append_array(cars)
	cars = []
	var shift := AREA * stage
	var air: bool = Game.heli_at(level, stage)
	match String(stages[stage]):
		"tank":
			_spawn_tank(3700.0 + shift)
		"duo":
			if air:
				_spawn_tank([3700.0, 3950.0].pick_random() + shift)
			else:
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
	if air:                               # doosre marhale mein helicopter: abhi screen se bahar, ilaqa khulte hi urta hua aata hai
		_spawn_heli((3300.0 if stages[stage] == "base" else [3280.0, 4150.0].pick_random()) + shift)
	siren_on = false
	clock = TIME
	waves = 0
	hud.set_foes(foes)


## backup = madad wala tank: HP kam, level ke sath nuqsaan zyada
func _spawn_tank(x: float, backup := false, king := false) -> Tank:
	var info := Game.enemy_for(level, _tank_count, king)
	_tank_count += 1
	if backup:
		info.hp = roundf(info.hp * (0.8 if king else 0.55))
	var t: Tank = TANK.instantiate()
	t.facing = -1
	units.add_child(t)
	t.dress(info.skin, info.parts)
	t.set_stats(info)
	t.error = info.error
	t.foe_name = info.name
	t.terrain = terrain
	t.engine_volume = 0.7
	t.limits = Vector2(-INF, INF)
	t.position = Vector2(x, terrain.height_at(x))
	t.set_dust_color(terrain.map.dust)
	t.died.connect(_foe_died.bind(t))
	t.hurts.event.connect(_part_event.bind(t))
	_label(t)
	foes.append(t)
	return t


func _spawn_heli(x: float, backup := false) -> Heli:
	var h := Heli.new()
	units.add_child(h)
	h.join(terrain, self, level, x, backup)
	h.died.connect(_foe_died.bind(h))
	_label(h)
	foes.append(h)
	return h


## Urta hua aata hai, camera us ke sath. Sab dekh lein tab jang
func _heli_flies_in(h: Heli) -> void:
	h.arrive()
	hud.banner("ENEMY HELICOPTER!", Color("ff7a54"))
	var t := 0.0
	while t < 4.5 and h.alive and not h.near():
		t += get_process_delta_time()
		camera.look_at_point(h.position + Vector2(-90, 70), lerpf(1.0, 1.25, clampf(t / 2.5, 0.0, 1.0)), 5.0)
		await film
	hud.note("IT FLIES: AIM HIGHER")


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
		if best == null or absf(spot_of(f).x - player.position.x) < absf(spot_of(best).x - player.position.x):
			best = f
	return best


## Tank ho, base ho ya dasta: us ki jagah
func spot_of(f: Node2D) -> Vector2:
	return f.center() if f is EnemyBase else f.position


## 1 = aap aur saathi, -1 = dushman, 0 = koi nahi (drum)
func _side(n: Node2D) -> int:
	if n == null:
		return 0
	return 1 if n == player or allies.has(n) else -1


## Dushman kis par waar kare: zyada tar aap par, kabhi saathiyon par
func _victim() -> Node2D:
	var r := randf()
	if is_instance_valid(friend) and friend.alive and r < 0.33:
		return friend
	if is_instance_valid(team) and team.alive and r > 0.84:
		return team
	return player


func _foe_died(f: Node2D) -> void:
	_kills += 1
	if f is Heli:
		_fell.append("heli_down" if f.mode == "still" else "kill_heli")
	else:
		_fell.append("kill" if f is Tank else ("kill_men" if f is Squad else "kill_base"))
	var last := _living().is_empty()
	if f is Tank:
		Game.did("tank")
		_reward(20 + level * 2)
		FX.float_text(f.position + Vector2(0, -190), "%s DESTROYED!" % f.foe_name, Color("ff7a3c"), 40)
	elif f is Squad:
		_reward(15 + level)
		FX.float_text(spot_of(f) + Vector2(0, -130), "SQUAD ELIMINATED!", Color("ff7a3c"), 36)
	elif f is Heli:
		hud.banner("PILOTS ATTACK!" if f.mode == "still" else "HELICOPTER DESTROYED!", Color("ff7a3c"))
		_reward(35 + level * 3)
	else:
		FX.float_text(spot_of(f) + Vector2(0, -240), "BASE DESTROYED!", Color("ff7a3c"), 46)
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
	var clear: Array[Vector2] = []
	var posts: Array[float] = []
	for i in stages.size():
		var s := AREA * i
		posts.append_array([ENEMY_ZONE.x + s, ENEMY_ZONE.y + s])
		clear.append(Vector2(PLAYER_START + s, 260))         # yahan aap ka tank khara hota hai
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
		var s := Prop.new()
		props.add_child(s)
		s.setup("sign", terrain, ENEMY_ZONE.x - 60.0 + AREA * i)


# ------------------------------------------------------------- 1. INTRO
func _intro() -> void:
	player.limits = Vector2(-INF, INF)
	player.position.x = PLAYER_START - 300.0
	player.position.y = terrain.height_at(player.position.x)
	var first := foes[0]
	var focus := spot_of(first)
	camera.jump(focus + Vector2(-160, -90), 1.0)
	FX.prewarm(focus + Vector2(0, -700))
	var nothing := func() -> void: pass
	if first is Tank:
		var post: float = first.position.x
		first.position.x += 260.0
		first.position.y = terrain.height_at(first.position.x)
		if _is_king(first):
			await _king_scene(first)
		_drive_to(first, post, nothing, 1.7)
	siren_on = first is EnemyBase
	await wait(0.4)
	hud.mission_card(level, terrain.map.name, Game.goals_for(level))
	await wait(1.6)
	camera.look_at_point(_home() + Vector2(300, 0), AIM_ZOOM, 2.4)
	await _drive_to(player, PLAYER_START, nothing, 1.9)
	siren_on = false
	_set_zones()
	await wait(0.4)
	_start_player_turn()


# ------------------------------------------------------------- 2. AAP KI BARI
func _start_player_turn() -> void:
	_burn(player)
	if not player.alive:
		await _player_down()
		return
	for f in foes:                         # agle ilaqe mein TIGER khara mila
		if _is_king(f) and f.alive and not f.has_meta("seen"):
			state = State.EVENT
			await _king_scene(f)
			f.autopilot = 1.0
	if clock <= 0.0 and waves < WAVES:       # waqt khatam: pehle dushman ki madad pohanchti hai
		await _reinforce()
	_new_wind()
	player.fuel = player.max_fuel
	hud.tidy_foes(foes)
	turn_left = TURN
	_take_aim()
	if ammo != 0 and _ammo_count(ammo) == 0:
		ammo = 0
	_show_ammo()
	hud.banner("YOUR TURN")
	for f in foes:                        # pehli dafa helicopter saamne: kaise maarna hai
		if f is Heli and f.alive and level <= 5 and not f.has_meta("told"):
			f.set_meta("told", true)
			_turns += 2
			hud.hint("Helicopter in the air! Hit it directly with your rocket", 5.0)
			return
	if player.frozen:
		Voice.say("frozen", true)
		hud.hint("Tracks frozen! You cannot move this turn, but you can fire", 3.0)
	elif player.jammed:
		hud.hint("EMP hit! Your aim line is shorter for this turn", 3.0)
	elif player.hurts.stage("track") >= 10:
		hud.hint("Track broken: use a REPAIR KIT to move faster", 3.0)
	elif not first_run and level <= 4 and _turns < 2:
		_turns += 1
		hud.hint(["Clear the area before the timer ends, or enemy backup arrives!",
			"Need help? Tap the soldier button at the top left"][_turns - 1], 5.0)
	elif first_run:
		_turns += 1
		hud.hint(["Drag on the screen to aim, then press the red button", "Drag up for a higher shot, right for more power",
			"Look at the wind arrow. It pushes your rocket"][mini(_turns, 3) - 1], 6.0)


func _take_aim() -> void:
	_fronts()
	state = State.AIM
	player.crew.show_up(true)
	_aim_view()
	hud.enable(true)


## Ghari sirf jang mein chalti hai (film, revive ya HELP ka panel khula ho to ruki rehti hai)
func _run_clock(delta: float) -> void:
	var on := waves < WAVES and state in [State.AIM, State.FLY, State.ENEMY]
	if on and clock > 0.0:
		var was := ceili(clock)
		clock = maxf(clock - delta, 0.0)
		var now := ceili(clock)
		if now != was:
			if now <= 10:
				Sfx.ui("ui_beep", -9.0, 1.0 if now > 3 else 1.25)
			elif now == 30:
				hud.hint("30 seconds left! Enemy backup is on the way", 3.0)
				Sfx.ui("radio", -8.0)
				Voice.say("hurry", true)
				_warm_up()
	hud.show_clock(clock if waves < WAVES else -1.0)
	if on and clock <= 0.0 and player.alive and not _living().is_empty():
		_reinforce_now()


## Aap ki bari ke 25 second. Sirf nishana lagate waqt chalte hain (HELP, ad, pause aur madad ke manzar mein ruke rehte hain)
func _run_turn(delta: float) -> void:
	if state != State.AIM or not player.alive:
		return
	var was := ceili(turn_left)
	turn_left = maxf(turn_left - minf(delta, 0.1), 0.0)
	var now := ceili(turn_left)
	if now != was:
		if now == 10:
			hud.hint("10 seconds left! Fire, or you lose this turn", 3.0)
		if now <= 5 and now > 0:
			Sfx.ui("ui_beep", -6.0, 1.0 if now > 1 else 1.25)
			Game.vibrate(25)
	hud.show_turn(turn_left, TURN)
	if turn_left <= 0.0:
		_time_out()


func _time_out() -> void:
	state = State.FLY
	if viewing:
		_aim_view()
	hud.enable(false)
	_show_ammo()
	_drag = false
	_touches.clear()
	player.drive = 0.0
	_shot_dealt = 0.0
	hud.banner("TIME OUT!", Color("ff5a3c"))
	hud.hint("Fire within 25 seconds, or the enemy takes the turn", 3.0)
	Sfx.ui("ui_error", -2.0)
	Game.vibrate(120)
	await wait(1.4)
	await _end_turn()


func _process(delta: float) -> void:
	film.emit()
	if not _hold:
		tick.emit()
	_run_clock(delta)
	_run_turn(delta)
	# tank hamesha dushman ki taraf munh rakhte hain
	var foe := _target()
	if player.alive and foe and state != State.ADVANCE:
		player.facing = 1 if spot_of(foe).x > player.position.x else -1
	for f in foes:
		if f is Tank and f.alive and player.alive:
			f.facing = 1 if player.position.x > f.position.x else -1
	if foe and is_instance_valid(friend) and friend.alive and state != State.ADVANCE:
		friend.facing = 1 if spot_of(foe).x > friend.position.x else -1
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
		var on_screen: Vector2 = get_viewport().get_canvas_transform() * (spot_of(foe) + Vector2(0, -60))
		hud.point_to(on_screen, maxi(roundi((_edges(foe).x - _edges(player).y if foe.position.x >= player.position.x or foe is EnemyBase else _edges(player).x - _edges(foe).y) / METER), 0))
	else:
		hud.no_pointer()


func _axis(neg: String, pos: String, neg_keys: Array, pos_keys: Array) -> float:
	var v := 0.0
	if hud.held.get(neg, false) or neg_keys.any(Input.is_physical_key_pressed): v -= 1.0
	if hud.held.get(pos, false) or pos_keys.any(Input.is_physical_key_pressed): v += 1.0
	return v


func _unhandled_input(event: InputEvent) -> void:
	if _scene_on and _can_skip:            # TIGER ka manzar: chhune se aage barh jata hai
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
			_scene_skip = true
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_P: _back()
			KEY_H: _open_help()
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
	if ammo == 2:
		Game.did("air")
	hud.enable(false)
	_show_ammo()
	_drag = false
	_touches.clear()
	player.drive = 0.0
	_shot_dealt = 0.0
	Voice.say("air" if ammo == 2 else "fire", false, 0.75)
	var had := _kills
	_fell.clear()
	await _shoot(player, ammo)
	if player.alive:
		if _kills > had:
			if not _living().is_empty():
				Voice.say(_who_fell(), true)
		elif _shot_dealt >= 6.0:
			Voice.say("hit", false, 0.7)
		else:
			Voice.say("miss", false, 0.6)
	await _end_turn()


## Ek hi rocket se kai gaye to sab se baray ka naam
func _who_fell() -> String:
	for w: String in ["kill_heli", "heli_down", "kill_base", "kill"]:
		if _fell.has(w):
			return w
	return "kill_men"


## Aap ki bari khatam (fire kiya ya waqt nikal gaya): saathi fire karte hain, phir dushman
func _end_turn() -> void:
	if player.frozen:
		player.set_frozen(false)
	player.slowed = maxi(player.slowed - 1, 0)
	player.jammed = false
	if not player.alive:                  # apna hi rocket apne upar
		await _player_down()
		return
	player.crew.show_up(false)            # commander andar, darwaza band: ab dushman ki bari
	await _ally_turns()
	while busy():                         # girte hue tank ka manzar poora hone do
		await tick
	if not player.alive:                  # paas ka drum phat gaya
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
	var t: Array[Node2D] = []               # sirf mukhalif taraf. Apne saathi ke upar se gola guzar jata hai
	var side := _side(shooter)
	if side != 1 or shooter == player:
		t.append(player)
	if side != 1:
		t.append_array(allies)
	if side != -1:
		t.append_array(foes)
	elif shooter is Tank:
		t.append(shooter)
	for d in props.get_children():
		if d is Prop and d.solid:
			t.append(d)
	if side == 1:                           # khari military car bhi gola rokti hai
		for j in cars:
			if is_instance_valid(j) and j.alive and j.parked:
				t.append(j)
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
	if t != player and Game.is_king(t.skin):
		Voice.say("bounce", false, 0.6)
	if shooter == player and t.skin == Game.STORM and not _told_storm and not Game.duel_open:
		_told_storm = true
		_storm_tip()
	if shooter == player:
		_shot_dealt += spec.damage * 0.12


## Pehli dafa STORM MARK 1 se rocket mura: khiladi ko tareeqa batana
func _storm_tip() -> void:
	await wait(1.0)
	hud.hint("Rockets bounce off STORM MARK 1. Hit the ground next to it", 4.0)


## Tank ka fire: rocket(s) chala kar un ke phatne tak intezar
func _shoot(tank: Tank, kind: int, goal: Node2D = null) -> void:
	state = State.FLY
	var r := tank.rocket()
	var spec := rocket_spec(tank, kind == 1)
	if kind == 2:
		spec.merge({"marker": true, "smoke": "f0402a", "glow": "ff5a3c"}, true)
	_last_hit = Vector2.INF
	for f in foes:
		if f is Heli:
			f.passed = ""
	for i in (1 if kind == 2 else int(r.shots)):
		if i > 0:
			await wait(0.26)
		var p := launch(spec, tank.muzzle_pos(), tank.aim_dir() * _speed(tank.power, r), tank)
		p.whistle = "shell_fly"
		if kind != 2:
			p.cluster = Game.TANKS[tank.skin].id == "viper"
			if Game.TANKS[tank.skin].id == "tsunami":
				p.seek = _target() if tank == player else goal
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
		var off := roundi((_last_hit.x - spot_of(_target()).x) * player.facing / METER)
		var up := _target() as Heli
		if up and up.passed != "":            # helicopter: rocket us ke oopar se guzra ya neeche se
			hud.hint("Too high! It passed over the helicopter" if up.passed == "over" else "Too low! It passed under the helicopter", 2.4)
		else:
			hud.hint("%d m too %s" % [absi(off), "far" if off > 0 else "short"], 2.4)
		await wait(0.4)


## Dhamaka: effect + gadha + tank, base, darakht aur drum par asar
func blast(pos: Vector2, spec: Dictionary, direct: Node2D, by: Node2D) -> void:
	var fx: String = spec.get("fx", "fire")
	var id: String = spec.get("id", "ranger")
	var air := direct is Heli              # hawa mein laga: zameen par gadha nahi
	if direct is Squad:                   # soldier ko laga: dhamaka zameen par hi hota hai
		direct = null
	var hit_tank := direct as Tank
	var hit_base := direct as EnemyBase
	var side := _side(by)
	_rock_all(pos, spec.size)
	FX.explosion(pos, spec.size, terrain.map.dust, ("hit_" if hit_tank or air else "ground_") + id, fx)
	if is_instance_valid(watching) or by == player:
		camera.look_at_point(pos + Vector2(0, -70), 1.0, 3.6)
	if not air:
		terrain.crater(pos if direct == null else Vector2(pos.x, terrain.height_at(pos.x)), spec.crater * (1.0 if direct == null else 0.6))
	if direct == null:
		FX.smolder(pos + Vector2(0, spec.crater * 0.45), spec.size)
		Sfx.play("dirt", pos, -8.0)
	if fx == "napalm":
		FX.ground_fire(pos, terrain)
	for p in props.get_children():
		if p is Prop:
			p.blast(pos, spec.radius)
	for j in cars + old_cars:
		if is_instance_valid(j):
			j.blast(pos, spec.radius, spec.damage)
	# tanks
	for t in _tanks():
		if t.alive and (t == by or side == 0 or _side(t) != side):       # saathi ko apna gola nahi lagta
			_hurt_tank(t, pos, spec, t == hit_tank, by)
	# base aur soldiers
	for f: Node2D in foes + allies:
		if f is EnemyBase and f.alive and f != by and (side == 0 or _side(f) != side):
			var dealt: float = f.blast(pos, spec.damage, spec.radius, spec)
			if dealt >= 1.0:
				FX.float_text(pos + Vector2(0, -90), "-%d" % roundi(dealt))
				if by == player:
					_shot_dealt += dealt
				if side == 1 and _side(f) == -1:
					_reward(roundi(dealt * 0.5))
	if hit_tank or hit_base:
		FX.metal_hit(pos, (pos - direct.global_position).normalized() if hit_tank else Vector2.UP)
	if player.alive and player.hp < player.max_hp * 0.3 and not _alarmed:
		_alarmed = true
		Sfx.ui("alarm", -8.0)
		hud.hint("Low HP! Use a repair kit", 2.0)


## Maidan ke saare tank: aap, dost aur dushman
func _tanks() -> Array[Tank]:
	var out: Array[Tank] = [player]
	for f: Node2D in foes + allies:
		if f is Tank:
			out.append(f)
	return out


const SHOUTS := [["CRITICAL!", "ff7a3c", 36, -165], ["TIGER STRIKE!", "ff5a2e", 40, -230], ["WEAK SPOT HIT!", "ffd34d", 32, -230], ["FROZEN!", "9fe0ff", 32, -200],
	["SYSTEMS JAMMED!", "6ff0ff", 32, -200], ["BURNING!", "ff9a4a", 32, -200], ["ARMOUR BROKEN!", "ffd34d", 32, -200], ["TRACKS CRIPPLED!", "ffb27a", 32, -200],
	["STORM STRIKE!", "ff5a2e", 40, -230]]
var crit_odds := 0.8


func _shout(t: Tank, i: int) -> void:
	FX.float_text(t.position + Vector2(0, SHOUTS[i][3]), SHOUTS[i][0], Color(SHOUTS[i][1]), SHOUTS[i][2])


func _hurt_tank(t: Tank, pos: Vector2, spec: Dictionary, direct: bool, by: Node2D) -> void:
	var dmg: float = spec.damage
	var zone := ""
	if direct:
		zone = t.hit_zone(pos)
		if zone == "turret":
			dmg *= 1.3
			_shout(t, 0)
		elif zone == "track" or zone == "barrel":
			dmg *= 0.85
	else:
		var d := maxf(pos.distance_to(t.global_position + Vector2(0, -28)) - 45.0, 0.0)
		dmg *= 0.85 * clampf(1.0 - d / spec.radius, 0.0, 1.0)
	if dmg < 1.0:
		return
	t.killer = spec.get("id", "ranger")
	var fx: String = spec.get("fx", "fire")
	if direct and spec.get("power", "") == "crit" and randf() < crit_odds:      # TIGER aur STORM MARK 1: 5 mein se 4 nishane jaan lewa
		dmg *= 1.5
		_shout(t, 8 if spec.get("id", "") == "storm" else 1)
		camera.punch(0.18)
	if t.cracked:                         # Ranger ne armour tora tha: yeh waar zyada lagta hai
		t.cracked = false
		dmg *= 1.4
		_shout(t, 2)
	var real := t.take_damage(dmg, pos, zone, fx == "plasma")
	FX.float_text(t.position + Vector2(0, -115), "-%d" % maxi(roundi(real), 1))
	if _side(t) == -1 and _side(by) == 1:
		if by == player:
			_shot_dealt += real
			Game.did("damage", roundi(real))
			if zone == "turret":
				Game.did("crit")
		_reward(roundi(real * 0.6))
	if not t.alive:
		return
	if direct:       # rocket ka khaas asar sirf seedha lagne par. Paas girne se aim, chain ya engine par kuch nahi hota
		match fx:
			"ice":
				t.set_frozen(true)
				_shout(t, 3)
			"emp":
				t.jammed = true
				t.error = minf(t.error + 7.0, 18.0)
				_shout(t, 4)
			"napalm":
				t.burn_turns = 3
				t.burn_damage = spec.damage * 0.28
				_shout(t, 5)
		match String(spec.get("power", "")):
			"crack":
				t.cracked = true
				_shout(t, 6)
			"cripple":
				t.slowed = 2
				_shout(t, 7)


## Qareeb phatne wale rocket se tank hilte hain, nuqsaan na bhi ho
func _rock_all(at: Vector2, size: float) -> void:
	for t in _tanks():
		var d := t.position.distance_to(at)
		var far := 330.0 * size
		if t.alive and d < far:
			t.rock(at, (1.0 - d / far) * minf(size, 1.4))


## Aag lagi ho to bari ke shuru mein thora nuqsaan
func _burn(f: Node2D) -> void:
	var real: float = f.burn_tick()
	if real >= 1.0:
		FX.float_text(spot_of(f) + Vector2(0, -130), "-%d BURN" % roundi(real), Color("ff9a4a"), 32)
		if _side(f) == -1:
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
	c *= Game.COMBAT
	_earned += c
	hud.earned(_earned)
	Sfx.ui("coin", -6.0, randf_range(0.95, 1.08))


## Military car phat gayi
func _car_boom(j: Jeep) -> void:
	_blasting += 1
	await wait(0.12)
	if is_instance_valid(j) and not j.is_queued_for_deletion():
		var at := j.global_position + Vector2(0, -16)
		j.burn()
		_reward(12)
		FX.float_text(at + Vector2(0, -60), "CAR DESTROYED!", Color("ffd34d"), 30)
		blast(at, DRUM, null, null)
	_blasting -= 1


## Tank ke raaste mein aane wale darakht gir jate hain, car kuchal jati hai
func _push_trees() -> void:
	for t in _tanks():
		if absf(t.speed) < 25.0 or not t.alive:
			continue
		var nose := t.position.x + signf(t.speed) * 74.0
		var reach := 14.0 + absf(t.speed) * 0.05
		for p in props.get_children():
			if p is Prop and absf(p.position.x - nose) < reach:
				p.push(signf(t.speed))
		if t == player or t in allies:
			for j in cars + old_cars:
				if is_instance_valid(j) and j.parked and absf(j.position.x - nose) < 34.0 + reach:
					if j._flat < 1.0:
						t.rock(j.position, 0.5)
					j.crush(signf(t.speed))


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
	var who: Node2D = null
	for t in _tanks():
		if _side(t) != _side(by) and t.alive and t.hit_test(p + Vector2(0, -20)):
			who = t
	blast(p, {"id": "volt", "damage": damage, "radius": 90.0, "crater": 30.0, "size": 0.8, "fx": "emp"}, who, by)


# ------------------------------------------------------------- 4. DUSHMAN KI BARI
func _enemy_turns() -> void:
	state = State.ENEMY
	_new_wind()
	var list := _living()
	# bohat dushman hon to ek bari mein sab nahi, 2 ya 3 tank fire karte hain (warna bari bohat lambi ho jati)
	var guns: Array[Node2D] = []
	guns.assign(list.filter(func(f: Node2D) -> bool: return f is Tank))
	guns.shuffle()
	guns.resize(mini(guns.size(), 2 if level < 20 else 3))
	for f in list:
		if not f.alive:
			continue
		_burn(f)
		while busy():                     # jal kar girta hua helicopter: pehle us ka manzar poora ho
			await tick
		if not player.alive:
			await _player_down()
			return
		if not f.alive:
			if not (f is Tank and f.end):    # us ka manzar pehle hi poora ho chuka
				await wait(1.4)
			continue
		if f is Tank and not guns.has(f):
			f.set_frozen(false)
			f.slowed = maxi(f.slowed - 1, 0)
			f.jammed = false
			continue
		var goal := _victim()
		if f is Squad:
			hud.banner("SOLDIERS ATTACK!", Color("ffc98a"))
			await _squad_turn(f, goal)
		elif f is Heli:
			hud.banner("HELICOPTER ATTACKS!", Color("ffc98a"))
			await _heli_turn(f, goal)
		elif f is EnemyBase:
			await _base_turn(f, goal)
		else:
			hud.banner("ENEMY TURN" if list.size() == 1 else "%s ATTACKS!" % f.foe_name, Color("ffc98a"))
			await _tank_turn(f, goal)
		while busy():                     # aakhri rocket girne se pehle bari na badle
			await tick
		if not player.alive:
			await _player_down()
			return
	if _living().is_empty():
		_stage_clear()
	else:
		_start_player_turn()


func _base_turn(b: EnemyBase, goal: Node2D) -> void:
	hud.banner("BASE UNDER ALERT!", Color("ff9b52"))
	siren_on = true
	camera.look_at_point(spot_of(b) + Vector2(-60, -100), 0.9, 2.8)
	await wait(1.3)
	state = State.ENEMY
	# pehle soldiers fire karte hue qareeb se, phir goliyan jahan ja rahi hain
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void:
		if watching == null and state == State.ENEMY:
			camera.look_at_point((spot_of(b) + spot_of(goal)) * 0.5 + Vector2(0, -160), 0.5, 2.6))
	await b.attack(goal)
	await wait(0.7)
	siren_on = false


## Soldiers ka dasta: pehle un ko qareeb se, phir poora maidan jahan goliyan ja rahi hain
func _squad_turn(s: Squad, goal: Node2D) -> void:
	state = State.ENEMY
	watching = null
	camera.look_at_point(spot_of(s) + Vector2((spot_of(goal).x - spot_of(s).x) * 0.08, -70), 1.05, 3.0)
	await wait(0.8)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void:
		if watching == null and state == State.ENEMY:
			var far := absf(spot_of(s).x - spot_of(goal).x)
			camera.look_at_point((spot_of(s) + spot_of(goal)) * 0.5 + Vector2(0, -150), clampf(get_viewport_rect().size.x / (far + 700.0), 0.34, 0.8), 2.6))
	await s.attack(goal)
	tw.kill()
	await wait(0.5)


## Helicopter ki bari: pehle us ke sath, phir jahan goliyan ja rahi hain
func _heli_turn(h: Heli, goal: Node2D) -> void:
	state = State.ENEMY
	watching = null
	trailing = null
	var t := [0.0]
	var follow := func() -> void:
		t[0] += get_process_delta_time()
		if state != State.ENEMY or _hold or not h.alive or h.downed:
			return
		if t[0] < 1.7:
			camera.look_at_point(h.position + Vector2(-40, 50), 0.95, 3.4)
		elif not h.guiding:                 # missile ke sath camera khud chalta hai
			var far := absf(h.position.x - spot_of(goal).x)
			camera.look_at_point((h.position + spot_of(goal)) * 0.5 + Vector2(0, 20), clampf(get_viewport_rect().size.x / (far + 620.0), 0.36, 0.85), 3.0)
	tick.connect(follow)
	await h.attack(goal)
	tick.disconnect(follow)
	await wait(0.6)


func _tank_turn(e: Tank, goal: Node2D) -> void:
	state = State.ENEMY
	_trail(e)
	e.fuel = e.max_fuel
	e.crew.show_up(true)                  # is tank ka commander bahar
	if e != friend:
		_enemy_room(e)
	var rush := 0.55 if foes.size() > 2 else 1.0       # bohat dushman hon to intezar kam
	await wait(1.0 * rush)
	var middle := (e.limits.x + e.limits.y) * 0.5
	var away := clampf((middle - e.position.x) / 500.0, -1.0, 1.0)
	e.drive = 1.0 if randf() < 0.5 + away * 0.45 else -1.0      # thora sa hilta hai
	await wait(randf_range(0.4, 1.3))
	e.drive = 0.0
	await wait(0.7 * rush)
	var kind := 1 if level >= 3 and randf() < minf(0.10 + level * 0.02, 0.4) else 0
	var best: Vector2 = await _find_shot(e, goal)
	var elev := clampf(best.x + randfn(0.0, e.error * 0.16), 5.0, Tank.MAX_ELEV)
	var pw := clampf(best.y + randfn(0.0, e.error * 0.24), 15.0, 100.0)
	e.error = maxf(e.error * 0.88, 4.5)
	var tw := create_tween().set_parallel()
	var time := clampf(absf(elev - e.elevation) / 32.0, 0.5, 1.6) / e.elevation_factor()
	tw.tween_property(e, "elevation", elev, time).set_trans(Tween.TRANS_SINE)
	tw.tween_property(e, "power", pw, time)
	await tw.finished
	await wait(0.35 * rush)
	trailing = null
	await _shoot(e, kind, goal)
	e.crew.show_up(false)
	state = State.ENEMY
	if e.frozen:
		e.set_frozen(false)
	e.slowed = maxi(e.slowed - 1, 0)
	e.jammed = false


## Dushman bohat se angle/power aazma kar sab se qareeb wala chunta hai.
## Kaam kai frames mein banta hai taake game na atke.
func _find_shot(from: Tank, to: Node2D) -> Vector2:
	var goal := spot_of(to) + Vector2(0, -25)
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
			d += maxf(e - 52.0, 0.0) * 0.5            # bohat oonchi fire se bachna: rocket der tak ghayab rehta hai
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
	hud.enable(false)
	while busy():
		await tick
	state = State.ADVANCE
	watching = null
	await wait(1.9)
	if not player.alive:                  # aakhri dhamake ke baad drum phata aur aap bhi gaye
		await _player_down()
		return
	if stage + 1 >= stages.size():
		_win()
		return
	hud.banner("AREA CLEAR!", Color("9be36a"))
	Voice.say("clear", true)
	Sfx.ui("win", -8.0, 1.3)
	var heal := player.max_hp * 0.3
	player.repair(heal)
	FX.float_text(player.position + Vector2(0, -110), "FIELD REPAIR +%d" % roundi(heal), Color("9be36a"), 30)
	await wait(1.3)
	stage += 1
	_spawn_stage()
	# agla ilaqa: tank khud tez chal kar jata hai, darakht girte jate hain
	var goal := PLAYER_START + AREA * stage
	await _mount_up()
	hud.advance(true)
	_allies_follow(goal)
	player.limits = Vector2(-INF, INF)
	player.fuel = player.max_fuel
	player.facing = 1
	player.elevation = 12.0
	player.autopilot = 3.6
	player.drive = 1.0
	var stuck := 0.0
	while player.position.x < goal - player.stop_gap() and stuck < 20.0:
		camera.look_at_point(player.position + Vector2(260, -110), 0.72, 3.2)
		stuck += get_process_delta_time()
		player.cruise(goal - player.position.x, 3.6)
		_lead_friend()
		await tick
	player.drive = 0.0
	stuck = 0.0
	while (not _lead_friend() or absf(player.speed) > 5.0) and stuck < 5.0:      # dono ruk jayein
		camera.look_at_point(player.position + Vector2(120, -110), 0.72, 3.2)
		stuck += get_process_delta_time()
		await tick
	player.autopilot = 1.0
	if _has_friend() and absf(friend.position.x - player.position.x) < 230.0:
		await _drive_to(friend, player.position.x - 330.0, func() -> void: camera.look_at_point(player.position + Vector2(0, -110), 0.72, 3.2), 1.9)
	_set_zones()
	_allies_settle()
	hud.advance(false)
	for f in old_foes:                    # purane malbe ab peeche reh gaye
		if is_instance_valid(f):
			f.queue_free()
	old_foes = []
	for j in old_cars:
		if is_instance_valid(j):
			j.queue_free()
	old_cars = []
	# samne kya hai?
	var is_base: bool = stages[stage] == "base"
	siren_on = is_base
	var heli: Heli = foes[-1] as Heli
	var one := foes.size() == (2 if heli else 1)
	var focus := spot_of(foes[0]) if one else (spot_of(foes[0]) + spot_of(foes[1])) * 0.5
	camera.look_at_point(focus + Vector2(0, -100), 0.85 if one else 0.7, 2.4)
	await wait(0.8)
	if is_base:
		hud.banner("DESTROY: %s" % foes[0].data.name, Color("ff9b52"))
		Voice.say("base", true)
	else:
		hud.banner("ENEMY AHEAD!" if one else "TWO ENEMIES AHEAD!", Color("ffc98a"))
	await wait(2.0 if heli == null else 1.5)
	siren_on = false
	if heli:
		state = State.EVENT
		await _heli_flies_in(heli)
		await wait(0.6)
	_start_player_turn()


# ------------------------------------------------------------- 6. TANK TABAH: AD / DIAMONDS SE WAPSI
func _player_down() -> void:
	hud.enable(false)
	while busy():                         # aap ke tank ki tabahi ka manzar
		await tick
	state = State.DOWN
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
			hud.hint(Ads.why_not(), 2.0)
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
	clock = maxf(clock, 60.0)             # wapas aate hi dushman ki madad na aa jaye
	_alarmed = false
	var drop := Airdrop.new()
	add_child(drop)
	var zone: Vector2 = camps[0]
	await drop.run(self, player, clampf(player.position.x, zone.x + 260.0, zone.y - 260.0))
	drop.queue_free()
	_set_zones()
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
	var bonus := Game.mission_pay(level, stars, stages.size())
	var gems := 1 if level % 5 == 0 and level >= Game.level else 0      # diamonds bohat rare: har 5th mission par ek
	Game.wins += 1
	Game.did("win")
	Game.did("play")
	if stars == 3:
		Game.did("stars")
	Game.gain_xp(40 + stars * 10)
	Game.level = level + 1 if Game.unlocked else maxi(Game.level, level + 1)
	Game.seen = true
	Game.earn(_earned + bonus, gems)
	Sfx.ui("win", -2.0)
	hud.banner("VICTORY!", UI.YELLOW)
	Voice.say("win", true)
	await _finish(true, stars, _earned + bonus, gems)


func _lose() -> void:
	state = State.OVER
	await wait(0.4)
	Game.seen = true
	Game.did("play")
	Game.gain_xp(10)
	Game.earn(_earned + 1000, 0)
	Sfx.ui("lose", -2.0)
	hud.banner("DEFEATED", Color("ff8a70"))
	Voice.say("lose", true)
	await _finish(false, 0, _earned + 1000, 0)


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


# ------------------------------------------------------------- 7. WAQT KHATAM: DUSHMAN KI MADAD
## TIME KHATAM: usi lamhe dushman ki madad aati hai, chahe kisi ki bhi bari ho.
## Bari, hawa mein ura hua rocket aur camera sab wahin ruk jate hain, manzar ke baad wahin se chalte hain.
func _reinforce_now() -> void:
	if state == State.AIM:
		await _reinforce()
		turn_left = maxf(turn_left, 10.0)       # manzar ke baad sambhalne ka waqt
		_take_aim()
		_show_ammo()
		return
	var was := state
	var eye := watching
	var look := [camera.want_pos, camera.want_zoom]
	_hold = true
	shells.process_mode = Node.PROCESS_MODE_DISABLED
	for t in _tanks():
		if t.alive:
			t.drive = 0.0
	await _reinforce()
	shells.process_mode = Node.PROCESS_MODE_INHERIT
	state = was
	watching = eye if is_instance_valid(eye) else null
	camera.look_at_point(look[0], look[1], 4.0)
	_hold = false


## Level ke hisab se: shuru mein 2 soldier ya 1 tank, aage 7 soldier ya 4 tank tak
func _backup_plan() -> Dictionary:
	# kabhi kabhi madad mein HELICOPTER aata hai (ek waqt mein ek hi)
	if level >= 2 and randf() < HELI_ODDS and not _living().any(func(f: Node2D) -> bool: return f is Heli):
		return {"tanks": 0, "men": 0, "behind_base": false, "tiger": false, "heli": true}
	var tanks := 0
	var men := 0
	for f in _living():
		if f is Tank: tanks += 1
		elif f is Squad: men += f.men.size()
	var at_base: bool = foes[0] is EnemyBase and foes[0] is not Squad and foes[0] is not Heli and foes[0].alive
	var t := mini(clampi(1 + level / 6, 1, 4), (2 if at_base else MAX_TANKS) - tanks)
	var m := mini(clampi(2 + level / 3, 2, MAX_MEN), MAX_MEN - men)
	if t > 0 and m > 0 and (level <= 2 or randf() < (0.75 if at_base else 0.5)):
		t = 0                              # sirf soldiers: military car mein
	# TIGER zyada tar madad ke sath aata hai: level 5 se, ek mission mein ek hi
	var room := (2 if at_base else MAX_TANKS) - tanks
	var tiger := level >= 5 and not _met_tiger and room > 0 and randf() < TIGER_ODDS
	if tiger:
		t = clampi(t, 1, mini(2, room))
	if t > 0:                             # tank ke sath thore soldiers, usi par baithe hue
		m = mini(m, clampi(1 + level / 7, 1, 3))
	return {"tanks": maxi(t, 0), "men": maxi(m, 0), "behind_base": at_base, "tiger": tiger, "heli": false}


## Khaali jagah: baaqi tankon se sab se door
func _free_post(zone: Vector2, taken: Array[float]) -> float:
	var best := (zone.x + zone.y) * 0.5
	var best_d := -1.0
	var x := zone.x
	while x <= zone.y:
		var d := INF
		for o in taken:
			d = minf(d, absf(o - x))
		if d > best_d:
			best_d = d
			best = x
		x += 20.0
	return best


## Sniper ke liye sab se oonchi jagah (baaqi soldiers aur tankon se hat kar)
func _high_post(zone: Vector2, taken: Array[float]) -> float:
	var blocked: Array[float] = []                 # rait ki bori ya drum ke peeche nahi, saaf jagah
	for p in props.get_children():
		if p is Prop and p.position.x > zone.x - 100.0 and p.position.x < zone.y + 100.0:
			blocked.append(p.position.x)
	var best := zone.x
	var best_y := INF
	var x := zone.x
	while x <= zone.y:
		var near := false
		for o in taken:
			near = near or absf(o - x) < 95.0
		for o in blocked:
			near = near or absf(o - x) < 58.0
		var y := terrain.height_at(x) + (900.0 if near else 0.0) + maxf(absf(terrain.height_at(x + 16.0) - terrain.height_at(x - 16.0)) - 14.0, 0.0) * 6.0
		if y < best_y:
			best_y = y
			best = x
		x += 16.0
	return best


## Soldiers ki jagahein: `want` ke aas paas, ek doosre se fasle par
func _post_near(want: float, zone: Vector2, taken: Array[float], gap: float) -> float:
	for i in 80:
		var off := ceilf(i * 0.5) * 24.0 * (1.0 if i % 2 else -1.0)
		var x := want + off
		if x < zone.x or x > zone.y:
			continue
		var ok := true
		for o in taken:
			ok = ok and absf(o - x) >= gap
		if ok:
			return x
	return clampf(want + randf_range(-200, 200), zone.x, zone.y)


func _foe_squad() -> Squad:
	for f in foes:
		if f is Squad:
			return f
	var s := Squad.new()
	units.add_child(s)
	s.start(terrain, self, level)
	s.reward.connect(func(c: int, p: Vector2) -> void:
		_reward(c)
		FX.float_text(p + Vector2(0, -40), "+%d" % c, UI.YELLOW, 24))
	s.died.connect(_foe_died.bind(s))
	foes.append(s)
	return s


## Jang ka mahol: dushman ki apni zameen par dhamaka (sirf manzar, kisi ko nuqsaan nahi)
func _war_boom(x: float, size: float) -> void:
	for f in foes:                                 # apni hi fauj ke upar na phate
		if f is Tank and absf(f.position.x - x) < 190.0:
			x = f.position.x + 230.0
	for f in foes:
		if f is Squad:
			for s in f.men:
				if absf(s.position.x - x) < 70.0:
					x = s.position.x + 100.0
	var p := Vector2(x, terrain.height_at(x) - 6.0)
	FX.boom(p, size, terrain.map.dust, "fire")
	FX.smolder(p, size)
	Sfx.play("explosion", p, -7.0, randf_range(0.75, 0.95))
	FX.shake(0.16)


## Roshni ka gola (flare): upar jata hai, laal roshni karta hua dheere utarta hai
func _flare(x: float) -> void:
	var root := Node2D.new()
	var y := terrain.height_at(x)
	root.position = Vector2(x, y)
	root.z_index = 3
	var tail := FX.stream("smoke", 26, 1.7, Color(1.0, 0.72, 0.62, 0.4), 3.0, 12.0, Vector2(0, -8), 0.06, 0.32)
	root.add_child(tail)
	var glow := Sprite2D.new()
	glow.texture = FX.TEX.glow
	glow.material = FX.add_material
	glow.modulate = Color(1.0, 0.32, 0.16)
	glow.scale = Vector2.ONE * 0.4
	root.add_child(glow)
	var core := Sprite2D.new()
	core.texture = FX.TEX.glow
	core.material = FX.add_material
	core.modulate = Color(1.0, 0.92, 0.8)
	core.scale = Vector2.ONE * 0.22
	root.add_child(core)
	_film.add_child(root)
	Sfx.play("split", root.position, -9.0, 0.7)
	var tw := root.create_tween()
	tw.tween_property(root, "position", Vector2(x - 60.0, y - randf_range(400.0, 470.0)), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(glow, "scale", Vector2.ONE * 2.6, 0.9)
	tw.tween_property(root, "position:y", y - 330.0, 4.0)
	tw.parallel().tween_property(glow, "scale", Vector2.ONE * 1.2, 4.0)
	tw.tween_property(root, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		tail.emitting = false
		FX.adopt(tail, 1.8)
		root.queue_free())


## Aasman mein goliyon ki lakeerein (sirf manzar)
func _sky_fire(x: float) -> void:
	var from := Vector2(x, terrain.height_at(x) - 20.0)
	var to := from + Vector2(-1500.0, -randf_range(560.0, 900.0))
	Sfx.play("mg", from, -8.0, randf_range(0.85, 1.0))
	for i in 7:
		FX.tracer(from, to + Vector2(0, i * 16.0), Color(1, 0.62, 0.3))
		await film_wait(0.07)


func _fly_over(x: float, y: float, dir: float) -> void:
	var jet := AirUnit.new()
	jet.setup("jet", dir)
	jet.speed = 1150.0
	jet.position = Vector2(x - 1150.0 * 1.5 * dir, y)
	jet.z_index = 5
	_film.add_child(jet)
	var tw := create_tween()
	tw.tween_interval(3.6)
	tw.tween_callback(jet.leave)


## 30 second pehle: agle tankon ki tasveerein chupke se load, taake manzar mein game na atke
func _warm_up() -> void:
	for i in 6:
		var id: String = ["tiger", "storm" if level >= 15 else "tiger"][i - 4] if i >= 4 else String(Game.TANKS[Game.enemy_for(level, _tank_count + i).skin].id)
		for path: String in ["res://assets/tanks/%s.png" % id, "res://assets/portraits/%s.png" % id]:
			if not _warm.has(path):
				_warm[path] = null
				ResourceLoader.load_threaded_request(path)


func _reinforce() -> void:
	for path: String in _warm:
		if _warm[path] == null:
			_warm[path] = ResourceLoader.load_threaded_get(path)
	waves += 1
	clock = TIME
	state = State.EVENT
	_drag = false
	_touches.clear()
	watching = null
	player.drive = 0.0
	hud.enable(false)
	hud.no_pointer()
	hud.show_clock(-1.0)
	var plan := _backup_plan()
	if viewing:
		_aim_view()
	if plan.tanks + plan.men == 0 and not plan.heli:                 # pehle hi poori fauj khari hai
		return
	var zone: Vector2 = camps[1]
	hud.cinema(true)
	hud.banner("TIME'S UP!", Color("ff5a3c"))
	Sfx.ui("alarm", -3.0)
	siren_on = true
	FX.screen_flash(Color(1.0, 0.15, 0.08, 0.28), 0.7)
	Game.vibrate(120)
	var mid := (zone.x + zone.y) * 0.5
	var rear := zone.y - 160.0
	camera.look_at_point(Vector2(rear, terrain.height_at(rear) - 170.0), 0.7, 2.2)
	await film_wait(0.7)
	# laal flares, do jet neeche se guzarte hain, peeche dhamakon ki qataar
	for i in 3:
		_flare(rear - 330.0 + i * 330.0)
	await film_wait(0.45)
	Sfx.ui("radio", -3.0)
	Sfx.play("jet", Vector2(rear, 0), 2.0)
	var sky := terrain.height_at(rear) - 330.0
	_fly_over(rear, sky, -1.0)
	_fly_over(rear + 330.0, sky - 90.0, -1.0)
	var war := create_tween()
	for i in 9:
		war.tween_callback(func() -> void:
			var x := camera.position.x + randf_range(180.0, 620.0) / camera.zoom.x
			_war_boom(clampf(x, zone.y - 300.0, Terrain.width + Terrain.PAD - 260.0), randf_range(0.6, 1.0))
			if randf() < 0.55:
				_sky_fire(x + 120.0))
		war.tween_interval(randf_range(0.4, 0.7))
	await film_wait(1.1)
	hud.banner("ENEMY REINFORCEMENTS!", Color("ff9b52"))
	if not plan.tiger:
		Voice.say("backup", true)
	if plan.heli:
		hud.note("+1 HELICOPTER")
		await film_wait(0.8)
		var zx := clampf(randf_range(zone.x + 350.0, zone.y - 350.0), minf(_our_front() + 600.0, zone.y - 300.0), zone.y - 300.0)
		var h := _spawn_heli(zx, true)
		hud.set_foes(foes, false)
		await _heli_flies_in(h)
		await film_wait(0.9)
		_fronts()
		camera.look_at_point(Vector2(mid, terrain.height_at(mid) - 120.0), 0.6, 2.4)
		await film_wait(1.0)
		war.kill()
		siren_on = false
		hud.cinema(false)
		await film_wait(0.3)
		return
	var note: Array[String] = []
	if plan.tanks > 0:
		note.append("+%d ENEMY TANK%s" % [plan.tanks, "" if plan.tanks == 1 else "S"])
	if plan.men > 0:
		note.append("+%d SOLDIER%s" % [plan.men, "" if plan.men == 1 else "S"])
	hud.note("   ".join(note))
	var lead: Node2D = null
	var prone: Soldier = null
	var rides: Array[Jeep] = []
	var taken: Array[float] = []
	for f in foes:                                 # toote hue tank ki jagah bhi khaali nahi
		if f is Tank:
			taken.append(f.position.x)
			if plan.men > 0:                     # soldier tank ke upar na khara ho
				taken.append_array([f.position.x - 56.0, f.position.x + 56.0])
		elif f is Squad:
			for s in f.men:
				taken.append(s.post)
	for j in cars:
		if is_instance_valid(j):
			taken.append_array([j.position.x - 40.0, j.position.x + 40.0])
	# soldiers kahan khare honge: aap ke tank se kam se kam 15 meter door, taake aap ke upar na aa jayein
	var room := Vector2(maxf(zone.x + 50.0, _our_front() + 150.0), 0.0)
	room.y = maxf(zone.y - 60.0, room.x + 850.0)
	if plan.behind_base:
		room.y = maxf(zone.x + 430.0, room.x + 520.0)      # base ke aage wali zameen
	var want := room.x + (120.0 if plan.behind_base else 260.0)
	var guns := Squad.guns_for(plan.men)
	var squad: Squad = _foe_squad() if plan.men > 0 else null
	if squad:
		for s in squad.men:
			if s.has_meta("new"):
				s.remove_meta("new")
	if plan.tanks > 0:
		# naye tank purane tankon ke peeche qataar mein lagte hain: koi kisi ke upar se nahi guzarta
		var last := maxf(_our_front() + GAP + NOSE + 160.0, zone.x + 420.0)
		for f in foes:
			if f is not Squad and f is not Heli and f.alive:
				last = maxf(last, _edges(f).y + NOSE + 60.0)
		for j in cars:                         # khari car ke upar tank na ruke
			if is_instance_valid(j) and absf(j.position.x - last) < 150.0 and j.position.x + 160.0 < Terrain.width + Terrain.PAD - 760.0:
				last = j.position.x + 160.0
		if plan.men > 0:
			for i in int(plan.tanks):
				taken.append_array([last + i * 235.0 - 56.0, last + i * 235.0, last + i * 235.0 + 56.0])
		var edge := minf(maxf(zone.y, last) + 520.0, Terrain.width + Terrain.PAD - 260.0 - 230.0 * plan.tanks)
		for i in int(plan.tanks):
			var post := last + i * 235.0
			var t := _spawn_tank(maxf(edge, post + 300.0) + i * 230.0, true, plan.tiger and i == 0)
			for k in guns.size():                  # is tank par baithe hue soldiers
				if k % int(plan.tanks) == i:
					var sniper := guns[k] == "g_sniper"
					var spot := _high_post(room, taken) if sniper else _post_near(want + k * 62.0, room, taken, 54.0)
					taken.append(spot)
					var man := squad.add_man(t.position.x, spot, guns[k])
					man.pace = 285.0
					man.board(t, k / int(plan.tanks), true)
					prone = man if sniper else prone
			if plan.tiger and i == 0:              # sab ruk jata hai, andhera, aur phir TIGER
				war.pause()
				siren_on = false
				await _king_scene(t)
				siren_on = true
				war.play()
			t.set_meta("post", post)
			t.autopilot = 2.9
			t.drive = -1.0
			t.elevation = 14.0
			t.power = 60.0
			lead = t if lead == null else lead
			camps[1].y = maxf(camps[1].y, post + 160.0)
	else:
		for i in guns.size():
			var sniper := guns[i] == "g_sniper"
			var post := _high_post(room, taken) if sniper else _post_near(want + i * 62.0, room, taken, 54.0)
			taken.append(post)
			var man := squad.add_man(post + 620.0 + i * 46.0, post, guns[i])
			man.set_meta("new", true)
			prone = man if sniper else prone
		# soldiers paidal nahi aate: military car mein baith kar aate hain
		var stop := minf(zone.y, want + 620.0)
		for f in foes:
			if f is not Squad and f is not Heli and f.alive:
				stop = maxf(stop, _edges(f).y + NOSE + 70.0)
		var most := Terrain.width + Terrain.PAD - 260.0 - 160.0 * ceili(guns.size() / 4.0)
		stop = minf(stop, most - 200.0)
		rides = _carriers(squad, clampf(maxf(zone.y, stop) + 560.0, stop + 200.0, most), stop)
		lead = rides[0]
		for s in squad.men:
			s.pace = 285.0
	var drop := func(t: Node2D) -> Soldier:       # gaari ruk gayi: us ke sab soldiers utar jate hain
		var who: Soldier = null
		for f in foes:
			if f is Squad:
				for s in f.men:
					if s.ride == t:
						s.leave()
						who = s
		return who
	hud.set_foes(foes, false)
	# un ke sath sath camera
	var t0 := 0.0
	while t0 < 13.0:
		var done := true
		for t in rides:
			if not t.has_meta("post"):
				if absf(t.speed) > 8.0:
					done = false
				elif not t.has_meta("empty"):          # ruk gaya: sab kood jate hain
					t.set_meta("empty", true)
					Voice.say("drop_enemy")
					lead = drop.call(t)
					done = false
				continue
			t.cruise(t.position.x - t.get_meta("post"), 2.9)
			if t.position.x - t.stop_gap() <= t.get_meta("post"):
				t.drive = 0.0
				t.remove_meta("post")
			done = false
		for f in foes:
			if f is Tank and f.has_meta("post"):
				f.cruise(f.position.x - f.get_meta("post"), 2.9)
				if f.position.x - f.stop_gap() <= f.get_meta("post"):
					f.drive = 0.0
					f.remove_meta("post")
				done = false
			elif f is Tank and f.alive and f.autopilot > 1.0 and absf(f.speed) > 6.0:      # ruk raha hai
				done = false
			elif f is Tank and f.alive and squad and not f.has_meta("empty"):
				f.set_meta("empty", true)
				var off: Soldier = drop.call(f)
				if off:
					Voice.say("drop_enemy")
					lead = off
					done = false
			elif f is Squad and f.alive and not f.arrived():
				done = false
		if done:
			break
		if not is_instance_valid(lead):
			lead = foes[-1]
		if lead is Jeep:
			camera.look_at_point(lead.position + Vector2(24.0, -56.0), 2.2, 4.2)
		elif lead is Tank:
			camera.look_at_point(lead.position + Vector2(110.0, -96.0), 1.15 if squad else 0.85, 3.2)
		else:
			camera.look_at_point(lead.position + Vector2(110.0, -70.0), 1.5, 3.2)
		t0 += get_process_delta_time()
		await film
	for f in foes:
		if f is Squad:
			for s in f.men:
				s.leave()
				s.pace = Squad.RUN
	for t in rides:                                # car wahin khari rehti hai
		if t.has_meta("post"):
			t.remove_meta("post")
		t.park()
	for f in foes:
		if f is Tank and f.alive and f.autopilot > 1.0:
			f.drive = 0.0
			f.autopilot = 1.0
			if f.has_meta("post"):                 # raaste mein atak gaya: apni jagah par
				f.position.x = f.get_meta("post")
				f.remove_meta("post")
	_fronts()
	if prone and prone.alive:                      # sniper apni oonchi jagah par lait jata hai
		camera.look_at_point(prone.position + Vector2(-60, -50), 1.7, 3.4)
		hud.banner("SNIPER IN POSITION!", Color("ff9b52"))
		Voice.say("sniper", true)
		await film_wait(1.7)
	# aakhir mein poora maidan
	camera.look_at_point(Vector2(mid, terrain.height_at(mid) - 120.0), 0.6, 2.4)
	await film_wait(1.3)
	war.kill()
	siren_on = false
	hud.cinema(false)
	await film_wait(0.3)


# ------------------------------------------------------------- 8. APNE SAATHI
func _is_king(f: Node2D) -> bool:
	return is_instance_valid(f) and f is Tank and Game.is_king(f.skin)


## Manzar ka intezar: screen chhui ho to foran khatam
func _beat(t: float, each := Callable()) -> void:
	while t > 0.0 and not _scene_skip:
		t -= get_process_delta_time()
		if each.is_valid():
			each.call()
		await film


## TIGER aur STORM MARK 1 KI ENTRY (8.6 second): andhera, zameen kaanpti hai, dhund mein do aankhein jalti hain,
## bijli mein poora tank nazar aata hai, aur woh hawa mein fire karta hai.
## below = naam ke neeche ki line, line = commander kya bolta hai. Tank jis taraf dekhta hai camera bhi usi taraf
func _king_scene(t: Tank, below := "", line := "") -> void:
	var d := float(t.facing)
	var id: String = Game.TANKS[t.skin].id
	t.set_meta("seen", true)
	_met_tiger = true
	_scene_on = true
	_scene_skip = false
	t.set_meta("no_bar", true)
	Voice.hush()
	hud.hush()
	hud.enable(false)
	hud.no_pointer()
	hud.cinema(true)
	hud.show_clock(-1.0)
	player.drive = 0.0
	var tint: CanvasModulate = $Tint
	var sky: Node2D = $Sky/Background
	var day := tint.color
	var dark := Color(0.13, 0.14, 0.2)
	var snd := AudioStreamPlayer.new()
	snd.bus = "SFX"
	snd.stream = Sfx.stream("tiger_scene")
	snd.volume_db = 2.0
	add_child(snd)
	snd.play()
	var bolt: Tween = null
	var fade := create_tween().set_parallel()
	fade.tween_property(tint, "color", dark, 0.7)
	fade.tween_property(sky, "modulate", Color(0.2, 0.17, 0.24), 0.7)
	# dhund, aur peeche laal aag ki roshni
	var things: Array[Node] = [snd]
	var fog := FX.stream("smoke", 22, 3.4, Color(0.75, 0.8, 0.95, 0.42), 14.0, 40.0, Vector2(-14, -5), 0.5, 1.5)
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fog.emission_rect_extents = Vector2(330, 12)
	fog.preprocess = 2.5
	fog.position = t.position + Vector2(120.0 * d, -10)
	fog.z_index = 4
	_film.add_child(fog)
	things.append(fog)
	var fire := _light(_film, t.position + Vector2(-40.0 * d, -60), 5.2, Color(3.2, 0.7, 0.25, 0.0))
	fire.z_index = -1
	things.append(fire)
	create_tween().tween_property(fire, "modulate:a", 0.75, 2.4)
	# do aankhein: headlight aur turret ki roshni, tank ke sath judi hui
	var lamps := Node2D.new()                     # tank ke sath chalti hain, magar saye se kaali nahi hotin
	lamps.z_index = 5
	_film.add_child(lamps)
	var follow := func() -> void:
		lamps.global_transform = t.rig.global_transform
	follow.call()
	film.connect(follow)
	var spots: Array = t.lay.get("eyes", [Vector2(322, -262), Vector2(152, -352)])
	var eyes: Array[Sprite2D] = [_light(lamps, spots[0], 0.0, Color(8.0, 5.4, 2.4)), _light(lamps, spots[1], 0.0, Color(8.0, 1.0, 0.4))]
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([Vector2(330, -268), Vector2(2300, -640), Vector2(2300, 60), Vector2(330, -254)])
	beam.vertex_colors = PackedColorArray([Color(3.4, 2.4, 1.1, 0.6), Color(3.4, 2.4, 1.1, 0.0), Color(3.4, 2.4, 1.1, 0.0), Color(3.4, 2.4, 1.1, 0.6)])
	beam.material = FX.add_material
	beam.modulate.a = 0.0
	beam.position = spots[0] - Vector2(322, -262)
	lamps.add_child(beam)
	var from := t.position.x
	t.modulate = Color(0.1, 0.1, 0.12)            # sirf saya
	var riders: Array[Soldier] = []
	for f in foes:
		if f is Squad:
			for s in f.men:
				if s.ride == t:
					riders.append(s)
					s.set_meta("lit", s.modulate)
					s.modulate = t.modulate
	t.autopilot = 1.25
	t.elevation = 4.0
	camera.jump(Vector2(from + 150.0 * d, terrain.height_at(from + 150.0 * d) - 90.0), 1.35)
	camera.look_at_point(Vector2(from + 130.0 * d, terrain.height_at(from + 130.0 * d) - 84.0), 1.75, 0.5)
	var crawl := func() -> void:
		t.drive = d if (t.position.x - from) * d < 150.0 else 0.0
	await _beat(0.9)
	for i in 3:                                   # zameen kaanpti hai
		if not _scene_skip:
			FX.shake(0.34 + i * 0.12)
			Game.vibrate(50 + i * 30)
			_rock_all(t.position + Vector2(60.0 * d, 0), 1.0)
			for k in 4:
				var x := t.position.x + d * (260.0 - k * 90.0)
				FX.dust(Vector2(x, terrain.height_at(x) - 3.0), 5, terrain.map.dust)
		await _beat(0.8 if i < 2 else 0.7, crawl if i > 0 else Callable())
	# aankhein jalti hain, gurrahat
	if not _scene_skip:
		for i in 2:
			create_tween().tween_property(eyes[i], "scale", Vector2.ONE * [2.6, 1.5][i], 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(beam, "modulate:a", 1.0, 0.25)
		camera.jump(t.position + Vector2(46.0 * d, -46), 2.9)
	var push := [2.9]
	await _beat(2.0, func() -> void:
		crawl.call()
		push[0] += get_process_delta_time() * 0.3
		camera.look_at_point(t.position + Vector2(46.0 * d, -46), push[0], 9.0)
		FX.shake(get_process_delta_time() * 1.6))
	# bijli: poora TIGER saamne, commander bahar, barrel uthti hai
	t.drive = 0.0
	if not _scene_skip:
		FX.screen_flash(Color(0.85, 0.92, 1.0, 0.85), 0.5)
		Game.vibrate(120)
		t.crew.show_up(true)
		camera.jump(t.position + Vector2(70.0 * d, -66), 1.7)
	t.modulate = Color.WHITE
	for s in riders:
		if is_instance_valid(s):
			s.modulate = s.get_meta("lit")
	if not _scene_skip:
		bolt = create_tween()
		for c: Color in [Color(1.1, 1.15, 1.35), dark, Color(0.95, 1.0, 1.2)]:
			bolt.tween_property(tint, "color", c, 0.07)
		bolt.tween_property(tint, "color", Color(0.66, 0.62, 0.68), 0.6)
		create_tween().tween_property(lamps, "modulate", Color(0.4, 0.4, 0.4), 0.3)
	await _beat(1.35, func() -> void:
		t.elevation = move_toward(t.elevation, 27.0, get_process_delta_time() * 26.0)
		camera.look_at_point(t.position + Vector2(84.0 * d, -70), 1.85, 1.2))
	if not _scene_skip:
		t.fire_kick(1.4, true)
		FX.shake(0.9)
		FX.screen_flash(Color(1.0, 0.75, 0.4, 0.5), 0.4)
		Game.vibrate(260)
		_rock_all(t.position + Vector2(60.0 * d, 0), 1.6)
	await _beat(0.3)
	if not _scene_skip:
		hud.big_title(Game.TANKS[t.skin].name, below if below != "" else ("90% OF ROCKETS BOUNCE OFF" if id == "storm" else "THE KING OF TANKS"))
	await _beat(0.9)
	if not _scene_skip:
		Voice.say(line if line != "" else id, true)
	await _beat(1.6)
	# roshni wapas, sab saaf
	hud.big_title("", "")
	t.crew.show_up(false)
	fade.kill()                               # jaldi khatam kiya ho to purani roshni beech mein na aaye
	if bolt:
		bolt.kill()
	var back := create_tween().set_parallel()
	back.tween_property(tint, "color", day, 0.5)
	back.tween_property(sky, "modulate", Color.WHITE, 0.5)
	for n in things:
		if n and is_instance_valid(n):
			if n is CPUParticles2D:
				n.emitting = false
				FX.adopt(n, 3.4)
			elif n is AudioStreamPlayer:
				back.tween_property(n, "volume_db", -50.0, 0.4)
				back.tween_callback(n.queue_free).set_delay(0.45)
			else:
				back.tween_property(n, "modulate:a", 0.0, 0.4)
				back.tween_callback(n.queue_free).set_delay(0.45)
	back.tween_property(lamps, "modulate:a", 0.0, 0.4)
	await back.finished
	film.disconnect(follow)
	lamps.queue_free()
	t.remove_meta("no_bar")
	_scene_on = false
	hud.cinema(false)


func _light(parent: Node, at: Vector2, size: float, color: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = FX.TEX.glow
	s.material = FX.add_material
	s.modulate = color
	s.position = at
	s.scale = Vector2.ONE * size
	parent.add_child(s)
	return s


func _friends() -> int:
	return team.men.size() if is_instance_valid(team) and team.alive else 0


func _has_friend() -> bool:
	return is_instance_valid(friend) and friend.alive


## HELP button: soldier ya dost tank bulana
func _open_help() -> void:
	if state != State.AIM or hud.helping or first_run or get_tree().paused:
		return
	_drag = false
	_touches.clear()
	if viewing:
		_aim_view()
	state = State.EVENT
	player.drive = 0.0
	hud.enable(false)
	hud.no_pointer()
	while true:
		var pick: String = await hud.offer_help(_friends(), MAX_FRIENDS, _has_friend())
		if pick == "":
			hud.close_help()
			_take_aim()
			return
		var man := pick.begins_with("man")
		var paid := false
		match pick:
			"man_coins": paid = Game.pay(SOLDIER_COINS, 0)
			"tank_coins": paid = Game.pay(TANK_COINS, 0)
			"tank_gems": paid = Game.pay(0, TANK_GEMS)
			_:
				Ads.in_battle = false
				paid = await Ads.rewarded()
				Ads.in_battle = true
		if not paid:
			hud.help_note(Ads.why_not() if pick.ends_with("ad") else "Not enough %s" % ("diamonds" if pick.ends_with("gems") else "coins"))
			Sfx.ui("ui_error", -4.0)
			continue
		hud.close_help()
		Game.save_game()
		Sfx.ui("ui_buy", -2.0)
		if man:
			await _call_soldier()
		else:
			await _call_tank()
		turn_left = maxf(turn_left, 10.0)
		_take_aim()
		_show_ammo()
		return


func _call_soldier() -> void:
	state = State.EVENT
	hud.enable(false)
	if not is_instance_valid(team):
		team = Squad.new()
		units.add_child(team)
		team.start(terrain, self, level, true)
		team.died.connect(func() -> void: FX.float_text(spot_of(team) + Vector2(0, -130), "SQUAD LOST", Color("ff8a70"), 32))
		allies.append(team)
	var zone: Vector2 = camps[0]
	var gun := Squad.random_gun()
	var room := Vector2(zone.x + 50.0, zone.y - 50.0)
	var taken: Array[float] = []
	for s in team.men:
		taken.append(s.post)
	for t in _tanks():                             # tank ke upar koi khara na ho
		taken.append_array([t.position.x - 60.0, t.position.x, t.position.x + 60.0])
	var post := 0.0
	if gun == "g_sniper":
		post = _high_post(Vector2(maxf(room.x, player.position.x - 620.0), minf(room.y, player.position.x + 620.0)), taken)
	else:
		post = _post_near(player.position.x + 190.0, room, taken, 58.0)
	var s := team.add_man(maxf(post - 520.0, Terrain.X0 + 300.0), post, gun)
	Sfx.ui("radio", -4.0)
	hud.banner("%s SOLDIER JOINED!" % Squad.NAMES[gun], Color("9be36a"))
	Voice.say("man", true)
	hud.note("SNIPER TAKES THE HIGH GROUND" if gun == "g_sniper" else "HE FIRES AFTER YOUR SHOT")
	var t := 0.0
	while t < 5.0 and is_instance_valid(s) and absf(s.position.x - s.post) > 4.0:
		camera.look_at_point(s.position + Vector2(70, -60), 1.25, 4.0)
		t += get_process_delta_time()
		await tick
	await wait(0.8)


func _call_tank() -> void:
	state = State.EVENT
	hud.enable(false)
	if is_instance_valid(friend):
		allies.erase(friend)
		friend.queue_free()
	var info := Game.ally_for(level)
	var t: Tank = TANK.instantiate()
	t.facing = 1
	units.add_child(t)
	t.dress(info.skin, info.parts)
	t.set_stats(info)
	t.error = info.error
	t.foe_name = info.name
	t.terrain = terrain
	t.engine_volume = 0.7
	t.set_dust_color(terrain.map.dust)
	t.hurts.event.connect(_part_event.bind(t))
	t.died.connect(func() -> void: FX.float_text(t.position + Vector2(0, -190), "FRIEND TANK LOST!", Color("ff8a70"), 38))
	friend = t
	allies.append(t)
	_label(t, true)
	var zone: Vector2 = camps[0]
	var post := _friend_post()
	t.position.x = maxf(post - 950.0, Terrain.X0 + 400.0)
	t.position.y = terrain.height_at(t.position.x)
	t.elevation = 14.0
	Sfx.ui("radio", -4.0)
	hud.cinema(true)
	hud.banner("FRIEND TANK INCOMING!", Color("9be36a"))
	await _drive_to(t, post, func() -> void: camera.look_at_point(t.position + Vector2(150, -100), 0.9, 3.4))
	t.limits = Vector2(zone.x + 72.0, maxf(t.position.x, player.position.x - 230.0))
	hud.cinema(false)
	hud.banner("%s READY TO FIGHT!" % t.foe_name, Color("9be36a"))
	Voice.say("ally", true)
	await wait(0.9)


## Dost tank kahan khara ho: aap ke peeche, jagah na ho to aage
func _friend_post() -> float:
	var zone: Vector2 = camps[0]
	return player.position.x - 330.0 if player.position.x - 330.0 > zone.x + 80.0 else player.position.x + 330.0


## Tank ko kisi jagah tak le jana: thik wahin aa kar rukta hai
func _drive_to(t: Tank, x: float, look: Callable, pace := 2.9) -> void:
	t.limits = Vector2(-INF, INF)
	t.autopilot = pace
	var dir := signf(x - t.position.x)
	t.drive = dir
	var time := 0.0
	while time < 12.0 and t.alive and (t.drive != 0.0 or absf(t.speed) > 6.0):
		var left := (x - t.position.x) * dir
		t.cruise(left, pace)
		if left <= t.stop_gap():
			t.drive = 0.0
		look.call()
		time += get_process_delta_time()
		await tick
	t.drive = 0.0
	t.autopilot = 1.0


## Aap ke rocket ke baad saathi fire karte hain
func _ally_turns() -> void:
	if _has_friend() and _living().size() > 0:
		_burn(friend)
		if friend.alive:
			hud.banner("%s FIRES!" % friend.foe_name, Color("9be36a"))
			if absf(friend.position.x - player.position.x) < 210.0 or absf(friend.position.x - player.position.x) > 760.0:      # upar aa gaye ya bohat peeche reh gaya
				await _drive_to(friend, _friend_post(), func() -> void: camera.look_at_point(friend.position + Vector2(100, -90), 0.8, 3.0))
			var room := Vector2(minf(camps[0].x + 72.0, friend.position.x), maxf(camps[0].y - NOSE, friend.position.x))      # apni bari mein aap ke tank par na charhe
			if friend.position.x < player.position.x:
				room.y = maxf(minf(room.y, player.position.x - 230.0), friend.position.x)
			else:
				room.x = minf(maxf(room.x, player.position.x + 230.0), friend.position.x)
			friend.limits = room
			await _tank_turn(friend, _target())
	if _friends() > 0 and _living().size() > 0:
		hud.banner("YOUR SQUAD FIRES!", Color("9be36a"))
		Voice.say("cover", false, 0.8)
		await _squad_up()
		await _squad_turn(team, _target())
	watching = null


## Aap bohat aage nikal gaye to soldiers daur kar aap ke paas aate hain
func _squad_up() -> void:
	if team.men.all(func(s: Soldier) -> bool: return s.position.x > player.position.x - 620.0):
		return
	var taken: Array[float] = []
	for t in _tanks():
		taken.append_array([t.position.x - 60.0, t.position.x, t.position.x + 60.0])
	for s in team.men:
		if s.position.x > player.position.x - 620.0:
			taken.append(s.post)
	for s in team.men:
		if s.position.x <= player.position.x - 620.0:
			s.pace = 300.0
			s.post = _post_near(player.position.x + 150.0, Vector2(camps[0].x + 50.0, camps[0].y - 30.0), taken, 58.0)
			s.position.x = maxf(s.position.x, player.position.x - 1000.0)      # camera se bahar
			taken.append(s.post)
	var t0 := 0.0
	while t0 < 5.0 and team.alive and not team.arrived():
		camera.look_at_point(team.center() + Vector2(80, -80), 0.9, 3.0)
		t0 += get_process_delta_time()
		await tick
	for s in team.men:
		s.pace = Squad.RUN


## Agle ilaqe se pehle: aap ke soldiers tank par charh kar baith jate hain
func _mount_up() -> void:
	if _friends() == 0:
		return
	var n := 0
	for s in team.men:
		if not s.alive:
			continue
		var t: Tank = friend if _has_friend() and n % 2 == 1 and absf(friend.position.x - player.position.x) < 950.0 else player
		s.facing = 1
		s.pace = 330.0
		s.position.x = clampf(s.position.x, t.position.x - 560.0, t.position.x + 560.0)      # bohat door ho to camera se bahar se qareeb
		s.board(t, n / 2 if _has_friend() else n)
		n += 1
	hud.note("SQUAD, ON THE TANK!")
	Voice.say("mount")
	var t0 := 0.0
	while t0 < 4.5 and team.alive and not team.men.all(func(s: Soldier) -> bool: return s.seated() or not s.alive):
		camera.look_at_point(player.position + Vector2(30, -80), 1.35, 3.0)
		t0 += get_process_delta_time()
		await tick
	for s in team.men:
		if s.alive and not s.seated() and s.ride != null:
			s.board(s.ride, s.seat, true)
	await wait(0.35)


## Madad mein sirf soldiers: military car mein baith kar aate hain
func _carriers(squad: Squad, edge: float, stop: float) -> Array[Jeep]:
	var out: Array[Jeep] = []
	for c in ceili(squad_riders(squad).size() / 4.0):
		var j := Jeep.new()
		units.add_child(j)
		j.setup(terrain, edge + c * 150.0)
		j.exploded.connect(_car_boom)
		j.autopilot = 2.6
		j.drive = -1.0
		j.set_meta("post", stop + c * 130.0)
		out.append(j)
		cars.append(j)
	var men := squad_riders(squad)
	for i in men.size():
		men[i].board(out[i / 4], i % 4, true)
	return out


## Jo abhi abhi aaye hain (pehle se khare soldiers dobara car mein nahi baithte)
func squad_riders(squad: Squad) -> Array[Soldier]:
	var out: Array[Soldier] = []
	for s in squad.men:
		if s.alive and s.has_meta("new"):
			out.append(s)
	return out


## Agla ilaqa: dost tank aap ke peeche peeche chalta hai, soldiers daurte hain
func _allies_follow(goal: float) -> void:
	if _has_friend():
		friend.limits = Vector2(-INF, INF)
		friend.facing = 1
		friend.elevation = 12.0
	if _friends() > 0:
		var i := 0
		for s in team.men:
			s.post = goal + 150.0 + i * 62.0
			i += 1


## Har frame: dost tank aap se 330 pixel peeche rehta hai. true = apni jagah par ruk chuka
func _lead_friend() -> bool:
	if not _has_friend():
		return true
	var gap := player.position.x + signf(player.speed) * player.stop_gap() - 330.0 - friend.position.x      # aap jahan ja kar rukenge us se 330 peeche
	var spare := gap - friend.stop_gap()
	friend.autopilot = clampf(3.6 + spare / 90.0, 1.3, 4.4)
	friend.drive = 1.0 if spare > 0.0 else 0.0
	return friend.drive == 0.0 and absf(friend.speed) < 5.0


## Pohanch kar: soldier jo peeche reh gaya wo camera se bahar qareeb aa jata hai aur daur kar pohanchta hai
func _allies_settle() -> void:
	if _has_friend():
		friend.autopilot = 1.0
		friend.drive = 0.0
	if _friends() > 0:
		Voice.say("drop")
		var taken: Array[float] = [player.position.x]
		var zone: Vector2 = camps[0]
		for s in team.men:
			s.pace = Squad.RUN
			s.leave()                              # tank ruka: kood kar apni jagah
			s.position.x = maxf(s.position.x, player.position.x - 480.0)
			if s.gun == "g_sniper":
				s.post = _high_post(Vector2(maxf(zone.x + 50.0, player.position.x - 620.0), minf(zone.y - 50.0, player.position.x + 620.0)), taken)
			s.post = clampf(s.post, zone.x + 50.0, zone.y - 50.0)
			taken.append(s.post)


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
	var mid := (player.position + spot_of(f)) * 0.5 + Vector2(0, -view.y * 0.10)
	return near.lerp(mid, 1.0 - smoothstep(0.38, 0.62, user_zoom))


## Fire tak is tank ko screen ke beech mein rakhna
func _trail(t: Tank) -> void:
	watching = null
	trailing = t
	_trail_time = 0.0
	camera.look_at_point(t.position + Vector2(0, -90), 0.8, 2.6)


func _move_camera() -> void:
	match state:
		State.AIM:
			if hud.held.get("look", false) or Input.is_physical_key_pressed(KEY_C):
				_look_around()
				var f := _target()
				if f:
					camera.look_at_point(spot_of(f) + Vector2(0, -80), 0.85, 5.0)
			else:
				camera.look_at_point(_home() + _pan, user_zoom, 6.0)
		State.FLY, State.ENEMY:
			if is_instance_valid(watching):
				var p := watching.position
				var floor_y := terrain.height_at(p.x)
				var z := clampf(720.0 / (absf(floor_y - p.y) + 640.0), 0.42, 0.9)
				camera.look_at_point(Vector2(p.x, lerpf(p.y, floor_y, 0.42)), z, 7.0)
			elif state == State.ENEMY and not _hold and is_instance_valid(trailing) and trailing.alive:
				_trail_time += get_process_delta_time()
				var s := lerpf(2.6, 5.0, smoothstep(0.5, 2.0, _trail_time))        # pehle naram se wahan jao, phir sath raho
				camera.look_at_point(trailing.position + Vector2(trailing.speed / s, -90), 0.8, s)      # raftaar jitna aage: tank theek beech mein


## Bari ka intezar: tick par chalta hai, isliye madad aate waqt poori bari wahin ruk jati hai
func wait(t: float) -> void:
	while t > 0.0:
		await tick
		t -= get_process_delta_time()


## Manzar ka intezar (kabhi nahi rukta)
func film_wait(t: float) -> void:
	var tw := create_tween()
	tw.tween_interval(t)
	await tw.finished


func _back() -> void:
	if hud.helping:
		if not Ads.showing:
			hud.cancel_help()
	elif state != State.OVER and state != State.DOWN:
		hud.toggle_pause()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	# phone: back button = pause.  App se bahar jana = pause + koi button "daba" na reh jaye
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		hud.release_all()
		_drag = false
		_touches.clear()
		_app_left()


## App se bahar gaye: jang ruk jati hai
func _app_left() -> void:
	if Game.mobile and state != State.OVER and state != State.DOWN and not hud.helping and not hud.paused:
		hud.toggle_pause()


func _we_are_hit(real: float) -> void:
	if not player.alive or real < 4.0:
		return
	if player.hp < player.max_hp * 0.3:
		Voice.say("low", true)
	else:
		Voice.say("hurt", false, 0.7)
