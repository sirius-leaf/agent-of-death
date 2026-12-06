class_name SafehouseStation
extends Area2D


signal combine_requested

const SAFEHOUSE_TEX: Texture2D = preload("res://Assets/Sprites/UI/Safehouse.png")
const INTERACT_TEX: Texture2D = preload("res://Assets/Sprites/UI/InteractIcon.png")

const MIX_EXPLOSIVE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_PeluruMeledak.png")
const MIX_PLASMA_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_TembakanPlasma.png")
const MIX_STATIC_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_AsapStatis.png")
const MIX_BOOMERANG_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_PeluruBoomerang.png")
const MIX_CREMATION_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_DindingApi.png")

# Combat effect slot read by level_controller; the merge overlay writes it.
static var active_mix_id: String = ""

@export var prompt_text: String = "[E] Meja Kombinasi Death Trait"

@onready var _prompt_label: Label = get_node_or_null("PromptLabel")
@onready var _emblem_sprite: Sprite2D = get_node_or_null("EmblemSprite")
@onready var _interact_icon: Sprite2D = get_node_or_null("InteractIcon")

var _player_in_range: bool = false
var _icon_base_y: float = -250.0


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
		"cremation":
			return {
				"id": "cremation",
				"name": "Dinding Api",
				"desc": "Tembakan musuh yang mendekat terbakar habis!",
				"icon": MIX_CREMATION_TEX,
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


func _process(_delta: float) -> void:
	if _interact_icon == null:
		return
	_interact_icon.visible = _player_in_range
	if _interact_icon.visible:
		_interact_icon.position.y = _icon_base_y + sin(Time.get_ticks_msec() * 0.008) * 6.0


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return
	if _is_interact_pressed(event):
		combine_requested.emit()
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
