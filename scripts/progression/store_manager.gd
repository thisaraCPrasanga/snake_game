class_name StoreManager
extends RefCounted
## Free-coin sources: a rewarded ad (limits live in data/ads.json, enforced by AdManager) and a daily gift.
## No real-money purchases exist in this game.

const PLACEMENT := &"store_coins"
const GIFT_COINS := 40


static func ad_coins() -> int:
	return int(AdConfig.reward("store_coins", 60))


static func daily_ad_limit() -> int:
	return int(AdConfig.placement(PLACEMENT).get("per_day", 5))


static func ads_today() -> int:
	return Ads.uses_today(PLACEMENT)


static func ads_left() -> int:
	return Ads.uses_left_today(PLACEMENT)


## Seconds until the next store ad may be shown (0 when ready or blocked for another reason).
static func cooldown_left() -> float:
	return float(Ads.status(PLACEMENT)["wait"])


static func can_watch_ad() -> bool:
	return Ads.can_offer(PLACEMENT)


## Player-facing reason why the ad button is unavailable ("" when it is available).
static func ad_block_reason() -> String:
	var status := Ads.status(PLACEMENT)
	return "" if status["ok"] else str(status["reason"])


## Runs inside the AdManager reward callback, so it only happens after a completed ad.
static func grant_ad_reward() -> int:
	var coins := ad_coins()
	Save.add_coins(coins)
	Analytics.track("store_coins_used", {"coins": coins})
	return coins


static func _gift_state() -> Dictionary:
	return Save.data["store"]


static func gift_available() -> bool:
	return _gift_state()["gift_date"] != Time.get_date_string_from_system()


static func claim_gift() -> int:
	if not gift_available():
		return 0
	_gift_state()["gift_date"] = Time.get_date_string_from_system()
	Save.add_coins(GIFT_COINS)
	Save.save_game()
	return GIFT_COINS


## True when something free is waiting in the store (drives the FREE badge).
static func has_free_stuff() -> bool:
	return gift_available() or can_watch_ad()
