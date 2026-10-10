extends Control
## Root scene: owns the persistent backdrop and swaps screens with a short fade.

const GAME_SCENE := preload("res://scenes/gameplay/game.tscn")

var _backdrop: Backdrop
var _holder: Control
var _fade: ColorRect
var _current: Control
var _busy := false
var _safe_key := ""
var _safe_timer := 0.0


func _ready() -> void:
	InputSetup.register()
	ThemeDB.get_default_theme().default_font = DS.body_font()
	Skins.prewarm()
	Input.use_accumulated_input = false
	Localization.load_all()
	DisplaySettings.apply()
	DS.update_touch_min(self)
	Audio.apply_settings()
	get_tree().set_auto_accept_quit(true)
	_backdrop = Backdrop.new()
	add_child(_backdrop)
	_backdrop.calm = true
	_backdrop.candy = true
	_holder = Control.new()
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.01, 0.04, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	add_child(_fade)
	Ads.notice.connect(func(text: String) -> void: Toast.show_on(self, text, DS.WARNING))
	Audio.play_music(&"menu")
	_show(&"menu", {})
	_fade_to(0.0, 0.25)


func _exit_tree() -> void:
	Skins.finish()


## Watches the window and the system insets twice a second and tells every screen when they change. (Godot has no signal
## for inset changes, but they are cheap to read: this is not a per-frame layout pass.)
func _process(delta: float) -> void:
	_safe_timer -= delta
	if _safe_timer > 0.0:
		return
	_safe_timer = 0.5
	var key := "%s|%s" % [DisplayServer.window_get_size(), DisplayServer.get_display_safe_area()]
	if key == _safe_key:
		return
	var first := _safe_key == ""
	_safe_key = key
	DS.update_touch_min(self)
	if OS.has_feature("mobile") and AdConfig.environment() != "production":
		var inset := SafeArea.insets(self)
		print("SAFE window=%s safe=%s canvas=%s insets(l,t,r,b)=%s dpi=%d" % [DisplayServer.window_get_size(), DisplayServer.get_display_safe_area(), get_viewport_rect().size, inset, DisplayServer.screen_get_dpi()])
	if not first:
		get_tree().call_group(SafeArea.GROUP, &"on_safe_area_changed")
		SafeArea.refit_overlays(get_tree())


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		DisplaySettings.toggle_fullscreen()


func go(target: StringName, args: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	await _fade_to(1.0, 0.14)
	_show(target, args)
	await _fade_to(0.0, 0.2)
	_busy = false


func _show(target: StringName, args: Dictionary) -> void:
	if _current != null:
		_current.queue_free()
		_current = null
	Ads.banner_screen_changed(target)
	_backdrop.visible = target != &"play"
	_backdrop.show_snake = target == &"menu"
	if target == &"play":
		var game := GAME_SCENE.instantiate() as Game
		_holder.add_child(game)
		game.exit_requested.connect(_on_game_exit.bind(str(args.get("mode", "survival"))))
		game.start(str(args.get("mode", "survival")))
		_current = game
		return
	_backdrop.set_theme_def(GameData.by_id("themes", Save.equipped("theme")))
	var screen := _create_screen(target)
	screen.navigate.connect(go)
	_holder.add_child(screen)
	_current = screen
	if target == &"menu":
		Audio.play_music(&"menu")


func _create_screen(target: StringName) -> ScreenBase:
	match target:
		&"help": return HelpScreen.new()
		&"modes": return ModesScreen.new()
		&"snakes": return SnakesScreen.new()
		&"skills": return SkillsScreen.new()
		&"collection": return CollectionScreen.new()
		&"missions": return MissionsScreen.new()
		&"settings": return SettingsScreen.new()
		&"store": return StoreScreen.new()
	return MenuScreen.new()


func _on_game_exit(action: StringName, mode_id: String) -> void:
	if action == &"portal":
		go(&"play", {"mode": "portal"})
	elif action == &"retry":
		# The portal is a one-off bonus, so "retry" returns to the player's normal mode.
		go(&"play", {"mode": mode_id if mode_id != "portal" else str(Save.data["selected_mode"])})
	else:
		go(&"menu", {})


func _fade_to(alpha: float, time: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, time)
	await tween.finished
