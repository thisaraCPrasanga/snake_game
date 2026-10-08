class_name Orb
extends RefCounted

var cell: Vector2i
var kind: StringName = &"normal"
var value := 10
var growth := 1
var energy := 7.0
var ttl := -1.0
var age := 0.0


func _init(at: Vector2i = Vector2i.ZERO, orb_kind: StringName = &"normal") -> void:
	cell = at
	kind = orb_kind
	var def: Dictionary = Config.ORB_KINDS[orb_kind]
	value = def["value"]
	growth = def["growth"]
	energy = def["energy"]
	ttl = def["ttl"]


func color() -> Color:
	match kind:
		&"big": return Config.MAGENTA
		&"rare": return Config.YELLOW
		&"charge": return Color("#ffd75e")
		&"drop": return Config.GREEN
		_: return Config.CYAN
