class_name SecurityDoor
extends StaticBody2D


@export var open_offset: Vector2 = Vector2(0.0, -640.0)
@export var open_duration: float = 0.45
@export var start_open: bool = false

@onready var _collision: CollisionShape2D = get_node_or_null("CollisionShape2D")

var _closed_pos: Vector2 = Vector2.ZERO
var _is_open: bool = false
var _tween: Tween = null


func _ready() -> void:
	_closed_pos = position
	if start_open:
		_is_open = true
		position = _closed_pos + open_offset
		if _collision:
			_collision.set_deferred("disabled", true)


func open_door() -> void:
	if _is_open:
		return
	_is_open = true
	if _collision:
		_collision.set_deferred("disabled", true)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", _closed_pos + open_offset, open_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func close_door() -> void:
	if not _is_open:
		return
	_is_open = false
	if _collision:
		_collision.set_deferred("disabled", false)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", _closed_pos, open_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
