extends Node2D


const LIFE := 0.55


# This summons a popup at a given place
# uses text, position and color (white by default)
func popup(text: String, at: Vector2, color: Color = Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.position = at + Vector2(-10, -10)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_constant_override("shadow_offset_x", 1)

	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 22.0, LIFE)
	tween.tween_property(label, "modulate:a", 0.0, LIFE)
	tween.chain().tween_callback(label.queue_free)
