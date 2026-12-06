class_name DialogueTrigger
extends Area2D


static var _seen: Dictionary = {}
static var _session_scene: String = ""

@export var speaker_name: String = "Jim the Reaper"
@export var dialogue_lines: PackedStringArray = PackedStringArray()
@export var one_shot: bool = true
@export var remember_after_death: bool = true

@export_group("Camera Focus")
@export var focus_target: NodePath
@export var focus_offset: Vector2 = Vector2.ZERO
@export var focus_zoom: float = 0.84
@export var focus_pan_duration: float = 0.65
@export var show_focus_reticle: bool = true

var _triggered: bool = false
var _key: String = ""


static func sync_session(scene_path: String) -> void:
	if scene_path != _session_scene:
		_seen.clear()
		_session_scene = scene_path


static func is_seen(key: String) -> bool:
	return not key.is_empty() and _seen.has(key)


static func mark_seen(key: String) -> void:
	if not key.is_empty():
		_seen[key] = true


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		scene_root = owner
	var scene_path: String = scene_root.scene_file_path if scene_root != null else ""
	var node_rel: String = str(scene_root.get_path_to(self)) if scene_root != null and scene_root.is_ancestor_of(self) else str(name)
	_key = "%s::%s" % [scene_path, node_rel]
	sync_session(scene_path)
	if remember_after_death and is_seen(_key):
		_triggered = true


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if one_shot and _triggered:
		return
	if dialogue_lines.is_empty():
		return
	_triggered = true
	if remember_after_death:
		mark_seen(_key)

	var has_focus: bool = false
	var focus_world_pos: Vector2 = Vector2.ZERO
	if not focus_target.is_empty():
		var target_node: Node2D = get_node_or_null(focus_target) as Node2D
		if target_node != null and is_instance_valid(target_node):
			has_focus = true
			focus_world_pos = target_node.global_position + focus_offset

	var payload: Array = []
	for i in range(dialogue_lines.size()):
		var entry: Dictionary = {"text": dialogue_lines[i]}
		if not speaker_name.is_empty():
			entry["name"] = speaker_name
		if i == 0 and has_focus:
			entry["focus_pos"] = focus_world_pos
			entry["focus_zoom"] = focus_zoom
			entry["focus_pan_duration"] = focus_pan_duration
			entry["show_focus_reticle"] = show_focus_reticle
		payload.append(entry)

	var dm := get_node_or_null("/root/DialogueManager")
	if dm and dm.has_method("show_dialogue"):
		dm.show_dialogue(payload)
