class_name PlaceholderHazard
extends Area2D


static var _smoke_overlap_count: int = 0

const FIRE_TEX_1: Texture2D = preload("res://Assets/Sprites/Effects/Fire1.png")
const FIRE_TEX_2: Texture2D = preload("res://Assets/Sprites/Effects/Fire2.png")
const FIRE_TEX_3: Texture2D = preload("res://Assets/Sprites/Effects/Fire3.png")
const ZAP_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/lightning-zap-1.wav")
const SMOKE_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/SmokeSound.wav")

@export var hazard_type: PlayerAdapt.HazardTypes = PlayerAdapt.HazardTypes.ELECTRIC
@export var hazard_label: String = ""
@export var visual_color: Color = Color(0.85, 0.85, 0.85, 0.45)
@export var active_damage: bool = true
@export var damage_tick_interval: float = 0.45
@export var show_label: bool = false

@onready var _visual: ColorRect = get_node_or_null("Visual")
@onready var _hazard_label_node: Label = get_node_or_null("HazardLabel")

var _player_inside: Node2D = null
var _damage_timer: float = 0.0
var _anim_time: float = 0.0
var _fire_sprite: Sprite2D = null
var _fire_sprite_sub: Sprite2D = null
var _sfx_player: AudioStreamPlayer2D = null


static func reset_smoke_tracking() -> void:
	_smoke_overlap_count = 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_setup_fx_nodes()
	if _visual:
		_visual.visible = false
	_refresh_label(_is_adapted())
	queue_redraw()


func _setup_fx_nodes() -> void:
	if hazard_type == PlayerAdapt.HazardTypes.FIRE:
		_fire_sprite_sub = Sprite2D.new()
		_fire_sprite_sub.name = "FireSpriteBack"
		_fire_sprite_sub.texture = FIRE_TEX_2
		_fire_sprite_sub.position = Vector2(22.0, -6.0)
		_fire_sprite_sub.scale = Vector2(0.16, 0.16)
		_fire_sprite_sub.flip_h = true
		add_child(_fire_sprite_sub)

		_fire_sprite = Sprite2D.new()
		_fire_sprite.name = "FireSprite"
		_fire_sprite.texture = FIRE_TEX_1
		_fire_sprite.position = Vector2(-8.0, -14.0)
		_fire_sprite.scale = Vector2(0.22, 0.22)
		add_child(_fire_sprite)
	elif hazard_type == PlayerAdapt.HazardTypes.ELECTRIC:
		_sfx_player = AudioStreamPlayer2D.new()
		_sfx_player.name = "HazardSfx"
		_sfx_player.stream = ZAP_SFX
		_sfx_player.volume_db = -10.0
		add_child(_sfx_player)
	elif hazard_type == PlayerAdapt.HazardTypes.GAS:
		_sfx_player = AudioStreamPlayer2D.new()
		_sfx_player.name = "HazardSfx"
		_sfx_player.stream = SMOKE_SFX
		_sfx_player.volume_db = -12.0
		add_child(_sfx_player)


func _process(delta: float) -> void:
	_anim_time += delta
	var adapted: bool = _is_adapted()
	_update_visual(adapted)
	_refresh_label(adapted)
	queue_redraw()
	if _player_inside == null or not active_damage or adapted:
		return
	if not is_instance_valid(_player_inside):
		_player_inside = null
		return
	_damage_timer -= delta
	if _damage_timer <= 0.0:
		_damage_timer = damage_tick_interval
		_deal_hazard_damage(_player_inside)


func _draw() -> void:
	var adapted: bool = _is_adapted()
	var alpha_scale: float = 0.34 if adapted else 1.0
	if hazard_type == PlayerAdapt.HazardTypes.FIRE:
		_draw_fire_base_fx(alpha_scale)
	elif hazard_type == PlayerAdapt.HazardTypes.ELECTRIC:
		_draw_electric_fx(alpha_scale)
	elif hazard_type == PlayerAdapt.HazardTypes.GAS:
		_draw_gas_fx(alpha_scale)


func _draw_fire_base_fx(alpha_scale: float) -> void:
	var ink_col := Color(0.06, 0.06, 0.06, 0.90 * alpha_scale)
	var ash_col := Color(0.88, 0.88, 0.88, 0.85 * alpha_scale)
	draw_rect(Rect2(-62.0, 52.0, 124.0, 12.0), ink_col, true)
	for gx in range(-48, 56, 24):
		draw_rect(Rect2(float(gx), 55.0, 12.0, 5.0), ash_col, true)
	var seed_x: float = global_position.x * 0.031
	for i in range(3):
		var cyc: float = fposmod(_anim_time * 0.85 + float(i) * 0.33 + seed_x, 1.0)
		var ex: float = (-36.0 + float(i) * 36.0) + sin(_anim_time * 4.2 + float(i) * 2.1) * 10.0
		var ey: float = lerpf(36.0, -68.0, cyc)
		var r: float = lerpf(4.5, 1.5, cyc)
		draw_circle(Vector2(ex, ey), r + 1.5, ink_col)
		draw_circle(Vector2(ex, ey), r, Color(1.0, 1.0, 1.0, (1.0 - cyc) * alpha_scale))


func _draw_electric_fx(alpha_scale: float) -> void:
	var black_col: Color = Color(0.05, 0.05, 0.05, 0.94 * alpha_scale)
	var white_col: Color = Color(1.0, 1.0, 1.0, 0.96 * alpha_scale)
	draw_rect(Rect2(-62.0, 48.0, 124.0, 16.0), black_col, true)
	for sx in range(-52, 56, 22):
		var p0 := Vector2(float(sx), 62.0)
		var p1 := Vector2(float(sx) + 10.0, 50.0)
		draw_line(p0, p1, white_col, 4.0)
	draw_rect(Rect2(-62.0, 48.0, 124.0, 16.0), black_col, false, 3.0)

	var phase: float = global_position.x * 0.037 + floorf(_anim_time * 16.0) * 1.73
	for arc_idx in range(2):
		var pts: PackedVector2Array = PackedVector2Array()
		var base_y: float = -16.0 + float(arc_idx) * 28.0
		for seg in range(7):
			var t: float = float(seg) / 6.0
			var px: float = lerpf(-56.0, 56.0, t)
			var jitter: float = sin(phase + float(seg) * 2.4 + float(arc_idx) * 1.9) * 18.0
			if seg == 0 or seg == 6:
				jitter = 0.0
			pts.append(Vector2(px, base_y + jitter))
		draw_polyline(pts, black_col, 7.0, true)
		draw_polyline(pts, white_col, 3.0, true)


func _draw_gas_fx(alpha_scale: float) -> void:
	var fill_col: Color = Color(0.90, 0.90, 0.90, 0.52 * alpha_scale)
	var ink_col: Color = Color(0.08, 0.08, 0.08, 0.82 * alpha_scale)
	draw_rect(Rect2(-58.0, 50.0, 116.0, 14.0), ink_col, true)
	for vx in range(-44, 48, 18):
		draw_line(Vector2(float(vx), 54.0), Vector2(float(vx) + 10.0, 54.0), Color(1.0, 1.0, 1.0, 0.85 * alpha_scale), 3.0)
		draw_line(Vector2(float(vx), 59.0), Vector2(float(vx) + 10.0, 59.0), Color(1.0, 1.0, 1.0, 0.85 * alpha_scale), 2.0)

	var base_phase: float = global_position.x * 0.019
	for i in range(4):
		var cyc: float = fposmod(_anim_time * 0.48 + float(i) * 0.25 + base_phase, 1.0)
		var cx: float = (-38.0 + float(i) * 25.0) + sin((_anim_time + float(i)) * 2.1) * 9.0
		var cy: float = lerpf(40.0, -48.0, cyc)
		var rad: float = lerpf(15.0, 30.0, sin(cyc * PI)) + 8.0
		var fade: float = sin(cyc * PI)
		var center: Vector2 = Vector2(cx, cy)
		draw_circle(center, rad, Color(fill_col.r, fill_col.g, fill_col.b, fill_col.a * fade))
		draw_arc(center, rad, 0.0, TAU, 20, Color(ink_col.r, ink_col.g, ink_col.b, ink_col.a * fade), 3.5, true)


func _deal_hazard_damage(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(hazard_type)
		if hazard_type == PlayerAdapt.HazardTypes.ELECTRIC and _sfx_player:
			_sfx_player.pitch_scale = randf_range(0.92, 1.12)
			_sfx_player.play()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = body
	if hazard_type == PlayerAdapt.HazardTypes.GAS:
		_smoke_overlap_count += 1
		if "is_in_smoke" in body:
			body.set("is_in_smoke", true)
		if _sfx_player and not _sfx_player.playing:
			_sfx_player.play()
	if active_damage and not _is_adapted():
		_deal_hazard_damage(body)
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
	var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
	if pm and pm.has_method("is_adapt_to_hazard"):
		return bool(pm.is_adapt_to_hazard(hazard_type))
	return false


func _update_visual(adapted: bool) -> void:
	var frames: Array[Texture2D] = [FIRE_TEX_1, FIRE_TEX_2, FIRE_TEX_3]
	if _fire_sprite:
		var idx: int = int(floor((_anim_time + absf(global_position.x) * 0.025) * 8.5)) % 3
		_fire_sprite.texture = frames[idx]
		var flicker: float = 0.94 + 0.08 * sin(_anim_time * 12.0 + global_position.x * 0.03)
		_fire_sprite.scale = Vector2(0.21 * flicker, 0.21 * (2.0 - flicker))
		_fire_sprite.modulate = Color(1.0, 1.0, 1.0, 0.35 if adapted else 1.0)
	if _fire_sprite_sub:
		var idx2: int = int(floor((_anim_time + 0.4 + absf(global_position.x) * 0.019) * 7.5)) % 3
		_fire_sprite_sub.texture = frames[idx2]
		var flk2: float = 0.94 + 0.07 * cos(_anim_time * 10.5 + global_position.x * 0.02)
		_fire_sprite_sub.scale = Vector2(0.15 * flk2, 0.15 * (2.0 - flk2))
		_fire_sprite_sub.modulate = Color(0.92, 0.92, 0.92, 0.28 if adapted else 0.88)


func _refresh_label(adapted: bool) -> void:
	if _hazard_label_node:
		_hazard_label_node.visible = show_label and not hazard_label.is_empty()
		if _hazard_label_node.visible:
			_hazard_label_node.text = "%s (KEBAL)" % hazard_label if adapted else hazard_label
