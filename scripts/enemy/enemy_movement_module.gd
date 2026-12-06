class_name EnemyMovementModule
extends Node2D


@export var move_speed: float = 250.0
@export var _follow_player_area: Area2D

@onready var _ground_ray: RayCast2D = $GroundRay
@onready var _wall_detector: Area2D = $WallDetector

var move_direction_x: float
var _player_position: Vector2
var _start_pos_x: float
var _is_colliding_with_wall := false

var _player_node: Node2D = null


func _ready() -> void:
	_wall_detector.body_entered.connect(_on_object_entered)
	_wall_detector.area_entered.connect(_on_object_entered)
	
	_wall_detector.body_exited.connect(_on_object_exited)
	_wall_detector.area_exited.connect(_on_object_exited)
	
	_start_pos_x = position.x
	
	if _follow_player_area:
		_follow_player_area.body_entered.connect(_on_follow_area_body_entered)
		_follow_player_area.body_exited.connect(_on_follow_area_body_exited)
	else:
		_player_node = get_tree().get_first_node_in_group("player")
		


func _process(delta: float) -> void:
	if !_player_node:
		move_direction_x = 0.0
		return
	
	_player_position = _player_node.global_position
	move_direction_x = sign(_player_position.x - global_position.x) * (1.0 if !_is_colliding_with_wall and _ground_ray.is_colliding() else 0.0)
	position.x = _start_pos_x * sign(_player_position.x - global_position.x)


func _on_object_entered(object: Node2D) -> void:
	_is_colliding_with_wall = object.is_in_group("player") or \
			object.is_in_group("enemy") or object.is_in_group("cover")


func _on_object_exited(object: Node2D) -> void:
	if object.is_in_group("player") or object.is_in_group("enemy") or object.is_in_group("cover"):
		_is_colliding_with_wall = false


func _on_follow_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_node = body


func _on_follow_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_node = null
