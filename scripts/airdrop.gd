class_name Airdrop
extends Node2D
## NAYA TANK PARACHUTE SE: cargo plane aata hai, ramp khulta hai, tank lakri ke pallet par
## bahar phisalta hai, 3 parachute khulte hain, jhoolta hua utarta hai, dhoor urti hai.

const ATLAS := preload("res://assets/air/air.png")
var tank: Tank
var terrain: Terrain
var _plane: AirUnit
var _chutes: Array[Sprite2D] = []
var _open := 0.0                    # 0 = band, 1 = poora khula
var _sway := 0.0
var _sway_v := 0.0
var _vel := Vector2.ZERO
var _pallet: Sprite2D
var _flare: CPUParticles2D
var _falling := false
var _done := false
var _time := 0.0


func run(main: Node2D, t: Tank, x: float) -> void:
	tank = t
	terrain = t.terrain
	var ground := terrain.height_at(x)
	# 1. purana malba hatao, hara dhuan nishan ke liye
	if t.end:
		t.end.clear()
	for n: String in ["Hull", "Chassis", "Skirt2", "Skirt5", "MudR"]:
		t.hurts.throw(t.part(n))
	t.visible = false
	t.airborne = true
	_flare = FX.stream("smoke", 40, 2.4, Color(0.35, 0.95, 0.4, 0.75), 30.0, 70.0, Vector2(main.wind * 0.6, -55), 0.12, 0.85)
	_flare.position = Vector2(x + 95, terrain.height_at(x + 95) - 4.0)
	_flare.direction = Vector2.UP
	add_child(_flare)
	Sfx.ui("radio", -2.0)
	main.hud.cinema(true)
	main.hud.banner("REINFORCEMENTS INBOUND", Color("9be36a"))
	var high := ground - 640.0
	main.camera.look_at_point(Vector2(x, ground - 330.0), 0.70, 2.4)
	await main.wait(1.0)
	# 2. jahaz: awaz ka zor us waqt jab sar par ho (3.8 s)
	_plane = AirUnit.new()
	_plane.setup("cargo", 1.0)
	_plane.speed = 470.0
	_plane.position = Vector2(x - 470.0 * 3.8, high)
	_plane.z_index = 4
	add_child(_plane)
	Sfx.play("cargo", Vector2(x, high), 3.0)
	await main.wait(1.5)
	create_tween().tween_property(_plane, "ramp_open", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	while _plane.position.x < x + 130.0:
		await main.tick
	# 3. tank bahar
	_make_load()
	t.revive()
	t.airborne = true
	t.limits = Vector2(-INF, INF)
	t.position = _plane.position + Vector2(-190, 30)
	t.rotation = -0.12
	t.visible = true
	t.scale = Vector2.ONE
	t.z_index = 3
	_vel = Vector2(150.0, 40.0)
	_sway_v = -1.4
	_falling = true
	Sfx.play("unequip", t.position, 0.0, 0.7)
	await main.wait(0.55)
	Sfx.play("parachute", t.position, 2.0)
	var tw := create_tween()
	tw.tween_property(self, "_open", 1.12, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_open", 1.0, 0.25)
	while not _done:
		main.camera.look_at_point(t.position + Vector2(0, -40.0), 0.95, 3.0)
		await main.tick
	# 4. zameen par
	main.camera.look_at_point(t.position + Vector2(60, -70), 1.05, 3.0)
	await main.wait(0.9)
	_flare.emitting = false
	main.hud.cinema(false)
	main.hud.banner("BACK IN ACTION!", UI.YELLOW)
	await main.wait(0.8)
	if is_instance_valid(_plane):
		_plane.leave()


func _make_load() -> void:
	var r: Array = UnitArt.AIR["pallet"]
	_pallet = _part(r, 0.42)
	_pallet.z_index = 3
	r = UnitArt.AIR["chute"]
	for i in 3:
		var c := _part(r, 0.0)
		c.z_index = 2 if i == 1 else 1
		c.modulate = Color.WHITE if i == 1 else Color(0.86, 0.86, 0.88)
		_chutes.append(c)


func _part(r: Array, s: float) -> Sprite2D:
	var p := Sprite2D.new()
	p.texture = ATLAS
	p.centered = false
	p.region_enabled = true
	p.region_rect = Rect2(r[0], r[1], r[2], r[3])
	p.offset = Vector2(r[4], r[5])
	p.scale = Vector2.ONE * s
	add_child(p)
	return p


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if _falling:
		# hawa ki rok: parachute khulne par tez girna ruk jata hai
		var top := lerpf(900.0, 122.0, clampf(_open, 0.0, 1.0))
		_vel.y += 640.0 * delta
		_vel.y = lerpf(_vel.y, minf(_vel.y, top), 1.0 - exp(-5.0 * delta * maxf(_open, 0.02) * 2.0))
		_vel.x = lerpf(_vel.x, terrain.wind * 0.12, 1.0 - exp(-1.6 * delta))
		tank.position += _vel * delta
		# jhoola (pendulum)
		_sway_v += (-_sway * 7.5 - _sway_v * 0.55) * delta
		_sway += _sway_v * delta
		tank.rotation = _sway * 0.55
		if tank.position.y >= terrain.height_at(tank.position.x) - 2.0:
			_touch_down()
	if _pallet:
		_pallet.position = tank.position + Vector2(0, 2)
		_pallet.rotation = tank.rotation
	for i in _chutes.size():
		var c := _chutes[i]
		if _falling:
			var side := (i - 1) * 74.0
			c.position = tank.position + Vector2(side + sin(_time * 1.7 + i) * 5.0 - _sway * 60.0, -172.0 - (18.0 if i == 1 else 0.0))
			c.rotation = (i - 1) * 0.24 - _sway * 0.5
			var puff := 1.0 + 0.03 * sin(_time * 6.0 + i * 2.0)
			c.scale = Vector2(0.33 * _open * puff, 0.33 * minf(_open * 1.2, 1.0) / puff)
	queue_redraw()


## Rassiyan: har parachute se tank ke dono kinaron tak
func _draw() -> void:
	if not _falling or _open < 0.05:
		return
	for i in _chutes.size():
		var c := _chutes[i]
		for x: float in [-148.0, -52.0, 52.0, 148.0]:
			var top := c.to_global(Vector2(x * 2.0, 0))
			var hook := tank.to_global(Vector2(-44.0 if x < 0.0 else 40.0, -46.0))
			draw_line(top, hook, Color(0.12, 0.13, 0.10, 0.85), 1.6, true)


func _touch_down() -> void:
	_falling = false
	tank.position.y = terrain.height_at(tank.position.x)
	tank.airborne = false
	tank.z_index = 0
	tank._bob_v = 420.0
	tank._pitch_v = 0.8
	Sfx.play("land_heavy", tank.position, 2.0)
	FX.shake(0.7)
	Game.vibrate(180)
	for i in 5:
		FX.dust(tank.position + Vector2((i - 2) * 38.0, -2), 14, terrain.map.dust)
	for d: Node2D in get_tree().get_nodes_in_group("debris"):      # purane tank ka malba naye ke neeche se hat jaye
		if absf(d.position.x - tank.position.x) < 170.0:
			d.life = minf(d.life, 0.7)
	FX.fling(_pallet, terrain, Vector2(-140, -60), 0.7, 1.0)
	_pallet.queue_free()
	_pallet = null
	for i in _chutes.size():                 # parachute hawa nikal kar beth jate hain
		var c := _chutes[i]
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "position", c.position + Vector2(70.0 + i * 46.0, 150.0), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "scale", Vector2(0.38, 0.07), 1.5).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "rotation", 0.5, 1.5)
		tw.chain().tween_property(c, "modulate:a", 0.0, 0.8)
		tw.chain().tween_callback(c.queue_free)
	_chutes.clear()
	_done = true
