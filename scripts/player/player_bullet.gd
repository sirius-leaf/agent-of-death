class_name PlayerProjectile
extends Area2D


@export var _move_speed: float = 2500.0
@export var _lifetime: float = 5.0

var move_direction := Vector2.RIGHT


func _ready() -> void:
	area_entered.connect(_on_body_entered)
	
	rotation = move_direction.angle()


func _process(delta: float) -> void:
	position += move_direction * _move_speed * delta
	
	if _lifetime > 0:
		_lifetime -= delta
	else:
		queue_free()


func _on_body_entered(area: Area2D) -> void:
	if area.is_in_group("enemy"):
		area.take_damage(2 if PlayerAdaptManager.is_adapt_to_hazard(PlayerAdapt.HazardTypes.ARROW) else 1)
		queue_free()
