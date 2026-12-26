extends CanvasLayer

var world: Node
var player: Node
var echo_pressed := false

var _top: Label
var _count: Label
var _popup: Label
var _echo_btn: Panel
var _echo_text: Label
var _flash: ColorRect
var _popup_tween: Tween
var _last_hp := 10.0
var _day := 1
var _last_time := 0.25
var _tick := 0.0

func _ready() -> void:
	layer = 2
	
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.05, 0.05, 0.0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	
	_top = _label(24, Control.PRESET_TOP_WIDE, 10)
	_popup = _label(34, Control.PRESET_TOP_WIDE, 150)
	_popup.modulate.a = 0.0
	
	_count = _label(24, Control.PRESET_TOP_RIGHT, 10)
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count.offset_left = -240
	_count.offset_right = -20
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	
	_echo_btn = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.55, 0.55, 0.55)
	style.set_corner_radius_all(48)
	_echo_btn.add_theme_stylebox_override("panel", style)
	_echo_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_echo_btn.offset_left = -143
	_echo_btn.offset_right = -47
	_echo_btn.offset_top = -434
	_echo_btn.offset_bottom = -338
	_echo_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_echo_btn)
	_follow_buttons()
	get_viewport().size_changed.connect(_follow_buttons)
	
	_echo_text = Label.new()
	_echo_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_echo_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_echo_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_echo_text.add_theme_font_size_override("font size", 22)
	_echo_btn.add_child(_echo_text)
	
	set_count(0)
	set_echo_ready(true, 0.0)
	popup("VOXELIS", Color("#8ff5e6"), 2.5)
	

func _follow_buttons() -> void:
	var place := player.get_node_or_null("MobileUI/PlaceBtn") as Node2D
	if place == null:
		return
	_echo_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_echo_btn.position = place.position + Vector2(-48, -150)
	_echo_btn.size = Vector2(96, 96)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _echo_btn.get_global_rect().has_point(event.position):
			echo_pressed = true
		elif event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_Q:
				echo_pressed = true


func _process(delta: float) -> void:
	var hp: float = player.get("hp")
	if hp < _last_hp:
		_flash.color.a = 0.22
	_last_hp = hp
	if _flash.color.a > 0.0:
		_flash.color.a = maxf(0.0, _flash.color.a - delta * 1.5)
	
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.1
	
	var t: float = world.get("time_of_day")
	if t < _last_time - 0.5:
		_day += 1
		popup("Day %d" % _day, Color("#ffe29a"), 2.0)
	_last_time = t
	
	var hours := fmod(t * 24.0, 24.0)
	var dirs := ["N","NW", "W", "SW", "S", "SE", "E", "NE"]
	var yaw := fposmod((player as Node3D).rotation.y, TAU)
	var facing: String = dirs[int(round(yaw / (PI / 4.0))) % 8]
	_top.text = "%s  |   Day%d   %02d:%02d" % [facing, _day, int(hours), int(fmod(hours, 1.0) * 6.0) * 10]
	
func set_count(n: int) -> void:
	_count.text = "Voxels   %d"  % n
	
	
func set_echo_ready(is_ready:bool, left: float) -> void:
	_echo_text.text = "ECHO\n[Q]" if is_ready else str(int(ceil(left)))
	if DisplayServer.is_touchscreen_available() and is_ready:
		_echo_text.text = "ECHO"
	_echo_btn.modulate.a = 1.0 if is_ready else 0.45
	
func popup(text: String, color: Color, hold := 0.9) -> void:
	_popup.text = text
	_popup.add_theme_color_override("font_color",  color)
	_popup.modulate.a = 1.0
	if _popup_tween:
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.tween_interval(hold)
	_popup_tween.tween_property(_popup, "modulate:a", 0.0, 0.5)
	
func _label(size: int, preset: int, top: float) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(preset)
	l.offset_top = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l
	
	
	
	
	
	
	
	
	
	
