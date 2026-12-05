class_name PlaceholderEnemy
extends Area2D


signal defeated

@export var health: int = 6
@export var enemy_name: String = "MOLOTOV"
@export var hazard_tag: String = "API"
@export var tint_color: Color = Color(0.15, 0.15, 0.15, 1.0)
@export var is_boss: bool = false

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _info_label: Label = get_node_or_null("InfoLabel")


func _ready() -> void:
	add_to_group("enemy")
	if _visual:
		_visual.color = tint_color
	_update_label()


func take_damage(amount: int = 1) -> void:
	health -= amount
	_update_label()
	if _visual:
		_visual.color = Color.WHITE
		var tween := create_tween()
		tween.tween_property(_visual, "color", tint_color, 0.12)
	if health <= 0:
		defeated.emit()
		queue_free()


func _update_label() -> void:
	if _info_label:
		var prefix := "[BOSS] " if is_boss else ""
		_info_label.text = "%s[%s]\n(%s) HP:%d" % [prefix, enemy_name, hazard_tag, maxi(health, 0)]
