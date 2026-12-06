extends Area2D


@export var health: int = 12
@export var _movement_module: EnemyMovementModule
@export var _hit_sfx: AudioStreamPlayer2D
@export var _separation_radius: float = 64.0


func _ready() -> void:
	pass


func _process(delta: float) -> void:
	if !_movement_module:
		return
	
	global_position.x += delta * _movement_module.move_speed * _movement_module.move_direction_x


func take_damage(amount: int = 1) -> void:
	health -= amount
	
	if _hit_sfx:
		_hit_sfx.play()
	
	if health <= 0:
		queue_free()
