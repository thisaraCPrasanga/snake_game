class_name Difficulty
extends RefCounted
## Smoothed difficulty level derived from time, length, score and world.
## Everything that scales with difficulty reads from here so tuning lives in one place.

## Player-chosen game level (EASY / NORMAL / HARD). Each value multiplies one aspect of the difficulty curve:
## tick = snake step time (higher = slower), ramp = how fast difficulty rises, enemies = enemy count and spawn rate,
## enemy_period = enemy step time (higher = slower enemies), hazards = hazard count and rate, shift = time between SHIFTs,
## intel = enemy pathing smartness, reward = coin and XP multiplier.
const NAMES: Array[String] = ["EASY", "NORMAL", "HARD"]
const SUMMARY: Array[String] = [
	"Slower snake, fewer enemies, more time between SHIFTs. Rewards x0.8.",
	"The standard challenge.",
	"Faster snake, more enemies, SHIFTs come sooner. Rewards x1.25.",
]
const PROFILES: Array[Dictionary] = [
	{"tick": 1.32, "ramp": 0.55, "enemies": 0.6, "enemy_period": 1.25, "hazards": 0.55, "shift": 1.4, "intel": 0.7, "reward": 0.8},
	{"tick": 1.0, "ramp": 1.0, "enemies": 1.0, "enemy_period": 1.0, "hazards": 1.0, "shift": 1.0, "intel": 1.0, "reward": 1.0},
	{"tick": 0.88, "ramp": 1.3, "enemies": 1.3, "enemy_period": 0.9, "hazards": 1.3, "shift": 0.8, "intel": 1.15, "reward": 1.25},
]

var level := 0.0
var scale := 1.0
var cap := 10.0
var world_index := 0
var tier := 1
var _profile: Dictionary = PROFILES[1]


## The level the player picked. A brand new player starts on EASY, existing players keep NORMAL.
static func current_tier() -> int:
	var chosen := int(Save.settings.get("difficulty", -1))
	if chosen < 0:
		chosen = 0 if int(Save.profile["runs"]) == 0 else 1
		Save.settings["difficulty"] = chosen
		Save.request_save()
	return clampi(chosen, 0, 2)


## Daily Challenge and the Portal bonus are always NORMAL so everyone plays the same thing.
static func tier_for_mode(mode: Dictionary) -> int:
	return 1 if str(mode.get("id", "")) in ["daily", "portal"] else current_tier()


static func reward_mult(tier_index: int) -> float:
	return float(PROFILES[clampi(tier_index, 0, 2)]["reward"])


func configure(mode: Dictionary, world_idx: int, tier_index: int = 1) -> void:
	tier = clampi(tier_index, 0, 2)
	_profile = PROFILES[tier]
	scale = float(mode.get("difficulty_scale", 1.0)) * float(_profile["ramp"])
	cap = float(mode.get("difficulty_cap", 10.0))
	world_index = world_idx


## `world` is a GameWorld; it is typed as Object on purpose, so that showing the menu (which uses this class for the speed
## names) does not force the whole gameplay engine to be loaded at start-up.
func update(world: Object, dt: float) -> void:
	var from_time: float = float(world.time) / 50.0
	var from_length := maxf(0.0, world.player.length - 6.0) / 14.0
	var from_score: float = float(world.score) / 1200.0
	var target := minf(cap, (from_time + from_length + from_score) * scale + world_index)
	# Rise slowly, fall quickly, so spikes never feel sudden.
	var rate := 0.06 if target > level else 0.25
	level = move_toward(level, target, rate * dt)


func tick_time() -> float:
	return lerpf(Config.START_TICK, Config.MIN_TICK, clampf(level / 10.0, 0.0, 1.0)) * float(_profile["tick"])


func enemy_cap() -> int:
	return clampi(int(round((1.0 + level * 0.7) * float(_profile["enemies"]))), 1, 9)


func enemy_spawn_interval() -> float:
	return clampf((11.0 - level * 0.7) / float(_profile["enemies"]), 4.0, 16.0)


## Multiplier applied to enemy movement period (lower = faster).
func enemy_period_mult() -> float:
	return lerpf(1.0, 0.65, clampf(level / 10.0, 0.0, 1.0)) * float(_profile["enemy_period"])


func enemy_hp_bonus() -> int:
	return 1 if level >= 6.0 else 0


## 0..1, how smart enemy pathing is.
func intelligence() -> float:
	return clampf((0.25 + level / 10.0) * float(_profile["intel"]), 0.15, 1.0)


func hazard_cap() -> int:
	return clampi(int(level * 0.9 * float(_profile["hazards"])), 0, 8)


func hazard_interval() -> float:
	return clampf((14.0 - level) / float(_profile["hazards"]), 5.0, 22.0)


func shift_interval_mult() -> float:
	return lerpf(1.0, 0.65, clampf(level / 10.0, 0.0, 1.0)) * float(_profile["shift"])


func orb_target() -> int:
	return 1 + (1 if level >= 4.0 else 0)
