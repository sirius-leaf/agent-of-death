class_name LevelCheckpoint
extends Area2D


const ACTIVATE_SFX: AudioStream = preload("res://Assets/Sounds/UI/ButtonPressed.wav")

static var _scene_path: String = ""
static var _spawn_pos: Vector2 = Vector2.ZERO
static var _has_checkpoint: bool = false

@export var spawn_offset: Vector2 = Vector2(0.0, 64.0)

@onready var _indicator: ColorRect = get_node_or_null("Indicator")
@onready var _status_label: Label = get_node_or_null("StatusLabel")
@onready var _sign_sprite: Sprite2D = get_node_or_null("SignSprite")

var _activated_here: bool = false


static func set_checkpoint(scene_path: String, pos: Vector2) -> void:
	_scene_path = scene_path
	_spawn_pos = pos
	_has_checkpoint = true


static func has_checkpoint_for(scene_path: String) -> bool:
	return _has_checkpoint and not scene_path.is_empty() and _scene_path == scene_path


static func get_checkpoint_pos() -> Vector2:
	return _spawn_pos


static func clear() -> void:
	_scene_path = ""
	_spawn_pos = Vector2.ZERO
	_has_checkpoint = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var current_scene: Node = get_tree().current_scene
	var path: String = current_scene.scene_file_path if current_scene else ""
	var target_pos: Vector2 = global_position + spawn_offset
	if has_checkpoint_for(path) and _spawn_pos.distance_to(target_pos) < 16.0:
		_activated_here = true
		_set_active_visual(true, false)
	else:
		_set_active_visual(false, false)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		var current_scene: Node = get_tree().current_scene
		var path: String = current_scene.scene_file_path if current_scene else ""
		set_checkpoint(path, global_position + spawn_offset)
		var is_new: bool = not _activated_here
		_activated_here = true
		_set_active_visual(true, is_new)
		if is_new:
			_play_activate_sfx()


func _play_activate_sfx() -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = ACTIVATE_SFX
	sfx.volume_db = -10.0
	sfx.pitch_scale = 1.2
	sfx.finished.connect(sfx.queue_free)
	add_child(sfx)
	sfx.play()


func _set_active_visual(active: bool, pulse: bool) -> void:
	if _indicator:
		_indicator.color = Color.WHITE if active else Color(0.35, 0.35, 0.35, 1.0)
		if active and pulse:
			_indicator.scale = Vector2(1.35, 1.35)
			var tween := create_tween()
			tween.tween_property(_indicator, "scale", Vector2.ONE, 0.25)
	if _sign_sprite:
		_sign_sprite.modulate = Color.WHITE if active else Color(0.65, 0.65, 0.65, 1.0)
	if _status_label:
		_status_label.text = "CHECKPOINT!" if active else ""
		_status_label.visible = active
		if active and pulse:
			_status_label.scale = Vector2(1.25, 1.25)
			var lbl_tween := create_tween()
			lbl_tween.tween_property(_status_label, "scale", Vector2.ONE, 0.28)
