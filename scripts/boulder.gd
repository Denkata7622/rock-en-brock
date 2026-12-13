extends Node2D




var world:Node2D
var cell = Vector2i.ZERO
@onready var sprite: Sprite2D = $Sprite2D


# spawns the boulder at its starting point
func setup(game_world:Node2D, start_cell:Vector2i) -> void:
	world = game_world
	cell = start_cell
	position = world.cell_pos(start_cell)
	

# pushes the boulder one tile over
func move_to(target_cell, duration = 0.06) -> void:
	cell = target_cell
	var slide_tween=create_tween()
	slide_tween.tween_property(self, "position",world.cell_pos(target_cell),duration)

# when using max power to kick the boulder to slide multiple tiles over
func slide_to(target_cell, duration = 0.1) -> void:
	move_to(target_cell, duration)
