extends Node
# Keeps the frame rate up. Watches how long frames take and trades
# picture quality for speed, one small step at a time.

# [3d resolution, shadow distance (0 = off), chunk radius]
const LEVELS := [
	[1.0, 64.0, 2],
	[0.85, 40.0, 2],
	[0.75, 0.0, 2],
	[0.65, 0.0, 1],
	[0.5, 0.0, 1],
]

var world: Node
var grid: GridMap

var level := 0
var _sun: DirectionalLight3D
var _time := 0.0
var _frames := 0
var _good_windows := 0
var _bad_windows := 0
var _calm := 0
var _ceiling := 0       # best level we are still allowed to climb back to
var _max_scale := 1.0
var _warmup := 6.0      # ignore the hitchy first seconds


func _ready() -> void:
	# bigger octants = far fewer draw calls
	grid.cell_octant_size = 8
	_sun = world.get("sun")
	Engine.max_fps = 60

	# phones with 3x screens would otherwise render millions of extra pixels
	if OS.has_feature("web"):
		var ratio = JavaScriptBridge.eval("window.devicePixelRatio", true)
		if ratio != null and float(ratio) > 1.5:
			_max_scale = 1.5 / float(ratio)

	if DisplayServer.is_touchscreen_available():
		level = 2
	_apply()


func _process(delta: float) -> void:
	if _warmup > 0.0:
		_warmup -= delta
		return
	# a tab that was in the background gives one giant delta, skip it
	if delta > 0.5:
		return

	_time += delta
	_frames += 1
	if _time < 2.0:
		return

	var fps := _frames / _time
	_time = 0.0
	_frames = 0

	# one bad window is usually just a chunk loading, wait for two
	if fps < 50.0:
		_bad_windows += 1
		_good_windows = 0
		_calm = 0
		if _bad_windows >= 2 and level < LEVELS.size() - 1:
			level += 1
			_ceiling = level      # don't bounce straight back up
			_bad_windows = 0
			_apply()
	elif fps > 57.0:
		_bad_windows = 0
		_calm += 1
		if _calm >= 45:           # smooth for 90s, allow another try
			_ceiling = 0
			_calm = 0
		_good_windows += 1
		if _good_windows >= 5 and level > _ceiling:
			level -= 1
			_good_windows = 0
			_apply()


func _apply() -> void:
	var cfg: Array = LEVELS[level]
	get_viewport().scaling_3d_scale = minf(cfg[0], _max_scale)

	if _sun:
		_sun.shadow_enabled = cfg[1] > 0.0
		if cfg[1] > 0.0:
			_sun.directional_shadow_max_distance = cfg[1]

	var radius: int = cfg[2]
	if grid.get("render_distance") != radius:
		grid.set("render_distance", radius)
		grid.set("unload_distance", radius + 1)
		var here: Vector2i = grid.get("last_player_chunk")
		if here.x != 999999:
			grid.call("queue_surrounding_chunks", here)


func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = 1.0
