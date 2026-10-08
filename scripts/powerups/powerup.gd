class_name PowerUp
extends RefCounted
## Base class for every ability. Subclasses override only what they need.

var id: StringName = &""
var display_name := ""
var description := ""
var color := Color.WHITE
var duration := 0.0
var remaining := 0.0
var strength := 1.0
## Mastery level (1-5) this instance was created with.
var mastery := 1


func setup(def: Dictionary, duration_override: float = -1.0) -> void:
	id = StringName(def.get("id", ""))
	display_name = str(def.get("name", ""))
	description = str(def.get("desc", ""))
	color = GameData.color_of(def, "color")
	duration = float(def.get("duration", 0.0)) if duration_override < 0.0 else duration_override
	mastery = SkillMastery.level(id)
	if duration > 0.0:
		duration += SkillMastery.duration_bonus(id, mastery)


func is_instant() -> bool:
	return duration <= 0.0


func can_activate(_world: GameWorld) -> bool:
	return true


func activate(_world: GameWorld) -> void:
	remaining = duration


func update(_world: GameWorld, dt: float) -> void:
	remaining -= dt


## Called every frame while active, before movement is resolved.
func apply_modifiers(_world: GameWorld) -> void:
	pass


func deactivate(_world: GameWorld) -> void:
	pass
