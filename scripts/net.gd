extends CanvasLayer
## INTERNET (autoload): game sirf online chalti hai.
## Har thori der baad chhoti si jaanch hoti hai. Net na ho to poori game ruk jati hai aur
## "NO INTERNET CONNECTION" aata hai. Net wapas aate hi wahin se khud chal parti hai.

signal back_online

## Pehla Google ka khaali page, doosra hamari apni website (dono https, isliye hotel/cafe ka login page dhoka nahi de sakta)
const PLACES := [["https://connectivitycheck.gstatic.com/generate_204", 204], ["https://syedhunainshah233.github.io/tank-storm/online.txt", 200]]
const EVERY := 12.0                  # itne second baad dobara jaanch
const EVERY_OFFLINE := 2.5

var online := true
var blocked := false                 # "no internet" screen khuli hai
var skip := false                    # sirf developer ke test
var _http: HTTPRequest
var _busy := false
var _misses := 0
var _next := 0.0
var _was_paused := false
var _box: ColorRect
var _note: Label
var _pic: Control
var _places: Array = PLACES
var _started := false
var _clock := 0.0                    # asli waqt - game ka apna timer


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build():
		skip = OS.has_environment("SKIP_NET")
		if OS.has_environment("NET_URL"):
			_places = [[OS.get_environment("NET_URL"), 200]]
	_http = HTTPRequest.new()
	_http.timeout = 6.0
	_http.max_redirects = 0
	_http.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_http)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Game khulte waqt: net hone tak yahin ruko
func need() -> void:
	_started = true
	if skip:
		return
	await _check()
	if not online:
		_block()
		await back_online
	_next = _now() + EVERY


func _process(_delta: float) -> void:
	if blocked and not get_tree().paused:   # scene badal gaya ho to bhi game ruki rahe
		get_tree().paused = true
		_was_paused = false
	if skip or not _started or _busy or _now() < _next or Ads.showing:
		return
	_check()


## Ek jaanch. Chalti game mein do dafa lagataar nakaam ho tab hi "offline" maana jata hai
func _check() -> void:
	if _busy:
		return
	_busy = true
	var ok := false
	for p: Array in _places:
		if _http.request(p[0], ["Cache-Control: no-cache"]) == OK:
			var r: Array = await _http.request_completed
			ok = r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == p[1]
			if ok:
				_read_clock(r[2])
		if ok:
			break
	_busy = false
	if ok:
		_misses = 0
		online = true
		_next = _now() + EVERY
		if blocked:
			_unblock()
		return
	_misses += 1
	_next = _now() + (EVERY_OFFLINE if blocked else 1.0)
	if _misses >= 2 or Loader.booting:
		online = false
		if not blocked and not Loader.booting and not Ads.showing:
			_block()
	if blocked and _note:
		_note.text = "Still offline. Turn on Wi-Fi or mobile data"


## Server ke jawab mein asli waqt hota hai:  Date: Thu, 24 Dec 2026 13:05:09 GMT
func _read_clock(headers: PackedStringArray) -> void:
	for h in headers:
		if h.to_lower().begins_with("date:"):
			var w := h.substr(5).strip_edges().split(" ", false)
			if w.size() < 5:
				return
			var month := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(w[2]) + 1
			if month > 0 and int(w[3]) >= 2026:
				var unix := Time.get_unix_time_from_datetime_string("%s-%02d-%02dT%s" % [w[3], month, int(w[1]), w[4]])
				_clock = float(unix) - _now()
			return


## Aaj ki tareekh. Internet ka waqt na mila ho to phone ka
func today() -> String:
	var bias := clampi(int(Time.get_time_zone_from_system().bias), -720, 840) * 60
	if _clock <= 0.0:
		return Time.get_date_string_from_system()
	return Time.get_date_string_from_unix_time(int(_clock + _now()) + bias)


func _block() -> void:
	blocked = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	AudioServer.set_bus_mute(0, true)
	Ads.banner_hide(true)
	_box = ColorRect.new()
	_box.color = Color(0.03, 0.04, 0.05, 0.88)
	add_child(_box)
	UI.full(_box)
	var p := UI.frame()
	UI.place(_box, p, Vector2(-310, -200), Vector2(620, 400), 0.5, 0.5)
	_pic = Control.new()
	_pic.position = Vector2(310, 112)
	_pic.draw.connect(_draw_wifi)
	p.add_child(_pic)
	var t := UI.center(UI.label("NO INTERNET CONNECTION", 42, UI.YELLOW))
	p.add_child(t)
	t.position = Vector2(0, 160)
	t.size = Vector2(620, 54)
	_note = UI.center(UI.label("Tank Storm needs internet to play", 24, UI.CREAM, false))
	p.add_child(_note)
	_note.position = Vector2(0, 216)
	_note.size = Vector2(620, 36)
	var b := UI.button("RETRY", 34, "orange", func() -> void:
		_note.text = "Checking..."
		_next = 0.0)
	p.add_child(b)
	b.position = Vector2(160, 276)
	b.size = Vector2(300, 92)


func _unblock() -> void:
	blocked = false
	if is_instance_valid(_box):
		_box.queue_free()
	_note = null
	get_tree().paused = _was_paused
	AudioServer.set_bus_mute(0, false)
	Ads.banner_hide(false)
	Ads.reload()
	back_online.emit()


func _draw_wifi() -> void:
	var c := Color("8b979d")
	for i in 3:
		_pic.draw_arc(Vector2.ZERO, 26.0 + i * 24.0, -PI * 0.75, -PI * 0.25, 24, c, 11.0, true)
	_pic.draw_circle(Vector2(0, -2), 9.0, c)
	_pic.draw_line(Vector2(-48, -80), Vector2(50, 12), Color("14181a"), 20.0, true)
	_pic.draw_line(Vector2(-48, -80), Vector2(50, 12), Color("ff5a3c"), 10.0, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:      # phone par wapas aaye: foran jaanch
		_next = 0.0
