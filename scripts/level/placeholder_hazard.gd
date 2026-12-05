class_name PlaceholderHazard
extends Area2D


static var _smoke_overlap_count: int = 0

@export var hazard_type: PlayerAdapt.HazardTypes = PlayerAdapt.HazardTypes.ELECTRIC
@export var hazard_label: String = "LISTRIK"
@export var visual_color: Color = Color(0.85, 0.85, 0.85, 0.45)
@export var active_damage: bool = true
@export var damage_tick_interval: float = 0.45

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _hazard_label_node: Label = get_node_or_null("HazardLabel")

var _player_inside: Node2D = null
var _damage_timer: float = 0.0
var _anim_time: float = 0.0


static func reset_smoke_tracking() -> void:
	_smoke_overlap_count = 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if _visual:
		_visual.color = visual_color
	_refresh_label(_is_adapted())


func _process(delta: float) -> void:
	_anim_time += delta
	var adapted := _is_adapted()
	_update_visual(adapted)
	_refresh_label(adapted)
	if _player_inside == null or not active_damage or adapted:
		return
	if not is_instance_valid(_player_inside):
		_player_inside = null
		return
	_damage_timer -= delta
	if _damage_timer <= 0.0:
		_damage_timer = damage_tick_interval
		if _player_inside.has_method("take_damage"):
			_player_inside.take_damage(hazard_type)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = body
	if hazard_type == PlayerAdapt.HazardTypes.GAS:
		_smoke_overlap_count += 1
		if "is_in_smoke" in body:
			body.set("is_in_smoke", true)
	if active_damage and not _is_adapted():
		if body.has_method("take_damage"):
			body.take_damage(hazard_type)
		_damage_timer = damage_tick_interval


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if body == _player_inside:
		_player_inside = null
	if hazard_type == PlayerAdapt.HazardTypes.GAS:
		_smoke_overlap_count = maxi(0, _smoke_overlap_count - 1)
		if _smoke_overlap_count == 0 and "is_in_smoke" in body:
			body.set("is_in_smoke", false)


func _is_adapted() -> bool:
	var pm := get_node_or_null("/root/PlayerAdaptManager")
	if pm and pm.has_method("is_adapt_to_hazard"):
		return pm.is_adapt_to_hazard(hazard_type)
	return false


func _update_visual(adapted: bool) -> void:
	if not _visual:
		return
	var speed := 18.0 if hazard_type == PlayerAdapt.HazardTypes.ELECTRIC else 3.0
	var pulse := 0.5 + 0.5 * sin(_anim_time * speed)
	var col := visual_color
	var alpha_mult := 0.4 if adapted else (0.75 + 0.25 * pulse)
	col.a = clampf(visual_color.a * alpha_mult, 0.08, 1.0)
	_visual.color = col


func _refresh_label(adapted: bool) -> void:
	if _hazard_label_node:
		_hazard_label_node.text = "%s\n(KEBAL)" % hazard_label if adapted else hazard_label
