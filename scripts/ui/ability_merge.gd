class_name AbilityMerge
extends CanvasLayer


const UI_FONT := preload("res://Assets/Fonts/FreckleFace-Regular.ttf")

const ICONS := {
	PlayerAdapt.HazardTypes.ARROW: preload("res://Assets/Sprites/Ability/Ability_KebalPeluru.png"),
	PlayerAdapt.HazardTypes.FIRE: preload("res://Assets/Sprites/Ability/Ability_KebalApi.png"),
	PlayerAdapt.HazardTypes.ELECTRIC: preload("res://Assets/Sprites/Ability/Ability_KebalLIstrik.png"),
	PlayerAdapt.HazardTypes.GAS: preload("res://Assets/Sprites/Ability/Ability_KebalAsap.png"),
	PlayerAdapt.HazardTypes.PIERCE: preload("res://Assets/Sprites/Ability/Ability_KebalTebasan.png"),
	PlayerAdapt.HazardTypes.COMBUSTION: preload("res://Assets/Sprites/Ability/AbilityMix_PeluruMeledak.png"),
	PlayerAdapt.HazardTypes.PLASMA: preload("res://Assets/Sprites/Ability/AbilityMix_TembakanPlasma.png"),
	PlayerAdapt.HazardTypes.CRESCENT: preload("res://Assets/Sprites/Ability/AbilityMix_PeluruBoomerang.png"),
	PlayerAdapt.HazardTypes.ION: preload("res://Assets/Sprites/Ability/AbilityMix_AsapStatis.png"),
	PlayerAdapt.HazardTypes.CREMATION: preload("res://Assets/Sprites/Ability/AbilityMix_DindingApi.png"),
}

const ABILITY_NAMES := {
	PlayerAdapt.HazardTypes.ARROW: "Kebal Peluru",
	PlayerAdapt.HazardTypes.FIRE: "Kebal Api",
	PlayerAdapt.HazardTypes.ELECTRIC: "Kebal Listrik",
	PlayerAdapt.HazardTypes.GAS: "Kebal Gas",
	PlayerAdapt.HazardTypes.PIERCE: "Kebal Tebasan",
	PlayerAdapt.HazardTypes.COMBUSTION: "Peluru Meledak",
	PlayerAdapt.HazardTypes.PLASMA: "Tembakan Plasma",
	PlayerAdapt.HazardTypes.CRESCENT: "Peluru Boomerang",
	PlayerAdapt.HazardTypes.ION: "Kabut Statis",
	PlayerAdapt.HazardTypes.CREMATION: "Dinding Api",
}

const MERGE_CATEGORIES := {
	PlayerAdapt.HazardTypes.COMBUSTION: "SERANGAN",
	PlayerAdapt.HazardTypes.PLASMA: "SERANGAN",
	PlayerAdapt.HazardTypes.CRESCENT: "SERANGAN",
	PlayerAdapt.HazardTypes.ION: "BERTAHAN",
	PlayerAdapt.HazardTypes.CREMATION: "BERTAHAN",
}

const DESCRIPTIONS := {
	PlayerAdapt.HazardTypes.COMBUSTION: "Peluru meledak area besar dan mendorong player.",
	PlayerAdapt.HazardTypes.PLASMA: "Sinar pendek menembus musuh, butuh charge lama.",
	PlayerAdapt.HazardTypes.CRESCENT: "Peluru menembus musuh lalu kembali ke player.",
	PlayerAdapt.HazardTypes.ION: "Awan menyengat musuh yang masuk ke dalamnya.",
	PlayerAdapt.HazardTypes.CREMATION: "Tembakan musuh yang lewat terbakar habis.",
}

# Effect slot owned by level_controller, consumed by the bullet/defence code.
const MIX_IDS := {
	PlayerAdapt.HazardTypes.COMBUSTION: "explosive",
	PlayerAdapt.HazardTypes.PLASMA: "plasma",
	PlayerAdapt.HazardTypes.CRESCENT: "boomerang",
	PlayerAdapt.HazardTypes.ION: "static_smoke",
	PlayerAdapt.HazardTypes.CREMATION: "cremation",
}

const PANEL_TEXT_COLOR := Color(0.18, 0.18, 0.18)
const PREVIEW_TEXT_COLOR := Color(0.85, 0.85, 0.85)
const PREVIEW_NAME_COLOR := Color(1, 1, 1)
const PREVIEW_SUBTLE_COLOR := Color(0.7, 0.7, 0.7)
const ERROR_COLOR := Color(0.75, 0.16, 0.16)
const DIM_ICON_MODULATE := Color(1, 1, 1, 0.35)

var _selected_result: int = -1
var _trimmed_icons: Dictionary = {}
var _preview_description: Label
var _is_animating := false
var _pause_owned := false
var _animation_ticks := 0

var _mono_normal: StyleBoxFlat
var _mono_highlight: StyleBoxFlat
var _mono_disabled: StyleBoxFlat
var _card_normal: StyleBoxFlat
var _card_highlight: StyleBoxFlat

@onready var _root: Control = $Root
@onready var _recipe_list: HBoxContainer = $Root/Panel/RecipeList
@onready var _result_box: Panel = $Root/Panel/ResultBox
@onready var _preview_icon: TextureRect = $Root/Panel/ResultBox/ResultRow/PreviewIconFrame/PreviewIcon
@onready var _preview_fallback: Label = $Root/Panel/ResultBox/ResultRow/PreviewIconFrame/PreviewFallback
@onready var _preview_icon_frame: Control = $Root/Panel/ResultBox/ResultRow/PreviewIconFrame
@onready var _preview_text: VBoxContainer = $Root/Panel/ResultBox/ResultRow/PreviewText
@onready var _preview_name: Label = $Root/Panel/ResultBox/ResultRow/PreviewText/PreviewName
@onready var _preview_category: Label = $Root/Panel/ResultBox/ResultRow/PreviewText/PreviewCategory
@onready var _preview_ingredients: Label = $Root/Panel/ResultBox/ResultRow/PreviewText/PreviewIngredients
@onready var _status_label: Label = $Root/Panel/StatusLabel
@onready var _merge_button: Button = $Root/Panel/MergeButton
@onready var _close_button: Button = $Root/Panel/CloseButton
@onready var _fx_layer: Control = $Root/Panel/FxLayer
@onready var _fx_a: TextureRect = $Root/Panel/FxLayer/FxIngredientA
@onready var _fx_b: TextureRect = $Root/Panel/FxLayer/FxIngredientB
@onready var _fx_result_name: Label = $Root/Panel/FxLayer/FxResultName
@onready var _fx_result_frame: Control = $Root/Panel/FxLayer/FxResultFrame
@onready var _fx_result: TextureRect = $Root/Panel/FxLayer/FxResultFrame/FxResult
@onready var _fx_result_fallback: Label = $Root/Panel/FxLayer/FxResultFrame/FxResultFallback
@onready var _fx_flash: ColorRect = $Root/Panel/FxLayer/FxFlash
@onready var _mix_sfx: AudioStreamPlayer = $MixSfx
@onready var _unlock_sfx: AudioStreamPlayer = $UnlockSfx
@onready var _click_sfx: AudioStreamPlayer = $ClickSfx


func _ready() -> void:
	_mono_normal = _make_mono_style(Color.WHITE, Color.BLACK, 3)
	_mono_highlight = _make_mono_style(Color(0.76, 0.76, 0.76, 1.0), Color.BLACK, 5)
	_mono_disabled = _make_mono_style(Color.WHITE, Color.BLACK, 2)
	_card_normal = _make_mono_style(Color(0.05, 0.05, 0.05, 1.0), Color.BLACK, 4, 12)
	_card_highlight = _make_mono_style(Color(0.76, 0.76, 0.76, 1.0), Color.BLACK, 4, 12)
	_apply_mono_button(_merge_button)
	_apply_mono_button(_close_button)
	_root.hide()
	_set_merge_enabled(false)
	_merge_button.pressed.connect(_on_merge_pressed)
	_close_button.pressed.connect(close)
	_fx_a.pivot_offset = Vector2(48, 64)
	_fx_b.pivot_offset = Vector2(48, 64)
	_fx_result_frame.pivot_offset = Vector2(80, 106.5)
	_preview_description = Label.new()
	_preview_description.add_theme_font_override("font", UI_FONT)
	_preview_description.add_theme_font_size_override("font_size", 14)
	_preview_description.add_theme_color_override("font_color", PREVIEW_TEXT_COLOR)
	_preview_description.autowrap_mode = TextServer.AUTOWRAP_WORD
	_preview_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_text.add_child(_preview_description)
	_preview_text.resized.connect(_fit_preview_icon_to_text)
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()


func _input(event: InputEvent) -> void:
	if not _root.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# Safety net: a paused tree must never outlive a hidden panel.
	if _pause_owned and not _root.visible:
		_release_pause()
	if _is_animating and _animation_ticks > 0 and Time.get_ticks_msec() - _animation_ticks > 6000:
		_is_animating = false
		_animation_ticks = 0


func open() -> void:
	if _root.visible:
		return
	visible = true
	_apply_layout()
	_root.show()
	_refresh()
	_pause_game()


func close() -> void:
	if not _root.visible:
		return
	_is_animating = false
	_animation_ticks = 0
	_root.visible = false
	_release_pause()


func _apply_layout() -> void:
	if _root == null:
		return
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _pause_game() -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	_pause_owned = true


func _release_pause() -> void:
	if not _pause_owned:
		return
	_pause_owned = false
	get_tree().paused = false


func _refresh() -> void:
	_show_recipe_view()
	for child in _recipe_list.get_children():
		_recipe_list.remove_child(child)
		child.queue_free()
	_selected_result = -1
	_set_merge_enabled(false)
	_reset_preview()

	var all_owned := true
	for result in PlayerAdapt.MERGE_RECIPE_ORDER:
		all_owned = all_owned and PlayerAdaptManager.is_adapt_to_hazard(result)
		_recipe_list.add_child(_build_recipe_row(result))

	if all_owned:
		_set_status("Semua kombinasi sudah dimiliki.", PANEL_TEXT_COLOR)
	else:
		_set_status("", PANEL_TEXT_COLOR)


func _show_recipe_view() -> void:
	_fx_layer.hide()
	_recipe_list.show()
	_result_box.show()
	_status_label.show()
	_merge_button.show()
	_close_button.show()
	_place_close_button(false)


func _place_close_button(centered: bool) -> void:
	_close_button.offset_left = 315.0 if centered else 441.0
	_close_button.offset_right = 465.0 if centered else 591.0


func _make_mono_style(background: Color, border_color: Color, border_width: int, radius: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _apply_card_style(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _card_normal)
	button.add_theme_stylebox_override("hover", _card_highlight)
	button.add_theme_stylebox_override("pressed", _card_highlight)
	button.add_theme_stylebox_override("disabled", _card_normal)


func _apply_mono_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _mono_normal)
	button.add_theme_stylebox_override("hover", _mono_highlight)
	button.add_theme_stylebox_override("pressed", _mono_highlight)
	button.add_theme_stylebox_override("disabled", _mono_disabled)
	button.add_theme_color_override("font_color", Color.BLACK)
	button.add_theme_color_override("font_hover_color", Color.BLACK)
	button.add_theme_color_override("font_pressed_color", Color.BLACK)
	button.add_theme_color_override("font_disabled_color", Color.BLACK)


func _build_recipe_row(result: int) -> Button:
	var row := Button.new()
	row.custom_minimum_size = Vector2(144, 144)
	row.toggle_mode = true
	row.focus_mode = Control.FOCUS_NONE
	_apply_card_style(row)

	var pair: Array = PlayerAdapt.MERGE_RECIPES[result]
	var icon_a := _make_icon_control(pair[0], Vector2(96, 96))
	icon_a.position = Vector2(4, 4)
	icon_a.size = Vector2(96, 96)
	row.add_child(icon_a)
	var icon_b := _make_icon_control(pair[1], Vector2(96, 96))
	icon_b.position = Vector2(44, 44)
	icon_b.size = Vector2(96, 96)
	icon_b.z_index = 1
	row.add_child(icon_b)

	row.pressed.connect(_on_recipe_pressed.bind(result, row))
	return row


func _make_icon_control(type: int, icon_size: Vector2) -> Control:
	var texture := _icon_for(type)
	var control: Control
	if texture:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.custom_minimum_size = icon_size
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control = rect
	else:
		var frame := Control.new()
		frame.custom_minimum_size = icon_size
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var background := ColorRect.new()
		background.color = Color(0.16, 0.16, 0.16, 1)
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(background)
		var fallback := Label.new()
		fallback.text = _fallback_text(type)
		fallback.add_theme_font_override("font", UI_FONT)
		fallback.add_theme_font_size_override("font_size", int(icon_size.y * 0.4))
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(fallback)
		control = frame
	control.modulate = Color(1, 1, 1, 1) if PlayerAdaptManager.is_adapt_to_hazard(type) else DIM_ICON_MODULATE
	return control


func _on_recipe_pressed(result: int, row: Button) -> void:
	_selected_result = result
	for child in _recipe_list.get_children():
		var button := child as Button
		if button == null:
			continue
		button.button_pressed = button == row
	_set_merge_enabled(PlayerAdaptManager.can_merge(result))
	_update_preview()
	_click_sfx.play()


func _reset_preview() -> void:
	_preview_icon.texture = null
	_preview_icon.hide()
	_preview_fallback.hide()
	_preview_icon_frame.hide()
	_preview_name.text = "PILIH KOMBINASI"
	_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_name.add_theme_color_override("font_color", PREVIEW_SUBTLE_COLOR)
	_preview_category.text = ""
	_preview_ingredients.text = ""
	_preview_description.text = ""


func _update_preview() -> void:
	if _selected_result < 0:
		_reset_preview()
		return
	var result := _selected_result
	var texture := _trimmed_icon(_icon_for(result))
	_preview_icon_frame.show()
	_preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_preview_icon.texture = texture
	_preview_icon.visible = texture != null
	_preview_fallback.visible = texture == null
	_preview_fallback.text = _fallback_text(result)
	_preview_name.text = _ability_name(result)
	_preview_name.add_theme_color_override("font_color", PREVIEW_NAME_COLOR)
	_preview_category.text = _category(result)
	var pair: Array = PlayerAdapt.MERGE_RECIPES[result]
	if PlayerAdaptManager.is_adapt_to_hazard(result):
		_preview_ingredients.text = "Sudah dimiliki"
	else:
		_preview_ingredients.text = "Butuh: %s + %s" % [_ability_name(pair[0]), _ability_name(pair[1])]
	_preview_description.text = _description(result)
	call_deferred("_fit_preview_icon_to_text")


func _set_merge_enabled(enabled: bool) -> void:
	_merge_button.disabled = not enabled
	_merge_button.modulate = Color(1, 1, 1, 1) if enabled else Color(1, 1, 1, 0.45)


func _trimmed_icon(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	if _trimmed_icons.has(texture):
		return _trimmed_icons[texture]
	var image := texture.get_image()
	var result: Texture2D = texture
	if image != null:
		var used := image.get_used_rect()
		if used.size.x > 0 and used.size.y > 0 and used.size != image.get_size():
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(used)
			result = atlas
	_trimmed_icons[texture] = result
	return result


func _fit_preview_icon_to_text() -> void:
	if not _preview_icon_frame.visible:
		return
	var top := INF
	var bottom := -INF
	for child in _preview_text.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		var rect := control.get_global_rect()
		if rect.size.y <= 0.0:
			continue
		top = minf(top, rect.position.y)
		bottom = maxf(bottom, rect.end.y)
	if bottom <= top:
		return
	var height := bottom - top
	_preview_icon_frame.custom_minimum_size = Vector2(roundf(height * 0.75), height)


func _on_merge_pressed() -> void:
	if _is_animating or _selected_result < 0:
		return
	var result := _selected_result
	if not PlayerAdaptManager.merge_ability(result):
		_refresh()
		_set_status("Kombinasi tidak valid.", ERROR_COLOR)
		return
	if MIX_IDS.has(result):
		SafehouseStation.active_mix_id = MIX_IDS[result]
	_is_animating = true
	_animation_ticks = Time.get_ticks_msec()
	await _play_merge_animation(result)
	_is_animating = false
	_animation_ticks = 0


func _play_merge_animation(result: int) -> void:
	_recipe_list.hide()
	_result_box.hide()
	_status_label.hide()
	_merge_button.hide()
	_close_button.hide()
	_fx_layer.show()

	var pair: Array = PlayerAdapt.MERGE_RECIPES[result]
	_setup_fx_icon(_fx_a, pair[0])
	_setup_fx_icon(_fx_b, pair[1])
	_fx_a.position = Vector2(150, 186)
	_fx_b.position = Vector2(534, 186)
	_fx_a.scale = Vector2.ONE
	_fx_b.scale = Vector2.ONE
	_fx_a.modulate = Color(1, 1, 1, 1)
	_fx_b.modulate = Color(1, 1, 1, 1)

	var result_texture := _icon_for(result)
	_fx_result.texture = result_texture
	_fx_result.visible = result_texture != null
	_fx_result_fallback.visible = result_texture == null
	_fx_result_fallback.text = _fallback_text(result)
	_fx_result_frame.position = Vector2(310, 120)
	_fx_result_frame.scale = Vector2(0.2, 0.2)
	_fx_result_frame.modulate = Color(1, 1, 1, 0)
	_fx_result_name.text = _ability_name(result)
	_fx_result_name.modulate = Color(1, 1, 1, 0)
	_fx_flash.color = Color(1, 1, 1, 0)

	_mix_sfx.play()

	var converge := create_tween()
	converge.set_parallel(true)
	converge.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	converge.tween_property(_fx_a, "position", Vector2(322, 186), 0.3)
	converge.tween_property(_fx_b, "position", Vector2(362, 186), 0.3)
	converge.tween_property(_fx_a, "scale", Vector2(0.5, 0.5), 0.3)
	converge.tween_property(_fx_b, "scale", Vector2(0.5, 0.5), 0.3)
	converge.tween_property(_fx_a, "modulate:a", 0.0, 0.3)
	converge.tween_property(_fx_b, "modulate:a", 0.0, 0.3)
	await converge.finished

	var flash := create_tween()
	flash.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flash.tween_property(_fx_flash, "color:a", 0.85, 0.08)
	flash.tween_property(_fx_flash, "color:a", 0.0, 0.18)

	_unlock_sfx.play()

	var reveal := create_tween()
	reveal.set_parallel(true)
	reveal.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	reveal.tween_property(_fx_result_frame, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal.tween_property(_fx_result_frame, "modulate", Color(1, 1, 1, 1), 0.3)
	reveal.tween_property(_fx_result_name, "modulate", Color(1, 1, 1, 1), 0.3)
	await reveal.finished

	await get_tree().create_timer(0.55).timeout
	_close_button.show()
	_place_close_button(true)


func _setup_fx_icon(rect: TextureRect, type: int) -> void:
	rect.texture = _icon_for(type)
	rect.size = Vector2(96, 128)
	rect.pivot_offset = Vector2(48, 64)


func _set_status(text: String, color: Color) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", color)


func _icon_for(type: int) -> Texture2D:
	return ICONS.get(type)


func _ability_name(type: int) -> String:
	return ABILITY_NAMES.get(type, "?")


func _category(type: int) -> String:
	return MERGE_CATEGORIES.get(type, "")


func _fallback_text(type: int) -> String:
	return "DA" if type == PlayerAdapt.HazardTypes.CREMATION else "?"


func _description(type: int) -> String:
	return DESCRIPTIONS.get(type, "")
