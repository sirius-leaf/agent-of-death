class_name SecurityDoor
extends StaticBody2D


const DOOR_SFX: AudioStream = preload("res://Assets/Sounds/UI/ButtonPressed.wav")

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
	draw_rect(Rect2(-half_w, -half_h, half_w * 2.0, half_h * 2.0), Color(0.07, 0.07, 0.07, 1.0), true)
	draw_rect(Rect2(-half_w + 3.0, -half_h + 3.0, half_w * 2.0 - 6.0, half_h * 2.0 - 6.0), Color.WHITE, false, 3.5)

	# Bottom & top hazard chevron bands
	for band_y in [-half_h + 6.0, half_h - 24.0]:
		draw_rect(Rect2(-half_w + 6.0, band_y, half_w * 2.0 - 12.0, 18.0), Color(0.14, 0.14, 0.14, 1.0), true)
		for sx in range(-36, 38, 18):
			draw_line(Vector2(float(sx), band_y + 15.0), Vector2(float(sx) + 8.0, band_y + 3.0), Color.WHITE, 3.5)

	# Reinforced steel panels & rivets
	for step_y in range(-240, 260, 80):
		var fy: float = float(step_y)
		draw_line(Vector2(-half_w + 8.0, fy), Vector2(half_w - 8.0, fy), Color(0.88, 0.88, 0.88, 1.0), 3.5)
		draw_line(Vector2(-half_w + 12.0, fy), Vector2(half_w - 12.0, fy - 34.0), Color(0.50, 0.50, 0.50, 0.85), 2.5)
		draw_circle(Vector2(-half_w + 13.0, fy - 12.0), 3.0, Color.WHITE)
		draw_circle(Vector2(half_w - 13.0, fy - 12.0), 3.0, Color.WHITE)

	# Center lock plate
	draw_rect(Rect2(-14.0, -36.0, 28.0, 72.0), Color.WHITE, true)
	draw_rect(Rect2(-8.0, -26.0, 16.0, 52.0), Color.BLACK, true)
	draw_circle(Vector2(0.0, 0.0), 4.5, Color.WHITE)


func _play_door_feedback() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root:
		if scene_root.has_method("trigger_camera_shake"):
			scene_root.trigger_camera_shake(5.0)
		var sfx := AudioStreamPlayer2D.new()
		sfx.stream = DOOR_SFX
		sfx.global_position = global_position
		sfx.volume_db = -5.0
		sfx.pitch_scale = 0.58
		sfx.finished.connect(sfx.queue_free)
		scene_root.add_child(sfx)
		sfx.play()


func open_door() -> void:
	if _is_open:
		return
	_is_open = true
	if _collision:
		_collision.set_deferred("disabled", true)
	_play_door_feedback()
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
	_play_door_feedback()
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", _closed_pos, open_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
