extends Node
## Finds text that is hard to read. For every screen it takes a screenshot, then for each visible Label and Button
## compares the text colour with the colour found behind it (the screenshot pixels around the text). Text with a
## dark outline counts as readable on its own. Prints one line per problem and a summary.
##
##   godot --path . res://tools/contrast_check.tscn --resolution 540x1200      (needs a window, not --headless)

const MIN_RATIO := 3.0

var _main: Control
var _problems: Array[String] = []
var _checked := 0
var _seen: Dictionary = {}


func _ready() -> void:
	Save.data = Save.defaults()
	Save.profile["level"] = 14
	Save.profile["coins"] = 640
	Save.profile["runs"] = 12
	Save.data["selected_mode"] = "boss_rush"
	StreakManager.popup_shown = true
	_main = load("res://scenes/main/main.tscn").instantiate()
	add_child(_main)
	_tour.call_deferred()


func _tour() -> void:
	await get_tree().create_timer(1.2).timeout
	for screen: StringName in [&"menu", &"help", &"modes", &"snakes", &"skills", &"missions", &"collection", &"store", &"settings"]:
		_main.go(screen, {})
		await get_tree().create_timer(1.4).timeout
		await _check_screen(str(screen))
		var scroll := _find_scroll(_main._current)
		if scroll != null:
			var step := maxf(200.0, scroll.size.y * 0.8)
			var limit := int(scroll.get_v_scroll_bar().max_value)
			var position := step
			while position < limit + step:
				scroll.scroll_vertical = int(position)
				await get_tree().create_timer(0.25).timeout
				await _check_screen("%s @%d" % [screen, int(position)])
				position += step
	# popups
	_main.go(&"menu", {})
	await get_tree().create_timer(1.2).timeout
	var daily := DailyRewardPanel.open(_main._current)
	await get_tree().create_timer(1.0).timeout
	await _check_screen("daily gift popup", daily)
	daily.queue_free()
	var erase := ResetConfirmPanel.open(_main._current, func() -> void: pass)
	await get_tree().create_timer(1.0).timeout
	await _check_screen("erase popup", erase)
	erase.queue_free()
	# gameplay
	_main.go(&"play", {"mode": "survival"})
	var game: Game = null
	while game == null or game.world == null:
		await get_tree().process_frame
		game = _main._current as Game
	await get_tree().create_timer(1.5).timeout
	await _check_screen("game start")
	var bot := Bot.new()
	var elapsed := 0.0
	while elapsed < 8.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		if game.state == Game.State.PAUSED:
			game._set_paused(false)
		if game.world.alive and game.state == Game.State.PLAYING:
			game.world.invuln = maxf(game.world.invuln, 5.0)
			bot.think(game.world)
	await _check_screen("playing")
	game._set_paused(true)
	await get_tree().create_timer(0.6).timeout
	await _check_screen("pause")
	game._set_paused(false)
	game.world.invuln = 0.0
	game.world.abilities.clear_active()
	game.world.player_hit(&"test")
	await get_tree().create_timer(3.5).timeout
	await _check_screen("revive")
	game.world.revives_used = 3
	game._decline_revive()
	await get_tree().create_timer(4.5).timeout
	await _check_screen("result")
	print("--- checked %d texts, %d hard to read" % [_checked, _problems.size()])
	for line in _problems:
		print(line)
	print("CONTRAST RESULT: ", "OK" if _problems.is_empty() else "PROBLEMS")
	get_tree().quit()


func _find_scroll(root: Node) -> ScrollContainer:
	if root is ScrollContainer and (root as ScrollContainer).is_visible_in_tree():
		return root
	for child in root.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null


func _check_screen(label: String, root: Node = null) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_walk(root if root != null else _main, image, label)


func _walk(node: Node, image: Image, screen: String) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is Label and (node as Label).text.strip_edges() != "":
		_check_text(node as Label, (node as Label).text, (node as Label).get_theme_color("font_color"),
				(node as Label).get_theme_color("font_outline_color"), (node as Label).get_theme_constant("outline_size"),
				(node as Label).get_theme_font_size("font_size"), image, screen)
	elif node is Button and (node as Button).text.strip_edges() != "":
		var button := node as Button
		var color := button.get_theme_color("font_disabled_color" if button.disabled else "font_color")
		_check_text(button, button.text, color, button.get_theme_color("font_outline_color"),
				button.get_theme_constant("outline_size"), button.get_theme_font_size("font_size"), image, screen)
	for child in node.get_children():
		_walk(child, image, screen)


func _check_text(control: Control, text: String, color: Color, outline: Color, outline_size: int, font_size: int, image: Image, screen: String) -> void:
	var to_pixels := control.get_viewport().get_final_transform() * control.get_global_transform_with_canvas()
	var a := to_pixels * Vector2.ZERO
	var b := to_pixels * control.size
	var rect := Rect2(a, b - a).abs()
	# only the part that is on screen and not scrolled away
	var scroll := _scroll_ancestor(control)
	if scroll != null:
		var scroll_to_pixels := scroll.get_viewport().get_final_transform() * scroll.get_global_transform_with_canvas()
		var sa := scroll_to_pixels * Vector2.ZERO
		var sb := scroll_to_pixels * scroll.size
		rect = rect.intersection(Rect2(sa, sb - sa).abs())
	rect = rect.intersection(Rect2(Vector2.ZERO, Vector2(image.get_size())))
	if rect.size.x < 6.0 or rect.size.y < 6.0:
		return
	var key := "%s|%s|%s" % [screen, text, str(rect.position.round())]
	if _seen.has(key):
		return
	_seen[key] = true
	var background := _background_behind(image, rect, color, outline if outline_size > 0 else Color(0, 0, 0, 0))
	if background.a < 0.5:
		return
	_checked += 1
	var ratio := _contrast(color, background)
	var outlined := outline_size >= 2 and _contrast(outline, background) >= 2.0 and _contrast(color, outline) >= 2.5
	if ratio < MIN_RATIO and not outlined:
		_problems.append("[%s] \"%s\" (%dpx) text %s on %s = %.1f:1" % [screen, text.replace("\n", " ").left(40), font_size, color.to_html(false), background.to_html(false), ratio])


func _scroll_ancestor(node: Node) -> ScrollContainer:
	var current := node.get_parent()
	while current != null:
		if current is ScrollContainer:
			return current
		current = current.get_parent()
	return null


## The colour behind the text: the average of the pixels in the box that are neither text nor outline coloured.
func _background_behind(image: Image, rect: Rect2, text_color: Color, outline: Color) -> Color:
	var sum := Vector3.ZERO
	var count := 0
	var step := maxi(1, int(minf(rect.size.x, rect.size.y) / 8.0))
	var y := int(rect.position.y)
	while y < int(rect.end.y):
		var x := int(rect.position.x)
		while x < int(rect.end.x):
			var pixel := image.get_pixel(x, y)
			if _distance(pixel, text_color) > 0.12 and (outline.a == 0.0 or _distance(pixel, outline) > 0.12):
				sum += Vector3(pixel.r, pixel.g, pixel.b)
				count += 1
			x += step
		y += step
	if count == 0:
		return Color(0, 0, 0, 0)
	return Color(sum.x / count, sum.y / count, sum.z / count, 1.0)


static func _distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


static func _luminance(color: Color) -> float:
	var channels: Array[float] = []
	for value in [color.r, color.g, color.b]:
		channels.append(value / 12.92 if value <= 0.03928 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


static func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
