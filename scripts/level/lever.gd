class_name LevelLever
extends Area2D


const LEVER_OFF_TEX: Texture2D = preload("res://Assets/Sprites/Environment/LeverOff.png")
const LEVER_ON_TEX: Texture2D = preload("res://Assets/Sprites/Environment/LeverOn.png")

@export var target_door: NodePath
@export var prompt_text: String = "[E] Tarik Tuas"
@export var one_shot: bool = true

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _lever_sprite: Sprite2D = get_node_or_null("LeverSprite")
@onready var _prompt_label: Label = get_node_or_null("PromptLabel")

var _player_in_range: bool = false
var _activated: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if _lever_sprite:
		_lever_sprite.texture = LEVER_OFF_TEX
	if _prompt_label:
		_prompt_label.text = prompt_text
		_prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return
	if one_shot and _activated:
		return
	if _is_interact_pressed(event):
		_activate()
		get_viewport().set_input_as_handled()


func _is_interact_pressed(event: InputEvent) -> bool:
	if InputMap.has_action("game_interact") and event.is_action_pressed("game_interact"):
		return true
	var key_event := event as InputEventKey
	return key_event != null and key_event.pressed and not key_event.echo and key_event.keycode == KEY_E


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		if _prompt_label:
			_prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		if _prompt_label and not _activated:
			_prompt_label.visible = false


func _activate() -> void:
	_activated = true
	if _lever_sprite:
		_lever_sprite.texture = LEVER_ON_TEX
	if _visual:
		_visual.color = Color.WHITE
	if _prompt_label:
		_prompt_label.text = "TERBUKA"
		_prompt_label.visible = true
	if not target_door.is_empty():
		var door := get_node_or_null(target_door)
		if door and door.has_method("open_door"):
			door.open_door()
