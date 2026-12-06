extends Area2D


@export var health: int = 12
@export var _movement_module: EnemyMovementModule
@export var _hit_sfx: AudioStreamPlayer2D
@export var _jump_ray: RayCast2D
@export var _player_delta_pos_y_to_jump: float = 360.0
@export var _jump_force: float = 1500.0
@export var _gravity_y: float = 2000.0


var _start_pos_y := 0.0
var _velocity_y := 0.0
var _is_grounded := true


func _ready() -> void:
	_start_pos_y = global_position.y


func _process(delta: float) -> void:
	if _movement_module:
		global_position.x += delta * _movement_module.move_speed * _movement_module.move_direction_x


func _physics_process(delta: float) -> void:
	if !_jump_ray or !_movement_module.player_node:
		return
	
	global_position.y += _velocity_y * delta
	
	if global_position.y - _movement_module.player_node.global_position.y > _player_delta_pos_y_to_jump and \
			_is_grounded and !_jump_ray.is_colliding() and global_position.y >= _start_pos_y:
		_velocity_y = -_jump_force
		_is_grounded = false
	
	if global_position.y >= _start_pos_y:
		global_position.y = _start_pos_y
		_is_grounded = global_position.y >= _start_pos_y
	else:
		_velocity_y += _gravity_y * delta
		


func take_damage(amount: int = 1) -> void:
	health -= amount
	
	if _hit_sfx:
		_hit_sfx.play()
	
	if health <= 0:
		queue_free()
