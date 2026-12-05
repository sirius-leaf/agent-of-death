class_name TutorialSign
extends Node2D


@export_multiline var sign_text: String = "[A/D] Gerak"
@export var font_size: int = 52

@onready var _label: Label = get_node_or_null("Label")


func _ready() -> void:
	if _label:
		_label.text = sign_text
		_label.add_theme_font_size_override("font_size", font_size)
