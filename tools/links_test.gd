extends Node
## The privacy policy link: only real https addresses are accepted, nothing ships by default, and the Settings row is
## hidden until an address is configured.
##   godot --headless --path . res://tools/links_test.tscn

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print("  %s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _labels(node: Node, found: Array[String]) -> void:
	if node is Label:
		found.append((node as Label).text)
	for child in node.get_children():
		_labels(child, found)


func _settings_texts() -> Array[String]:
	var host := Control.new()
	host.size = Vector2(720, 1280)
	add_child(host)
	var screen := SettingsScreen.new()
	host.add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	var texts: Array[String] = []
	_labels(screen, texts)
	host.queue_free()
	return texts


func _ready() -> void:
	# address validation
	_check(Links.is_valid_https_url("https://snake-shift.pages.dev"), "a pages.dev address is accepted")
	_check(Links.is_valid_https_url("https://snake-shift.pages.dev/privacy"), "an address with a path is accepted")
	for bad: String in ["", "   ", "http://snake-shift.pages.dev", "snake-shift.pages.dev", "https://", "https://localhost", "https://a b.com",
			"javascript:alert(1)", "https://REPLACE_WITH_YOUR_URL.com", "https://example.com", "https://snake..dev", "ftp://x.dev/y"]:
		_check(not Links.is_valid_https_url(bad), "rejected: \"%s\"" % bad)

	# nothing ships by default: the repository's configured value is empty or a valid https address, never a guess
	Links.test_privacy_url = null
	var configured := Links.privacy_policy_url()
	_check(configured == "" or Links.is_valid_https_url(configured), "data/links.json holds nothing or a valid https address (now: \"%s\")" % configured)

	# the Settings row
	Links.test_privacy_url = ""
	var hidden := await _settings_texts()
	_check(not hidden.has("Privacy policy"), "no address configured: the Privacy policy row is hidden")
	_check(hidden.has("Rate Snake Shift"), "the other Settings rows are still there")
	Links.test_privacy_url = "http://insecure.example.net"
	var insecure := await _settings_texts()
	_check(not insecure.has("Privacy policy"), "an http (not https) address keeps the row hidden")
	Links.test_privacy_url = "https://snake-shift.pages.dev"
	var shown := await _settings_texts()
	_check(shown.has("Privacy policy"), "a valid https address shows the Privacy policy row")
	_check(Links.privacy_policy_url() == "https://snake-shift.pages.dev", "the configured address is returned unchanged")
	Links.test_privacy_url = null

	print("LINKS RESULT: ", "OK" if _fails == 0 else "FAILED (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
