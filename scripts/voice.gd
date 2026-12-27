extends Node
## VOICE (autoload): commander, soldiers aur dushman ki awazein.   Voice.say("hit")
## Ek waqt mein ek hi banda bolta hai. Har line ki kai qismein, baar baar wahi nahi chalti.

const DIR := "res://assets/voice/"
const LINES := {"move": 3, "fire": 4, "hit": 3, "miss": 3, "kill": 3, "kill_heli": 3, "heli_down": 2, "kill_base": 2, "kill_men": 2, "hurt": 3, "low": 2, "clear": 2, "win": 2, "lose": 2, "hurry": 2, "air": 2, "frozen": 1, "base": 2, "man": 3, "mount": 2, "drop": 2, "cover": 3, "ally": 2, "backup": 3, "drop_enemy": 2, "sniper": 2, "tiger": 3, "storm": 3, "tiger_own": 2, "storm_own": 2, "bounce": 2}
var _p: AudioStreamPlayer
var _last := {}
var _quiet := 0.0
var _next := ""


func _ready() -> void:
	_p = AudioStreamPlayer.new()
	_p.bus = "SFX"
	_p.volume_db = 1.0
	add_child(_p)


func _process(delta: float) -> void:
	_quiet -= delta


## must = zaroori baat: chalti hui awaz rok kar bolta hai. chance = har dafa nahi bolta
func say(what: String, must := false, chance := 1.0) -> void:
	if not Game.settings.voice or not LINES.has(what):
		return
	if not must and (_p.playing or _quiet > 0.0 or randf() > chance):
		return
	var n: int = LINES[what]
	var k := randi_range(1, n)
	if n > 1 and k == _last.get(what, 0):
		k = k % n + 1
	_last[what] = k
	_p.stream = load(DIR + "%s_%d.ogg" % [what, k])
	_p.play()
	_quiet = 0.5 + _p.stream.get_length()


func say_later(what: String, seconds: float) -> void:
	_next = what
	await get_tree().create_timer(seconds, false).timeout
	if _next == what:
		_next = ""
		say(what)


func hush() -> void:
	_next = ""
	_p.stop()
