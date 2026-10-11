class_name Links
extends RefCounted
## Web addresses the game opens (data/links.json). The privacy policy row in Settings stays hidden until a real
## https address is set there, so a guessed or placeholder address can never ship.

const PATH := "res://data/links.json"

## Tests set this to try a value without touching the file (null = read the file).
static var test_privacy_url: Variant = null


## The privacy policy address, or "" when none is configured (or the configured text is not a usable https address).
static func privacy_policy_url() -> String:
	var raw := str(test_privacy_url) if test_privacy_url != null else _read("privacy_policy_url")
	raw = raw.strip_edges()
	return raw if is_valid_https_url(raw) else ""


static func is_valid_https_url(url: String) -> bool:
	if not url.begins_with("https://") or url.length() < 12:
		return false
	for bad: String in [" ", "\t", "\n", "\r", "<", ">", "\"", "'", "\\"]:
		if url.contains(bad):
			return false
	var host := url.trim_prefix("https://").split("/")[0]
	if not host.contains(".") or host.begins_with(".") or host.ends_with(".") or host.contains(".."):
		return false
	var lowered := url.to_lower()
	for placeholder: String in ["replace", "example", "placeholder", "todo", "your_", "your-"]:
		if lowered.contains(placeholder):
			return false
	return true


static func _read(key: String) -> String:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return ""
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return str(parsed.get(key, "")) if parsed is Dictionary else ""
