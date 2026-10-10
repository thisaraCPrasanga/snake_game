class_name Skins
extends RefCounted
## Procedurally generated 9-slice "sticker" skins: flat, solid, rounded shapes with a darker lip underneath and a soft
## drop shadow. No gloss and no glow, so the UI stays calm, cute and modern. Textures are tiny and cached.
##
## Kinds: BUTTON / HOVER / PRESSED / DISABLED are tappable (solid colour face, lip underneath); GLASS and
## GLASS_SELECTED are cards (dark violet surface, the selected one gets a coloured outline); PILL is a quiet dark tag.
## (The "GLASS" names are kept for the many call sites; the look is flat.)

enum Kind { BUTTON, HOVER, PRESSED, DISABLED, GLASS, GLASS_SELECTED, PILL, INSET, TILE }

const GLOW := 10  # room around the shape for the soft shadow

static var _cache: Dictionary = {}
static var _images: Dictionary = {}
static var _mutex := Mutex.new()
static var _prewarm_task := -1


static func lip_height(kind: Kind) -> int:
	match kind:
		Kind.BUTTON, Kind.HOVER:
			return 7
		Kind.PRESSED:
			return 2
		Kind.GLASS, Kind.GLASS_SELECTED:
			return 4
		Kind.TILE:
			return 3
	return 0


static func box(color: Color, kind: Kind = Kind.BUTTON, radius: int = DS.RADIUS_MD) -> StyleBoxTexture:
	var key := "%s|%d|%d" % [color.to_html(), kind, radius]
	if _cache.has(key):
		return _cache[key]
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(_image_for(color, kind, radius))
	var lip := lip_height(kind)
	var margin := float(radius + GLOW)
	style.texture_margin_left = margin
	style.texture_margin_right = margin
	style.texture_margin_top = margin
	style.texture_margin_bottom = margin + lip
	style.expand_margin_left = GLOW
	style.expand_margin_right = GLOW
	style.expand_margin_top = GLOW
	style.expand_margin_bottom = GLOW
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10 + lip
	_cache[key] = style
	return style


## Generates the common skins on a worker thread so the first screen opens without a hitch.
static func prewarm() -> void:
	_prewarm_task = WorkerThreadPool.add_task(func() -> void:
		var colors: Array[Color] = [DS.PRIMARY, DS.ACCENT, DS.GOLD, DS.DANGER, DS.MUTED]
		for color in colors:
			for kind in Kind.values():
				for radius in [DS.RADIUS_MD, DS.RADIUS_LG, 22]:
					_image_for(color, kind, radius), false, "Prewarm UI skins")


## Waits for the background task. Call it when the game quits: a task that is never collected makes the engine
## crash while it shuts down (seen as a crash on exit on Windows, and possibly on Android).
static func finish() -> void:
	if _prewarm_task != -1:
		WorkerThreadPool.wait_for_task_completion(_prewarm_task)
		_prewarm_task = -1


static func _image_for(color: Color, kind: Kind, radius: int) -> Image:
	var key := "%s|%d|%d" % [color.to_html(), kind, radius]
	_mutex.lock()
	var existing: Image = _images.get(key)
	_mutex.unlock()
	if existing != null:
		return existing
	var image := _generate(color, kind, radius)
	_mutex.lock()
	_images[key] = image
	_mutex.unlock()
	return image


static func _generate(color: Color, kind: Kind, radius: int) -> Image:
	# "Candy" look: glossy coloured buttons with a white rim and a darker lip, cream cards in an orange frame.
	var face := color
	var top := color.lightened(0.30)
	var lip_color := color.darkened(0.34)
	var border := Color(1, 1, 1, 0.95)
	var border_width := 3.5
	var shadow := 0.28
	var gloss := 0.30
	# A MUTED button is the quiet "secondary" button: a cream face instead of a bright colour.
	var secondary := color.is_equal_approx(DS.MUTED)
	match kind:
		Kind.BUTTON, Kind.HOVER, Kind.PRESSED:
			if secondary:
				face = Color("#fff1d0")
				top = Color("#ffffff")
				lip_color = Color("#d9a95f")
				border = Color("#f2c27a")
			if kind == Kind.HOVER:
				face = face.lerp(Color.WHITE, 0.14)
				top = top.lerp(Color.WHITE, 0.14)
			elif kind == Kind.PRESSED:
				face = face.darkened(0.08)
				top = top.darkened(0.08)
				shadow = 0.12
				gloss = 0.12
		Kind.DISABLED:
			face = Color("#c9d4de")
			top = Color("#e1e8ee")
			lip_color = Color("#9fadba")
			border = Color(1, 1, 1, 0.7)
			shadow = 0.0
			gloss = 0.0
		Kind.GLASS:
			face = DS.SURFACE
			top = Color("#fffbf0")
			lip_color = DS.BORDER_DARK
			border = DS.BORDER
			border_width = 5.0
			gloss = 0.0
		Kind.GLASS_SELECTED:
			face = DS.SURFACE_HI
			top = Color("#fffbf0")
			lip_color = DS.BORDER_DARK
			border = DS.GREEN
			border_width = 6.0
			gloss = 0.0
		Kind.PILL:
			face = Color("#fffaf0")
			top = Color("#ffffff")
			border = Color("#f0c98a")
			border_width = 3.0
			shadow = 0.12
			gloss = 0.0
		Kind.INSET:
			face = DS.INSET
			top = DS.INSET.darkened(0.06)
			border = Color("#dcbd80")
			border_width = 2.5
			shadow = 0.0
			gloss = 0.0
		Kind.TILE:
			face = DS.SURFACE_HI
			top = Color("#fff6dc")
			lip_color = Color("#d9a95f")
			border = Color("#f0c98a")
			border_width = 2.5
			shadow = 0.12
			gloss = 0.0
	return _render(radius, face, top, lip_color, border, border_width, lip_height(kind), shadow, gloss)


## Signed distance to a rounded rectangle (negative inside).
static func _sdf(p: Vector2, rect: Rect2, radius: float) -> float:
	var half := rect.size * 0.5
	var q := (p - (rect.position + half)).abs() - (half - Vector2(radius, radius))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius


## Straight-alpha "over" blend of `top` on `bottom`.
static func _over(top: Color, bottom: Color) -> Color:
	var alpha := top.a + bottom.a * (1.0 - top.a)
	if alpha < 0.001:
		return Color(0, 0, 0, 0)
	var rgb := (Vector3(top.r, top.g, top.b) * top.a + Vector3(bottom.r, bottom.g, bottom.b) * bottom.a * (1.0 - top.a)) / alpha
	return Color(rgb.x, rgb.y, rgb.z, alpha)


static func _render(radius: int, face: Color, top: Color, lip_color: Color, border: Color, border_width: float, lip: int, shadow: float, gloss: float) -> Image:
	var width := 2 * (radius + GLOW) + 4
	var height := width + lip
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var body := Rect2(GLOW, GLOW, width - 2 * GLOW, height - 2 * GLOW - lip)
	var lip_rect := Rect2(GLOW, GLOW + lip, body.size.x, body.size.y)
	var shadow_rect := Rect2(lip_rect.position + Vector2(0, 3), lip_rect.size)
	var gloss_rect := Rect2(body.position + Vector2(border_width + radius * 0.35, border_width + 3.0), Vector2(body.size.x - 2.0 * (border_width + radius * 0.35), body.size.y * 0.34))
	for y in height:
		for x in width:
			var p := Vector2(x + 0.5, y + 0.5)
			var out := Color(0, 0, 0, 0)
			if shadow > 0.0:
				var ds := _sdf(p, shadow_rect, radius)
				if ds > 0.0 and ds < GLOW:
					out = Color(0.2, 0.1, 0.0, shadow * pow(1.0 - ds / GLOW, 2.0))
			if lip > 0:
				var dl := _sdf(p, lip_rect, radius)
				var lip_alpha := clampf(0.5 - dl, 0.0, 1.0)
				if lip_alpha > 0.0:
					out = _over(Color(lip_color, lip_color.a * lip_alpha), out)
			var db := _sdf(p, body, radius)
			var body_alpha := clampf(0.5 - db, 0.0, 1.0)
			if body_alpha > 0.0:
				var colour := top.lerp(face, clampf((p.y - body.position.y) / maxf(1.0, body.size.y * 0.7), 0.0, 1.0))
				if gloss > 0.0:
					var dg := _sdf(p, gloss_rect, gloss_rect.size.y * 0.5)
					colour = colour.lerp(Color.WHITE, gloss * clampf(0.5 - dg, 0.0, 1.0))
				if border_width > 0.0:
					colour = _over(border, colour).lerp(colour, clampf(0.5 - (db + border_width), 0.0, 1.0))
				out = _over(Color(colour, colour.a * body_alpha), out)
			image.set_pixel(x, y, out)
	return image
