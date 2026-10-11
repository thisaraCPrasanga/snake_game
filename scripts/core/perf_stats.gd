class_name PerfStats
extends RefCounted
## Frame-time statistics for test builds and the performance benchmark: p50 / p95 / p99 / worst frame time, game-logic time,
## draw calls and object count over a window of frames. Frames over HITCH_MS are listed together with the save / ad events
## that happened just before them, so a stall can be matched to its cause.

const HITCH_MS := 50.0
const EVENT_WINDOW_MS := 400

static var _events: Array[Array] = []  # [ticks_msec, name]
static var _script_usec_total := 0  # time spent in the game's own per-frame logic (see Game._process)

var frame_ms := PackedFloat32Array()
var hitches: Array[String] = []
var _script_base := _script_usec_total
var _draw_calls := 0.0
var _seconds := 0.0


## Adds microseconds of game-logic time for the current frame (Performance.TIME_PROCESS includes the vsync wait, so it cannot be used).
static func add_script(usec: int) -> void:
	_script_usec_total += usec


## Marks something that may cost time (a save, an ad callback). Cheap: a tick count and a name.
static func event(name: String) -> void:
	_events.append([Time.get_ticks_msec(), name])
	if _events.size() > 12:
		_events.pop_front()


static func recent_events() -> String:
	var now := Time.get_ticks_msec()
	var names: Array[String] = []
	for e in _events:
		if now - int(e[0]) <= EVENT_WINDOW_MS:
			names.append(str(e[1]))
	return ",".join(names) if not names.is_empty() else "none"


func add(delta: float, label: String = "") -> void:
	var ms := delta * 1000.0
	frame_ms.append(ms)
	_seconds += delta
	_draw_calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	if ms >= HITCH_MS and hitches.size() < 40:
		hitches.append("%dms %s events=%s" % [int(ms), label, recent_events()])


func count() -> int:
	return frame_ms.size()


func seconds() -> float:
	return _seconds


func percentile(sorted: PackedFloat32Array, p: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[clampi(int(ceil(p * sorted.size())) - 1, 0, sorted.size() - 1)]


## One line: fps, p50/p95/p99/max frame time, script ms per frame, draw calls per frame, objects and static memory.
func summary() -> String:
	if frame_ms.is_empty():
		return "no frames"
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var n := float(frame_ms.size())
	return "fps=%.1f p50=%.1f p95=%.1f p99=%.1f max=%.1f logic_ms=%.2f draws=%.0f objects=%d static_mb=%.0f" % [
		n / maxf(_seconds, 0.001), percentile(sorted, 0.5), percentile(sorted, 0.95), percentile(sorted, 0.99), sorted[sorted.size() - 1],
		float(_script_usec_total - _script_base) / 1000.0 / n, _draw_calls / n, int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]


func reset() -> void:
	frame_ms.clear()
	hitches.clear()
	_script_base = _script_usec_total
	_draw_calls = 0.0
	_seconds = 0.0
