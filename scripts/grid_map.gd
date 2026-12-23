extends GridMap

const BREAK_PARTCILES := preload("res://scenes/particles.tscn")
const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")
const SAVE_PATH := "user://terra_save.dat"

@export var player: Node3D
@export var chunk_size := 16
@export var render_distance := 2
@export var unload_distance := 3
@export var max_height := 10
@export var sea_level := 3
@export var noise_frequency := 0.015

@export_group("Block IDs")
@export var block_grass := 9
@export var block_dirt := 8
@export var block_stone := 5
@export var block_sand := 8
@export var block_leaves := 11
@export var block_log := 12
@export var block_planks := 4
@export var snap_player_to_ground := true

@onready var block_sfx: AudioStreamPlayer = $BlockSFX

@export_group("Block Sounds")
@export var sfx_grass: AudioStream
@export var sfx_wood: AudioStream
@export var sfx_stone: AudioStream
@export var sfx_ice: AudioStream


var height_noise := FastNoiseLite.new()

var loaded_chunks := {}
var modified_blocks := {}
var chunk_queue: Array[Vector2i] = []
var last_player_chunk := Vector2i(999999, 999999)
var mob_spawn_timer := 2.0
var gen_cooldown := 0

func _ready() -> void:
	cell_octant_size = 4
	randomize()
	var world_seed := randi()
	
	height_noise.seed = world_seed
	height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	height_noise.frequency = noise_frequency
	height_noise.fractal_octaves = 2
	
	clear()
	await get_tree().process_frame
	
	if player:
		var loaded_from_save := false
		if Global.load_saved_game:
			loaded_from_save = load_world()
		var spawn_chunk := get_chunk_coord(player.global_position)
		last_player_chunk = spawn_chunk
		generate_chunk(spawn_chunk)
		loaded_chunks[spawn_chunk] = true
		
		if (snap_player_to_ground and not loaded_from_save):
			var spawn_cell := local_to_map(to_local(player.global_position))
			var spawn_y := get_terrain_height(spawn_cell.x, spawn_cell.z)
			var safe_world_pos := to_global(map_to_local(Vector3i(spawn_cell.x, spawn_y + 3, spawn_cell.z)))
			player.global_position.y = safe_world_pos.y
		
		queue_surrounding_chunks(spawn_chunk)

func _process(delta: float) -> void:
	if not player:
		return
	
	mob_spawn_timer -= delta
	if mob_spawn_timer <= 0.0:
		mob_spawn_timer = 5.0
		try_spawn_mob()
	
	if gen_cooldown > 0:
		gen_cooldown -= 1
	elif not chunk_queue.is_empty():
		var next_coord: Vector2i = chunk_queue.pop_front()
		if not loaded_chunks.has(next_coord):
			generate_chunk(next_coord)
			loaded_chunks[next_coord] = true
			gen_cooldown = 3
	
	var current_chunk := get_chunk_coord(player.global_position)
	if current_chunk != last_player_chunk:
		last_player_chunk = current_chunk
		queue_surrounding_chunks(current_chunk)

func destroy_block(world_coordinate: Vector3) -> void:
	var map_coordinate := local_to_map(to_local(world_coordinate))
	var old_id := get_cell_item(map_coordinate)
	
	if old_id != INVALID_CELL_ITEM:
		play_block_sound(old_id, 1.0)
		spawn_break_particles(to_global(map_to_local(map_coordinate)), old_id)
	
	modified_blocks[map_coordinate] = INVALID_CELL_ITEM
	set_cell_item(map_coordinate, INVALID_CELL_ITEM)

func hit_block(block_id: int)-> void:
	play_block_sound(block_id, 0.8)

func play_block_sound(block_id: int, base_pitch: float) -> void:
	if not block_sfx:
		return
	match block_id:
		9,8,11:
			block_sfx.stream = sfx_grass
		12,13,4:
			block_sfx.stream = sfx_wood
		10,7:
			block_sfx.stream = sfx_ice
		_:
			block_sfx.stream = sfx_stone
	if block_sfx.stream:
		block_sfx.pitch_scale = base_pitch * randf_range(0.9, 1.1)
		block_sfx.play()










func spawn_break_particles(spawn_pos: Vector3, block_id: int) -> void:
	var p := BREAK_PARTCILES.instantiate()
	get_parent().add_child(p)
	p.global_position = spawn_pos
	p.set_particle_color(get_block_particle_color(block_id))
	

func get_block_particle_color(block_id: int) -> Color:
	match block_id:
		9, 11:
			return Color("#4e8c32")
		8:
			return Color("#8c5c38")
		5:
			return Color("#d9c282")
		4:
			return Color("#a84832")
		13, 2, 3:
			return Color("#5c5c60")
		12:
			return Color("#4a2e1b")
		10:
			return Color("#8cd6f5")
		7:
			return Color("#3ce8dc")
		6:
			return Color("#303034")
		_:
			return Color("#999999")



func place_block(world_coordinate: Vector3, block_index: int) -> void:
	var map_coordinate := local_to_map(to_local(world_coordinate))
	modified_blocks[map_coordinate] = block_index
	set_cell_item(map_coordinate, block_index)
	play_block_sound(block_index, 0.8)

func get_chunk_coord(world_pos: Vector3) -> Vector2i:
	var cell := local_to_map(to_local(world_pos))
	return Vector2i(
		floori(float(cell.x) / chunk_size),
		floori(float(cell.z) / chunk_size)
	)

func get_terrain_height(x: int, z: int) -> int:
	var n := height_noise.get_noise_2d(x, z)
	return int((n + 1.0) * 0.5 * max_height) + 4

func queue_surrounding_chunks(center: Vector2i) -> void:
	for cx in range(center.x - render_distance, center.x + render_distance + 1):
		for cz in range(center.y - render_distance, center.y + render_distance + 1):
			var coord := Vector2i(cx, cz)
			if not loaded_chunks.has(coord) and not chunk_queue.has(coord):
				chunk_queue.append(coord)
	
	chunk_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center)
	)
	
	var to_unload: Array[Vector2i] = []
	for coord in loaded_chunks.keys():
		if abs(coord.x - center.x) > unload_distance or abs(coord.y - center.y) > unload_distance:
			to_unload.append(coord)
			
	for coord in to_unload:
		unload_chunk(coord)
		loaded_chunks.erase(coord)

func generate_chunk(coord: Vector2i) -> void:
	var start_x := coord.x * chunk_size
	var start_z := coord.y * chunk_size
	
	for lx in range(chunk_size):
		for lz in range(chunk_size):
			var wx := start_x + lx
			var wz := start_z + lz
			var height := get_terrain_height(wx, wz)
			var bottom_y := maxi(0, height - 5)
			
			for y in range(bottom_y, height):
				var pos := Vector3i(wx, y, wz)
				
				if modified_blocks.has(pos):
					continue
				
				if y == height - 1:
					if height <= sea_level:
						set_cell_item(pos, block_dirt)
					elif height >= max_height + 2:
						set_cell_item(pos, 10)
					else:
						set_cell_item(pos, block_grass)
				elif y >= height - 2:
					set_cell_item(pos, block_dirt)
				else:
					var ore_roll := posmod(hash(pos), 100)
					if ore_roll < 15:
						set_cell_item(pos, 7)
					elif ore_roll < 25:
						set_cell_item(pos, 6)
					else:
						set_cell_item(pos, block_stone)
			
			if height > sea_level + 1:
				if is_structure_spot(wx, wz):
					spawn_structure(Vector3i(wx, height, wz))
				elif is_tree_spot(wx, wz):
					spawn_tree(Vector3i(wx, height, wz))
	
	for pos: Vector3i in modified_blocks.keys():
		if floori(float(pos.x) / chunk_size) == coord.x and floori(float(pos.z) / chunk_size) == coord.y:
			set_cell_item(pos, modified_blocks[pos])

func unload_chunk(coord: Vector2i) -> void:
	var start_x := coord.x * chunk_size
	var start_z := coord.y * chunk_size
	for lx in range(chunk_size):
		for lz in range(chunk_size):
			for y in range(max_height + 10):
				set_cell_item(Vector3i(start_x + lx, y, start_z + lz), INVALID_CELL_ITEM)

func is_structure_spot(x: int, z: int) -> bool:
	var local_x := posmod(x, chunk_size)
	var local_z := posmod(z, chunk_size)
	if local_x < 4 or local_x > chunk_size - 5 or local_z < 4 or local_z > chunk_size - 5:
		return false
	var h := hash(Vector2i(x, z) + Vector2i(height_noise.seed + 77, height_noise.seed + 77))
	return posmod(h, 2500) < 3

func spawn_structure(base_pos: Vector3i) -> void:
	for fx in range(-2, 3):
		for fz in range(-2, 3):
			set_cell_item(base_pos + Vector3i(fx, -1, fz), 2)
			set_cell_item(base_pos + Vector3i(fx, 0, fz), 4)
			for y in range(1, 5):
				if abs(fx) == 2 and abs(fz) == 2:
					set_cell_item(base_pos + Vector3i(fx, y, fz), 2)
				else:
					set_cell_item(base_pos + Vector3i(fx, y, fz), INVALID_CELL_ITEM)
			if abs(fx) == 2 or abs(fz) == 2:
				set_cell_item(base_pos + Vector3i(fx, 5, fz), 4)
	set_cell_item(base_pos + Vector3i(0, 1, 0), 7)

func is_tree_spot(x: int, z: int) -> bool:
	var local_x := posmod(x, chunk_size)
	var local_z := posmod(z, chunk_size)
	if local_x < 2 or local_x > chunk_size - 3 or local_z < 2 or local_z > chunk_size - 3:
		return false
	var h := hash(Vector2i(x, z) + Vector2i(height_noise.seed, height_noise.seed))
	return posmod(h, 1000) < 15

func spawn_tree(base_pos: Vector3i) -> void:
	var trunk_height := 4
	for y in range(trunk_height):
		var p := base_pos + Vector3i(0, y, 0)
		set_cell_item(p, block_log)
	
	for y in range(trunk_height - 1, trunk_height + 1):
		for lx in range(-2, 3):
			for lz in range(-2, 3):
				if abs(lx) == 2 and abs(lz) == 2:
					continue
				var p := base_pos + Vector3i(lx, y, lz)
				if get_cell_item(p) == INVALID_CELL_ITEM:
					set_cell_item(p, block_leaves)
	
	for offset: Vector3i in [Vector3i(0, trunk_height + 1, 0), Vector3i(1, trunk_height + 1, 0), Vector3i(-1, trunk_height + 1, 0), Vector3i(0, trunk_height + 1, 1), Vector3i(0, trunk_height + 1, -1)]:
		var p: Vector3i = base_pos + offset
		if get_cell_item(p) == INVALID_CELL_ITEM:
			set_cell_item(p, block_leaves)




func try_spawn_mob() -> void:
	if not player or get_tree().get_nodes_in_group("mobs").size() >= 5:
		return
	for attempt in range(10):
		var angle := randf() * TAU
		var dist := randf_range(12.0, 26.0)
		var world_x := player.global_position.x + cos(angle) * dist
		var world_z := player.global_position.z + sin(angle) * dist
		var cell := local_to_map(to_local(Vector3(world_x, 0.0, world_z)))
		var ground_y := get_terrain_height(cell.x, cell.z)
		if ground_y <= sea_level:
			continue
		if get_cell_item(Vector3i(cell.x, ground_y - 1, cell.z)) == INVALID_CELL_ITEM:
			continue
		var spawn_world := to_global(map_to_local(Vector3i(cell.x, ground_y + 2, cell.z)))
		var mob := ZOMBIE_SCENE.instantiate()
		mob.add_to_group("mobs")
		get_parent().add_child(mob)
		mob.global_position = spawn_world
		return

func save_world() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		return
	var data := {
		"seed": height_noise.seed,
		"modified": modified_blocks,
		"player_pos": player.global_position if player else Vector3(0, 20, 0)
	}
	file.store_var(data)
func load_world() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return false
	var data = file.get_var()
	if data is Dictionary:
		height_noise.seed = data.get("seed", randi())
		modified_blocks = data.get("modified", {})
		if player and data.has("player_pos"):
			player.global_position = data["player_pos"]
		return true
	return false
