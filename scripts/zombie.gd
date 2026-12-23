extends CharacterBody3D

@export var move_speed := 3.2
@export var chase_speed := 5.0
@export var jump_velocity := 12.5
@export var detection_range := 30.0
@export var despawn_range := 65.0
@export var max_hp := 3

var gravity := 24.0
var hp := 3
var walk_time := 0.0
var idle_time := 0.0
var wander_dir := Vector3.ZERO
var wander_timer := 0.0
var attack_cooldown := 0.0
var attack_swing := 0.0
var hit_flash_timer := 0.0
var is_dead := false
var player: Node3D = null

@onready var body_pivot: Node3D = $BodyPivot
@onready var left_leg: MeshInstance3D = $BodyPivot/LeftLeg
@onready var right_leg: MeshInstance3D = $BodyPivot/RightLeg
@onready var torso: MeshInstance3D = $BodyPivot/Torso
@onready var head: MeshInstance3D = $BodyPivot/Head
@onready var left_arm: MeshInstance3D = $BodyPivot/LeftArm
@onready var right_arm: MeshInstance3D = $BodyPivot/RightArm

func _ready() -> void:
	hp = max_hp
	pick_new_wander()
	if body_pivot:
		body_pivot.scale = Vector3(0.1, 0.1, 0.1)
		var tw := create_tween()
		tw.tween_property(body_pivot, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if not player:
		player = get_tree().get_first_node_in_group("player")
		move_and_slide()
		return

	var to_player := player.global_position - global_position
	var flat_dist := Vector2(to_player.x, to_player.z).length()

	if flat_dist > despawn_range or global_position.y < -25.0:
		queue_free()
		return

	if hit_flash_timer > 0.0:
		hit_flash_timer -= delta
		if hit_flash_timer <= 0.0:
			set_body_tint(Color.WHITE)

	var world_root := get_tree().current_scene
	var night_time := true
	if world_root and world_root.has_method("is_night"):
		night_time = world_root.is_night()
	
	if hit_flash_timer <= 0.0:
		set_body_tint(Color(0.75, 1.0, 0.75) if night_time else Color.SANDY_BROWN)
	
	var target_dir := Vector3.ZERO
	var current_speed := move_speed
	var is_chasing := night_time and flat_dist <= detection_range
	
	

	if is_chasing:
		target_dir = Vector3(to_player.x, 0.0, to_player.z).normalized()
		current_speed = chase_speed
		if head:
			var local_target := to_local(player.global_position + Vector3(0.0, 1.2, 0.0))
			var desired_yaw := clampf(atan2(local_target.x, local_target.z), -0.9, 0.9)
			var desired_pitch := clampf(-atan2(local_target.y - 1.35, maxf(flat_dist, 0.5)), -0.6, 0.6)
			head.rotation.y = lerp_angle(head.rotation.y, desired_yaw, delta * 8.0)
			head.rotation.x = lerp_angle(head.rotation.x, desired_pitch, delta * 8.0)
	else:
		wander_timer -= delta
		if wander_timer <= 0.0:
			pick_new_wander()
		target_dir = wander_dir
		if head:
			head.rotation.x = lerp_angle(head.rotation.x, 0.0, delta * 5.0)
			head.rotation.y = lerp_angle(head.rotation.y, sin(idle_time * 0.7) * 0.35, delta * 3.0)

	for other: Node3D in get_tree().get_nodes_in_group("mobs"):
		if other != self:
			var push: Vector3 = global_position - other.global_position
			push.y = 0.0
			var d: float = push.length()
			if d > 0.01 and d < 2.4:
				target_dir += push.normalized() * (1.8 / d)


	if target_dir != Vector3.ZERO:
		target_dir = target_dir.normalized()
		velocity.x = move_toward(velocity.x, target_dir.x * current_speed, delta * 22.0)
		velocity.z = move_toward(velocity.z, target_dir.z * current_speed, delta * 22.0)
		var target_yaw := atan2(target_dir.x, target_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, delta * 9.0)

		if is_on_floor() and (is_on_wall() or has_step_ahead(target_dir)):
			velocity.y = jump_velocity
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 16.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 16.0)

	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	elif night_time and flat_dist < 3.1 and abs(to_player.y) < 2.6:
		attack_cooldown = 1.15
		if player.has_method("take_damage"):
			player.take_damage(0.2, global_position)
		attack_swing = 1.0
		if player.has_method("take_damage"):
			player.take_damage(2, global_position)
		elif player is CharacterBody3D:
			player.velocity += Vector3(target_dir.x * 11.0, 6.5, target_dir.z * 11.0)

	animate_body(delta, is_chasing)
	move_and_slide()

func has_step_ahead(dir: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, -0.8, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 1.45, 1)
	return not space.intersect_ray(query).is_empty()

func pick_new_wander() -> void:
	wander_timer = randf_range(2.0, 4.5)
	if randf() < 0.35:
		wander_dir = Vector3.ZERO
	else:
		var angle := randf() * TAU
		wander_dir = Vector3(cos(angle), 0.0, sin(angle))

func animate_body(delta: float, is_chasing: bool) -> void:
	idle_time += delta
	if attack_swing > 0.0:
		attack_swing = maxf(0.0, attack_swing - delta * 4.5)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var slam_angle := sin(attack_swing * PI) * 1.15

	if horiz_speed > 0.3:
		walk_time += delta * horiz_speed * 2.3
		var swing := sin(walk_time) * 0.7
		var arm_raise := deg_to_rad(-95) if is_chasing else deg_to_rad(-65)
		if left_leg:
			left_leg.rotation.x = swing
		if right_leg:
			right_leg.rotation.x = -swing
		if left_arm:
			left_arm.rotation.x = arm_raise - swing * 0.25 - slam_angle
		if right_arm:
			right_arm.rotation.x = arm_raise + swing * 0.25 - slam_angle
		if body_pivot:
			body_pivot.position.y = abs(cos(walk_time)) * 0.12
			body_pivot.rotation.z = sin(walk_time) * 0.05
	else:
		var breathe := sin(idle_time * 2.5) * 0.05
		if left_leg:
			left_leg.rotation.x = lerp_angle(left_leg.rotation.x, 0.0, delta * 10.0)
		if right_leg:
			right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.0, delta * 10.0)
		if left_arm:
			left_arm.rotation.x = lerp_angle(left_arm.rotation.x, deg_to_rad(-65) + breathe - slam_angle, delta * 8.0)
		if right_arm:
			right_arm.rotation.x = lerp_angle(right_arm.rotation.x, deg_to_rad(-65) - breathe - slam_angle, delta * 8.0)
		if body_pivot:
			body_pivot.position.y = lerp(body_pivot.position.y, 0.0, delta * 10.0)
			body_pivot.rotation.z = lerp_angle(body_pivot.rotation.z, 0.0, delta * 10.0)

func set_body_tint(c: Color) -> void:
	for part: MeshInstance3D in [head, torso, left_leg, right_leg, left_arm, right_arm]:
		if part:
			var mat := part.get_active_material(0)
			if mat is StandardMaterial3D:
				if not mat.resource_local_to_scene:
					mat = mat.duplicate()
					mat.resource_local_to_scene = true
					part.set_surface_override_material(0, mat)
				mat.albedo_color = c if c != Color.WHITE else Color.WHITE

func take_hit(from_pos: Vector3) -> void:
	if is_dead:
		return
	hp -= 1
	var knock := (global_position - from_pos).normalized()
	velocity = Vector3(knock.x * 12.0, 7.5, knock.z * 12.0)
	hit_flash_timer = 0.15
	set_body_tint(Color(1.0, 0.25, 0.25))
	if body_pivot:
		body_pivot.scale = Vector3(1.2, 0.8, 1.2)
		var tw := create_tween()
		tw.tween_property(body_pivot, "scale", Vector3.ONE, 0.18)
	if hp <= 0:
		is_dead = true
		collision_layer = 0
		collision_mask = 0
		var death_tw := create_tween()
		death_tw.set_parallel(true)
		death_tw.tween_property(self, "rotation:z", deg_to_rad(90), 0.35).set_trans(Tween.TRANS_BOUNCE)
		death_tw.tween_property(self, "position:y", position.y - 1.0, 0.35)
		await death_tw.finished
		queue_free()
