class_name Blue
extends Node
## BLUETOOTH 1 VS 1: do phone seedhe jurte hain, bina internet, bina pairing.
## Neeche "BLE Link" addon hai (MIT licence, addons/ble_link). PC par test ke liye wohi addon do windows ko jorta hai.

signal seen(id: String, card: Dictionary)      # qareeb ka phone jo HOST hai
signal linked(host: bool)
signal got(text: String)
signal gone(why: String)
signal trouble(text: String)                   # khiladi ko dikhane wali baat (English)

const SERVICE := "7c1f0b52-6d0e-4d0f-9a55-3e6b8d5a2c41"
const WHY := {"unsupported": "This phone does not support Bluetooth battles", "permission_denied": "Allow \"Nearby devices\" to play over Bluetooth",
	"permission_needed": "Allow \"Nearby devices\" to play over Bluetooth", "bluetooth_off": "Turn on Bluetooth to play", "location_off": "Turn on Location. Older phones need it to find Bluetooth",
	"advertise_unsupported": "This phone cannot HOST. Press JOIN here and HOST on the other phone", "busy": "Bluetooth is busy, try again"}
var link: BleLink
var status := ""
var _on := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _make() -> void:
	if link:
		return
	link = BleLink.new()
	link.service_uuid = SERVICE
	link.desktop_emulation = OS.is_debug_build() or not Game.mobile
	add_child(link)
	link.peer_found.connect(func(id: String, info: PackedByteArray, _r: int) -> void:
		var c := read_card(info)
		if not c.is_empty():
			seen.emit(id, c))
	link.connected.connect(func(host: bool, _i: PackedByteArray) -> void: linked.emit(host))
	link.message_received.connect(func(d: PackedByteArray) -> void: got.emit(d.get_string_from_utf8()))
	link.disconnected.connect(func(why: String) -> void:
		if _on:
			_on = false
			gone.emit("left" if why == "peer_left" else "net"))
	link.failed.connect(func(why: String) -> void:
		if _on and link.state == BleLink.State.IDLE or WHY.has(why):
			trouble.emit(WHY.get(why, "Could not connect. Keep both phones close and try again")))


## Ijazat aur Bluetooth on karwana. true = tayyar
func ready_up() -> bool:
	_make()
	var s := link.get_status()
	if s != "ready" and s != "unsupported":
		link.prepare()
		s = await link.status_changed
	status = s
	if s != "ready":
		trouble.emit(WHY.get(s, "Bluetooth is not ready"))
		return false
	return true


func host(card: Dictionary) -> bool:
	link.stop()
	_on = link.start(BleLink.Mode.HOST, write_card(card))
	return _on


func join(card: Dictionary) -> bool:
	link.stop()
	_on = link.start(BleLink.Mode.JOIN, write_card(card))
	return _on


func pick(id: String) -> void:
	link.connect_to(id)


func send(text: String) -> void:
	if link and link.is_linked():
		link.send(text.to_utf8_buffer())


## Phone ki settings kholna jab ijazat na mili ho
func settings() -> void:
	if link:
		link.open_settings({"location_off": "location", "bluetooth_off": "bluetooth"}.get(status, "app"))


func stop() -> void:
	_on = false
	if link:
		link.stop()


## Naam 22 byte mein: [version, tank, rank, naam...]. 10 se aage ke tank rank wale byte ke khaali hisse mein,
## warna purane version wala phone (jo unhein nahi jaanta) is phone ko dekhta hi nahi aur update ka paigham nahi aata
static func write_card(c: Dictionary) -> PackedByteArray:
	var b := PackedByteArray([1, mini(int(c.k), 10), (int(c.r) & 31) | (maxi(int(c.k) - 10, 0) << 5)])
	b.append_array(String(c.n).to_ascii_buffer().slice(0, 19))
	return b


static func read_card(b: PackedByteArray) -> Dictionary:
	if b.size() < 4 or b[0] != 1:
		return {}
	return {"k": mini(b[1] + (b[2] >> 5), Game.TANKS.size() - 1), "r": b[2] & 31, "n": b.slice(3).get_string_from_ascii()}
