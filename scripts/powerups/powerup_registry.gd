class_name PowerUpRegistry
extends RefCounted
## Single place that maps power-up ids to implementations. Add new ones here and in powerups.json.


static func create(id: StringName, duration_override: float = -1.0) -> PowerUp:
	var power: PowerUp
	match id:
		&"dash": power = DashPower.new()
		&"shield": power = ShieldPower.new()
		&"ghost": power = GhostPower.new()
		&"freeze": power = FreezePower.new()
		&"bomb": power = BombPower.new()
		&"teleport": power = TeleportPower.new()
		&"flame": power = FlamePower.new()
		_:
			push_error("Unknown power-up '%s'" % id)
			return null
	power.setup(GameData.by_id("powerups", id), duration_override)
	return power


## Random id weighted by powerups.json. `boosts` raises the weight of specific ids.
static func random_id(rng: RandomNumberGenerator, boosts: Dictionary = {}) -> StringName:
	var total := 0.0
	var entries: Array = []
	for def: Dictionary in GameData.table("powerups"):
		var weight := float(def.get("weight", 0.0)) * float(boosts.get(def["id"], 1.0))
		if weight > 0.0:
			total += weight
			entries.append([StringName(def["id"]), weight])
	var roll := rng.randf() * total
	for entry: Array in entries:
		roll -= float(entry[1])
		if roll <= 0.0:
			return entry[0]
	return &"dash"
