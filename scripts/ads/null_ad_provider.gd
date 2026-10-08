class_name NullAdProvider
extends RewardedAdProvider
## No-ad backend: used on Windows, or in production when no SDK is configured. Never grants anything.


func _init() -> void:
	provider_name = "none"
