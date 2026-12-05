class_name PlayerProjectile
extends Area2D


@export var _move_speed: float = 2500.0
@export var _lifetime: float = 5.0

var move_direction := Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	
	rotation = move_direction.angle()


func _process(delta: float) -> void:
	position += move_direction * _move_speed * delta
	
	if _lifetime > 0:
		_lifetime -= delta
	else:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		queue_free()
