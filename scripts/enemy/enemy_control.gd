extends Area2D


@export var health: int = 12

@onready var _hit_sfx: AudioStreamPlayer2D = $HitSfx


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func take_damage(amount: int = 1) -> void:
	health -= amount
	_hit_sfx.play()
	
	if health <= 0:
		queue_free()
