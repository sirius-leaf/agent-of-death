class_name SafehouseStation
extends Area2D


signal combine_requested

const SAFEHOUSE_TEX: Texture2D = preload("res://Assets/Sprites/UI/Safehouse.png")
const INTERACT_TEX: Texture2D = preload("res://Assets/Sprites/UI/InteractIcon.png")
const FONT_MAIN: FontFile = preload("res://Assets/Fonts/FreckleFace-Regular.ttf")
const MIX_SFX: AudioStream = preload("res://Assets/Sounds/UI/AbilityMixed.wav")
const BTN_SFX: AudioStream = preload("res://Assets/Sounds/UI/ButtonPressed.wav")

const TRAIT_BULLET_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalPeluru.png")
const TRAIT_FIRE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalApi.png")
const TRAIT_ELECTRIC_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalLIstrik.png")
const TRAIT_GAS_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalAsap.png")
const TRAIT_PIERCE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalTebasan.png")

const MIX_EXPLOSIVE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_PeluruMeledak.png")
const MIX_PLASMA_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_TembakanPlasma.png")
const MIX_STATIC_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_AsapStatis.png")
const MIX_BOOMERANG_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_PeluruBoomerang.png")

static var active_mix_id: String = ""

@export var prompt_text: String = "[E] Meja Kombinasi Death Trait"
@export var enable_builtin_workbench: bool = true

@onready var _prompt_label: Label = get_node_or_null("PromptLabel")
@onready var _emblem_sprite: Sprite2D = get_node_or_null("EmblemSprite")
@onready var _interact_icon: Sprite2D = get_node_or_null("InteractIcon")

var _player_in_range: bool = false
var _modal_open: bool = false
var _icon_base_y: float = -250.0
var _selected_traits: Array[int] = []

var _modal_layer: CanvasLayer = null
var _trait_buttons: Dictionary = {}
var _result_icon: TextureRect = null
var _result_title: Label = null
var _result_desc: Label = null
var _combine_btn: Button = null
var _test_unlock_btn: Button = null
var _sfx_player: AudioStreamPlayer = null


static func get_active_mix_info() -> Dictionary:
	match active_mix_id:
		"explosive":
			return {
				"id": "explosive",
				"name": "Peluru Meledak",
				"desc": "Peluru meledak AoE saat mengenai target!",
				"icon": MIX_EXPLOSIVE_TEX,
			}
		"plasma":
			return {
				"id": "plasma",
				"name": "Tembakan Plasma",
				"desc": "Peluru plasma besar (+2 Damage ekstra)!",
				"icon": MIX_PLASMA_TEX,
			}
		"static_smoke":
			return {
				"id": "static_smoke",
				"name": "Asap Statis",
				"desc": "Menyambar musuh sekitar dengan petir berantai!",
				"icon": MIX_STATIC_TEX,
			}
		"boomerang":
			return {
				"id": "boomerang",
				"name": "Peluru Boomerang",
				"desc": "Peluru memantul balik menembus arah lawan!",
				"icon": MIX_BOOMERANG_TEX,
			}
		_:
			return {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if _emblem_sprite == null:
		_emblem_sprite = Sprite2D.new()
		_emblem_sprite.name = "EmblemSprite"
		_emblem_sprite.texture = SAFEHOUSE_TEX
		_emblem_sprite.position = Vector2(0.0, -155.0)
		_emblem_sprite.scale = Vector2(0.26, 0.26)
		_emblem_sprite.z_index = -1
		add_child(_emblem_sprite)
	if _interact_icon == null:
		_interact_icon = Sprite2D.new()
		_interact_icon.name = "InteractIcon"
		_interact_icon.texture = INTERACT_TEX
		_interact_icon.position = Vector2(0.0, _icon_base_y)
		_interact_icon.scale = Vector2(0.14, 0.14)
		add_child(_interact_icon)
	else:
		_icon_base_y = _interact_icon.position.y
	_interact_icon.visible = false
	if _prompt_label:
		_prompt_label.text = prompt_text
		_prompt_label.visible = false
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "WorkbenchSfx"
	_sfx_player.volume_db = -6.0
	add_child(_sfx_player)


func _process(_delta: float) -> void:
	if _interact_icon:
		_interact_icon.visible = _player_in_range and not _modal_open
		if _interact_icon.visible:
			_interact_icon.position.y = _icon_base_y + sin(Time.get_ticks_msec() * 0.008) * 6.0


func _input(event: InputEvent) -> void:
	if not _modal_open:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null and key_event.pressed:
		if event.is_action_pressed("ui_cancel") or _is_interact_pressed(event):
			_close_modal()
			get_viewport().set_input_as_handled()
			return
		if key_event.keycode in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE, KEY_SHIFT, KEY_LEFT, KEY_RIGHT, KEY_UP]:
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _modal_open:
		return
	if _is_interact_pressed(event):
		combine_requested.emit()
		if enable_builtin_workbench:
			_open_modal()
		get_viewport().set_input_as_handled()


func _is_interact_pressed(event: InputEvent) -> bool:
	if InputMap.has_action("game_interact") and event.is_action_pressed("game_interact"):
		return true
	var key_event: InputEventKey = event as InputEventKey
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
		if _modal_open:
			_close_modal()


func _open_modal() -> void:
	_ensure_modal()
	_refresh_modal()
	_modal_open = true
	if _modal_layer:
		_modal_layer.visible = true
	if _prompt_label:
		_prompt_label.visible = false
	_play_ui_sfx(BTN_SFX)


func _close_modal() -> void:
	_modal_open = false
	if _modal_layer:
		_modal_layer.visible = false
	if _prompt_label and _player_in_range:
		_prompt_label.text = prompt_text
		_prompt_label.visible = true
	_play_ui_sfx(BTN_SFX)


func _get_trait_defs() -> Array[Dictionary]:
	return [
		{"type": int(PlayerAdapt.HazardTypes.ARROW), "label": "Peluru", "icon": TRAIT_BULLET_TEX},
		{"type": int(PlayerAdapt.HazardTypes.FIRE), "label": "Api", "icon": TRAIT_FIRE_TEX},
		{"type": int(PlayerAdapt.HazardTypes.ELECTRIC), "label": "Listrik", "icon": TRAIT_ELECTRIC_TEX},
		{"type": int(PlayerAdapt.HazardTypes.GAS), "label": "Asap", "icon": TRAIT_GAS_TEX},
		{"type": int(PlayerAdapt.HazardTypes.PIERCE), "label": "Tebasan", "icon": TRAIT_PIERCE_TEX},
	]


func _ensure_modal() -> void:
	if _modal_layer != null:
		return
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "SafehouseModalLayer"
	_modal_layer.layer = 30
	_modal_layer.visible = false
	add_child(_modal_layer)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(backdrop)

	var outer_panel := PanelContainer.new()
	outer_panel.custom_minimum_size = Vector2(780.0, 500.0)
	outer_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	outer_panel.offset_left = -390.0
	outer_panel.offset_top = -250.0
	outer_panel.offset_right = 390.0
	outer_panel.offset_bottom = 250.0
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.96, 0.96, 0.96, 1.0)
	frame_style.border_color = Color.BLACK
	frame_style.set_border_width_all(6)
	frame_style.set_content_margin_all(22)
	outer_panel.add_theme_stylebox_override("panel", frame_style)
	_modal_layer.add_child(outer_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	outer_panel.add_child(vbox)

	var title := Label.new()
	title.text = "MEJA KOMBINASI DEATH TRAIT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_MAIN)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color.BLACK)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Pilih 2 Death Trait yang sudah terbuka untuk ditempa jadi Hybrid Bullet:"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_override("font", FONT_MAIN)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.18, 0.18, 0.18, 1.0))
	vbox.add_child(subtitle)

	var traits_row := HBoxContainer.new()
	traits_row.alignment = BoxContainer.ALIGNMENT_CENTER
	traits_row.add_theme_constant_override("separation", 10)
	vbox.add_child(traits_row)

	for trait_def in _get_trait_defs():
		var t_id: int = int(trait_def["type"])
		var t_label: String = str(trait_def["label"])
		var t_icon: Texture2D = trait_def["icon"] as Texture2D

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132.0, 128.0)
		btn.toggle_mode = true
		btn.pressed.connect(_on_trait_button_pressed.bind(t_id))
		_style_mono_button(btn)
		traits_row.add_child(btn)

		var btn_vbox := VBoxContainer.new()
		btn_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(btn_vbox)

		var icon_rect := TextureRect.new()
		icon_rect.texture = t_icon
		icon_rect.custom_minimum_size = Vector2(64.0, 64.0)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_vbox.add_child(icon_rect)

		var lbl := Label.new()
		lbl.name = "StateLabel"
		lbl.text = t_label
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FONT_MAIN)
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color.BLACK)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn_vbox.add_child(lbl)

		_trait_buttons[t_id] = {"button": btn, "label": lbl, "base_name": t_label, "icon": icon_rect}

	var result_box := PanelContainer.new()
	var res_style := StyleBoxFlat.new()
	res_style.bg_color = Color(0.10, 0.10, 0.10, 1.0)
	res_style.border_color = Color.BLACK
	res_style.set_border_width_all(3)
	res_style.set_content_margin_all(12)
	result_box.add_theme_stylebox_override("panel", res_style)
	vbox.add_child(result_box)

	var res_hbox := HBoxContainer.new()
	res_hbox.add_theme_constant_override("separation", 14)
	result_box.add_child(res_hbox)

	_result_icon = TextureRect.new()
	_result_icon.custom_minimum_size = Vector2(76.0, 92.0)
	_result_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_result_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	res_hbox.add_child(_result_icon)

	var res_text_vbox := VBoxContainer.new()
	res_text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_text_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	res_hbox.add_child(res_text_vbox)

	_result_title = Label.new()
	_result_title.add_theme_font_override("font", FONT_MAIN)
	_result_title.add_theme_font_size_override("font_size", 24)
	_result_title.add_theme_color_override("font_color", Color.WHITE)
	res_text_vbox.add_child(_result_title)

	_result_desc = Label.new()
	_result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_desc.add_theme_font_override("font", FONT_MAIN)
	_result_desc.add_theme_font_size_override("font_size", 18)
	_result_desc.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 1.0))
	res_text_vbox.add_child(_result_desc)

	var actions_row := HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_row.add_theme_constant_override("separation", 12)
	vbox.add_child(actions_row)

	_combine_btn = Button.new()
	_combine_btn.text = "[ GABUNGKAN 2 TRAIT ]"
	_combine_btn.custom_minimum_size = Vector2(240.0, 48.0)
	_combine_btn.pressed.connect(_on_combine_pressed)
	_style_mono_button(_combine_btn)
	_combine_btn.add_theme_font_override("font", FONT_MAIN)
	_combine_btn.add_theme_font_size_override("font_size", 22)
	actions_row.add_child(_combine_btn)

	_test_unlock_btn = Button.new()
	_test_unlock_btn.text = "[ Mode Uji Safehouse: Buka Trait Level 1-2 ]"
	_test_unlock_btn.custom_minimum_size = Vector2(310.0, 48.0)
	_test_unlock_btn.pressed.connect(_on_test_unlock_pressed)
	_style_mono_button(_test_unlock_btn)
	_test_unlock_btn.add_theme_font_override("font", FONT_MAIN)
	_test_unlock_btn.add_theme_font_size_override("font_size", 18)
	actions_row.add_child(_test_unlock_btn)

	var close_btn := Button.new()
	close_btn.text = "[ Tutup (E / ESC) ]"
	close_btn.custom_minimum_size = Vector2(150.0, 48.0)
	close_btn.pressed.connect(_close_modal)
	_style_mono_button(close_btn)
	close_btn.add_theme_font_override("font", FONT_MAIN)
	close_btn.add_theme_font_size_override("font_size", 18)
	actions_row.add_child(close_btn)


func _style_mono_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color.WHITE
	normal.border_color = Color.BLACK
	normal.set_border_width_all(3)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.76, 0.76, 0.76, 1.0)
	pressed.border_color = Color.BLACK
	pressed.set_border_width_all(5)
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color(0.84, 0.84, 0.84, 0.65)
	disabled.border_color = Color(0.45, 0.45, 0.45, 0.7)
	disabled.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", pressed)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color.BLACK)
	btn.add_theme_color_override("font_hover_color", Color.BLACK)
	btn.add_theme_color_override("font_pressed_color", Color.BLACK)


func _is_trait_unlocked(hazard_int: int) -> bool:
	var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
	if pm and pm.has_method("is_adapt_to_hazard"):
		return bool(pm.is_adapt_to_hazard(hazard_int))
	return false


func _refresh_modal() -> void:
	var unlocked_count: int = 0
	for t_id in _trait_buttons.keys():
		var entry: Dictionary = _trait_buttons[t_id]
		var btn: Button = entry["button"] as Button
		var lbl: Label = entry["label"] as Label
		var icon_rect: TextureRect = entry["icon"] as TextureRect
		var base_name: String = str(entry["base_name"])
		var unlocked: bool = _is_trait_unlocked(int(t_id))
		if unlocked:
			unlocked_count += 1
		else:
			_selected_traits.erase(int(t_id))
		var is_sel: bool = int(t_id) in _selected_traits
		btn.disabled = not unlocked
		btn.set_pressed_no_signal(is_sel)
		icon_rect.modulate = Color.WHITE if unlocked else Color(0.45, 0.45, 0.45, 0.45)
		if not unlocked:
			lbl.text = "%s\n(Terkunci)" % base_name
		elif is_sel:
			lbl.text = "%s\n[DIPILIH]" % base_name
		else:
			lbl.text = "%s\n(Terbuka)" % base_name

	if _test_unlock_btn:
		_test_unlock_btn.visible = unlocked_count < 2
	if _combine_btn:
		_combine_btn.disabled = _selected_traits.size() != 2

	if _selected_traits.size() == 2:
		var preview_id: String = _resolve_mix_id(_selected_traits[0], _selected_traits[1])
		var preview: Dictionary = _get_mix_info_for_id(preview_id)
		_result_icon.texture = preview["icon"] as Texture2D
		_result_title.text = "Pratinjau: %s" % str(preview["name"])
		_result_desc.text = str(preview["desc"])
		if active_mix_id == preview_id:
			_result_title.text = "AKTIF: %s" % str(preview["name"])
	elif not active_mix_id.is_empty():
		var current_info: Dictionary = get_active_mix_info()
		_result_icon.texture = current_info["icon"] as Texture2D
		_result_title.text = "AKTIF: %s" % str(current_info["name"])
		_result_desc.text = str(current_info["desc"])
	else:
		_result_icon.texture = SAFEHOUSE_TEX
		if unlocked_count < 2:
			_result_title.text = "Belum Cukup Trait (%d/2 Terbuka)" % unlocked_count
			_result_desc.text = "Mati 2x ke serangan berbeda untuk membuka trait, atau tekan Mode Uji Safehouse."
		else:
			_result_title.text = "Pilih %d/2 Death Trait" % _selected_traits.size()
			_result_desc.text = "Peluru+Api = Meledak | Listrik+Api = Plasma | Asap+Listrik = Statis | Peluru+Tebasan = Boomerang."


func _on_trait_button_pressed(t_id: int) -> void:
	if t_id in _selected_traits:
		_selected_traits.erase(t_id)
	else:
		if _selected_traits.size() >= 2:
			_selected_traits.pop_front()
		_selected_traits.append(t_id)
	_play_ui_sfx(BTN_SFX)
	_refresh_modal()


func _on_combine_pressed() -> void:
	if _selected_traits.size() != 2:
		return
	active_mix_id = _resolve_mix_id(_selected_traits[0], _selected_traits[1])
	_play_ui_sfx(MIX_SFX)
	_refresh_modal()


func _on_test_unlock_pressed() -> void:
	var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
	if pm and pm.has_method("add_adaptation_status"):
		var starter_traits: Array[PlayerAdapt.HazardTypes] = [
			PlayerAdapt.HazardTypes.ARROW,
			PlayerAdapt.HazardTypes.FIRE,
			PlayerAdapt.HazardTypes.ELECTRIC,
			PlayerAdapt.HazardTypes.GAS,
		]
		for ht in starter_traits:
			if not pm.is_adapt_to_hazard(ht):
				pm.add_adaptation_status(ht)
				pm.add_adaptation_status(ht)
	_play_ui_sfx(BTN_SFX)
	_refresh_modal()


func _resolve_mix_id(a: int, b: int) -> String:
	var pair: Array[int] = [mini(a, b), maxi(a, b)]
	if pair == [int(PlayerAdapt.HazardTypes.ARROW), int(PlayerAdapt.HazardTypes.FIRE)]:
		return "explosive"
	if pair == [int(PlayerAdapt.HazardTypes.FIRE), int(PlayerAdapt.HazardTypes.ELECTRIC)]:
		return "plasma"
	if pair == [int(PlayerAdapt.HazardTypes.ELECTRIC), int(PlayerAdapt.HazardTypes.GAS)]:
		return "static_smoke"
	if pair == [int(PlayerAdapt.HazardTypes.ARROW), int(PlayerAdapt.HazardTypes.PIERCE)]:
		return "boomerang"
	return "plasma"


func _get_mix_info_for_id(mix_id: String) -> Dictionary:
	var saved_id: String = active_mix_id
	active_mix_id = mix_id
	var info: Dictionary = get_active_mix_info()
	active_mix_id = saved_id
	return info


func _play_ui_sfx(stream: AudioStream) -> void:
	if _sfx_player and stream:
		_sfx_player.stream = stream
		_sfx_player.play()
