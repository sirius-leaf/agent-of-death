class_name PlayerControl
extends CharacterBody2D


const SPEED = 900.0
const SPEED_ON_DEBUFF_MULTIPILER = 0.5
const JUMP_VELOCITY = -1800.0

@export var health: int = 3
@export var _dash_speed: float = 3600.0
@export var _dash_time: float = 0.2
@export var _dash_interval: float = 0.5
@export var _step_sound_interval: float = 0.25
@export var _stand_sprite: Texture2D
@export var _shoot_sprite: Texture2D

@onready var _player_sprite: Node2D = $playerSprites
@onready var _sprite_2d: Sprite2D = $playerSprites/Sprite2D
@onready var _animated_sprite_2d: AnimatedSprite2D = $playerSprites/AnimatedSprite2D
@onready var _player_shoot_module: PlayerShootModule = $PlayerShootModule
@onready var _audio_stream_player_2d: AudioStreamPlayer2D = $AudioStreamPlayer2D

var is_in_smoke := false

var _is_dead := false
var _restart_delay := 1.0
var _dash_timer := 0.0
var _step_timer := 0.0
var _recoil_velocity := Vector2.ZERO
var _recoil_lock_timer := 0.0


func _ready() -> void:
	_animated_sprite_2d.play("run")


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
	
	_sprite_2d.texture = _shoot_sprite if Input.is_action_pressed("game_shoot") else _stand_sprite


func _move_control(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if _recoil_lock_timer > 0.0:
		# Combustion recoil: no walking or jumping while the shot kicks you back.
		_recoil_lock_timer = maxf(0.0, _recoil_lock_timer - delta)
		_animated_sprite_2d.visible = false
		_sprite_2d.visible = true
		velocity.x = move_toward(velocity.x, 0, SPEED)
	else:
		# Handle jump.
		if Input.is_action_just_pressed("game_jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY

		if Input.is_action_just_pressed("game_dash") and !is_on_floor() and _dash_timer <= 0.0:
			_dash_timer = _dash_interval + _dash_time

		if _dash_timer > 0:
			_dash_timer -= delta

		var direction := Input.get_axis("game_left", "game_right")
		if direction:
			_animated_sprite_2d.visible = true
			_animated_sprite_2d.flip_h = sign(direction) < 0
			_sprite_2d.visible = false
			_sprite_2d.flip_h = sign(direction) < 0

			velocity.x = direction * (_dash_speed if _dash_timer > _dash_interval else SPEED) \
					* (SPEED_ON_DEBUFF_MULTIPILER if is_in_smoke and \
					PlayerAdaptManager.is_adapt_to_hazard(PlayerAdapt.HazardTypes.GAS) else 1.0)

			if _step_timer > 0:
				_step_timer -= delta
			else:
				if is_on_floor():
					_audio_stream_player_2d.play()

				_step_timer = _step_sound_interval
		else:
			_animated_sprite_2d.visible = false
			_sprite_2d.visible = true

			velocity.x = move_toward(velocity.x, 0, SPEED)

	if _recoil_velocity != Vector2.ZERO:
		velocity += _recoil_velocity
		_recoil_velocity = _recoil_velocity.move_toward(Vector2.ZERO, 5000.0 * delta)

	move_and_slide()


func apply_recoil(impulse: Vector2, lock_time: float = 0.0) -> void:
	# Latest shot owns the kick; spamming must not accumulate into flight.
	_recoil_velocity = impulse
	_recoil_lock_timer = maxf(_recoil_lock_timer, lock_time)


func is_movement_locked() -> bool:
	return _recoil_lock_timer > 0.0


func take_damage(hazard_type: PlayerAdapt.HazardTypes) -> void:
	if _is_dead:
		return
	
	health -= 1
	
	if health <= 0:
		PlayerAdaptManager.add_adaptation_status(hazard_type)
		_is_dead = true
		_player_sprite.visible = false
