class_name Icons
extends RefCounted
## Procedural power-up icons so no texture assets are needed.


static func draw_powerup(canvas: CanvasItem, id: StringName, center: Vector2, size: float, color: Color) -> void:
	var r := size * 0.5
	match id:
		&"dash":
			for i in 2:
				var x := center.x + (i - 0.5) * r * 0.9
				canvas.draw_polyline(PackedVector2Array([
					Vector2(x - r * 0.35, center.y - r * 0.6), Vector2(x + r * 0.25, center.y),
					Vector2(x - r * 0.35, center.y + r * 0.6)]), color, size * 0.14, true)
		&"shield":
			var pts := PackedVector2Array([
				center + Vector2(0, -r * 0.9), center + Vector2(r * 0.75, -r * 0.55),
				center + Vector2(r * 0.65, r * 0.2), center + Vector2(0, r * 0.95),
				center + Vector2(-r * 0.65, r * 0.2), center + Vector2(-r * 0.75, -r * 0.55)])
			canvas.draw_colored_polygon(pts, Color(color, 0.25))
			pts.append(pts[0])
			canvas.draw_polyline(pts, color, size * 0.1, true)
		&"ghost":
			canvas.draw_arc(center + Vector2(0, -r * 0.1), r * 0.62, PI, TAU, 16, color, size * 0.1, true)
			canvas.draw_line(center + Vector2(-r * 0.62, -r * 0.1), center + Vector2(-r * 0.62, r * 0.7), color, size * 0.1, true)
			canvas.draw_line(center + Vector2(r * 0.62, -r * 0.1), center + Vector2(r * 0.62, r * 0.7), color, size * 0.1, true)
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-r * 0.62, r * 0.7), center + Vector2(-r * 0.31, r * 0.4),
				center + Vector2(0, r * 0.7), center + Vector2(r * 0.31, r * 0.4),
				center + Vector2(r * 0.62, r * 0.7)]), color, size * 0.1, true)
			canvas.draw_circle(center + Vector2(-r * 0.22, -r * 0.15), size * 0.06, color)
			canvas.draw_circle(center + Vector2(r * 0.22, -r * 0.15), size * 0.06, color)
		&"freeze":
			for i in 3:
				var dir := Vector2.from_angle(i * PI / 3.0) * r * 0.85
				canvas.draw_line(center - dir, center + dir, color, size * 0.09, true)
			canvas.draw_circle(center, size * 0.08, color)
		&"bomb":
			canvas.draw_circle(center + Vector2(0, r * 0.12), r * 0.62, color)
			canvas.draw_line(center + Vector2(r * 0.3, -r * 0.4), center + Vector2(r * 0.6, -r * 0.8), color, size * 0.08, true)
			canvas.draw_circle(center + Vector2(r * 0.66, -r * 0.88), size * 0.07, Config.YELLOW)
		&"teleport":
			canvas.draw_arc(center, r * 0.8, 0.0, TAU, 24, color, size * 0.08, true)
			canvas.draw_arc(center, r * 0.48, 0.0, TAU, 20, color, size * 0.08, true)
			canvas.draw_circle(center, size * 0.08, color)
		&"flame":
			var flame := PackedVector2Array([
				center + Vector2(0, -r * 0.95), center + Vector2(r * 0.5, -r * 0.1),
				center + Vector2(r * 0.55, r * 0.35), center + Vector2(0, r * 0.9),
				center + Vector2(-r * 0.55, r * 0.35), center + Vector2(-r * 0.45, -r * 0.1)])
			canvas.draw_colored_polygon(flame, color)
		_:
			canvas.draw_circle(center, r * 0.5, color)
