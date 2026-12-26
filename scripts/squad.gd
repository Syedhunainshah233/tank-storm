class_name Squad
extends EnemyBase
## SOLDIERS KA DASTA (dushman ki madad ya aap ke apne): zameen par daurte hain, apni jagah pohanch kar nishana lete hain.
## Zyada tar ke paas RPG, baaqi ke paas rifle, SMG, machine gun ya sniper.
## EnemyBase se bana hai, isliye goli, rocket aur awaz ka tareeqa wahi hai.

const OTHERS := ["g_rifle", "g_smg", "g_lmg"]
const RUN := 175.0
const NAMES := {"g_rpg": "RPG", "g_rifle": "RIFLE", "g_smg": "SMG", "g_lmg": "MACHINE GUN", "g_sniper": "SNIPER"}
var friendly := false
var man_hp := 10.0
var _spot := Vector2.ZERO            # dasta aakhri dafa kahan tha
var _jobs := 0                       # kitne soldier abhi fire kar rahe hain


## n soldiers ke hathyar: zyada tar RPG, teen ya zyada hon to ek sniper zaroor
static func guns_for(n: int) -> Array[String]:
	var out: Array[String] = []
	var rpg := ceili(n * 0.55)
	for i in n:
		out.append("g_rpg" if i < rpg else OTHERS.pick_random())
	if n >= 3 or (n == 2 and randf() < 0.4):
		out[-1] = "g_sniper"
	return out


## Apna soldier: jo bhi mil jaye
static func random_gun() -> String:
	return ["g_rpg", "g_rpg", "g_rpg", "g_sniper", "g_sniper", "g_lmg", "g_lmg", "g_rifle", "g_smg"].pick_random()


func start(t: Terrain, m: Node2D, lv: int, mine := false) -> void:
	terrain = t
	main = m
	friendly = mine
	data = {"name": "YOUR SQUAD" if mine else "SOLDIERS", "men": "olive"}
	strength = minf(0.8 + lv * (0.034 if mine else 0.022), 1.75 if mine else 1.25)
	man_hp = minf(9.0 + lv * 0.45, 20.0)
	error = 70.0 if mine else 105.0
	z_index = 1
	alive = false
	hp = 0.0
	max_hp = 1.0


## Ek soldier. x = jahan se bhaag kar aata hai, post = jahan khara hoga
func add_man(x: float, post: float, gun: String, uniform := "") -> Soldier:
	var s := Soldier.new()
	s.facing = 1 if friendly else -1
	s.setup(uniform if uniform != "" else ("olive" if friendly else ["red", "black"].pick_random()), gun)
	s.position = Vector2(x, terrain.height_at(x))
	s.post = post
	s.pace = RUN * randf_range(0.92, 1.12)
	s.hp = man_hp
	s.terrain = terrain
	if Color(terrain.map.tint).get_luminance() < 0.8:      # raat mein thora roshan, warna nazar nahi aate
		s.modulate = Color(1.28, 1.28, 1.28)
	s.mark = Color("7ee04a") if friendly else Color("ff8a3c")
	add_child(s)
	men.append(s)
	alive = true
	_count()
	max_hp = maxf(max_hp, hp)
	return s


func _count() -> void:
	hp = 0.0
	for s in men:
		if s.alive:
			hp += 1.0


func center() -> Vector2:
	var sum := 0.0
	var n := 0
	var near := INF
	for s in men:
		if s.alive:
			sum += s.position.x
			n += 1
	if n == 0:
		return _spot
	var mid := sum / n
	var out := Vector2.ZERO
	for s in men:                         # beech ke sab se qareeb wala soldier: nishana khaali jagah par na ho
		if s.alive and absf(s.position.x - mid) < near:
			near = absf(s.position.x - mid)
			out = s.position
	_spot = out
	return out


func edges() -> Vector2:
	var a := INF
	var b := -INF
	for s in men:
		if s.alive:
			a = minf(a, minf(s.position.x, s.post) - 12.0)
			b = maxf(b, maxf(s.position.x, s.post) + 12.0)
	return Vector2(a, b) if a < INF else Vector2(_spot.x, _spot.x)


func arrived() -> bool:
	for s in men:
		if s.alive and (s.ride != null or s._air != Vector2.INF or absf(s.position.x - s.post) > 4.0):
			return false
	return true


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for s in men:
		if is_instance_valid(s) and s.alive:
			s.walk(delta)


# ------------------------------------------------------------- NUQSAAN
func _man_at(p: Vector2) -> Soldier:
	for s in men:
		if s.alive and s.body_box().has_point(p - s.position):
			return s
	return null


func hit_test(p: Vector2) -> bool:
	return alive and _man_at(p) != null


func hit_zone(p: Vector2) -> String:
	return "soldier" if hit_test(p) else ""


func blast(pos: Vector2, damage: float, radius: float, spec: Dictionary) -> float:
	if not alive:
		return 0.0
	var dealt := 0.0
	for s in men.duplicate():
		if not s.alive:
			continue
		var d: float = (s.position + Vector2(0, -16)).distance_to(pos)
		var hurt_by := damage * clampf(1.2 - d / radius, 0.0, 1.0)
		if hurt_by < 1.0:
			if d < radius * 3.0:
				s.scare(1.4)
			continue
		dealt += minf(hurt_by, s.hp)
		_wound(s, hurt_by, pos)
	if String(spec.get("fx", "fire")) in ["ice", "emp"] and dealt > 0.0:
		stun = maxi(stun, 1)
	_after(dealt)
	return dealt


## Goli lagi
func nick(damage: float, p: Vector2) -> void:
	var best: Soldier = null
	for s in men:
		if s.alive and (best == null or s.position.distance_to(p) < best.position.distance_to(p)):
			best = s
	if best == null:
		return
	FX.puff(best.position + Vector2(0, -20), Color(0.75, 0.2, 0.14, 0.6), 0.45)
	Sfx.play("bullet", best.position, -6.0, randf_range(0.8, 1.0))
	_wound(best, damage * 2.2, p)
	_after(damage)


func _wound(s: Soldier, amount: float, from: Vector2) -> void:
	s.hp -= amount
	if s.hp <= 0.0:
		s.die(from)
		if not friendly:
			reward.emit(8, s.position)
	else:
		s.scare(0.7)


func _after(dealt: float) -> void:
	_forget_dead()
	_count()
	hurt.emit(dealt)
	if hp <= 0.0 and alive:
		alive = false
		died.emit()


func burn_tick() -> float:
	return 0.0


# ------------------------------------------------------------- BARI
func attack(target: Node2D) -> void:
	_hits = 0.0
	var weak := stun > 0
	stun = maxi(stun - 1, 0)
	var list := men.duplicate()
	list.shuffle()
	var n := mini(list.size(), 7 if not weak else 2)
	for i in n:
		_job(list[i], target, i * 0.24)
	while _jobs > 0 or main.busy():
		await main.tick
	await main.wait(0.4)
	error = maxf(error * 0.86, 34.0 if friendly else 48.0)
	if _hits >= 1.0 and is_instance_valid(target):
		FX.float_text(main.spot_of(target) + Vector2(0, -120), "-%d" % roundi(_hits), Color("ffb35c"), 34)


func _job(s: Soldier, target: Node2D, wait: float) -> void:
	_jobs += 1
	await _soldier_fire(s, target, wait)
	_jobs -= 1
