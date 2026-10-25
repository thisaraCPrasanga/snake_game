class_name StartupTrace
extends RefCounted
## Start-up timing marks. Time.get_ticks_msec() counts from the moment the engine started, so the gap between the Android
## process start and the first mark is the engine/native part, and the gaps between marks are our own scripts.
## Test builds print the marks ("STARTUP <ms> <what>"; read them with: adb logcat -s godot). Production builds print nothing.


static func mark(label: String) -> void:
	if AdConfig.environment() == "production":
		return
	print("STARTUP %6d ms  %s" % [Time.get_ticks_msec(), label])
