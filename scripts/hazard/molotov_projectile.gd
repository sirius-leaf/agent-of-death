extends Area2D


@export var _explosion_scene: PackedScene
@export var _move_speed: float = 1500.0
@export var _lifetime: float = 5.0
@export var _downforce: float = 1.0
@export var _rotate_speed: float = 180.0

@onready var _sprite_2d: Sprite2D = $Sprite2D

var move_direction := Vector2.RIGHT
var _exploded := false


func _ready() -> void:
	add_to_group("enemy_shot")
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_sprite_2d.rotation_degrees += _rotate_speed * delta
	move_direction.y += _downforce * delta
	position += move_direction * _move_speed * delta

	if _lifetime > 0:
		_lifetime -= delta
	else:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _exploded:
		return

	if body.is_in_group("player") or body.is_in_group("cover"):
		_exploded = true
		body_entered.disconnect(_on_body_entered)
		if body.is_in_group("player") and SafehouseStation.active_mix_id == "cremation":
			queue_free()
			return
		var explosion: Area2D = _explosion_scene.instantiate()
		explosion.global_position = global_position

		get_tree().current_scene.call_deferred("add_child", explosion)
		queue_free()
