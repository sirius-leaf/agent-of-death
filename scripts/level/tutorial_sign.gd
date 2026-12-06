@tool
class_name TutorialSign
extends Node2D


@export_multiline var sign_text: String = "[A/D] Gerak":
	set(value):
		sign_text = value
		_apply_sign()

@export var font_size: int = 52:
	set(value):
		font_size = value
		_apply_sign()

@onready var _label: Label = get_node_or_null("Label")


func _ready() -> void:
	_apply_sign()


func _apply_sign() -> void:
	if not is_node_ready():
		return
	if _label == null:
		_label = get_node_or_null("Label")
	if _label:
		_label.text = sign_text
		_label.add_theme_font_size_override("font_size", font_size)
