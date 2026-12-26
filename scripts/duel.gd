extends Node
## 1 VS 1 (autoload): khiladi dhoondna, dono phone ke beech baat, aur match ki maloomat.
## Raasta do qism ka hai: Cloud (internet) ya Blue (Bluetooth). Jang (duel_battle.gd) ko farq nahi parta.
##
## PAIGHAM (JSON):  rd jang khul gayi | mv chalna aur nishana | rp repair | fr fire | lg rocket ka anjaam | ps waqt nikal gaya | by chala gaya

signal news(text: String)                # "SEARCHING..." jaisi baat
signal found                             # match pakka
signal failed(text: String)              # nahi ho saka, wajah
signal lost(why: String)                 # match ke beech raabta toota: "left" / "net"

const VERSION := 1
const SEARCH := 15.0                     # itne second khiladi dhoondna, phir computer
const WIN_ONLINE := 6000
const LOSE_ONLINE := 1500
const WIN_BLUE := 2000
const LOSE_BLUE := 800
const BLUE_PAID := 5                     # Bluetooth ke itne match roz inaam dete hain

var mode := ""                           # "online", "code", "blue"
var computer := false                    # samne computer hai
var rival := {}                          # {n naam, k tank, p parts, r rank}
var match_seed := 0
var host := true                         # guest ko poora maidan ulta dikhta hai (dono apne aap ko baayein dekhte hain)
var on := false                          # match chal raha hai
var inbox: Array[Dictionary] = []
var cloud: Cloud
var blue: Blue
var _away := 0.0
var _busy := 0
var _waiting := false                    # code bana kar dost ka intezar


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


## 15 second khiladi dhoondo. Na mila, ya 45 match pehle se chal rahe hon: computer
func search() -> void:
	mode = "online"
	computer = false
	inbox.clear()
	_busy += 1
	var me := _busy
	news.emit("SEARCHING FOR A PLAYER")
	var r := await _net().find(card(), SEARCH)
	if me != _busy:
		return
	match r:
		"found":
			_begin(cloud.rival, cloud.match_seed, cloud.side == "h")
		"stop":
			pass
		"net":
			if await Net.check_now():         # net to hai, server tak nahi pohanche
				_versus_computer("NO PLAYER FREE RIGHT NOW")
			else:
				failed.emit("Online battle needs internet. Turn on Wi-Fi or mobile data")
		"full":
			_versus_computer("ALL ONLINE BATTLES ARE FULL")
		_:
			_versus_computer("NO PLAYER FREE RIGHT NOW")


func _versus_computer(why: String) -> void:
	var me := _busy
	news.emit(why + "\nA BOT FIGHTS YOU")
	await get_tree().create_timer(1.6, true, false, true).timeout
	if me != _busy:
		return
	computer = true
	var skin := (Game.selected + randi_range(1, Game.TANKS.size() - 2)) % (Game.TANKS.size() - 1)
	var p := []
	for s: Dictionary in Game.SLOTS:
		p.append(clampi(Game.part_on(Game.selected, s.id) + randi_range(-1, 1), 0, Game.MAX_TIER))
	_begin({"v": VERSION, "n": "%s %d" % [Game.BOTS.pick_random(), randi_range(10, 99)], "k": skin, "p": p, "r": maxi(Game.rank() + randi_range(-1, 1), 0)}, randi() & 0x3fffffff, true)


## Dost ke liye code. Wapas khaali = nahi bana
func make_code() -> String:
	mode = "code"
	computer = false
	inbox.clear()
	_busy += 1
	var me := _busy
	news.emit("MAKING A CODE")
	var code := await _net().open_code(card())
	if me != _busy:
		return ""
	if code == "":
		failed.emit("All online battles are full, try again in a minute" if cloud.full else "Online battle needs internet. Turn on Wi-Fi or mobile data")
		return ""
	_wait_friend(me)
	return code


func _wait_friend(me: int) -> void:
	var came := [{}]
	var f := func(i: Dictionary) -> void: came[0] = i
	cloud.joined.connect(f)
	var end := Cloud.now() + 240.0
	_waiting = true
	while me == _busy and came[0].is_empty() and Cloud.now() < end:
		await get_tree().process_frame
	cloud.joined.disconnect(f)
	_waiting = false
	if me != _busy:
		return
	if came[0].is_empty():
		cloud.cancel()
		failed.emit("Your friend did not join. Make a new code")
		return
	cloud._met = true
	_begin(came[0], cloud.match_seed, true)


func use_code(code: String) -> void:
	mode = "code"
	computer = false
	inbox.clear()
	_busy += 1
	var me := _busy
	news.emit("JOINING YOUR FRIEND")
	var r := await _net().join_code(code, card())
	if me != _busy:
		return
	if r == "found":
		_begin(cloud.rival, cloud.match_seed, false)
	elif r == "none":
		failed.emit("No battle with this code. Check it and try again")
	elif r == "net":
		failed.emit("Online battle needs internet. Turn on Wi-Fi or mobile data")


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
			if int(m.get("v", 0)) != VERSION:
				blue.stop()
				failed.emit("Both phones need the same version of the game")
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
	elif _waiting:
		_waiting = false
		_busy += 1
		failed.emit("The connection was lost. Make a new code")


## Match khatam. Aakhri paigham pohanchne ke liye 7 second, phir kamra khaali
func finish() -> void:
	if not on:
		return
	on = false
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
	inbox.clear()
	if blue:
		blue.stop()
	if cloud and cloud.slot != "":
		cloud.cancel()
	elif cloud:
		cloud._run += 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away = Cloud.now()
	elif what == NOTIFICATION_APPLICATION_RESUMED and _away > 0.0:
		if cloud:
			cloud.woke(Cloud.now() - _away)
		_away = 0.0
