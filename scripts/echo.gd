extends Node3D
# Echo pulse: send out a ring and see ore (and zombies) through the ground.

const RADIUS := 9
const COOLDOWN := 8.0
const SHOW_FOR := 4.0
const MAX_MARKS := 80
const PER_FRAME := 450     # cells checked each frame, so there's no hitch

var grid: GridMap
var player: Node3D
var sounds: Node
var hud: CanvasLayer

var _marks: MultiMeshInstance3D
var _mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _cooldown := 0.0
var _life := 0.0
var _scan_i := -1
var _origin := Vector3i.ZERO
var _used := 0
var _diamonds: Array[Vector3i] = []
var _coal: Array[Vector3i] = []


func _ready() -> void:
	_mat = _glow()
	_mat.vertex_color_use_as_albedo = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.55
	box.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = MAX_MARKS
	mm.visible_instance_count = 0
	_marks = MultiMeshInstance3D.new()
	_marks.multimesh = mm
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marks)

	_ring_mat = _glow()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.97
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 3
	torus.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.visible = false
	add_child(_ring)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
		hud.set_echo_ready(_cooldown <= 0.0, _cooldown)

	if hud.echo_pressed:
		hud.echo_pressed = false
		if _cooldown <= 0.0:
			_pulse()

	if _scan_i >= 0:
		_scan()

	if _life > 0.0:
		_life -= delta
		var age := SHOW_FOR - _life
		_mat.albedo_color.a = clampf(_life, 0.0, 0.85)
		_ring.visible = age < 0.9
		var size := 1.0 + age * 24.0
		_ring.scale = Vector3(size, 1.0, size)
		_ring_mat.albedo_color.a = 1.0 - age / 0.9
		if _life <= 0.0:
			_marks.multimesh.visible_instance_count = 0


func _pulse() -> void:
	_cooldown = COOLDOWN
	_life = SHOW_FOR
	_used = 0
	_scan_i = 0
	_diamonds.clear()
	_coal.clear()
	_origin = grid.local_to_map(grid.to_local(player.global_position))
	_marks.multimesh.visible_instance_count = 0
	_ring.global_position = player.global_position - Vector3(0, 0.8, 0)
	_ring_mat.albedo_color = Color("#8ff5e6")
	sounds.sweep()

	for mob: Node3D in get_tree().get_nodes_in_group("mobs"):
		_mark(mob.global_position, Color("#ff4d4d"))


func _scan() -> void:
	var side := RADIUS * 2 + 1
	var height := 12
	var total := side * side * height
	for n in PER_FRAME:
		if _scan_i >= total:
			_scan_i = -1
			_show_found()
			return
		var c := _origin + Vector3i(
			_scan_i % side - RADIUS,
			(_scan_i / (side * side)) - 9,
			(_scan_i / side) % side - RADIUS)
		_scan_i += 1
		var id := grid.get_cell_item(c)
		if id == 7:
			_diamonds.append(c)
		elif id == 6:
			_coal.append(c)


# nearest first, diamonds before coal
func _show_found() -> void:
	var closer := func(a: Vector3i, b: Vector3i) -> bool:
		return (a - _origin).length_squared() < (b - _origin).length_squared()
	_diamonds.sort_custom(closer)
	_coal.sort_custom(closer)
	for c in _diamonds:
		_mark(grid.to_global(grid.map_to_local(c)), Color("#3ce8dc"))
	for c in _coal:
		_mark(grid.to_global(grid.map_to_local(c)), Color("#ffb347"))


func _mark(at: Vector3, color: Color) -> void:
	if _used >= MAX_MARKS:
		return
	var mm := _marks.multimesh
	mm.set_instance_transform(_used, Transform3D(Basis(), at))
	mm.set_instance_color(_used, color)
	_used += 1
	mm.visible_instance_count = _used


func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	return m
