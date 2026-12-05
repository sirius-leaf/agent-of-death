extends Area2D


@export var _hazard_type: PlayerAdapt.HazardTypes

@onready var _gpu_particles_2d: GPUParticles2D = $GPUParticles2D


func _ready() -> void:
	_gpu_particles_2d.finished.connect(_on_particle_finished)
	_gpu_particles_2d.emitting = true
	
	body_entered.connect(_on_body_entered)


func _on_particle_finished() -> void:
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		if !PlayerAdaptManager.is_adapt_to_hazard(_hazard_type):
			body.take_damage(_hazard_type)
