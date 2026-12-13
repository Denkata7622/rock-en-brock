extends CanvasLayer


const Levels := preload("res://scripts/levels.gd")

var world = null
var canvas: Control
var toast_text := ""
var toast_time := 0.0
var hint_time := 7.0
var red := 0.0

# sets up the invisible drawing canvas over the screen
func _ready() -> void:
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.size = Vector2(800, 450)
	add_child(canvas)
	canvas.draw.connect(_draw)

# resets the room title timer when entering a new room
func room_changed() -> void:
	hint_time = 7.0

# shows a temporary popup message above the bottom bar
func toast(text: String) -> void:
	toast_text = text
	toast_time = 2.4

# triggers the red screen flash when taking damage
func flash() -> void:
	red = 0.65

# counts down active timers and refreshes the screen every frame
func _process(delta: float) -> void:
	toast_time = maxf(0.0, toast_time - delta)
	hint_time = maxf(0.0, hint_time - delta)
	red = maxf(0.0, red - delta * 1.4)
	canvas.queue_redraw()

# main draw loop that paints the bottom HUD panel and calls each piece
func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	var panel := Rect2(0, 384, 800, 66)
	canvas.draw_rect(panel, Color(0.05, 0.06, 0.08, 0.95), true)
	canvas.draw_line(Vector2(0, 384), Vector2(800, 384), Color(0.28, 0.3, 0.36), 1.0)

	_draw_health(font)
	_draw_stamina(font)
	_draw_dial(font)
	_draw_hostiles(font)
	_draw_controls(font)
	_draw_grab(font)
	_draw_intro(font)
	_draw_toast(font)
	_draw_overlays(font)

	if red > 0.0:
		canvas.draw_rect(Rect2(0, 0, 800, 450), Color(1.0, 0.12, 0.1, red), true)

# draws the red HP boxes in the bottom left
func _draw_health(font: Font) -> void:
	for i in Game.max_hp():
		var rect := Rect2(14 + i * 24, 392, 20, 16)
		var on_heart := i < Game.hp
		var fill := Color(0.64, 0.13, 0.11) if on_heart else Color(0.18, 0.11, 0.15)
		var edge := Color(0.81, 0.33, 0.32) if on_heart else Color(0.36, 0.31, 0.33)
		canvas.draw_rect(rect, fill, true)
		canvas.draw_rect(rect, edge, false, 1.0)

# draws the stamina bar and numbers below the HP boxes
func _draw_stamina(font: Font) -> void:
	var back := Rect2(14, 416, 200, 10)
	canvas.draw_rect(back, Color(0.11, 0.13, 0.15), true)
	var frac: float = Game.stamina / Game.max_stamina()
	var color := Color(0.4, 0.7, 0.39)
	if Game.exhausted > 0.0:
		color = Color(0.85, 0.3, 0.25)
	canvas.draw_rect(Rect2(14, 416, 200.0 * frac, 10), color, true)
	canvas.draw_rect(back, Color(0.4, 0.45, 0.5), false, 1.0)
	canvas.draw_string(font, Vector2(222, 425), "%d/%d" % [int(Game.stamina), int(Game.max_stamina())],
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.75, 0.78, 0.8))
	canvas.draw_string(font, Vector2(14, 443), "STAMINA", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9,
		Color(0.55, 0.58, 0.62))

# draws the dial power level, cost, and 11 tick marks
func _draw_dial(font: Font) -> void:
	var hot := Game.dial > Game.max_dial()
	var color := Color(1.0, 0.3, 0.2) if hot else Color(1.0, 0.85, 0.6)
	if Game.exhausted > 0.0:
		canvas.draw_string(font, Vector2(430, 404), "DIAL LOCKED  %.1fs" % Game.exhausted,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(0.85, 0.35, 0.3))
	else:
		canvas.draw_string(font, Vector2(430, 404), "DIAL %d  [F]" % Game.dial,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, color)
	if hot:
		canvas.draw_string(font, Vector2(430, 424), "DMG 50   COST ALL",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(1.0, 0.45, 0.35))
	else:
		canvas.draw_string(font, Vector2(430, 424), "DMG %d   COST %d" % [Game.dial_damage(), Game.dial_cost()],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.78, 0.8, 0.85))
	for i in Game.max_dial():
		var tick_on := i < Game.dial
		var tick_color := Color(0.18, 0.2, 0.24)
		if tick_on:
			tick_color = Color(1.0, 0.45, 0.28) if hot else Color(1.0, 0.8, 0.5)
		canvas.draw_rect(Rect2(430 + i * 12, 430, 9, 4), tick_color, true)

# shows remaining enemies or tells the player the exit is unlocked
func _draw_hostiles(font: Font) -> void:
	var alive: int = 0
	if world != null:
		alive = world.enemies.size()
	if world != null and world.cleared:
		canvas.draw_string(font, Vector2(560, 404), "ROOM CLEAR", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15,
			Color(0.4, 0.95, 0.5))
		canvas.draw_string(font, Vector2(560, 424), "THE EXIT IS OPEN", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10,
			Color(0.6, 0.75, 0.65))
	else:
		canvas.draw_string(font, Vector2(560, 404), "HOSTILES %d" % alive, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15,
			Color(0.9, 0.6, 0.5))
		canvas.draw_string(font, Vector2(560, 424), "EXIT SEALED", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10,
			Color(0.7, 0.55, 0.5))

# draws the keybind reminder in the bottom right
func _draw_controls(font: Font) -> void:
	canvas.draw_string(font, Vector2(560, 443), "Q grab  X restart",
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color(0.5, 0.53, 0.58))

# shows GRABBED text when holding onto the boulder
func _draw_grab(font: Font) -> void:
	if world == null or world.player == null:
		return
	if world.player.grabbing and world.player.rock_in_reach():
		canvas.draw_string(font, Vector2(430, 443), "GRABBED", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11,
			Color(0.5, 0.95, 0.6))

# fades in the room name and hint at the top of the screen
func _draw_intro(font: Font) -> void:
	if hint_time <= 0.0 or Game.room >= Levels.ROOMS.size():
		return
	var room: Dictionary = Levels.ROOMS[Game.room]
	var fade: float = minf(1.0, hint_time)
	canvas.draw_string(font, Vector2(0, 30), room["name"], HORIZONTAL_ALIGNMENT_CENTER, 800.0, 20,
		Color(1.0, 0.86, 0.62, fade))
	canvas.draw_string(font, Vector2(0, 52), room["hint"], HORIZONTAL_ALIGNMENT_CENTER, 800.0, 12,
		Color(0.86, 0.87, 0.92, fade))

# draws the fading toast message 
func _draw_toast(font: Font) -> void:
	if toast_time <= 0.0 or toast_text == "":
		return
	var fade: float = minf(1.0, toast_time * 2.0)
	canvas.draw_string(font, Vector2(0, 366), toast_text, HORIZONTAL_ALIGNMENT_CENTER, 800.0, 14,
		Color(0.98, 0.93, 0.8, fade))

# draws the full-screen game over or win overlay
func _draw_overlays(font: Font) -> void:
	if Game.hp <= 0:
		canvas.draw_rect(Rect2(0, 0, 800, 450), Color(0.03, 0.0, 0.0, 0.8), true)
		canvas.draw_string(font, Vector2(0, 210), "GAME OVER", HORIZONTAL_ALIGNMENT_CENTER, 800.0, 34,
			Color(0.9, 0.25, 0.22))
		canvas.draw_string(font, Vector2(0, 244), "Press X to restart the room",
			HORIZONTAL_ALIGNMENT_CENTER, 800.0, 14, Color(0.86, 0.8, 0.7))
	elif not Game.running and Game.room >= Levels.ROOMS.size():
		canvas.draw_rect(Rect2(0, 0, 800, 450), Color(0.0, 0.03, 0.02, 0.72), true)
		canvas.draw_string(font, Vector2(0, 206), "ESCAPED", HORIZONTAL_ALIGNMENT_CENTER, 800.0, 36,
			Color(0.45, 0.95, 0.55))
		canvas.draw_string(font, Vector2(0, 242), "You turned the torture device all the way up.",
			HORIZONTAL_ALIGNMENT_CENTER, 800.0, 13, Color(0.8, 0.9, 0.82))
		canvas.draw_string(font, Vector2(0, 264), "Press X to play again",
			HORIZONTAL_ALIGNMENT_CENTER, 800.0, 12, Color(0.65, 0.78, 0.7))
