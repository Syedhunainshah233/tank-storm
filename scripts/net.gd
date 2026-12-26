extends Node
## INTERNET (autoload). Missions aur Bluetooth bina net ke chalte hain. Net chahiye: online 1 vs 1, ads, aur roz ke tohfe.
## Peeche peeche chhoti si jaanch hoti rehti hai. Net on hote hi ads foran tayyar hote hain.

signal back_online
signal changed

## Pehla Google ka khaali page, doosra hamari apni website (dono https, isliye hotel/cafe ka login page dhoka nahi de sakta)
const PLACES := [["https://connectivitycheck.gstatic.com/generate_204", 204], ["https://syedhunainshah233.github.io/tank-storm/online.txt", 200]]
const EVERY := 12.0                  # itne second baad dobara jaanch
const EVERY_OFFLINE := 5.0
const EVERY_FAST := 3.0                # online 1 VS 1 ke dauran: net jaye to 4-5 second mein pata chale

var online := false
var skip := false                    # sirf developer ke test
var _http: HTTPRequest
var fast := false                    # online 1 VS 1 chal raha hai ya khiladi dhoondha ja raha hai
var _busy := false
var _sees_ip := false                # net chalte waqt phone ka apna pata nazar aata hai (har phone par nahi)
var _ok := false                     # sab se aakhri jaanch ka nateeja
var _misses := 0
var _miss_at := 0.0                  # nakaam jaanchein kab se ho rahi hain
var _next := 0.0
var _places: Array = PLACES
var _started := false
var _clock := 0.0                    # asli waqt - game ka apna timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build():
		skip = OS.has_environment("SKIP_NET")
		online = skip
		if OS.has_environment("NET_URL"):
			_places = [[OS.get_environment("NET_URL"), 200]]
	_http = HTTPRequest.new()
	_http.timeout = 5.0
	_http.max_redirects = 0
	_http.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_http)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Game khulte hi pehli jaanch (loading ke sath sath)
func begin() -> void:
	_started = true
	if not skip:
		_check()


## Abhi, isi waqt net hai? Hamesha nayi jaanch: purani khabar par bharosa nahi. Ek dafa nakaam ho to foran doosri
## patience = zyada se zyada itne second. Itni der mein jawab na aaye to "nahi"
func check_now(patience := 12.0) -> bool:
	if skip:
		return online
	_started = true
	var end := _now() + patience
	while _busy and _now() < end:
		await get_tree().process_frame
	for i in 2:
		if not _busy:
			_check()
		while _busy and _now() < end:
			await get_tree().process_frame
		if _busy:
			return false
		if _ok:
			return true
	return false


## Phone ke paas net ka koi pata (IP) hi nahi: Wi-Fi aur data dono band. Is par tabhi bharosa jab net chalte waqt pata nazar aa chuka ho
func _no_address() -> bool:
	var all := IP.get_local_addresses()
	for a in all:
		if not (a.begins_with("127.") or a.begins_with("169.254.") or a.to_lower().begins_with("fe80") or a in ["::1", "0:0:0:0:0:0:0:1", "0.0.0.0", "::"]):
			return false
	return not all.is_empty()


## Net on hai aur aakhri jaanch bhi kamyab thi
func steady() -> bool:
	return skip and online or online and _misses == 0


## Kisi aur jagah net ka masla nazar aaya: agli jaanch abhi
func hurry() -> void:
	_next = 0.0


## Pehli jaanch poori hone ka intezar (zyada se zyada itne second)
func settle(patience: float) -> void:
	var end := _now() + patience
	while _busy and _now() < end:
		await get_tree().process_frame


func _process(_delta: float) -> void:
	if skip or not _started or _busy or _now() < _next or Ads.showing:
		return
	_check()


## Ek jaanch. Net on ho to do dafa lagataar nakaam hone par hi "offline" maana jata hai
func _check() -> void:
	_busy = true
	var ok := false
	var dead := _sees_ip and _no_address()      # Wi-Fi aur data dono band: poochne ki zaroorat nahi, foran pata chal gaya
	for p: Array in ([] if dead else _places):
		if _http.request(p[0], ["Cache-Control: no-cache"]) == OK:
			var r: Array = await _http.request_completed
			ok = r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == p[1]
			if ok:
				for h: String in r[2]:
					if h.to_lower().begins_with("date:"):
						_clock = maxf(read_date(h.substr(5)) - _now(), 0.0)
		if ok:
			break
	if ok and not _sees_ip:
		_sees_ip = not _no_address()
	_ok = ok
	if not ok and _misses == 0:
		_miss_at = _now()
	_misses = 0 if ok else _misses + 1
	# online 1 VS 1 mein 2.5 second lagataar net na ho tab "offline": Wi-Fi se mobile data par jaate waqt ka jhatka haar na bane
	var gone := _misses >= 2 and (not fast or _now() - _miss_at >= 2.5)
	if ok:
		_next = _now() + (EVERY_FAST if fast else EVERY)
	elif online and not gone:
		_next = _now() + 1.0
	else:
		_next = _now() + (2.0 if fast else EVERY_OFFLINE)
	if ok and not online:
		online = true
		_busy = false
		changed.emit()
		back_online.emit()
	elif gone and online:
		online = false
		_busy = false
		changed.emit()
	_busy = false


## Server ka waqt:  Thu, 24 Dec 2026 13:05:09 GMT  ->  unix second. Samajh na aaye to 0
static func read_date(text: String) -> float:
	var w := text.strip_edges().split(" ", false)
	if w.size() < 5:
		return 0.0
	var month := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(w[2]) + 1
	if month < 1 or int(w[3]) < 2026:
		return 0.0
	return float(Time.get_unix_time_from_datetime_string("%s-%02d-%02dT%s" % [w[3], month, int(w[1]), w[4]]))


## Asli tareekh maloom hai? Bina net ke phone ki tareekh par tohfa nahi milta (warna tareekh aage kar ke roz tohfa)
func knows_date() -> bool:
	return skip or _clock > 0.0


## Aaj ki tareekh. Internet ka waqt na mila ho to phone ka
func today() -> String:
	var bias := clampi(int(Time.get_time_zone_from_system().bias), -720, 840) * 60
	if _clock <= 0.0:
		return Time.get_date_string_from_system()
	return Time.get_date_string_from_unix_time(int(_clock + _now()) + bias)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:      # phone par wapas aaye: foran jaanch
		_next = 0.0
