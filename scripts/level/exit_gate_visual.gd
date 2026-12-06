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

@onready var _frame_sprite: Sprite2D = get_node_or_null("FrameSprite")
@onready var _title_label: Label = get_node_or_null("TitleLabel")
@onready var _subtitle_label: Label = get_node_or_null("SubtitleLabel")
@onready var _arrow_beacon: Sprite2D = get_node_or_null("ArrowBeacon")

var _arrow_base_pos: Vector2 = Vector2(-145.0, -86.0)
var _time_acc: float = 0.0


func _ready() -> void:
	if _frame_sprite:
		_frame_sprite.visible = false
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
	var pulse: float = 0.85 if Engine.is_editor_hint() else (0.60 + 0.40 * sin(_time_acc * 3.8))
	var ink := Color(0.06, 0.06, 0.06, 1.0)
	var paper := Color(0.98, 0.98, 0.98, 1.0)

	# Outer architectural pillars & lintel
	draw_rect(Rect2(-102.0, -296.0, 204.0, 296.0), ink, true)
	draw_rect(Rect2(-92.0, -286.0, 184.0, 286.0), paper, false, 3.5)

	# Inner glowing doorway opening
	draw_rect(Rect2(-72.0, -256.0, 144.0, 252.0), Color(0.14, 0.14, 0.14, 1.0), true)
	draw_rect(Rect2(-64.0, -248.0, 128.0, 240.0), Color(0.95, 0.95, 0.95, 0.14 + 0.12 * pulse), true)
	draw_rect(Rect2(-72.0, -256.0, 144.0, 252.0), paper, false, 3.0)

	# Framed header sign box behind Title & Subtitle
	draw_rect(Rect2(-132.0, -376.0, 264.0, 74.0), ink, true)
	draw_rect(Rect2(-126.0, -370.0, 252.0, 62.0), paper, false, 3.0)

	# Threshold hazard stripes
	draw_rect(Rect2(-108.0, -14.0, 216.0, 14.0), ink, true)
	for sx in range(-96, 98, 24):
		draw_line(Vector2(float(sx), -2.0), Vector2(float(sx) + 10.0, -12.0), paper, 4.0)

	# Animated triple chevrons inside doorway
	for i in range(3):
		var shift: float = 0.0 if Engine.is_editor_hint() else fposmod(_time_acc * 2.2 - float(i) * 0.28, 1.0)
		var alpha: float = 0.85 if Engine.is_editor_hint() else (0.35 + 0.65 * sin(shift * PI))
		var cx: float = -34.0 + float(i) * 28.0
		var col := Color(1.0, 1.0, 1.0, alpha)
		draw_line(Vector2(cx - 14.0, -162.0), Vector2(cx + 10.0, -136.0), col, 5.0)
		draw_line(Vector2(cx - 14.0, -110.0), Vector2(cx + 10.0, -136.0), col, 5.0)
