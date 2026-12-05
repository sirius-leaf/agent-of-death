class_name PlaceholderHazard
extends Area2D


@export var hazard_label: String = "LISTRIK"
@export var visual_color: Color = Color(0.85, 0.85, 0.85, 0.45)
@export var lethal_placeholder: bool = false

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _hazard_label_node: Label = get_node_or_null("HazardLabel")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if _visual:
		_visual.color = visual_color
	if _hazard_label_node:
		_hazard_label_node.text = hazard_label


func _on_body_entered(body: Node2D) -> void:
	if not lethal_placeholder:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(PlayerAdapt.HazardTypes.FIRE)
