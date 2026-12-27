extends Node
const AIR := -1
const STONE := 5
const DARK := 2
const BRICK := 4
const GLASS := 10
enum { COAL = 6, DIAMOND = 7 }
const CEILING := 19

var grid: GridMap
var _done := {}
var _rng := RandomNumberGenerator.new()

func _process(_delta: float) -> void:
	var loaded: Dictionary = grid.get("loaded_chunks")
	for coord in _done.keys():
		if not loaded.has(coord):
			_done.erase(coord)
	for coord in loaded:
		if not _done.has(coord):
			_done[coord] = true
			_decorate(coord)
			return

func _decorate(coord: Vector2i) -> void:
	var noise: FastNoiseLite = grid.get("height_noise")
	_rng.seed = hash(Vector3i(coord.x, coord.y, noise.seed))
	if coord == Vector2i.ZERO or _rng.randf() > 0.2:
		return
	var start := coord * 16
	for x in 16:
		for z in 16:
			if grid.call("is_structure_spot", start.x + x, start.y + z):
				return

	var mid := _height(start.x + 8, start.y + 8)
	if mid <= int(grid.get("sea_level")) + 1:
		return
	var at := Vector3i(start.x + 1, mid, start.y + 1)

	match _rng.randi() % 5:
		0:
			_cabin(at + Vector3i(3, 0, 3), _rng.randi_range(5, 8), _rng.randi_range(5, 8))
		1:
			_tower(at + Vector3i(4, 0, 4))
		2:
			_ruin(at + Vector3i(3, 0, 3), _rng.randi_range(6, 9))
		3:
			_well(at + Vector3i(5, 0, 5))
		4:
			_cabin(at, 5, 5)
			_cabin(at + Vector3i(9, 0, 8), 5, _rng.randi_range(5, 6))
			_well(at + Vector3i(9, 0, 1))
			for i in range(2, 12):
				for z in [6, 7]:
					var p := Vector2i(at.x + i, at.z + z)
					_place(Vector3i(p.x, _height(p.x, p.y) - 1, p.y), STONE)

func _cabin(at: Vector3i, w: int, d: int) -> void:
	var wall: int = [BRICK, STONE][_rng.randi() % 2]
	var tall := _rng.randi_range(3, 4)
	var door := _rng.randi_range(1, w - 2)
	_ground(at, w, d, DARK, tall + 3)
	for y in tall:
		for x in w:
			for z in d:
				var side_x := x == 0 or x == w - 1
				var side_z := z == 0 or z == d - 1
				if side_x and side_z:
					_place(at + Vector3i(x, y, z), DARK)
				elif side_x or side_z:
					var window := y == 1 and (x + z) % 2 == 0
					_place(at + Vector3i(x, y, z), GLASS if window else wall)
	for y in 2:
		_place(at + Vector3i(door, y, 0), AIR)
	for step in 3:
		for x in range(step, w - step):
			for z in range(step, d - step):
				var edge := x == step or x == w - 1 - step or z == step or z == d - 1 - step
				if edge or step == 2:
					_place(at + Vector3i(x, tall + step, z), DARK if wall == BRICK else BRICK)
	_place(at + Vector3i(w - 2, 0, d - 2), DIAMOND if _rng.randf() < 0.3 else COAL)

func _tower(at: Vector3i) -> void:
	var tall := _rng.randi_range(5, 8)
	_ground(at, 5, 5, DARK, tall + 2)
	for y in tall + 1:
		for x in 5:
			for z in 5:
				var edge := x == 0 or x == 4 or z == 0 or z == 4
				if y == tall - 1:
					_place(at + Vector3i(x, y, z), DARK)
				elif edge and (y < tall or (x + z) % 2 == 0):
					_place(at + Vector3i(x, y, z), STONE if _rng.randf() < 0.8 else DARK)
	for y in 2:
		_place(at + Vector3i(2, y, 0), AIR)
	var path := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 2),
		Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3), Vector2i(1, 2)]
	for i in tall:
		var p: Vector2i = path[i % 8]
		_place(at + Vector3i(p.x, tall - 1, p.y), AIR if i >= tall - 3 else DARK)
		_place(at + Vector3i(p.x, i, p.y), STONE)
	_place(at + Vector3i(2, tall, 2), DIAMOND)

func _ruin(at: Vector3i, size: int) -> void:
	_ground(at, size, size, STONE, 5)
	for x in size:
		for z in size:
			if x == 0 or z == 0 or x == size - 1 or z == size - 1:
				for y in _rng.randi_range(0, 3):
					_place(at + Vector3i(x, y, z), DARK if _rng.randf() < 0.6 else STONE)
	for i in _rng.randi_range(2, 4):
		var spot := Vector3i(_rng.randi_range(2, size - 3), 0, _rng.randi_range(2, size - 3))
		_place(at + spot, DIAMOND if i == 0 else COAL)

func _well(at: Vector3i) -> void:
	_ground(at, 3, 3, STONE, 5)
	for x in 3:
		for z in 3:
			if x != 1 or z != 1:
				_place(at + Vector3i(x, 0, z), DARK)
			if x != 1 and z != 1:
				_place(at + Vector3i(x, 1, z), STONE)
				_place(at + Vector3i(x, 2, z), STONE)
			_place(at + Vector3i(x, 3, z), BRICK)
	_place(at + Vector3i(1, -1, 1), GLASS)

func _ground(at: Vector3i, w: int, d: int, floor_id: int, clear: int) -> void:
	for x in w:
		for z in d:
			var p := at + Vector3i(x, -1, z)
			_place(p, floor_id)
			for y in range(_height(p.x, p.z) - 1, p.y):
				_place(Vector3i(p.x, y, p.z), DARK)
			for y in clear:
				_place(at + Vector3i(x, y, z), AIR)

func _height(x: int, z: int) -> int:
	return grid.call("get_terrain_height", x, z)

func _place(cell: Vector3i, id: int) -> void:
	if cell.y <= CEILING and not grid.get("modified_blocks").has(cell):
		grid.set_cell_item(cell, id)
