extends Node2D
# Builds a room from Levels.ROOMS 
# includes room logic (walls, floor, exit)

const TILE := 32
const ROOM_POS := Vector2(80, 30)
const DIRS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

# there is no cell at (-999, -999) (neither at (-6767,6767) XD)
const NO_CELL := Vector2i(-999, -999)

# uses the rest of the scripts
const Levels := preload("res://scripts/levels.gd")
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BOULDER_SCENE := preload("res://scenes/boulder.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HUDScript := preload("res://scripts/hud.gd")
const FXScript := preload("res://scripts/fx.gd")
const AudioScript := preload("res://scripts/audio.gd")

# Sprites (uses /assets/art - art made by Haidi <3)
const WALL_SPRITE := preload("res://assets/art/wall.png")
const FLOOR_A := preload("res://assets/art/floor_dark.png")
const FLOOR_B := preload("res://assets/art/floor_light.png")
const CRACK_SPRITE := preload("res://assets/art/cracked.png")
const KEY_SPRITE := preload("res://assets/art/key_gold.png")
const FLASK_SPRITE := preload("res://assets/art/flask.png")

var grid: Array = []
var width := 20
var height := 11
var player: Node2D = null
var boulder: Node2D = null
var enemies: Array = []
var pickups := {}
var cracked := {}
var door_cell := NO_CELL
var exit_cell := NO_CELL
var cleared := false # whether all enemies have been killed
var frozen := false
var shake := 0.0
var hud = null
var fx: Node2D = null
var audio: Node = null


func _ready() -> void:
	Game.room_changed.connect(_on_room_changed)
	Game.game_over.connect(_on_game_over)
	Game.game_won.connect(_on_game_won)

	# sets up audio (keeps up the whole session)
	audio = AudioScript.new()
	add_child(audio)
	fx = FXScript.new()
	add_child(fx)
	hud = HUDScript.new()
	hud.world = self
	add_child(hud)

	Game.reset()
	_load_room(0)


# runs every frame
func _process(delta: float) -> void:
	if shake > 0.0:
		shake = shake - delta * 20.0
		if shake < 0:
			shake = 0

		# actually what shakes the whole map
		position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		# if shake is 0 don't jiggle the screen
		position = Vector2.ZERO

	if boulder != null:
		# colors the boulder in red based on dial chosen
		var ominous_value := float(Game.dial - 1) / 10.0
		boulder.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.829, 0.0, 0.134, 1.0), ominous_value)


# handle global input, idk? (learned this from AI)
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		Game.restart_room()
	elif event.is_action_pressed("quit"):
		get_tree().quit()


######################
# Room Logic
######################

# loads room based on ASCII characters
func _load_room(index: int) -> void:
	# resets the old room
	_clear_room()

	var room: Dictionary = Levels.ROOMS[index]
	var spawn := _read_map(room["map"])

	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.setup(self, spawn["start"])

	if spawn["rock"].x >= 0:
		boulder = BOULDER_SCENE.instantiate()
		add_child(boulder)
		boulder.setup(self, spawn["rock"])

	hud.room_changed()
	hud.toast(room["name"])
	queue_redraw()


# clears the current room to load a new one/ the same one
func _clear_room() -> void:
	for child in get_children():
		if child == audio or child == fx or child == hud:
			# skip non-room shit
			continue
		# remove if room shit
		remove_child(child)
		child.queue_free()

	# The "reset" chunk
	player = null
	boulder = null
	enemies.clear()
	pickups.clear()
	cracked.clear()
	door_cell = NO_CELL
	exit_cell = NO_CELL
	cleared = false
	frozen = false
	shake = 0.0
	position = Vector2.ZERO


# reads an ASCII char map
# chooses where stuff spawns
# LEGEND:
# P - player
# B - boulder
# E - enemy
# X - elite
# K - key
# C - Healing Item (flask)
# D - Door
# W - crackable wall
# T - Exit

func _read_map(rows: Array) -> Dictionary:
	height = rows.size()
	width = rows[0].length()
	grid = rows.duplicate()

	var start := Vector2i(2, 2)
	var rock := Vector2i(-1, -1)
	for y in height:
		for x in width:
			var coordinates := Vector2i(x, y)
			match grid[y][x]:
				"P":
					start = coordinates
				"B":
					rock = coordinates
				"E":
					_spawn_enemy(coordinates, false)
				"X":
					_spawn_enemy(coordinates, true)
				"K":
					pickups[coordinates] = "key"
				"C":
					pickups[coordinates] = "flask"
				"D":
					door_cell = coordinates
				"W":
					cracked[coordinates] = true
				"T":
					exit_cell = coordinates
	return {"start": start, "rock": rock}


# spawns enemy based on coordinates 
func _spawn_enemy(coordinates: Vector2i, is_elite: bool) -> void:
	var enemy: Node2D = ENEMY_SCENE.instantiate()
	add_child(enemy)
	enemy.setup(self, coordinates, is_elite)
	enemies.append(enemy)


######################
# Grid Queries
######################

# pixel position at the centre of a cell
func cell_pos(coordinates: Vector2i) -> Vector2:
	return ROOM_POS + Vector2((coordinates.x * TILE) + TILE - (TILE / 2), (coordinates.y * TILE) + TILE - (TILE / 2))


# out of the map check
func _solid(coordinates: Vector2i) -> bool:
	if coordinates.x < 0 or coordinates.y < 0:
		return true
	if coordinates.x >= width or coordinates.y >= height:
		return true
	# either a #, a breakable wall or a door (locked) 
	return grid[coordinates.y][coordinates.x] == "#" or cracked.has(coordinates) or coordinates == door_cell


# CHECKS IF THIS IS A WALL
func is_wall(coordinates: Vector2i) -> bool:
	return _solid(coordinates)


# checks if the tile is free (used for player movement)
func is_free(coordinates: Vector2i) -> bool:
	if _solid(coordinates):
		return false
	if boulder != null and boulder.cell == coordinates:
		return false
	if enemy_at(coordinates) != null:
		return false
	return true


# checks enemy pos (used for calculating attack/movement paths)
func enemy_at(coordinates: Vector2i) -> Node2D:
	for enemy in enemies:
		if enemy.alive and enemy.cell == coordinates:
			return enemy
	return null


# checks for enemy on the input tile (refuses player movement calls/queries) 
func _enemy_on(coordinates: Vector2i, except: Node2D) -> bool:
	for other in enemies:
		if other != except and other.alive and other.cell == coordinates:
			return true
	return false


# checks if the boulder can move
# does nothing (pops a message) if there is only a normal wall
# used when moving the boulder
func boulder_blocked(direction: Vector2i) -> bool:
	if boulder == null:
		return true
	var next: Vector2i = boulder.cell + direction
	if _solid(next) and not cracked.has(next):
		return true
	return false


######################
# THE Boulder #
######################


# Rock Movement Logic
# (Rock and Brock until it's done)
func push_boulder(direction: Vector2i, damage: int, free: bool) -> bool:
	if boulder == null:
		return false

	# the tile the will be hit
	var next: Vector2i = boulder.cell + direction

	# wall interaction logic
	if _solid(next):
		if cracked.has(next):
			if damage >= 3:
				break_wall(next)
			else:
				toast("Need a stronger hit")
		return false

	# enemy interaction logic
	var target: Node2D = enemy_at(next)
	if target != null:
		# hits the enemi but doesn't move the rock
		target.take_damage(damage, direction)
		return false

	
	# move boulder if none of the ifs passed
	audio.play("push")
	boulder.move_to(next)
	if not free:
		_raise_shake(0.2 * float(damage))
	return true


# break breakable walls
func break_wall(coordinates: Vector2i) -> void:
	audio.play("break")
	# delete wall
	cracked.erase(coordinates)
	
	_raise_shake(2)
	
	# add a cool popup
	fx.popup("CRACK", cell_pos(coordinates) + Vector2(0, -8), Color(0.931, 0.869, 0.501, 1.0))
	queue_redraw()


######################
# Room Logic / States
######################


# pretty self-explanatory
func open_door() -> bool:

	# do nothing if no key
	if not Game.has_key:
		return false
	else:
		unlock_door()
	
	queue_redraw();
	return true

func unlock_door() -> void:
	# takes the key and deletes the door
	Game.has_key = false
	audio.play("door")
	door_cell = NO_CELL
	toast("Unlocked")
	

# Player interaction logic (movement-based) 
func on_player_step(coordinates: Vector2i) -> void:
	# if a pickup is on the same coords
	if pickups.has(coordinates):
		var kind: String = pickups[coordinates]
		if kind == "key":
			pickups.erase(coordinates)
			Game.has_key = true
			audio.play("key")
			toast("Key taken - door unlockable")
			queue_redraw()
		# no second check cuz there are only 2 pickups (I JUST SAVED 1 LINE OF CODE!)
		elif not Game.is_full_hp():
			pickups.erase(coordinates)
			audio.play("key")
			toast("Flask: +2 HP")
			Game.heal(2)
			queue_redraw()
		else:
			toast("Already at full health")

	# separate check if the player is staing on the exit 
	if coordinates == exit_cell:
		if cleared:
			Game.call_deferred("next_room")
		else:
			toast("Exit sealed - %d hostiles alive" % enemies.size())


# enemy death logic
func on_enemy_died(enemy: Node2D) -> void:
	audio.play("die")
	enemies.erase(enemy)

	# unlock "cleared" state to unlock exit
	if enemies.is_empty() and not cleared:
		cleared = true
		audio.play("clear")
		toast("ROOM CLEARED - exit unlocked");
		queue_redraw()
		# directly load next level if the player is standing on the exit
		if player != null and player.cell == exit_cell:
			Game.call_deferred("next_room")


# popup function (shows above the player's head)
func toast(text: String) -> void:
	if hud != null:
		hud.toast(text)


# shake harder than it is already shaking 
# basically just an if check
func _raise_shake(amount: float) -> void:
	if amount > shake:
		shake = amount


######################
# Pathfinding
######################

# makes a 1 step path (called multiple times to form a whole "path")
# It spams every possible path starting from the enemy and rememembers the tiles it came from (path)
# walks the "path" to hunt the player
func find_step(from: Vector2i, to: Vector2i, who: Node2D) -> Vector2i:
	if from == to:
		return from

	# memory of path
	var queue: Array[Vector2i] = [from]
	var came := {from: from} # from from - amazing syntax!

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front() # cool algorithm that i learned (from Claude)
		if current == to:
			break
		for direction in DIRS:
			var next: Vector2i = current + direction
			if came.has(next) or _solid(next):
				continue
			# the enemy can't go in other enemies and the boulder (wall check is above) 
			if next != to:
				if boulder != null and boulder.cell == next:
					continue
				if _enemy_on(next, who):
					continue
			came[next] = current
			queue.append(next)

	if not came.has(to):
		return from

	var step: Vector2i = to
	while came[step] != from:
		step = came[step]
	return step


######################
# Game Signals
######################

func _on_room_changed() -> void:
	_load_room(Game.room)


func _on_game_over() -> void:
	_raise_shake(8.0)
	audio.play("die")


func _on_game_won() -> void:
	audio.play("clear")


######################
# Drawing
######################

# draws the map (added separate helper function _draw_tile())
func _draw() -> void:
	for y in height:
		for x in width:
			_draw_tile(Vector2i(x, y), x, y)


# basically checks every possible world thing that can be spawned
# on every single possible square
func _draw_tile(coordinates: Vector2i, x: int, y: int) -> void:
	var rectangle := Rect2(ROOM_POS + Vector2(x * TILE, y * TILE), Vector2(TILE, TILE))

	if _solid(coordinates):
		draw_texture_rect(WALL_SPRITE, rectangle, false)
	else:
		var floor_tex: Texture2D = FLOOR_A if (x + y) % 2 == 0 else FLOOR_B
		draw_texture_rect(floor_tex, rectangle, false)

	if cracked.has(coordinates):
		draw_texture_rect(CRACK_SPRITE, rectangle, false)

	if coordinates == door_cell:
		var inner := Rect2(rectangle.position + Vector2(3, 3), rectangle.size - Vector2(6, 6))
		# draw an ugly (but functional) door...
		draw_rect(inner, Color(0.42, 0.3, 0.14), true)
		draw_rect(inner, Color(0.85, 0.65, 0.25), false, 2.0)

	if pickups.has(coordinates):
		var texture: Texture2D
		
		if pickups[coordinates] == "key":
			texture = KEY_SPRITE
		# only 2 pickups so once again i skip a 4 word if check <3
		else:
			texture = FLASK_SPRITE
			
		draw_texture_rect(texture, Rect2(rectangle.position + Vector2(6, 6), Vector2(20, 20)), false)

	if coordinates == exit_cell:
		var glow
		
		if cleared:
			glow = Color(0.25, 0.95, 0.45, 0.45)
		else:
			glow = Color(0.85, 0.2, 0.2, 0.45)
			
		var gate := Rect2(rectangle.position + Vector2(3, 3), rectangle.size - Vector2(6, 6))
		
		draw_rect(gate, glow, true)
		draw_rect(gate, glow.lightened(0.4), false, 2.0)
