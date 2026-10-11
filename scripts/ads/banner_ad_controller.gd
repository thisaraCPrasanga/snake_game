class_name BannerAdController
extends Node
## One bottom banner ad for the main menu, through the Poing AdMob plugin's AdView.
##
## It is deliberately separate from the rewarded ads: it never grants anything, and any failure only means
## "no banner" (the game keeps working). The banner is created once and hidden/shown, not rebuilt on every
## visit. It is visible only when ALL of these hold: a screen from BANNER_SCREENS is showing, no rewarded ad is
## running, and the app is in the foreground. There is no banner during a run (the game screen, pause, revive
## and result pop-ups): AdMob warns against banners beside controls that are used all the time. On the banner
## screens its space at the bottom is always reserved (see reserved_height), so the layout never jumps.

## Emitted when the height reserved for the banner may have changed.
signal layout_changed

enum State { IDLE, WAITING_SDK, LOADING, LOADED, FAILED }

## Screens (the names Main uses) that show the banner. Anything else, including &"play", has no banner and no reserved space.
const BANNER_SCREENS: Array[StringName] = [&"menu"]

var state := State.IDLE

var _provider: AdMobAdProvider
var _view: AdView = null
var _screen: StringName = &""
var _suppressed := 0
var _foreground := true
var _shown := false
var _failures := 0
var _next_try := 0.0
var _retry_scheduled := false
var _height_px := 0
var _generation := 0
const CACHE_PATH := "user://banner_height.cfg"
## The banner's height in pixels from the last run: used from the very first frame, so the layout is the same size
## whether or not an ad ever loads, and never shifts when the ad arrives.
var _cached_px := 0
## Window size the current banner was requested for. An anchored adaptive banner is sized for one window width, so when
## the window changes (resize, split screen, foldable, density change) the banner is requested again for the new width.
var _created_for := Vector2i.ZERO
var _resize_check_pending := false


## Banners exist only on Android, with the real SDK (environment "test" or "production") and a banner unit id.
static func is_enabled() -> bool:
	return OS.has_feature("android") and AdConfig.environment() != "development" and AdConfig.banner_enabled()


func _init(provider: AdMobAdProvider) -> void:
	_provider = provider
	var cache := ConfigFile.new()
	if cache.load(CACHE_PATH) == OK:
		_cached_px = int(cache.get_value("banner", "height_px", 0))
	name = "BannerAdController"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_viewport().size_changed.connect(_on_resized)


func _exit_tree() -> void:
	_destroy_view()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_foreground = false
		_apply()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_foreground = true
		_apply()


## Tells the banner which screen is showing. The banner shows on BANNER_SCREENS only (the main menu).
func set_screen(screen: StringName) -> void:
	_screen = screen
	_apply()


## A rewarded ad is about to start (true) or has finished (false). Calls may nest, so it is a counter.
func suppress(on: bool) -> void:
	_suppressed = maxi(0, _suppressed + (1 if on else -1))
	_apply()


func is_showing() -> bool:
	return _shown


## Height to keep free at the bottom of a screen, in that screen's canvas units. It is ALWAYS reserved on the banner
## screens, whether the ad has loaded, is loading or failed (no internet), so the menu looks the same every time.
## Screens without a banner (the game screen and its pop-ups) reserve nothing.
func reserved_height(canvas: CanvasItem) -> float:
	if not _is_banner_screen():
		return 0.0
	var pixels := float(_height_px) if _height_px > 0 else _estimated_height_px()
	var window_height := float(DisplayServer.window_get_size().y)
	if window_height <= 0.0:
		return 0.0
	return pixels * canvas.get_viewport().get_visible_rect().size.y / window_height


# --- Internals -------------------------------------------------------------------------------

func _is_banner_screen() -> bool:
	return _screen in BANNER_SCREENS


## Loading only happens while a banner screen is showing; showing has stricter rules.
func _may_load() -> bool:
	return _is_banner_screen() and _foreground


func _may_show() -> bool:
	return _may_load() and _suppressed == 0


func _apply() -> void:
	if _may_load():
		_ensure_loaded()
	if _may_show():
		if state == State.LOADED and _view != null and not _shown:
			_shown = true
			PerfStats.event("banner_shown")
			print("Banner: shown")
			_view.show()
	elif _shown:
		_shown = false
		print("Banner: hidden")
		if _view != null:
			_view.hide()


func _ensure_loaded() -> void:
	if state != State.IDLE and state != State.FAILED:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_try:
		_schedule_retry(_next_try - now)
		return
	if not _provider.is_sdk_ready():
		state = State.WAITING_SDK
		_provider.sdk_ready.connect(_on_sdk_ready, CONNECT_ONE_SHOT)
		_provider.load_ad() # this also starts the SDK (consent, then initialise)
		return
	_create_view()


func _on_sdk_ready() -> void:
	if state == State.WAITING_SDK:
		state = State.IDLE
		_apply()


func _create_view() -> void:
	state = State.LOADING
	print("Banner: requesting an ad")
	_generation += 1
	var generation := _generation
	var size := _adaptive_size()
	var listener := AdListener.new()
	listener.on_ad_loaded = func() -> void:
		if generation != _generation or _view == null:
			return
		state = State.LOADED
		_failures = 0
		_remember_height(maxi(_view.get_height_in_pixels(), 0))
		PerfStats.event("banner_loaded")
		print("Banner: loaded (%d px high)" % _height_px)
		layout_changed.emit()
		_apply()
	listener.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		if generation != _generation:
			return
		print("Banner: failed to load: ", error.message)
		_destroy_view()
		state = State.FAILED
		_failures += 1
		_next_try = Time.get_ticks_msec() / 1000.0 + _retry_wait()
		if _may_load():
			_schedule_retry(_retry_wait())
	_created_for = DisplayServer.window_get_size()
	_view = AdView.new(AdConfig.banner_unit_id(), size, AdPosition.BOTTOM)
	_view.ad_listener = listener
	_view.hide() # stays invisible until a real ad has loaded and the menu is showing
	_remember_height(maxi(_view.get_height_in_pixels(), 0))
	_view.load_ad(AdRequest.new())


func _remember_height(pixels: int) -> void:
	if pixels <= 0:
		return
	var changed := pixels != _height_px
	_height_px = pixels
	if pixels != _cached_px:
		_cached_px = pixels
		var cache := ConfigFile.new()
		cache.set_value("banner", "height_px", pixels)
		cache.save(CACHE_PATH)
	if changed:
		layout_changed.emit()


func _destroy_view() -> void:
	_generation += 1
	_shown = false
	if _view != null:
		_view.destroy()
		_view = null
	if state == State.LOADED or state == State.LOADING:
		state = State.IDLE


## Back-off after failures (offline, no fill): 30 s, 60 s, 120 s ... never a tight loop.
func _retry_wait() -> float:
	var base := AdConfig.banner_retry_seconds()
	return minf(AdConfig.banner_max_retry_seconds(), base * pow(2.0, minf(float(_failures - 1), 6.0)))


func _schedule_retry(wait: float) -> void:
	if _retry_scheduled:
		return
	_retry_scheduled = true
	get_tree().create_timer(maxf(1.0, wait)).timeout.connect(func() -> void:
		_retry_scheduled = false
		_apply())


func _adaptive_size() -> AdSize:
	var size := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
	return size if size.height > 0 else AdSize.BANNER


func _estimated_height_px() -> float:
	if not is_enabled():
		return 0.0
	if _cached_px > 0:
		return float(_cached_px)
	var density := clampf(float(DisplayServer.screen_get_dpi()) / 160.0, 1.0, 4.0)
	return float(maxi(_adaptive_size().height, 50)) * density


func _on_resized() -> void:
	if _view != null and state == State.LOADED:
		_height_px = maxi(_view.get_height_in_pixels(), 0)
	layout_changed.emit()
	if _view != null and not _resize_check_pending and DisplayServer.window_get_size() != _created_for:
		_resize_check_pending = true
		get_tree().create_timer(0.7).timeout.connect(_renew_for_new_size)


## The window is not changing any more: ask for a banner that fits the new width (and show the old one meanwhile).
func _renew_for_new_size() -> void:
	_resize_check_pending = false
	if _view == null or DisplayServer.window_get_size() == _created_for:
		return
	print("Banner: window changed, requesting a banner for the new size")
	_destroy_view()
	state = State.IDLE
	_apply()
