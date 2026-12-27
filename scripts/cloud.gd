class_name Cloud
extends Node
## ONLINE 1 VS 1 ka server: Google Firebase Realtime Database (sirf https, koi SDK nahi).
##
##   slots/s00 .. s44   45 kamre = ek waqt mein 45 match (rules is se zyada hone hi nahi dete)
##       h host, i us ka tank aur naam, c "r1" (game ka version), m match ka seed, t aakhri salam, g mehman
##   rooms/s07          us match ki baatein:  h/k0000.. host ke paigham, g/k0000.. mehman ke, p = kaun abhi mojood hai
##
## Khiladi ka koi naam, email ya account nahi: Firebase bina naam ki ID deta hai jo 30 din baad khud mit jati hai.

signal joined(info: Dictionary)          # mehman aa gaya
signal got(text: String)                 # doosre phone ka paigham (tarteeb se, ek dafa)
signal gone(why: String)                 # "left" doosra chala gaya, "net" hamara net gaya, "closed" kamra band

const DB := "https://tank-storm-default-rtdb.asia-southeast1.firebasedatabase.app"
const AUTH := "https://identitytoolkit.googleapis.com/v1/accounts:signUp"
const RENEW := "https://securetoken.googleapis.com/v1/token"
## Yeh Firebase ka khula pata hai, raaz nahi (hifazat database ke rules karte hain)
const KEY := "AIza" + "SyDFr5knBkqlAc2JpRtiGpAjajFAAdRDtzg"
const SLOTS := 45
const RULES := "r2"                      # is version ke khiladi sirf isi version walon se milte hain
const SALAM := 8.0                       # itne second baad "main yahan hun"
const PATIENCE := 26.0                   # itni der khamoshi = chala gaya
const PASS_FILE := "user://storm.net"

var uid := ""
var slot := ""
var side := ""                           # "h" ya "g"
var full := false                        # 45 match pehle se chal rahe hain
var _db := DB
var _auth := AUTH
var _renew := RENEW
var _token := ""
var _token_end := 0.0
var _line: HTTPClient = null             # likhne wali line (khuli rehti hai, is liye tez)
var _line_host := ""
var _busy := false
var _room := {}
var _out := 0                            # agla paigham number (hamara)
var _in := 0                             # agla paigham number (us ka)
var _open := false
var _live := false                       # sunne wali line juri hui hai
var _run := 0                            # purani coroutine pehchanne ke liye
var _ear := 0                            # sunne wali line ka number
var _salam := 0.0
var _heard := 0.0                        # doosre ki aakhri khabar
var _echo := 0.0                         # hamare apne salam ki wapsi = hamara net theek hai
var _met := false
var _p := {}
var _server := 0.0                       # server ka waqt - hamara
var _cut := 0                            # barhte hi atki hui request foran chhoot jati hai
var sending := 0                         # itne paigham abhi raaste mein hain


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build() and OS.has_environment("CLOUD_DB"):      # sirf developer ke test
		_db = OS.get_environment("CLOUD_DB")
		_auth = _db + "/_signup"
		_renew = _db + "/_renew"


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ------------------------------------------------------------- PEHCHAN (bina naam)
func sign_in() -> bool:
	if _token != "" and now() < _token_end - 1500.0:
		return true
	var old := ConfigFile.new()
	if FileAccess.file_exists(PASS_FILE) and old.load_encrypted_pass(PASS_FILE, Game._key()) == OK:
		var r: Array = await _post(_renew + "?key=" + KEY, "grant_type=refresh_token&refresh_token=" + String(old.get_value("net", "r", "")).uri_encode(), "application/x-www-form-urlencoded")
		if r[0] == 200 and r[1] is Dictionary and r[1].has("id_token"):
			return _keep(str(r[1].id_token), str(r[1].user_id), str(r[1].refresh_token), float(r[1].expires_in))
		if r[0] == 0:                     # net hi nahi
			return false
	var n: Array = await _post(_auth + "?key=" + KEY, '{"returnSecureToken":true}', "application/json")
	if n[0] == 200 and n[1] is Dictionary and n[1].has("idToken"):
		return _keep(str(n[1].idToken), str(n[1].localId), str(n[1].refreshToken), float(n[1].expiresIn))
	return false


func _keep(token: String, id: String, refresh: String, seconds: float) -> bool:
	_token = token
	uid = id
	_token_end = now() + seconds
	var f := ConfigFile.new()
	f.set_value("net", "r", refresh)
	f.save_encrypted_pass(PASS_FILE, Game._key())
	return true


func _post(url: String, body: String, kind: String) -> Array:
	var h := HTTPRequest.new()
	h.timeout = 9.0
	add_child(h)
	var out := [0, null]
	if h.request(url, ["Content-Type: " + kind], HTTPClient.METHOD_POST, body) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS:
			out = [r[1], JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())]
	h.queue_free()
	return out


# ------------------------------------------------------------- DATABASE SE BAAT (ek khuli line)
## [code, jawab]. code 0 = net ka masla
func ask(method: int, path: String, body: Variant = null, query := "") -> Array:
	while _busy:
		await get_tree().process_frame
	_busy = true
	var text := "" if body == null else JSON.stringify(body)
	var cut := _cut
	var t := now()
	var out := await _talk(method, path, text, query)
	if out[0] == 0 and cut == _cut and now() - t < 2.5:      # purani line khamoshi se band ho chuki thi: ek dafa nayi line par
		_line = null
		out = await _talk(method, path, text, query)
	_busy = false
	if out[0] == 0:
		Net.hurry()                          # shayad net gaya: foran jaanch
	return out


func _talk(method: int, path: String, text: String, query: String) -> Array:
	var until := now() + 8.0
	var cut := _cut
	var u := _split(_db if _line_host == "" else _line_host)
	if _line == null or _line.get_status() != HTTPClient.STATUS_CONNECTED:
		_line = HTTPClient.new()
		if _line.connect_to_host(u[0], u[1], TLSOptions.client() if u[2] else null) != OK:
			return [0, null]
		if not await _until(_line, [HTTPClient.STATUS_CONNECTED], until, cut):
			_line = null
			return [0, null]
	var c := _line
	if c.request(method, "%s.json?auth=%s%s" % [path, _token, query], ["Content-Type: application/json"], text) != OK:
		_line = null
		return [0, null]
	if not await _until(c, [HTTPClient.STATUS_BODY, HTTPClient.STATUS_CONNECTED], until, cut) or not c.has_response():
		_line = null
		return [0, null]
	var code := c.get_response_code()
	var head := c.get_response_headers_as_dictionary()
	var raw := PackedByteArray()
	while c.get_status() == HTTPClient.STATUS_BODY:
		c.poll()
		var bit := c.read_response_body_chunk()
		if bit.is_empty():
			if now() > until or cut != _cut:
				_line = null
				return [0, null]
			await get_tree().process_frame
		raw.append_array(bit)
	for k: String in head:
		if k.to_lower() == "date":
			_server = Net.read_date(str(head[k])) - now()
		elif k.to_lower() == "location" and code in [301, 302, 307, 308]:
			var to := str(head[k])
			_line_host = to.get_slice("//", 0) + "//" + to.get_slice("//", 1).get_slice("/", 0)
			_line = null
			return [0, null]
	return [code, JSON.parse_string(raw.get_string_from_utf8()) if not raw.is_empty() else null]


## "https://a.b:80/x" -> ["a.b", 80, tls]
func _split(url: String) -> Array:
	var tls := url.begins_with("https")
	var h := url.get_slice("//", 1).get_slice("/", 0)
	return [h.get_slice(":", 0), int(h.get_slice(":", 1)) if h.contains(":") else (443 if tls else 80), tls]


func _until(c: HTTPClient, good: Array, end: float, cut := -1) -> bool:
	while true:
		if cut >= 0 and cut != _cut:
			return false
		c.poll()
		var s := c.get_status()
		if good.has(s):
			return true
		if s in [HTTPClient.STATUS_CANT_RESOLVE, HTTPClient.STATUS_CANT_CONNECT, HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_TLS_HANDSHAKE_ERROR, HTTPClient.STATUS_DISCONNECTED] or now() > end:
			return false
		await get_tree().process_frame
	return false


# ------------------------------------------------------------- KHILADI DHOONDNA
## "old" = naye version wale mojood hain, yeh game purani hai.
## "found" = asli khiladi mil gaya, "none" = koi nahi mila, "full" = 45 match pehle se, "net" = server tak nahi pohanche, "stop" = cancel
func find(info: Dictionary, seconds: float, tell_old := false) -> String:
	_reset()
	var me := _run
	if not await sign_in():
		return "net" if me == _run else "stop"
	var end := now() + seconds
	var met := [{}]
	var on_join := func(i: Dictionary) -> void: met[0] = i
	joined.connect(on_join)
	var out := "none"
	var tries := 0
	var looks := 0                       # apni seat par baith kar kitni dafa list dekhi
	while me == _run and now() < end:
		var r := await ask(HTTPClient.METHOD_GET, "/slots")
		if me != _run:
			break
		if r[0] != 200:
			tries += 1
			if tries >= 3:
				out = "net"
				break
			await _nap(0.8)
			continue
		tries = 0
		if not met[0].is_empty():
			break
		var all: Dictionary = r[1] if r[1] is Dictionary else {}
		if tell_old and _newer(all):
			out = "old"
			break
		var host := _pick(_waiting(all, RULES), looks)
		if slot != "":
			looks += 1
		if host != "":
			if slot != "":
				if await _guest_came():
					break
				await drop()
				if me != _run:
					break
			if await _join(host, all[host], info):
				met[0] = JSON.parse_string(str(all[host].i))
				break
			await _nap(randf_range(0.1, 0.9))               # koi aur pehle baith gaya: bheer mein sab ek sath dobara na poochein
			continue
		if slot == "":
			var free := _free(all)
			if free.is_empty():
				full = true
				out = "full"
				break
			if not await _claim(free, RULES, info):
				await _nap(randf_range(0.1, 0.9))
				continue
			looks = 0
		var nap := now() + (randf_range(0.9, 1.5) if looks == 0 else randf_range(2.0, 3.0))
		while me == _run and now() < minf(nap, end) and met[0].is_empty():
			await get_tree().process_frame
		if not met[0].is_empty():
			break
	joined.disconnect(on_join)
	if me != _run:
		return "stop"
	if met[0].is_empty() and slot != "" and side == "h" and await _guest_came():      # aakhri lamhe mein aa gaya
		var t := now() + 4.0
		while met[0].is_empty() and now() < t:
			met[0] = _hello()
			await get_tree().process_frame
	if not met[0].is_empty():
		_met = true
		rival = met[0]
		return "found"
	await drop()
	return out


var rival := {}


func _reset() -> void:
	if slot != "":                       # pichla kamra abhi khaali nahi hua
		drop()
	_run += 1
	slot = ""
	side = ""
	full = false
	rival = {}
	_room = {}
	_p = {}
	_out = 0
	_in = 0
	sending = 0
	_met = false
	_open = false
	_live = false


func _nap(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _server_ms() -> float:
	return (_server + now()) * 1000.0


## Sab khiladi jo kisi ka intezar kar rahe hain (kamra number ki tarteeb se)
func _waiting(all: Dictionary, code: String) -> Array[String]:
	var out: Array[String] = []
	var keys := all.keys()
	keys.sort()
	for k: String in keys:
		var s: Variant = all[k]
		if s is Dictionary and str(s.get("c", "")) == code and not s.has("g") and str(s.get("h", "")) != uid \
				and _server_ms() - float(s.get("t", 0)) < 20000.0 and JSON.parse_string(str(s.get("i", ""))) is Dictionary:
			out.append(k)
	return out


## Kisi kamre mein is se naya version? (agle 40 version tak: ulti seedhi likhi hui cheez par bharosa nahi)
static func _newer(all: Dictionary) -> bool:
	var mine := int(RULES.substr(1))
	for k: String in all:
		var s: Variant = all[k]
		if s is Dictionary:
			var c := str(s.get("c", ""))
			if c.begins_with("r") and c.substr(1).is_valid_int() and int(c.substr(1)) > mine and int(c.substr(1)) <= mine + 40:
				return true
	return false


## Kis ke paas baithna hai ("" = intezar). 1000 log ek sath aayen to sab ek hi seat ke peeche na bhagein:
##   seat nahi mili: intezar walon mein se koi bhi
##   seat mil chuki: jore bante hain (2 wala 1 ke paas, 4 wala 3 ke paas), us ke baad apne se pehle wala koi bhi.
##   Hamesha chhote number ki taraf, is liye do log kabhi ek doosre ki seat par ek sath nahi bhagte
func _pick(hosts: Array[String], looks: int) -> String:
	if slot != "":
		hosts.assign(hosts.filter(func(k: String) -> bool: return k < slot))
		if looks == 0:
			return hosts[-1] if hosts.size() % 2 == 1 else ""
	return "" if hosts.is_empty() else hosts.pick_random()


func _free(all: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for i in SLOTS:
		var k := "s%02d" % i
		var s: Variant = all.get(k)
		if not s is Dictionary or str(s.get("h", "")) == uid or _server_ms() - float(s.get("t", 0)) > 47000.0:
			out.append(k)
	return out


func _claim(free: Array[String], code: String, info: Dictionary) -> bool:
	var k: String = free.pick_random()
	match_seed = randi() & 0x3fffffff
	var r := await ask(HTTPClient.METHOD_PATCH, "/", {"slots/" + k: {"h": uid, "i": JSON.stringify(info), "c": code, "m": match_seed, "t": {".sv": "timestamp"}},
		"rooms/" + k: null}, "&print=silent")
	if r[0] < 200 or r[0] > 299:
		return false
	_enter(k, "h")
	return true


var match_seed := 0


func _join(k: String, s: Dictionary, info: Dictionary) -> bool:
	var r := await ask(HTTPClient.METHOD_PATCH, "/", {"slots/%s/g" % k: {"u": uid, "t": {".sv": "timestamp"}},
		"rooms/%s/g/k0000" % k: JSON.stringify(info), "rooms/%s/p/g" % k: {".sv": "timestamp"}}, "&print=silent")
	if r[0] < 200 or r[0] > 299:
		return false
	match_seed = int(s.get("m", 0))
	_enter(k, "g")
	_out = 1                              # pehla paigham (naam aur tank) ja chuka
	return true


func _guest_came() -> bool:
	if not _hello().is_empty():
		return true
	var r := await ask(HTTPClient.METHOD_GET, "/slots/%s/g" % slot)
	return r[0] == 200 and r[1] is Dictionary


func _hello() -> Dictionary:
	var g: Variant = _room.get("g")
	if side == "h" and g is Dictionary and g.has("k0000"):
		var i: Variant = JSON.parse_string(str(g.k0000))
		if i is Dictionary:
			return i
	return {}


# ------------------------------------------------------------- KAMRE KE ANDAR
func _enter(k: String, as_side: String) -> void:
	slot = k
	side = as_side
	_room = {}
	_p = {}
	_in = 0
	_out = 0
	_open = true
	_heard = now()
	_echo = now()
	_salam = now() + (0.2 if as_side == "h" else SALAM)
	_ear += 1
	_listen(_ear, k)


func other() -> String:
	return "g" if side == "h" else "h"


## Paigham bhejna. Number wali chaabi: net atke to wahi paigham dobara, kabhi do dafa nahi pohanchta
func send(text: String) -> void:
	if not _open:
		return
	var me := _run
	var k := slot
	var path := "/rooms/%s/%s/k%04d" % [slot, side, _out]
	_out += 1
	sending += 1
	for i in 8:
		var r := await ask(HTTPClient.METHOD_PUT, path, text, "&print=silent")
		if me != _run:
			return                         # nayi ginti _reset se shuru ho chuki
		if k != slot or (r[0] >= 200 and r[0] < 300) or r[0] in [401, 403]:      # pohanch gaya, ya kamra band ho chuka
			break
		await _nap(0.5 + i * 0.5)
	if me == _run:
		sending -= 1


func _process(_d: float) -> void:
	if not _open:
		return
	var t := now()
	if t > _salam:
		_salam = t + SALAM
		var beat := {"rooms/%s/p/%s" % [slot, side]: {".sv": "timestamp"}}
		if side == "h":
			beat["slots/%s/t" % slot] = {".sv": "timestamp"}
		ask(HTTPClient.METHOD_PATCH, "/", beat, "&print=silent")
	if _met:
		if t - _echo > PATIENCE:
			_close("net")
		elif t - _heard > PATIENCE and _live:
			_close("left")


## Phone ki screen band thi: utne waqt ko khamoshi na gino, foran salam bhejo
func woke(away: float) -> void:
	if _open and away < PATIENCE - 6.0:
		_heard += away
		_echo += away
		_salam = 0.0


func _close(why: String) -> void:
	if not _open:
		return
	_open = false
	gone.emit(why)


## Kamre ki baatein lagataar sunna (Server-Sent Events). Line toote to khud dobara jurta hai
func _listen(me: int, k: String) -> void:
	var host := _db
	var fails := 0
	while me == _ear and _open and slot == k:
		var u := _split(host)
		var c := HTTPClient.new()
		var ok: bool = c.connect_to_host(u[0], u[1], TLSOptions.client() if u[2] else null) == OK and await _until(c, [HTTPClient.STATUS_CONNECTED], now() + 9.0)
		if ok:
			c.request(HTTPClient.METHOD_GET, "/rooms/%s.json?auth=%s" % [k, _token], ["Accept: text/event-stream", "Cache-Control: no-cache"])
			ok = await _until(c, [HTTPClient.STATUS_BODY, HTTPClient.STATUS_CONNECTED], now() + 9.0) and c.has_response()
		if ok and c.get_response_code() in [301, 302, 307, 308]:
			var to := str(c.get_response_headers_as_dictionary().get("Location", ""))
			host = to.get_slice("//", 0) + "//" + to.get_slice("//", 1).get_slice("/", 0)
			c.close()
			continue
		if ok and c.get_response_code() == 200:
			fails = 0
			_live = true
			var rest := PackedByteArray()
			var last := now()
			while me == _ear and _open and c.get_status() == HTTPClient.STATUS_BODY and now() - last < 45.0:      # har 30 second par server "keep-alive" bhejta hai
				c.poll()
				var bit := c.read_response_body_chunk() if c.get_status() == HTTPClient.STATUS_BODY else PackedByteArray()
				if bit.is_empty():
					await get_tree().process_frame
					continue
				last = now()
				rest.append_array(bit)
				var cut := _last_break(rest)
				if cut > 0:
					var text := rest.slice(0, cut).get_string_from_utf8()
					rest = rest.slice(cut)
					for part in text.split("\n\n", false):
						_event(part)
			_live = false
		c.close()
		if me != _ear or not _open or slot != k:
			return
		fails += 1
		if ok and c.get_response_code() in [401, 403] and fails >= 3:
			_close("closed")
			return
		await _nap(minf(0.4 * fails, 2.0))


func _last_break(b: PackedByteArray) -> int:
	for i in range(b.size() - 1, 0, -1):
		if b[i] == 10 and b[i - 1] == 10:
			return i + 1
	return 0


func _event(part: String) -> void:
	var kind := ""
	var data := ""
	for l in part.split("\n"):
		if l.begins_with("event:"):
			kind = l.substr(6).strip_edges()
		elif l.begins_with("data:"):
			data += l.substr(5).strip_edges()
	if kind == "cancel":
		_close("closed")
		return
	if kind != "put" and kind != "patch":
		return
	var d: Variant = JSON.parse_string(data)
	if not d is Dictionary:
		return
	var path := str(d.get("path", "/")).split("/", false)
	if kind == "put":
		_keep_at(path, d.get("data"))
	elif d.get("data") is Dictionary:
		for k: String in d.data:
			_keep_at(path + PackedStringArray(k.split("/", false)), d.data[k])
	_read()


func _keep_at(path: PackedStringArray, v: Variant) -> void:
	if path.is_empty():
		_room = v if v is Dictionary else {}
		return
	var at := _room
	for i in path.size() - 1:
		if not at.get(path[i]) is Dictionary:
			at[path[i]] = {}
		at = at[path[i]]
	if v == null:
		at.erase(path[-1])
	else:
		at[path[-1]] = v


func _read() -> void:
	var p: Dictionary = _room.p if _room.get("p") is Dictionary else {}
	if p.get(side) != _p.get(side):
		_echo = now()
	if p.get(other()) != _p.get(other()):
		_heard = now()
	_p = p.duplicate()
	var box: Variant = _room.get(other())
	if side == "h" and _in == 0:
		var hi := _hello()
		if hi.is_empty():
			return
		_in = 1
		_heard = now()
		joined.emit(hi)
	while _open and box is Dictionary and box.has("k%04d" % _in):
		_in += 1
		_heard = now()
		got.emit(str(box["k%04d" % (_in - 1)]))


## Match khatam ya cancel: kamra khaali karo taake koi aur khel sake
func drop() -> void:
	var k := slot
	_open = false
	_live = false
	slot = ""
	if k == "":
		return
	await ask(HTTPClient.METHOD_PATCH, "/", {"slots/" + k: null, "rooms/" + k: null}, "&print=silent")


## Dhoondna yahin rok do, chahe koi request atki hui ho
func give_up() -> void:
	_run += 1
	_cut += 1
	_line = null
	if slot != "":
		drop()


func cancel() -> void:
	_run += 1
	await drop()
