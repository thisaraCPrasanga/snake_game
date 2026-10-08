class_name DS
extends RefCounted
## SNAKE//SHIFT design system. Every screen takes its colours, sizes and timings from here.

# --- Colour roles -------------------------------------------------------------
# A deliberately small palette: deep violet surfaces, one aqua, one pink and one gold. Every other role below is an
# alias, so old call sites keep working and the whole UI stays in these three accent colours.
const PRIMARY := Color("#62e4f0")  # aqua: main actions, good news
const ACCENT := Color("#ff8fc8")   # pink: cute highlights
const GOLD := Color("#ffd166")     # coins, rewards, warnings
const SECONDARY := PRIMARY
const SUCCESS := PRIMARY
const WARNING := GOLD
const ORANGE_ACCENT := GOLD
const DANGER := Color("#ff7b97")   # only for destructive things
const BG := Color("#15113a")
const SURFACE := Color("#38307f")      # cards (lighter than the background)
const SURFACE_HI := Color("#4d44a6")   # raised tiles, quiet buttons, selected cards
const INSET := Color("#1c1649")         # sunken wells: slider rails, selectors, stat boxes
const INK := Color("#17123a")          # dark text on bright buttons
const PANEL := Color(0.15, 0.12, 0.34, 0.96)
const TEXT := Color("#f8f5ff")
const MUTED := Color("#aaa4d8")

# --- Shape ---------------------------------------------------------------------
const RADIUS_SM := 14
const RADIUS_MD := 22
const RADIUS_LG := 30

# --- Component sizes -----------------------------------------------------------
const BUTTON_PRIMARY := 112.0
const BUTTON_MAIN := 88.0
const BUTTON_SMALL := 64.0
const ICON_SM := 28.0
const ICON_MD := 44.0
const ICON_LG := 72.0

# --- Typography ------------------------------------------------------------------
const FONT_DISPLAY := 96
const FONT_H1 := 52
const FONT_H2 := 36
const FONT_BODY := 26
const FONT_SMALL := 20
const FONT_TINY := 15

# --- Spacing -----------------------------------------------------------------------
const SPACE_XS := 6
const SPACE_SM := 12
const SPACE_MD := 18
const SPACE_LG := 28
const MARGIN := 28
const CONTENT_WIDTH := 720.0

# --- Motion --------------------------------------------------------------------------
const TIME_FAST := 0.12
const TIME_NORMAL := 0.22
const TIME_SLOW := 0.4

const FONT_PATH := "res://assets/fonts/Quicksand.ttf"

static var _display_font: FontVariation
static var _body_font: FontVariation


## Quicksand Bold: rounded, friendly display face for titles, numbers and buttons.
static func display_font() -> Font:
	if _display_font == null:
		_display_font = _variation(700)
	return _display_font


## Quicksand SemiBold for body copy (the light default weight is too thin on dark backgrounds).
static func body_font() -> Font:
	if _body_font == null:
		_body_font = _variation(600)
	return _body_font


static func _variation(weight: float) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = load(FONT_PATH)
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return variation


## Dark, nearly opaque fill with a hint of `color`; readable over any backdrop.
static func tint(color: Color, amount: float, alpha: float = 0.94) -> Color:
	var mixed := Color(0.03, 0.035, 0.1).lerp(color, amount)
	mixed.a = alpha
	return mixed
