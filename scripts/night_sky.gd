extends Node3D
# Stars and fireflies once the sun goes down. Two draw calls in total.

const STARS := 260
const FLIES := 24

var world: Node
var player: Node3D

var _stars: MeshInstance3D
var _star_mat: StandardMaterial3D
var _flies: MultiMeshInstance3D
var _fly_mat: StandardMaterial3D
var _homes: Array[Vector3] = []
var _night := 0.0
var _t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234

	var points := PackedVector3Array()
	for i in STARS:
		var d := Vector3(rng.randfn(), absf(rng.randfn()) + 0.12, rng.randfn()).normalized()
		var right := d.cross(Vector3.UP).normalized() * rng.randf_range(0.5, 1.3)
		var up := right.cross(d)
		var c := d * 600.0
		points.append_array([c - right, c + up, c + right, c - right, c + right, c - up])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_star_mat = _unshaded(Color(0.9, 0.95, 1.0, 0.0))
	mesh.surface_set_material(0, _star_mat)
	_stars = MeshInstance3D.new()
	_stars.mesh = mesh
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)

	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.08
	_fly_mat = _unshaded(Color(0.85, 1.0, 0.4, 0.0))
	box.material = _fly_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = FLIES
	_flies = MultiMeshInstance3D.new()
	_flies.multimesh = mm
	_flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flies)
	for i in FLIES:
		_homes.append(Vector3(rng.randf_range(-14, 14), rng.randf_range(-0.5, 3), rng.randf_range(-14, 14)))


func _process(delta: float) -> void:
	_t += delta
	var height := sin((float(world.get("time_of_day")) - 0.25) * TAU)
	_night = clampf(-height * 4.0, 0.0, 1.0)
	_stars.visible = _night > 0.0
	_flies.visible = _night > 0.0
	if _night <= 0.0:
		return

	var here := player.global_position
	_stars.global_position = here
	_stars.rotation.y = _t * 0.004
	_star_mat.albedo_color.a = _night
	_fly_mat.albedo_color.a = _night

	for i in FLIES:
		var home := _homes[i]
		# wrap around the player so there are always some nearby
		var x := wrapf(home.x - here.x, -14.0, 14.0) + here.x
		var z := wrapf(home.z - here.z, -14.0, 14.0) + here.z
		var wobble := Vector3(sin(_t * 0.9 + i), sin(_t * 1.7 + i * 2.0) * 0.5, cos(_t * 0.7 + i))
		var blink := maxf(0.0, sin(_t * 2.0 + i * 1.3))
		var b := Basis().scaled(Vector3.ONE * (0.3 + blink))
		_flies.multimesh.set_instance_transform(i, Transform3D(b, Vector3(x, here.y + home.y, z) + wobble))


func _unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
