extends Node2D
# Player file
# he can :
# 1) move/run
# 2) hold Q to grab the boulder

const Directions := {
	"move_up": Vector2i.UP,
	"move_left": Vector2i.LEFT,
	"move_down": Vector2i.DOWN,
	"move_right": Vector2i.RIGHT,
}

# Consts
const BUFFER_TIME := 0.1
const TAP_TIME := 0.1
const HOLD_DELAY := 0.2
const RUN_TIME := 0.1
const INVULNERABILITY_TIME := 1.0

var world: Node2D
var cell := Vector2i.ZERO
var prev_cell := Vector2i.ZERO

var moving := false
var move_t := 0.0
var move_time := TAP_TIME
var was_push_step := false
var from_position := Vector2.ZERO
var to_position := Vector2.ZERO
var step_dir := Vector2i.ZERO
var target_cell := Vector2i.ZERO

var held: Array[Vector2i] = []
var hold_time := 0.0
var buffered := Vector2i.ZERO
var buffer_time := 0.0

var grabbing := false

var invulnerability := 0.0
var dead := false

@onready var sprite: Sprite2D = $Sprite2D


# "Spawns" the player 
func setup(worldInput: Node2D, start: Vector2i) -> void:
	world = worldInput
	cell = start
	prev_cell = start
	position = worldInput.cell_pos(start)

# Check what is happening (Player + current action/state)
func _process(delta: float) -> void:
	if dead:
		return
	if invulnerability > 0.0:
		invulnerability = invulnerability - delta
		if invulnerability < 0:
			invulnerability = 0

	if moving:
		move_t += delta
		# make a smooth animation from prev tile to current tile
		position = from_position.lerp(to_position, clampf(move_t / move_time, 0.0, 1.0))
		if move_t >= move_time:
			moving = false
			position = to_position
			prev_cell = cell
			cell = target_cell
			arrived()
		return

	if not Game.running or world.frozen:
		return

	if buffer_time > 0.0:
		buffer_time -= delta
		if buffer_time <= 0.0:
			buffer_time = 0.0
			var dir := buffered
			buffered = Vector2i.ZERO
			if dir != Vector2i.ZERO:
				try_step(dir)
				return

	if not held.is_empty():
		hold_time += delta
		if hold_time >= HOLD_DELAY:
			move_time = RUN_TIME
			try_step(held[held.size() - 1])


func arrived() -> void:
	world.on_player_step(cell)
	# (While holding Q) The boulder goes in the same direction that u went
	if grabbing and not was_push_step and world.boulder != null:
		var rock: Node2D = world.boulder
		var offset: Vector2i = rock.cell - prev_cell
		var beside := absi(offset.x) <= 1 and absi(offset.y) <= 1 and offset != Vector2i.ZERO
		if beside and step_dir != Vector2i.ZERO:
			var target: Vector2i = rock.cell + step_dir
			if world.is_free(target):
				rock.move_to(target)


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	for action in Directions:
		if event.is_action_pressed(action):
			_press(Directions[action])
			return
		if event.is_action_released(action):
			_release(Directions[action])
			return
	if event.is_action_pressed("grab"):
		grabbing = true
		if not rock_in_reach():
			world.toast("Move closer to the Boulder to grab it")
	elif event.is_action_released("grab"):
		grabbing = false
	elif event.is_action_pressed("crank", true):
		Game.crank()


func _press(dir: Vector2i) -> void:
	held.erase(dir)
	held.append(dir)
	hold_time = 0.0
	move_time = TAP_TIME
	try_step(dir)


func _release(dir: Vector2i) -> void:
	held.erase(dir)
	hold_time = 0.0


func rock_in_reach() -> bool:
	# Corners count: standing diagonally to the rock is enough to grab it.
	if world.boulder == null:
		return false
	var offset: Vector2i = world.boulder.cell - cell
	return absi(offset.x) <= 1 and absi(offset.y) <= 1 and offset != Vector2i.ZERO


func try_step(dir: Vector2i) -> void:
	if moving:
		buffered = dir
		buffer_time = BUFFER_TIME
		return
	if dead or not Game.running or world.frozen:
		return

	var nxt: Vector2i = cell + dir

	if nxt == world.door_cell:
		if world.open_door():
			step_to(nxt, dir)
		else:
			world.toast("Locked - find the key")
		return

	if world.is_wall(nxt):
		return

	var rock: Node2D = world.boulder
	if rock != null and rock.cell == nxt:
		if grabbing:
			if world.push_boulder(dir, 1, true):
				step_to(nxt, dir, true)
			return
		if Game.exhausted > 0.0:
			world.toast("Dial exhausted - wait it out")
			return
		var cost: int = Game.dial_cost()
		if world.boulder_blocked(dir):
			world.toast("No room to push the boulder")
			return
		Game.trySpend(cost)
		if world.push_boulder(dir, Game.dial, false):
			step_to(nxt, dir, true)
		return

	if world.enemy_at(nxt) != null:
		return

	step_to(nxt, dir)


func step_to(nxt: Vector2i, dir: Vector2i, pushed: bool = false) -> void:
	moving = true
	move_t = 0.0
	from_position = position
	to_position = world.cell_pos(nxt)
	target_cell = nxt
	step_dir = dir
	was_push_step = pushed


# Damage dealing logic
func hurt(amount: int) -> void:
	if dead or invulnerability > 0.0:
		return
	invulnerability = INVULNERABILITY_TIME
	
	Game.damage_player(amount)
	world.shake = maxf(world.shake, 5.0)
	world.audio.play("hurt")
	modulate = Color(1.0, 0.25, 0.25)
	
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.3)
	
	if Game.hp < 0:
		Game.hp = 0
		
	if Game.hp == 0:
		dead = true
