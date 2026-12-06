@tool
class_name ExitGateVisual
extends Node2D


@export var gate_title: String = "EXIT ->":
	set(value):
		gate_title = value
		_apply_labels()

@export var gate_subtitle: String = "MASUK":
	set(value):
		gate_subtitle = value
		_apply_labels()

@onready var _title_label: Label = get_node_or_null("TitleLabel")
@onready var _subtitle_label: Label = get_node_or_null("SubtitleLabel")
@onready var _arrow_beacon: Sprite2D = get_node_or_null("ArrowBeacon")

var _arrow_base_pos: Vector2 = Vector2(-145.0, -86.0)
var _time_acc: float = 0.0


func _ready() -> void:
	_apply_labels()
	if _arrow_beacon:
		_arrow_base_pos = _arrow_beacon.position
	queue_redraw()


func _apply_labels() -> void:
	if not is_node_ready():
		return
	if _title_label == null:
		_title_label = get_node_or_null("TitleLabel")
	if _subtitle_label == null:
		_subtitle_label = get_node_or_null("SubtitleLabel")
	if _title_label:
		_title_label.text = gate_title
	if _subtitle_label:
		_subtitle_label.text = gate_subtitle


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time_acc += delta
	if _arrow_beacon:
		_arrow_beacon.position.x = _arrow_base_pos.x + sin(_time_acc * 4.2) * 8.0
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.85 if Engine.is_editor_hint() else (0.55 + 0.45 * sin(_time_acc * 3.5))
	draw_rect(Rect2(-92.0, -304.0, 184.0, 304.0), Color(0.08, 0.08, 0.08, 0.92), true)
	draw_rect(Rect2(-82.0, -292.0, 164.0, 292.0), Color(1.0, 1.0, 1.0, 0.85 * pulse), false, 4.0)
	draw_line(Vector2(-32.0, -180.0), Vector2(36.0, -148.0), Color.WHITE, 6.0)
	draw_line(Vector2(-32.0, -116.0), Vector2(36.0, -148.0), Color.WHITE, 6.0)
