class_name Shift
extends RefCounted
## Base class for arena SHIFT events. Override the hooks you need.

var id: StringName = &""
var display_name := ""
var hint := ""
var color := Color.WHITE
var duration := 10.0
var warning_time := 2.5
var cooldown_range := Vector2(11.0, 16.0)
var weight := 1.0
var min_difficulty := 0.0
var extreme := false
var elapsed := 0.0


## Id used to look this shift up in shifts.json.
func shift_id() -> StringName:
	return &""


func setup(def: Dictionary) -> void:
	id = StringName(def["id"])
	display_name = str(def["name"])
	hint = str(def.get("hint", ""))
	color = GameData.color_of(def, "color")
	duration = float(def["duration"])
	warning_time = float(def.get("warning", 2.5))
	var cooldown: Array = def.get("cooldown", [11, 16])
	cooldown_range = Vector2(float(cooldown[0]), float(cooldown[1]))
	weight = float(def.get("weight", 1.0))
	min_difficulty = float(def.get("min_difficulty", 0.0))
	extreme = bool(def.get("extreme", false))


## Fraction (0..1) of the effect that should be visible; fades in and out.
func intensity() -> float:
	return clampf(minf(elapsed / 0.6, (duration - elapsed) / 0.6), 0.0, 1.0)


func on_warning(_world: GameWorld) -> void:
	pass


func on_start(_world: GameWorld) -> void:
	elapsed = 0.0


func on_update(_world: GameWorld, _dt: float) -> void:
	pass


func on_end(_world: GameWorld) -> void:
	pass


func apply_modifiers(_world: GameWorld) -> void:
	pass


## Drawn over the arena in arena-local pixel coordinates.
func draw_effect(_canvas: CanvasItem, _world: GameWorld, _time: float) -> void:
	pass
