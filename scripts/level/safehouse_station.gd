class_name SafehouseStation
extends Area2D


signal combine_requested

@export var prompt_text: String = "[E] Meja Kombinasi Death Trait"

@onready var _prompt_label: Label = get_node_or_null("PromptLabel")

var _player_in_range: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if _prompt_label:
		_prompt_label.text = prompt_text
		_prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return
	if _is_interact_pressed(event):
		combine_requested.emit()
		var dm := get_node_or_null("/root/DialogueManager")
		if dm and dm.has_method("show_dialogue"):
			dm.show_dialogue([{"name": "Safehouse", "text": "Meja Kombinasi siap. Hubungkan UI Kombinasi ke signal combine_requested."}])
		if _prompt_label:
			_prompt_label.text = "UI KOMBINASI (WIP)"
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
			_prompt_label.text = prompt_text
			_prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		if _prompt_label:
			_prompt_label.visible = false
