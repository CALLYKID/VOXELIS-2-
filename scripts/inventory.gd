extends CanvasLayer

const SAVE_PATH := "user://voxelis_bag.dat"
const WORLD_SAVE := "user://terra_save.dat"
const STARTER := {9: 20, 8: 20, 10: 20, 7: 20}

var grid: GridMap
var player: CharacterBody3D
var hud: CanvasLayer

var items := {}
var _button: Button
var _panel: PanelContainer
var _slots: GridContainer
var _saved_at := 0

func _ready() -> void:
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	items = STARTER.duplicate()
	if get_node("/root/Global").load_saved_game and FileAccess.file_exists(SAVE_PATH):
		var data = FileAccess.open(SAVE_PATH, FileAccess.READ).get_var()
		if data is Dictionary:
			items = data
	_saved_at = FileAccess.get_modified_time(WORLD_SAVE)
	
	_button = Button.new()
	_button.text = "BAG" if DisplayServer.is_touchscreen_available() else "BAG\n[E]"
	_button.focus_mode = Control.FOCUS_NONE
	_button.size = Vector2(96, 96)
	_button.pressed.connect(toggle)
	add_child(_button)
	
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.visible = false
	add_child(_panel)
	_slots = GridContainer.new()
	_slots.columns = 5
	_panel.add_child(_slots)
	
	_place_button()
	get_viewport().size_changed.connect(_place_button)


func _place_button() -> void:
	var place := player.get_node_or_null("MobileUI/PlaceBtn") as Node2D
	if place: _button.position = place.position + Vector2(-48, -256)
	

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E or (event.keycode == KEY_ESCAPE and _panel.visible):
			toggle()
	elif event is InputEventScreenTouch and event.pressed and event.index > 0:
		if _button.get_global_rect().has_point(event.position):
			toggle()

func toggle() -> void:
	_panel.visible = not _panel.visible
	get_tree().paused = _panel.visible
	if _panel.visible:
		player.set("joy_touch_index", -1)
		player.set("look_touch_index", -1)
		player.set("mobile_move", Vector2.ZERO)
		player.set("mobile_breaking", false)
		_refresh()
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _panel.visible else Input.MOUSE_MODE_CAPTURED

func add(id:int) -> void:
	items[id] = items.get(id, 0) + 1

func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	var ray: RayCast3D = player.get_node("Camera3D/RayCast3D")
	if not Input.is_action_just_pressed("v") or not ray.is_colliding():
		return
	var id: int = player.get("selected")
	var at := ray.get_collision_point() + ray.get_collision_normal()
	var cell := grid.local_to_map(grid.to_local(at))
	if grid.get_cell_item(cell) != id:
		return
	if items.get(id, 0) > 0:
		items[id] -= 1
		hud.popup("%s  x%d" % [_name(id), items[id]],
		Color.WHITE, 0.4)
	else:
		grid.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
		grid.get("modified_blocks")[cell] = GridMap.INVALID_CELL_ITEM
		hud.popup("Out of %s" % _name(id), Color("#ff8a8a"))

func _process(_delta: float) -> void:
	var stamp := FileAccess.get_modified_time(WORLD_SAVE)
	if stamp != _saved_at:
		_saved_at = stamp
		FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_var(items)

func _refresh() -> void:
	for old in _slots.get_children():
		old.queue_free()
	for id in items:
		if items[id] <= 0:
			continue
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(130, 110)
		slot.text = "%s\nx%d" % [_name(id), items[id]]
		slot.icon = _swatch(id)
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		slot.pressed.connect(_pick.bind(id))
		_slots.add_child(slot)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(toggle)
	_slots.add_child(close)

func _pick(id: int) -> void:
	player.set("selected", id)
	(player.get_node("Hotbar") as ItemList).deselect_all()
	toggle()

func _name(id: int) -> String:
	return grid.mesh_library.get_item_name(id).replace("_", " ")

func _swatch(id: int) -> Texture2D:
	var img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	img.fill(grid.call("get_block_particle_color", id))
	return ImageTexture.create_from_image(img)
