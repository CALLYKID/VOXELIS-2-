extends GPUParticles3D

func _ready() -> void:
	emitting = true

func _on_finished() -> void:
	queue_free()

func set_particle_color(c: Color) -> void:
	var mat := process_material as ParticleProcessMaterial
	if mat:
		var unique_mat := mat.duplicate() as ParticleProcessMaterial
		unique_mat.color = c
		process_material = unique_mat
