class_name EffectChips
extends Control
## Row of active power-ups, each with a big, easy-to-read bar that shrinks as the time runs out.

const CHIP_WIDTH := 168.0
const CHIP_HEIGHT := 46.0

var world: GameWorld
var _font: Font = DS.display_font()


func _init() -> void:
	custom_minimum_size = Vector2(0, CHIP_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if world != null:
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var count := 0
	if world.override_bonus_time > 0.0:
		count += 1
	for power in world.abilities.active:
		if power.duration > 0.0:
			count += 1
	if count == 0:
		return
	var x := (size.x - (count * CHIP_WIDTH + (count - 1) * 8.0)) * 0.5
	if world.override_bonus_time > 0.0:
		var total := float(AdConfig.reward("shift_override_bonus_seconds", 20.0))
		_chip(x, "+10% ENERGY", DS.GREEN, clampf(world.override_bonus_time / total, 0.0, 1.0), &"bolt", true)
		x += CHIP_WIDTH + 8.0
	for power in world.abilities.active:
		if power.duration <= 0.0:
			continue
		var fraction := clampf(power.remaining / maxf(0.01, power.duration), 0.0, 1.0)
		_chip(x, power.display_name, power.color, fraction, power.id, false)
		x += CHIP_WIDTH + 8.0


func _chip(x: float, title: String, color: Color, fraction: float, icon: StringName, ui_icon: bool) -> void:
	var rect := Rect2(x, 0.0, CHIP_WIDTH, CHIP_HEIGHT)
	var low := fraction < 0.25
	draw_style_box(Skins.box(DS.BORDER if not low or int(Time.get_ticks_msec() / 160.0) % 2 == 0 else DS.DANGER, Skins.Kind.PILL, 23), rect)
	var icon_center := Vector2(rect.position.x + 26.0, rect.position.y + 22.0)
	draw_circle(icon_center, 15.0, Color(color, 0.9))
	if ui_icon:
		UIIcons.draw(self, icon, icon_center, 22.0, Color.WHITE)
	else:
		Icons.draw_powerup(self, icon, icon_center, 22.0, Color.WHITE)
	draw_string(_font, Vector2(rect.position.x + 50.0, rect.position.y + 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, CHIP_WIDTH - 58.0, 17, DS.TEXT_DARK)
	# the time bar: dark track, thick fill in the power-up's colour with a dark outline
	var track := Rect2(rect.position.x + 50.0, rect.position.y + 27.0, CHIP_WIDTH - 62.0, 11.0)
	draw_style_box(_bar_style(Color(0.3, 0.18, 0.08, 0.9)), track.grow(2.0))
	draw_style_box(_bar_style(Color("#e8d3a6")), track)
	if fraction > 0.01:
		var fill := Rect2(track.position, Vector2(maxf(track.size.y, track.size.x * fraction), track.size.y))
		draw_style_box(_bar_style(DS.DANGER if low else color.darkened(0.12)), fill)


static var _bar_styles: Dictionary = {}


static func _bar_style(color: Color) -> StyleBoxFlat:
	var key := color.to_html()
	if not _bar_styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(6)
		_bar_styles[key] = style
	return _bar_styles[key]
