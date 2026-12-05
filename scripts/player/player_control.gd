extends CharacterBody2D


const SPEED = 600.0
const JUMP_VELOCITY = -1500.0

@onready var _sprite_2d: Sprite2D = $Sprite2D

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


func _move_control(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("ui_left", "ui_right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()


func take_damage() -> void:
	_is_dead = true
	_sprite_2d.visible = false
