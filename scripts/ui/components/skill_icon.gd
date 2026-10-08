class_name SkillIcon
extends Control
## The drawn icon of one skill (the same artwork as the in-game ability buttons), in a single colour.

var skill: StringName = &"":
	set(v):
		skill = v
		queue_redraw()
var color := DS.PRIMARY:
	set(v):
		color = v
		queue_redraw()


func _init(skill_id: StringName = &"", icon_color: Color = DS.PRIMARY, icon_size: float = 64.0) -> void:
	skill = skill_id
	color = icon_color
	custom_minimum_size = Vector2(icon_size, icon_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	Icons.draw_powerup(self, skill, size * 0.5, minf(size.x, size.y) * 0.78, color)
