class_name DnaManager
extends RefCounted
## Long-term cosmetic collection: gather DNA fragments to unlock the secret HELIX skin.
## Fragments come from normal play (long runs, bosses, portal challenges) and, optionally, a rewarded ad.
## The reward is purely cosmetic.

const SKIN_ID := "helix"
const PLACEMENT := &"dna_fragment"


static func required() -> int:
	return int(AdConfig.reward("dna_required", 10))


static func _state() -> Dictionary:
	return Save.data["dna"]


static func fragments() -> int:
	return int(_state()["fragments"])


static func is_unlocked() -> bool:
	return bool(_state()["unlocked"])


## Adds fragments. Returns true if this unlocked the secret skin.
static func add(count: int) -> bool:
	if count <= 0 or is_unlocked():
		return false
	var state := _state()
	state["fragments"] = mini(required(), int(state["fragments"]) + count)
	if int(state["fragments"]) >= required():
		state["unlocked"] = true
		Save.unlock("skins", SKIN_ID)
		Save.save_game()
		return true
	Save.request_save()
	return false


## Called once per finished run. Returns fragments earned (sets stats.dna_unlocked if the skin unlocked).
static func note_run(stats: RunStats) -> int:
	var gained := 0
	if stats.mode_id == "portal":
		if stats.orbs >= int(AdConfig.reward("portal_fragment_orbs", 15)):
			gained += 1
	else:
		if stats.time >= float(AdConfig.reward("dna_run_seconds", 45.0)):
			var state := _state()
			state["qualifying_runs"] = int(state["qualifying_runs"]) + 1
			if int(state["qualifying_runs"]) % int(AdConfig.reward("dna_runs_per_fragment", 4)) == 0:
				gained += 1
		gained += stats.bosses_defeated
	if gained > 0 and not is_unlocked():
		if add(gained):
			stats.dna_unlocked = true
	else:
		gained = 0
	return gained


## Runs inside the AdManager reward callback (after a completed ad).
static func grant_ad_fragment() -> bool:
	Analytics.track("dna_reward_used", {"fragments": fragments() + 1})
	return add(1)
