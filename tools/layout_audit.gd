extends Node
## Responsive layout audit. Runs the real game scenes inside a SubViewport that behaves like a phone/tablet window (the
## project's own stretch rules: canvas_items + expand, 720 x 1280), with simulated system insets (cut-out, status bar,
## gesture strip, three-button navigation bar) and a simulated banner ad, and checks every screen:
##   - interactive controls are fully on screen, inside the safe area and not hidden behind the banner
##   - no two interactive controls overlap
##   - touch targets are big enough (reported in dp)
##   - text is not cut off and stays on screen
##   - gameplay: board inside the free space, never overlapping the controls, HUD pieces do not overlap, pause reachable
##
##   godot --headless --path . res://tools/layout_audit.tscn            (all cases)
##   AUDIT_CASES=3,7 godot --headless --path . res://tools/layout_audit.tscn   (a few cases, by number)
## Prints one line per problem and "LAYOUT RESULT: OK" / "FAILED". It checks layout geometry only: it cannot prove how
## a real device's system bars or the real ad SDK behave (see README, "Responsive layout").

const MIN_TARGET_DP := 44.0
const WARN_TARGET_DP := 47.5

## name, window px (w, h), density (px per dp), insets px (left, top, right, bottom), banner height in dp (0 = no ad)
const CASES: Array[Dictionary] = [
	{"n": "small 360x640 gesture + banner", "w": 720, "h": 1280, "d": 2.0, "i": [0, 48, 0, 0], "b": 56.0},
	{"n": "small 360x640 3-button + banner", "w": 720, "h": 1280, "d": 2.0, "i": [0, 48, 0, 96], "b": 56.0},
	{"n": "small 360x640 no ad", "w": 720, "h": 1280, "d": 2.0, "i": [0, 48, 0, 0], "b": 0.0},
	{"n": "compact 360x720 3-button + banner", "w": 720, "h": 1440, "d": 2.0, "i": [0, 48, 0, 96], "b": 56.0},
	{"n": "common 360x800 gesture + banner", "w": 720, "h": 1600, "d": 2.0, "i": [0, 48, 0, 0], "b": 56.0},
	{"n": "common 393x873 3-button + banner", "w": 1080, "h": 2400, "d": 2.75, "i": [0, 66, 0, 132], "b": 60.0},
	{"n": "large 412x915 gesture + adaptive banner", "w": 1080, "h": 2400, "d": 2.625, "i": [0, 80, 0, 0], "b": 60.0},
	{"n": "tall 360x780 3-button + banner", "w": 720, "h": 1560, "d": 2.0, "i": [0, 48, 0, 96], "b": 56.0},
	{"n": "20:9 1080x2400 punch-hole + banner", "w": 1080, "h": 2400, "d": 2.625, "i": [0, 136, 0, 0], "b": 60.0},
	{"n": "19.5:9 390x844 notch + 3-button", "w": 1170, "h": 2532, "d": 3.0, "i": [0, 141, 0, 126], "b": 60.0},
	{"n": "21:9 1080x2520 gesture + banner", "w": 1080, "h": 2520, "d": 2.75, "i": [0, 96, 0, 0], "b": 60.0},
	{"n": "foldable inner 1768x2208 + banner", "w": 1768, "h": 2208, "d": 2.0, "i": [0, 60, 0, 48], "b": 90.0},
	{"n": "tablet 800x1280 + banner", "w": 800, "h": 1280, "d": 1.33, "i": [0, 32, 0, 0], "b": 90.0},
	{"n": "large tablet 1200x1920 + banner", "w": 1200, "h": 1920, "d": 1.5, "i": [0, 36, 0, 0], "b": 90.0},
	{"n": "tablet landscape 1280x800", "w": 1920, "h": 1200, "d": 1.5, "i": [0, 36, 0, 0], "b": 90.0},
	{"n": "large tablet landscape 1920x1200", "w": 2880, "h": 1800, "d": 1.5, "i": [0, 36, 0, 0], "b": 90.0},
	{"n": "low-density 320x480 no ad", "w": 480, "h": 800, "d": 1.5, "i": [0, 36, 0, 0], "b": 0.0},
	{"n": "huge density 360x800 @4 + banner", "w": 1440, "h": 3200, "d": 4.0, "i": [0, 96, 0, 64], "b": 56.0},
]

var _fails := 0
var _warns := 0
var _checked_cases := 0
var _results: Array[String] = []
var _unit_per_dp := 1.0
var _case_name := ""
var _small_targets: Dictionary = {}


func _ready() -> void:
	Save.data = Save.defaults()
	Save.profile["level"] = 14
	Save.profile["coins"] = 640
	Save.profile["runs"] = 12
	StreakManager.popup_shown = true
	var wanted: Array[int] = []
	var env := OS.get_environment("AUDIT_CASES")
	if env != "":
		for part in env.split(","):
			wanted.append(int(part))
	for index in CASES.size():
		if wanted.is_empty() or (index + 1) in wanted:
			await _run_case(index + 1, CASES[index])
	_report()


func _report() -> void:
	print("")
	if not _small_targets.is_empty():
		print("--- touch targets smaller than %d dp (warnings, worst case seen):" % int(WARN_TARGET_DP))
		for key: String in _small_targets:
			print("  ", key, "  ->  ", _small_targets[key])
	print("--- %d cases, %d FAIL, %d warnings" % [_checked_cases, _fails, _warns])
	print("LAYOUT RESULT: ", "OK" if _fails == 0 else "FAILED")
	get_tree().quit(0 if _fails == 0 else 1)


# --- one device ------------------------------------------------------------------------------

func _run_case(number: int, device: Dictionary) -> void:
	_case_name = "#%d %s" % [number, device["n"]]
	var window := Vector2(device["w"], device["h"])
	var canvas := SafeArea.canvas_size_for(window)
	var to_units := canvas.x / window.x
	_unit_per_dp = float(device["d"]) * to_units
	DS.TOUCH_MIN = clampf(48.0 * _unit_per_dp, DS.TOUCH_MIN_BASE, DS.TOUCH_MIN_MAX)
	DS.units_per_dp_now = _unit_per_dp
	var raw: Array = device["i"]
	SafeArea.test_insets = Vector4(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3])) * to_units
	Ads.test_banner_space = float(device["b"]) * _unit_per_dp
	print("== ", _case_name, "  canvas=", canvas.round(), "  1 dp = %.2f units" % _unit_per_dp, "  insets=", SafeArea.test_insets, "  banner=%d units" % int(Ads.test_banner_space))
	_checked_cases += 1
	var holder := SubViewport.new()
	holder.size = Vector2i(window)
	holder.size_2d_override = Vector2i(canvas.round())
	holder.size_2d_override_stretch = true
	holder.disable_3d = true
	holder.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(holder)
	var main: Control = load("res://scenes/main/main.tscn").instantiate()
	holder.add_child(main)
	await _frames(20)
	# the game measured the (small) test window when it started; use the simulated phone's numbers instead
	DS.TOUCH_MIN = clampf(48.0 * _unit_per_dp, DS.TOUCH_MIN_BASE, DS.TOUCH_MIN_MAX)
	DS.units_per_dp_now = _unit_per_dp
	for screen: StringName in [&"menu", &"help", &"modes", &"snakes", &"skills", &"missions", &"collection", &"store", &"settings"]:
		main.go(screen, {})
		await _frames(40)
		_check_tree(main, str(screen), holder, false)
		var scroll := _find_scroll(main._current)
		if scroll != null:
			scroll.scroll_vertical = 100000
			await _frames(6)
			_check_tree(main, "%s (scrolled to end)" % screen, holder, false)
	main.go(&"menu", {})
	await _frames(40)
	var daily := DailyRewardPanel.open(main._current)
	await _frames(30)
	_check_tree(daily, "daily gift popup", holder, true)
	daily.queue_free()
	var erase := ResetConfirmPanel.open(main._current, func() -> void: pass)
	await _frames(30)
	_check_tree(erase, "erase popup", holder, true)
	erase.queue_free()
	for control_style in [0, 1, 2]:
		Save.settings["control"] = control_style
		await _check_game(main, holder, control_style)
	holder.queue_free()
	await _frames(5)


func _check_game(main: Control, holder: SubViewport, control_style: int) -> void:
	var label := "game (%s)" % ["swipe", "arrows", "both"][control_style]
	main.go(&"play", {"mode": "boss_rush"})
	var game: Game = null
	for i in 90:
		await get_tree().process_frame
		game = main._current as Game
		if game != null and game.world != null and game._touch != null:
			break
	if game == null or game.world == null:
		_fail(label, "the game scene did not start")
		return
	for id in [&"dash", &"dash", &"ghost", &"teleport", &"flame", &"bomb", &"freeze", &"shield"]:
		game.world.abilities.grant(id)  # a full bar (more tiles than fit), so the audit sees the real thing
	await _frames(40)
	if Ads.banner_space(game) != 0.0 or Ads.test_banner_space < 0.0:
		_fail(label, "the game screen must not reserve any banner space (got %.1f)" % Ads.banner_space(game))
	_check_gameplay_layout(game, holder, label)
	_check_tree(game, label, holder, false)
	if control_style == 2:
		game._set_paused(true)
		await _frames(30)
		_check_tree(game, "pause menu", holder, true)
		game._set_paused(false)
		game.world.invuln = 0.0
		game.world.abilities.clear_active()
		game.world.player_hit(&"test")
		await _frames(60)
		_check_tree(game, "revive panel", holder, true)
		game.world.revives_used = 3
		game._decline_revive()
		await _frames(150)
		_check_tree(game, "result screen", holder, true)
	main.go(&"menu", {})
	await _frames(30)


# --- gameplay geometry ---------------------------------------------------------------------------

func _check_gameplay_layout(game: Game, holder: SubViewport, label: String) -> void:
	var view := holder.get_visible_rect()
	var inset: Vector4 = SafeArea.test_insets
	var banner := Ads.banner_space(game)
	var arena := Rect2(game._arena_base, Config.ARENA_SIZE * game._arena_scale)
	var usable := Rect2(inset.x, inset.y, view.size.x - inset.x - inset.z, view.size.y - inset.y - SafeArea.bottom(game) - banner)
	if not usable.grow(1.0).encloses(arena):
		_fail(label, "board %s is outside the usable area %s" % [_r(arena), _r(usable)])
	var hud_bottom: float = game._hud.bottom_edge()
	if arena.position.y < hud_bottom - 1.0:
		_fail(label, "board (top %d) runs under the HUD (bottom %d)" % [int(arena.position.y), int(hud_bottom)])
	var touch: TouchControls = game._touch
	var zones := _control_zones(touch, game)
	for zone_name: String in zones:
		var zone: Rect2 = zones[zone_name]
		if zone.intersects(arena.grow(-1.0)):
			_fail(label, "%s %s overlaps the board %s" % [zone_name, _r(zone), _r(arena)])
		if not usable.grow(1.0).encloses(zone):
			_fail(label, "%s %s leaves the usable area %s" % [zone_name, _r(zone), _r(usable)])
		# Android's back gesture works along the left and right edges (about 24 dp wide): no control may sit in it
		var edge_band := 24.0 * _unit_per_dp
		if zone.position.x < inset.x + edge_band - 1.0 or zone.end.x > view.size.x - inset.z - edge_band + 1.0:
			_fail(label, "%s %s is inside the side-edge gesture strip (%d dp)" % [zone_name, _r(zone), 24])
		if banner > 0.0 and zone.end.y > view.size.y - SafeArea.bottom(game) - banner - 8.0:
			_fail(label, "%s %s sits too close to the banner" % [zone_name, _r(zone)])
		var smallest := minf(zone.size.x, zone.size.y) / _unit_per_dp
		if smallest < MIN_TARGET_DP:
			_fail(label, "%s is only %.0f dp wide (minimum %d)" % [zone_name, smallest, int(MIN_TARGET_DP)])
		elif smallest < WARN_TARGET_DP:
			_note_small("%s [%s]" % [zone_name, label], smallest)
	var names: Array = zones.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			if str(names[i]).begins_with("arrow") and str(names[j]).begins_with("arrow"):
				continue
			if str(names[i]).begins_with("skill") and str(names[j]).begins_with("skill"):
				continue  # a tile lives inside the bar
			if (zones[names[i]] as Rect2).grow(-1.0).intersects(zones[names[j]]):
				_fail(label, "controls overlap: %s and %s" % [names[i], names[j]])
	if touch.show_dpad:
		# neighbouring keys are rounded squares: the visible gap between two corners must stay clear
		var gap := sqrt(2.0) * (TouchControls.key_step() - (TouchControls.key_size() * 0.5 - 32.0) * 2.0) - 64.0
		if gap < 8.0:
			_fail(label, "arrow keys are only %.1f units apart at the corners (need 8)" % gap)
	# HUD pieces next to each other
	var hud_rects: Dictionary = {}
	for child in game._hud._root.get_children():
		for sub in child.get_children():
			if sub is Control and (sub as Control).is_visible_in_tree() and (sub as Control).get_global_rect().size.x > 4.0:
				hud_rects["%s" % sub.name + str(sub.get_instance_id() % 1000)] = (sub as Control).get_global_rect()
	var keys: Array = hud_rects.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Rect2 = hud_rects[keys[i]]
			var b: Rect2 = hud_rects[keys[j]]
			if a.grow(-2.0).intersects(b.grow(-2.0)) and not a.encloses(b) and not b.encloses(a):
				_fail(label, "HUD pieces overlap: %s and %s" % [_r(a), _r(b)])
	var pause: Button = game._hud._pause_button
	var pause_rect := pause.get_global_rect()
	if not usable.grow(1.0).encloses(pause_rect):
		_fail(label, "pause button %s is outside the usable area" % _r(pause_rect))
	var pause_dp := minf(pause_rect.size.x, pause_rect.size.y) / _unit_per_dp
	if pause_dp < MIN_TARGET_DP:
		_fail(label, "pause button is only %.0f dp" % pause_dp)
	elif pause_dp < WARN_TARGET_DP:
		_note_small("pause button [%s]" % label, pause_dp)


## The touch regions the game really uses (the same numbers hit_test() uses), as rects in canvas units.
func _control_zones(touch: TouchControls, game: Game) -> Dictionary:
	var zones := {}
	var powerups := bool(game.world.mode.get("powerups", false))
	if powerups:
		zones["skill bar"] = Rect2(touch.bar.position, touch.bar.size)
		# every tile is a touch target on its own, so it must be big enough too
		zones["skill tile"] = Rect2(touch.bar.position + Vector2(SkillBar.SIDE, SkillBar.PAD), Vector2(touch.bar.tile, touch.bar.tile))
	if not game.world.abilities.special.is_empty():
		zones["special button"] = Rect2(touch._special_center - Vector2.ONE * touch._special * 0.5, Vector2.ONE * touch._special)
	if touch.show_dpad:
		for dir in Config.DIRS:
			var d := Vector2(dir)
			zones["arrow %s" % dir] = Rect2(touch._dpad_center + d * TouchControls.key_step() - Vector2.ONE * TouchControls.key_size() * 0.5, Vector2.ONE * TouchControls.key_size())
	return zones


# --- generic tree checks ------------------------------------------------------------------------------

## Waits `count` frames' worth of real time (1 frame = 1/60 s): animations are time-based and headless runs frames fast.
func _frames(count: int) -> void:
	await get_tree().create_timer(count / 60.0).timeout
	await get_tree().process_frame


func _find_scroll(root: Node) -> ScrollContainer:
	if root is ScrollContainer and (root as ScrollContainer).is_visible_in_tree():
		return root
	for child in root.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null


func _check_tree(root: Node, screen: String, holder: SubViewport, is_overlay: bool) -> void:
	var view := holder.get_visible_rect()
	var inset: Vector4 = SafeArea.test_insets
	var banner := Ads.banner_space(root as CanvasItem)  # the real rule: only banner screens (the menu) reserve space
	var safe := Rect2(inset.x, inset.y, view.size.x - inset.x - inset.z, view.size.y - inset.y - SafeArea.bottom(root as CanvasItem) - banner)
	var interactive: Array[Dictionary] = []
	_collect(root, interactive, view)
	for entry in interactive:
		var rect: Rect2 = entry["rect"]
		var node: Control = entry["node"]
		var shown: String = entry["text"]
		var where := "%s: \"%s\"" % [screen, shown]
		if not view.grow(1.5).encloses(rect):
			_fail(_case_name, "%s: button %s is not fully on screen %s" % [where, _r(rect), view.size])
			continue
		if not safe.grow(1.5).encloses(rect) and not is_overlay_background(node):
			_fail(_case_name, "%s: button %s is in a system area (outside %s)" % [where, _r(rect), _r(safe)])
		var full_rect := node.get_global_rect()
		var smallest := minf(rect.size.x, rect.size.y) / _unit_per_dp
		if rect.size.y < full_rect.size.y - 1.0 or rect.size.x < full_rect.size.x - 1.0:
			continue  # only partly scrolled into view: its real size is judged when it is fully visible
		if smallest < MIN_TARGET_DP:
			_fail(_case_name, "%s: touch target is only %.0f dp (%s)" % [where, smallest, _r(Rect2(Vector2.ZERO, rect.size))])
		elif smallest < WARN_TARGET_DP:
			_note_small(where, smallest)
	for i in interactive.size():
		for j in range(i + 1, interactive.size()):
			var a: Rect2 = interactive[i]["rect"]
			var b: Rect2 = interactive[j]["rect"]
			if _related(interactive[i]["node"], interactive[j]["node"]):
				continue
			var overlap := a.intersection(b)
			if overlap.size.x > 3.0 and overlap.size.y > 3.0:
				_fail(_case_name, "%s: buttons \"%s\" and \"%s\" overlap by %s" % [screen, interactive[i]["text"], interactive[j]["text"], overlap.size.round()])
	_check_text(root, screen, view)


static func is_overlay_background(_node: Control) -> bool:
	return false


func _related(a: Node, b: Node) -> bool:
	return a.is_ancestor_of(b) or b.is_ancestor_of(a)


func _collect(node: Node, into: Array[Dictionary], view: Rect2) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is BaseButton and (node as Control).is_visible_in_tree() and not (node as BaseButton).disabled and (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		var control := node as Control
		var rect := control.get_global_rect()
		var clip := _scroll_clip(control)
		if clip.size.x > 0.0:
			rect = rect.intersection(clip)
		if rect.size.x > 1.0 and rect.size.y > 1.0 and (rect.position.x < view.end.x and rect.position.y < view.end.y) and not _hidden_by_transform(control):
			var caption := (node as Button).text if node is Button else str(node.name)
			if caption == "":
				caption = _first_label_text(node)
			if caption == "":
				caption = "%s at (%d, %d)" % [node.get_script().get_global_name() if node.get_script() != null and node.get_script().get_global_name() != &"" else node.get_class(), int(rect.position.x), int(rect.position.y)]
			into.append({"rect": rect, "node": control, "text": caption.replace("\n", " ").left(28)})
	for child in node.get_children():
		_collect(child, into, view)


func _first_label_text(node: Node) -> String:
	for child in node.get_children():
		if child is Label and (child as Label).text != "":
			return (child as Label).text
		var inner := _first_label_text(child)
		if inner != "":
			return inner
	return ""


func _hidden_by_transform(control: Control) -> bool:
	return control.modulate.a < 0.05 or control.scale.x < 0.05


## The visible part of the nearest scroll container above `control` (so scrolled-away rows are ignored).
func _scroll_clip(control: Control) -> Rect2:
	var current := control.get_parent()
	while current != null:
		if current is ScrollContainer:
			return (current as ScrollContainer).get_global_rect()
		current = current.get_parent()
	return Rect2()


func _check_text(root: Node, screen: String, view: Rect2) -> void:
	for node in _all_labels(root):
		var label := node as Label
		if label.text.strip_edges() == "" or not label.is_visible_in_tree() or label.modulate.a < 0.05:
			continue
		var rect := label.get_global_rect()
		var clip := _scroll_clip(label)
		if clip.size.x > 0.0:
			rect = rect.intersection(clip)
			if rect.size.x < 1.0 or rect.size.y < 1.0:
				continue
		if rect.position.x < -1.5 or rect.end.x > view.end.x + 1.5:
			_fail(_case_name, "%s: text \"%s\" leaves the screen horizontally (%s)" % [screen, label.text.left(30).replace("\n", " "), _r(rect)])
			continue
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF and label.clip_text == false:
			var font := label.get_theme_font("font")
			var font_size := label.get_theme_font_size("font_size")
			var needed := font.get_string_size(label.text.split("\n")[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if needed > label.size.x + 3.0 and label.size.x > 0.0 and label.get_parent() is Container and not _grows_with_parent(label):
				_fail(_case_name, "%s: text \"%s\" is wider (%d) than its box (%d)" % [screen, label.text.left(30).replace("\n", " "), int(needed), int(label.size.x)])


func _grows_with_parent(label: Label) -> bool:
	return label.size_flags_horizontal & Control.SIZE_EXPAND != 0 and label.get_parent() is BoxContainer and false


func _all_labels(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	if node is Label:
		out.append(node)
	for child in node.get_children():
		out.append_array(_all_labels(child))
	return out


static func _r(rect: Rect2) -> String:
	return "(%d, %d, %d x %d)" % [int(rect.position.x), int(rect.position.y), int(rect.size.x), int(rect.size.y)]


func _fail(where: String, what: String) -> void:
	_fails += 1
	var line := "FAIL [%s] %s" % [where, what]
	if line in _results:
		_fails -= 1
		return
	_results.append(line)
	print(line)


func _note_small(where: String, dp: float) -> void:
	var key := where
	if _small_targets.has(key):
		_small_targets[key] = minf(float(_small_targets[key].trim_suffix(" dp")) if _small_targets[key] is String else float(_small_targets[key]), dp)
	else:
		_warns += 1
		_small_targets[key] = dp
