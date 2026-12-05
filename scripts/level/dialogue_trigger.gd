class_name DialogueTrigger
extends Area2D


@export var speaker_name: String = "Jim The Reaper"
@export var dialogue_lines: PackedStringArray = PackedStringArray()
@export var one_shot: bool = true

var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if one_shot and _triggered:
		return
	if dialogue_lines.is_empty():
		return
	_triggered = true
	var payload: Array = []
	for line in dialogue_lines:
		if speaker_name.is_empty():
			payload.append({"text": line})
		else:
			payload.append({"name": speaker_name, "text": line})
	var dm := get_node_or_null("/root/DialogueManager")
	if dm and dm.has_method("show_dialogue"):
		dm.show_dialogue(payload)
