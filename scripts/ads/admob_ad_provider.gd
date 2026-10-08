class_name AdMobAdProvider
extends RewardedAdProvider
## Production backend skeleton for Android rewarded ads.
##
## To go live:
##   1. Add a Godot 4 AdMob plugin to the Android export (it registers an engine singleton).
##   2. Put your real ad-unit id in AD_UNIT_ID and set "environment" to "production" in data/ads.json.
##   3. Map the plugin's callbacks onto the three signals below. Emit SUCCESS only from the
##      plugin's "user earned reward" callback, never from "ad closed".
##
## Until then this provider reports itself as unsupported, so the game safely hides ad offers.

const SINGLETON := "AdMob"
const AD_UNIT_ID := "REPLACE_WITH_YOUR_REWARDED_AD_UNIT_ID"

var _plugin: Object


func _init() -> void:
	provider_name = "admob"
	if OS.has_feature("android") and Engine.has_singleton(SINGLETON):
		_plugin = Engine.get_singleton(SINGLETON)


func is_supported() -> bool:
	return _plugin != null and AD_UNIT_ID != "REPLACE_WITH_YOUR_REWARDED_AD_UNIT_ID"


func is_loaded() -> bool:
	return false # Return the plugin's "rewarded ad loaded" state here.


func load_ad() -> void:
	load_finished.emit(false, "AdMob plugin not wired up")


func show_ad(_parent: Control, _placement: StringName) -> void:
	show_finished.emit(AdTypes.Result.NOT_AVAILABLE)
