extends Node3D

@export var sun: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var day_length_seconds:= 150.0


var time_of_day := 0.25

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	time_of_day = fmod(time_of_day + delta / day_length_seconds, 1.0)
	var sun_angle := (time_of_day - 0.25) * TAU
	var sun_height := sin(sun_angle)

	if sun:
		sun.rotation.x = -sun_angle
		sun.rotation.y = deg_to_rad(30.0)
		var day_factor := clampf(sun_height * 2.5 + 0.2, 0.0, 1.0)
		sun.light_energy = lerpf(0.05, 1.35, day_factor)
		var sunset_amount := clampf(1.0 - abs(sun_height) * 3.5, 0.0, 1.0)
		sun.light_color = Color(1.0, 0.98, 0.92).lerp(Color(1.0, 0.45, 0.2), sunset_amount)
	
	if world_env and world_env.environment:
		var env := world_env.environment
		var day_factor := clampf(sun_height * 2.0 + 0.3, 0.0,1.0)
		env.ambient_light_energy = lerpf(0.08, 0.55, day_factor)
		var sky := env.sky
		if sky and sky.sky_material is ProceduralSkyMaterial:
			var mat := sky.sky_material as ProceduralSkyMaterial
			var sunset := clampf(1.0 - abs(sun_height) * 3.5, 0.0, 1.0)
			var top_col := Color(0.04, 0.05, 0.12).lerp(Color(0.25, 0.55, 0.95), day_factor)
			var horizon_col := Color(0.08, 0.1, 0.2).lerp(Color(0.65, 0.82, 0.98), day_factor)
			horizon_col = horizon_col.lerp(Color(0.95, 0.42, 0.18), sunset * 0.85)
			mat.sky_top_color = top_col
			mat.sky_horizon_color = horizon_col
			mat.ground_horizon_color = horizon_col
			

func is_night() -> bool:
	var sun_angle := (time_of_day - 0.25) * TAU
	return sin(sun_angle) < 0.0
