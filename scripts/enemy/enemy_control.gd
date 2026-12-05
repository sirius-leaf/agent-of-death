extends Area2D


@export var health: int = 12

@onready var _hit_sfx: AudioStreamPlayer2D = $HitSfx


func take_damage(amount: int = 1) -> void:
	health -= amount
	
	if _hit_sfx:
		_hit_sfx.play()
	
	if health <= 0:
		queue_free()
