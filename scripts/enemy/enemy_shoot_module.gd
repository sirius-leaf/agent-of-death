extends Node2D


@export var _projectile_scene: PackedScene
@export var _shoot_interval: float = 1.0

@onready var _attack_area: Area2D = $AttackArea

var _shoot_timer := 0.0
var _player: Node2D = null


func _ready() -> void:
	_attack_area.body_entered.connect(_on_body_entered)
	_attack_area.body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if not _projectile_scene or not _player:
		return

	if _shoot_timer < _shoot_interval:
		_shoot_timer += delta
	else:
		_shoot_projectile()

		_shoot_timer = 0


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player = body

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player = null

func _shoot_projectile() -> void:
	var bullet: EnemyProjectile = _projectile_scene.instantiate()
	bullet.global_position = global_position
	bullet.move_direction = (_player.global_position - global_position).normalized()

	get_tree().current_scene.add_child(bullet)
