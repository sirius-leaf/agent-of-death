class_name LevelCheckpoint
extends Area2D


const ACTIVATE_SFX: AudioStream = preload("res://Assets/Sounds/UI/ButtonPressed.wav")

static var _scene_path: String = ""
static var _spawn_pos: Vector2 = Vector2.ZERO
static var _has_checkpoint: bool = false

@export var spawn_offset: Vector2 = Vector2(0.0, 58.0)

@onready var _indicator: ColorRect = get_node_or_null("Indicator")
@onready var _pole: ColorRect = get_node_or_null("Pole")
@onready var _status_label: Label = get_node_or_null("StatusLabel")
@onready var _sign_sprite: Sprite2D = get_node_or_null("SignSprite")

var _activated_here: bool = false
var _anim_time: float = 0.0
var _label_tween: Tween = null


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
	if _pole:
		_pole.visible = false
	if _indicator:
		_indicator.visible = false
	var current_scene: Node = get_tree().current_scene
	var path: String = current_scene.scene_file_path if current_scene else ""
	var target_pos: Vector2 = global_position + spawn_offset
	if has_checkpoint_for(path) and _spawn_pos.distance_to(target_pos) < 20.0:
		_activated_here = true
		_set_active_visual(true, false)
	else:
		_set_active_visual(false, false)
	queue_redraw()


func _process(delta: float) -> void:
	_anim_time += delta
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_anim_time * 3.8) * 5.0
	var cy: float = -132.0 + bob
	var pts := PackedVector2Array([
		Vector2(0.0, cy - 16.0),
		Vector2(14.0, cy),
		Vector2(0.0, cy + 16.0),
		Vector2(-14.0, cy),
	])
	if _activated_here:
		var ring_r: float = 20.0 + sin(_anim_time * 5.0) * 3.0
		draw_arc(Vector2(0.0, cy), ring_r, 0.0, TAU, 20, Color(0.08, 0.08, 0.08, 0.55), 2.5, true)
		draw_colored_polygon(pts, Color(0.06, 0.06, 0.06, 1.0))
		var inner := PackedVector2Array([
			Vector2(0.0, cy - 9.0),
			Vector2(8.0, cy),
			Vector2(0.0, cy + 9.0),
			Vector2(-8.0, cy),
		])
		draw_colored_polygon(inner, Color.WHITE)
	else:
		draw_colored_polygon(pts, Color.WHITE)
		var closed_pts := pts.duplicate()
		closed_pts.append(pts[0])
		draw_polyline(closed_pts, Color(0.12, 0.12, 0.12, 0.85), 3.0, true)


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
	sfx.volume_db = -9.0
	sfx.pitch_scale = 1.25
	sfx.finished.connect(sfx.queue_free)
	add_child(sfx)
	sfx.play()


func _set_active_visual(active: bool, pulse: bool) -> void:
	if _sign_sprite:
		_sign_sprite.modulate = Color.WHITE if active else Color(0.75, 0.75, 0.75, 1.0)
		if active and pulse:
			_sign_sprite.scale = Vector2(0.41, 0.41)
			var s_tw := create_tween()
			s_tw.tween_property(_sign_sprite, "scale", Vector2(0.36, 0.36), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _status_label:
		if active and pulse:
			_status_label.text = "CHECKPOINT AKTIF!"
			_status_label.visible = true
			_status_label.modulate.a = 1.0
			_status_label.position.y = -196.0
			if _label_tween and _label_tween.is_valid():
				_label_tween.kill()
			_label_tween = create_tween()
			_label_tween.tween_property(_status_label, "position:y", -216.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_label_tween.tween_interval(1.35)
			_label_tween.tween_property(_status_label, "modulate:a", 0.0, 0.35)
			_label_tween.tween_callback(func() -> void: _status_label.visible = false)
		else:
			_status_label.visible = false
