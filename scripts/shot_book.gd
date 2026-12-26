class_name ShotBook
extends RefCounted
## 1 VS 1: ek shot ki kitaab. Jis ne fire kiya us ka phone LIKHTA hai ke har rocket ke sath kya hua,
## doosra phone wohi PARHTA hai aur bilkul wohi dikhata hai. Is liye dono screen par nateeja hamesha ek.
##
## Ek waqia:  [rocket, qism, uski umar, x, y, a, b, [nuqsaan ...]]
##   qism  "g" chhu kar mura (a,b = naya rukh)   "s" cluster khula (a,b = raftaar)   "l" gira (a = kis ko laga: 0 zameen, 1 fire karne wala, 2 saamne wala)   "x" maidan se bahar
##   nuqsaan  [kis ko, asli HP, zone, [likhai ke number], [hisson ki halat]]

const ZONES := ["", "turret", "barrel", "engine", "hull", "track"]
var reading := false
var closed := false                      # parhne wala: poori kitaab aa chuki
var events: Array = []
var sent := 0                            # likhne wala: itne waqiat bhej diye
var now: Array = []                      # jo waqia abhi ho raha hai
var state: Dictionary = {}               # shot ke baad dono tank ki halat
var start := []                          # pehla rocket kahan se aur kis raftaar se nikla
var _count := 0


func next_id() -> int:
	_count += 1
	return _count - 1


func note(id: int, kind: String, life: float, p: Vector2, a := 0.0, b := 0.0) -> void:
	now = [id, kind, snappedf(life, 0.001), snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(a, 0.001), snappedf(b, 0.001), []]
	events.append(now)


func hurt(who: int, real: float, zone: String, shouts: Array, wear: Array) -> void:
	if not now.is_empty():
		now[7].append([who, snappedf(real, 0.01), maxi(ZONES.find(zone), 0), shouts, wear])


func fresh() -> Array:
	var out := events.slice(sent)
	sent = events.size()
	return out


## Us rocket ka agla waqia (n = kitne ho chuke). Khaali = abhi khabar nahi aayi
func event(id: int, n: int) -> Array:
	for e: Array in events:
		if e[0] == id:
			if n == 0:
				return e
			n -= 1
	return []


## Doosre phone se aaye waqiat: us ka daayan hamara baayan hai
func add(list: Variant) -> void:
	if not list is Array:
		return
	for e: Variant in list:
		if e is Array and e.size() == 8 and e[7] is Array and events.size() < 200:
			var k := str(e[1])
			var a := float(e[5])
			events.append([int(e[0]), k, float(e[2]), DuelBattle.W - float(e[3]), clampf(float(e[4]), -4000.0, 2000.0), -a if k in ["g", "s"] else a, float(e[6]), e[7]])
