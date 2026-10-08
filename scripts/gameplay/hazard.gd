class_name Hazard
extends RefCounted
## A single dangerous cell. Harmless while `warn` > 0, lethal afterwards.

enum Kind { BARRIER, TOXIN, MINE, LASER, STORM, DOOR }

const DOOR_CYCLE := 3.6
const DOOR_OPEN := 1.8

var cell: Vector2i
var kind: Kind
var warn: float
var life: float
var max_life: float
var age := 0.0


func _init(at: Vector2i, hazard_kind: Kind, warn_time: float, lifetime: float) -> void:
	cell = at
	kind = hazard_kind
	warn = warn_time
	life = lifetime
	max_life = lifetime


func is_lethal() -> bool:
	if kind == Kind.DOOR:
		return warn <= 0.0 and fposmod(age, DOOR_CYCLE) >= DOOR_OPEN
	return warn <= 0.0


## Dash and Fire can destroy these safely.
func is_breakable() -> bool:
	return kind == Kind.BARRIER or kind == Kind.TOXIN


func color() -> Color:
	match kind:
		Kind.TOXIN: return Config.GREEN
		Kind.MINE: return Config.ORANGE
		Kind.LASER: return Config.RED
		Kind.STORM: return Config.YELLOW
		Kind.DOOR: return Config.ICE
		_: return Config.MAGENTA


func update(dt: float) -> void:
	if warn > 0.0:
		warn -= dt
	else:
		life -= dt
		age += dt


func is_expired() -> bool:
	return life <= 0.0
