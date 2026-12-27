extends Node
## 1 VS 1 (autoload): khiladi dhoondna, dono phone ke beech baat, aur match ki maloomat.
## Raasta do qism ka hai: Cloud (internet) ya Blue (Bluetooth). Jang (duel_battle.gd) ko farq nahi parta.
##
## PAIGHAM (JSON):  rd jang khul gayi | mv chalna aur nishana | rp repair | fr fire | lg rocket ka anjaam | ps waqt nikal gaya | by chala gaya

signal news(text: String)                # "SEARCHING..." jaisi baat
signal found                             # match pakka
signal failed(text: String)              # nahi ho saka, wajah
signal lost(why: String)                 # match ke beech raabta toota: "left" / "net"
signal came_back(away: float)            # phone par dobara game khuli, itne second bahar rahe

const VERSION := 2                       # 1 VS 1 ka version: dono phone par ek hona zaroori hai
const SEARCH := 15.0                     # itne second khiladi dhoondna, phir computer
const WIN_ONLINE := 6000
const LOSE_ONLINE := 1500
const WIN_BLUE := 2000
const LOSE_BLUE := 800
const OFFLINE := "You are offline"
const OLD := "Please update your version"
const STORE := "https://play.google.com/store/apps/details?id=com.syedtechdevelopers.tankstorm"
const AWAY_MOST := 20.0                  # online match mein itne second se zyada bahar = haar (doosre phone ko 26 second mein pata chalta hai)
const BLUE_PAID := 5                     # Bluetooth ke itne match roz inaam dete hain

var mode := ""                           # "online", "blue"
var computer := false                    # samne computer hai
var rival := {}                          # {n naam, k tank, p parts, r rank}
var match_seed := 0
var host := true                         # guest ko poora maidan ulta dikhta hai (dono apne aap ko baayein dekhte hain)
var on := false                          # match chal raha hai
var inbox: Array[Dictionary] = []
var cloud: Cloud
var blue: Blue
var _away := 0.0
var _away_date := 0.0
var _busy := 0
var old_ok := false                      # khiladi ko bata diya ke naya version aa chuka hai, woh phir bhi khelna chahta hai


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func card() -> Dictionary:
	var p := []
	for s: Dictionary in Game.SLOTS:
		p.append(Game.part_on(Game.selected, s.id))
	return {"v": VERSION, "n": Game.callsign, "k": Game.selected, "p": p, "r": Game.rank()}


## Doosre phone se aayi hui cheez par bharosa nahi: sab kuch had ke andar
static func clean(d: Variant) -> Dictionary:
	if not d is Dictionary:
		return {}
	var n := ""
	for c in str(d.get("n", "")).to_upper().left(19):
		if c == " " or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
			n += c
	var p := []
	var from: Variant = d.get("p", [])
	for i in Game.SLOTS.size():
		p.append(clampi(int(from[i]) if from is Array and i < from.size() else 0, 0, Game.MAX_TIER))
	return {"v": int(d.get("v", 0)), "n": n if n.strip_edges() != "" else "PLAYER", "k": clampi(int(d.get("k", 0)), 0, Game.TANKS.size() - 1), "p": p, "r": clampi(int(d.get("r", 0)), 0, Game.RANKS.size() - 1)}


static func parts_of(c: Dictionary) -> Dictionary:
	var out := {}
	for i in Game.SLOTS.size():
		out[Game.SLOTS[i].id] = int(c.p[i])
	return out


# ------------------------------------------------------------- INTERNET
func _net() -> Cloud:
	if cloud == null:
		cloud = Cloud.new()
		add_child(cloud)
		cloud.got.connect(_text)
		cloud.gone.connect(_gone)
	return cloud


## 15 second khiladi dhoondo. Na mila, ya 45 match pehle se chal rahe hon: seedha bot.
## Screen par dono surton mein ek hi baat ("OPPONENT FOUND!"); bot ka zikr Terms aur Privacy Policy mein hai
func search() -> void:
	mode = "online"
	computer = false
	inbox.clear()
	_busy += 1
	var me := _busy
	news.emit("SEARCHING FOR AN OPPONENT")
	Net.fast = true
	var got := [""]
	_look_for(got)
	var end := Cloud.now() + SEARCH + 3.0       # net atka hua ho to bhi is se zyada intezar nahi
	while me == _busy and got[0] == "" and Net.online and Cloud.now() < end:
		await get_tree().process_frame
	if me != _busy:
		return
	if got[0] == "found":
		_begin(cloud.rival, cloud.match_seed, cloud.side == "h")
		return
	if got[0] == "old":                      # naye version wale khel rahe hain: is phone ki game purani hai
		Net.fast = false
		failed.emit(OLD)
		return
	if got[0] == "":
		cloud.give_up()
	# koi khiladi nahi mila. Bot sirf tab jab net waqai chal raha ho
	var ok: bool = Net.steady() and await Net.check_now(8.0)
	if me != _busy:
		return
	if ok:
		_versus_computer()
	else:
		Net.fast = false
		failed.emit(OFFLINE)


func _look_for(got: Array) -> void:
	got[0] = await _net().find(card(), SEARCH, not old_ok)


func _versus_computer() -> void:
	computer = true
	var skin := (Game.selected + randi_range(1, Game.TIGER - 1)) % Game.TIGER       # aam tank
	if randf() < 0.14:                          # kabhi kabhi bara tank
		skin = [Game.TIGER, Game.STORM].pick_random()
	var p := []
	for s: Dictionary in Game.SLOTS:
		p.append(clampi(Game.part_on(Game.selected, s.id) + randi_range(-1, 1), 0, Game.MAX_TIER))
	_begin({"v": VERSION, "n": "%s %d" % [Game.BOTS.pick_random(), randi_range(10, 99)], "k": skin, "p": p, "r": maxi(Game.rank() + randi_range(-1, 1), 0)}, randi() & 0x3fffffff, true)


# ------------------------------------------------------------- BLUETOOTH
func radio() -> Blue:
	if blue == null:
		blue = Blue.new()
		add_child(blue)
		blue.got.connect(_text)
		blue.gone.connect(_gone)
		blue.linked.connect(_blue_linked)
	return blue


func blue_host() -> bool:
	return await _blue(true)


func blue_join() -> bool:
	return await _blue(false)


func _blue(as_host: bool) -> bool:
	mode = "blue"
	computer = false
	_busy += 1
	var me := _busy
	host = as_host
	inbox.clear()
	if not await radio().ready_up() or me != _busy:
		return false
	return blue.host(card()) if as_host else blue.join(card())


## Jur gaye: dono apna poora card bhejte hain, HOST match ka number bhi
func _blue_linked(_as_host: bool) -> void:
	var me := _busy
	match_seed = randi() & 0x3fffffff
	var hi := card()
	hi.t = "hi"
	hi.s = match_seed
	blue.send(JSON.stringify(hi))
	var end := Cloud.now() + 12.0
	while me == _busy and Cloud.now() < end:
		var m := take(["hi"])
		if not m.is_empty():
			var v := int(m.get("v", 0))
			if v != VERSION:
				blue.send(JSON.stringify(hi))     # doosra phone bhi hamara version dekh le
				await get_tree().create_timer(1.0, true, false, true).timeout
				if me != _busy:
					return
				blue.stop()
				failed.emit(OLD if v > VERSION else "The other phone has an old version. Please update the game on that phone")
				return
			_begin(m, match_seed if host else int(m.get("s", 0)), host)
			return
		await get_tree().process_frame
	if me == _busy:
		blue.stop()
		failed.emit("Could not connect. Keep both phones close and try again")


# ------------------------------------------------------------- MATCH
func _begin(who: Dictionary, s: int, as_host: bool) -> void:
	rival = clean(who)
	match_seed = s
	host = as_host
	on = true
	if mode != "blue":
		inbox = inbox.filter(func(m: Dictionary) -> bool: return m.t != "hi")
	found.emit()


## Pehli bari kis ki
func i_start() -> bool:
	return (match_seed % 2 == 0) == host


func send(m: Dictionary) -> void:
	if not on or computer:
		return
	var text := JSON.stringify(m)
	if mode == "blue":
		blue.send(text)
	else:
		cloud.send(text)


## Hamare saare paigham doosre tak pohanch gaye
func delivered() -> bool:
	return computer or mode == "blue" or cloud.sending == 0


## Pichla paigham pohanch chuka hai (chalne ki khabar tabhi bhejo, warna slow net par jama hoti jati hain)
func line_free() -> bool:
	return mode == "blue" or cloud == null or cloud.sending == 0


func _text(text: String) -> void:
	var m: Variant = JSON.parse_string(text)
	if m is Dictionary and m.get("t") is String and inbox.size() < 400:
		inbox.append(m)


## Is qism ka pehla paigham nikalna
func take(kinds: Array) -> Dictionary:
	for i in inbox.size():
		if kinds.has(inbox[i].t):
			return inbox.pop_at(i)
	return {}


func has(kinds: Array) -> bool:
	return inbox.any(func(m: Dictionary) -> bool: return kinds.has(m.t))


func _gone(why: String) -> void:
	if on:
		lost.emit("net" if why == "net" else "left")


## Match khatam. Aakhri paigham pohanchne ke liye 7 second, phir kamra khaali
func finish() -> void:
	if not on:
		return
	on = false
	Net.fast = false
	inbox.clear()
	_busy += 1
	if computer:
		return
	var me := _busy
	await get_tree().create_timer(7.0, true, false, true).timeout
	if me != _busy:
		return
	if mode == "blue":
		blue.stop()
	else:
		cloud.cancel()


## Cancel ka button
func stop() -> void:
	_busy += 1
	on = false
	Net.fast = false
	inbox.clear()
	if blue:
		blue.stop()
	if cloud and cloud.slot != "":
		cloud.cancel()
	elif cloud:
		cloud.give_up()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away = Cloud.now()
		_away_date = Time.get_unix_time_from_system()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _away > 0.0:
		# phone so jaye to andar ki ghari ruk jati hai, is liye tareekh wali ghari bhi dekho
		var gone_for := maxf(Cloud.now() - _away, clampf(Time.get_unix_time_from_system() - _away_date, 0.0, 86400.0))
		if cloud:
			cloud.woke(gone_for)
		_away = 0.0
		came_back.emit(gone_for)
