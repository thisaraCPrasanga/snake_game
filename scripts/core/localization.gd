class_name Localization
extends RefCounted
## Language-ready UI: every visible string is its own translation key, so adding a
## language only requires dropping data/lang/<code>.json (key -> translated text).

const LANGUAGES: Array[String] = ["en"]


static func load_all() -> void:
	for code in LANGUAGES:
		var path := "res://data/lang/%s.json" % code
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not (parsed is Dictionary):
			continue
		var translation := Translation.new()
		translation.locale = code
		for key: String in parsed:
			if not key.begins_with("_"):
				translation.add_message(key, str(parsed[key]))
		TranslationServer.add_translation(translation)
	apply(str(Save.settings.get("language", "en")))


static func apply(code: String) -> void:
	TranslationServer.set_locale(code if code in LANGUAGES else "en")
