class_name StreakManager
extends RefCounted
## Daily login streak. Claim once per calendar day; claim on consecutive days and the reward grows over a 7 day
## cycle (then the cycle repeats and the streak keeps counting). Miss a day and the streak restarts at day 1.
## Dates are local calendar days; every function takes an optional date so tests can fake the calendar, and
## `clock` replaces the device clock for code that has no date argument (the claim panel).
##
## Offline limits: the only clock is the phone's own, so a player who changes the device date can claim more often.
## This cannot be prevented without a server; the code only makes sure a bad clock or save never breaks the feature.

const REWARDS: Array[int] = [20, 30, 40, 60, 80, 100, 200]

## A saved claim date further ahead than this can not come from honest play (crossing the date line moves the local
## date by at most 2 days), so it is treated as a clock jump or damaged data and the streak simply restarts.
const MAX_FUTURE_DAYS := 2

## The popup opens once per app session so it never nags.
static var popup_shown := false

## Test hook: when valid, returns today's "YYYY-MM-DD" instead of reading the device clock.
static var clock: Callable = Callable()


static func _state() -> Dictionary:
	var state: Variant = Save.data.get("streak")
	if not (state is Dictionary):
		state = {"last_date": "", "count": 0, "best": 0}
		Save.data["streak"] = state
	return state


static func today_string() -> String:
	if clock.is_valid():
		return str(clock.call())
	return Time.get_date_string_from_system()


static func _digits(text: String) -> bool:
	for i in text.length():
		if text[i] < "0" or text[i] > "9":
			return false
	return text.length() > 0


## Days since 1970-01-01 for a real "YYYY-MM-DD" date (1970 to 9999), -1 for an empty or invalid string.
static func day_number(date: String) -> int:
	if date.length() != 10 or date[4] != "-" or date[7] != "-":
		return -1
	var y_text := date.substr(0, 4)
	var m_text := date.substr(5, 2)
	var d_text := date.substr(8, 2)
	if not (_digits(y_text) and _digits(m_text) and _digits(d_text)):
		return -1
	var year := int(y_text)
	var month := int(m_text)
	var day := int(d_text)
	if year < 1970 or month < 1 or month > 12 or day < 1:
		return -1
	var leap := (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
	var month_days := [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if day > int(month_days[month - 1]):
		return -1
	# days-from-civil: March-based years make the leap day the last day of the year.
	var y := year - 1 if month <= 2 else year
	var era := y / 400
	var year_of_era := y - era * 400
	var shifted_month := month - 3 if month > 2 else month + 9
	var day_of_year := (153 * shifted_month + 2) / 5 + day - 1
	var day_of_era := year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year
	return era * 146097 + day_of_era - 719468


## {claimable, current, next_streak, slot, amount, claimed_through, broken}
##  current          streak shown to the player (0 once it has been broken)
##  slot             index (0..6) of the day that can be claimed now / next
##  claimed_through  index of the last claimed day in the current cycle (-1 when none)
static func status(on_date: String = "") -> Dictionary:
	var date := on_date if on_date != "" else today_string()
	var state := _state()
	var last := day_number(str(state.get("last_date", "")))
	var now := day_number(date)
	if now < 0:
		now = day_number(Time.get_date_string_from_system())
	var count := maxi(0, int(state.get("count", 0)))
	if last >= 0 and last - now > MAX_FUTURE_DAYS:
		last = -1  # a claim date from the far future: ignore it instead of locking the player out
	var gap := now - last if last >= 0 else 999
	var can_claim := last < 0 or gap >= 1
	var continuing := last >= 0 and gap == 1
	var alive := last >= 0 and gap <= 1
	var next_streak := count + 1 if continuing else 1
	var slot := (next_streak - 1) % REWARDS.size()
	var claimed_through := -1
	if can_claim:
		claimed_through = slot - 1 if continuing else -1
	elif count > 0:
		claimed_through = (count - 1) % REWARDS.size()
	return {
		"claimable": can_claim,
		"current": count if alive else 0,
		"next_streak": next_streak,
		"slot": slot,
		"amount": REWARDS[slot],
		"claimed_through": claimed_through,
		"broken": can_claim and last >= 0 and gap > 1,
	}


static func claimable(on_date: String = "") -> bool:
	return bool(status(on_date)["claimable"])


## Pays today's reward and says what happened: {ok, amount, reason}. reason is "claimed", "already_claimed" (also when
## the clock went backwards) or "save_failed". After a failed save nothing is changed, so the player can try again and
## is never told about coins that would vanish on the next start.
static func claim_detailed(on_date: String = "") -> Dictionary:
	var date := on_date if on_date != "" else today_string()
	var info := status(date)
	if not bool(info["claimable"]):
		return {"ok": false, "amount": 0, "reason": "already_claimed"}
	var state := _state()
	var before := state.duplicate(true)
	var amount := int(info["amount"])
	state["last_date"] = date
	state["count"] = int(info["next_streak"])
	state["best"] = maxi(int(state.get("best", 0)), int(state["count"]))
	Save.add_coins(amount)
	if not Save.save_game():
		for key: String in before:
			state[key] = before[key]
		Save.profile["coins"] = int(Save.profile["coins"]) - amount
		return {"ok": false, "amount": 0, "reason": "save_failed"}
	Analytics.track("streak_claimed", {"day": int(info["next_streak"])})
	return {"ok": true, "amount": amount, "reason": "claimed"}


## Coins paid by claim_detailed(), 0 when nothing was paid.
static func claim(on_date: String = "") -> int:
	return int(claim_detailed(on_date)["amount"])
