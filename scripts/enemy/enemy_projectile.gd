class_name EnemyProjectile
extends Area2D


@export var _move_speed: float = 400.0

var move_direction := Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	
	rotation = move_direction.angle()


func _process(delta: float) -> void:
	position += move_direction * _move_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage()
