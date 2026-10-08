class_name MissionManager
extends RefCounted
## Data-driven missions (data/missions.json). Daily missions rotate by date.

const DAILY_COUNT := 3


static func _state() -> Dictionary:
	return Save.data["missions"]


## Makes sure today's daily missions are chosen; clears yesterday's progress.
static func refresh_daily() -> void:
	var state := _state()
	var today := Time.get_date_string_from_system()
	if state["daily_date"] == today and not (state["daily_ids"] as Array).is_empty():
		return
	for id in state["daily_ids"]:
		state["progress"].erase(id)
		state["claimed"].erase(id)
	var pool: Array[String] = []
	for def: Dictionary in GameData.table("missions"):
		if def["pool"] == "daily":
			pool.append(def["id"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today)
	var chosen: Array = []
	while chosen.size() < mini(DAILY_COUNT, pool.size()):
		var pick := pool[rng.randi() % pool.size()]
		if not (pick in chosen):
			chosen.append(pick)
	state["daily_date"] = today
	state["daily_ids"] = chosen
	Save.request_save()


## Returns [{def, progress, done, claimed}] for "daily" or "regular".
static func list(pool_name: String) -> Array[Dictionary]:
	refresh_daily()
	var state := _state()
	var result: Array[Dictionary] = []
	for def: Dictionary in GameData.table("missions"):
		if def["pool"] != pool_name:
			continue
		if pool_name == "daily" and not (def["id"] in state["daily_ids"]):
			continue
		var progress := float(state["progress"].get(def["id"], 0.0))
		result.append({
			"def": def,
			"progress": minf(progress, float(def["target"])),
			"done": progress >= float(def["target"]),
			"claimed": state["claimed"].has(def["id"]),
		})
	return result


static func claimable_count() -> int:
	var count := 0
	for pool_name in ["daily", "regular"]:
		for entry in list(pool_name):
			if entry["done"] and not entry["claimed"]:
				count += 1
	return count


static func submit_run(stats: RunStats) -> void:
	refresh_daily()
	var state := _state()
	var values := stats.mission_values()
	for def: Dictionary in GameData.table("missions"):
		var id: String = def["id"]
		if def["pool"] == "daily" and not (id in state["daily_ids"]):
			continue
		if state["claimed"].has(id):
			continue
		var value := float(values.get(def["stat"], 0.0))
		var current := float(state["progress"].get(id, 0.0))
		if def["scope"] == "total":
			current += value
		else:
			current = maxf(current, value)
		state["progress"][id] = minf(current, float(def["target"]))


## Pays out a completed mission. Returns {coins, xp} or an empty dictionary.
static func claim(id: String) -> Dictionary:
	var state := _state()
	var def := GameData.by_id("missions", id)
	if def.is_empty() or state["claimed"].has(id):
		return {}
	if float(state["progress"].get(id, 0.0)) < float(def["target"]):
		return {}
	state["claimed"][id] = true
	var coins := int(def["coins"])
	var xp := int(def["xp"])
	Save.add_coins(coins)
	Save.profile["xp"] = int(Save.profile["xp"]) + xp
	while int(Save.profile["xp"]) >= Progression.xp_for_level(int(Save.profile["level"])):
		Save.profile["xp"] = int(Save.profile["xp"]) - Progression.xp_for_level(int(Save.profile["level"]))
		Save.profile["level"] = int(Save.profile["level"]) + 1
	Save.request_save()
	return {"coins": coins, "xp": xp}
