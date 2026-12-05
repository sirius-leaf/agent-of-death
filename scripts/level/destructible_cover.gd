class_name DestructibleCover
extends Area2D


const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")

@export var health: int = 3
@export var cover_label: String = "COVER"

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _frame_sprite: Sprite2D = get_node_or_null("FrameSprite")
@onready var _hp_label: Label = get_node_or_null("HpLabel")

var _base_color: Color = Color(0.9, 0.9, 0.9, 1.0)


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
	if _frame_sprite:
		_frame_sprite.modulate = Color(2.0, 2.0, 2.0, 1.0)
		var frame_tween := create_tween()
		frame_tween.tween_property(_frame_sprite, "modulate", Color.WHITE, 0.12)
	if health <= 0:
		_spawn_boom_vfx()
		queue_free()


func _spawn_boom_vfx() -> void:
	var target_parent := get_tree().current_scene
	if target_parent == null:
		return
	var boom := Sprite2D.new()
	boom.texture = EXPLOSION_TEX
	boom.global_position = global_position
	boom.scale = Vector2(0.28, 0.28)
	boom.z_index = 10
	target_parent.add_child(boom)
	var tween := boom.create_tween()
	tween.set_parallel(true)
	tween.tween_property(boom, "scale", Vector2(0.42, 0.42), 0.25)
	tween.tween_property(boom, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(boom.queue_free)


func _update_label() -> void:
	if _hp_label:
		_hp_label.text = "%s\nHP:%d" % [cover_label, maxi(health, 0)]
