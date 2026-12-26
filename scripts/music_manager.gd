extends Node

@onready var day_music: AudioStreamPlayer = $DayMusic
@onready var night_music: AudioStreamPlayer = $NightMusic

var target_day_db := -10.0
var target_night_db := -80.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if day_music and day_music.stream:
		day_music.play()
	if night_music and night_music.stream:
		night_music.volume_db = -80.0
		night_music.play()

func _process(delta: float) -> void:
	var is_night := false
	var scene := get_tree().current_scene
	if scene and scene.has_method("is_night"):
		is_night = scene.is_night()

	target_day_db = -80.0 if is_night else -10.0
	target_night_db = -10.0 if is_night else -80.0

	if day_music:
		day_music.volume_db = move_toward(day_music.volume_db, target_day_db, delta * 25.0)
	if night_music:
		night_music.volume_db = move_toward(night_music.volume_db, target_night_db, delta * 25.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		var master_idx := AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(master_idx, not AudioServer.is_bus_mute(master_idx))
