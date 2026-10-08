class_name UIFx
extends RefCounted
## Small, reusable UI animations. Keep them short, springy and purposeful.


static func pop_in(node: Control, from_scale: float = 0.88, duration: float = DS.TIME_NORMAL, delay: float = 0.0) -> void:
	if not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2(from_scale, from_scale)
	node.modulate.a = 0.0
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "scale", Vector2.ONE, duration * 1.6).set_delay(delay).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate:a", 1.0, duration * 0.7).set_delay(delay)


## Fades children in one after another.
static func stagger(nodes: Array, step: float = 0.045, max_delay: float = 0.5) -> void:
	var delay := 0.0
	for node: Variant in nodes:
		if node is Control:
			pop_in(node as Control, 0.9, DS.TIME_NORMAL, minf(delay, max_delay))
			delay += step


static func count_to(label: Label, value: int, duration: float = 0.8, prefix: String = "", formatted: bool = true) -> Tween:
	var tween := label.create_tween()
	tween.tween_method(func(v: float) -> void:
		label.text = prefix + (Config.format_number(int(v)) if formatted else str(int(v))), 0.0, float(value), duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	return tween


static func pulse(node: CanvasItem, low: float = 0.78, period: float = 1.1) -> Tween:
	var tween := node.create_tween().set_loops()
	tween.tween_property(node, "self_modulate:a", low, period * 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "self_modulate:a", 1.0, period * 0.5).set_trans(Tween.TRANS_SINE)
	return tween


## Gentle endless sway so idle UI feels alive. `phase` offsets each element.
static func sway(node: Control, degrees: float = 0.7, period: float = 2.8, phase: float = 0.0) -> void:
	if not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	var angle := deg_to_rad(degrees)
	var tween := node.create_tween().set_loops()
	tween.tween_interval(phase)
	tween.tween_property(node, "rotation", angle, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, "rotation", -angle, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Squash on press (<1), grow on hover (>1), springy settle on release (1).
static func press_feedback(node: Control, target: float) -> void:
	if not node.is_inside_tree():
		return
	var previous: Tween = node.get_meta("fx_tween") if node.has_meta("fx_tween") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var tween := node.create_tween()
	node.set_meta("fx_tween", tween)
	if target < 1.0:
		var squash := Vector2(1.0 + (1.0 - target) * 1.6, target - (1.0 - target) * 0.5)
		tween.tween_property(node, "scale", squash, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif target > 1.0:
		tween.tween_property(node, "scale", Vector2(target, target), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(node, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Tiny sparkle burst centred on a control (button taps, claims, unlocks).
static func sparkle(node: Control, color: Color, amount: int = 8) -> void:
	if node.is_inside_tree():
		BurstFx.play(node, node.size * 0.5, color, amount)


## Runs `action` after `seconds`, but only if `owner` is still alive. The timer is a child of
## `owner`, so leaving the screen first cancels it instead of calling freed objects.
static func after(owner: Node, seconds: float, action: Callable) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = seconds
	owner.add_child(timer)
	timer.timeout.connect(func() -> void:
		action.call()
		timer.queue_free())
	timer.start()
