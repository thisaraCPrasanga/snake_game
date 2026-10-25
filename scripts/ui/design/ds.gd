class_name DS
extends RefCounted
## Snake Shift design system. Every screen takes its colours, sizes and timings from here.

# --- Colour roles -------------------------------------------------------------
# "Candy" palette: a bright sky, cream cards in an orange frame, glossy sky-blue / green / orange / pink buttons and
# dark-brown text on cream. Text on the sky or on coloured buttons is white with a dark outline.
const PRIMARY := Color("#34b6ff")   # sky blue: main buttons
const ACCENT := Color("#ff6f9c")    # pink: cute highlights
const GOLD := Color("#ffb82e")      # coins, rewards, warnings
const GREEN := Color("#5ccf3d")     # go: Play, success, selected
const ORANGE := Color("#ff8a2a")
const SECONDARY := PRIMARY
const SUCCESS := GREEN
const WARNING := GOLD
const ORANGE_ACCENT := ORANGE
const DANGER := Color("#ff5a6e")    # only for destructive things
const BG := Color("#2c9fe2")
const SURFACE := Color("#fff4d8")      # cream cards
const SURFACE_HI := Color("#ffe9b8")   # raised tiles, selected cards
const INSET := Color("#f3dcaa")        # wells: slider rails, selectors, stat boxes
const INK := Color("#5a3b1f")          # dark brown: outlines, text on bright buttons
const PANEL := Color("#fff4d8")
const DIM := Color(0.04, 0.22, 0.42, 0.82)   # the veil behind popups
const BORDER := Color("#e08a36")       # the orange frame of a card
const BORDER_DARK := Color("#a85a24")
const TEXT := Color("#ffffff")         # text on the sky and on coloured buttons
const MUTED := Color("#e6f5ff")        # quieter text on the sky; also marks the cream "secondary" buttons
const TEXT_DARK := Color("#6b4423")    # text on cream cards
const MUTED_DARK := Color("#80582e")   # quiet text on cream cards

# --- Shape ---------------------------------------------------------------------
const RADIUS_SM := 14
const RADIUS_MD := 22
const RADIUS_LG := 30

# --- Component sizes -----------------------------------------------------------
const BUTTON_PRIMARY := 112.0
const BUTTON_MAIN := 88.0
const BUTTON_SMALL := 96.0
## Smallest tappable size in canvas units: 48 dp, but never below 96 units. On a 360 dp wide phone 1 dp = 2 units, so
## 96 units is exactly 48 dp (about 55 dp on wider phones). On a narrower or denser-looking screen it grows with the
## screen (see update_touch_min), so a thumb always gets about 48 dp.
static var TOUCH_MIN := 96.0
const TOUCH_MIN_BASE := 96.0
## Canvas units per dp on this screen (set together with TOUCH_MIN). Used to keep compacted controls at 44 dp or more.
static var units_per_dp_now := 2.0
const TOUCH_MIN_MAX := 128.0


## Recomputes TOUCH_MIN from the real window: canvas units per dp = canvas width / (window pixels / density).
static func update_touch_min(canvas: CanvasItem) -> void:
	var window := Vector2(DisplayServer.window_get_size())
	if window.x <= 0.0:
		return
	var density := maxf(0.75, float(DisplayServer.screen_get_dpi()) / 160.0)
	var canvas_width := canvas.get_viewport().get_visible_rect().size.x
	var units_per_dp := canvas_width / (window.x / density)
	units_per_dp_now = units_per_dp
	TOUCH_MIN = clampf(48.0 * units_per_dp, TOUCH_MIN_BASE, TOUCH_MIN_MAX)


## How much bigger than the base sizes controls must be (1.0 on normal phones).
static func touch_scale() -> float:
	return TOUCH_MIN / TOUCH_MIN_BASE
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
