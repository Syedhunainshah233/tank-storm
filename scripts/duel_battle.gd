class_name DuelBattle
extends "res://scripts/main.gd"
## 1 VS 1 KI JANG. Poori jang main.gd wali hai, yahan sirf woh badalta hai jo do khiladiyon mein alag hai:
##   * dono ke liye wohi maidan, wohi hawa (match ka number dono phone par ek hai). Doosre khiladi ka maidan ulta, taake har koi apne aap ko baayein dekhe
##   * jis ki bari hai us ka phone hisab karta hai aur "kitaab" (ShotBook) bhejta hai, doosra phone wohi dikhata hai
##   * HP sab ka barabar, saaman sab ka barabar (2 HEAVY, 1 AIRSTRIKE, 1 REPAIR). Coins jang ke baad milte hain
##   * 10 round mein koi na mare to jis ka HP zyada woh jeeta
## Samne computer ho to sab kuch isi phone par chalta hai.

const W := 5200.0                        # maidan ki lambai: us ka x = W - hamara x
const ROUNDS := 10
const GRACE := 16.0                      # net ki der ke liye itna aur intezar

var foe: Tank
var book: ShotBook = null
var turn := 0                            # dono phone par ek hi ginti
var kits := 1
var _shooter: Tank
var _shouts := []
var _over := false
var _idle := 0                           # lagataar kitni bari fire nahi kiya
var _pose_wait := 0.0
var _pose := Vector2(-1, -1)
var _pose_go := 0.0                      # aakhri khabar mein tank kis taraf chal raha tha
var _foe_kits := 1
var _gone := ""                          # raabta khatam ho chuka: jo paigham aa chuke hain pehle woh poore dikhao
var _sure := false                    # nateeja pakka ho chuka
var _gone_for := 0.0
var _foe_ammo := {"heavy": 2, "air": 1}
var _offline := false                    # net gaya: jang ruki hui hai. Wapas aate hi doosra khiladi jeet jata hai
var _asking := false
var _clock_was := 0.0


# ------------------------------------------------------------- MAIDAN
func _plan() -> Dictionary:
	level = 5
	first_run = false
	stages = ["tank"]
	waves = WAVES
	base_ammo = {"heavy": 2, "air": 1}
	crit_odds = 0.4
	hud.duel = true
	_can_skip = false
	Duel.lost.connect(_on_lost)
	Duel.came_back.connect(_came_back)
	if Duel.mode == "online":
		Net.fast = true
		Net.changed.connect(_net_changed)
		Game.duel_open = true                # beech mein game band kar di to agli dafa khulne par haar likhi jati hai
		Game.save_game()
		if not Net.online:
			_go_offline.call_deferred()
	return map_of(Duel.match_seed)


static func map_of(s: int) -> Dictionary:
	return Game.MAPS[(s / 2) % Game.MAPS.size()]


func _make_ground(map: Dictionary, flats: Array[Vector2]) -> void:
	terrain.generate(Duel.match_seed, map, 1, flats, not Duel.host)


func _my_stats() -> Dictionary:
	return Game.duel_stats(Game.selected)


func _rng(extra: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = Duel.match_seed * 97 + extra
	return r


func _scatter(map: Dictionary) -> void:
	var r := _rng(5)
	var x := Terrain.X0 + 300.0
	while x < W + Terrain.PAD - 300.0:
		x += r.randf_range(80.0, 230.0)
		var kind: String = map.props[r.randi_range(0, map.props.size() - 1)]
		var grow := r.randf_range(0.85, 1.2)
		if kind == "barrel" or absf(x - PLAYER_START) < 250.0 or absf(x - (W - PLAYER_START)) < 250.0 or absf(x - ENEMY_ZONE.x) < 50.0 or absf(x - PLAYER_ZONE.y) < 50.0:
			continue
		var p := Prop.new()
		props.add_child(p)
		p.setup(kind, terrain, x if Duel.host else W - x, grow)


func _spawn_stage() -> void:
	var c := Duel.rival
	var t: Tank = TANK.instantiate()
	t.facing = -1
	units.add_child(t)
	t.dress(c.k, Duel.parts_of(c))
	t.set_stats(Game.duel_stats(c.k))
	t.foe_name = c.n
	t.terrain = terrain
	t.engine_volume = 0.7
	t.position = Vector2(W - PLAYER_START, terrain.height_at(W - PLAYER_START))
	t.set_dust_color(terrain.map.dust)
	t.died.connect(_foe_died.bind(t))
	t.hurts.event.connect(_part_event.bind(t))
	_label(t)
	foe = t
	foes = [t]
	for k: Tank in [player, foe]:              # barabar ki larai: aam tank se koi rocket nahi murta, bare tank se kam
		k.bounce = {Game.TIGER: 0.2, Game.STORM: 0.4}.get(k.skin, 0.0)
	siren_on = false
	hud.set_foes(foes)
	hud.duel_setup(Game.callsign)


func _new_wind() -> void:
	var most: float = terrain.map.wind
	wind = _rng(1000 + turn).randf_range(-1.0, 1.0) * most * (1.0 if Duel.host else -1.0)
	terrain.wind = wind
	$Sky/Background.wind = wind
	$Weather.wind = wind
	hud.set_wind(wind)


# ------------------------------------------------------------- SHURU
func _intro() -> void:
	var nothing := func() -> void: pass
	player.limits = Vector2(-INF, INF)
	player.position.x = PLAYER_START - 300.0
	player.position.y = terrain.height_at(player.position.x)
	foe.position.x = W - PLAYER_START + 260.0
	foe.position.y = terrain.height_at(foe.position.x)
	camera.jump(Vector2(W - PLAYER_START - 160.0, terrain.height_at(W - PLAYER_START) - 90.0), 1.0)
	FX.prewarm(foe.position + Vector2(0, -700))
	# TIGER ya STORM MARK 1 ki entry: dono ke paas ho to saamne wale ki, sirf ek ke paas ho to dono phone par usi ki
	if Game.is_king(foe.skin):
		await _king_scene(foe, foe.foe_name)
	elif Game.is_king(player.skin):
		await _king_scene(player, Game.callsign, String(Game.TANKS[player.skin].id) + "_own")
	if _over:
		return
	for t: Tank in [player, foe]:
		t.autopilot = 1.0
	_drive_to(foe, W - PLAYER_START, nothing, 1.7)
	camera.look_at_point(Vector2(W - PLAYER_START - 160.0, terrain.height_at(W - PLAYER_START) - 90.0), 1.0, 5.0)
	await wait(0.4)
	hud.duel_card(Duel.card(), Duel.rival, terrain.map.name)
	await wait(1.8)
	camera.look_at_point(_home() + Vector2(300, 0), AIM_ZOOM, 2.4)
	await _drive_to(player, PLAYER_START, nothing, 1.9)
	_set_zones()
	await wait(0.5)
	Duel.send({"t": "rd"})
	if not Duel.computer:                      # doosre phone par bhi yahan tak pohanchne ka intezar: dono sath shuru
		var left := 45.0
		while not _over and Duel.take(["rd"]).is_empty():
			left -= get_process_delta_time()
			if left < 43.0:
				hud.hint("Waiting for %s" % Duel.rival.n, 0.5)
			if left <= 0.0:
				_quit_by_rival()
				return
			await tick
	if _over:
		return
	if Duel.i_start():
		_start_player_turn()
	else:
		_enemy_turns()


# ------------------------------------------------------------- HAR FRAME: PAIGHAM
func _process(delta: float) -> void:
	super(delta)
	if _over:
		return
	var t := Cloud.now()                    # game itni der ruki rahi (app peeche thi): wohi asool
	if _clock_was > 0.0 and t - _clock_was > Duel.AWAY_MOST:
		_came_back(t - _clock_was)
	_clock_was = t
	if _over or Duel.computer:
		return
	if not _settled() and not Duel.take(["by"]).is_empty():
		_quit_by_rival()
		return
	if not _settled() and not Duel.take(["ov"]).is_empty():
		_finish_duel("lose", "You were away too long")
		return
	if _gone != "" and not _settled():
		_gone_for += delta
		if _gone_for > 1.5 and (book == null and state != State.FLY and state != State.DOWN and not Duel.has(["fr", "rd"]) or _gone_for > 25.0):
			_end_lost(_gone)
			return
	if book and book.reading:
		var m := Duel.take(["lg"])
		if not m.is_empty() and int(m.get("n", -1)) == turn:
			book.add(m.get("e"))
			if int(m.get("z", 0)) == 1:
				if m.get("s") is Dictionary:
					book.state = m.s
				book.closed = true
	elif book and _flying == 0 and book.sent < book.events.size():
		Duel.send({"t": "lg", "n": turn, "e": book.fresh(), "z": 0})
	_pose_wait -= delta
	if state == State.AIM:
		_tell_pose()


## Tank abhi kahan hai. v = 0: brake lag chuki, jahan ja kar rukega woh jagah
func _pose_now(v: float) -> Vector2:
	var slide := signf(player.speed) * player.speed * player.speed / (2.0 * Tank.BRAKE) * cos(player.rotation) if v == 0.0 else 0.0
	return Vector2(clampf(player.position.x + slide, player.limits.x, player.limits.y), player.elevation)


## Doosre phone ko batana ke tank kahan hai aur kis raftaar se chal raha hai. Chalna ya rukna foran, baaqi har 0.25 second.
## Pichli khabar abhi raaste mein ho to intezar: slow net par khabrein jama nahi hotin
func _tell_pose() -> void:
	var v := player.speed if player.drive != 0.0 and absf(player.speed) > 8.0 else 0.0
	var now := _pose_now(v)
	var turned := signf(v) != _pose_go
	if not turned and (_pose_wait > 0.0 or absf(now.x - _pose.x) < 2.0 and absf(now.y - _pose.y) < 0.8) or not Duel.line_free():
		return
	_pose = now
	_pose_go = signf(v)
	_pose_wait = 0.25
	Duel.send({"t": "mv", "n": turn, "x": snappedf(now.x, 0.1), "e": snappedf(now.y, 0.1), "v": snappedf(v, 0.1)})


# ------------------------------------------------------------- MERI BARI
func _next_turn() -> bool:
	turn += 1
	if turn > ROUNDS * 2:
		_decide()
		return false
	if turn % 2 == 1:
		hud.duel_round((turn + 1) / 2, ROUNDS)
	return true


func _start_player_turn() -> void:
	if _over or not _next_turn():
		return
	_burn(player)
	if not player.alive:
		_decide()
		return
	_new_wind()
	player.fuel = player.max_fuel
	turn_left = TURN
	_pose = Vector2(-1, -1)
	_pose_go = 0.0
	hud.show_clock(-1.0)
	_take_aim()
	if ammo != 0 and _ammo_count(ammo) == 0:
		ammo = 0
	_show_ammo()
	hud.banner("YOUR TURN")
	Sfx.ui("ui_go", -8.0)
	if player.frozen:
		hud.hint("Tracks frozen! You cannot move this turn, but you can fire", 3.0)
	elif player.jammed:
		hud.hint("EMP hit! Your aim line is shorter for this turn", 3.0)
	elif turn <= 2:
		hud.hint("Fire within 25 seconds. Look at the wind arrow", 3.0)


func _run_clock(_delta: float) -> void:        # yahan 2:30 ki ghari aur madad nahi
	pass


func _ammo_count(i: int) -> int:
	return -1 if i == 0 else int(base_ammo[["", "heavy", "air"][i]])


func _spend_ammo(i: int) -> void:
	if i > 0:
		base_ammo[["", "heavy", "air"][i]] -= 1


func _show_ammo() -> void:
	hud.show_ammo(ammo, [-1, _ammo_count(1), _ammo_count(2)], kits, not player.damaged())


func _select_ammo(i: int) -> void:
	if state == State.AIM and _ammo_count(i) == 0:
		Sfx.ui("ui_error", -6.0)
		hud.hint("No more in this battle")
		return
	super(i)


func _repair() -> void:
	if state != State.AIM:
		return
	if kits <= 0:
		Sfx.ui("ui_error", -6.0)
		hud.hint("Only one repair kit in each battle")
	elif not player.damaged():
		hud.hint("Your tank is already in perfect shape")
	else:
		kits -= 1
		_mend(player)
		_show_ammo()
		Duel.send({"t": "rp", "n": turn})


func _mend(t: Tank) -> void:
	t.repair(t.max_hp * 0.3)
	Sfx.ui("equip", -2.0)
	FX.sparks(t.position + Vector2(0, -40), Vector2.UP, 16)
	FX.float_text(t.position + Vector2(0, -110), "+%d HP" % roundi(t.max_hp * 0.3), Color("9be36a"))


func _fire_button() -> void:
	if state == State.AIM and not viewing:
		_idle = 0
	await super()


func _time_out() -> void:
	_idle += 1
	var at := _pose_now(0.0)
	Duel.send({"t": "ps", "n": turn, "x": snappedf(at.x, 0.1), "e": snappedf(at.y, 0.1)})
	if _idle >= 3:                              # khiladi phone chhor kar chala gaya
		Duel.send({"t": "by"})
		_finish_duel("lose", "You did not fire for 3 turns")
		return
	await super()


# ------------------------------------------------------------- SHOT: LIKHNA YA PARHNA
func _shoot(tank: Tank, kind: int, goal: Node2D = null) -> void:
	_shooter = tank
	if Duel.computer:
		await super(tank, kind, goal)
		return
	if tank == player:
		book = ShotBook.new()
		var m := player.muzzle_pos()
		var v := player.aim_dir() * _speed(player.power, player.rocket())
		Duel.send({"t": "fr", "n": turn, "x": snappedf(player.position.x, 0.01), "e": snappedf(player.elevation, 0.01), "p": snappedf(player.power, 0.01), "a": kind,
			"m": [snappedf(m.x, 0.01), snappedf(m.y, 0.01), snappedf(v.x, 0.01), snappedf(v.y, 0.01)]})
		await super(tank, kind, goal)
		if not _over:
			Duel.send({"t": "lg", "n": turn, "e": book.fresh(), "z": 1, "s": {"a": _pack(player), "b": _pack(foe)}})
		book = null
		return
	for t: Tank in [player, foe]:
		t.hurts.scripted = true
	await super(tank, kind, goal)
	var left := 12.0
	while not _over and not book.closed and left > 0.0:
		left -= get_process_delta_time()
		await tick
	if book.state.get("a") is Array and book.state.get("b") is Array:
		_unpack(foe, book.state.a, true)
		_unpack(player, book.state.b, true)
	for t: Tank in [player, foe]:
		t.hurts.scripted = false
	book = null


func launch(spec: Dictionary, pos: Vector2, vel: Vector2, shooter: Node2D) -> Projectile:
	if book == null:
		return super(spec, pos, vel, shooter)
	var id := book.next_id()
	if book.reading and id == 0 and book.start.size() == 4:
		pos = Vector2(W - book.start[0], book.start[1])
		vel = Vector2(-book.start[2], book.start[3])
	var p := super(spec, pos, vel, shooter)
	p.book = book
	p.number = id
	var other: Tank = foe if shooter == player else player
	if book.reading:
		p.who_is = func(i: int) -> Node2D: return null if i == 0 else (shooter if i == 1 else other)
	else:
		p.who_is = func(n: Node2D) -> int: return 1 if n == shooter else (2 if n == other else 0)
	return p


func _shout(t: Tank, i: int) -> void:
	_shouts.append(i)
	super(t, i)


func _hurt_tank(t: Tank, pos: Vector2, spec: Dictionary, direct: bool, by: Node2D) -> void:
	if book == null:
		super(t, pos, spec, direct, by)
		return
	var who := 1 if t == _shooter else 2
	if book.reading:
		for h: Variant in book.now[7]:
			if h is Array and h.size() == 5 and int(h[0]) == who:
				_replay(t, pos, spec, h)
		return
	var zone := t.hit_zone(pos) if direct else ""
	var before := t.hp
	_shouts = []
	super(t, pos, spec, direct, by)
	if before > t.hp:
		book.hurt(who, before - t.hp, zone, _shouts.duplicate(), t.hurts.pack())


## Doosre phone ka likha hua nuqsaan yahan dikhana
func _replay(t: Tank, pos: Vector2, spec: Dictionary, h: Array) -> void:
	if not t.alive:
		return
	var real := clampf(float(h[1]), 0.0, t.max_hp)
	if real > t.hp - 0.06:
		real = t.hp
	t.killer = spec.get("id", "ranger")
	for i: Variant in (h[3] if h[3] is Array else []):
		var n := clampi(int(i), 0, SHOUTS.size() - 1)
		_shout(t, n)
		match n:
			3: t.set_frozen(true)
			4: t.jammed = true
			5: t.burn_turns = 3
	t.take_damage(real, pos, ShotBook.ZONES[clampi(int(h[2]), 0, ShotBook.ZONES.size() - 1)], true)
	FX.float_text(t.position + Vector2(0, -115), "-%d" % maxi(roundi(real), 1))
	if h[4] is Array and t.alive:
		t.hurts.unpack(h[4], t.rig.to_local(pos))


func _on_graze(pos: Vector2, t: Tank, out: Vector2, spec: Dictionary, shooter: Node2D) -> void:
	var before := t.hp
	super(pos, t, out, spec, shooter)
	if book == null:
		return
	if not book.reading:
		book.hurt(1 if t == _shooter else 2, before - t.hp, "", [], t.hurts.pack())
	elif not book.now[7].is_empty() and book.now[7][0] is Array and book.now[7][0].size() == 5 and book.now[7][0][4] is Array:
		t.hurts.unpack(book.now[7][0][4], t.rig.to_local(pos))


func _pack(t: Tank) -> Array:
	return [snappedf(t.position.x, 0.01), snappedf(t.hp, 0.01), int(t.frozen), t.slowed, int(t.jammed), t.burn_turns, snappedf(t.burn_damage, 0.01), int(t.cracked), t.hurts.pack()]


func _unpack(t: Tank, a: Array, flip: bool) -> void:
	if a.size() < 9:
		return
	var hp := clampf(float(a[1]), 0.0, t.max_hp)
	if t.alive:
		if a[8] is Array:
			t.hurts.unpack(a[8], Vector2(0, -200))
		if hp <= 0.0:
			t._break_apart(1.0)
			return
		t.hp = hp
		if bool(int(a[2])) != t.frozen:
			t.set_frozen(bool(int(a[2])))
		t.slowed = clampi(int(a[3]), 0, 5)
		t.jammed = bool(int(a[4]))
		t.burn_turns = clampi(int(a[5]), 0, 5)
		t.burn_damage = clampf(float(a[6]), 0.0, 40.0)
		t.cracked = bool(int(a[7]))
	var x := clampf(W - float(a[0]) if flip else float(a[0]), 200.0, W - 200.0)
	if absf(t.position.x - x) > 0.3:
		_slide_to(t, x)


## Dono phone par tank ki jagah bilkul ek: farq ho to aahista milana
func _slide_to(t: Tank, x: float) -> void:
	t.limits = Vector2(-INF, INF)
	t._asleep = false
	create_tween().tween_property(t, "position:x", x, clampf(absf(t.position.x - x) / 90.0, 0.1, 0.5))


# ------------------------------------------------------------- US KI BARI
func _enemy_turns() -> void:
	if _over or not _next_turn():
		return
	state = State.ENEMY
	hud.no_pointer()
	_new_wind()
	_burn(foe)
	if foe.alive:
		hud.banner("%s'S TURN" % foe.foe_name, Color("ffc98a"))
		_trail(foe)
		foe.fuel = foe.max_fuel
		foe.crew.show_up(true)
		if Duel.computer:
			await _computer_turn()
		else:
			await _remote_turn()
		hud.show_clock(-1.0)
		while busy():
			await tick
		foe.drive = 0.0
		foe.crew.show_up(false)
	if _over:
		return
	if foe.frozen:
		foe.set_frozen(false)
	foe.slowed = maxi(foe.slowed - 1, 0)
	foe.jammed = false
	if not player.alive or not foe.alive:
		_decide()
	else:
		_start_player_turn()


func _remote_turn() -> void:
	foe.limits = Vector2(-INF, INF)
	var goal := Vector2(foe.position.x, foe.elevation)
	var pace := 0.0                            # us ke tank ki raftaar (hamari tasveer mein)
	var age := 0.0                             # aakhri khabar kitni purani hai
	var left := TURN + GRACE
	while not _over:
		var m := Duel.take(["mv", "rp", "fr", "ps"])
		if not m.is_empty():
			if int(m.get("n", -1)) != turn:
				continue
			match String(m.t):
				"mv":
					goal = _spot(m)
					pace = clampf(-float(m.get("v", 0.0)), -400.0, 400.0)
					age = 0.0
				"rp":
					if _foe_kits > 0:
						_foe_kits -= 1
						_mend(foe)
				"ps":
					hud.banner("%s RAN OUT OF TIME" % foe.foe_name, Color("ffc98a"))
					goal = _spot(m)
					var rest := 1.2
					while rest > 0.0 and not _over:
						_drive_foe(goal.x)
						await tick
						rest -= get_process_delta_time()
					foe.drive = 0.0
					return
				"fr":
					await _remote_fire(m)
					return
		var d := get_process_delta_time()
		_drive_foe(goal.x + pace * minf(age, 0.3), pace if age < 0.3 else 0.0)      # chal raha ho to khabar aane tak khud thora aage
		age += d
		foe.elevation = move_toward(foe.elevation, goal.y, maxf(30.0, absf(goal.y - foe.elevation) * 5.0) * d)
		left -= d
		hud.show_clock(maxf(left - GRACE, 0.0))
		if left <= 0.0:
			Duel.send({"t": "ov"})
			_finish_duel("win", "%s did not answer" % foe.foe_name)
			return
		await tick


func _spot(m: Dictionary) -> Vector2:
	return Vector2(clampf(W - float(m.get("x", W - foe.position.x)), 200.0, W - 200.0), clampf(float(m.get("e", 25.0)), Tank.MIN_ELEV, Tank.MAX_ELEV))


## Us ke tank ko x tak le jana. pace = woh khud is waqt kis raftaar se chal raha hai (0 = ruk gaya).
## Jitna door utna tez, taake na peeche rahe aur na aage nikal kar wapas aaye
func _drive_foe(x: float, pace := 0.0) -> void:
	var d := x - foe.position.x
	foe.fuel = foe.max_fuel                    # petrol ka hisab us ke phone par hai
	if pace == 0.0 and absf(d) <= foe.stop_gap() + 2.0:
		foe.drive = 0.0
		return
	var want := pace + d / 0.4
	if pace == 0.0:
		want = signf(d) * maxf(absf(want), 45.0)
	if absf(want) < 12.0 or want * foe.speed < 0.0 and absf(foe.speed) > 6.0 or absf(foe.speed) > absf(want) + 25.0:
		foe.drive = 0.0                          # brake
	else:
		foe.drive = clampf(want / (foe.max_speed * foe.speed_factor() * (1.0 + 0.75 * foe._rush)), -2.0, 2.0)


func _remote_fire(m: Dictionary) -> void:
	var goal := _spot(m)
	var power := clampf(float(m.get("p", 60.0)), 10.0, 100.0)
	var left := 3.0
	var from := foe.elevation
	var turn_time := clampf(absf(goal.y - from) / 45.0, 0.1, 0.7)      # barrel pehle se wahin ho to foran fire
	var t := 0.0
	while not _over and (left > 0.0 and (absf(goal.x - foe.position.x) > 9.0 or absf(foe.speed) > 6.0) or t < turn_time):
		_drive_foe(goal.x)
		t += get_process_delta_time()
		left -= get_process_delta_time()
		foe.elevation = lerpf(from, goal.y, smoothstep(0.0, turn_time, t))
		await tick
	if _over:
		return
	foe.drive = 0.0
	foe.speed = 0.0
	foe.position.x = goal.x
	foe._asleep = false
	foe.elevation = goal.y
	foe.power = power
	await wait(0.12)
	trailing = null
	book = ShotBook.new()
	book.reading = true
	if m.get("m") is Array and m.m.size() == 4:
		book.start = m.m
	hud.show_clock(-1.0)
	await _shoot(foe, clampi(int(m.get("a", 0)), 0, 2), player)


# ------------------------------------------------------------- COMPUTER: INSAAN KI TARAH
## Sochta hai (4 se 9 second), kabhi hilta hai, kabhi repair karta hai, nishana do teen dafa theek karta hai.
## 100 mein se 70 rocket lagte hain (naye khiladi ke pehle match mein 50 aur 60), baaqi qareeb se nikal jate hain.
func _computer_turn() -> void:
	var left := TURN
	var think := randf_range(4.0, 9.0)
	_enemy_room(foe)
	var pause := func(t: float) -> void:
		while t > 0.0 and not _over:
			await tick
			t -= get_process_delta_time()
	await pause.call(randf_range(0.8, 1.8))
	hud.show_clock(left - 2.0)
	if _foe_kits > 0 and foe.hp < foe.max_hp * 0.45 and randf() < 0.7:
		_foe_kits -= 1
		_mend(foe)
		await pause.call(0.8)
	if not foe.frozen and randf() < 0.6:
		var middle := (foe.limits.x + foe.limits.y) * 0.5
		foe.drive = 1.0 if randf() < 0.5 + clampf((middle - foe.position.x) / 500.0, -1.0, 1.0) * 0.45 else -1.0
		await pause.call(randf_range(0.4, 1.5))
		foe.drive = 0.0
		await pause.call(0.8)
	hud.show_clock(left - 5.0)
	var good := randf() < Game.computer_aim()
	var goal := Node2D.new()
	goal.position = player.position
	if not good:                               # qareeb se nikal jata hai
		var wide := float(foe.rocket().radius) + 60.0      # dhamake ki had se bahar
		goal.position.x += randf_range(wide, wide + 170.0) * (1.0 if randf() < 0.5 else -1.0)
		goal.position.y = terrain.height_at(goal.position.x)
	var best: Vector2 = await _find_shot(foe, goal)
	var kind := 0
	if randf() < 0.22 and _foe_ammo.heavy > 0:
		kind = 1
	elif turn > 4 and randf() < 0.16 and _foe_ammo.air > 0:
		kind = 2
	var elev := clampf(best.x + randfn(0.0, 0.12), Tank.MIN_ELEV, Tank.MAX_ELEV)
	var power := clampf(best.y + randfn(0.0, 0.12), 10.0, 100.0)
	for i in 2:                                # haath se nishana: pehle thora idhar udhar
		var tw := create_tween()
		tw.tween_property(foe, "elevation", clampf(elev + randf_range(-9.0, 9.0) / (i + 1), Tank.MIN_ELEV, Tank.MAX_ELEV), randf_range(0.5, 0.9)).set_trans(Tween.TRANS_SINE)
		await tw.finished
		await pause.call(think * randf_range(0.12, 0.3))
	hud.show_clock(maxf(left - think - 3.0, 4.0))
	var last := create_tween()
	last.tween_property(foe, "elevation", elev, 0.6).set_trans(Tween.TRANS_SINE)
	await last.finished
	await pause.call(randf_range(0.3, 0.8))
	if _over:
		goal.free()
		return
	foe.power = power
	trailing = null
	hud.show_clock(-1.0)
	if kind > 0:
		_foe_ammo[["", "heavy", "air"][kind]] -= 1
	await _shoot(foe, kind, player if good else goal)
	goal.free()


# ------------------------------------------------------------- NATEEJA
func _reward(_c: int) -> void:                 # coins jang ke baad milte hain
	pass


func _foe_died(f: Node2D) -> void:
	Game.did("tank")
	FX.float_text(f.position + Vector2(0, -190), "%s DESTROYED!" % f.foe_name, Color("ff7a3c"), 40)
	Sfx.ui("slowmo", -3.0)
	FX.slowmo(0.32, 0.75)
	camera.punch(0.16)


func _player_down() -> void:
	_decide()


func _stage_clear() -> void:
	_decide()


func _decide() -> void:
	if _over:
		return
	hud.enable(false)
	while busy() and not _over:                # tabahi ka manzar poora ho
		await tick
	if _over:
		return
	state = State.DOWN
	if player.alive and foe.alive:             # 10 round poore: jis ka HP zyada
		var d := player.hp - foe.hp
		_finish_duel("draw" if absf(d) < 1.0 else ("win" if d > 0.0 else "lose"), "%d ROUNDS OVER: more HP wins" % ROUNDS)
		return
	camera.look_at_point((foe if player.alive else player).position + Vector2(0, -80), 1.1, 2.0)
	await wait(1.8)
	_say_result()


func _say_result() -> void:
	if player.alive:
		_finish_duel("win", "%s is destroyed" % foe.foe_name)
	elif foe.alive:
		_finish_duel("lose", "Your tank is destroyed")
	else:
		_finish_duel("draw", "Both tanks are destroyed")


## Ek tank tabah ho chuka: faisla ho gaya, sirf manzar baqi hai. Ab net jaye ya doosra nikal jaye, nateeja wohi
## (apna waar doosre phone tak pohanch chuka ho, warna net jane par haar wala asool hi chalta hai)
func _settled() -> bool:
	if not _sure and foe != null and not (player.alive and foe.alive):
		_sure = Duel.delivered() and (book == null or book.reading or book.sent >= book.events.size())
	return _sure


func _quit_by_rival() -> void:
	_finish_duel("win", "%s left the battle" % foe.foe_name)


func _on_lost(why: String) -> void:
	if _gone == "":
		_gone = why


func _end_lost(why: String) -> void:
	if Duel.mode == "blue":
		_finish_duel("none", "The connection was lost. This battle does not count")
	elif why == "left":
		_quit_by_rival()
	elif not _asking:                          # hamara raabta toota: hamara net gaya, ya server ka masla?
		_asking = true
		var ok: bool = await Net.check_now()      # net nahi hai to "changed" khud _go_offline() chalata hai
		_asking = false
		if ok and not _over and not _offline:
			_finish_duel("none", "The connection was lost. This battle does not count")


# ------------------------------------------------------------- NET GAYA
func _net_changed() -> void:
	if _over:
		return
	if not Net.online:
		_go_offline()
	elif _offline:
		_back_online()


## Jang wahin ruk jati hai aur screen par likha aata hai. LEAVE dabaya to bhi haar
func _go_offline() -> void:
	if _over or _offline or _leaving or _settled():
		return
	_offline = true
	hud.close_leave()
	hud.show_offline()
	get_tree().paused = true


## Net wapas: doosra khiladi jeet gaya
func _back_online() -> void:
	_offline = false
	_clock_was = 0.0
	get_tree().paused = false
	hud.close_offline()
	Duel.send({"t": "by"})
	_finish_duel("lose", "You went offline. %s wins" % Duel.rival.n)


## Online match mein app chhor kar 20 second se zyada bahar rahe: haar. Doosre phone ko foran jeet milti hai
func _came_back(away: float) -> void:
	if _over or Duel.mode != "online" or away < Duel.AWAY_MOST or _settled():
		return
	if _offline:
		return                                    # net bhi band hai: wapas aane par _back_online() faisla karta hai
	Duel.send({"t": "by"})
	_finish_duel("lose", "You were away too long. %s wins" % Duel.rival.n)


## res: "win", "lose", "draw", "none" (raabta toota: kisi ki haar nahi)
func _finish_duel(res: String, why: String) -> void:
	if _over:
		return
	_over = true
	state = State.OVER
	Game.duel_open = false
	watching = null
	trailing = null
	player.drive = 0.0
	foe.drive = 0.0
	hud.enable(false)
	hud.show_clock(-1.0)
	hud.close_leave()
	Duel.finish()
	var coins := 0
	var xp := 0
	var old := Game.rank()
	if res != "none":
		var blue: bool = Duel.mode == "blue"
		var full: int = Duel.WIN_BLUE if blue else Duel.WIN_ONLINE
		var low: int = Duel.LOSE_BLUE if blue else Duel.LOSE_ONLINE
		coins = {"win": full, "lose": low, "draw": (full + low) / 2}[res]
		xp = {"win": 50, "lose": 15, "draw": 30}[res]
		if blue:
			if Game.blue_pays():
				Game.blue_paid += 1
			else:
				coins = 0
				xp = 0
		Game.duel_played += 1
		Game.duel_won += int(res == "win")
		Game.did("duel")
		Game.did("play")
		Game.gain_xp(xp)
		Game.earn(coins)
	else:
		Game.save_game()
	hud.banner({"win": "VICTORY!", "lose": "DEFEATED", "draw": "DRAW", "none": "BATTLE STOPPED"}[res], {"win": UI.YELLOW, "lose": Color("ff8a70")}.get(res, UI.CREAM))
	Sfx.ui("win" if res == "win" else "lose", -2.0)
	if res in ["win", "lose"]:
		Voice.say(res, true)
	await wait(2.0)
	Ads.in_battle = false
	await Ads.interstitial()
	hud.show_duel_end(res, why, coins, xp, Game.rank() > old)


func _app_left() -> void:                      # 1 vs 1 rukta nahi
	pass


func _open_help() -> void:
	pass


func _go(where: String) -> void:
	if _leaving:
		return
	if where == "leave" and not _over and _settled():      # tank tabah ho chuka tha: jo nateeja bana wohi
		_say_result()
		return
	if where == "leave":                       # beech mein chhora: haar
		if not _over:
			_over = true
			state = State.OVER
			Duel.send({"t": "by"})
			Duel.finish()
			Game.duel_open = false
			Game.duel_played += 1
			Game.save_game()
		where = "pvp"
	Game.home_page = "pvp" if where == "pvp" else "home"
	super("menu")
