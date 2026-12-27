extends Node
## GAME (autoload): coins, diamonds, 12 tanks, unke parts, rockets, level, settings aur SAVE.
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
	{"id": "storm", "name": "STORM MARK 1", "about": "90% of rockets bounce off", "best": "armor",
		"hp": 260.0, "damage": 1.65, "speed": 0.95, "fuel": 1.1, "price": 5000000, "gems": 0},
]

const TIGER := 10
const STORM := 11
const STORM_HP := 0.5                # dushman STORM MARK 1: 100 mein se 90 rocket mur jate hain, is liye HP kam


## Bare tank: jang mein in ki khaas entry hoti hai
static func is_king(skin: int) -> bool:
	return skin == TIGER or skin == STORM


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
	"storm": {"name": "STORM SHELL", "about": "4 of 5 hits are critical, +50% damage", "damage": 42.0, "radius": 120.0, "crater": 78.0,
		"speed": 1.2, "wind": 0.25, "size": 1.3, "shots": 1, "glow": "ffc070", "smoke": "d5cdbb", "fx": "fire", "power": "crit"},
	"tiger": {"name": "88 SHELL", "about": "4 of 5 hits are critical, +50% damage", "damage": 42.0, "radius": 120.0, "crater": 78.0,
		"speed": 1.16, "wind": 0.3, "size": 1.3, "shots": 1, "glow": "ffb060", "smoke": "cfc6b4", "fx": "fire", "power": "crit"},
}

## 6 SLOTS x 5 PARTS (0 = stock).  gain = har tier par kitna faida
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
	{"id": "fuel", "name": "FUEL", "icon": "fuel", "gain": {"fuel": 0.12},
		"parts": ["Stock Can", "Jerry Cans", "Fuel Drum", "Twin Drums", "Armoured Cell", "Hyper Cell"]},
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
var xp := 0                          # rank isi se banta hai
var rank_paid := 0                   # kis rank tak ka inaam le chuke
var callsign := ""                   # 1 vs 1 mein naam (game khud banati hai, koi likhta nahi)
var tasks_day := ""
var tasks: Array = []                # aaj ke 3 kaam: {id, have, paid}
var tasks_bonus := false
var duel_won := 0
var duel_played := 0
var duel_open := false               # online battle chal rahi hai. Game khulte waqt yeh sach mile = beech mein band kar di thi
var duel_dropped := false            # menu ko batana hai ke pichli battle haar gini gayi
var blue_day := ""
var blue_paid := 0
var home_page := "home"              # menu kis page par khule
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
	if callsign == "":
		new_callsign()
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
	for i in stages_for(lv).size():
		n += tanks_at(lv, i)
	return n


## Doosre marhale mein HELICOPTER bhi hota hai. Do tank wale marhale mein ek tank ki jagah leta hai
func heli_at(_lv: int, i: int) -> bool:
	return i == 1


func tanks_at(lv: int, i: int) -> int:
	return {"tank": 1, "duo": 1 if heli_at(lv, i) else 2}.get(stages_for(lv)[i], 0)


func goals_for(lv: int) -> Array:
	var n := tanks_in(lv)
	var out := ["Destroy %d enemy tank%s" % [n, "" if n == 1 else "s"]]
	if stages_for(lv).size() > 1:
		out.append("Destroy the enemy helicopter")
	if stages_for(lv).has("base"):
		out.append("Destroy the enemy base")
	return out


## n = is mission ka kaunsa tank. error = nishane ki ghalti (kam = tez dushman)
## king = madad ke sath aane wala bara tank (TIGER ya STORM MARK 1)
func enemy_for(lv: int, n := 0, king := false) -> Dictionary:
	const ORDER := [1, 2, 0, 3, 5, 4, 6, 8, 7, 9]
	const NAMES := ["HAWK", "RAZOR", "BOULDER", "CYCLONE", "HAMMER", "WRAITH", "COBRA", "GRIM", "SCORCH", "REAPER"]
	var i := lv - 1 + n * 3
	var skin: int = ORDER[i % 10]
	var boss := lv >= 10 and lv % 10 == 0 and n == 0 or king       # har 10th mission, ya madad ke sath: TIGER
	var storm := lv >= 15 and (lv % 10 == 5 and n == 0 or king and randf() < 0.4)      # 15, 25, 35... : STORM MARK 1
	if storm:
		skin = STORM
	elif boss:
		skin = TIGER
	elif skin == selected:               # dushman ka tank aap jaisa na ho
		skin = ORDER[(i + 1) % 10]
	var on := {}
	for k in SLOTS.size():             # level ke sath dushman ke parts bhi behtar
		on[SLOTS[k].id] = clampi((lv + (k * 2 + i * 3) % 5 - 2) / 4, 0, MAX_TIER)
	var share: float = [1.0, 1.0, 0.72, 0.6, 0.52][clampi(tanks_in(lv), 0, 4)]     # zyada tank = har ek ka HP kam
	return {"skin": skin, "name": "STORM MARK 1" if storm else ("TIGER" if boss else NAMES[i % 10]), "parts": on, "hp": roundf(minf(76.0 + lv * 7.5, 300.0) * share * (STORM_HP if storm else 1.0)),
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


## Aaj ki tareekh internet se (phone ki tareekh aage karne se tohfa nahi milta: tohfa lene ke liye net on hona zaroori)
func today() -> String:
	return Net.today()


func gift_ready() -> bool:
	return Net.knows_date() and (gift_day == "" or today() > gift_day)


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


# ------------------------------------------------------------- RANK: SOLDIER SE GENERAL
## xp = is rank ke liye kitna tajurba.  coins, gems = rank milne ka inaam.  bars = patti, stars = sitare (nishan)
const RANKS := [
	{"name": "SOLDIER", "xp": 0, "coins": 0, "gems": 0, "bars": 1, "stars": 0},
	{"name": "CORPORAL", "xp": 120, "coins": 5000, "gems": 0, "bars": 2, "stars": 0},
	{"name": "SERGEANT", "xp": 300, "coins": 8000, "gems": 0, "bars": 3, "stars": 0},
	{"name": "LIEUTENANT", "xp": 600, "coins": 12000, "gems": 0, "bars": 0, "stars": 1},
	{"name": "CAPTAIN", "xp": 1100, "coins": 20000, "gems": 0, "bars": 0, "stars": 2},
	{"name": "MAJOR", "xp": 1800, "coins": 30000, "gems": 0, "bars": 0, "stars": 3},
	{"name": "COLONEL", "xp": 2800, "coins": 45000, "gems": 1, "bars": 1, "stars": 3},
	{"name": "BRIGADIER", "xp": 4200, "coins": 60000, "gems": 1, "bars": 2, "stars": 3},
	{"name": "LT. GENERAL", "xp": 6200, "coins": 80000, "gems": 2, "bars": 3, "stars": 3},
	{"name": "GENERAL", "xp": 9000, "coins": 120000, "gems": 3, "bars": 4, "stars": 4},
]


func rank() -> int:
	var r := 0
	for i in RANKS.size():
		if xp >= int(RANKS[i].xp):
			r = i
	return r


func gain_xp(n: int) -> void:
	xp = clampi(xp + n, 0, 9999999)


func rank_ready() -> bool:
	return rank_paid < rank()


## Agle rank ka inaam lena (ek ek karke)
func take_rank() -> Dictionary:
	if not rank_ready():
		return {}
	rank_paid += 1
	var r: Dictionary = RANKS[rank_paid]
	earn(r.coins, r.gems)
	return r


# ------------------------------------------------------------- ROZ KE 3 KAAM (DAILY MISSIONS)
const TASKS := [
	{"id": "win", "text": "Win 2 missions", "need": 2, "coins": 4000, "icon": "star"},
	{"id": "tank", "text": "Destroy 5 enemy tanks", "need": 5, "coins": 3500, "icon": "skull_tank"},
	{"id": "crit", "text": "Hit the turret 3 times", "need": 3, "coins": 3000, "icon": "target"},
	{"id": "duel", "text": "Play 1 battle in 1 VS 1", "need": 1, "coins": 3500, "icon": "swords"},
	{"id": "stars", "text": "Finish a mission with 3 stars", "need": 1, "coins": 4000, "icon": "star"},
	{"id": "damage", "text": "Deal 400 damage", "need": 400, "coins": 3000, "icon": "bolt"},
	{"id": "air", "text": "Call 1 airstrike", "need": 1, "coins": 3000, "icon": "ammo_air"},
	{"id": "play", "text": "Finish 3 battles", "need": 3, "coins": 3000, "icon": "barrel"},
]
const TASKS_BONUS := 6000


func task_info(id: String) -> Dictionary:
	for t: Dictionary in TASKS:
		if t.id == id:
			return t
	return {}


## Naya din: 3 naye kaam (tareekh se, is liye din mein nahi badalte)
func fresh_tasks() -> void:
	var day := today()
	if tasks_day == day and tasks.size() == 3 or tasks_day > day and not Net.knows_date():
		return
	tasks_day = day
	tasks_bonus = false
	tasks = []
	var r := RandomNumberGenerator.new()
	r.seed = hash(day + callsign)
	var pool := range(TASKS.size())
	for i in 3:
		var k: int = pool.pop_at(r.randi_range(0, pool.size() - 1))
		tasks.append({"id": TASKS[k].id, "have": 0, "paid": false})
	save_game()


## Jang mein kuch kiya: agar aaj ka kaam hai to ginti barho
func did(what: String, n := 1) -> void:
	fresh_tasks()
	for t: Dictionary in tasks:
		if t.id == what:
			t.have = mini(int(t.have) + n, int(task_info(what).need))


func task_done(i: int) -> bool:
	return i < tasks.size() and int(tasks[i].have) >= int(task_info(tasks[i].id).need)


func tasks_ready() -> bool:
	if not Net.knows_date():
		return false
	for i in tasks.size():
		if task_done(i) and not tasks[i].paid:
			return true
	return false


## Wapas: kitne coins mile (teeno poore hon to upar se bonus)
func take_task(i: int) -> int:
	if not task_done(i) or tasks[i].paid or not Net.knows_date():
		return 0
	tasks[i].paid = true
	var c := int(task_info(tasks[i].id).coins)
	if not tasks_bonus and tasks.all(func(t: Dictionary) -> bool: return t.paid):
		tasks_bonus = true
		c += TASKS_BONUS
		gain_xp(40)
	earn(c)
	return c


# ------------------------------------------------------------- 1 VS 1
const NAMES_A := ["IRON", "STEEL", "DESERT", "SILENT", "BRAVE", "STORM", "GOLDEN", "SHADOW", "THUNDER", "RED", "ROYAL", "WILD", "FROZEN", "NIGHT", "SWIFT", "GRAND"]
const NAMES_B := ["WOLF", "EAGLE", "LION", "FALCON", "HAMMER", "TIGER", "COBRA", "HUNTER", "RIDER", "GUARD", "SCOUT", "RAVEN", "HAWK", "BEAR", "ARROW", "KNIGHT"]
## Jab koi khiladi na mile: bot ke naam, poori duniya se
const BOTS := ["AHMED", "HAMZA", "BILAL", "USMAN", "ZAIN", "FAHAD", "SAAD", "DANISH", "KAMRAN", "IMRAN", "ALI", "HASSAN", "JACK", "RYAN", "TYLER", "ETHAN", "LOGAN", "MASON", "MIKE", "JAKE",
	"BRANDON", "KEVIN", "OLIVER", "HARRY", "CARLOS", "DIEGO", "MATEO", "LUCAS", "RAFAEL", "LUCA", "MARCO", "HANS", "FELIX", "PIERRE", "IVAN", "DMITRI", "MEHMET", "EMRE", "OMAR", "KHALID",
	"YOUSSEF", "ARJUN", "ROHAN", "KENJI", "HARUTO", "MINHO", "WEI", "BUDI", "KWAME", "SIPHO"]
const DUEL_HP := 150.0
## Barabar ki larai: HP sab ka ek, aur jis tank ka rocket zyada marta hai us ka zor thora kam
const DUEL_POWER := {"ranger": 1.0, "dune": 1.08, "frost": 1.1, "iron": 1.0, "volt": 1.08, "inferno": 0.95, "viper": 0.55, "titan": 1.0, "tsunami": 0.98, "phantom": 0.95, "tiger": 0.78, "storm": 0.7}


func new_callsign() -> void:
	callsign = "%s %s %d" % [NAMES_A.pick_random(), NAMES_B.pick_random(), randi_range(10, 99)]


func duel_stats(skin: int) -> Dictionary:
	var t: Dictionary = TANKS[skin]
	return {"hp": DUEL_HP, "damage": float(DUEL_POWER.get(t.id, 1.0)), "speed": lerpf(1.0, t.speed, 0.4), "fuel": 1.0, "aim": 1.5, "block": 0.0, "grip": 1.0}


## Bot ke 100 mein se kitne rocket lagte hain: naye khiladi ke liye aasan, phir 70
func computer_aim() -> float:
	return 0.5 if duel_played < 3 else (0.6 if duel_played < 6 else 0.7)


## Bluetooth: roz pehle 5 match ka inaam (do phone rakh kar coins banana band)
func blue_pays() -> bool:
	if blue_day != today():
		blue_day = today()
		blue_paid = 0
	return blue_paid < Duel.BLUE_PAID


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
	for k: String in ["coins", "diamonds", "level", "wins", "owned", "selected", "parts", "stock", "settings", "gift_day", "gift_streak", "seen",
			"xp", "rank_paid", "callsign", "tasks_day", "tasks", "tasks_bonus", "duel_won", "duel_played", "duel_open", "blue_day", "blue_paid"]:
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
	xp = maxi(int(f.get_value("save", "xp", wins * 60)), 0)            # purane khiladi: jeeti hui missions ka tajurba
	rank_paid = clampi(int(f.get_value("save", "rank_paid", 0)), 0, RANKS.size() - 1)
	callsign = str(f.get_value("save", "callsign", ""))
	tasks_day = str(f.get_value("save", "tasks_day", ""))
	tasks_bonus = bool(f.get_value("save", "tasks_bonus", false))
	tasks = []
	var had_tasks: Variant = f.get_value("save", "tasks", [])
	for t: Variant in (had_tasks if had_tasks is Array else []):
		if t is Dictionary and not task_info(str(t.get("id", ""))).is_empty() and tasks.size() < 3:
			tasks.append({"id": str(t.id), "have": maxi(int(t.get("have", 0)), 0), "paid": bool(t.get("paid", false))})
	duel_won = maxi(int(f.get_value("save", "duel_won", 0)), 0)
	duel_played = maxi(int(f.get_value("save", "duel_played", 0)), 0)
	if bool(f.get_value("save", "duel_open", false)):
		duel_played += 1
		duel_dropped = true
	blue_day = str(f.get_value("save", "blue_day", ""))
	blue_paid = maxi(int(f.get_value("save", "blue_paid", 0)), 0)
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
