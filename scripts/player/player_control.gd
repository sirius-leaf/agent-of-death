class_name PlayerControl
extends CharacterBody2D


const SPEED = 900.0
const JUMP_VELOCITY = -1800.0

@export var health: int = 3

@onready var _sprite_2d: Sprite2D = $Sprite2D
@onready var _player_shoot_module: PlayerShootModule = $PlayerShootModule

var _is_dead := false
var _restart_delay := 1.0


func _process(delta: float) -> void:
	if _is_dead:
		_restart_delay -= delta
		
		if _restart_delay <= 0.0:
			get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	
	_move_control(delta)
	_player_shoot_module.update(delta)


func _move_control(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("game_jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("game_left", "game_right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()


func take_damage(hazard_type: PlayerAdapt.HazardTypes) -> void:
	health -= 1
	
	if health <= 0:
		PlayerAdaptManager.add_adaptation_status(hazard_type)
		_is_dead = true
		_sprite_2d.visible = false
