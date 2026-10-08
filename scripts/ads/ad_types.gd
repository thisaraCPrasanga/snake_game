class_name AdTypes
extends RefCounted
## Shared vocabulary of the rewarded-ad system.

enum Result { SUCCESS, FAILED, CANCELLED, NOT_AVAILABLE, LOAD_ERROR, SHOW_ERROR }


static func result_name(result: Result) -> String:
	return Result.keys()[result].to_lower()


## Friendly message for the player when an ad did not give a reward. Never blames or punishes.
static func player_message(result: Result) -> String:
	match result:
		Result.CANCELLED:
			return "Ad closed early - no reward. Nothing was lost."
		Result.FAILED, Result.SHOW_ERROR:
			return "The ad could not play. Nothing was lost."
		Result.LOAD_ERROR:
			return "No ad could be loaded. Check your connection and try again."
		Result.NOT_AVAILABLE:
			return "No ad is available right now. Try again soon."
	return ""
