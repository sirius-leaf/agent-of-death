class_name PlayerProjectile
extends Area2D

@export var _move_speed: float = 2500.0
@export var _lifetime: float = 5.0

var move_direction := Vector2.RIGHT
var pierce := false
var return_after := 0.0
var homing_target: Node2D = null

var _age := 0.0
var _hit_targets: Array[Node] = []
var _returning := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)

	rotation = move_direction.angle()


func _process(delta: float) -> void:
	_age += delta

	if _is_returning():
		if not _returning:
			# The way back is a fresh pass: enemies already hit on the way out can be hit again.
			_returning = true
			_hit_targets.clear()
		var to_target: Vector2 = homing_target.global_position - global_position
		if to_target.length() < 48.0:
			queue_free()
			return
		move_direction = to_target.normalized()

	position += move_direction * _move_speed * delta
	rotation = move_direction.angle()

	if _lifetime > 0:
		_lifetime -= delta
	else:
		queue_free()


func _is_returning() -> bool:
	return homing_target != null and is_instance_valid(homing_target) and _age >= return_after


func _on_area_entered(area: Area2D) -> void:
	if not area.is_in_group("enemy"):
		return

	if pierce:
		if area in _hit_targets:
			return
		_hit_targets.append(area)

	if area.has_method("take_damage"):
		area.take_damage(2 if PlayerAdaptManager.is_adapt_to_hazard(PlayerAdapt.HazardTypes.ARROW) else 1)

	if not pierce:
		queue_free()
