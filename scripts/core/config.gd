class_name Config
extends RefCounted
## Shared constants and small grid helpers.

## Package name (matches the Android export preset) and the Play Store page opened by "Rate us".
## The page only exists after the game is published on Google Play.
const PACKAGE_ID := "com.snakeshift.game"
const STORE_URL := "https://play.google.com/store/apps/details?id=" + PACKAGE_ID

const COLS := 20
const ROWS := 26
const CELL := 32
const ARENA_SIZE := Vector2(COLS * CELL, ROWS * CELL)

const START_TICK := 0.15
const MIN_TICK := 0.082
const START_LENGTH := 4
## Continues offered after a crash: coin price of each one, in order (ads are free).
const REVIVE_COSTS: Array[int] = [50, 100, 200]
const START_CELL := Vector2i(10, 13)
## The most of one skill the player can hold. A pick-up beyond this is absorbed as energy and says "MAX" on screen (it
## is never lost silently). There is NO limit on how many different skills are held.
const SKILL_STACK_MAX := 9
const ENERGY_MAX := 100.0
const COMBO_WINDOW := 3.4
const COMBO_TIERS := [[0, 1.0], [3, 1.5], [6, 1.75], [10, 2.0], [20, 3.0]]
const MAX_CHARGES := 3

const ORB_KINDS := {
	&"normal": {"value": 10, "growth": 1, "energy": 7.0, "ttl": -1.0},
	&"big": {"value": 30, "growth": 2, "energy": 16.0, "ttl": 14.0},
	&"rare": {"value": 100, "growth": 3, "energy": 30.0, "ttl": 9.0},
	&"charge": {"value": 25, "growth": 1, "energy": 0.0, "ttl": -1.0},
	&"drop": {"value": 10, "growth": 1, "energy": 5.0, "ttl": 12.0},
}

const CYAN := Color("#55e6ff")
const MAGENTA := Color("#ff7ad9")
const YELLOW := Color("#ffe27a")
const GREEN := Color("#62ffa8")
const ORANGE := Color("#ffa05a")
const RED := Color("#ff6f91")
const VIOLET := Color("#a58bff")
const ICE := Color("#8fe3ff")
const TEXT := Color("#e8f6ff")
const DIM := Color("#7d8bb3")
const PANEL := Color(0.04, 0.05, 0.14, 0.88)
const BG := Color("#05050f")

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS


static func wrap_cell(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, COLS), posmod(cell.y, ROWS))


static func cell_index(cell: Vector2i) -> int:
	return cell.y * COLS + cell.x


static func cell_to_pos(cell: Vector2) -> Vector2:
	return cell * CELL


static func cell_center(cell: Vector2) -> Vector2:
	return cell * CELL + Vector2(CELL, CELL) * 0.5


static func combo_multiplier(combo: int) -> float:
	var result := 1.0
	for tier: Array in COMBO_TIERS:
		if combo >= int(tier[0]):
			result = float(tier[1])
	return result


static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]


static func format_number(value: int) -> String:
	var text := str(absi(value))
	var out := ""
	var count := 0
	for i in range(text.length() - 1, -1, -1):
		out = text[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + out
