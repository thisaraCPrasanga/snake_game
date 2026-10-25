class_name GameData
extends RefCounted
## Loads and caches the JSON tables in res://data.

static var _tables: Dictionary = {}


static func table(table_name: String) -> Array:
	if not _tables.has(table_name):
		_tables[table_name] = _read("res://data/%s.json" % table_name)
	return _tables[table_name]


static func by_id(table_name: String, id: Variant) -> Dictionary:
	var wanted := str(id)
	for entry: Dictionary in table(table_name):
		if str(entry.get("id", "")) == wanted:
			return entry
	return {}


static func ids(table_name: String) -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in table(table_name):
		result.append(str(entry.get("id", "")))
	return result


## True when `world_id` exists, is not switched off ("playable": false in worlds.json) and the player has reached its level.
static func world_is_open(world_id: Variant, player_level: int) -> bool:
	var world_def := by_id("worlds", world_id)
	return not world_def.is_empty() and bool(world_def.get("playable", true)) and player_level >= int(world_def.get("level", 1))


static func color_of(entry: Dictionary, key: String, fallback: Color = Color.WHITE) -> Color:
	if entry.has(key):
		return Color.html(str(entry[key]))
	return fallback


static func _read(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("GameData: cannot open %s" % path)
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		return parsed
	push_error("GameData: %s is not a JSON array" % path)
	return []
