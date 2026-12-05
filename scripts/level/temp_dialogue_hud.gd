class_name TempDialogueHud
extends CanvasLayer


@export var normal_speed: float = 0.03
@export var pause_speed: float = 0.10

@onready var _root_control: Control = $RootControl
@onready var _name_label: Label = $RootControl/Panel/NameLabel
@onready var _text_label: Label = $RootControl/Panel/TextLabel
@onready var _type_timer: Timer = $TypeTimer
@onready var _blip_sfx: AudioStreamPlayer = $BlipSfx

var _queue: Array = []
var _index: int = 0
var _current_text: String = ""
var _is_typing: bool = false


func _ready() -> void:
	layer = 20
	if _root_control:
		_root_control.visible = false
	if _type_timer:
		_type_timer.timeout.connect(_on_type_timeout)
	_prepare_blip_audio()
	var dm := get_node_or_null("/root/DialogueManager")
	if dm and dm.has_signal("dialogue_started"):
		dm.dialogue_started.connect(_start_dialogue)


func _prepare_blip_audio() -> void:
	if not _blip_sfx or not _blip_sfx.stream:
		return
	var wav := _blip_sfx.stream.duplicate() as AudioStreamWAV
	if wav:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		var max_bytes := int(wav.mix_rate * 0.06) * 4
		if max_bytes > 0 and wav.data.size() > max_bytes:
			wav.data = wav.data.slice(0, max_bytes)
		_blip_sfx.stream = wav


func _start_dialogue(lines: Array) -> void:
	if lines.is_empty():
		return
	_queue = lines.duplicate()
	_index = 0
	if _root_control:
		_root_control.visible = true
	_show_current_line()


func _show_current_line() -> void:
	if _index >= _queue.size():
		if _root_control:
			_root_control.visible = false
		if _type_timer:
			_type_timer.stop()
		if _blip_sfx:
			_blip_sfx.stop()
		return

	var item: Variant = _queue[_index]
	var speaker := ""
	var body := ""
	if item is Dictionary:
		var dict := item as Dictionary
		if dict.has("name"):
			speaker = str(dict["name"])
		if dict.has("text"):
			body = str(dict["text"])
	elif item is String:
		body = item

	if _name_label:
		if speaker.is_empty():
			_name_label.visible = false
		else:
			_name_label.text = speaker
			_name_label.visible = true

	_current_text = body
	if _text_label:
		_text_label.text = _current_text
		_text_label.visible_characters = 0
	_is_typing = true
	_advance_one_char()
	if _is_typing and _type_timer:
		_type_timer.start()


func _advance_one_char() -> void:
	if not _text_label:
		_is_typing = false
		return
	if _text_label.visible_characters < _current_text.length():
		_text_label.visible_characters += 1
		var ch := _current_text[_text_label.visible_characters - 1]
		if ch != " " and ch != "\n" and _blip_sfx and _blip_sfx.stream:
			_blip_sfx.pitch_scale = randf_range(0.95, 1.08)
			_blip_sfx.play(0.0)
		if _type_timer:
			_type_timer.wait_time = pause_speed if ch in [".", ",", "!", "?", ";", ":"] else normal_speed
	else:
		_is_typing = false
		if _type_timer:
			_type_timer.stop()


func _on_type_timeout() -> void:
	_advance_one_char()


func _unhandled_input(event: InputEvent) -> void:
	if not _root_control or not _root_control.visible:
		return
	var advance := false
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_Z, KEY_E]:
			advance = true
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	if not advance:
		return
	if _is_typing:
		if _text_label:
			_text_label.visible_characters = -1
		_is_typing = false
		if _type_timer:
			_type_timer.stop()
		if _blip_sfx:
			_blip_sfx.stop()
	else:
		_index += 1
		_show_current_line()
	get_viewport().set_input_as_handled()
