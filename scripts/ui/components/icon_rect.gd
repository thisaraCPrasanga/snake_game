class_name IconRect
extends Control
## Draws one UIIcons icon. Used inside buttons, chips and tiles.

var icon: StringName = &"":
	set(v):
		icon = v
		queue_redraw()
var color := DS.TEXT:
	set(v):
		color = v
		queue_redraw()


func _init(icon_name: StringName = &"", icon_color: Color = DS.TEXT, icon_size: float = DS.ICON_MD) -> void:
	icon = icon_name
	color = icon_color
	custom_minimum_size = Vector2(icon_size, icon_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	UIIcons.draw(self, icon, size * 0.5, minf(size.x, size.y) * 0.82, color)
