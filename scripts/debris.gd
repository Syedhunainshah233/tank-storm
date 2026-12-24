extends Sprite2D
## Toota hua hissa: udta hai, dhalan ke hisab se uchalta hai, phir zameen par para rehta hai.
## roll = pahiya: girne ke baad dhalan par lurhakta hai jab tak ruk na jaye.

const GRAVITY := 640.0
var velocity := Vector2.ZERO
var spin := 0.0
var terrain: Node2D
var life := 14.0
var radius := 8.0
var clang := ""                    # zameen par girne ki awaz
var smoking := false
var roll := false
var _bounces := 0
var _next_puff := 0.0
var _rest := false


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if is_instance_valid(terrain):
		var ground: float = terrain.height_at(position.x) - radius
		if _rest and position.y < ground - 2.0:   # neeche ki zameen gir gayi
			_rest = false
		if _rest:
			position.y = ground
		else:
			_move(delta, ground)
	else:
		velocity.y += GRAVITY * delta
		position += velocity * delta
		rotation += spin * delta
		life = minf(life, 2.0)
	if smoking and life > 9.0:
		_next_puff -= delta
		if _next_puff <= 0.0:
			_next_puff = 0.07 if not _rest else 0.2
			FX.puff(position, Color(0.16, 0.15, 0.14, 0.55), 0.8)
	life -= delta
	modulate.a = clampf(life, 0.0, 1.0)
	if life <= 0.0:
		queue_free()


func _move(delta: float, ground: float) -> void:
	velocity.y += GRAVITY * delta
	position += velocity * delta
	rotation += spin * delta
	ground = terrain.height_at(position.x) - radius
	if position.y < ground:
		return
	position.y = ground
	var n: Vector2 = terrain.normal_at(position.x)
	var into := velocity.dot(n)
	if into >= 0.0:
		return
	if into < -110.0 and _bounces < 4:
		FX.dust(position + Vector2(0, radius), 5, terrain.map.dust)
		if clang != "" and _bounces < 2:
			Sfx.play(clang, position, -9.0 - _bounces * 6.0, randf_range(0.85, 1.2))
	_bounces += 1
	var along := velocity - n * into
	if roll:                                  # rolling: na ke barabar ragar, ghoomna raftaar ke sath
		velocity = along * (1.0 - 0.42 * delta) - n * into * (0.42 if into < -60.0 else 0.0)
		spin = along.length() * signf(along.x) / maxf(radius, 4.0)
		if along.length() < 16.0 and absf(n.x) < 0.16 and into > -30.0:
			velocity = Vector2.ZERO
			spin = 0.0
			_rest = true
	else:
		velocity = along * 0.72 - n * into * 0.34
		spin = lerpf(spin, along.x / maxf(radius, 4.0), 0.6) * 0.8
		if velocity.length() < 22.0:
			velocity = Vector2.ZERO
			spin = 0.0
			_rest = true
