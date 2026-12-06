class_name PlayerShootModule
extends Node2D


@export var _projectile_scene: PackedScene
@export var _shoot_interval: float = 0.2
@export var _shoot_interval_on_debuff: float = 0.5
@export var _reload_delay: float = 1.5
@export var _reload_delay_on_debuff: float = 2.5
@export var _max_ammo: int = 6
@export var _max_ammo_on_debuff: int = 4
@export var _plasma_charge_time: float = 0.6

@onready var _reload_sfx: AudioStreamPlayer2D = $ReloadSfx
@onready var _shoot_sfx: AudioStreamPlayer2D = $ShootSfx

var _current_ammo := 0
var _shoot_timer := 0.0
var _reload_timer := 0.0
var _shoot_direction := 1.0
var _start_pos_x := 0.0
var _player_adapt_manager: PlayerAdapt
var _plasma_charge := 0.0


func _ready() -> void:
	_start_pos_x = position.x
	_current_ammo = _max_ammo
	_player_adapt_manager = PlayerAdaptManager


func update(delta: float) -> void:
	if not _projectile_scene:
		return
	
	var input_direction := Input.get_axis("game_left", "game_right")
	
	if input_direction and not _is_player_locked():
		_shoot_direction = input_direction
		position.x = _start_pos_x * input_direction
	
	if _reload_timer <= 0.0:
		if SafehouseStation.active_mix_id == "plasma":
			_update_plasma_charge(delta)
		elif Input.is_action_pressed("game_shoot") and _shoot_timer <= 0.0:
			_shoot_projectile()
			_shoot_timer = _shoot_interval
			if _player_adapt_manager.is_adapt_to_hazard(PlayerAdapt.HazardTypes.ELECTRIC):
				_shoot_timer = _shoot_interval_on_debuff
	else:
		_plasma_charge = 0.0
		_reload_timer -= delta
		
		if _reload_timer <= 0.0:
			_current_ammo = _max_ammo \
					if !_player_adapt_manager.is_adapt_to_hazard(PlayerAdapt.HazardTypes.FIRE) else \
					_max_ammo_on_debuff
	
	if _shoot_timer > 0:
		_shoot_timer -= delta




func _update_plasma_charge(delta: float) -> void:
	if not Input.is_action_pressed("game_shoot") or _shoot_timer > 0.0:
		_plasma_charge = 0.0
		return
	_plasma_charge += delta
	if _plasma_charge < _plasma_charge_time:
		return
	_plasma_charge = 0.0
	_shoot_projectile()


func _shoot_projectile() -> void:
	var bullet: PlayerProjectile = _projectile_scene.instantiate()
	bullet.global_position = global_position
	bullet.move_direction = Vector2(_shoot_direction, 0.0)

	get_tree().current_scene.add_child(bullet)
	
	_shoot_sfx.pitch_scale = randf_range(0.95, 1.05)
	_shoot_sfx.play()
	
	_current_ammo -= 1
	
	if _current_ammo <= 0:
		_reload_sfx.play()
		_reload_timer = _reload_delay \
				if !_player_adapt_manager.is_adapt_to_hazard(PlayerAdapt.HazardTypes.PIERCE) else \
				_reload_delay_on_debuff


func _is_player_locked() -> bool:
	var parent_player := get_parent()
	return parent_player != null and parent_player.has_method("is_movement_locked") and parent_player.is_movement_locked()
