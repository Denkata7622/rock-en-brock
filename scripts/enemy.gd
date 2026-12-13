extends Node2D


const ORC_SPRITE := preload("res://assets/art/orc.png")
const STEP_TIME := 0.2

var world: Node2D
var cell := Vector2i.ZERO
var hp := 4
var elite := false
var alive := true
@onready var sprite: Sprite2D = $Sprite2D
var base_color := Color.WHITE

var moving := false
var move_t := 0.0
var from_pos := Vector2.ZERO
var to_pos := Vector2.ZERO

var cooldown := 0.44
var windup := 0.0

# sets up (spawns) an enemy
func setup(worldInput: Node2D, start: Vector2i, is_elite: bool) -> void:
	world = worldInput
	cell = start
	elite = is_elite
	hp = 12 if elite else 4
	position = worldInput.cell_pos(start)
	if elite:
		sprite.scale = Vector2(1.35, 1.35)
		base_color = Color(1.0, 0.82, 0.45)
		sprite.modulate = base_color

# handles sliding movement, attack windup flashing and action timers every frame
func _process(delta: float) -> void:
	if not alive:
		return
	if world.frozen or not Game.running:
		return

	if moving:
		move_t += delta
		position = from_pos.lerp(to_pos, clampf(move_t / STEP_TIME, 0.0, 1.0))
		if move_t >= STEP_TIME:
			moving = false
			position = to_pos
		return

	if windup > 0.0:
		windup -= delta
		if fmod(windup, 0.14) > 0.07:
			sprite.modulate = Color(1.6, 0.55, 0.55)
		else:
			sprite.modulate = base_color
		if windup <= 0.0:
			sprite.modulate = base_color
			strike()
		return

	cooldown -= delta
	if cooldown <= 0.0:
		cooldown = 0.46 if elite else 0.62
		think()

# decides whether to wind up an attack or step closer to the player
func think() -> void:
	if not Game.running or world.player == null:
		return
	var target: Vector2i = world.player.cell
	var offset: Vector2i = target - cell
	if absi(offset.x) + absi(offset.y) == 1:
		windup = 0.32
		return
	var step: Vector2i = world.find_step(cell, target, self)
	if step != cell:
		walk_to(step)

# starts sliding the enemy to the next grid tile
func walk_to(target: Vector2i) -> void:
	cell = target
	from_pos = position
	to_pos = world.cell_pos(target)
	move_t = 0.0
	moving = true

# hits the player if they are still standing next to the enemy
func strike() -> void:
	if world.player == null or not Game.running:
		return
	var offset: Vector2i = world.player.cell - cell
	if absi(offset.x) + absi(offset.y) == 1:
		world.player.hurt(1)
		world.audio.play("hit")

# lowers hp, flashes white, pops up number when hit
func take_damage(amount: int, dir: Vector2i) -> void:
	if not alive:
		return
	hp -= amount
	world.fx.popup(str(amount), world.cell_pos(cell) + Vector2(0, -16), Color(1.0, 0.45, 0.3))
	world.audio.play("hit")
	world.shake = maxf(world.shake, 2.5)
	sprite.modulate = Color(2, 2, 2)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", base_color, 0.17)
	if hp <= 0:
		die()

# fades out the sprite and deletes the enemy when hp reaches zero
func die() -> void:
	alive = false
	world.on_enemy_died(self)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)
