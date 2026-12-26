extends Node
## GAME (autoload): coins, diamonds, 11 tanks, unke parts, rockets, level, settings aur SAVE.
## Naya tank, qeemat ya taqat yahin se badlein.

signal money_changed

const TITLE := "TANK STORM"
const SITE := "https://syedhunainshah233.github.io/tank-storm/"
const SAVE_PATH := "user://tank_game_save.cfg"
const MAX_TIER := 5

## hp, damage, speed, fuel: 1.0 = normal.  price = coins, gems = diamonds
## best = is tank ka khaas slot: us ke parts 1.5 guna faida dete hain
const TANKS := [
	{"id": "ranger", "name": "RANGER", "about": "Reliable all-rounder", "best": "barrel",
		"hp": 100.0, "damage": 1.0, "speed": 1.0, "fuel": 1.0, "price": 0, "gems": 0},
	{"id": "dune", "name": "DUNE FOX", "about": "Light and very fast", "best": "engine",
		"hp": 90.0, "damage": 1.0, "speed": 1.45, "fuel": 1.45, "price": 120000, "gems": 0},
	{"id": "frost", "name": "FROSTBITE", "about": "Freezes enemy tracks", "best": "turret",
		"hp": 118.0, "damage": 1.05, "speed": 1.05, "fuel": 1.15, "price": 200000, "gems": 0},
	{"id": "iron", "name": "IRONCLAD", "about": "Heavy steel, huge craters", "best": "armor",
		"hp": 150.0, "damage": 1.12, "speed": 0.78, "fuel": 0.85, "price": 360000, "gems": 0},
	{"id": "volt", "name": "VOLTAGE", "about": "EMP shells jam enemy aim", "best": "turret",
		"hp": 132.0, "damage": 1.22, "speed": 1.25, "fuel": 1.25, "price": 500000, "gems": 0},
	{"id": "inferno", "name": "INFERNO", "about": "Burns the enemy every turn", "best": "barrel",
		"hp": 126.0, "damage": 1.15, "speed": 1.1, "fuel": 1.0, "price": 750000, "gems": 0},
	{"id": "viper", "name": "VIPER", "about": "Splits into five bomblets", "best": "tracks",
		"hp": 122.0, "damage": 1.18, "speed": 1.3, "fuel": 1.2, "price": 1000000, "gems": 0},
	{"id": "titan", "name": "TITAN", "about": "Royal giant, twin rockets", "best": "armor",
		"hp": 185.0, "damage": 1.25, "speed": 0.7, "fuel": 0.85, "price": 1200000, "gems": 0},
	{"id": "tsunami", "name": "TSUNAMI", "about": "Rocket hunts its target", "best": "engine",
		"hp": 145.0, "damage": 1.24, "speed": 1.25, "fuel": 1.3, "price": 1600000, "gems": 0},
	{"id": "phantom", "name": "PHANTOM", "about": "Plasma ignores armour", "best": "barrel",
		"hp": 155.0, "damage": 1.35, "speed": 1.35, "fuel": 1.35, "price": 2000000, "gems": 0},
	{"id": "tiger", "name": "TIGER", "about": "The king of tanks. 80% critical hits", "best": "barrel",
		"hp": 230.0, "damage": 1.6, "speed": 0.85, "fuel": 1.0, "price": 3000000, "gems": 0},
]

## HAR TANK KA APNA ROCKET.  speed/wind: 1.0 = normal,  glow = rang,  shots = kitne ek sath
const ROCKETS := {
	"ranger": {"name": "AP SHELL", "about": "Breaks armour, next hit +40%", "damage": 35.0, "radius": 95.0, "crater": 58.0,
		"speed": 1.0, "wind": 1.0, "size": 1.0, "shots": 1, "glow": "ffb45a", "smoke": "ebe6db", "fx": "fire", "power": "crack"},
	"dune": {"name": "SWIFT ROCKET", "about": "Fastest rocket, cripples the tracks", "damage": 33.0, "radius": 90.0, "crater": 50.0,
		"speed": 1.18, "wind": 0.25, "size": 0.9, "shots": 1, "glow": "ff8a5a", "smoke": "f0dcb8", "fx": "fire", "power": "cripple"},
	"frost": {"name": "CRYO ROCKET", "about": "Frozen tank cannot move one turn", "damage": 32.0, "radius": 100.0, "crater": 52.0,
		"speed": 1.0, "wind": 0.8, "size": 1.0, "shots": 1, "glow": "8fdcff", "smoke": "d6f0ff", "fx": "ice"},
	"iron": {"name": "BUNKER BUSTER", "about": "Massive blast, giant crater", "damage": 38.0, "radius": 135.0, "crater": 96.0,
		"speed": 0.95, "wind": 0.7, "size": 1.3, "shots": 1, "glow": "ff9a3c", "smoke": "bdb7ab", "fx": "fire"},
	"volt": {"name": "EMP ROCKET", "about": "Jams enemy targeting", "damage": 33.0, "radius": 105.0, "crater": 48.0,
		"speed": 1.05, "wind": 0.6, "size": 1.0, "shots": 1, "glow": "4fe6ff", "smoke": "bfeaff", "fx": "emp"},
	"inferno": {"name": "NAPALM ROCKET", "about": "Target burns for three turns", "damage": 27.0, "radius": 115.0, "crater": 50.0,
		"speed": 1.0, "wind": 1.0, "size": 1.1, "shots": 1, "glow": "ff6a1f", "smoke": "5e514a", "fx": "napalm"},
	"viper": {"name": "CLUSTER ROCKET", "about": "Splits into 5 bomblets", "damage": 14.0, "radius": 78.0, "crater": 42.0,
		"speed": 1.0, "wind": 0.8, "size": 1.05, "shots": 1, "glow": "dcff5a", "smoke": "dfe8c0", "fx": "fire"},
	"titan": {"name": "TWIN ROCKETS", "about": "Two rockets in one shot", "damage": 21.0, "radius": 92.0, "crater": 52.0,
		"speed": 1.0, "wind": 0.8, "size": 0.95, "shots": 2, "glow": "ffd873", "smoke": "f3ead2", "fx": "fire"},
	"tsunami": {"name": "HOMING ROCKET", "about": "Steers into nearby targets", "damage": 33.0, "radius": 95.0, "crater": 52.0,
		"speed": 1.0, "wind": 0.6, "size": 1.0, "shots": 1, "glow": "6ff0dc", "smoke": "d2f3ec", "fx": "fire"},
	"phantom": {"name": "PLASMA BOLT", "about": "Ignores armour and wind", "damage": 38.0, "radius": 105.0, "crater": 60.0,
		"speed": 1.12, "wind": 0.0, "size": 1.1, "shots": 1, "glow": "d86bff", "smoke": "c79bf0", "fx": "plasma"},
	"tiger": {"name": "88 SHELL", "about": "4 of 5 hits are critical, +50% damage", "damage": 42.0, "radius": 120.0, "crater": 78.0,
		"speed": 1.16, "wind": 0.3, "size": 1.3, "shots": 1, "glow": "ffb060", "smoke": "cfc6b4", "fx": "fire", "power": "crit"},
}

## 5 SLOTS x 5 PARTS (0 = stock).  gain = har tier par kitna faida
const SLOTS := [
	{"id": "engine", "name": "ENGINE", "icon": "engine", "gain": {"speed": 0.08, "fuel": 0.08},
		"parts": ["Stock Diesel", "Twin Exhaust", "Turbo Diesel", "Twin Turbo", "Gas Turbine", "Fusion Core"]},
	{"id": "tracks", "name": "WHEELS", "icon": "wheel", "gain": {"speed": 0.03, "grip": 0.14},
		"parts": ["Stock Wheels", "Steel Rims", "All-Terrain", "Spike Grip", "Titanium", "Mag Drive"]},
	{"id": "barrel", "name": "BARREL", "icon": "barrel", "gain": {"damage": 0.07},
		"parts": ["Stock Barrel", "Long Barrel", "Muzzle Brake X", "Vented Shroud", "Twin Barrel", "Rail Gun"]},
	{"id": "turret", "name": "TURRET", "icon": "turret", "gain": {"aim": 0.16, "damage": 0.02},
		"parts": ["Stock Turret", "Machine Gun", "Reactive Blocks", "Radar Dish", "Missile Rack", "Shield Dome"]},
	{"id": "armor", "name": "BODY", "icon": "armor", "gain": {"hp": 0.08, "block": 0.03},
		"parts": ["Stock Skirts", "Steel Plates", "Reactive Bricks", "Slat Cage", "Composite", "Nano Armour"]},
]
const PART_COINS := [0, 10000, 25000, 50000, 100000, 200000]
const PART_GEMS := [0, 0, 0, 0, 0, 0]

const MAPS := [
	{"id": "valley", "name": "GREEN VALLEY", "amb": "amb_birds", "weather": "", "wind": 55.0, "ground": "7d7a4b",
		"soil": ["5a4630", "7d6246", "58432f", "261d17"], "grass": ["5d6f36", "7d8b4a", "47562c"], "blades": true,
		"burn": ["43301f", "36271c", "7d5434"], "dust": "bd9160", "tint": "ffffff",
		"props": ["tree", "tree", "pine", "bush", "bush", "rock", "barrel"], "night": false},
	{"id": "desert", "name": "BURNING DUNES", "amb": "amb_wind", "weather": "sand", "wind": 80.0, "ground": "cf9250",
		"soil": ["a07a4e", "bd9562", "8f6a43", "43301f"], "grass": ["c9a468", "dcbb82", "b08a52"], "blades": false,
		"burn": ["6b472a", "543720", "a8733f"], "dust": "e0b577", "tint": "fff8ec",
		"props": ["cactus", "cactus", "rock_desert", "rock_desert", "bush", "sandbags", "barrel"], "night": false},
	{"id": "snow", "name": "FROZEN PASS", "amb": "amb_wind", "weather": "snow", "wind": 65.0, "ground": "9db3bf",
		"soil": ["5f564f", "7a7068", "544b45", "272322"], "grass": ["dfeaf0", "ffffff", "b4c7d2"], "blades": false,
		"burn": ["5b5552", "4a4341", "7a675c"], "dust": "e4edf2", "tint": "f2f7ff",
		"props": ["pine_snow", "pine_snow", "pine_snow", "rock_snow", "rock_snow", "sandbags", "barrel"], "night": false},
	{"id": "night", "name": "MIDNIGHT RUINS", "amb": "amb_night", "weather": "embers", "wind": 60.0, "ground": "241f33",
		"soil": ["4e423a", "655448", "42372f", "1b1717"], "grass": ["52663f", "73864f", "3b4a2c"], "blades": true,
		"burn": ["33261f", "281d19", "5d4231"], "dust": "9c8068", "tint": "cbd2f0",
		"props": ["dead_tree", "dead_tree", "pine", "rock", "bush", "sandbags", "barrel"], "night": true},
	{"id": "storm", "name": "STORM FRONT", "amb": "amb_rain", "weather": "rain", "wind": 95.0, "ground": "2c2a28",
		"soil": ["4a3a2e", "60493a", "3f3029", "1a1412"], "grass": ["51653a", "6d8049", "3a4a2b"], "blades": true,
		"burn": ["2c231c", "221b17", "4a382b"], "dust": "8a7866", "tint": "d2d9e4",
		"props": ["dead_tree", "pine", "pine", "rock", "bush", "sandbags", "barrel"], "night": true},
]

const SHOP := [
	{"id": "heavy", "name": "HEAVY ROUND", "about": "Your rocket, 50% stronger", "icon": "ammo_heavy", "price": 3000, "gems": 0},
	{"id": "air", "name": "AIRSTRIKE", "about": "Jet drops five bombs", "icon": "ammo_air", "price": 0, "gems": 1},
	{"id": "repair", "name": "REPAIR KIT", "about": "+35% HP and fixes all parts", "icon": "repair", "price": 3500, "gems": 0},
	{"id": "coins", "name": "15,000 COINS", "about": "Trade diamonds for coins", "icon": "coin", "price": 0, "gems": 4},
]

## Coins aur diamonds memory mein seedhe number ki shakal mein nahi rakhe jate (cheat apps inhein dhoond kar badalti hain)
var coins: int:
	get: return _coins.read()
	set(v): _coins.write(v)
var diamonds: int:
	get: return _gems.read()
	set(v): _gems.write(v)
var _coins := Vault.new(2500)
var _gems := Vault.new(5)
var level := 1
var wins := 0
var owned: Array = [0]
var selected := 0
var parts := {}                      # tank index -> {slot: [kharida hua tier, laga hua tier]}
var stock := {"heavy": 0, "air": 0, "repair": 0}
var settings := {"sfx": 1.0, "amb": 0.8, "shake": true, "vibrate": true, "voice": true, "quality": 0, "fullscreen": false}
var gift_day := ""
var gift_streak := 0
var garage_mode := "tanks"           # garage kis page par khule
var mobile := false
var seen := false                    # pehli mission ho chuki (jeeta ya haara). Us se pehle koi ad nahi
var gift_shown := false              # is dafa daily check-in khud khul chuka
var unlocked := false                # test wali APK: sab kuch khula
var _closing := false


## Number do alag chaabiyon se chhupa hua. Koi ek badal de to asli (chhota) wala chalta hai
class Vault:
	var _k1 := 0
	var _k2 := 0
	var _a := 0
	var _b := 0

	func _init(v: int) -> void:
		write(v)

	func write(v: int) -> void:
		v = clampi(v, 0, 999999999)
		_k1 = randi() << 8 | 0x5b
		_k2 = randi() << 9 | 0x133
		_a = v ^ _k1
		_b = (v * 7 + 11) ^ _k2

	func read() -> int:
		var one := _a ^ _k1
		var two := ((_b ^ _k2) - 11) / 7
		if one != two:
			one = clampi(mini(one, two), 0, 999999999)
			write(one)
		return one


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mobile = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	unlocked = OS.has_feature("unlocked") or (OS.is_debug_build() and OS.has_environment("UNLOCKED"))
	load_game()
	if unlocked:
		_unlock_all()
	apply_settings.call_deferred()


## Game pehli dafa khuli hai: seedha mission 1, bina kisi ad ke
func first_time() -> bool:
	return not seen


## Test APK: saare tank, saare parts, dher sara paisa
func _unlock_all() -> void:
	coins = 99999999
	diamonds = 9999
	owned = range(TANKS.size())
	for id: String in stock:
		stock[id] = maxi(int(stock[id]), 99)
	for t in TANKS.size():
		for sl: Dictionary in SLOTS:
			var d := _slot_data(t, sl.id)
			if d[0] < MAX_TIER:
				d[0] = MAX_TIER
				d[1] = MAX_TIER


# ------------------------------------------------------------- PAISA
const COMBAT := 8                    # jang mein nuqsaan aur tabahi ke coins


## Mission jeetne ka inaam: mission 1 takreeban 5 hazaar, 10 par 18 hazaar, 20 par 33 hazaar (jang ke coins mila kar)
func mission_pay(lv: int, stars: int, areas: int) -> int:
	return 3000 + (lv - 1) * 1150 + stars * 300 + (areas - 1) * 500


## Bari raqam chhoti likhai mein: 12,500   120K   1.25M
static func money(n: int) -> String:
	if n >= 1000000:
		var m := "%.2f" % (floorf(n / 10000.0) / 100.0)
		return m.rstrip("0").rstrip(".") + "M"
	if n >= 100000:
		return "%dK" % (n / 1000)
	return ("%d,%03d" % [n / 1000, n % 1000]) if n >= 1000 else str(n)


func earn(c: int, d := 0) -> void:
	coins += c
	diamonds += d
	money_changed.emit()
	save_game()


func can_pay(price: int, gems: int) -> bool:
	return coins >= price and diamonds >= gems


func pay(price: int, gems: int) -> bool:
	if not can_pay(price, gems):
		return false
	coins -= price
	diamonds -= gems
	money_changed.emit()
	return true


func buy_tank(i: int) -> bool:
	if owned.has(i) or not pay(TANKS[i].price, TANKS[i].gems):
		return false
	owned.append(i)
	selected = i
	save_game()
	return true


func buy_item(item: Dictionary) -> bool:
	if not pay(item.price, item.gems):
		return false
	if item.id == "coins":
		coins += 15000
		money_changed.emit()
	else:
		stock[item.id] += 1
	save_game()
	return true


# ------------------------------------------------------------- PARTS
func _slot_data(tank: int, slot: String) -> Array:
	if not parts.has(tank):
		parts[tank] = {}
	if not parts[tank].has(slot):
		parts[tank][slot] = [0, 0]
	return parts[tank][slot]


## Kahan tak khareeda hua hai
func part_owned(tank: int, slot: String) -> int:
	return _slot_data(tank, slot)[0]


## Abhi kaunsa laga hua hai
func part_on(tank: int, slot: String) -> int:
	return _slot_data(tank, slot)[1]


func parts_on(tank: int) -> Dictionary:
	var out := {}
	for s: Dictionary in SLOTS:
		out[s.id] = part_on(tank, s.id)
	return out


func part_price(_tank: int, tier: int) -> Array:
	return [PART_COINS[tier], PART_GEMS[tier]]


func buy_part(tank: int, slot: String, tier: int) -> bool:
	var d := _slot_data(tank, slot)
	if not owned.has(tank) or tier != d[0] + 1 or tier > MAX_TIER:
		return false
	var p := part_price(tank, tier)
	if not pay(p[0], p[1]):
		return false
	d[0] = tier
	d[1] = tier
	save_game()
	return true


func equip_part(tank: int, slot: String, tier: int) -> bool:
	var d := _slot_data(tank, slot)
	if tier > d[0] or tier == d[1]:
		return false
	d[1] = tier
	save_game()
	return true


# ------------------------------------------------------------- TANK KI TAQAT
func stats_of(i: int) -> Dictionary:
	return stats_with(i, parts_on(i))


func stats_with(i: int, on: Dictionary) -> Dictionary:
	var t: Dictionary = TANKS[i]
	var add := {"hp": 0.0, "damage": 0.0, "speed": 0.0, "fuel": 0.0, "aim": 0.0, "block": 0.0, "grip": 0.0}
	for s: Dictionary in SLOTS:
		var k := 1.5 if t.best == s.id else 1.0
		for g: String in s.gain:
			add[g] += float(s.gain[g]) * int(on.get(s.id, 0)) * k
	return {"hp": roundf(t.hp * (1.0 + add.hp)), "damage": t.damage * (1.0 + add.damage),
		"speed": t.speed * (1.0 + add.speed), "fuel": t.fuel * (1.0 + add.fuel),
		"aim": 1.0 + add.aim, "block": add.block, "grip": 1.0 + add.grip}


func rocket_of(i: int) -> Dictionary:
	return ROCKETS[TANKS[i].id]


## MISSIONS: har level mein kaun kaun se marhale hain.
## tank = ek tank,  duo = do tank ek sath (dono baari baari fire),  base = dushman ka base tabah karo
const EARLY := [["tank"], ["tank", "base"], ["tank", "tank"], ["duo"], ["tank", "base"], ["duo", "tank"],
	["tank", "tank", "base"], ["duo", "base"], ["duo", "duo"], ["tank", "duo", "base"]]
const LATE := [["tank", "duo"], ["duo", "base"], ["tank", "tank", "base"], ["duo", "duo"], ["duo", "tank", "base"]]


func stages_for(lv: int) -> Array:
	return EARLY[lv - 1] if lv <= EARLY.size() else LATE[(lv - EARLY.size() - 1) % LATE.size()]


## Kaunsa base (0..19): har nayi base wali mission mein agla
func base_for(lv: int) -> int:
	var n := 0
	for i in range(1, lv):
		n += int(stages_for(i).has("base"))
	return n % 20


## Mission mein kul kitne tank hain
func tanks_in(lv: int) -> int:
	var n := 0
	for s: String in stages_for(lv):
		n += {"tank": 1, "duo": 2}.get(s, 0)
	return n


func goals_for(lv: int) -> Array:
	var n := tanks_in(lv)
	var out := ["Destroy %d enemy tank%s" % [n, "" if n == 1 else "s"]]
	if stages_for(lv).has("base"):
		out.append("Destroy the enemy base")
	return out


## n = is mission ka kaunsa tank. error = nishane ki ghalti (kam = tez dushman)
func enemy_for(lv: int, n := 0, tiger := false) -> Dictionary:
	const ORDER := [1, 2, 0, 3, 5, 4, 6, 8, 7, 9]
	const NAMES := ["HAWK", "RAZOR", "BOULDER", "CYCLONE", "HAMMER", "WRAITH", "COBRA", "GRIM", "SCORCH", "REAPER"]
	var i := lv - 1 + n * 3
	var skin: int = ORDER[i % 10]
	var boss := lv >= 10 and lv % 10 == 0 and n == 0 or tiger      # har 10th mission, ya madad ke sath: TIGER
	if boss:
		skin = 10
	elif skin == selected:               # dushman ka tank aap jaisa na ho
		skin = ORDER[(i + 1) % 10]
	var on := {}
	for k in SLOTS.size():             # level ke sath dushman ke parts bhi behtar
		on[SLOTS[k].id] = clampi((lv + (k * 2 + i * 3) % 5 - 2) / 4, 0, MAX_TIER)
	var share: float = [1.0, 1.0, 0.72, 0.6, 0.52][clampi(tanks_in(lv), 0, 4)]     # zyada tank = har ek ka HP kam
	return {"skin": skin, "name": "TIGER" if boss else NAMES[i % 10], "parts": on, "hp": roundf(minf(76.0 + lv * 7.5, 300.0) * share),
		"damage": minf(0.72 + lv * 0.022, 1.3) * [1.0, 1.0, 0.85, 0.75, 0.68][clampi(tanks_in(lv), 0, 4)], "speed": 1.0, "fuel": 1.0, "aim": 1.0, "block": 0.0, "grip": 1.0,
		"error": maxf(15.5 - lv * 0.42, 6.0)}


## Dost tank: aap ke level jitna taaqatwar, tank har dafa alag
func ally_for(lv: int) -> Dictionary:
	const NAMES := ["EAGLE", "GUARDIAN", "THUNDER", "FALCON", "BRAVO"]
	var skin := (selected + randi_range(1, TANKS.size() - 1)) % TANKS.size()
	var on := {}
	for slot: Dictionary in SLOTS:
		on[slot.id] = clampi(lv / 4, 0, MAX_TIER)
	return {"skin": skin, "name": NAMES.pick_random(), "parts": on, "hp": roundf(minf(72.0 + lv * 6.0, 260.0)),
		"damage": minf(0.72 + lv * 0.022, 1.3), "speed": 1.0, "fuel": 1.0, "aim": 1.0, "block": 0.0, "grip": 1.0, "error": maxf(12.5 - lv * 0.35, 5.0)}


func map_for(lv: int) -> Dictionary:
	return MAPS[(lv - 1) % MAPS.size()]


# ------------------------------------------------------------- DAILY CHECK-IN (7 din)
## Har din coins, sirf 7th day par 1 diamond.  [coins, diamonds]
const DAILY := [[2500, 0], [3500, 0], [5000, 0], [6500, 0], [8000, 0], [10000, 0], [15000, 1]]


## Aaj ki tareekh internet se (phone ki tareekh aage karne se tohfa nahi milta)
func today() -> String:
	return Net.today()


func gift_ready() -> bool:
	return gift_day == "" or today() > gift_day


## Aaj kaunsa din hai (0..6). Ek din chhoot jaye to phir day 1 se
func gift_today() -> int:
	if gift_day != "" and gift_ready():
		var gap := Time.get_unix_time_from_datetime_string(today()) - Time.get_unix_time_from_datetime_string(gift_day)
		if gap > 86400 * 1.5 or gap < 0:
			return 0
	return gift_streak % 7


func take_gift(double := false) -> Array:
	if not gift_ready():
		return [0, 0]
	var n := gift_today()
	var g: Array = [DAILY[n][0] * (2 if double else 1), DAILY[n][1]]
	gift_day = today()
	gift_streak = n + 1
	earn(g[0], g[1])
	return g


# ------------------------------------------------------------- ADS KE INAAM
const AD_COINS := 2500
const AD_GEMS := 1


func ad_reward(what: String) -> void:
	match what:
		"coins": earn(AD_COINS)
		"gems": earn(0, AD_GEMS)
		"heavy", "air", "repair":
			stock[what] += 1
			save_game()


# ------------------------------------------------------------- SETTINGS + SAVE
## 1.0 = poore effects, kamzor phone par kam
func quality() -> float:
	match int(settings.quality):
		1: return 0.45
		2: return 1.0
	return 0.7 if mobile else 1.0


func apply_settings() -> void:
	Sfx.set_volume("SFX", settings.sfx)
	Sfx.set_volume("AMB", settings.amb)
	Engine.max_fps = 60 if mobile else 240
	if mobile or DisplayServer.get_name() == "headless":
		return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != bool(settings.fullscreen):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func vibrate(ms: int) -> void:
	if mobile and settings.vibrate:
		Input.vibrate_handheld(ms)


## SAVE: AES se band file, chaabi har install ki apni. Kisi ne file badli to khulti hi nahi.
## Pehle nayi file likhi jati hai, phir purani ki jagah aati hai (beech mein battery khatam ho to bhi save bacha rahe).
const VAULT_PATH := "user://storm.dat"
const VAULT_OLD := "user://storm.bak"
const _BITS := ["t9Kq", "7vRz", "mW2x", "Hc5p", "Lb8s", "Yf3n"]
var _pass := ""


func _key() -> String:
	if _pass == "":
		var salt_path := "user://storm.id"
		var salt := FileAccess.get_file_as_string(salt_path) if FileAccess.file_exists(salt_path) else ""
		if salt.length() < 32:
			salt = Crypto.new().generate_random_bytes(24).hex_encode()
			var f := FileAccess.open(salt_path, FileAccess.WRITE)
			if f:
				f.store_string(salt)
				f.close()
		_pass = (_BITS[3] + salt + _BITS[0] + _BITS[5] + _BITS[2] + _BITS[4] + _BITS[1]).sha256_text()
	return _pass


func save_game() -> void:
	var f := ConfigFile.new()
	for k: String in ["coins", "diamonds", "level", "wins", "owned", "selected", "parts", "stock", "settings", "gift_day", "gift_streak", "seen"]:
		f.set_value("save", k, get(k))
	var fresh := VAULT_PATH + ".new"
	if f.save_encrypted_pass(fresh, _key()) != OK:
		return
	var dir := DirAccess.open("user://")
	if FileAccess.file_exists(VAULT_PATH):
		if FileAccess.file_exists(VAULT_OLD):
			dir.remove(VAULT_OLD)
		dir.rename(VAULT_PATH, VAULT_OLD)
	dir.rename(fresh, VAULT_PATH)


## Band file, warna us ki pichhli copy, warna (sirf PC / developer build) purani khuli file
func _read_save() -> ConfigFile:
	for path: String in [VAULT_PATH, VAULT_OLD]:
		if FileAccess.file_exists(path):
			var f := ConfigFile.new()
			if f.load_encrypted_pass(path, _key()) == OK and f.has_section("save"):
				return f
	if FileAccess.file_exists(SAVE_PATH) and (OS.is_debug_build() or not mobile):
		var f := ConfigFile.new()
		var ok := f.load(SAVE_PATH) == OK
		DirAccess.remove_absolute(SAVE_PATH)
		if ok:
			return f
	return null


func load_game() -> void:
	var f := _read_save()
	if f == null:
		return
	coins = maxi(int(f.get_value("save", "coins", coins)), 0)
	diamonds = maxi(int(f.get_value("save", "diamonds", diamonds)), 0)
	level = maxi(int(f.get_value("save", "level", level)), 1)
	wins = maxi(int(f.get_value("save", "wins", wins)), 0)
	seen = bool(f.get_value("save", "seen", false)) or (wins > 0 or level > 1) and not OS.has_feature("emulator_test")
	gift_day = str(f.get_value("save", "gift_day", ""))
	gift_streak = maxi(int(f.get_value("save", "gift_streak", 0)), 0)
	owned = []
	var had: Variant = f.get_value("save", "owned", [0])
	for i: Variant in (had if had is Array else []):
		if int(i) >= 0 and int(i) < TANKS.size() and not owned.has(int(i)):
			owned.append(int(i))
	if not owned.has(0):
		owned.append(0)
	selected = int(f.get_value("save", "selected", 0))
	if not owned.has(selected):
		selected = 0
	_merge(stock, f.get_value("save", "stock", {}))
	_merge(settings, f.get_value("save", "settings", {}))
	parts = {}
	var p: Variant = f.get_value("save", "parts", {})
	if p is Dictionary:
		for t: Variant in p:
			for s: Dictionary in SLOTS:
				var d: Variant = p[t].get(s.id, [0, 0]) if p[t] is Dictionary else [0, 0]
				if d is Array and d.size() == 2 and int(t) >= 0 and int(t) < TANKS.size():
					var own := clampi(int(d[0]), 0, MAX_TIER)
					_slot_data(int(t), s.id)[0] = own
					_slot_data(int(t), s.id)[1] = clampi(int(d[1]), 0, own)
	# purani game ke upgrades naye parts ban jate hain
	var old: Variant = f.get_value("save", "upgrades", {})
	if old is Dictionary and not old.is_empty() and not f.has_section_key("save", "parts"):
		for t: int in owned:
			for pair: Array in [["armor", "armor"], ["gun", "barrel"], ["engine", "engine"]]:
				var n := clampi(int(old.get(pair[0], 0)), 0, MAX_TIER)
				parts[t] = parts.get(t, {})
				parts[t][pair[1]] = [n, n]


func _merge(into: Dictionary, from: Variant) -> void:
	if from is Dictionary:
		for k: Variant in into:
			if from.has(k) and typeof(from[k]) == typeof(into[k]):
				into[k] = from[k]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:      # phone par home button
		save_game()


## Save karke, awazein rok kar, safai se band karna
func quit() -> void:
	if _closing:
		return
	_closing = true
	save_game()
	Sfx.stop_all()
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_tree().quit()
