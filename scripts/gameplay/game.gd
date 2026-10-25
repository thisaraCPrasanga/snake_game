class_name Game
extends Control
## One run of the game: owns the world, renders it, and hosts HUD / pause / game over.

signal exit_requested(action: StringName)

enum State { READY, PLAYING, PAUSED, DYING, REVIVE, AD, OVER }

var world: GameWorld
var mode: Dictionary = {}
var state := State.READY

var _backdrop: Backdrop
var _arena_root: Node2D
var _arena: ArenaView
var _darkness: ColorRect
var _darkness_material: ShaderMaterial
var _hud: HUD
var _touch: TouchControls
var _input: InputController
var _flash: ColorRect
var _banner: ShiftBanner
var _edge: EdgeGlow
var _countdown: Label
## Tools set this to preview the phone version of the controls hint on a PC.
static var preview_mobile_hint := false
var _hint: Control
var _pause_menu: PauseMenu
var _over_panel: ResultPanel
var _override_card: PanelContainer
var _override_shift: Shift
var _revive_panel: RevivePanel
var _boss_guide: BossGuidePanel

var _shake := 0.0
var _punch := 0.0
var _edge_target := 0.0
var _level_before := 1
var _progress_before := 0.0
var _arena_base := Vector2.ZERO
var _dying_timer := 0.0
var _countdown_token := 0
var _best := 0
var _music_timer := 0.0
var _seed := -1
var _music_track: StringName = &"game"


func _ready() -> void:
	add_to_group(SafeArea.GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_scene()
	resized.connect(_layout)
	_layout()


## Starts a run. Call right after adding the node to the tree.
func start(mode_id: String) -> void:
	mode = GameData.by_id("modes", mode_id)
	if mode.is_empty():
		mode = GameData.by_id("modes", "survival")
	_apply_quality()
	var world_id := "neon_city" if bool(mode.get("seeded", false)) else str(Save.data["selected_world"])
	if str(mode["id"]) == "portal":
		world_id = "portal_dimension"
	var world_def := GameData.by_id("worlds", world_id)
	if not GameData.world_is_open(world_id, int(Save.profile["level"])):
		world_id = "neon_city"
		world_def = GameData.by_id("worlds", world_id)
	var theme_id := Save.equipped("theme")
	if theme_id == "neon_city":
		theme_id = str(world_def.get("theme", "neon_city"))
	var theme_def := GameData.by_id("themes", theme_id)
	_backdrop.set_theme_def(theme_def)
	_backdrop.candy = str(theme_def.get("decor", "")) == "meadow"
	_backdrop.dim = 0.7
	_seed = -1
	if bool(mode.get("seeded", false)):
		_seed = absi(hash(Time.get_date_string_from_system())) % 2147483647
	world = GameWorld.new()
	world.setup(mode, Save.equipped("snake"), _seed, world_id)
	Ads.begin_run()
	_connect_world()
	_arena.configure(theme_def, GameData.by_id("skins", Save.equipped("skin")), GameData.by_id("trails", Save.equipped("trail")), int(Save.settings["quality"]))
	_arena.bind(world)
	_touch.world = world
	var control := int(Save.settings["control"])
	_touch.show_dpad = control != 0
	_layout()
	_input.swipe_enabled = control != 1
	_input.controls = _touch
	_best = Save.high_score(str(mode["id"]))
	if mode.get("id", "") == "daily":
		var daily: Dictionary = Save.data["daily"]
		_best = int(daily["best"]) if daily["date"] == Time.get_date_string_from_system() else 0
	_level_before = int(Save.profile["level"])
	_progress_before = Progression.level_progress()
	_hud.setup(world, _best)
	_hud.refresh(world)
	if str(mode["id"]) != "portal":
		Save.data["selected_mode"] = str(mode["id"])
		Save.request_save()
	_music_track = StringName(world_def.get("music", "game"))
	Audio.play_music(_music_track)
	_hint.visible = int(Save.profile["runs"]) < 3
	if world_id != "neon_city":
		_show_banner(str(world_def["name"]), str(world_def["tagline"]), GameData.color_of(world_def, "accent"), 2.4, false, &"modes")
	if world.daily_modifier.size() > 0:
		_show_banner(str(world.daily_modifier["name"]), str(world.daily_modifier["desc"]), DS.WARNING, 2.4, false, &"star")
	_begin_countdown(true)


func _exit_tree() -> void:
	if world != null:
		world.dispose()


func _build_scene() -> void:
	_backdrop = Backdrop.new()
	_backdrop.calm = true
	add_child(_backdrop)

	_arena_root = Node2D.new()
	add_child(_arena_root)
	_arena = ArenaView.new()
	_arena_root.add_child(_arena)
	_darkness = ColorRect.new()
	_darkness.size = Config.ARENA_SIZE
	_darkness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_darkness_material = ShaderMaterial.new()
	_darkness_material.shader = load("res://shaders/darkness.gdshader")
	_darkness_material.set_shader_parameter("area_size", Config.ARENA_SIZE)
	_darkness.material = _darkness_material
	_darkness.visible = false
	_arena_root.add_child(_darkness)

	_edge = EdgeGlow.new()
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_edge)

	_hud = HUD.new()
	add_child(_hud)
	_hud.pause_pressed.connect(toggle_pause)
	_hud.layout_changed.connect(_layout)
	_touch = TouchControls.new()
	add_child(_touch)
	_input = InputController.new()
	add_child(_input)
	_input.direction_requested.connect(_on_direction)
	_input.ability_requested.connect(_on_ability)
	_input.skill_requested.connect(_on_skill)
	_input.special_requested.connect(_on_special)
	_input.pause_requested.connect(_on_pause_key)

	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)

	_banner = ShiftBanner.new()
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 176
	_banner.offset_bottom = 272
	_banner.visible = false
	add_child(_banner)

	_countdown = UIKit.title("", 150, DS.WARNING)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_countdown.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_countdown.grow_vertical = Control.GROW_DIRECTION_BOTH
	_countdown.visible = false
	add_child(_countdown)
	_hint = _build_hint()
	add_child(_hint)

	_pause_menu = PauseMenu.new()
	_pause_menu.resume_pressed.connect(_resume)
	_pause_menu.restart_pressed.connect(func() -> void: exit_requested.emit(&"retry"))
	_pause_menu.menu_pressed.connect(func() -> void: exit_requested.emit(&"menu"))
	_pause_menu.guide_pressed.connect(func() -> void:
		if world != null and world.boss != null:
			_open_boss_guide(world.boss, false))
	add_child(_pause_menu)


func _apply_quality() -> void:
	var quality := int(Save.settings["quality"])
	Gfx.antialias = quality >= 1
	Gfx.glow_enabled = quality >= 1


func on_safe_area_changed() -> void:
	if _hud != null:
		_hud.on_safe_area_changed()
	_layout()


## The arena is shrunk (never below MIN_ARENA_SCALE) when the screen is short, so the board never runs into the controls.
## The board's grid and rules are untouched: only how big it is drawn changes.
const MIN_ARENA_SCALE := 0.6
const ARENA_CONTROLS_GAP := 14.0
var _arena_scale := 1.0


func _layout() -> void:
	var top := maxf(_hud.bottom_edge() + 10.0, 150.0) if _hud != null else 190.0
	var arena_height := Config.ARENA_SIZE.y
	var scale_now := 1.0
	var y := top
	if _touch != null:
		# the controls hug the arena: arena + gap + controls are centred together in the free space
		var free := _touch.bottom_limit() - top
		TouchControls.compaction = 1.0
		var block := _touch.block_height()
		var fits_at_min := arena_height * MIN_ARENA_SCALE + ARENA_CONTROLS_GAP + block <= free
		if not fits_at_min:
			# Too short even with the smallest arena: shrink the controls a little (never below 44 dp) instead of letting
			# them cover the board. The part that does not scale (chips row, gaps) is kept as it is.
			var fixed := TouchControls.CHIPS_ROW + TouchControls.BAR_GAP + 2.0 * SkillBar.PAD
			var room := free - ARENA_CONTROLS_GAP - arena_height * MIN_ARENA_SCALE - fixed
			TouchControls.compaction = clampf(room / maxf(1.0, block - fixed), TouchControls.lowest_compaction(), 1.0)
			block = _touch.block_height()
		scale_now = clampf((free - ARENA_CONTROLS_GAP - block) / arena_height, MIN_ARENA_SCALE, 1.0)
		scale_now = minf(scale_now, (size.x - 2.0 * SafeArea.insets(self).x - 24.0) / Config.ARENA_SIZE.x)
		var total := arena_height * scale_now + ARENA_CONTROLS_GAP + block
		y = top + maxf(0.0, (free - total) * 0.5)
		_touch.place_below(y + arena_height * scale_now)
	_arena_scale = scale_now
	var x := (size.x - Config.ARENA_SIZE.x * scale_now) * 0.5
	_arena_base = Vector2(x, y)
	_apply_arena_transform(Vector2.ZERO)


# --- World events --------------------------------------------------------------

func _connect_world() -> void:
	world.sfx_requested.connect(func(sfx: StringName) -> void: Audio.play(sfx))
	world.shake_requested.connect(_on_shake)
	world.flash_requested.connect(_on_flash)
	world.orb_collected.connect(_on_orb_collected)
	world.combo_lost.connect(func() -> void: Audio.play(&"back", 0.8))
	world.player_died.connect(_on_player_died)
	world.life_lost.connect(_on_life_lost)
	world.respawned.connect(_on_respawned)
	world.shield_absorbed.connect(func() -> void: UIKit.vibrate(60))
	world.powerup_collected.connect(func(_id: StringName) -> void: UIKit.vibrate(25))
	world.boss_started.connect(_on_boss_started)
	world.boss_phase_changed.connect(func(boss: Boss) -> void:
		_punch = 0.035
		_show_banner("PHASE %d" % (boss.phase + 1), boss.display_name + " IS ENRAGED", boss.color, 1.8, false, &"kills"))
	world.boss_defeated.connect(_on_boss_defeated)
	world.boss_hit.connect(func(_boss: Boss) -> void: _hud.pulse_pill())
	world.victory.connect(_on_victory)
	world.timed_out.connect(_on_timed_out)
	world.shifts.override_offered.connect(_on_override_offered)
	world.player_cut.connect(func(_lost: int) -> void: UIKit.vibrate(40))
	world.shifts.warning_started.connect(_on_shift_warning)
	world.shifts.started.connect(_on_shift_started)
	world.shifts.ended.connect(func(_shift: Shift) -> void: _banner.hide_now())


func _on_orb_collected(_orb: Orb, _points: int) -> void:
	_hud.pulse_score()
	if world.combo >= 3:
		Audio.play(&"combo", 1.0 + minf(world.combo, 20) * 0.02, -3.0)
	else:
		Audio.play(&"pickup", 1.0 + minf(world.combo, 8) * 0.04)


func _on_shake(strength: float) -> void:
	if bool(Save.settings["shake"]):
		_shake = maxf(_shake, strength)


func _on_flash(color: Color, alpha: float) -> void:
	if int(Save.settings["quality"]) == 0:
		alpha *= 0.5
	_flash.color = Color(color, alpha)
	var tween := create_tween()
	tween.tween_property(_flash, "color:a", 0.0, 0.4)


func _on_shift_warning(shift: Shift) -> void:
	Audio.play(&"shift_warning")
	_show_banner("Here comes a change!", shift.hint, shift.color, shift.warning_time, true)


func _on_shift_started(shift: Shift) -> void:
	Audio.play(&"shift_start")
	_on_shake(8.0)
	_on_flash(shift.color, 0.25)
	_punch = 0.03
	_show_banner(shift.display_name, shift.hint, shift.color, 2.2)


func _on_boss_started(boss: Boss) -> void:
	Audio.play_music(&"boss")
	if not bool(Save.data.get("tips", {}).get("boss", false)):
		_open_boss_guide(boss, true)  # the very first boss: explain it before anything attacks
		return
	_show_banner(boss.display_name, "Eat a gold dot, then bump the big snake!", boss.color, 3.0, false, &"kills")


## The "how to beat the big snake" card. `first_time` pauses the run until it is closed and remembers that it was seen;
## from the pause menu the run is already paused, so closing it just returns to the pause menu.
func _open_boss_guide(boss: Boss, first_time: bool) -> void:
	if is_instance_valid(_boss_guide):
		return
	if first_time:
		_set_paused(true, false)
	_boss_guide = BossGuidePanel.open(self, boss.color, boss.max_hp)
	_boss_guide.dismissed.connect(func() -> void:
		_boss_guide = null
		if not first_time:
			return
		Save.data["tips"]["boss"] = true
		Save.request_save()
		if state == State.PAUSED:
			_resume())


func _on_boss_defeated(boss: Boss) -> void:
	if not world.stats.victory:
		Audio.play_music(_music_track)
		_show_banner(boss.display_name + " DEFEATED", "+%d points" % boss.reward_score, DS.SUCCESS, 2.4, false, &"trophy")


func _on_player_died(_cause: String) -> void:
	state = State.DYING
	_dying_timer = 1.2
	_input.enabled = false
	_arena.explode_snake()
	UIKit.vibrate(220)
	Audio.play_music(&"")
	_banner.hide_now()


func _on_life_lost(_cause: String, lives_left: int) -> void:
	_arena.explode_snake()
	UIKit.vibrate(150)
	_input.reset()
	_show_banner("OUCH!", "%d %s left" % [lives_left, "life" if lives_left == 1 else "lives"], DS.DANGER, 1.4, false, &"heart")


func _on_respawned() -> void:
	_arena.restore_snake()
	_banner.hide_now()


func _on_timed_out() -> void:
	state = State.DYING
	_dying_timer = 1.6
	_input.enabled = false
	Audio.play_music(&"")
	_show_banner("PORTAL CLOSING", "%d energy collected" % world.stats.orbs, DS.SECONDARY, 1.6, false, &"modes")


## "How do I steer?" card for the first runs: a looping demo of the chosen control style and one plain sentence.
func _build_hint() -> Control:
	var control := clampi(int(Save.settings["control"]), 0, 2)
	var sentences: Array[String] = ["Swipe to turn", "Tap arrows to turn", "Swipe or tap arrows"]
	var on_pc := OS.has_feature("pc") and not preview_mobile_hint
	var text := sentences[control]
	if on_pc:
		text = "Arrow keys to turn"
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.offset_left = -190
	box.offset_right = 190
	box.offset_top = 735
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not on_pc:
		var demo := ControlDemo.new(control as ControlDemo.Kind, DS.PRIMARY)
		demo.custom_minimum_size = Vector2(0, 150)
		demo.active = true
		box.add_child(demo)
	var label := UIKit.title(text, DS.FONT_BODY + 2, DS.TEXT)
	box.add_child(label)
	box.visible = false
	return box


func _on_victory() -> void:
	state = State.DYING
	_dying_timer = 2.2
	_input.enabled = false
	Audio.play_music(&"")
	_show_banner("VICTORY", "All bosses defeated", DS.WARNING, 2.2, false, &"trophy")


# --- Input ------------------------------------------------------------------------

func _on_direction(dir: Vector2i) -> void:
	if world != null and (state == State.PLAYING or state == State.READY):
		if world.turn(dir):
			UIKit.vibrate(10)


## Keyboard shortcut: Space / E use the first / second skill tile.
func _on_ability(slot: int) -> void:
	if state != State.PLAYING:
		return
	if not world.use_ability(slot):
		Audio.play(&"back", 0.7)


## A tap on a skill tile.
func _on_skill(id: StringName) -> void:
	if state != State.PLAYING:
		return
	if not world.use_skill(id):
		Audio.play(&"back", 0.7)


func _on_special() -> void:
	if state != State.PLAYING:
		return
	_touch.press_feedback("special")
	if not world.use_special():
		Audio.play(&"back", 0.7)


func _on_pause_key() -> void:
	if state == State.OVER:
		exit_requested.emit(&"menu")
	else:
		toggle_pause()


func toggle_pause() -> void:
	if is_instance_valid(_boss_guide):
		_boss_guide.dismiss()
		return
	if state == State.PLAYING or state == State.READY:
		_set_paused(true)
	elif state == State.PAUSED:
		_resume()


func _set_paused(paused: bool, open_menu: bool = true) -> void:
	if paused:
		_countdown_token += 1  # cancels a countdown that is still running (resume starts a fresh one)
		_countdown.visible = false
		state = State.PAUSED
		_input.enabled = false
		_input.reset()
		_arena.set_process(false)
		if open_menu:
			_pause_menu.open(world)
			Audio.play(&"click")
	else:
		_pause_menu.visible = false
		_arena.set_process(true)


func _resume() -> void:
	_set_paused(false)
	_begin_countdown(false)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if state == State.PLAYING or state == State.READY:
				_set_paused(true)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if is_instance_valid(_boss_guide):
				_boss_guide.dismiss()
			elif state == State.PLAYING or state == State.READY:
				_set_paused(true)
			elif state == State.PAUSED:
				_resume()
			elif state == State.REVIVE:
				_decline_revive()
			elif state == State.OVER:
				exit_requested.emit(&"menu")


# --- Frame loop -----------------------------------------------------------------------

var _perf := PerfStats.new()


## Test builds print the frame rate every 5 seconds ("PERF fps=... worst_ms=...") so slow phones can be measured.
func _log_performance(delta: float) -> void:
	if AdConfig.environment() == "production":
		return
	_perf.add(delta, "state=%d" % state)
	if _perf.seconds() >= 5.0:
		print("PERF ", _perf.summary())
		for hitch in _perf.hitches:
			print("PERF HITCH ", hitch)
		_perf.reset()


func _process(delta: float) -> void:
	if world == null:
		return
	_log_performance(delta)
	var logic_start := Time.get_ticks_usec()
	var dt := minf(delta, 0.05)
	match state:
		State.PLAYING:
			world.update(dt)
			_hud.refresh(world)
			_update_darkness()
			_update_edge(dt)
			_update_override_card()
			_music_timer -= dt
			if _music_timer <= 0.0:
				_music_timer = 2.0
				Audio.set_music_intensity(world.difficulty.level / 10.0)
		State.DYING:
			_dying_timer -= dt
			if _dying_timer <= 0.0:
				_after_death()
	_update_shake(dt)
	PerfStats.add_script(Time.get_ticks_usec() - logic_start)


func _update_shake(dt: float) -> void:
	var offset := Vector2.ZERO
	if _shake > 0.05:
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
		_shake = move_toward(_shake, 0.0, 45.0 * dt)
	_punch = move_toward(_punch, 0.0, 0.2 * dt)
	_apply_arena_transform(offset)


## Positions the arena; `_punch` is a brief zoom around its centre used for SHIFT impacts.
func _apply_arena_transform(offset: Vector2) -> void:
	var zoom := _arena_scale * (1.0 + _punch)
	_arena_root.scale = Vector2(zoom, zoom)
	_arena_root.position = _arena_base + offset - Config.ARENA_SIZE * 0.5 * _arena_scale * _punch


func _update_edge(dt: float) -> void:
	var target := 0.0
	if world.shifts.state == ShiftManager.State.WARNING:
		_edge.color = world.shifts.current.color
		target = 0.14 + 0.16 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	elif world.shifts.state == ShiftManager.State.ACTIVE:
		_edge.color = world.shifts.current.color
		target = 0.12 * world.shifts.current.intensity()
	elif world.boss != null:
		_edge.color = world.boss.color
		target = 0.10 + 0.08 * world.boss.phase
	_edge_target = target
	_edge.intensity = move_toward(_edge.intensity, _edge_target, 1.6 * dt)


func _update_darkness() -> void:
	var radius := world.vision_radius
	var active := radius > 0.0 and radius < 39.0
	_darkness.visible = active
	if not active:
		return
	var head := Config.cell_center(world.player.visual_pos(0, world.step_progress()))
	_darkness_material.set_shader_parameter("center", head)
	_darkness_material.set_shader_parameter("radius", radius * Config.CELL)
	_darkness_material.set_shader_parameter("softness", Config.CELL * 2.2)
	_darkness_material.set_shader_parameter("strength", 1.0)


# --- Countdown & banner ------------------------------------------------------------

func _begin_countdown(initial: bool) -> void:
	state = State.READY
	_input.enabled = true
	_countdown_token += 1
	var token := _countdown_token
	var beat := 0.5 if initial else 0.32
	for n in [3, 2, 1]:
		_show_countdown(str(n))
		Audio.play(&"count")
		await get_tree().create_timer(beat).timeout
		if token != _countdown_token or not is_inside_tree():
			return
	_show_countdown("GO!")
	Audio.play(&"go")
	_hint.visible = false
	state = State.PLAYING
	UIFx.after(self, 0.45, func() -> void:
		if token == _countdown_token:
			_countdown.visible = false)


func _show_countdown(text: String) -> void:
	_countdown.text = text
	_countdown.add_theme_color_override("font_color", {"3": DS.ACCENT, "2": DS.WARNING, "1": DS.PRIMARY}.get(text, DS.SUCCESS))
	_countdown.visible = true
	_countdown.pivot_offset = _countdown.size * 0.5
	_countdown.scale = Vector2(1.5, 1.5)
	_countdown.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_countdown, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show_banner(title: String, subtitle: String, color: Color, duration: float, warning: bool = false, icon: StringName = &"bolt") -> void:
	_banner.show_banner(title, subtitle, color, duration, warning, icon)


# --- Pause menu ------------------------------------------------------------------------

# --- Game over ----------------------------------------------------------------------------

## A short "what to aim for next" line that nudges the next run.
func _next_unlock_text() -> String:
	for snake: Dictionary in GameData.table("snakes"):
		if Save.is_unlocked("snakes", str(snake["id"])):
			continue
		var level := int(Save.profile["level"])
		var coins := int(Save.profile["coins"])
		if level < int(snake["level"]):
			return "NEXT UNLOCK: %s SNAKE  -  REACH LEVEL %d" % [snake["name"], int(snake["level"])]
		return "NEXT UNLOCK: %s SNAKE  -  %s / %s COINS" % [snake["name"], Config.format_number(coins), Config.format_number(int(snake["cost"]))]
	return ""


## After the death animation: offer a continue if one is available, otherwise show the results.
# --- SHIFT override (rewarded, rare) ---------------------------------------------------------

func _on_override_offered(shift: Shift) -> void:
	_override_shift = shift
	if is_instance_valid(_override_card):
		_override_card.queue_free()
	var card := UIKit.panel(shift.color, DS.PANEL, true)
	card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left = 36
	card.offset_right = -36
	card.offset_bottom = -(size.y - _touch.controls_top() + 4.0)
	card.offset_top = card.offset_bottom - 130
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DS.SPACE_MD)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(UIKit.title("WARNING: " + shift.display_name, DS.FONT_BODY - 2, shift.color, HORIZONTAL_ALIGNMENT_LEFT))
	text.add_child(UIKit.label("An extreme SHIFT is approaching.", DS.FONT_SMALL, DS.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var preview := UIKit.label("Cancels it + %d%% energy for %ds" % [int(float(AdConfig.reward("shift_override_energy_bonus", 0.1)) * 100.0), int(AdConfig.reward("shift_override_bonus_seconds", 20.0))], DS.FONT_TINY + 2, DS.SUCCESS, HORIZONTAL_ALIGNMENT_LEFT)
	text.add_child(preview)
	var button := UIKit.button("WATCH >\nOVERRIDE", shift.color, Vector2(190, 100), 22)
	button.pressed.connect(_on_override_accepted)
	row.add_child(button)
	_override_card = card
	add_child(card)
	UIFx.pop_in(card, 0.9)
	Ads.track_offer(&"shift_override")


func _update_override_card() -> void:
	if is_instance_valid(_override_card) and not world.shifts.override_available:
		_override_card.queue_free()
		_override_card = null


func _on_override_accepted() -> void:
	if state != State.PLAYING:
		return
	if is_instance_valid(_override_card):
		_override_card.visible = false
	state = State.AD
	_input.enabled = false
	_input.reset()
	var shift := _override_shift
	Ads.show(&"shift_override", self, func() -> void:
		Analytics.track("shift_override_used", {"shift": str(shift.id)})
		world.shifts.end_now()
		world.override_bonus_time = float(AdConfig.reward("shift_override_bonus_seconds", 20.0))
		_banner.hide_now()
		RewardFlash.play(self, ["%s CANCELLED" % shift.display_name, "+10%% ENERGY  %ds" % int(AdConfig.reward("shift_override_bonus_seconds", 20.0))], shift.color, "SHIFT OVERRIDDEN"),
		func(_result: AdTypes.Result) -> void:
			if is_instance_valid(_override_card):
				_override_card.queue_free()
				_override_card = null
			_begin_countdown(false))


func _after_death() -> void:
	if world.can_revive():
		_show_revive()
	else:
		_finish_run()


func _show_revive() -> void:
	state = State.REVIVE
	_revive_panel = RevivePanel.new()
	_revive_panel.size = size
	add_child(_revive_panel)
	_revive_panel.present(world.score, world.player.length, world.revives_used + 1, Config.REVIVE_COSTS.size(), world.revive_cost(), int(Save.profile["coins"]))
	_revive_panel.revive_with_coins.connect(_on_revive_coins)
	_revive_panel.revive_with_ad.connect(_on_revive_ad)
	_revive_panel.declined.connect(_decline_revive)


func _on_revive_coins() -> void:
	if state != State.REVIVE:
		return  # a second tap, or a tap after the run already ended
	if Save.spend_coins(world.revive_cost()):
		_hud.refresh_coins(world)  # the paid coins leave the counter right away
		_apply_revive()
	else:
		Audio.play(&"back", 0.7)
		_decline_revive()


func _on_revive_ad() -> void:
	if state != State.REVIVE:
		return
	# While the ad plays the run is "waiting": Back and extra taps are ignored, and the ad's reward may only
	# revive THIS offer (never a run that has already ended).
	state = State.AD
	Ads.show(&"save_run", self, func() -> void:
		if state != State.AD:
			return
		Analytics.track("save_run_used", {"revive": world.revives_used + 1})
		_apply_revive(),
		func(result: AdTypes.Result) -> void:
			if result != AdTypes.Result.SUCCESS and state == State.AD:
				state = State.REVIVE
				if is_instance_valid(_revive_panel):
					_revive_panel.resume())


func _decline_revive() -> void:
	if state != State.REVIVE:
		return
	_revive_panel.queue_free()
	_finish_run()


func _apply_revive() -> void:
	if state != State.REVIVE and state != State.AD:
		return
	if is_instance_valid(_revive_panel):
		_revive_panel.queue_free()
	world.revive()
	RewardFlash.play(self, ["%d%% LENGTH" % int(float(AdConfig.reward("save_run_length_fraction", 0.7)) * 100.0), "SHIELD UP", "CONTINUE %d OF %d" % [world.revives_used, Config.REVIVE_COSTS.size()]], DS.SUCCESS, "SIGNAL ACCEPTED")
	_arena.restore_snake()
	_input.reset()
	Audio.play_music(_music_track)
	_begin_countdown(false)


func _finish_run() -> void:
	Audio.play(&"game_over")
	state = State.OVER
	var stats := world.stats
	stats.score = world.score
	var best_before := _best
	var is_portal := str(mode["id"]) == "portal"
	var portal_state: Dictionary = Save.data["portal"]
	portal_state["runs_since"] = 0 if is_portal else int(portal_state["runs_since"]) + 1
	Progression.apply_run(stats)
	_over_panel = ResultPanel.new()
	_over_panel.size = size
	add_child(_over_panel)
	var world_def := GameData.by_id("worlds", world.world_def.get("id", "neon_city"))
	_over_panel.dna_gained = stats.dna_gained
	_over_panel.title_override = "PORTAL CLOSED" if is_portal else ""
	_over_panel.portal_offer = not is_portal and stats.time >= 20.0 and int(portal_state["runs_since"]) >= int(AdConfig.placement(&"portal").get("min_runs_between", 3)) and Ads.can_offer(&"portal")
	_over_panel.portal_requested.connect(func() -> void: exit_requested.emit(&"portal"))
	_over_panel.present(stats, str(mode["name"]), str(world_def.get("name", "")), best_before, _level_before, _progress_before, _next_unlock_text(), MissionManager.claimable_count())
	if stats.dna_unlocked:
		UIFx.after(self, 1.2, func() -> void:
			RewardFlash.play(self, ["HELIX SKIN"], DS.SUCCESS, "SECRET SNAKE UNLOCKED"))
	_over_panel.retry_pressed.connect(func() -> void: exit_requested.emit(&"retry"))
	_over_panel.menu_pressed.connect(func() -> void: exit_requested.emit(&"menu"))
