class_name DestructibleCover
extends Area2D


@export var health: int = 3
@export var cover_label: String = "COVER"

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _hp_label: Label = get_node_or_null("HpLabel")

var _base_color: Color = Color(0.15, 0.15, 0.15, 1.0)


func _ready() -> void:
	add_to_group("enemy")
	if _visual:
		_base_color = _visual.color
	_update_label()


func take_damage(amount: int = 1) -> void:
	health -= amount
	_update_label()
	if _visual:
		_visual.color = Color.WHITE
		var tween := create_tween()
		tween.tween_property(_visual, "color", _base_color, 0.12)
	if health <= 0:
		queue_free()


func _update_label() -> void:
	if _hp_label:
		_hp_label.text = "%s\nHP:%d" % [cover_label, maxi(health, 0)]
