class_name BossArenaGate
extends Area2D


@export var entrance_door: NodePath
@export var boss_node: NodePath
@export var exit_door: NodePath

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if not boss_node.is_empty():
		var boss := get_node_or_null(boss_node)
		if boss and boss.has_signal("defeated"):
			boss.defeated.connect(_on_boss_defeated)


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	if not entrance_door.is_empty():
		var door := get_node_or_null(entrance_door)
		if door and door.has_method("close_door"):
			door.close_door()


func _on_boss_defeated() -> void:
	if not exit_door.is_empty():
		var door_out := get_node_or_null(exit_door)
		if door_out and door_out.has_method("open_door"):
			door_out.open_door()
	if not entrance_door.is_empty():
		var door_in := get_node_or_null(entrance_door)
		if door_in and door_in.has_method("open_door"):
			door_in.open_door()
