extends Node

const Smooth := preload("res://scripts/smooth.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Hud := preload("res://scripts/hud.gd")
const Shards := preload("res://scripts/shards.gd")
const Resonance := preload("res://scripts/resonance.gd")
const Echo := preload("res://scripts/echo.gd")
const Combat := preload("res://scripts/combat.gd")
const Inventory := preload("res://scripts/inventory.gd")
const Structures := preload("res://scripts/structures.gd")
const NightSky := preload("res://scripts/night_sky.gd")

var _seen: Node = null


func _ready() -> void:
	DisplayServer.window_set_title("VOXELIS")


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or scene == _seen or not scene.is_node_ready():
		return
	_seen = scene

	var grid := scene.find_child("GridMap", true, false) as GridMap
	if grid == null:
		return

	if grid.get("player") != null and scene.has_method("is_night"):
		_setup_world(scene, grid)
	else:
		_setup_menu(scene, grid)


func _setup_world(world: Node, grid: GridMap) -> void:
	var player: CharacterBody3D = grid.get("player")
	var root := Node.new()
	root.name = "VoxelisExtras"

	var smooth := Smooth.new()
	smooth.world = world
	smooth.grid = grid

	var sounds := Sounds.new()

	var hud := Hud.new()
	hud.world = world
	hud.player = player

	var shards := Shards.new()
	shards.player = player
	shards.hud = hud
	shards.sounds = sounds

	var resonance := Resonance.new()
	resonance.grid = grid
	resonance.player = player
	resonance.shards = shards
	resonance.sounds = sounds
	resonance.hud = hud

	var echo := Echo.new()
	echo.grid = grid
	echo.player = player
	echo.sounds = sounds
	echo.hud = hud

	var combat := Combat.new()
	combat.grid = grid
	combat.player = player
	combat.shards = shards
	combat.sounds = sounds

	var bag := Inventory.new()
	bag.grid = grid
	bag.player = player
	bag.hud = hud
	resonance.mined.connect(bag.add)

	var builds := Structures.new()
	builds.grid = grid

	var sky := NightSky.new()
	sky.world = world
	sky.player = player

	for node in [smooth, sounds, hud, shards, resonance, echo, combat, bag, builds, sky]:
		root.add_child(node)
	world.add_child(root)

	_fix_dirt_icon(player)


func _setup_menu(scene: Node, grid: GridMap) -> void:
	grid.cell_octant_size = 8

	var layer := CanvasLayer.new()
	var title := Label.new()
	title.text = "V O X E L I S"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 90
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color("#8ff5e6"))
	title.add_theme_color_override("font_outline_color", Color("#10202c"))
	title.add_theme_constant_override("outline_size", 18)
	layer.add_child(title)
	scene.add_child(layer)

	var tween := title.create_tween().set_loops()
	tween.tween_property(title, "modulate", Color(0.8, 0.85, 1.0), 1.6)
	tween.tween_property(title, "modulate", Color.WHITE, 1.6)


func _fix_dirt_icon(player: Node) -> void:
	var bar := player.get_node_or_null("Hotbar") as ItemList
	if bar == null or bar.item_count < 2 or bar.get_item_icon(1) != null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for x in 16:
		for y in 16:
			img.set_pixel(x, y, Color("#8c5c38").darkened(rng.randf() * 0.35))
	img.resize(64, 64, Image.INTERPOLATE_NEAREST)
	bar.set_item_icon(1, ImageTexture.create_from_image(img))
