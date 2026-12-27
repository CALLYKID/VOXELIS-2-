extends Node3D
# Little cubes that pop out of broken blocks and fly to you.
# They're pooled and have no physics, so they cost next to nothing.

const POOL := 32
const HEAL_EVERY := 25

var player: CharacterBody3D
var hud: CanvasLayer
var sounds: Node
var total := 0

var _bits: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _age: Array[float] = []
var _materials := {}
var _next := 0


func _ready() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.35
	for i in POOL:
		var bit := MeshInstance3D.new()
		bit.mesh = cube
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.visible = false
		add_child(bit)
		_bits.append(bit)
		_vel.append(Vector3.ZERO)
		_age.append(0.0)


func burst(at: Vector3, color: Color, amount: int) -> void:
	for i in amount:
		var k := _next
		_next = (_next + 1) % POOL
		# pool wrapped around: still give the point for the one we reuse
		if _bits[k].visible:
			_collect()
		_bits[k].material_override = _material(color)
		_bits[k].position = at
		_bits[k].scale = Vector3.ONE
		_bits[k].visible = true
		_vel[k] = Vector3(randf_range(-3, 3), randf_range(4, 7), randf_range(-3, 3))
		_age[k] = 0.0


func _process(delta: float) -> void:
	var target := player.global_position + Vector3(0, 0.6, 0)
	for k in POOL:
		var bit := _bits[k]
		if not bit.visible:
			continue
		_age[k] += delta
		if _age[k] < 0.4:
			_vel[k].y -= 20.0 * delta
			bit.position += _vel[k] * delta
		else:
			var step := (10.0 + _age[k] * 30.0) * delta
			bit.position = bit.position.move_toward(target, step)
			bit.scale = Vector3.ONE * clampf(bit.position.distance_to(target) / 3.0, 0.3, 1.0)
			if bit.position.distance_to(target) < 0.5 or _age[k] > 4.0:
				bit.visible = false
				_collect()
		bit.rotate_y(delta * 8.0)


func _collect() -> void:
	total += 1
	hud.set_count(total)
	if total % HEAL_EVERY != 0:
		return
	var hp: float = player.get("hp")
	var max_hp: float = player.get("max_hp")
	if hp < max_hp:
		player.set("hp", minf(max_hp, hp + 1.0))
		player.call("update_health_ui")
		hud.popup("Voxel mending  +1 HP", Color("#9dff9d"))
		sounds.chime(4)


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color.lightened(0.15)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[color] = m
	return _materials[color]
