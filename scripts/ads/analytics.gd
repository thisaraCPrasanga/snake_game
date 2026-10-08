class_name Analytics
extends RefCounted
## Optional, provider-agnostic analytics. Connect a real backend by adding a sink:
##     Analytics.sinks.append(func(event: String, params: Dictionary) -> void: ...)
## Only event names and coarse parameters (placement ids, counts) are ever passed. No personal data.

const EVENTS: Array[String] = [
	"rewarded_ad_offer", "rewarded_ad_started", "rewarded_ad_completed", "rewarded_ad_failed",
	"save_run_used", "double_reward_used", "portal_used", "dna_reward_used", "shift_override_used", "store_coins_used",
	"easy_suggestion_accepted", "streak_claimed",
]

static var sinks: Array[Callable] = []


static func track(event: String, params: Dictionary = {}) -> void:
	for sink in sinks:
		sink.call(event, params)
