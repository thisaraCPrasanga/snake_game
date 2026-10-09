class_name MascotLines
extends RefCounted
## Everything the mascot can say. Lines are "mood|text"; mood is happy, wow, cheer, sleepy or sad.

static var session_taps := 0
static var _last_line := ""

const COMMON: Array[String] = [
	"happy|Boop!", "cheer|Hehe!", "wow|Wheee!", "happy|Ssssup?", "cheer|Again, again!", "happy|Hi hi hi!",
	"cheer|You got this!", "happy|Feed me orbs!", "wow|Tickles!", "happy|Ssss... hello!", "cheer|Nice finger!",
	"happy|I love orbs!", "cheer|Snake high five!", "cheer|Let's go go go!", "happy|Boop boop!", "wow|Squishy!",
	"wow|Ooh, that tickles!", "happy|Pet me again!", "cheer|Yippee!", "wow|Zoom zoom!", "happy|I'm a noodle!",
	"happy|Slither slither!", "cheer|Wanna race?", "happy|Orbs are yummy!", "wow|Mind the walls!",
	"wow|Don't bite your tail!", "cheer|Combos are fun!", "cheer|I believe in you!", "happy|Snek mode: on!",
	"happy|Cuddle time!", "cheer|You're my favourite!", "happy|Hello, friend!", "wow|Ooh, shiny!",
	"happy|Hehe, hi!", "cheer|Best snake ever!", "happy|Bloop!", "wow|Whoa, boing!", "happy|Sss-weet!",
]

const CONTEXT: Dictionary = {
	&"menu": [
		"happy|Ready to play?", "cheer|Tap PLAY!", "happy|Let's eat orbs!", "wow|Shall we try a SHIFT run?",
		"cheer|Welcome back, pilot!", "happy|New high score today?", "cheer|I missed you!",
	],
	&"modes": [
		"happy|Pick a mode!", "wow|Survival is spicy!", "happy|Classic is cozy.", "wow|Boss Rush? Brave!",
		"cheer|Daily twist awaits!", "happy|Infinite never ends!", "happy|New worlds unlock with levels!",
	],
	&"snakes": [
		"cheer|Pick your buddy!", "wow|Ooh, so many snakes!", "happy|Speedy is zoomy!", "wow|Ghosts go whoosh!",
		"wow|Fire is hot hot hot!", "happy|Time is all wibbly!", "cheer|Tap the big snake!",
	],
	&"collection": [
		"cheer|So many skins!", "happy|Trails look so pretty!", "cheer|Fashion time!", "happy|Rainbow trail, please!",
		"wow|Ooh, a new arena!", "happy|Looking good!",
	],
	&"missions": [
		"cheer|Claim your rewards!", "happy|Missions are fun!", "cheer|Collect, collect!",
		"happy|Daily missions reset at midnight!", "wow|So many coins!", "happy|One mission at a time.",
	],
	&"store": [
		"cheer|Free coins here!", "happy|Watch an ad for coins!", "cheer|Your daily gift is free!",
		"happy|Shopping time!", "wow|Ooh, coins!", "happy|Come back every day!",
	],
	&"settings": [
		"happy|Music up, please!", "wow|Quality LOW helps old phones.", "happy|Vibration tickles me!",
		"happy|Settings, settings!", "wow|Don't reset me!!", "cheer|Make it comfy!",
	],
}

const MILESTONES: Dictionary = {
	5: "wow|Hehe, that tickles!",
	10: "wow|Okay okay, I'm dizzy!",
	15: "cheer|Are we best friends now?",
	25: "cheer|You love booping me!",
	40: "cheer|Secret: you're awesome!",
	60: "wow|I'm seeing stars!",
	100: "cheer|Boop champion!!",
}


## A short greeting shown when a screen opens.
static func greeting(context: StringName) -> Array:
	var roll := randf()
	if roll < 0.3:
		return _time_of_day()
	if int(Save.profile["runs"]) == 0 and context == &"menu":
		return ["cheer", "Hi! Tap me!"]
	var pool: Array = CONTEXT.get(context, COMMON)
	return _pick(pool)


## What to say when tapped. Escalates the more you tap in one session.
static func tap(context: StringName) -> Array:
	session_taps += 1
	if MILESTONES.has(session_taps):
		return _parse(MILESTONES[session_taps])
	var roll := randf()
	if roll < 0.22:
		return _dynamic(context)
	if roll < 0.5:
		return _pick(CONTEXT.get(context, COMMON))
	return _pick(COMMON)


static func _time_of_day() -> Array:
	var hour := int(Time.get_time_dict_from_system()["hour"])
	if hour < 5:
		return ["sleepy", "It's so late... zzz"]
	if hour < 12:
		return ["cheer", "Good morning!"]
	if hour < 18:
		return ["happy", "Good afternoon!"]
	if hour < 22:
		return ["happy", "Good evening!"]
	return ["sleepy", "Sleepy time... one more run?"]


static func _dynamic(_context: StringName) -> Array:
	var options: Array[Array] = []
	options.append(["happy", "You have %s coins!" % Config.format_number(int(Save.profile["coins"]))])
	options.append(["cheer", "Level %d pilot!" % int(Save.profile["level"])])
	var ready := MissionManager.claimable_count()
	if ready > 0:
		options.append(["cheer", "%d reward%s waiting!" % [ready, "s" if ready > 1 else ""]])
	var best := Save.high_score(str(Save.data["selected_mode"]))
	if best > 0:
		options.append(["wow", "Your best is %s!" % Config.format_number(best)])
	for snake: Dictionary in GameData.table("snakes"):
		if not Save.is_unlocked("snakes", str(snake["id"])):
			options.append(["happy", "Try the %s snake someday!" % str(snake["name"]).capitalize()])
			break
	options.append(_time_of_day())
	return options[randi() % options.size()]


static func _pick(pool: Array) -> Array:
	var entry := ""
	for attempt in 5:
		entry = str(pool[randi() % pool.size()])
		if entry != _last_line:
			break
	_last_line = entry
	return _parse(entry)


static func _parse(entry: String) -> Array:
	var parts := entry.split("|", false, 1)
	return [parts[0], parts[1]]


static func mood_for(name: String) -> Mascot.Mood:
	match name:
		"wow": return Mascot.Mood.WOW
		"cheer": return Mascot.Mood.CHEER
		"sleepy": return Mascot.Mood.SLEEPY
		"sad": return Mascot.Mood.SAD
	return Mascot.Mood.HAPPY
