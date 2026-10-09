class_name AdConfig
extends RefCounted
## Reads data/ads.json: every ad limit, cooldown and reward amount lives there, not in gameplay code.

const PATH := "res://data/ads.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				_data = parsed
		if _data.is_empty():
			push_error("AdConfig: cannot read %s, ads disabled" % PATH)
			_data = {"environment": "production", "placements": {}, "rewards": {}}
	return _data


static func environment() -> String:
	return str(data().get("environment", "production"))


static func is_development() -> bool:
	return environment() == "development"


## "test": real AdMob SDK with Google's public test ad unit (no real ads, no real money).
static func is_test() -> bool:
	return environment() == "test"


## The rewarded ad unit for the current environment (data/ads.json "admob").
static func rewarded_unit_id() -> String:
	var admob: Dictionary = data().get("admob", {})
	var group: Dictionary = admob.get(environment(), {})
	return str(group.get("rewarded", ""))


static func placement(id: StringName) -> Dictionary:
	return data()["placements"].get(str(id), {})


static func reward(key: String, fallback: Variant = 0) -> Variant:
	return data()["rewards"].get(key, fallback)


static func global_cooldown() -> float:
	return float(data().get("global_cooldown_seconds", 60.0))


static func session_limit() -> int:
	return int(data().get("session_limit", 20))
