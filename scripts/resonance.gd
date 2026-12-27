extends Node

const ORES := [6, 7]
const LOG := 12
const LEAVES := 11
const MAX_CHAIN := 20
const NONE := Vector3i(999999, 999999, 999999)

signal mined(id: int)

var grid: GridMap
var player: Node
var shards: Node3D
var sounds: Node
var hud: CanvasLayer

var _watch := NONE
var _watch_id := -1
var _watch_natural := false
var _queue: Array[Vector3i] = []
var _chain_id := -1
var _step := 0
var _wait := 0.0

func _physics_process(delta: float) -> void:
	_check_broken()
	_run_chain(delta)
	
	var cell: Vector3i = player.get("breaking_cell")
	if cell != NONE:
		var id := grid.get_cell_item(cell)
		if id != GridMap.INVALID_CELL_ITEM:
			_watch = cell
			_watch_id = id
			_watch_natural = not _placed_by_player(cell)

func _check_broken() -> void:
	if _watch == NONE or grid.get_cell_item(_watch) != GridMap.INVALID_CELL_ITEM:
		return
	var cell := _watch
	_watch = NONE
	
	var edits: Dictionary = grid.get("modified_blocks")
	if edits.get(cell, 0) != GridMap.INVALID_CELL_ITEM:
		return
		
	mined.emit(_watch_id)
	_drop(cell, _watch_id, 3)
	if not _watch_natural or not (_watch_id in ORES or _watch_id == LOG):
		return
		
	var found := _connected(cell, _watch_id)
	if _watch_id == LOG:
		if not found.is_empty():
			_fell(cell, found)
		return
	if found.is_empty():
		return
	_chain_id = _watch_id
	_queue = found
	_step = 0
	_wait = 0.1

func _run_chain(delta: float) -> void:
	if _queue.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.07

	var cell: Vector3i = _queue.pop_front()
	if grid.get_cell_item(cell) == _chain_id:
		grid.call("destroy_block", grid.to_global(grid.map_to_local(cell)))
		mined.emit(_chain_id)
		_drop(cell, _chain_id, 2)
		sounds.chime(_step)
		_step += 1
	if _queue.is_empty() and _step > 0:
		hud.popup("RESONANCE  x%d" % (_step + 1), Color("#8ff5e6"))

func _connected(start: Vector3i, id: int) -> Array[Vector3i]:
	var seen := {start: true}
	var frontier: Array[Vector3i] = [start]
	var found: Array[Vector3i] = []
	while not frontier.is_empty() and found.size() < MAX_CHAIN:
		var c: Vector3i = frontier.pop_front()
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var n := c + Vector3i(dx, dy, dz)
					if seen.has(n) or found.size() >= MAX_CHAIN:
						continue
					seen[n] = true
					if id == LOG and n.y < start.y:
						continue
					if grid.get_cell_item(n) == id and not _placed_by_player(n):
						found.append(n)
						frontier.append(n)
	return found
		
		
		
		
func _fell(stump: Vector3i, logs: Array[Vector3i]) -> void:
	var top := stump
	for c in logs:
		if c.y > top.y:
			top = c
	var leaves: Array[Vector3i] = []
	for dx in range(-2,3):
		for dy in range(-1, 3):
			for dz in range(-2,3):
				var c := top + Vector3i(dx, dy, dz)
				if grid.get_cell_item(c) == LEAVES and not _placed_by_player(c):
					leaves.append(c)
		
	var tree := Node3D.new()
	add_child(tree)
	tree.global_position = grid.to_global(grid.map_to_local(stump)) - Vector3(0, grid.cell_size.y / 2.0, 0)
	var spots: Array[Vector3] = []
	_lift(tree, logs, LOG,spots)
	_lift(tree, leaves,LEAVES, spots)
	var away: Vector3 = tree.global_position - (player as Node3D) .global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var axis := Vector3.UP.cross(away).normalized()
	
	var fall := tree.create_tween()
	fall.tween_method(func(angle: float) -> void: tree.basis = Basis(axis, angle),
		0.0, PI / 2.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(_land.bind(tree, spots, logs.size() + 1))
	sounds.chime(0)


func _lift(tree: Node3D, cells: Array[Vector3i], id: int, spots: Array[Vector3]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = grid.mesh_library.get_item_mesh(id)
	mm.instance_count = cells.size()
	var edits: Dictionary = grid.get("modified_blocks")
	for i in cells.size():
		var offset := grid.to_global(grid.map_to_local(cells[i])) - tree.global_position
		mm.set_instance_transform(i, Transform3D(Basis(), offset) * grid.mesh_library.get_item_mesh_transform(id))
		spots.append(offset)
		edits[cells[i]] = GridMap.INVALID_CELL_ITEM
		grid.set_cell_item(cells[i], GridMap.INVALID_CELL_ITEM)
		mined.emit(id)
	var copy := MultiMeshInstance3D.new()
	copy.multimesh = mm
	tree.add_child(copy)

func _land(tree: Node3D, spots: Array[Vector3], size: int) -> void:
	for i in range(0, spots.size(), 4):
		var color: Color = grid.call("get_block_particle_color", LOG if i < size - 1 else LEAVES)
		shards.burst(tree.to_global(spots[i]), color, 1)
	sounds.thud()
	hud.popup("TIMBER  x%d" % size, Color("#d9a066"))
	tree.queue_free()

func _placed_by_player(cell: Vector3i) -> bool:
	var edits: Dictionary = grid.get("modified_blocks")
	return edits.get(cell, GridMap.INVALID_CELL_ITEM) != GridMap.INVALID_CELL_ITEM


func _drop(cell: Vector3i, id:int, amount:int) -> void:
	var color: Color = grid.call("get_block_particle_color", id)
	shards.burst(grid.to_global(grid.map_to_local(cell)), color, amount)
