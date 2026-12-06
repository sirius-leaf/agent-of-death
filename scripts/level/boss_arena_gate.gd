class_name BossArenaGate
extends Area2D


@export var entrance_door: NodePath
@export var boss_node: NodePath
@export var exit_door: NodePath

var _triggered: bool = false
var _boss_defeated_handled: bool = false
var _boss_ref: Node = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if not boss_node.is_empty():
		_boss_ref = get_node_or_null(boss_node)
		if _boss_ref and _boss_ref.has_signal("defeated"):
			_boss_ref.defeated.connect(_on_boss_defeated)


func _process(_delta: float) -> void:
	if _boss_defeated_handled or _boss_ref == null:
		return
	if not is_instance_valid(_boss_ref):
		_on_boss_defeated()


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	if not entrance_door.is_empty():
		var door: Node = get_node_or_null(entrance_door)
		if door and door.has_method("close_door"):
			door.close_door()
	if _boss_ref != null and is_instance_valid(_boss_ref) and _boss_ref.has_method("activate_boss"):
		_boss_ref.activate_boss()


func _on_boss_defeated() -> void:
	if _boss_defeated_handled:
		return
	_boss_defeated_handled = true
	if not exit_door.is_empty():
		var door_out: Node = get_node_or_null(exit_door)
		if door_out and door_out.has_method("open_door"):
			door_out.open_door()
	if not entrance_door.is_empty():
		var door_in: Node = get_node_or_null(entrance_door)
		if door_in and door_in.has_method("open_door"):
			door_in.open_door()
