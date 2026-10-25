class_name Progression
extends RefCounted
## XP, levels, coins and lifetime statistics.


static func xp_for_level(level: int) -> int:
	return 100 + (level - 1) * 60


static func level_progress() -> float:
	var level := int(Save.profile["level"])
	return float(int(Save.profile["xp"])) / float(xp_for_level(level))


## Adds XP, handling level-ups. Returns how many levels were gained.
static func add_xp(amount: int) -> int:
	var profile: Dictionary = Save.profile
	profile["xp"] = int(profile["xp"]) + amount
	var gained := 0
	while int(profile["xp"]) >= xp_for_level(int(profile["level"])):
		profile["xp"] = int(profile["xp"]) - xp_for_level(int(profile["level"]))
		profile["level"] = int(profile["level"]) + 1
		profile["coins"] = int(profile["coins"]) + 25 * int(profile["level"])
		gained += 1
	Save.request_save()
	return gained


## Worlds and snakes whose level requirement was crossed going from `old_level` to `new_level`.
static func unlocks_between(old_level: int, new_level: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for world: Dictionary in GameData.table("worlds"):
		var level := int(world.get("level", 1))
		if not bool(world.get("hidden", false)) and bool(world.get("playable", true)) and level > old_level and level <= new_level:
			result.append({"kind": "NEW WORLD", "name": str(world["name"])})
	for snake: Dictionary in GameData.table("snakes"):
		var level := int(snake.get("level", 1))
		if level > old_level and level <= new_level:
			result.append({"kind": "NEW SNAKE", "name": str(snake["name"])})
	return result


## Coins a run is worth at this moment for `score` (the HUD shows this as "+N" while playing). It is the only place
## the coin formula lives: compute_rewards() pays exactly what this returns at the end of the run.
static func coins_for(stats: RunStats, score: int) -> int:
	if stats.mode_id == "portal":
		return stats.orbs * int(AdConfig.reward("portal_coins_per_orb", 4))
	var coins := score / 60 + stats.bonus_coins + stats.orbs / 10
	if stats.victory:
		coins += 100
	return int(round(coins * Difficulty.reward_mult(stats.tier)))


## Fills stats.coins and stats.xp from how the run went.
static func compute_rewards(stats: RunStats) -> void:
	stats.coins = coins_for(stats, stats.score)
	if stats.mode_id == "portal":
		stats.xp = stats.orbs * int(AdConfig.reward("portal_xp_per_orb", 3))
		return
	stats.xp = stats.score / 12 + int(stats.time / 2.0) + stats.kills * 5
	if stats.victory:
		stats.xp += 150
	stats.xp = int(round(stats.xp * Difficulty.reward_mult(stats.tier)))


## Commits a finished run to the save file. Call exactly once per run.
static func apply_run(stats: RunStats) -> void:
	compute_rewards(stats)
	var profile: Dictionary = Save.profile
	profile["coins"] = int(profile["coins"]) + stats.coins
	profile["xp"] = int(profile["xp"]) + stats.xp
	profile["runs"] = int(profile["runs"]) + 1
	stats.leveled_up = 0
	while int(profile["xp"]) >= xp_for_level(int(profile["level"])):
		profile["xp"] = int(profile["xp"]) - xp_for_level(int(profile["level"]))
		profile["level"] = int(profile["level"]) + 1
		profile["coins"] = int(profile["coins"]) + 25 * int(profile["level"])
		stats.leveled_up += 1

	var scores: Dictionary = Save.data["high_scores"]
	var mode_id := stats.mode_id
	if mode_id == "daily":
		var daily: Dictionary = Save.data["daily"]
		var today := Time.get_date_string_from_system()
		if daily["date"] != today:
			daily["date"] = today
			daily["best"] = 0
		if stats.score > int(daily["best"]):
			daily["best"] = stats.score
	if mode_id != "portal" and stats.score > int(scores.get(mode_id, 0)):
		scores[mode_id] = stats.score
		stats.new_best = stats.score > 0

	var totals: Dictionary = Save.data["stats"]
	totals["score"] = int(totals["score"]) + stats.score
	totals["orbs"] = int(totals["orbs"]) + stats.orbs
	totals["kills"] = int(totals["kills"]) + stats.kills
	totals["time"] = float(totals["time"]) + stats.time
	totals["longest"] = maxi(int(totals["longest"]), stats.max_length)
	totals["combo"] = maxi(int(totals["combo"]), stats.max_combo)
	totals["bosses"] = int(totals["bosses"]) + stats.bosses_defeated
	totals["best_time"] = maxf(float(totals["best_time"]), stats.time)

	stats.dna_gained = DnaManager.note_run(stats)
	stats.skill_levelups = SkillMastery.award(stats.skill_uses)
	MissionManager.submit_run(stats)
	Save.request_save()
