class_name RewardedAdProvider
extends RefCounted
## Interface every advertising backend implements. The game only ever talks to AdManager.
##
##   AdManager -> RewardedAdProvider -> platform implementation (development / AdMob / none)

signal load_finished(success: bool, reason: String)
signal show_started
signal show_finished(result: AdTypes.Result)

var provider_name := "base"


## False when this backend can never show ads on this platform (e.g. no SDK).
func is_supported() -> bool:
	return false


## True when an ad is loaded and ready to show.
func is_loaded() -> bool:
	return false


func load_ad() -> void:
	load_finished.emit(false, "not supported")


## Shows the ad. Must emit show_finished exactly once; SUCCESS only if the SDK reports completion.
func show_ad(_parent: Control, _placement: StringName) -> void:
	show_finished.emit(AdTypes.Result.NOT_AVAILABLE)
