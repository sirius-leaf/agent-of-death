class_name SecurityDoor
extends StaticBody2D


@export var open_offset: Vector2 = Vector2(0.0, -640.0)
@export var open_duration: float = 0.45
@export var start_open: bool = false

@onready var _collision: CollisionShape2D = get_node_or_null("CollisionShape2D")
@onready var _door_body: ColorRect = get_node_or_null("DoorBody")
@onready var _stripe: ColorRect = get_node_or_null("Stripe")

var _closed_pos: Vector2 = Vector2.ZERO
var _is_open: bool = false
var _tween: Tween = null


func _ready() -> void:
	add_to_group("cover")
	_closed_pos = position
	if _door_body:
		_door_body.visible = false
	if _stripe:
		_stripe.visible = false
	queue_redraw()
	if start_open:
		_is_open = true
		position = _closed_pos + open_offset
		if _collision:
			_collision.set_deferred("disabled", true)


func _draw() -> void:
	var half_w: float = 48.0
	var half_h: float = 320.0
	draw_rect(Rect2(-half_w, -half_h, half_w * 2.0, half_h * 2.0), Color(0.06, 0.06, 0.06, 1.0), true)
	draw_rect(Rect2(-half_w + 2.0, -half_h + 2.0, half_w * 2.0 - 4.0, half_h * 2.0 - 4.0), Color.WHITE, false, 4.0)
	for step_y in range(-280, 320, 80):
		var fy: float = float(step_y)
		draw_line(Vector2(-half_w + 8.0, fy), Vector2(half_w - 8.0, fy), Color(0.88, 0.88, 0.88, 1.0), 4.0)
		draw_line(Vector2(-half_w + 10.0, fy), Vector2(half_w - 10.0, fy - 36.0), Color(0.55, 0.55, 0.55, 0.9), 3.0)
	draw_rect(Rect2(-12.0, -34.0, 24.0, 68.0), Color.WHITE, true)
	draw_rect(Rect2(-6.0, -24.0, 12.0, 48.0), Color.BLACK, true)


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
