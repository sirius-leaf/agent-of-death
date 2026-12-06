class_name DestructibleCover
extends Area2D


const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")
const HIT_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/EnemyHit/punch-light-3.wav")
const BREAK_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/EnemyHit/punch-light-4.wav")

@export var health: int = 3
@export var cover_label: String = ""
@export var show_label: bool = false

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _frame_sprite: Sprite2D = get_node_or_null("FrameSprite")
@onready var _hp_label: Label = get_node_or_null("HpLabel")

var _max_hp: int = 3
var _base_sprite_pos: Vector2 = Vector2(0.0, -44.0)


func _ready() -> void:
	add_to_group("enemy")
	_max_hp = maxi(health, 1)
	if _visual:
		_visual.visible = false
	if _frame_sprite:
		_base_sprite_pos = _frame_sprite.position
	_update_label()
	queue_redraw()


func take_damage(amount: int = 1) -> void:
	health -= amount
	_update_label()
	queue_redraw()
	if _frame_sprite:
		_frame_sprite.modulate = Color(2.1, 2.1, 2.1, 1.0)
		_frame_sprite.position = _base_sprite_pos + Vector2(randf_range(-5.0, 5.0), randf_range(-3.0, 3.0))
		var frame_tween := create_tween()
		frame_tween.set_parallel(true)
		frame_tween.tween_property(_frame_sprite, "modulate", Color.WHITE, 0.12)
		frame_tween.tween_property(_frame_sprite, "position", _base_sprite_pos, 0.12)
	if health <= 0:
		_spawn_break_vfx()
		queue_free()
	else:
		_play_hit_sfx(HIT_SFX, -11.0, randf_range(0.92, 1.15))


func _draw() -> void:
	if health >= _max_hp or health <= 0:
		return
	var ratio: float = clampf(float(health) / float(_max_hp), 0.0, 1.0)
	if ratio <= 0.68:
		var crack_col := Color(0.06, 0.06, 0.06, 0.88)
		draw_line(Vector2(-24.0, -32.0), Vector2(4.0, -4.0), crack_col, 3.5)
		draw_line(Vector2(4.0, -4.0), Vector2(-10.0, 22.0), crack_col, 3.0)
		if ratio <= 0.36:
			draw_line(Vector2(22.0, -26.0), Vector2(-2.0, 6.0), crack_col, 3.5)
			draw_line(Vector2(4.0, -4.0), Vector2(28.0, 18.0), crack_col, 3.0)

	draw_rect(Rect2(-42.0, -118.0, 84.0, 11.0), Color(0.05, 0.05, 0.05, 0.94), true)
	draw_rect(Rect2(-39.0, -115.0, 78.0, 5.0), Color.WHITE, true)
	draw_rect(Rect2(-39.0, -115.0, 78.0 * ratio, 5.0), Color(0.08, 0.08, 0.08, 1.0), true)


func _play_hit_sfx(stream: AudioStream, vol_db: float, pitch: float) -> void:
	var target_parent := get_tree().current_scene
	if target_parent == null or stream == null:
		return
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = stream
	sfx.global_position = global_position
	sfx.volume_db = vol_db
	sfx.pitch_scale = pitch
	sfx.finished.connect(sfx.queue_free)
	target_parent.add_child(sfx)
	sfx.play()


func _spawn_break_vfx() -> void:
	var target_parent := get_tree().current_scene
	if target_parent == null:
		return
	if target_parent.has_method("trigger_camera_shake"):
		target_parent.trigger_camera_shake(5.5)
	_play_hit_sfx(BREAK_SFX, -7.0, 0.85)

	var boom := Sprite2D.new()
	boom.texture = EXPLOSION_TEX
	boom.global_position = global_position
	boom.scale = Vector2(0.24, 0.24)
	boom.z_index = 10
	target_parent.add_child(boom)
	var tween := boom.create_tween()
	tween.set_parallel(true)
	tween.tween_property(boom, "scale", Vector2(0.42, 0.42), 0.24)
	tween.tween_property(boom, "modulate:a", 0.0, 0.24)
	tween.chain().tween_callback(boom.queue_free)

	for i in range(5):
		var chip := Polygon2D.new()
		chip.polygon = PackedVector2Array([Vector2(-8, -5), Vector2(9, -4), Vector2(7, 5), Vector2(-7, 4)])
		chip.color = Color(0.10, 0.10, 0.10, 1.0) if i % 2 == 0 else Color(0.88, 0.88, 0.88, 1.0)
		chip.global_position = global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-24.0, 16.0))
		chip.rotation = randf_range(0.0, TAU)
		chip.z_index = 11
		target_parent.add_child(chip)
		var angle: float = -PI * 0.5 + randf_range(-1.1, 1.1)
		var dist: float = randf_range(48.0, 96.0)
		var c_tw := chip.create_tween()
		c_tw.set_parallel(true)
		c_tw.tween_property(chip, "global_position", chip.global_position + Vector2(cos(angle), sin(angle)) * dist + Vector2(0.0, 28.0), 0.28)
		c_tw.tween_property(chip, "rotation", chip.rotation + randf_range(-3.5, 3.5), 0.28)
		c_tw.tween_property(chip, "modulate:a", 0.0, 0.28)
		c_tw.chain().tween_callback(chip.queue_free)


func _update_label() -> void:
	if _hp_label:
		_hp_label.visible = show_label and not cover_label.is_empty()
		if _hp_label.visible:
			_hp_label.text = cover_label
