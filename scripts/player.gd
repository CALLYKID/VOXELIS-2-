extends CharacterBody3D


const SPEED = 8.0
const JUMP_VELOCITY = 12

var hit_sound_timer := 0.0
var gravity = 24
var sensitivity = 0.002
var selected = 9
var mobile_move := Vector2.ZERO
var mobile_breaking := false
var joy_touch_index := -1
var look_touch_index := -1

@onready var joy_base: Panel = $MobileUI/JoystickBase
@onready var joy_knob: Panel = $MobileUI/JoystickBase/Knob


@onready var camera_3d: Camera3D = $Camera3D
@onready var ray_cast_3d: RayCast3D = $Camera3D/RayCast3D
@onready var hotbar: ItemList = $Hotbar

@export var crack_overlay: MeshInstance3D
@export var crack_textures: Array[Texture2D] = []

var break_progress := 0.0
var breaking_cell := Vector3i(999999, 999999, 999999)


func _ready():
	var is_mobile := DisplayServer.is_touchscreen_available()
	
	if not is_mobile:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	hotbar.select(0)



func _input(event):
	if event is InputEventMouseMotion and not DisplayServer.is_touchscreen_available():
		rotation.y = rotation.y - event.relative.x * sensitivity
		camera_3d.rotation.x = camera_3d.rotation.x - event.relative.y * sensitivity
		camera_3d.rotation.x = clamp(camera_3d.rotation.x, deg_to_rad(-70), deg_to_rad(80))
	if event is InputEventScreenTouch:
		if event.pressed:
			if joy_base and joy_base.get_global_rect().grow(20).has_point(event.position) and joy_touch_index == -1:
				joy_touch_index = event.index
				update_joystick(event.position)
			elif event.position.x > get_viewport().get_visible_rect().size.x * 0.45 and look_touch_index == -1:
				look_touch_index = event.index

		else:
			if event.index == joy_touch_index:
				joy_touch_index = -1
				mobile_move = Vector2.ZERO
				if joy_knob and joy_base:
					joy_knob.position = (joy_base.size - joy_knob.size) * 0.5
			elif event.index == look_touch_index:
				look_touch_index = -1
	if event is InputEventScreenDrag:
		if event.index == joy_touch_index:
			update_joystick(event.position)
		elif event.index == look_touch_index:
			rotation.y -= event.relative.x * sensitivity * 1.5
			camera_3d.rotation.x = clamp(camera_3d.rotation.x - event.relative.y * sensitivity * 1.5, deg_to_rad(-70), deg_to_rad(80))


func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("left", "right", "up", "down")
	if mobile_move != Vector2.ZERO:
		input_dir = mobile_move
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	var want_break := mobile_breaking or (not DisplayServer.is_touchscreen_available() and Input.is_action_pressed("left_click"))
	if want_break and ray_cast_3d.is_colliding():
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
				hit_sound_timer -= delta
				if hit_sound_timer <= 0.0:
					hit_sound_timer = 0.25
					if collider.has_method("hit_block"):
						collider.hit_block(block_id)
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


func update_joystick(touch_pos: Vector2) -> void:
	if not joy_base or not joy_knob:
		return
	var center := joy_base.global_position + joy_base.size * 0.5
	var offset := touch_pos - center
	var max_radius := joy_base.size.x * 0.45
	if offset.length() > max_radius:
		offset = offset.normalized() * max_radius
	joy_knob.global_position = center + offset - joy_knob.size * 0.5
	mobile_move = offset / max_radius


func _on_break_btn_pressed() -> void:
	mobile_breaking = true


func _on_break_btn_released() -> void:
	mobile_breaking = false


func _on_hotbar_item_selected(index: int) -> void:
	match index:
		0: selected = 9
		1: selected = 8
		2: selected = 10
		3: selected = 7
