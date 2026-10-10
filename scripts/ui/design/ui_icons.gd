class_name UIIcons
extends RefCounted
## Vector icons drawn with canvas primitives (no texture assets, crisp at any scale).


static func draw(canvas: CanvasItem, icon: StringName, center: Vector2, size: float, color: Color) -> void:
	var r := size * 0.5
	var w := maxf(2.0, size * 0.09)
	match icon:
		&"play":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-r * 0.55, -r * 0.8), center + Vector2(r * 0.85, 0), center + Vector2(-r * 0.55, r * 0.8)]), color)
		&"pause":
			for side in [-1.0, 1.0]:
				canvas.draw_rect(Rect2(center + Vector2(r * 0.42 * side - r * 0.18, -r * 0.7), Vector2(r * 0.36, r * 1.4)), color)
		&"chevron":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-r * 0.35, -r * 0.7), center + Vector2(r * 0.4, 0), center + Vector2(-r * 0.35, r * 0.7)]), color, w * 1.3, true)
		&"back":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(r * 0.35, -r * 0.7), center + Vector2(-r * 0.4, 0), center + Vector2(r * 0.35, r * 0.7)]), color, w * 1.3, true)
		&"modes":
			var cell := r * 0.78
			for ix in 2:
				for iy in 2:
					var origin := center + Vector2(-r * 0.85 + ix * (cell + r * 0.22), -r * 0.85 + iy * (cell + r * 0.22))
					canvas.draw_rect(Rect2(origin, Vector2(cell, cell)), Color(color, 0.95 if ix == iy else 0.55))
		&"snakes":
			var points := PackedVector2Array()
			for i in 14:
				var t := i / 13.0
				points.append(center + Vector2(lerpf(-r * 0.9, r * 0.75, t), sin(t * TAU * 1.1) * r * 0.45))
			canvas.draw_polyline(points, color, w * 1.8, true)
			canvas.draw_circle(points[points.size() - 1], w * 1.5, color)
		&"missions":
			canvas.draw_arc(center, r * 0.88, 0.0, TAU, 28, color, w, true)
			canvas.draw_arc(center, r * 0.5, 0.0, TAU, 20, Color(color, 0.7), w, true)
			canvas.draw_circle(center, r * 0.14, color)
		&"collection":
			var gem := PackedVector2Array([
				center + Vector2(-r * 0.55, -r * 0.8), center + Vector2(r * 0.55, -r * 0.8), center + Vector2(r * 0.95, -r * 0.2),
				center + Vector2(0, r * 0.95), center + Vector2(-r * 0.95, -r * 0.2)])
			canvas.draw_colored_polygon(gem, Color(color, 0.22))
			var outline := gem.duplicate()
			outline.append(gem[0])
			canvas.draw_polyline(outline, color, w, true)
			canvas.draw_line(center + Vector2(-r * 0.95, -r * 0.2), center + Vector2(r * 0.95, -r * 0.2), color, w * 0.7, true)
			canvas.draw_line(center + Vector2(-r * 0.3, -r * 0.2), center + Vector2(0, r * 0.95), color, w * 0.7, true)
			canvas.draw_line(center + Vector2(r * 0.3, -r * 0.2), center + Vector2(0, r * 0.95), color, w * 0.7, true)
		&"settings":
			for i in 8:
				var dir := Vector2.from_angle(i * TAU / 8.0)
				canvas.draw_line(center + dir * r * 0.62, center + dir * r * 0.95, color, w * 1.6, true)
			canvas.draw_arc(center, r * 0.68, 0.0, TAU, 28, color, w * 1.3, true)
			canvas.draw_arc(center, r * 0.28, 0.0, TAU, 16, color, w, true)
		&"gamepad":
			var cut := Color(0, 0, 0, 0.32)
			canvas.draw_colored_polygon(IconBadge.rounded_points(Rect2(center + Vector2(-r * 0.98, -r * 0.55), Vector2(r * 1.96, r * 1.15)), r * 0.55), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.62, -r * 0.1), Vector2(r * 0.5, r * 0.16)), cut)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.45, -r * 0.27), Vector2(r * 0.16, r * 0.5)), cut)
			canvas.draw_circle(center + Vector2(r * 0.4, -r * 0.02), r * 0.11, cut)
			canvas.draw_circle(center + Vector2(r * 0.66, r * 0.18), r * 0.11, cut)
		&"gift":
			var ribbon := Color(0.55, 0.3, 0.0, 0.55)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.8, -r * 0.1), Vector2(r * 1.6, r * 0.95)), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.95, -r * 0.5), Vector2(r * 1.9, r * 0.44)), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.12, -r * 0.5), Vector2(r * 0.24, r * 1.35)), ribbon)
			canvas.draw_circle(center + Vector2(-r * 0.3, -r * 0.7), r * 0.26, color)
			canvas.draw_circle(center + Vector2(r * 0.3, -r * 0.7), r * 0.26, color)
		&"store":
			var window := Color(0, 0, 0, 0.3)
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-r * 0.95, -r * 0.35), center + Vector2(-r * 0.7, -r * 0.85), center + Vector2(r * 0.7, -r * 0.85), center + Vector2(r * 0.95, -r * 0.35)]), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.95, -r * 0.35), Vector2(r * 1.9, r * 0.28)), Color(color, 0.8))
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.78, -r * 0.05), Vector2(r * 1.56, r * 0.9)), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.55, r * 0.2), Vector2(r * 0.55, r * 0.65)), window)
			canvas.draw_rect(Rect2(center + Vector2(r * 0.2, r * 0.2), Vector2(r * 0.4, r * 0.3)), window)
		&"help":
			canvas.draw_circle(center, r * 0.95, color)
			var font := DS.display_font()
			var mark_size := int(size * 0.8)
			var width := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, mark_size).x
			canvas.draw_string(font, center + Vector2(-width * 0.5, size * 0.28), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, mark_size, Color(1, 1, 1, 0.97))
		&"plus":
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.7, -r * 0.14), Vector2(r * 1.4, r * 0.28)), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.14, -r * 0.7), Vector2(r * 0.28, r * 1.4)), color)
		&"coin":
			canvas.draw_circle(center, r * 0.92, Color(DS.GOLD, 0.95))
			canvas.draw_arc(center, r * 0.62, 0.0, TAU, 20, Color(0.45, 0.28, 0.0, 0.8), w * 0.8, true)
			canvas.draw_line(center + Vector2(0, -r * 0.3), center + Vector2(0, r * 0.3), Color(0.45, 0.28, 0.0, 0.8), w, true)
		&"xp":
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-r * 0.7, r * 0.1), center + Vector2(0, -r * 0.6), center + Vector2(r * 0.7, r * 0.1)]), color, w * 1.4, true)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-r * 0.7, r * 0.75), center + Vector2(0, r * 0.05), center + Vector2(r * 0.7, r * 0.75)]), Color(color, 0.6), w * 1.4, true)
		&"lock":
			canvas.draw_arc(center + Vector2(0, -r * 0.1), r * 0.45, PI, TAU, 14, color, w * 1.3, true)
			canvas.draw_line(center + Vector2(-r * 0.45, -r * 0.1), center + Vector2(-r * 0.45, r * 0.15), color, w * 1.3, true)
			canvas.draw_line(center + Vector2(r * 0.45, -r * 0.1), center + Vector2(r * 0.45, r * 0.15), color, w * 1.3, true)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.7, r * 0.1), Vector2(r * 1.4, r * 0.85)), color)
		&"check":
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-r * 0.7, 0), center + Vector2(-r * 0.2, r * 0.55), center + Vector2(r * 0.75, -r * 0.55)]), color, w * 1.6, true)
		&"star", &"star_empty":
			var pts := PackedVector2Array()
			for i in 10:
				var radius := r * (0.95 if i % 2 == 0 else 0.42)
				pts.append(center + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * radius)
			if icon == &"star":
				canvas.draw_colored_polygon(pts, color)
			else:
				pts.append(pts[0])
				canvas.draw_polyline(pts, Color(color, 0.5), w * 0.8, true)
		&"bolt":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(r * 0.15, -r * 0.95), center + Vector2(-r * 0.55, r * 0.1), center + Vector2(-r * 0.05, r * 0.1),
				center + Vector2(-r * 0.2, r * 0.95), center + Vector2(r * 0.6, -r * 0.2), center + Vector2(r * 0.05, -r * 0.2)]), color)
		&"close":
			canvas.draw_line(center + Vector2(-r * 0.6, -r * 0.6), center + Vector2(r * 0.6, r * 0.6), color, w * 1.4, true)
			canvas.draw_line(center + Vector2(r * 0.6, -r * 0.6), center + Vector2(-r * 0.6, r * 0.6), color, w * 1.4, true)
		&"trophy":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-r * 0.6, -r * 0.8), center + Vector2(r * 0.6, -r * 0.8), center + Vector2(r * 0.4, r * 0.1), center + Vector2(-r * 0.4, r * 0.1)]), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.12, r * 0.1), Vector2(r * 0.24, r * 0.5)), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.5, r * 0.6), Vector2(r, r * 0.25)), color)
		&"length":
			for i in 3:
				canvas.draw_circle(center + Vector2((i - 1) * r * 0.7, sin(i * 2.0) * r * 0.2), r * (0.26 + 0.06 * i), Color(color, 0.55 + 0.2 * i))
		&"orb":
			canvas.draw_circle(center, r * 0.85, Color(color, 0.25))
			canvas.draw_circle(center, r * 0.55, color)
			canvas.draw_circle(center, r * 0.22, Color.WHITE)
		&"kills":
			canvas.draw_arc(center, r * 0.62, 0.0, TAU, 20, color, w, true)
			for dir in Config.DIRS:
				canvas.draw_line(center + Vector2(dir) * r * 0.45, center + Vector2(dir) * r * 0.95, color, w, true)
		&"time":
			canvas.draw_arc(center, r * 0.85, 0.0, TAU, 24, color, w, true)
			canvas.draw_line(center, center + Vector2(0, -r * 0.55), color, w, true)
			canvas.draw_line(center, center + Vector2(r * 0.4, r * 0.2), color, w, true)
		&"combo":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -r * 0.95), center + Vector2(r * 0.55, -r * 0.1), center + Vector2(r * 0.6, r * 0.4),
				center + Vector2(0, r * 0.95), center + Vector2(-r * 0.6, r * 0.4), center + Vector2(-r * 0.5, -r * 0.1)]), color)
		&"heart":
			canvas.draw_circle(center + Vector2(-r * 0.42, -r * 0.25), r * 0.52, color)
			canvas.draw_circle(center + Vector2(r * 0.42, -r * 0.25), r * 0.52, color)
			canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(-r * 0.92, -r * 0.05), center + Vector2(r * 0.92, -r * 0.05), center + Vector2(0, r * 0.95)]), color)
		&"power":
			canvas.draw_arc(center, r * 0.75, -PI * 0.3, PI * 1.3, 24, color, w * 1.3, true)
			canvas.draw_line(center + Vector2(0, -r * 0.95), center + Vector2(0, -r * 0.1), color, w * 1.3, true)
		&"music":
			for dx in [-0.5, 0.5]:
				var head := center + Vector2(r * dx - r * 0.12, r * (0.55 if dx < 0 else 0.35))
				canvas.draw_circle(head, r * 0.3, color)
				canvas.draw_line(head + Vector2(r * 0.26, 0), head + Vector2(r * 0.26, -r * 1.3), color, w * 1.3, true)
			canvas.draw_line(center + Vector2(-r * 0.36, -r * 0.75), center + Vector2(r * 0.64, -r * 0.95), color, w * 2.2, true)
		&"speaker":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-r * 0.95, -r * 0.3), center + Vector2(-r * 0.5, -r * 0.3), center + Vector2(-r * 0.05, -r * 0.75),
				center + Vector2(-r * 0.05, r * 0.75), center + Vector2(-r * 0.5, r * 0.3), center + Vector2(-r * 0.95, r * 0.3)]), color)
			canvas.draw_arc(center + Vector2(-r * 0.05, 0), r * 0.5, -0.8, 0.8, 10, color, w * 1.2, true)
			canvas.draw_arc(center + Vector2(-r * 0.05, 0), r * 0.9, -0.8, 0.8, 12, Color(color, 0.7), w * 1.2, true)
		&"vibrate":
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.32, -r * 0.8), Vector2(r * 0.64, r * 1.6)), color, false, w * 1.3)
			canvas.draw_line(center + Vector2(-r * 0.1, r * 0.55), center + Vector2(r * 0.1, r * 0.55), color, w * 1.2, true)
			for side in [-1.0, 1.0]:
				canvas.draw_line(center + Vector2(side * r * 0.62, -r * 0.35), center + Vector2(side * r * 0.62, r * 0.35), color, w * 1.2, true)
				canvas.draw_line(center + Vector2(side * r * 0.92, -r * 0.2), center + Vector2(side * r * 0.92, r * 0.2), Color(color, 0.7), w * 1.2, true)
		&"dpad":
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.3, -r * 0.92), Vector2(r * 0.6, r * 1.84)), color)
			canvas.draw_rect(Rect2(center + Vector2(-r * 0.92, -r * 0.3), Vector2(r * 1.84, r * 0.6)), color)
			canvas.draw_circle(center, r * 0.16, Color(0, 0, 0, 0.35))
		&"sparkle":
			var star := PackedVector2Array()
			for i in 8:
				var ang := -PI * 0.5 + i * PI * 0.25
				var radius := r * (0.95 if i % 2 == 0 else 0.3)
				star.append(center + Vector2(cos(ang), sin(ang)) * radius)
			canvas.draw_colored_polygon(star, color)
			canvas.draw_circle(center + Vector2(r * 0.62, -r * 0.62), r * 0.14, color)
		&"face_easy", &"face_normal", &"face_hard":
			canvas.draw_arc(center, r * 0.92, 0.0, TAU, 28, color, w * 1.2, true)
			var eye_y := -r * 0.22
			if icon == &"face_hard":
				canvas.draw_line(center + Vector2(-r * 0.6, -r * 0.5), center + Vector2(-r * 0.15, -r * 0.3), color, w * 1.2, true)
				canvas.draw_line(center + Vector2(r * 0.6, -r * 0.5), center + Vector2(r * 0.15, -r * 0.3), color, w * 1.2, true)
				eye_y = -r * 0.1
			for side in [-1.0, 1.0]:
				canvas.draw_circle(center + Vector2(side * r * 0.36, eye_y), r * 0.12, color)
			if icon == &"face_easy":
				canvas.draw_arc(center + Vector2(0, r * 0.05), r * 0.5, 0.25, PI - 0.25, 14, color, w * 1.2, true)
			elif icon == &"face_normal":
				canvas.draw_line(center + Vector2(-r * 0.35, r * 0.4), center + Vector2(r * 0.35, r * 0.4), color, w * 1.2, true)
			else:
				canvas.draw_arc(center + Vector2(0, r * 0.75), r * 0.45, PI + 0.3, TAU - 0.3, 14, color, w * 1.2, true)
		&"flame":
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -r * 0.98), center + Vector2(r * 0.45, -r * 0.3), center + Vector2(r * 0.7, r * 0.25),
				center + Vector2(r * 0.45, r * 0.8), center + Vector2(0, r * 0.95), center + Vector2(-r * 0.45, r * 0.8),
				center + Vector2(-r * 0.7, r * 0.25), center + Vector2(-r * 0.4, -r * 0.2), center + Vector2(-r * 0.15, -r * 0.5)]), color)
			canvas.draw_circle(center + Vector2(0, r * 0.5), r * 0.28, Color(1, 1, 1, 0.5))
		&"globe":
			canvas.draw_arc(center, r * 0.9, 0.0, TAU, 28, color, w * 1.2, true)
			canvas.draw_line(center + Vector2(-r * 0.9, 0), center + Vector2(r * 0.9, 0), color, w, true)
			canvas.draw_arc(center, r * 0.9, -0.9, 0.9, 10, Color(color, 0.0), w, true)
			var meridian := PackedVector2Array()
			for i in 13:
				var t := -PI * 0.5 + i * PI / 12.0
				meridian.append(center + Vector2(cos(t) * r * 0.42, sin(t) * r * 0.9))
			canvas.draw_polyline(meridian, color, w, true)
		&"shake":
			canvas.draw_polyline(PackedVector2Array([
				center + Vector2(-r * 0.95, 0), center + Vector2(-r * 0.6, -r * 0.5), center + Vector2(-r * 0.2, r * 0.5),
				center + Vector2(r * 0.2, -r * 0.5), center + Vector2(r * 0.6, r * 0.5), center + Vector2(r * 0.95, 0)]), color, w * 1.4, true)
		_:
			canvas.draw_circle(center, r * 0.5, color)
