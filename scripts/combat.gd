extends Node2D

const REACH := 6.0
const DELAY := 0.4

var grid: GridMap
var player: CharacterBody3D
var shards: Node3D
var sounds: Node

var _cooldown := 0.0

func _physics_process(delta: float) -> void:
	_cooldown -= delta
	var swinging: bool = player.get("mobile_breaking")
	if not swinging and not DisplayServer.is_touchscreen_available():
		swinging = Input.is_action_pressed("left_click")
	if not swinging or _cooldown > 0.0:
		return
	
	var mob := _aimed_at()
	if mob == null:
		return
	_cooldown = DELAY
	mob.call("take_hit", player.global_position)
	sounds.thud()
	if mob.get("is_dead"):
		shards.burst(mob.global_position, Color("#5fae4f"), 8) 
	
func _aimed_at() -> Node3D:
	var cam: Camera3D = player.get_node("Camera3D")
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var limit := REACH
	var ray: RayCast3D = cam.get_node("RayCast3D")
	if ray.is_colliding() and ray.get_collider() == grid: limit = minf(limit, from.distance_to(ray.get_collision_point()) + 0.3)
	var best: Node3D = null
	for mob: Node3D in get_tree().get_nodes_in_group("mobs"):
		if mob.get("is_dead"):
			continue
		for h in [-0.7, 0.2, 1.1]:
			var to: Vector3 = mob.global_position + Vector3(0, h, 0) - from
			var along := to.dot(dir)
			if along > 0.0 and along < limit and (to - dir * along). length() < 0.8:
				limit = along
				best = mob
	return best
