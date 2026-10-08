class_name StreakManager
extends RefCounted
## Daily login streak. Claim once per calendar day; claim on consecutive days and the reward grows over a 7 day
## cycle (then the cycle repeats and the streak keeps counting). Miss a day and the streak restarts at day 1.
## Dates are local calendar days; every function takes an optional date so tests can fake the calendar.

const REWARDS: Array[int] = [20, 30, 40, 60, 80, 100, 200]

## The popup opens once per app session so it never nags.
static var popup_shown := false


static func _state() -> Dictionary:
	return Save.data["streak"]


static func today_string() -> String:
	return Time.get_date_string_from_system()


## Days since 1970-01-01 for a "YYYY-MM-DD" string, -1 for an empty string.
static func day_number(date: String) -> int:
	if date == "":
		return -1
	return int(floor(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400.0))


## {claimable, current, next_streak, slot, amount, claimed_through, broken}
##  current          streak shown to the player (0 once it has been broken)
##  slot             index (0..6) of the day that can be claimed now / next
##  claimed_through  index of the last claimed day in the current cycle (-1 when none)
static func status(on_date: String = "") -> Dictionary:
	var date := on_date if on_date != "" else today_string()
	var state := _state()
	var last := day_number(str(state["last_date"]))
	var now := day_number(date)
	var count := int(state["count"])
	var gap := now - last if last >= 0 else 999
	var claimable := last < 0 or gap >= 1
	var continuing := last >= 0 and gap == 1
	var alive := last >= 0 and gap <= 1
	var next_streak := count + 1 if continuing else 1
	var slot := (next_streak - 1) % REWARDS.size()
	var claimed_through := -1
	if claimable:
		claimed_through = slot - 1 if continuing else -1
	elif count > 0:
		claimed_through = (count - 1) % REWARDS.size()
	return {
		"claimable": claimable,
		"current": count if alive else 0,
		"next_streak": next_streak,
		"slot": slot,
		"amount": REWARDS[slot],
		"claimed_through": claimed_through,
		"broken": claimable and last >= 0 and gap > 1,
	}


static func claimable(on_date: String = "") -> bool:
	return bool(status(on_date)["claimable"])


## Pays today's reward. Returns the coins paid, 0 when it was already claimed (or the clock went backwards).
static func claim(on_date: String = "") -> int:
	var info := status(on_date)
	if not bool(info["claimable"]):
		return 0
	var state := _state()
	state["last_date"] = on_date if on_date != "" else today_string()
	state["count"] = int(info["next_streak"])
	state["best"] = maxi(int(state["best"]), int(state["count"]))
	var amount := int(info["amount"])
	Save.add_coins(amount)
	Analytics.track("streak_claimed", {"day": int(info["next_streak"])})
	Save.save_game()
	return amount
