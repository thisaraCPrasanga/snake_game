class_name ShiftManager
extends RefCounted
## Schedules SHIFT events: idle -> warning -> active -> cooldown.

signal warning_started(shift: Shift)
signal started(shift: Shift)
signal ended(shift: Shift)
## An extreme SHIFT is incoming and the player may use a rewarded override (rare, limited).
signal override_offered(shift: Shift)

enum State { IDLE, WARNING, ACTIVE }

const FIRST_DELAY := 28.0
## Extra seconds of warning when an override is offered, so there is time to decide.
const OVERRIDE_WINDOW := 4.0

var world: GameWorld
var enabled := false
var state := State.IDLE
var current: Shift
var timer := FIRST_DELAY
var forced_ids: Array = []
var registry: Array[Shift] = []
var override_available := false
var _last_id: StringName = &""


func setup(game_world: GameWorld, is_enabled: bool, forced: Array = []) -> void:
	world = game_world
	enabled = is_enabled
	forced_ids = forced
	registry = [
		GravityShift.new(), MovingWallsShift.new(), DarknessShift.new(),
		TimeFreezeShift.new(), ChaosShift.new(), EnergyStormShift.new(),
	]
	for shift in registry:
		shift.setup(GameData.by_id("shifts", shift.shift_id()))


func update(dt: float) -> void:
	if not enabled:
		return
	match state:
		State.IDLE:
			if world.boss_active_blocking():
				return
			timer -= dt
			if timer <= 0.0:
				_begin_warning()
		State.WARNING:
			timer -= dt
			if timer <= 0.0:
				_begin_active()
		State.ACTIVE:
			current.elapsed += dt
			current.on_update(world, dt)
			if world.boss_active_blocking() or current.elapsed >= current.duration:
				end_now()


func apply_modifiers() -> void:
	if state == State.ACTIVE:
		current.apply_modifiers(world)


func end_now() -> void:
	if state == State.IDLE:
		return
	var finished := current
	override_available = false
	if state == State.ACTIVE:
		finished.on_end(world)
		world.stats.shifts_survived += 1
		if finished.elapsed >= finished.duration - 0.05:
			world.add_score(100)
			world.popup_requested.emit(Vector2(world.player.head), "SHIFT CLEARED +100", finished.color)
			world.sfx_requested.emit(&"combo")
		ended.emit(finished)
	elif state == State.WARNING:
		finished.on_end(world)
	state = State.IDLE
	timer = world.rng.randf_range(finished.cooldown_range.x, finished.cooldown_range.y) * world.difficulty.shift_interval_mult()
	current = null


func is_active() -> bool:
	return state == State.ACTIVE


## 0..1 progress through the current phase (warning or active).
func phase_fraction() -> float:
	match state:
		State.WARNING: return 1.0 - clampf(timer / current.warning_time, 0.0, 1.0)
		State.ACTIVE: return 1.0 - clampf(current.elapsed / current.duration, 0.0, 1.0)
	return 0.0


func seconds_to_next() -> float:
	return maxf(0.0, timer) if state == State.IDLE else 0.0


func _begin_warning() -> void:
	current = _pick()
	if current == null:
		timer = 5.0
		return
	state = State.WARNING
	timer = current.warning_time
	_last_id = current.id
	current.on_warning(world)
	override_available = false
	if _override_eligible():
		override_available = true
		timer += OVERRIDE_WINDOW
	warning_started.emit(current)
	if override_available:
		override_offered.emit(current)


func _begin_active() -> void:
	override_available = false
	state = State.ACTIVE
	timer = current.duration
	PerfStats.event("shift_start")
	current.on_start(world)
	started.emit(current)


func _override_eligible() -> bool:
	if not current.extreme or world.boss != null:
		return false
	var minimum := float(AdConfig.placement(&"shift_override").get("min_difficulty", 2.0))
	return world.difficulty.level >= minimum and Ads.can_offer(&"shift_override")


func _pick() -> Shift:
	var world_weights: Dictionary = world.world_def.get("shift_weights", {})
	var pool: Array[Shift] = []
	for shift in registry:
		if not forced_ids.is_empty():
			if not (str(shift.id) in forced_ids):
				continue
		elif shift.min_difficulty > world.difficulty.level or not world_weights.has(str(shift.id)):
			continue
		pool.append(shift)
	if pool.is_empty():
		return null
	if pool.size() > 1:
		var varied: Array[Shift] = []
		for shift in pool:
			if shift.id != _last_id:
				varied.append(shift)
		pool = varied
	var total := 0.0
	for shift in pool:
		total += shift.weight * float(world_weights.get(str(shift.id), 1.0))
	var roll := world.rng.randf() * total
	for shift in pool:
		roll -= shift.weight * float(world_weights.get(str(shift.id), 1.0))
		if roll <= 0.0:
			return shift
	return pool[0]
