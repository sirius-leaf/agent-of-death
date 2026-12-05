extends Node2D


const CheckpointScript = preload("res://scripts/level/checkpoint.gd")
const HazardScript = preload("res://scripts/level/placeholder_hazard.gd")

@export var background_color: Color = Color(0.92, 0.92, 0.92, 1.0)
@export var level_title: String = ""


func _ready() -> void:
	HazardScript.reset_smoke_tracking()
	_setup_background()
	_restore_checkpoint()


func _setup_background() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	bg_layer.name = "LevelBackgroundLayer"
	var bg_rect := ColorRect.new()
	bg_rect.color = background_color
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_layer.add_child(bg_rect)
	add_child(bg_layer)


func _restore_checkpoint() -> void:
	var current_path := scene_file_path
	if CheckpointScript.has_checkpoint_for(current_path):
		var player := get_node_or_null("Player") as Node2D
		if player == null:
			player = get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			player.global_position = CheckpointScript.get_checkpoint_pos()
	else:
		CheckpointScript.clear()
