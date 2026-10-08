class_name SkillMastery
extends RefCounted
## Skill mastery: every skill (DASH, SHIELD, GHOST, FREEZE, BOMB, TELEPORT, FLAME) levels up from 1 to 10 (MASTER) by
## being used in runs, or faster by training with coins. Every level makes the skill a little stronger.
## Mastery is switched off (level 1 for everyone) in the Daily Challenge and the Portal so those stay fair.

const SKILLS: Array[StringName] = [&"dash", &"shield", &"ghost", &"freeze", &"bomb", &"teleport", &"flame"]
const LEVEL_NAMES: Array[String] = ["NOVICE", "BEGINNER", "SKILLED", "ADEPT", "EXPERT", "VETERAN", "PRO", "ELITE", "CHAMPION", "MASTER"]
## Mastery points needed to REACH each level (level 1 is free).
const THRESHOLDS: Array[int] = [0, 5, 14, 28, 48, 75, 110, 155, 210, 280]
const MAX_LEVEL := 10
const TRAIN_POINTS := 4

## Set by GameWorld for the current run.
static var enabled := true


static func _store() -> Dictionary:
	return Save.data["skills"]["points"]


static func points(id: StringName) -> int:
	return int(_store().get(str(id), 0))


static func level_for_points(value: int) -> int:
	var result := 1
	for i in THRESHOLDS.size():
		if value >= THRESHOLDS[i]:
			result = i + 1
	return result


## The level used by gameplay (1 when mastery is switched off for this run).
static func level(id: StringName) -> int:
	return level_for_points(points(id)) if enabled else 1


## The player's real level, for the Skills screen.
static func real_level(id: StringName) -> int:
	return level_for_points(points(id))


## {level, points, floor, next, fraction}. `next` is -1 at MASTER.
static func progress(id: StringName) -> Dictionary:
	var value := points(id)
	var current := level_for_points(value)
	var floor_points: int = THRESHOLDS[current - 1]
	var next := -1 if current >= MAX_LEVEL else int(THRESHOLDS[current])
	var fraction := 1.0 if next < 0 else float(value - floor_points) / float(next - floor_points)
	return {"level": current, "points": value, "floor": floor_points, "next": next, "fraction": clampf(fraction, 0.0, 1.0)}


## Adds `amount` points. Returns the new level when it increased, otherwise 0.
static func add_points(id: StringName, amount: int) -> int:
	var before := real_level(id)
	_store()[str(id)] = points(id) + amount
	var after := real_level(id)
	Save.request_save()
	return after if after > before else 0


## Called once when a run ends with {skill id: times used}. Returns [{id, level}] for every skill that levelled up.
static func award(uses: Dictionary) -> Array[Dictionary]:
	var levelups: Array[Dictionary] = []
	for id: Variant in uses:
		var gained := add_points(StringName(id), int(uses[id]))
		if gained > 0:
			levelups.append({"id": StringName(id), "level": gained})
	return levelups


static func train_cost(id: StringName) -> int:
	var current := real_level(id)
	return -1 if current >= MAX_LEVEL else 40 + 20 * (current - 1)


## Pays coins for TRAIN_POINTS mastery points. {ok, level} where level > 0 means it levelled up.
static func train(id: StringName) -> Dictionary:
	var cost := train_cost(id)
	if cost < 0 or int(Save.profile["coins"]) < cost:
		return {"ok": false, "level": 0}
	Save.profile["coins"] = int(Save.profile["coins"]) - cost
	var gained := add_points(id, TRAIN_POINTS)
	Save.save_game()
	return {"ok": true, "level": gained}


# --- What each level does (every level improves at least one number) ----------------------------

## Extra seconds of effect.
static func duration_bonus(id: StringName, at_level: int) -> float:
	match id:
		&"dash":
			return 0.35 * (at_level - 1)
		&"ghost":
			return 0.6 * (at_level - 1)
		&"freeze":
			return 0.5 * (at_level - 1)
	return 0.0


## Radius growth shared by BOMB / FLAME / TELEPORT: +4 cells over the ten levels.
static func _steps(at_level: int) -> int:
	return int(round((at_level - 1) * 4.0 / 9.0))


## Blast radius of BOMB (base 5) and FLAME (base 4).
static func blast_radius(id: StringName, at_level: int) -> int:
	return (5 if id == &"bomb" else 4) + _steps(at_level)


## Energy (out of 100) a BOMB or FLAME gives back when used.
static func energy_refund(id: StringName, at_level: int) -> float:
	match id:
		&"bomb":
			return 3.0 * (at_level - 1)
		&"flame":
			return 2.0 * (at_level - 1)
	return 0.0


static func teleport_distance(at_level: int) -> int:
	return 6 + _steps(at_level)


## Safe seconds after a TELEPORT lands.
static func teleport_grace(at_level: int) -> float:
	return 0.25 * (at_level - 1)


## How many hits one SHIELD blocks: 1, then 2 from level 5, 3 at MASTER.
static func shield_charges(at_level: int) -> int:
	if at_level >= MAX_LEVEL:
		return 3
	return 2 if at_level >= 5 else 1


## Safe seconds right after the SHIELD blocks a hit.
static func shield_grace(at_level: int) -> float:
	return 1.2 + 0.2 * (at_level - 1)


## Extra slow-down of FREEZE (enemy speed multiplier is reduced by this).
static func freeze_slow(at_level: int) -> float:
	return 0.015 * (at_level - 1)


static func dash_speed(at_level: int) -> float:
	return 1.6 + 0.025 * (at_level - 1)


## Safe seconds after GHOST ends.
static func ghost_grace(at_level: int) -> float:
	return 0.5 + 0.1 * (at_level - 1)


## Player-facing one-liner for a skill at a level.
static func describe(id: StringName, at_level: int) -> String:
	var base := float(GameData.by_id("powerups", id).get("duration", 0.0))
	match id:
		&"dash":
			return "Lasts %.1f s, %.1f%% faster" % [base + duration_bonus(id, at_level), (dash_speed(at_level) - 1.0) * 100.0]
		&"shield":
			var hits := shield_charges(at_level)
			return "Blocks %d hit%s, then %.1f s safe" % [hits, "s" if hits > 1 else "", shield_grace(at_level)]
		&"ghost":
			return "Lasts %.1f s, %.1f s safe after" % [base + duration_bonus(id, at_level), ghost_grace(at_level)]
		&"freeze":
			return "Lasts %.1f s, enemies at %.1f%% speed" % [base + duration_bonus(id, at_level), (0.25 - freeze_slow(at_level)) * 100.0]
		&"bomb":
			return "Blast radius %d, +%d energy back" % [blast_radius(id, at_level), int(energy_refund(id, at_level))]
		&"teleport":
			return "Jumps %d cells, %.2f s safe landing" % [teleport_distance(at_level), teleport_grace(at_level)]
		&"flame":
			return "Burns within %d cells, +%d energy back" % [blast_radius(id, at_level), int(energy_refund(id, at_level))]
	return ""
