extends Node2D


const CheckpointScript = preload("res://scripts/level/checkpoint.gd")
const HazardScript = preload("res://scripts/level/placeholder_hazard.gd")

@export var background_color: Color = Color(0.95, 0.95, 0.95, 1.0)
@export var background_texture: Texture2D
@export var background_tint: Color = Color(1.0, 1.0, 1.0, 0.30)
@export var background_scale: float = 2.6
@export var background_offset_y: float = -180.0
@export var background_parallax: Vector2 = Vector2(0.25, 0.05)
@export var level_title: String = ""


func _ready() -> void:
	HazardScript.reset_smoke_tracking()
	_register_environment_cover()
	_setup_background()
	_restore_checkpoint()


func _register_environment_cover() -> void:
	var env := get_node_or_null("Environment")
	if env == null:
		return
	for child in env.get_children():
		if child is StaticBody2D:
			child.add_to_group("cover")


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

	if background_texture == null:
		return

	var parallax_bg := ParallaxBackground.new()
	parallax_bg.layer = -9
	parallax_bg.name = "LevelParallaxBackground"

	var tile_w: float = float(background_texture.get_width()) * background_scale
	var parallax_layer := ParallaxLayer.new()
	parallax_layer.name = "CityLayer"
	parallax_layer.motion_scale = background_parallax
	parallax_layer.motion_mirroring = Vector2(tile_w * 2.0, 0.0)

	for i in range(2):
		var sprite := Sprite2D.new()
		sprite.name = "BgTile%d" % i
		sprite.texture = background_texture
		sprite.centered = false
		sprite.position = Vector2(tile_w * float(i), background_offset_y)
		sprite.scale = Vector2(background_scale, background_scale)
		sprite.modulate = background_tint
		parallax_layer.add_child(sprite)

	parallax_bg.add_child(parallax_layer)
	add_child(parallax_bg)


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
