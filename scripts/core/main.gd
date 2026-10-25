extends Control
## Root scene: owns the persistent backdrop and swaps screens with a short fade.

## The gameplay scene is NOT preloaded: loading all gameplay scripts took about 3 s of the start-up on a slow phone. It is
## loaded on a background thread once the menu is visible (see _warm_up_in_background) and fetched when Play is pressed.
const GAME_SCENE_PATH := "res://scenes/gameplay/game.tscn"
## Every screen except the menu is loaded when it is first opened, instead of all being compiled before the first frame.
## (They are NOT prepared with ResourceLoader.load_threaded_request: those loads queue behind the long sound and texture jobs
## in the shared worker pool, and a screen then took 9 s to open on the slow phone.)
const SCREEN_SCRIPTS := {
	&"help": "res://scripts/ui/screens/help_screen.gd",
	&"modes": "res://scripts/ui/screens/modes_screen.gd",
	&"snakes": "res://scripts/ui/screens/snakes_screen.gd",
	&"skills": "res://scripts/ui/screens/skills_screen.gd",
	&"collection": "res://scripts/ui/screens/collection_screen.gd",
	&"missions": "res://scripts/ui/screens/missions_screen.gd",
	&"settings": "res://scripts/ui/screens/settings_screen.gd",
	&"store": "res://scripts/ui/screens/store_screen.gd",
}

var _backdrop: Backdrop
var _holder: Control
var _fade: ColorRect
var _current: Control
var _busy := false
var _safe_key := ""
var _safe_timer := 0.0


func _init() -> void:
	StartupTrace.mark("Main._init (main script and the preloaded game scene are loaded)")


func _ready() -> void:
	StartupTrace.mark("Main._ready begin")
	InputSetup.register()
	ThemeDB.get_default_theme().default_font = DS.body_font()
	StartupTrace.mark("Main: input map and default font done")
	Skins.prewarm()
	StartupTrace.mark("Main: Skins.prewarm() returned")
	Input.use_accumulated_input = false
	Localization.load_all()
	StartupTrace.mark("Main: Localization.load_all() done")
	DisplaySettings.apply()
	DS.update_touch_min(self)
	Audio.apply_settings()
	get_tree().set_auto_accept_quit(true)
	StartupTrace.mark("Main: display settings and touch size done")
	_backdrop = Backdrop.new()
	add_child(_backdrop)
	StartupTrace.mark("Main: backdrop added")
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
	StartupTrace.mark("Main: building the menu screen")
	_show(&"menu", {})
	StartupTrace.mark("Main: menu screen built and added")
	_fade_to(0.0, 0.25)
	RenderingServer.frame_post_draw.connect(_on_first_frame_drawn, CONNECT_ONE_SHOT)
	StartupTrace.mark("Main._ready end")


func _on_first_frame_drawn() -> void:
	StartupTrace.mark("first frame DRAWN after the menu was built")


func _exit_tree() -> void:
	# (no frame is ever drawn in headless runs, so the one-shot connection may still exist: remove it before the script goes)
	if RenderingServer.frame_post_draw.is_connected(_on_first_frame_drawn):
		RenderingServer.frame_post_draw.disconnect(_on_first_frame_drawn)
	Skins.finish()
	# Never quit while a script is still being compiled on a background thread (that crashes the engine's shutdown).
	if _game_thread != null:
		_game_thread.wait_to_finish()
		_game_thread = null


## Watches the window and the system insets twice a second and tells every screen when they change. (Godot has no signal
## for inset changes, but they are cheap to read: this is not a per-frame layout pass.)
## The gameplay scene is loaded on a thread of its own (not the shared worker pool, whose threads are busy for a long time
## after start-up making sounds and textures). Null when nothing is loading.
var _game_thread: Thread = null
var _first_process := true
var _traced_ready := false


func _process(delta: float) -> void:
	if _first_process:
		_first_process = false
		StartupTrace.mark("Main first _process frame")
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
		StartupTrace.mark("Main: starting a run, loading the game scene")
		var game = (_load_deferred(GAME_SCENE_PATH) as PackedScene).instantiate()  # a Game (untyped: Main must not name the class)
		StartupTrace.mark("Main: game scene loaded and made")
		_holder.add_child(game)
		game.exit_requested.connect(_on_game_exit.bind(str(args.get("mode", "survival"))))
		game.start(str(args.get("mode", "survival")))
		_current = game
		StartupTrace.mark("Main: run started")
		return
	_backdrop.set_theme_def(GameData.by_id("themes", Save.equipped("theme")))
	StartupTrace.mark("Main: opening screen %s" % target)
	var screen := _create_screen(target)
	StartupTrace.mark("Main: screen %s script loaded and object made" % target)
	screen.navigate.connect(go)
	_holder.add_child(screen)
	_current = screen
	StartupTrace.mark("Main: screen %s built" % target)
	if target == &"menu":
		Audio.play_music(&"menu")


## Loads a resource: the gameplay scene waits only for what is left of its background load; everything else (and the
## gameplay scene when nobody asked for it yet, as in tools and tests that start a game straight away) loads right now.
func _load_deferred(path: String) -> Resource:
	if path == GAME_SCENE_PATH and _game_thread != null:
		var scene: Resource = _game_thread.wait_to_finish()
		_game_thread = null
		return scene
	return load(path)


## Once the menu is on screen, prepare what Play needs on another thread (the player takes seconds to press it).
func _warm_up_in_background() -> void:
	if _game_thread != null or ResourceLoader.has_cached(GAME_SCENE_PATH):
		return
	_game_thread = Thread.new()
	_game_thread.start(_load_game_scene)


func _load_game_scene() -> Resource:
	return load(GAME_SCENE_PATH)


func _create_screen(target: StringName) -> ScreenBase:
	if SCREEN_SCRIPTS.has(target):
		return (_load_deferred(SCREEN_SCRIPTS[target]) as GDScript).new() as ScreenBase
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
	if alpha == 0.0 and not _traced_ready:
		_traced_ready = true
		StartupTrace.mark("menu fade finished: MENU IS VISIBLE AND INTERACTIVE")
		Skins.prewarm_rest()  # the menu is up: now quietly prepare the other screens' textures in the background
		_warm_up_in_background()
