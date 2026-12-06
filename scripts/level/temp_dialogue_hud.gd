class_name TempDialogueHud
extends CanvasLayer


const UI_FONT: FontFile = preload("res://Assets/Fonts/FreckleFace-Regular.ttf")
const BLIP_SFX: AudioStream = preload("res://Assets/Sounds/UI/Dialogue.wav")
const PORTRAIT_JIM: Texture2D = preload("res://Assets/Sprites/Player/PlayerStand.png")
const PORTRAIT_DIRECTOR: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Stand.png")
const BLIP_MAX_LENGTH: float = 0.06
const BAR_HEIGHT: float = 64.0
const PANEL_WIDTH: float = 860.0
const PANEL_HEIGHT: float = 170.0
const PANEL_BOTTOM_MARGIN: float = 34.0
const FRAME_CENTER_Y_BIAS: float = 78.0

@export var normal_speed: float = 0.028
@export var pause_speed: float = 0.12

var _root: Control = null
var _top_bar: ColorRect = null
var _bottom_bar: ColorRect = null
var _box_holder: Control = null
var _name_plate: PanelContainer = null
var _name_label: Label = null
var _portrait_frame: PanelContainer = null
var _portrait_rect: TextureRect = null
var _body_label: Label = null
var _page_label: Label = null
var _hint_label: Label = null
var _continue_indicator: Label = null
var _blip_sfx: AudioStreamPlayer = null

var _queue: Array = []
var _index: int = 0
var _current_text: String = ""
var _is_typing: bool = false
var _active: bool = false
var _is_closing: bool = false
var _pause_owned: bool = false
var _type_accum: float = 0.0
var _next_char_delay: float = 0.028
var _non_space_count: int = 0
var _input_lock: float = 0.0
var _close_cooldown: float = 0.0
var _bob_time: float = 0.0

var _intro_tween: Tween = null
var _outro_tween: Tween = null
var _portrait_tween: Tween = null
var _cam_tween: Tween = null

var _saved_cam: Camera2D = null
var _cutscene_cam: Camera2D = null
var _cam_return_pos: Vector2 = Vector2.ZERO
var _cam_return_zoom: Vector2 = Vector2.ONE
var _reticle_node: Node2D = null


class FocusReticle extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 1.0 + 0.06 * sin(_t * 5.2)
		var r: float = 72.0 * pulse
		var corner: float = 20.0
		var ink := Color(0.05, 0.05, 0.05, 0.90)
		var paper := Color(1.0, 1.0, 1.0, 0.92)

		var ring_r: float = 54.0 + fposmod(_t * 48.0, 38.0)
		var ring_a: float = clampf(1.0 - (ring_r - 54.0) / 38.0, 0.0, 1.0) * 0.55
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 28, Color(0.06, 0.06, 0.06, ring_a), 3.0, true)

		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var c := Vector2(sx * r, sy * r)
				var h := Vector2(sx * (r - corner), sy * r)
				var v := Vector2(sx * r, sy * (r - corner))
				draw_line(h, c, paper, 9.0)
				draw_line(c, v, paper, 9.0)
				draw_line(h, c, ink, 4.5)
				draw_line(c, v, ink, 4.5)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_build_ui()
	_prepare_blip_audio()
	call_deferred("_keep_bgm_alive")

	var dm := get_node_or_null("/root/DialogueManager")
	if dm and dm.has_signal("dialogue_started"):
		dm.dialogue_started.connect(_on_dialogue_started)


func _exit_tree() -> void:
	_cleanup_camera_immediately()
	if _pause_owned:
		var tree := get_tree()
		if tree != null:
			tree.paused = false
		_pause_owned = false


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "DialogueRoot"
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	_top_bar = ColorRect.new()
	_top_bar.name = "TopLetterbox"
	_top_bar.color = Color(0.04, 0.04, 0.04, 1.0)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_top = -BAR_HEIGHT
	_top_bar.offset_bottom = 0.0
	_root.add_child(_top_bar)

	_bottom_bar = ColorRect.new()
	_bottom_bar.name = "BottomLetterbox"
	_bottom_bar.color = Color(0.04, 0.04, 0.04, 1.0)
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.anchor_left = 0.0
	_bottom_bar.anchor_right = 1.0
	_bottom_bar.anchor_top = 1.0
	_bottom_bar.anchor_bottom = 1.0
	_bottom_bar.offset_top = 0.0
	_bottom_bar.offset_bottom = BAR_HEIGHT
	_root.add_child(_bottom_bar)

	_box_holder = Control.new()
	_box_holder.name = "BoxHolder"
	_box_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_holder.anchor_left = 0.5
	_box_holder.anchor_right = 0.5
	_box_holder.anchor_top = 1.0
	_box_holder.anchor_bottom = 1.0
	_box_holder.offset_left = -PANEL_WIDTH * 0.5
	_box_holder.offset_right = PANEL_WIDTH * 0.5
	_box_holder.offset_top = -(PANEL_HEIGHT + PANEL_BOTTOM_MARGIN)
	_box_holder.offset_bottom = -PANEL_BOTTOM_MARGIN
	_box_holder.pivot_offset = Vector2(PANEL_WIDTH * 0.5, PANEL_HEIGHT * 0.5)
	_root.add_child(_box_holder)

	var shadow := Panel.new()
	shadow.name = "DropShadow"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shadow.offset_left = 6.0
	shadow.offset_top = 6.0
	shadow.offset_right = 6.0
	shadow.offset_bottom = 6.0
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0.04, 0.04, 0.04, 1.0)
	shadow_style.set_corner_radius_all(4)
	shadow.add_theme_stylebox_override("panel", shadow_style)
	_box_holder.add_child(shadow)

	var panel := Panel.new()
	panel.name = "MainPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.97, 0.97, 0.97, 1.0)
	panel_style.border_color = Color(0.04, 0.04, 0.04, 1.0)
	panel_style.set_border_width_all(5)
	panel_style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", panel_style)
	_box_holder.add_child(panel)

	var inner_border := Panel.new()
	inner_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_border.offset_left = 7.0
	inner_border.offset_top = 7.0
	inner_border.offset_right = -7.0
	inner_border.offset_bottom = -7.0
	var inner_style := StyleBoxFlat.new()
	inner_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	inner_style.border_color = Color(0.08, 0.08, 0.08, 0.25)
	inner_style.set_border_width_all(2)
	inner_style.set_corner_radius_all(2)
	inner_border.add_theme_stylebox_override("panel", inner_style)
	panel.add_child(inner_border)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.name = "PortraitFrame"
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.position = Vector2(18.0, 15.0)
	_portrait_frame.size = Vector2(140.0, 140.0)
	_portrait_frame.custom_minimum_size = Vector2(140.0, 140.0)
	_portrait_frame.pivot_offset = Vector2(70.0, 70.0)
	var port_style := StyleBoxFlat.new()
	port_style.bg_color = Color(0.92, 0.92, 0.92, 1.0)
	port_style.border_color = Color(0.04, 0.04, 0.04, 1.0)
	port_style.set_border_width_all(4)
	port_style.set_corner_radius_all(4)
	port_style.set_content_margin_all(6)
	_portrait_frame.add_theme_stylebox_override("panel", port_style)
	panel.add_child(_portrait_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.name = "Portrait"
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_frame.add_child(_portrait_rect)

	_name_plate = PanelContainer.new()
	_name_plate.name = "NamePlate"
	_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_plate.position = Vector2(22.0, -24.0)
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color(0.05, 0.05, 0.05, 1.0)
	name_style.border_color = Color(0.97, 0.97, 0.97, 1.0)
	name_style.set_border_width_all(3)
	name_style.set_corner_radius_all(3)
	name_style.content_margin_left = 14.0
	name_style.content_margin_right = 14.0
	name_style.content_margin_top = 3.0
	name_style.content_margin_bottom = 3.0
	_name_plate.add_theme_stylebox_override("panel", name_style)
	_box_holder.add_child(_name_plate)

	_name_label = Label.new()
	_name_label.name = "NameLabel"
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.add_theme_font_override("font", UI_FONT)
	_name_label.add_theme_font_size_override("font_size", 24)
	_name_label.add_theme_color_override("font_color", Color.WHITE)
	_name_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_plate.add_child(_name_label)

	_page_label = Label.new()
	_page_label.name = "PageCounter"
	_page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_label.anchor_left = 1.0
	_page_label.anchor_right = 1.0
	_page_label.offset_left = -96.0
	_page_label.offset_top = 10.0
	_page_label.offset_right = -18.0
	_page_label.offset_bottom = 34.0
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_page_label.add_theme_font_override("font", UI_FONT)
	_page_label.add_theme_font_size_override("font_size", 16)
	_page_label.add_theme_color_override("font_color", Color(0.38, 0.38, 0.38, 1.0))
	panel.add_child(_page_label)

	_body_label = Label.new()
	_body_label.name = "BodyLabel"
	_body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body_label.offset_left = 176.0
	_body_label.offset_top = 28.0
	_body_label.offset_right = -24.0
	_body_label.offset_bottom = -38.0
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body_label.add_theme_font_override("font", UI_FONT)
	_body_label.add_theme_font_size_override("font_size", 24)
	_body_label.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05, 1.0))
	panel.add_child(_body_label)

	_hint_label = Label.new()
	_hint_label.name = "HintLabel"
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.anchor_left = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = -310.0
	_hint_label.offset_top = -32.0
	_hint_label.offset_right = -44.0
	_hint_label.offset_bottom = -8.0
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.text = "[E] Lanjut   [X] Lewati"
	_hint_label.add_theme_font_override("font", UI_FONT)
	_hint_label.add_theme_font_size_override("font_size", 15)
	_hint_label.add_theme_color_override("font_color", Color(0.36, 0.36, 0.36, 1.0))
	panel.add_child(_hint_label)

	_continue_indicator = Label.new()
	_continue_indicator.name = "ContinueIndicator"
	_continue_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_indicator.anchor_left = 1.0
	_continue_indicator.anchor_right = 1.0
	_continue_indicator.anchor_top = 1.0
	_continue_indicator.anchor_bottom = 1.0
	_continue_indicator.offset_left = -40.0
	_continue_indicator.offset_top = -34.0
	_continue_indicator.offset_right = -14.0
	_continue_indicator.offset_bottom = -8.0
	_continue_indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_indicator.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_continue_indicator.text = "▼"
	_continue_indicator.visible = false
	_continue_indicator.add_theme_font_size_override("font_size", 18)
	_continue_indicator.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05, 1.0))
	panel.add_child(_continue_indicator)

	_blip_sfx = AudioStreamPlayer.new()
	_blip_sfx.name = "BlipSfx"
	_blip_sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	_blip_sfx.stream = BLIP_SFX
	_blip_sfx.volume_db = -6.0
	add_child(_blip_sfx)


func _prepare_blip_audio() -> void:
	if not _blip_sfx or not _blip_sfx.stream:
		return
	var wav := _blip_sfx.stream.duplicate() as AudioStreamWAV
	if wav:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		var max_bytes := int(wav.mix_rate * BLIP_MAX_LENGTH) * 4
		if max_bytes > 0 and wav.data.size() > max_bytes:
			wav.data = wav.data.slice(0, max_bytes)
		_blip_sfx.stream = wav


func _keep_bgm_alive() -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	for node in tree.current_scene.find_children("BgmPlayer", "", true, false):
		if node is Node and node.process_mode != Node.PROCESS_MODE_ALWAYS:
			node.process_mode = Node.PROCESS_MODE_ALWAYS


func _start_dialogue(lines: Array) -> void:
	_on_dialogue_started(lines)


func _on_dialogue_started(lines: Array) -> void:
	if lines.is_empty():
		return
	if _active and not _is_closing:
		for item in lines:
			_queue.append(item)
		_update_page_counter()
		return
	_begin_dialogue(lines)


func _begin_dialogue(lines: Array) -> void:
	if _outro_tween and _outro_tween.is_valid():
		_outro_tween.kill()
		_outro_tween = null
	_cleanup_camera_immediately()
	_is_closing = false
	_active = true
	_queue = lines.duplicate()
	_index = 0
	_input_lock = 0.25
	_bob_time = 0.0

	_keep_bgm_alive()
	var tree := get_tree()
	if tree != null and not tree.paused:
		tree.paused = true
		_pause_owned = true

	_root.visible = true
	_play_intro_anim()
	_show_current_line()


func _play_intro_anim() -> void:
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	_top_bar.offset_top = -BAR_HEIGHT
	_top_bar.offset_bottom = 0.0
	_bottom_bar.offset_top = 0.0
	_bottom_bar.offset_bottom = BAR_HEIGHT
	_box_holder.scale = Vector2(0.92, 0.92)
	_box_holder.modulate.a = 0.0

	_intro_tween = create_tween()
	_intro_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(_top_bar, "offset_top", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_top_bar, "offset_bottom", BAR_HEIGHT, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_bottom_bar, "offset_top", -BAR_HEIGHT, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_bottom_bar, "offset_bottom", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_box_holder, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_box_holder, "modulate:a", 1.0, 0.16)


func _start_camera_focus(target_pos: Vector2, target_zoom_val: float, pan_duration: float, with_reticle: bool) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var viewport := get_viewport()
	if viewport == null:
		return

	if _cutscene_cam == null or not is_instance_valid(_cutscene_cam):
		var active_cam := viewport.get_camera_2d()
		if active_cam == null:
			var player := tree.get_first_node_in_group("player") as Node2D
			if player != null:
				active_cam = player.get_node_or_null("Camera2D") as Camera2D
		if active_cam == null or not is_instance_valid(active_cam):
			return
		_saved_cam = active_cam
		_cam_return_pos = active_cam.get_screen_center_position()
		_cam_return_zoom = active_cam.zoom

		_cutscene_cam = Camera2D.new()
		_cutscene_cam.name = "DialogueFocusCamera"
		_cutscene_cam.process_mode = Node.PROCESS_MODE_ALWAYS
		_cutscene_cam.position_smoothing_enabled = false
		_cutscene_cam.global_position = _cam_return_pos
		_cutscene_cam.zoom = _cam_return_zoom
		tree.current_scene.add_child(_cutscene_cam)
		_cutscene_cam.make_current()

	var clamped_zoom: float = clampf(target_zoom_val, 0.5, 1.35)
	var framed_pos: Vector2 = target_pos + Vector2(0.0, FRAME_CENTER_Y_BIAS / clamped_zoom)

	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = create_tween()
	_cam_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_cam_tween.set_parallel(true)
	_cam_tween.tween_property(_cutscene_cam, "global_position", framed_pos, maxf(0.15, pan_duration)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(_cutscene_cam, "zoom", Vector2(clamped_zoom, clamped_zoom), maxf(0.15, pan_duration)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	if _reticle_node and is_instance_valid(_reticle_node):
		_reticle_node.queue_free()
		_reticle_node = null

	if with_reticle:
		var ret := FocusReticle.new()
		ret.name = "DialogueThreatReticle"
		ret.process_mode = Node.PROCESS_MODE_ALWAYS
		ret.z_index = 25
		ret.global_position = target_pos
		ret.scale = Vector2(1.45, 1.45)
		ret.modulate.a = 0.0
		tree.current_scene.add_child(ret)
		_reticle_node = ret
		var r_tw := ret.create_tween()
		r_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		r_tw.tween_interval(pan_duration * 0.45)
		r_tw.set_parallel(true)
		r_tw.tween_property(ret, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		r_tw.tween_property(ret, "modulate:a", 1.0, 0.24)


func _cleanup_camera_immediately() -> void:
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
		_cam_tween = null
	if _reticle_node and is_instance_valid(_reticle_node):
		_reticle_node.queue_free()
	_reticle_node = null
	if _saved_cam and is_instance_valid(_saved_cam) and _saved_cam.is_inside_tree():
		_saved_cam.make_current()
	if _cutscene_cam and is_instance_valid(_cutscene_cam):
		_cutscene_cam.queue_free()
	_cutscene_cam = null
	_saved_cam = null


func _portrait_for(speaker: String) -> Texture2D:
	var lower := speaker.to_lower()
	if lower.contains("jim"):
		return PORTRAIT_JIM
	if lower.contains("director"):
		return PORTRAIT_DIRECTOR
	return null


func _show_current_line() -> void:
	if _index >= _queue.size():
		_close_dialogue(false)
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
		if dict.has("focus_pos") and dict["focus_pos"] is Vector2:
			var f_pos: Vector2 = dict["focus_pos"] as Vector2
			var f_zoom: float = float(dict.get("focus_zoom", 0.84))
			var f_dur: float = float(dict.get("focus_pan_duration", 0.65))
			var f_ret: bool = bool(dict.get("show_focus_reticle", true))
			_start_camera_focus(f_pos, f_zoom, f_dur, f_ret)
	elif item is String:
		body = item

	if speaker.is_empty():
		_name_plate.visible = false
	else:
		_name_label.text = speaker
		_name_plate.visible = true

	var portrait_tex := _portrait_for(speaker)
	if portrait_tex != null:
		_portrait_rect.texture = portrait_tex
		_portrait_frame.visible = true
		_body_label.offset_left = 176.0
		if _portrait_tween and _portrait_tween.is_valid():
			_portrait_tween.kill()
		_portrait_frame.scale = Vector2(1.06, 1.06)
		_portrait_tween = create_tween()
		_portrait_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_portrait_tween.tween_property(_portrait_frame, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_portrait_frame.visible = false
		_body_label.offset_left = 24.0

	_update_page_counter()
	_current_text = body
	_body_label.text = _current_text
	_body_label.visible_characters = 0
	_type_accum = 0.0
	_next_char_delay = normal_speed
	_non_space_count = 0
	_continue_indicator.visible = false
	_is_typing = not _current_text.is_empty()
	if _is_typing:
		_advance_one_char()


func _update_page_counter() -> void:
	if _page_label == null:
		return
	var total := _queue.size()
	if total > 1:
		_page_label.text = "%d/%d" % [mini(_index + 1, total), total]
		_page_label.visible = true
	else:
		_page_label.visible = false


func _advance_one_char() -> void:
	if _body_label.visible_characters < _current_text.length():
		_body_label.visible_characters += 1
		var ch := _current_text[_body_label.visible_characters - 1]
		if ch != " " and ch != "\n":
			_non_space_count += 1
			if _non_space_count % 2 == 1 and _blip_sfx and _blip_sfx.stream:
				_blip_sfx.pitch_scale = randf_range(0.95, 1.08)
				_blip_sfx.play(0.0)
		_next_char_delay = pause_speed if ch in [".", ",", "!", "?", ";", ":"] else normal_speed
		if _body_label.visible_characters >= _current_text.length():
			_is_typing = false
			_continue_indicator.visible = true
	else:
		_is_typing = false
		_continue_indicator.visible = true


func _process(delta: float) -> void:
	if _close_cooldown > 0.0:
		_close_cooldown = maxf(0.0, _close_cooldown - delta)

	if not _active:
		return

	if _input_lock > 0.0:
		_input_lock = maxf(0.0, _input_lock - delta)

	var pause_open := _is_pause_menu_open()
	if _root.visible == pause_open:
		_root.visible = not pause_open

	var tree := get_tree()
	if tree != null and not pause_open and not _is_closing and not tree.paused:
		tree.paused = true
		_pause_owned = true

	if pause_open or _is_closing:
		return

	if _is_typing:
		_type_accum += delta
		while _is_typing and _type_accum >= _next_char_delay:
			_type_accum -= _next_char_delay
			_advance_one_char()
	else:
		_bob_time += delta
		_continue_indicator.offset_top = -34.0 + sin(_bob_time * 6.5) * 3.0
		_continue_indicator.offset_bottom = -8.0 + sin(_bob_time * 6.5) * 3.0


func _is_pause_menu_open() -> bool:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var pause_ui := tree.current_scene.get_node_or_null("LevelUi2/Control/PauseUi") as Control
	return pause_ui != null and pause_ui.visible


func _input(event: InputEvent) -> void:
	if not _active or _is_closing or _input_lock > 0.0:
		return
	if _is_pause_menu_open():
		return

	var skip_all := false
	var advance := false

	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_X:
			skip_all = true
		elif key.keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_Z]:
			advance = true

	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		advance = true

	if skip_all:
		get_viewport().set_input_as_handled()
		_close_dialogue(true)
		return

	if not advance:
		return

	get_viewport().set_input_as_handled()
	if _is_typing:
		_body_label.visible_characters = -1
		_is_typing = false
		_continue_indicator.visible = true
		if _blip_sfx:
			_blip_sfx.stop()
	else:
		_index += 1
		_show_current_line()


func _close_dialogue(fast_skip: bool = false) -> void:
	if _is_closing or not _active:
		return
	_is_closing = true
	_is_typing = false
	if _blip_sfx:
		_blip_sfx.stop()
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
		_cam_tween = null

	var has_cam_pan: bool = _cutscene_cam != null and is_instance_valid(_cutscene_cam)
	var return_dur: float = 0.24 if fast_skip else 0.48

	_outro_tween = create_tween()
	_outro_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_outro_tween.set_parallel(true)
	_outro_tween.tween_property(_box_holder, "scale", Vector2(0.92, 0.92), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_outro_tween.tween_property(_box_holder, "modulate:a", 0.0, 0.16)
	if _reticle_node and is_instance_valid(_reticle_node):
		_outro_tween.tween_property(_reticle_node, "modulate:a", 0.0, 0.16)

	var bar_dur: float = return_dur if has_cam_pan else 0.20
	_outro_tween.tween_property(_top_bar, "offset_top", -BAR_HEIGHT, bar_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_outro_tween.tween_property(_top_bar, "offset_bottom", 0.0, bar_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_outro_tween.tween_property(_bottom_bar, "offset_top", 0.0, bar_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_outro_tween.tween_property(_bottom_bar, "offset_bottom", BAR_HEIGHT, bar_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	if has_cam_pan:
		var back_pos: Vector2 = _cam_return_pos
		var back_zoom: Vector2 = _cam_return_zoom
		if _saved_cam and is_instance_valid(_saved_cam):
			back_pos = _saved_cam.get_screen_center_position()
			back_zoom = _saved_cam.zoom
		_outro_tween.tween_property(_cutscene_cam, "global_position", back_pos, return_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_outro_tween.tween_property(_cutscene_cam, "zoom", back_zoom, return_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	_outro_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_cleanup_camera_immediately()
	_root.visible = false
	_active = false
	_is_closing = false
	_queue.clear()
	_index = 0
	_close_cooldown = 0.15
	if _pause_owned:
		var tree := get_tree()
		if tree != null:
			tree.paused = false
		_pause_owned = false
