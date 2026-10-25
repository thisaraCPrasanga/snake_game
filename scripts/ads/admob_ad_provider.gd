class_name AdMobAdProvider
extends RewardedAdProvider
## Real Google rewarded ads on Android, through the Poing Studios AdMob plugin (addons/admob).
##
## Which ads you get depends on data/ads.json:
##   "environment": "test"        -> Google's public TEST ad unit (safe: never earns or risks real money)
##   "environment": "production"  -> your own rewarded ad unit from the AdMob console
## The AdMob *App* id lives in Project Settings > admob > general > android > app_id (also a test id by default).
##
## Contract with AdManager: show_finished is emitted exactly once per show_ad(), and SUCCESS only after the
## SDK's "user earned reward" callback. A closed-without-reward ad is CANCELLED.

## Emitted once the AdMob SDK is initialised (the banner waits for this).
signal sdk_ready

const PLACEHOLDER := "REPLACE_WITH_YOUR_REWARDED_AD_UNIT_ID"
## Google's published sample id for Android rewarded ads.
const TEST_UNIT := "ca-app-pub-3940256099942544/5224354917"
## Safety net: if the SDK never reports the end of an ad, give the game back control.
const SHOW_TIMEOUT := 180.0
const INIT_TIMEOUT := 10.0

var unit_id := TEST_UNIT

var _ad: RewardedAd = null
var _initialized := false
var _initializing := false
var _loading := false
var _showing := false
var _earned := false
var _retry_after := 0.0
var _failures := 0
var _show_token := 0
var _retry_scheduled := false


func _init(rewarded_unit_id: String = TEST_UNIT) -> void:
	provider_name = "admob"
	unit_id = rewarded_unit_id


func is_supported() -> bool:
	return OS.has_feature("android") and unit_id != "" and unit_id != PLACEHOLDER


## True when the player's region requires a way to reopen the ad-consent choices (EEA/UK). The consent
## information is known after the first startup check, so this is false until then.
func privacy_options_required() -> bool:
	return is_supported() and UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
			== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


## Opens Google's privacy-options form; `on_done` runs when the player closes it (or if it could not open).
func show_privacy_options(on_done: Callable = Callable()) -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_error: FormError) -> void:
		if on_done.is_valid():
			on_done.call())


func is_sdk_ready() -> bool:
	return _initialized


func is_loaded() -> bool:
	return _ad != null and not _showing


## Initialises the SDK (once) and loads one rewarded ad. Cheap to call often: it does nothing while busy or
## while backing off after a failure.
func load_ad() -> void:
	if not is_supported():
		load_finished.emit(false, "AdMob is not available")
		return
	if _loading or _initializing or _showing or _ad != null:
		return
	if Time.get_ticks_msec() / 1000.0 < _retry_after:
		return
	if not _initialized:
		_initialize()
		return
	_load()


func show_ad(_parent: Control, _placement: StringName) -> void:
	if _ad == null or _showing:
		show_finished.emit(AdTypes.Result.NOT_AVAILABLE)
		return
	var ad := _ad
	_showing = true
	_earned = false
	_show_token += 1
	var token := _show_token
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_showed_full_screen_content = func() -> void: show_started.emit()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void:
		_finish_show(ad, token, AdTypes.Result.SUCCESS if _earned else AdTypes.Result.CANCELLED)
	callbacks.on_ad_failed_to_show_full_screen_content = func(error: AdError) -> void:
		print("AdMob: ad failed to show: ", error.message)
		_finish_show(ad, token, AdTypes.Result.SHOW_ERROR)
	ad.full_screen_content_callback = callbacks
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void: _earned = true
	ad.show(listener)
	_watchdog(token, ad)


# --- Internals ---------------------------------------------------------------------------------

func _initialize() -> void:
	StartupTrace.mark("AdMob: _initialize (consent request) begin")
	_initializing = true
	# Ask for consent first (needed in the EEA/UK); if anything goes wrong or takes too long, start anyway:
	# a missing consent form must never stop the game's ads from working in a test build.
	var started := {"done": false}
	var proceed := func() -> void:
		if started["done"]:
			return
		started["done"] = true
		_start_sdk()
	var request := ConsentRequestParameters.new()
	if AdConfig.is_test() and AdConfig.consent_debug_geography() == "eea":
		# Test builds only: pretend to be in the EEA so the consent form and privacy-options button can be tried.
		request.consent_debug_settings = ConsentDebugSettings.new()
		request.consent_debug_settings.debug_geography = DebugGeography.Values.EEA
	StartupTrace.mark("AdMob: consent request object built")
	UserMessagingPlatform.consent_information.update(request,
		func() -> void:
			StartupTrace.mark("AdMob: consent info updated (callback)")
			if UserMessagingPlatform.consent_information.get_is_consent_form_available():
				UserMessagingPlatform.load_consent_form(
					func(form: ConsentForm) -> void: form.show(func(_error: FormError) -> void: proceed.call()),
					func(_error: FormError) -> void: proceed.call())
			else:
				proceed.call(),
		func(_error: FormError) -> void:
			StartupTrace.mark("AdMob: consent info update failed (callback)")
			proceed.call())
	StartupTrace.mark("AdMob: consent update call returned")
	Engine.get_main_loop().create_timer(INIT_TIMEOUT).timeout.connect(func() -> void: proceed.call())


func _start_sdk() -> void:
	StartupTrace.mark("AdMob: starting SDK")
	var on_init := OnInitializationCompleteListener.new()
	on_init.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_initialized = true
		_initializing = false
		print("AdMob: initialised")
		StartupTrace.mark("AdMob: SDK initialised (callback)")
		sdk_ready.emit()
		_load()
	MobileAds.initialize(on_init)
	# If the SDK never answers (offline), allow another attempt later.
	Engine.get_main_loop().create_timer(INIT_TIMEOUT * 2.0).timeout.connect(func() -> void:
		if not _initialized:
			_initializing = false
			_back_off("initialisation did not finish"))


func _load() -> void:
	if _loading or _ad != null:
		return
	_loading = true
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd) -> void:
		_loading = false
		_failures = 0
		_ad = ad
		PerfStats.event("rewarded_loaded")
		print("AdMob: rewarded ad loaded")
		load_finished.emit(true, "")
	callback.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		_loading = false
		print("AdMob: rewarded ad failed to load: ", error.message)
		_back_off(error.message)
		load_finished.emit(false, error.message)
	RewardedAdLoader.new().load(unit_id, AdRequest.new(), callback)


func _back_off(reason: String) -> void:
	_failures += 1
	var wait := minf(60.0, 5.0 * pow(2.0, minf(float(_failures - 1), 4.0)))
	_retry_after = Time.get_ticks_msec() / 1000.0 + wait
	print("AdMob: will retry in %d s (%s)" % [int(wait), reason])
	# Retry by itself: a failed first load (e.g. a brief network drop at startup) must not leave ads off until
	# some screen happens to ask for one.
	if not _retry_scheduled:
		_retry_scheduled = true
		Engine.get_main_loop().create_timer(wait + 0.1).timeout.connect(func() -> void:
			_retry_scheduled = false
			if is_supported() and _ad == null:
				load_ad())


func _finish_show(ad: RewardedAd, token: int, result: AdTypes.Result) -> void:
	if token != _show_token or not _showing:
		return  # already finished (for example by the safety timeout)
	_showing = false
	if is_instance_valid(ad):
		ad.destroy()
	if _ad == ad:
		_ad = null
	show_finished.emit(result)


func _watchdog(token: int, ad: RewardedAd) -> void:
	Engine.get_main_loop().create_timer(SHOW_TIMEOUT).timeout.connect(func() -> void:
		if _showing and token == _show_token:
			print("AdMob: no end-of-ad callback, releasing the game")
			_finish_show(ad, token, AdTypes.Result.CANCELLED))
