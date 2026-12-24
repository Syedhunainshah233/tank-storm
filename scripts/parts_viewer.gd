extends Node
## Yeh purana parts viewer ab GARAGE ke andar hai ("exploded view" button). Yeh file sirf wahan bhej deti hai.

func _ready() -> void:
	Loader.go.call_deferred("garage")
