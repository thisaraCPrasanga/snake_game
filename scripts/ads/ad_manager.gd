extends Node
## Central rewarded-ad manager (autoload "Ads").
##
## Gameplay never touches an ad SDK. It asks `Ads.status()` whether an offer may be shown, shows its own
## reward preview, and on the player's explicit confirmation calls `Ads.show(...)` with a reward callback.
## The callback runs only if the provider reports a completed ad, at most once per ad.

signal ad_started(placement: StringName)
signal ad_finished(placement: StringName, result: AdTypes.Result)
## Short, player-facing notices ("Advertisement starting...", failures). UI shows them as toasts.
signal notice(text: String)
## The space reserved for the banner may have changed (screens re-compute their bottom margin).
signal banner_layout_changed

## Development switches (also exposed in Settings while environment == "development").
var dev := {"available": true, "load_delay": 0.0, "next_result": ""}
var provider: RewardedAdProvider
## Bottom banner for the main menu; null when banners are off (development, desktop, no banner unit id).
var banner: BannerAdController = null
## Layout tests set this to the banner height (in canvas units) to simulate a banner; -1 means "use the real one".
var test_banner_space := -1.0

var _busy := false
var _run_counts: Dictionary = {}
var _session_counts: Dictionary = {}
var _session_total := 0
var _last_ad_seconds := -1.0e9
var _last_use_seconds: Dictionary = {}


func _init() -> void:
	StartupTrace.mark("Ads._init")


func _ready() -> void:
	StartupTrace.mark("Ads._ready begin")
	process_mode = Node.PROCESS_MODE_ALWAYS
	provider = _create_provider()
	StartupTrace.mark("Ads: provider object created")
	if OS.has_feature("release") and AdConfig.environment() != "production":
		push_warning("Ads: running a RELEASE build in the \"%s\" ad environment. Set \"environment\" to \"production\" in data/ads.json before publishing." % AdConfig.environment())
	Analytics.sinks.append(_record_event)
	StartupTrace.mark("Ads: calling provider.load_ad()")
	provider.load_ad()
	StartupTrace.mark("Ads: load_ad() returned")
	if provider is AdMobAdProvider and BannerAdController.is_enabled():
		banner = BannerAdController.new(provider as AdMobAdProvider)
		banner.layout_changed.connect(func() -> void: banner_layout_changed.emit())
		add_child(banner)
	StartupTrace.mark("Ads._ready end")


## Whether Settings should show a "Privacy settings" button (required in the EEA/UK for personalised ads).
func privacy_options_available() -> bool:
	return provider is AdMobAdProvider and (provider as AdMobAdProvider).privacy_options_required()


func show_privacy_options() -> void:
	if provider is AdMobAdProvider:
		(provider as AdMobAdProvider).show_privacy_options()


var _screen: StringName = &""


## Main calls this whenever the screen changes (&"menu", &"play", or any other screen name). Only the screens in
## BannerAdController.BANNER_SCREENS (the main menu) show a banner.
func banner_screen_changed(screen: StringName) -> void:
	_screen = screen
	if banner != null:
		banner.set_screen(screen)


## Bottom space (in `canvas` units) a screen must keep free for the banner; 0 when banners are off.
func banner_space(canvas: CanvasItem) -> float:
	if test_banner_space >= 0.0:
		return test_banner_space if _screen in BannerAdController.BANNER_SCREENS else 0.0
	return banner.reserved_height(canvas) if banner != null else 0.0


## "development": the on-screen mock ad.  "test": Google's real SDK with test ads.  "production": real ads.
## Off Android there is no AdMob, so "test" falls back to the mock (every flow stays testable on a PC) and
## "production" shows nothing (a fake ad must never appear in a real build).
func _create_provider() -> RewardedAdProvider:
	match AdConfig.environment():
		"development":
			return DevelopmentAdProvider.new(dev)
		"test", "production":
			if OS.has_feature("android"):
				return AdMobAdProvider.new(AdConfig.rewarded_unit_id())
			return DevelopmentAdProvider.new(dev) if AdConfig.is_test() else NullAdProvider.new()
	return NullAdProvider.new()


func is_busy() -> bool:
	return _busy


func is_development() -> bool:
	return provider is DevelopmentAdProvider


func is_supported() -> bool:
	return provider.is_supported()


func begin_run() -> void:
	_run_counts.clear()


# --- Availability --------------------------------------------------------------------

## Whether `placement` may be offered right now. {"ok": bool, "reason": String, "wait": float}
func status(placement: StringName) -> Dictionary:
	var config := AdConfig.placement(placement)
	if config.is_empty():
		return _no("This offer is not available.")
	if not provider.is_supported():
		return _no("Ads are not available on this device.")
	if _busy:
		return _no("An ad is already running.")
	if not provider.is_loaded():
		provider.load_ad()
		return _no("No ad is ready yet. Try again in a moment.")
	if AdConfig.session_limit() > 0 and _session_total >= AdConfig.session_limit():
		return _no("You've seen plenty of offers this session. Take a break!")
	var day_limit := int(config.get("per_day", 0))
	if day_limit > 0 and uses_today(placement) >= day_limit:
		return _no("Daily limit reached. Come back tomorrow.")
	var run_limit := int(config.get("per_run", 0))
	if run_limit > 0 and int(_run_counts.get(placement, 0)) >= run_limit:
		return _no("Already used this run.")
	var now := _now()
	var own_wait := float(config.get("cooldown", 0.0)) - (now - float(_last_use_seconds.get(placement, -1.0e9)))
	if own_wait > 0.0:
		return _no("Ready in %d s." % ceili(own_wait), own_wait)
	if bool(config.get("global_cooldown", false)):
		var global_wait := AdConfig.global_cooldown() - (now - _last_ad_seconds)
		if global_wait > 0.0:
			return _no("Ready in %d s." % ceili(global_wait), global_wait)
	return {"ok": true, "reason": "", "wait": 0.0}


func can_offer(placement: StringName) -> bool:
	return status(placement)["ok"]


func uses_today(placement: StringName) -> int:
	return int(_ads_state()["daily"].get(str(placement), 0))


func uses_left_today(placement: StringName) -> int:
	var limit := int(AdConfig.placement(placement).get("per_day", 0))
	return maxi(0, limit - uses_today(placement)) if limit > 0 else 99


## Call when an offer is actually displayed to the player (for analytics).
func track_offer(placement: StringName) -> void:
	Analytics.track("rewarded_ad_offer", {"placement": str(placement)})


# --- Showing -----------------------------------------------------------------------------

## Shows a rewarded ad. `on_reward` runs once, only if the ad completed. `on_done` always runs with the result.
func show(placement: StringName, parent: Control, on_reward: Callable, on_done: Callable = Callable()) -> void:
	var check := status(placement)
	if not check["ok"]:
		notice.emit(str(check["reason"]))
		if on_done.is_valid():
			on_done.call(AdTypes.Result.NOT_AVAILABLE)
		return
	_busy = true
	if banner != null:
		banner.suppress(true) # no banner underneath a full-screen ad
	var claim := {"consumed": false}
	Analytics.track("rewarded_ad_started", {"placement": str(placement)})
	ad_started.emit(placement)
	provider.show_finished.connect(func(result: AdTypes.Result) -> void:
		_busy = false
		if banner != null:
			banner.suppress(false)
		provider.load_ad()
		_resolve(placement, result, claim, on_reward, on_done), CONNECT_ONE_SHOT)
	provider.show_ad(parent, placement)


func _resolve(placement: StringName, result: AdTypes.Result, claim: Dictionary, on_reward: Callable, on_done: Callable) -> void:
	if result == AdTypes.Result.SUCCESS and not claim["consumed"]:
		claim["consumed"] = true
		_record_use(placement)
		if on_reward.is_valid():
			on_reward.call()
		Save.save_game() # Reward is persisted immediately so a crash cannot lose it.
		Analytics.track("rewarded_ad_completed", {"placement": str(placement)})
	elif result != AdTypes.Result.SUCCESS:
		Analytics.track("rewarded_ad_failed", {"placement": str(placement), "result": AdTypes.result_name(result)})
		var text := AdTypes.player_message(result)
		if text != "":
			notice.emit(text)
	ad_finished.emit(placement, result)
	if on_done.is_valid():
		on_done.call(result)


func _record_use(placement: StringName) -> void:
	var daily: Dictionary = _ads_state()["daily"]
	daily[str(placement)] = int(daily.get(str(placement), 0)) + 1
	_run_counts[placement] = int(_run_counts.get(placement, 0)) + 1
	_session_counts[placement] = int(_session_counts.get(placement, 0)) + 1
	_session_total += 1
	_last_ad_seconds = _now()
	_last_use_seconds[placement] = _last_ad_seconds
	Save.request_save()


# --- State -----------------------------------------------------------------------------------

func _ads_state() -> Dictionary:
	var state: Dictionary = Save.data["ads"]
	var today := Time.get_date_string_from_system()
	if state["date"] != today:
		state["date"] = today
		state["daily"] = {}
	return state


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _no(reason: String, wait: float = 0.0) -> Dictionary:
	return {"ok": false, "reason": reason, "wait": wait}


func _record_event(event: String, params: Dictionary) -> void:
	var counts: Dictionary = Save.data["analytics"]
	counts[event] = int(counts.get(event, 0)) + 1
	if is_development():
		print("[analytics] ", event, " ", params)


## Development helper: clears all limits and cooldowns.
func dev_reset_limits() -> void:
	Save.data["ads"] = {"date": Time.get_date_string_from_system(), "daily": {}}
	_run_counts.clear()
	_session_counts.clear()
	_session_total = 0
	_last_ad_seconds = -1.0e9
	_last_use_seconds.clear()
