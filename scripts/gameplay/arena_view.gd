class_name ArenaView
extends Node2D
## Renders the arena, the snake, pickups, enemies and effects from a GameWorld.

var world: GameWorld
var particles := ParticlePool.new(300)
var time := 0.0
var snake_visible := true

var _theme: Dictionary = {}
var _skin: Dictionary = {}
var _trail: Dictionary = {}
var _bg: Color
var _grid_color: Color
var _border: Color
var _border2: Color
var _head_color: Color
var _body_a: Color
var _body_b: Color
var _glow: Color
var _pattern := "plain"
var _trail_kind := "none"
var _trail_color := Color.WHITE
var _trail_timer := 0.0
var _popups: Array[Dictionary] = []
var _font: Font = DS.display_font()
var _quality := 2
var _map: ArenaMap
var _happy := 0.0
## Bright meadow look (themes with decor "meadow"): checkered grass, flowers, a wooden fence and bushes.
var _candy := false
var _flowers: Array[Vector2] = []
var _tufts: Array[Vector2] = []
var _decor_ready := false
var _baked: Texture2D
var _bake_viewport: SubViewport
var _bush_dark := Color("#2f9a2a")
var _bush_light := Color("#43b836")


func configure(theme: Dictionary, skin: Dictionary, trail: Dictionary, quality: int) -> void:
	_theme = theme
	_candy = str(theme.get("decor", "")) == "meadow"
	_bush_light = GameData.color_of(theme, "hill_front", Color("#43b836"))
	_bush_dark = _bush_light.darkened(0.25)
	Gfx.candy = _candy
	_decor_ready = false
	_skin = skin
	_trail = trail
	_quality = quality
	_bg = GameData.color_of(theme, "arena_bg")
	_grid_color = GameData.color_of(theme, "grid")
	_border = GameData.color_of(theme, "border")
	_border2 = GameData.color_of(theme, "border2")
	_head_color = GameData.color_of(skin, "head")
	_body_a = GameData.color_of(skin, "body_a")
	_body_b = GameData.color_of(skin, "body_b")
	_glow = GameData.color_of(skin, "glow")
	_pattern = str(skin.get("pattern", "plain"))
	_trail_kind = str(trail.get("kind", "none"))
	_trail_color = GameData.color_of(trail, "color")
	particles = ParticlePool.new([90, 180, 300][quality])


func bind(game_world: GameWorld) -> void:
	world = game_world
	_map = game_world.map
	if _candy:
		_bake_static()
	world.burst_requested.connect(_on_burst)
	world.popup_requested.connect(_on_popup)
	world.orb_collected.connect(func(_orb: Orb, _points: int) -> void: _happy = 0.5)


const BAKE_SCALE := 2.0
const BAKE_MARGIN := 24.0


## Paints the unchanging arena once into a texture at twice the size: much less to draw every frame, and smooth edges.
func _bake_static() -> void:
	PerfStats.event("arena_bake")
	if _bake_viewport != null:
		_bake_viewport.queue_free()
	_bake_viewport = SubViewport.new()
	_bake_viewport.size = Vector2i((Config.ARENA_SIZE + Vector2.ONE * BAKE_MARGIN * 2.0) * BAKE_SCALE)
	_bake_viewport.transparent_bg = true
	_bake_viewport.msaa_2d = Viewport.MSAA_4X
	_bake_viewport.disable_3d = true
	_bake_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := ArenaPainter.new()
	painter.map = _map
	painter.floor_color = _bg
	painter.tile_color = _bg.lerp(_grid_color, 0.55)
	painter.fence_color = _border
	painter.accent_green = _bush_light
	_bake_viewport.add_child(painter)
	add_child(_bake_viewport)
	_bake_viewport.canvas_transform = Transform2D(Vector2(BAKE_SCALE, 0.0), Vector2(0.0, BAKE_SCALE), Vector2.ONE * BAKE_MARGIN * BAKE_SCALE)
	_baked = _bake_viewport.get_texture()


func restore_snake() -> void:
	snake_visible = true


func explode_snake() -> void:
	snake_visible = false
	var count := world.player.cells.size()
	for i in count:
		var t := float(i) / maxf(1.0, count - 1.0)
		var color := _body_a.lerp(_body_b, t)
		particles.burst(Config.cell_center(Vector2(world.player.cells[i])), color, 3, 260.0, 0.9, 5.0)


func _process(delta: float) -> void:
	time += delta
	_happy = maxf(0.0, _happy - delta)
	particles.update(delta)
	for i in range(_popups.size() - 1, -1, -1):
		_popups[i]["age"] += delta
		if _popups[i]["age"] > 0.9:
			_popups.remove_at(i)
	if world != null and world.alive and snake_visible:
		_emit_trail(delta)
	queue_redraw()


func _on_burst(cell: Vector2, color: Color, amount: int, speed: float) -> void:
	var scaled := maxi(2, int(amount * [0.4, 0.7, 1.0][_quality]))
	particles.burst(Config.cell_center(cell), color, scaled, speed)


func _on_popup(cell: Vector2, text: String, color: Color) -> void:
	if _popups.size() > 12:
		_popups.remove_at(0)
	_popups.append({"pos": Config.cell_center(cell) + Vector2(0, -14), "text": text, "color": color, "age": 0.0})


func _emit_trail(delta: float) -> void:
	if _trail_kind == "none" or _quality == 0:
		return
	_trail_timer -= delta
	if _trail_timer > 0.0:
		return
	_trail_timer = 0.05 if _quality == 2 else 0.09
	var body := world.player
	var tail := Config.cell_center(body.visual_pos(body.length - 1, world.step_progress()))
	match _trail_kind:
		"particles":
			particles.emit(tail, Vector2.from_angle(randf() * TAU) * 30.0, 0.7, 4.0, _trail_color)
		"fire":
			particles.emit(tail + Vector2(randf_range(-6, 6), 0), Vector2(randf_range(-15, 15), -50), 0.55, 7.0, Color(1.0, randf_range(0.3, 0.8), 0.1))
		"lightning":
			particles.emit(tail + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2.ZERO, 0.22, 5.0, _trail_color)
			particles.emit(tail + Vector2(randf_range(-16, 16), randf_range(-16, 16)), Vector2.ZERO, 0.16, 3.0, Color.WHITE)
		"glitch":
			var tint := _trail_color if randf() < 0.5 else Config.CYAN
			particles.emit(tail + Vector2(randf_range(-14, 14), randf_range(-14, 14)), Vector2.ZERO, 0.3, randf_range(4, 9), tint, 0.0)
		"rainbow":
			particles.emit(tail, Vector2.from_angle(randf() * TAU) * 18.0, 0.8, 6.0, Gfx.hue_color(time * 0.8))


# --- Drawing -----------------------------------------------------------------

func _draw() -> void:
	var size := Config.ARENA_SIZE
	if _map == null:
		draw_rect(Rect2(Vector2.ZERO, size), _bg)
		return
	if _candy and _baked != null:
		draw_texture_rect(_baked, Rect2(Vector2.ONE * -BAKE_MARGIN, size + Vector2.ONE * BAKE_MARGIN * 2.0), false)
	else:
		for rect in _map.floor_rects:
			draw_rect(rect, _bg)
		if _candy:
			_draw_meadow()
		else:
			draw_multiline(_map.grid_lines, Color(_grid_color, 0.55), 1.0)
		_draw_solids()
	if world == null:
		return
	_draw_shift_warning(size)
	_draw_hazards()
	_draw_walls()
	_draw_items()
	_draw_orbs()
	for enemy in world.enemies:
		enemy.draw(self, world, time)
	if world.boss != null:
		world.boss.draw(self, world, time)
	if snake_visible:
		_draw_snake()
	particles.draw(self)
	if world.shifts.is_active():
		world.shifts.current.draw_effect(self, world, time)
	if not (_candy and _baked != null):
		_draw_border(size)
	_draw_popups()


func _draw_border(_size: Vector2) -> void:
	if _candy:
		draw_multiline(_map.border_lines, Color("#7a3f17"), 13.0)
		draw_multiline(_map.border_lines, _border, 9.0)
		draw_multiline(_map.border_lines, Color(1.0, 0.86, 0.6, 0.9), 3.0)
		return
	draw_multiline(_map.border_lines, Color(_border, 0.10), 10.0)
	draw_multiline(_map.border_lines, Color(_border, 0.85), 4.0)


## Solid obstacles inside the shape (buildings, trees, chips): tinted blocks with little lit windows.
func _draw_solids() -> void:
	if _candy:
		for cell in _map.solid_cells:
			var center := Config.cell_center(Vector2(cell))
			var rock := PackedVector2Array()
			for k in 10:
				var angle := k * TAU / 10.0
				rock.append(center + Vector2(cos(angle) * 17.0, sin(angle) * 15.0 + 1.0))
			var outline := PackedVector2Array()
			for k in 10:
				var angle := k * TAU / 10.0
				outline.append(center + Vector2(cos(angle) * 19.5, sin(angle) * 17.5 + 2.0))
			draw_colored_polygon(outline, Color(0.12, 0.08, 0.05, 0.95))
			draw_colored_polygon(rock, Color("#8d7a68"))
			draw_circle(center + Vector2(-4, -5), 9.0, Color("#a99682"))
			draw_circle(center + Vector2(-6, -8), 3.5, Color(1, 1, 1, 0.45))
			draw_line(center + Vector2(3, 2), center + Vector2(9, 7), Color(0.25, 0.18, 0.12, 0.7), 2.0, true)
		return
	var tint := _grid_color.darkened(0.15)
	for cell in _map.solid_cells:
		var rect := Rect2(Vector2(cell) * Config.CELL, Vector2(Config.CELL, Config.CELL))
		draw_rect(rect, Color(tint, 0.95))
		draw_rect(rect.grow(-5.0), Color(_border, 0.10))
		var lit := (cell.x * 7 + cell.y * 13) % 3 == 0
		draw_rect(Rect2(rect.position + Vector2(9, 9), Vector2(5, 7)), Color(_border2, 0.55 if lit else 0.18))
		draw_rect(Rect2(rect.position + Vector2(18, 17), Vector2(5, 7)), Color(_border2, 0.18 if lit else 0.5))


## Two-tone checkered grass with a few flowers and grass tufts (placed once, the same every time).
func _draw_meadow() -> void:
	if not _decor_ready:
		_decor_ready = true
		_flowers.clear()
		_tufts.clear()
		for y in Config.ROWS:
			for x in Config.COLS:
				var cell := Vector2i(x, y)
				if not _map.is_floor(cell) or Vector2i(x, y) == Config.START_CELL:
					continue
				var hash_value := (x * 73 + y * 151 + x * y * 17) % 29
				var corner := Config.cell_to_pos(Vector2(cell))
				if hash_value == 3:
					_flowers.append(corner + Vector2(7 + (x * 5) % 14, 8 + (y * 7) % 14))
				elif hash_value == 11 or hash_value == 20:
					_tufts.append(corner + Vector2(6 + (x * 3) % 16, 20 + (y * 5) % 8))
	var dark := _bg.lerp(_grid_color, 0.55)
	for y in Config.ROWS:
		for x in Config.COLS:
			if (x + y) % 2 == 1 and _map.is_floor(Vector2i(x, y)):
				draw_rect(Rect2(Vector2(x, y) * Config.CELL, Vector2(Config.CELL, Config.CELL)), dark)
	var grass := _grid_color.darkened(0.2)
	for tuft in _tufts:
		draw_line(tuft, tuft + Vector2(-3, -7), grass, 2.0, true)
		draw_line(tuft, tuft + Vector2(0, -9), grass, 2.0, true)
		draw_line(tuft, tuft + Vector2(3, -7), grass, 2.0, true)
	for flower in _flowers:
		for petal in 5:
			draw_circle(flower + Vector2.from_angle(petal * TAU / 5.0) * 3.4, 2.6, Color(1, 1, 1, 0.95))
		draw_circle(flower, 2.2, Color("#ffcf3d"))


func _draw_shift_warning(_size: Vector2) -> void:
	var shifts := world.shifts
	if shifts.state != ShiftManager.State.WARNING:
		return
	var pulse := 0.5 + 0.5 * sin(time * 12.0)
	var color := shifts.current.color
	for rect in _map.floor_rects:
		draw_rect(rect, Color(color, 0.05 + 0.08 * pulse))


func _draw_hazards() -> void:
	if world.hazards.is_empty():
		return
	# Lasers get one dark underlay first, so neighbouring cells join into one clean beam without seams.
	var beam := {}
	for hazard in world.hazards:
		if hazard.kind == Hazard.Kind.LASER and hazard.warn <= 0.0:
			beam[hazard.cell] = true
			draw_rect(Gfx.cell_rect(Vector2(hazard.cell), -2.5), Gfx.DANGER_OUTLINE)
	for hazard in world.hazards:
		var pulse := 0.5 + 0.5 * sin(time * 10.0 + hazard.cell.x)
		var center := Config.cell_center(Vector2(hazard.cell))
		var fade := minf(1.0, hazard.life / 1.0) if hazard.warn <= 0.0 else 1.0
		# a hazard that is about to disappear blinks, so the player knows the way is opening
		if hazard.warn <= 0.0 and hazard.kind != Hazard.Kind.LASER and hazard.life < 2.0 and int(time * 8.0) % 2 == 0:
			fade *= 0.55
		match hazard.kind:
			Hazard.Kind.BARRIER:
				var rect := Gfx.cell_rect(Vector2(hazard.cell), 1.0)
				if hazard.warn > 0.0:
					Gfx.warning_cell(self, rect, pulse)
				else:
					Gfx.striped_block(self, rect, fade)
			Hazard.Kind.TOXIN:
				if hazard.warn > 0.0:
					Gfx.warning_cell(self, Gfx.cell_rect(Vector2(hazard.cell), 1.0), pulse)
				else:
					Gfx.toxin_splat(self, center, time, fade)
			Hazard.Kind.MINE:
				if hazard.warn > 0.0:
					Gfx.ring(self, center, 6.0 + hazard.warn * 14.0, Color(Gfx.DANGER_RED, 0.4 + 0.4 * pulse), 3.0)
					Gfx.mine(self, center, 11.5, time, 0.45 + 0.25 * pulse)
					Gfx.warning_triangle(self, center + Vector2(0, -24.0), 7.0, 0.7 + 0.3 * pulse)
				else:
					Gfx.mine(self, center, 12.0, time, fade)
			Hazard.Kind.LASER:
				var rect := Gfx.cell_rect(Vector2(hazard.cell), 0.0)
				if hazard.warn > 0.0:
					# a thin red guide line plus a "!" every few cells: the whole line lights up a moment later
					Gfx.warning_cell(self, rect, pulse, (hazard.cell.x + hazard.cell.y) % 4 == 0)
				else:
					draw_rect(rect, Gfx.DANGER_RED)
					# a white-hot core along the beam (across the cell when the neighbours are left and right, down when above/below)
					var across := beam.has(hazard.cell + Vector2i.LEFT) or beam.has(hazard.cell + Vector2i.RIGHT)
					var core := Rect2(rect.position + Vector2(0, 10.0), Vector2(rect.size.x, rect.size.y - 20.0)) if across else Rect2(rect.position + Vector2(10.0, 0), Vector2(rect.size.x - 20.0, rect.size.y))
					if not across and not (beam.has(hazard.cell + Vector2i.UP) or beam.has(hazard.cell + Vector2i.DOWN)):
						core = rect.grow(-10.0)
					draw_rect(core.grow(2.5), Color(1.0, 0.75, 0.6))
					draw_rect(core, Color.WHITE)
			Hazard.Kind.DOOR:
				var door_rect := Gfx.cell_rect(Vector2(hazard.cell), 2.0)
				if hazard.warn > 0.0:
					Gfx.warning_cell(self, door_rect, pulse)
				elif hazard.is_lethal():
					Gfx.striped_block(self, door_rect, fade)
				else:
					var closing := fposmod(hazard.age, Hazard.DOOR_CYCLE) > Hazard.DOOR_OPEN - 0.45
					var blink := not closing or int(time * 12.0) % 2 == 0
					draw_rect(door_rect, Color(Gfx.DANGER_RED if closing else hazard.color(), (0.8 if blink else 0.2) * fade), false, 2.0)
			Hazard.Kind.STORM:
				if hazard.warn > 0.0:
					Gfx.ring(self, center, 4.0 + hazard.warn * 26.0, Color(Gfx.DANGER_ORANGE, 0.9), 3.0)
					Gfx.warning_triangle(self, center, 8.0, 0.8 + 0.2 * pulse)
				else:
					_draw_lightning(center)


func _draw_lightning(target: Vector2) -> void:
	var points := PackedVector2Array()
	var steps := 8
	var step_index := int(time * 40.0)
	for i in steps + 1:
		var t := float(i) / steps
		var jitter := 0.0 if i == 0 or i == steps else (fposmod(sin((step_index + i) * 78.233) * 43758.5, 1.0) - 0.5) * 36.0
		points.append(Vector2(lerpf(target.x, target.x + 6.0, t) + jitter, lerpf(-10.0, target.y, t)))
	draw_polyline(points, Gfx.DANGER_OUTLINE, 14.0)
	draw_polyline(points, Color(Gfx.DANGER_ORANGE, 0.9), 9.0)
	draw_polyline(points, Color.WHITE, 3.0)
	draw_circle(target, 15.0, Gfx.DANGER_OUTLINE)
	draw_circle(target, 12.0, Gfx.DANGER_RED)
	draw_circle(target, 6.0, Color.WHITE)


func _draw_walls() -> void:
	for bar in world.walls:
		var pulse := 0.5 + 0.5 * sin(time * 12.0)
		var alpha := 1.0
		if bar.fading > 0.0:
			alpha = bar.fading / 0.6
		var first := true
		for cell in bar.cells:
			var rect := Gfx.cell_rect(Vector2(cell), 1.0)
			if bar.warn > 0.0:
				Gfx.warning_cell(self, rect, pulse, first)
			else:
				Gfx.striped_block(self, rect, alpha)
			first = false


func _draw_orb_face(center: Vector2) -> void:
	var dark := Color(0.1, 0.05, 0.2, 0.9)
	var blink := fposmod(time + center.x * 0.01, 3.0) < 0.1
	for eye_side: float in [-1.0, 1.0]:
		if blink:
			draw_line(center + Vector2(eye_side * 3.6 - 1.6, -1.0), center + Vector2(eye_side * 3.6 + 1.6, -1.0), dark, 1.4)
		else:
			draw_circle(center + Vector2(eye_side * 3.6, -1.0), 1.5, dark)
	draw_arc(center + Vector2(0, 1.8), 2.4, 0.15 * PI, 0.85 * PI, 6, dark, 1.3, true)


func _draw_items() -> void:
	for item in world.powerups.items:
		var def := GameData.by_id("powerups", item.id)
		var color := GameData.color_of(def, "color")
		if item.ttl < 4.0 and int(time * 8.0) % 2 == 0:
			continue
		var bob := sin(time * 4.0 + item.age) * 2.0
		var center := Config.cell_center(Vector2(item.cell)) + Vector2(0, bob)
		if _candy:
			var pulse := 0.5 + 0.5 * sin(time * 5.0 + item.age)
			draw_circle(center, 21.0 + pulse * 2.0, Color(color, 0.18))
			draw_circle(center + Vector2(0, 1.5), 18.5, Gfx.OUTLINE)
			draw_circle(center, 16.0, color.darkened(0.1))
			draw_circle(center, 13.5, Color("#fff6dc"))
			draw_circle(center + Vector2(-5.5, -6.5), 3.2, Color(1, 1, 1, 0.9))
			Icons.draw_powerup(self, item.id, center + Vector2(0, 0.5), 18.0, color.darkened(0.15))
			continue
		draw_circle(center, 17.0, Color(color, 0.14))
		draw_circle(center, 14.0, Color(0.03, 0.04, 0.12, 0.95))
		Gfx.ring(self, center, 14.0, color, 2.5)
		Icons.draw_powerup(self, item.id, center, 20.0, color)


func _draw_orbs() -> void:
	for orb in world.orbs:
		if orb.ttl > 0.0 and orb.ttl < 3.0 and int(time * 10.0) % 2 == 0:
			continue
		var color := orb.color()
		var center := Config.cell_center(Vector2(orb.cell))
		var pulse := 0.5 + 0.5 * sin(time * 5.0 + orb.age * 2.0)
		if _candy:
			_draw_cute_orb(orb.kind, center, color, pulse)
			continue
		match orb.kind:
			&"big":
				Gfx.glow_circle(self, center, 12.0 + pulse * 1.5, color)
				draw_circle(center + Vector2(-4, -4.5), 3.4, Color(1, 1, 1, 0.8))
				_draw_orb_face(center + Vector2(0, 1.5))
			&"rare":
				Gfx.glow_circle(self, center, 9.0, color, 0.35)
				Gfx.star(self, center, 18.0 + pulse * 2.0, 8.0, 5, time * 1.5, color)
				_draw_orb_face(center + Vector2(0, 1.0))
			&"charge":
				Gfx.glow_circle(self, center, 10.0, color, 0.4)
				Gfx.ring(self, center, 15.0 + pulse * 3.0, color, 2.5)
				Gfx.star(self, center, 10.0, 4.0, 4, time * 3.0, Color.WHITE)
			_:
				Gfx.glow_circle(self, center, 8.5 + pulse * 1.5, color, 0.32)
				draw_circle(center + Vector2(-2.6, -3.0), 2.6, Color(1, 1, 1, 0.85))


## The smooth, cute orbs of the bright look: round jelly balls with a face, a soft rounded star for the rare one,
## a golden coin for the boss charge. Every shape has the same dark outline as the snake.
func _draw_cute_orb(kind: StringName, center: Vector2, color: Color, pulse: float) -> void:
	var dark := Color(0.08, 0.05, 0.16)
	# every pick-up has the same friendly pale halo (nothing harmful ever does)
	Gfx.halo(self, center, 21.0 if kind != &"normal" else 17.0, pulse)
	match kind:
		&"big":
			var radius := 13.5 + pulse * 1.2
			_jelly_ball(center, radius, color)
			Gfx.sparkle(self, center + Vector2(13.0, -13.0), 3.5 + 1.5 * pulse, Color(1, 1, 1, 0.9), time)
			Gfx.cute_eyes(self, center + Vector2(0, -0.5), 4.2, 3.0, Vector2(0, 0.25))
			draw_arc(center + Vector2(0, 3.8), 3.2, 0.15 * PI, 0.85 * PI, 8, dark, 1.6, true)
			draw_circle(center + Vector2(-8.0, 3.8), 2.2, Color(1.0, 0.55, 0.75, 0.55))
			draw_circle(center + Vector2(8.0, 3.8), 2.2, Color(1.0, 0.55, 0.75, 0.55))
		&"rare":
			var size := 19.0 + pulse * 2.0
			Gfx.rounded_star(self, center, size, size * 0.62, 5, time * 0.8, color)
			Gfx.sparkle(self, center + Vector2(15.0, -15.0), 4.5 + 2.0 * pulse, Color(1, 1, 1, 0.95), time * 1.3)
			draw_circle(center + Vector2(-5.0, -7.0), 4.5, Color(1, 1, 1, 0.4))
			Gfx.cute_eyes(self, center + Vector2(0, 0.5), 4.2, 3.0, Vector2(0, 0.25))
			draw_arc(center + Vector2(0, 4.6), 3.0, 0.15 * PI, 0.85 * PI, 8, dark, 1.6, true)
		&"charge":
			# while a boss fight needs a charge and the player has none, the gold orb calls out with pulsing rings
			var need_charge := world.boss != null and world.boss.is_active() and world.charges == 0
			Gfx.charge_orb(self, center, 12.5 + pulse * 1.5, color, time, need_charge)
		_:
			var radius := 11.0 + pulse * 1.3
			_jelly_ball(center, radius, color)
			Gfx.cute_eyes(self, center + Vector2(0, -0.6), 3.4, 2.4, Vector2(0, 0.2))
			draw_arc(center + Vector2(0, 3.0), 2.4, 0.15 * PI, 0.85 * PI, 8, dark, 1.4, true)


func _jelly_ball(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center + Vector2(0, 1.5), radius + 3.5, Gfx.OUTLINE)
	draw_circle(center, radius, color)
	draw_circle(center + Vector2(0, radius * 0.18), radius * 0.78, color.darkened(0.06))
	draw_circle(center + Vector2(-radius * 0.32, -radius * 0.38), radius * 0.34, Color(1, 1, 1, 0.5))
	draw_circle(center + Vector2(-radius * 0.5, -radius * 0.55), radius * 0.14, Color(1, 1, 1, 0.9))


func _draw_snake() -> void:
	var body := world.player
	var t := world.step_progress()
	var count := body.cells.size()
	var alpha := 1.0
	if world.ghost:
		alpha = 0.5
	if world.invuln > 0.0 and int(time * 16.0) % 2 == 0:
		alpha *= 0.45
	if _pattern == "faded":
		alpha *= 0.8
	var run_points := PackedVector2Array()
	var run_colors := PackedColorArray()
	var glow_colors := PackedColorArray()
	var previous := Vector2.ZERO
	for i in count:
		var point := Config.cell_center(body.visual_pos(i, t))
		if i > 0 and point.distance_squared_to(previous) > pow(Config.CELL * 1.8, 2.0):
			_flush_run(run_points, run_colors, glow_colors)
			run_points = PackedVector2Array()
			run_colors = PackedColorArray()
			glow_colors = PackedColorArray()
		var along := float(i) / maxf(1.0, count - 1.0)
		var color := _body_a.lerp(_body_b, along)
		if _pattern == "flicker":
			color = color.lerp(Color(1.0, 0.9, 0.3), 0.25 * (0.5 + 0.5 * sin(time * 12.0 - i * 0.7)))
		color.a = alpha
		run_points.append(point)
		run_colors.append(color)
		glow_colors.append(Color(_glow, 0.09 * alpha))
		previous = point
	_flush_run(run_points, run_colors, glow_colors)
	_draw_snake_details(body, t, alpha)
	_draw_head(body, t, alpha)


func _flush_run(points: PackedVector2Array, colors: PackedColorArray, glow_colors: PackedColorArray) -> void:
	if points.size() < 2:
		if points.size() == 1:
			draw_circle(points[0], 12.0, colors[0])
		return
	# round the turns like a real snake bending (the straight parts stay straight)
	var smoothed := Gfx.smooth_path(points, colors, 3)
	var smooth_glow: PackedColorArray = Gfx.smooth_path(points, glow_colors, 3)[1]
	points = smoothed[0]
	colors = smoothed[1]
	glow_colors = smooth_glow
	if Gfx.candy:
		var outline_colors := PackedColorArray()
		for color in colors:
			outline_colors.append(Color(0.03, 0.1, 0.2, 0.8 * color.a))
		draw_polyline_colors(points, outline_colors, 34.0)
	if Gfx.glowing():
		draw_polyline_colors(points, glow_colors, 44.0)
		draw_polyline_colors(points, glow_colors, 34.0)
	draw_polyline_colors(points, colors, 26.0, Gfx.antialias)
	var shine := PackedVector2Array()
	var shade := PackedVector2Array()
	for point in points:
		shine.append(point + Vector2(-3.5, -5.0))
		shade.append(point + Vector2(2.5, 5.0))
	if Gfx.candy:
		draw_polyline(shade, Color(0.0, 0.1, 0.4, 0.22), 9.0, true)  # a soft darker belly
		draw_polyline(shine, Color(1, 1, 1, 0.5), 7.0, true)         # a glossy jelly highlight
	else:
		draw_polyline(shine, Color(1, 1, 1, 0.20), 6.0, true)
	_draw_tail_cap(points, colors[colors.size() - 1])


## The tail end: a half circle that continues the body like the end of a cylinder (not a separate ball).
func _draw_tail_cap(points: PackedVector2Array, color: Color) -> void:
	var tip := points[points.size() - 1]
	var direction := (tip - points[maxi(0, points.size() - 4)]).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.DOWN
	var start_angle := direction.angle() - PI * 0.5
	if Gfx.candy:
		draw_colored_polygon(_half_disc(tip, 17.0, start_angle), Color(0.03, 0.1, 0.2, 0.8 * color.a))
	draw_colored_polygon(_half_disc(tip, 13.0, start_angle), color)
	if Gfx.candy:
		# keep the jelly highlight running round the end
		draw_arc(tip + Vector2(-3.5, -5.0), 6.0, start_angle + 0.2, start_angle + PI * 0.7, 6, Color(1, 1, 1, 0.35), 4.0, true)


static func _half_disc(center: Vector2, radius: float, start_angle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		points.append(center + Vector2.from_angle(start_angle + PI * i / 12.0) * radius)
	return points


func _draw_snake_details(body: SnakeBody, t: float, alpha: float) -> void:
	if _pattern == "plain" or _pattern == "faded" or _pattern == "flicker":
		return
	for i in range(2, body.cells.size()):
		var pos := Config.cell_center(body.visual_pos(i, t))
		match _pattern:
			"stars":
				if i % 3 == 0:
					var twinkle := 0.5 + 0.5 * sin(time * 6.0 + i)
					draw_circle(pos, 2.0 + twinkle * 1.5, Color(1, 1, 1, alpha * (0.4 + 0.6 * twinkle)))
			"plates":
				if i % 2 == 0:
					draw_rect(Rect2(pos - Vector2(7, 7), Vector2(14, 14)), Color(0.1, 0.16, 0.24, 0.55 * alpha))
					draw_rect(Rect2(pos - Vector2(2.5, 2.5), Vector2(5, 5)), Color(Config.CYAN, alpha))
			"bands":
				if i % 3 == 0:
					draw_circle(pos, 8.5, Color(1.0, 0.82, 0.3, 0.9 * alpha))
			"helix":
				var ahead := Config.cell_center(body.visual_pos(i - 1, t))
				var behind := Config.cell_center(body.visual_pos(mini(i + 1, body.cells.size() - 1), t))
				var perp := (ahead - behind).normalized().orthogonal()
				var swing := sin(i * 0.9 - time * 4.0) * 7.0
				draw_circle(pos + perp * swing, 3.4, Color(DS.ACCENT, alpha))
				draw_circle(pos - perp * swing, 3.4, Color(DS.PRIMARY, alpha))
				if i % 3 == 0:
					draw_line(pos + perp * swing, pos - perp * swing, Color(1, 1, 1, 0.4 * alpha), 1.5)


func _draw_head(body: SnakeBody, t: float, alpha: float) -> void:
	var center := Config.cell_center(body.visual_pos(0, t))
	var forward := Vector2(body.last_move)
	var side := forward.orthogonal()
	var head_color := Color(_head_color.lerp(_body_a, 0.3), alpha)
	var snake_color := GameData.color_of(world.snake_def, "color")
	if Gfx.candy:
		draw_circle(center + Vector2(0, 1.5), 18.0, Color(0.03, 0.1, 0.2, 0.8 * alpha))
	Gfx.glow_circle(self, center, 15.0, head_color, 0.3 * alpha)
	if world.snake_def.get("id", "basic") != "basic":
		Gfx.ring(self, center, 16.5, Color(snake_color, 0.9 * alpha), 2.5)
	_draw_face(center, forward, side, alpha)
	if world.shield_up:
		Gfx.ring(self, center, 22.0 + sin(time * 8.0) * 1.5, Color(Config.CYAN, 0.9), 3.0)
		draw_circle(center, 22.0, Color(Config.CYAN, 0.1))
	if world.charges > 0:
		var gold := Color("#ffd75e")
		for i in world.charges:
			var angle := time * 4.0 + i * TAU / world.charges
			draw_circle(center + Vector2.from_angle(angle) * 22.0, 3.5, gold)
		Gfx.ring(self, center, 19.0, Color(gold, 0.45), 2.0)
	if world.ramming:
		for i in 3:
			var offset := -forward * (22.0 + i * 9.0) + side * (i - 1) * 7.0
			draw_line(center + offset, center + offset - forward * 10.0, Color(Config.YELLOW, 0.6 - i * 0.15), 3.0)


## Big shiny eyes that blink, pink cheeks, and an open happy mouth right after eating.
func _draw_face(center: Vector2, forward: Vector2, side: Vector2, alpha: float) -> void:
	var dark := Color(0.08, 0.05, 0.16, alpha)
	var blink := fposmod(time, 3.4) < 0.12
	for eye_side: float in [-1.0, 1.0]:
		var eye := center + forward * 3.5 + side * 7.0 * eye_side
		draw_circle(center + forward * -1.0 + side * 12.0 * eye_side, 3.4, Color(1.0, 0.55, 0.75, 0.5 * alpha))
		if blink:
			draw_line(eye - side * 4.5, eye + side * 4.5, dark, 2.2, true)
			continue
		draw_circle(eye, 5.8, Color(1, 1, 1, alpha))
		var pupil := eye + forward * 2.0
		draw_circle(pupil, 3.4, dark)
		draw_circle(pupil + Vector2(-1.1, -1.3), 1.2, Color(1, 1, 1, alpha))
	var mouth := center + forward * 10.0
	if _happy > 0.0:
		draw_circle(mouth, 3.8, Color(0.55, 0.08, 0.25, alpha))
		draw_circle(mouth + forward * 1.2, 1.9, Color(1.0, 0.45, 0.6, alpha))
	else:
		draw_circle(mouth, 1.4, dark)


func _draw_popups() -> void:
	for popup in _popups:
		var age: float = popup["age"]
		var fade := 1.0 - age / 0.9
		var pos: Vector2 = popup["pos"] + Vector2(0, -age * 38.0)
		var text: String = popup["text"]
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		pos.x = clampf(pos.x - width * 0.5, 4.0, Config.ARENA_SIZE.x - width - 4.0)
		var color: Color = popup["color"]
		color.a = fade
		draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, fade * 0.8))
		draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)
