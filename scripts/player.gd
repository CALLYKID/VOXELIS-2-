extends CharacterBody3D


const SPEED = 8.0
const JUMP_VELOCITY = 12


var gravity = 24
var sensitivity = 0.002
var selected = 9

@onready var camera_3d: Camera3D = $Camera3D
@onready var ray_cast_3d: RayCast3D = $Camera3D/RayCast3D
@onready var hotbar: ItemList = $Hotbar

@export var crack_overlay: MeshInstance3D
@export var crack_textures: Array[Texture2D] = []

var break_progress := 0.0
var breaking_cell := Vector3i(999999, 999999, 999999)


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	hotbar.select(0)


func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotation.y = rotation.y - event.relative.x * sensitivity
		camera_3d.rotation.x = 	camera_3d.rotation.x - event.relative.y * sensitivity
		camera_3d.rotation.x = clamp(camera_3d.rotation.x, deg_to_rad(-70), deg_to_rad(80))



func _physics_process(delta):
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	if Input.is_action_pressed("left_click") and ray_cast_3d.is_colliding():
		var collider := ray_cast_3d.get_collider()
		if collider is GridMap:
			var hit_pos := ray_cast_3d.get_collision_point() - ray_cast_3d.get_collision_normal() * 0.1
			var cell: Vector3i = collider.local_to_map(collider.to_local(hit_pos))
			var block_id: int = collider.get_cell_item(cell)
			if block_id != GridMap.INVALID_CELL_ITEM:
				if cell != breaking_cell:
					breaking_cell = cell
					break_progress = 0.0
				
				var break_time := get_block_break_time(block_id)
				break_progress += delta / break_time
				update_crack_visual(collider, cell, break_progress)
				
				if break_progress >= 1.0:
					collider.destroy_block(hit_pos)
					reset_breaking()
			else:
				reset_breaking()
		else:
			reset_breaking()
	else:
		reset_breaking()

	
	
	if Input.is_action_just_pressed("v"):
		if ray_cast_3d.is_colliding():
			if ray_cast_3d.get_collider().has_method("place_block"):
				ray_cast_3d.get_collider().place_block(ray_cast_3d.get_collision_point() +
											ray_cast_3d.get_collision_normal(), selected)
	
	if Input.is_action_just_pressed("one"):
		selected = 9
		hotbar.select(0)
	if Input.is_action_just_pressed("two"):
		selected = 8
		hotbar.select(1)
	if Input.is_action_just_pressed("three"):
		selected = 10
		hotbar.select(2)
	if Input.is_action_just_pressed("four"):
		selected = 7
		hotbar.select(3)
		
		
	move_and_slide()
	
func get_block_break_time(block_id: int) -> float:
	match block_id:
		9, 8, 11:
			return 0.45
		12, 13, 4, 5:
			return 0.9
		10:
			return 0.6
		7:
			return 2.2
		_:
			return 1.3


func update_crack_visual(grid: GridMap, cell: Vector3i, progress: float) -> void:
	if not crack_overlay or crack_textures.is_empty():
		return
	crack_overlay.visible = true
	crack_overlay.global_position = grid.to_global(grid.map_to_local(cell))
	var stage := clampi(int(progress * crack_textures.size()), 0, crack_textures.size() - 1)
	var mat := crack_overlay.material_override as StandardMaterial3D
	if mat:
		mat.albedo_texture = crack_textures[stage] 


func reset_breaking() -> void:
	break_progress = 0.0
	breaking_cell = Vector3i(999999, 999999, 999999)
	if crack_overlay:
			crack_overlay.visible = false
