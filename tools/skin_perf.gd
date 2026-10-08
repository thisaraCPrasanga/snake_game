extends Node


func _ready() -> void:
	var start := Time.get_ticks_usec()
	var count := 0
	for color in [DS.PRIMARY, DS.SUCCESS, DS.WARNING, DS.ACCENT, DS.DANGER, DS.MUTED, DS.GOLD, DS.SECONDARY]:
		for kind in Skins.Kind.values():
			Skins.box(color, kind, DS.RADIUS_LG)
			count += 1
	var elapsed := (Time.get_ticks_usec() - start) / 1000.0
	print("skins: %d variants in %.1f ms (%.2f ms each)" % [count, elapsed, elapsed / count])
	get_tree().quit()
