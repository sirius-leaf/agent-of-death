extends Node2D


const CheckpointScript = preload("res://scripts/level/checkpoint.gd")
const HazardScript = preload("res://scripts/level/placeholder_hazard.gd")
const SafehouseScript = preload("res://scripts/level/safehouse_station.gd")
const EnemyVisualSkinScript = preload("res://scripts/level/enemy_visual_skin.gd")

const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")
const AMMO_TEX: Texture2D = preload("res://Assets/Sprites/UI/BulletAmmo.png")
const FONT_MAIN: FontFile = preload("res://Assets/Fonts/FreckleFace-Regular.ttf")
const UNLOCK_SFX: AudioStream = preload("res://Assets/Sounds/UI/AbilityUnlocked.wav")
const BOOM_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/Molotov.wav")
const ZAP_CHAIN_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/lightning-zap-2.wav")
const FIRE_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Fire2.png")
const LASER_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/LaserBeam.wav")
const RESPAWN_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Player/PlayerRespawn.wav")
const MIX_DINDING_API_TEX: Texture2D = preload("res://Assets/Sprites/Ability/AbilityMix_DindingApi.png")

const TRAIT_BULLET_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalPeluru.png")
const TRAIT_FIRE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalApi.png")
const TRAIT_ELECTRIC_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalLIstrik.png")
const TRAIT_GAS_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalAsap.png")
const TRAIT_PIERCE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalTebasan.png")

static var _last_titled_scene: String = ""
static var _announced_traits: Dictionary = {}

@export var background_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var enable_parallax: bool = true
@export var background_texture: Texture2D
@export var background_tint: Color = Color(0.54, 0.57, 0.62, 0.14)
@export var background_scale: float = 2.1
@export var background_offset_y: float = -64.0
@export var background_parallax: Vector2 = Vector2(0.04, 0.0)
@export var background_ignore_camera_zoom: bool = true
@export_range(0.0, 1.0, 0.05) var background_mist_strength: float = 0.78
@export var background_sky_haze: bool = true
@export var level_title: String = ""
@export var dress_platforms: bool = true
@export var show_adaptation_hud: bool = true
@export var auto_skin_placeholder_enemies: bool = true
@export var show_ammo_hud: bool = true

var _hud_layer: CanvasLayer = null
var _ammo_row: HBoxContainer = null
var _ammo_icons: Array[TextureRect] = []
var _reload_label: Label = null
var _shoot_module_ref: Node = null
var _trait_strip: HBoxContainer = null
var _toast_panel: PanelContainer = null
var _toast_icon: TextureRect = null
var _toast_label: Label = null
var _toast_tween: Tween = null
var _title_label: Label = null
var _hud_sfx: AudioStreamPlayer = null
var _fade_rect: ColorRect = null
var _impact_rect: ColorRect = null
var _last_mix_id_shown: String = "__init__"
var _static_aura_tick := 0.0
var _camera_shake: float = 0.0
var _last_player_hp: int = -1
var _death_fx_played: bool = false


class PlatformTrimDrawer extends Node2D:
	var rects: Array[Rect2] = []

	func _draw() -> void:
		for r in rects:
			if r.size.x >= 200.0:
				var top_y: float = r.position.y + 3.0
				draw_line(Vector2(r.position.x + 4.0, top_y), Vector2(r.end.x - 4.0, top_y), Color(0.08, 0.08, 0.08, 0.78), 3.5)
				draw_line(Vector2(r.position.x + 8.0, top_y + 6.0), Vector2(r.end.x - 8.0, top_y + 6.0), Color(0.10, 0.10, 0.10, 0.36), 2.0)
				draw_line(Vector2(r.position.x + 4.0, r.position.y + 2.0), Vector2(r.position.x + 4.0, minf(r.end.y - 4.0, r.position.y + 20.0)), Color(0.08, 0.08, 0.08, 0.68), 3.0)
				draw_line(Vector2(r.end.x - 4.0, r.position.y + 2.0), Vector2(r.end.x - 4.0, minf(r.end.y - 4.0, r.position.y + 20.0)), Color(0.08, 0.08, 0.08, 0.68), 3.0)
				draw_line(Vector2(r.position.x + 4.0, r.end.y - 3.0), Vector2(r.end.x - 4.0, r.end.y - 3.0), Color(0.06, 0.06, 0.06, 0.45), 2.0)
			elif r.size.y >= 240.0:
				draw_line(Vector2(r.position.x + 4.0, r.position.y + 8.0), Vector2(r.position.x + 4.0, r.end.y - 8.0), Color(0.08, 0.08, 0.08, 0.65), 3.0)
				draw_line(Vector2(r.end.x - 4.0, r.position.y + 8.0), Vector2(r.end.x - 4.0, r.end.y - 8.0), Color(0.08, 0.08, 0.08, 0.65), 3.0)


func _ready() -> void:
	HazardScript.reset_smoke_tracking()
	_register_environment_cover()
	if dress_platforms:
		_build_platform_trim()
	if auto_skin_placeholder_enemies:
		_skin_placeholder_enemies()
	_setup_background()
	_restore_checkpoint()
	if show_adaptation_hud or show_ammo_hud:
		_setup_adaptation_hud()
		if show_adaptation_hud:
			_poll_adaptations(false)
			_show_level_intro_if_needed()
		if show_ammo_hud:
			_poll_ammo_hud()
	child_entered_tree.connect(_on_level_child_entered)


func _process(delta: float) -> void:
	if show_adaptation_hud and _hud_layer != null:
		_poll_adaptations(true)
	_burn_enemy_shots()
	_tick_static_aura(delta)
	_poll_player_juice(delta)

	if show_ammo_hud and _hud_layer != null:
		_poll_ammo_hud()


func _skin_placeholder_enemies() -> void:
	var enemies_node: Node = get_node_or_null("Enemies")
	if enemies_node == null:
		return
	for enemy in enemies_node.get_children():
		if not (enemy is Node2D):
			continue
		if enemy.has_method("activate_boss") or enemy.scene_file_path.ends_with("boss_the_director.tscn"):
			continue
		if enemy.find_child("*AnimatedSprite*", true, false) != null:
			continue
		var sprite_node: Sprite2D = enemy.get_node_or_null("Sprite2D") as Sprite2D
		if sprite_node != null and sprite_node.texture != null and not sprite_node.texture.resource_path.ends_with("icon.svg"):
			continue
		var skin := EnemyVisualSkinScript.new()
		skin.name = "EnemyVisualSkin"
		enemy.add_child(skin)


func _register_environment_cover() -> void:
	var env: Node = get_node_or_null("Environment")
	if env == null:
		return
	for child in env.get_children():
		if child is StaticBody2D:
			child.add_to_group("cover")


func _build_platform_trim() -> void:
	var env: Node = get_node_or_null("Environment")
	if env == null:
		return
	var drawer := PlatformTrimDrawer.new()
	drawer.name = "PlatformTrimOverlay"
	drawer.z_index = 1
	for child in env.get_children():
		if not (child is StaticBody2D):
			continue
		var body: StaticBody2D = child as StaticBody2D
		var col_shape: CollisionShape2D = body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col_shape == null or not (col_shape.shape is RectangleShape2D):
			continue
		var rect_shape: RectangleShape2D = col_shape.shape as RectangleShape2D
		var world_size := Vector2(rect_shape.size.x * absf(body.scale.x), rect_shape.size.y * absf(body.scale.y))
		var center_pos := body.position + Vector2(col_shape.position.x * body.scale.x, col_shape.position.y * body.scale.y)
		drawer.rects.append(Rect2(center_pos - world_size * 0.5, world_size))
	add_child(drawer)
	drawer.queue_redraw()


class SkyCloudsDrawer extends Node2D:
	func _draw() -> void:
		var fill_col := Color(0.86, 0.89, 0.93, 0.32)
		var stroke_col := Color(0.32, 0.35, 0.40, 0.16)
		var clouds: Array[Array] = [
			[Vector2(180.0, 68.0), 115.0, 22.0],
			[Vector2(590.0, 106.0), 145.0, 26.0],
			[Vector2(1020.0, 58.0), 105.0, 20.0],
			[Vector2(1410.0, 96.0), 130.0, 24.0],
		]
		for c in clouds:
			var p: Vector2 = c[0] as Vector2
			var w: float = float(c[1])
			var h: float = float(c[2])
			draw_circle(p + Vector2(-w * 0.28, h * 0.15), h * 0.85, fill_col)
			draw_circle(p + Vector2(0.0, -h * 0.10), h * 1.15, fill_col)
			draw_circle(p + Vector2(w * 0.28, h * 0.15), h * 0.80, fill_col)
			draw_line(p + Vector2(-w * 0.55, h * 0.65), p + Vector2(w * 0.55, h * 0.65), stroke_col, 2.5)
			draw_arc(p + Vector2(0.0, -h * 0.10), h * 1.15, PI * 1.10, PI * 1.90, 14, stroke_col, 2.0, true)


func _setup_background() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	bg_layer.name = "LevelBackgroundLayer"
	var bg_rect := ColorRect.new()
	bg_rect.color = background_color
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_layer.add_child(bg_rect)

	if enable_parallax and background_sky_haze:
		var sky_grad := Gradient.new()
		sky_grad.colors = PackedColorArray([
			Color(0.91, 0.93, 0.96, 1.0),
			Color(0.97, 0.98, 0.99, 1.0),
			background_color,
		])
		sky_grad.offsets = PackedFloat32Array([0.0, 0.42, 0.85])
		var sky_tex := GradientTexture2D.new()
		sky_tex.gradient = sky_grad
		sky_tex.fill_from = Vector2(0.5, 0.0)
		sky_tex.fill_to = Vector2(0.5, 1.0)
		sky_tex.width = 4
		sky_tex.height = 128
		var sky_rect := TextureRect.new()
		sky_rect.name = "SkyGradient"
		sky_rect.texture = sky_tex
		sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sky_rect.stretch_mode = TextureRect.STRETCH_SCALE
		sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_layer.add_child(sky_rect)

	add_child(bg_layer)

	if not enable_parallax or background_texture == null:
		return

	var parallax_bg := ParallaxBackground.new()
	parallax_bg.layer = -9
	parallax_bg.name = "LevelParallaxBackground"
	parallax_bg.scroll_ignore_camera_zoom = background_ignore_camera_zoom

	if background_sky_haze:
		var clouds_layer := ParallaxLayer.new()
		clouds_layer.name = "FarCloudsLayer"
		clouds_layer.motion_scale = Vector2(0.015, 0.0)
		clouds_layer.motion_mirroring = Vector2(1600.0, 0.0)
		var clouds_drawer := SkyCloudsDrawer.new()
		clouds_drawer.name = "SkyCloudsDrawer"
		clouds_layer.add_child(clouds_drawer)
		parallax_bg.add_child(clouds_layer)

	var tile_w: float = float(background_texture.get_width()) * background_scale
	var min_span: float = 2200.0 if background_ignore_camera_zoom else 3600.0
	var tile_count: int = maxi(2, int(ceil(min_span / maxf(tile_w, 1.0))))

	var parallax_layer := ParallaxLayer.new()
	parallax_layer.name = "CityLayer"
	# Lock vertical motion to 0 so jumping never causes dizzying background bounce.
	parallax_layer.motion_scale = Vector2(clampf(background_parallax.x, 0.0, 0.08), 0.0)
	parallax_layer.motion_mirroring = Vector2(tile_w * float(tile_count), 0.0)

	for i in range(tile_count):
		var sprite := Sprite2D.new()
		sprite.name = "BgTile%d" % i
		sprite.texture = background_texture
		sprite.centered = false
		sprite.position = Vector2(tile_w * float(i), background_offset_y)
		sprite.scale = Vector2(background_scale, background_scale)
		sprite.modulate = background_tint
		parallax_layer.add_child(sprite)

	parallax_bg.add_child(parallax_layer)
	add_child(parallax_bg)

	if background_mist_strength > 0.01:
		var mist_layer := CanvasLayer.new()
		mist_layer.layer = -8
		mist_layer.name = "LevelAtmosphereVeil"
		var mist_grad := Gradient.new()
		mist_grad.colors = PackedColorArray([
			Color(background_color.r, background_color.g, background_color.b, 0.0),
			Color(background_color.r, background_color.g, background_color.b, 0.18 * background_mist_strength),
			Color(background_color.r, background_color.g, background_color.b, 0.78 * background_mist_strength),
			Color(background_color.r, background_color.g, background_color.b, 0.94 * background_mist_strength),
		])
		mist_grad.offsets = PackedFloat32Array([0.0, 0.36, 0.66, 1.0])
		var mist_tex := GradientTexture2D.new()
		mist_tex.gradient = mist_grad
		mist_tex.fill_from = Vector2(0.5, 0.0)
		mist_tex.fill_to = Vector2(0.5, 1.0)
		mist_tex.width = 4
		mist_tex.height = 128
		var mist_rect := TextureRect.new()
		mist_rect.name = "HorizonMist"
		mist_rect.texture = mist_tex
		mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mist_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mist_rect.stretch_mode = TextureRect.STRETCH_SCALE
		mist_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mist_layer.add_child(mist_rect)
		add_child(mist_layer)


func _restore_checkpoint() -> void:
	var current_path: String = scene_file_path
	if CheckpointScript.has_checkpoint_for(current_path):
		var player: Node2D = get_node_or_null("Player") as Node2D
		if player == null:
			player = get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			var respawn_pos: Vector2 = CheckpointScript.get_checkpoint_pos()
			var sy: float = absf(player.scale.y)
			respawn_pos.y -= maxf(0.0, (sy - 1.0) * 64.0)
			player.global_position = respawn_pos
	else:
		CheckpointScript.clear()


func _setup_adaptation_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "AdaptationHudLayer"
	_hud_layer.layer = 12
	add_child(_hud_layer)

	_hud_sfx = AudioStreamPlayer.new()
	_hud_sfx.name = "AdaptationSfx"
	_hud_sfx.stream = UNLOCK_SFX
	_hud_sfx.volume_db = -8.0
	_hud_layer.add_child(_hud_sfx)

	_impact_rect = ColorRect.new()
	_impact_rect.name = "ImpactFlash"
	_impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_impact_rect.color = Color(0.06, 0.06, 0.06, 0.0)
	_hud_layer.add_child(_impact_rect)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "SceneFade"
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.04, 0.04, 0.04, 0.85)
	_hud_layer.add_child(_fade_rect)
	var fade_in := _fade_rect.create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_ammo_row = HBoxContainer.new()
	_ammo_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ammo_row.position = Vector2(18.0, 74.0)
	_ammo_row.add_theme_constant_override("separation", 4)
	_ammo_row.visible = show_ammo_hud
	_hud_layer.add_child(_ammo_row)

	_trait_strip = HBoxContainer.new()
	_trait_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Kanan atas: diikat ke tepi kanan agar tidak menumpuk dengan ammo (kiri atas)
	_trait_strip.anchor_left = 1.0
	_trait_strip.anchor_right = 1.0
	_trait_strip.offset_left = -540.0
	_trait_strip.offset_top = 20.0
	_trait_strip.offset_right = -18.0
	_trait_strip.offset_bottom = 190.0
	_trait_strip.alignment = BoxContainer.ALIGNMENT_END
	_trait_strip.add_theme_constant_override("separation", 8)
	_trait_strip.visible = show_adaptation_hud
	_hud_layer.add_child(_trait_strip)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.visible = false
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.anchor_left = 0.5
	_title_label.anchor_right = 0.5
	_title_label.offset_left = -360.0
	_title_label.offset_top = 88.0
	_title_label.offset_right = 360.0
	_title_label.offset_bottom = 136.0
	_title_label.add_theme_font_override("font", FONT_MAIN)
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.add_theme_color_override("font_color", Color.BLACK)
	_title_label.add_theme_color_override("font_outline_color", Color.WHITE)
	_title_label.add_theme_constant_override("outline_size", 10)
	_hud_layer.add_child(_title_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -260.0
	_toast_panel.offset_top = 148.0
	_toast_panel.offset_right = 260.0
	_toast_panel.offset_bottom = 224.0
	var toast_style := StyleBoxFlat.new()
	toast_style.bg_color = Color(0.06, 0.06, 0.06, 0.94)
	toast_style.border_color = Color.WHITE
	toast_style.set_border_width_all(4)
	toast_style.set_content_margin_all(10)
	_toast_panel.add_theme_stylebox_override("panel", toast_style)
	_hud_layer.add_child(_toast_panel)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 12)
	_toast_panel.add_child(hbox)

	_toast_icon = TextureRect.new()
	_toast_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_icon.custom_minimum_size = Vector2(52.0, 56.0)
	_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(_toast_icon)

	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_override("font", FONT_MAIN)
	_toast_label.add_theme_font_size_override("font_size", 24)
	_toast_label.add_theme_color_override("font_color", Color.WHITE)
	hbox.add_child(_toast_label)


func _show_level_intro_if_needed() -> void:
	if level_title.is_empty() or _title_label == null:
		return
	var current_path: String = scene_file_path
	if _last_titled_scene == current_path:
		return
	_last_titled_scene = current_path
	_title_label.text = level_title
	_title_label.modulate.a = 0.0
	_title_label.visible = true
	var tween := create_tween()
	tween.tween_property(_title_label, "modulate:a", 1.0, 0.35)
	tween.tween_interval(1.6)
	tween.tween_property(_title_label, "modulate:a", 0.0, 0.45)
	tween.tween_callback(_hide_title_label)


func _hide_title_label() -> void:
	if _title_label:
		_title_label.visible = false


func _get_trait_catalog() -> Array[Dictionary]:
	return [
		{"type": PlayerAdapt.HazardTypes.ARROW, "title": "KEBAL PELURU", "icon": TRAIT_BULLET_TEX},
		{"type": PlayerAdapt.HazardTypes.FIRE, "title": "KEBAL API", "icon": TRAIT_FIRE_TEX},
		{"type": PlayerAdapt.HazardTypes.ELECTRIC, "title": "KEBAL LISTRIK", "icon": TRAIT_ELECTRIC_TEX},
		{"type": PlayerAdapt.HazardTypes.GAS, "title": "KEBAL ASAP", "icon": TRAIT_GAS_TEX},
		{"type": PlayerAdapt.HazardTypes.PIERCE, "title": "KEBAL TEBASAN", "icon": TRAIT_PIERCE_TEX},
	]


func _poll_adaptations(allow_toast: bool) -> void:
	var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
	if pm == null or not pm.has_method("is_adapt_to_hazard"):
		return
	var strip_dirty: bool = _last_mix_id_shown != SafehouseScript.active_mix_id
	for entry in _get_trait_catalog():
		var ht: PlayerAdapt.HazardTypes = entry["type"] as PlayerAdapt.HazardTypes
		var key: int = int(ht)
		var adapted: bool = bool(pm.is_adapt_to_hazard(ht))
		if adapted and not _announced_traits.has(key):
			_announced_traits[key] = true
			strip_dirty = true
			if allow_toast:
				_show_unlock_toast(str(entry["title"]), entry["icon"] as Texture2D)
		elif not adapted and _announced_traits.has(key):
			_announced_traits.erase(key)
			strip_dirty = true
	if strip_dirty:
		_rebuild_trait_strip(pm)


func _show_unlock_toast(trait_title: String, icon_tex: Texture2D) -> void:
	if _toast_panel == null:
		return
	_toast_icon.texture = icon_tex
	_toast_label.text = "DEATH TRAIT TERBUKA: %s!" % trait_title
	_toast_panel.modulate.a = 0.0
	_toast_panel.visible = true
	if _hud_sfx:
		_hud_sfx.play()
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(2.45)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_hide_toast_panel)


func _hide_toast_panel() -> void:
	if _toast_panel:
		_toast_panel.visible = false


func _make_trait_cell(tex: Texture2D, title: String) -> VBoxContainer:
	var cell := VBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.alignment = BoxContainer.ALIGNMENT_BEGIN
	cell.add_theme_constant_override("separation", 2)

	var tex_rect := TextureRect.new()
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.texture = tex
	tex_rect.custom_minimum_size = Vector2(108.0, 144.0)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cell.add_child(tex_rect)

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(108.0, 0.0)
	label.add_theme_font_override("font", FONT_MAIN)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color.BLACK)
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", 6)
	cell.add_child(label)

	cell.set_meta("trait_tex", tex_rect)
	return cell


func _rebuild_trait_strip(pm: Node) -> void:
	if _trait_strip == null:
		return
	for child in _trait_strip.get_children():
		child.queue_free()
	for entry in _get_trait_catalog():
		var ht: PlayerAdapt.HazardTypes = entry["type"] as PlayerAdapt.HazardTypes
		if not bool(pm.is_adapt_to_hazard(ht)):
			continue
		_trait_strip.add_child(_make_trait_cell(entry["icon"] as Texture2D, str(entry["title"])))

	_last_mix_id_shown = SafehouseScript.active_mix_id
	var mix_info: Dictionary = SafehouseScript.get_active_mix_info()
	if not mix_info.is_empty():
		var mix_tex: Texture2D = MIX_DINDING_API_TEX if _last_mix_id_shown == "cremation" else (mix_info["icon"] as Texture2D)
		var mix_title: String = "DINDING API" if _last_mix_id_shown == "cremation" else str(mix_info["name"])
		_trait_strip.add_child(_make_trait_cell(mix_tex, mix_title))


func trigger_camera_shake(strength: float) -> void:
	_camera_shake = maxf(_camera_shake, strength)


func _poll_player_juice(delta: float) -> void:
	var player: Node2D = _get_player()
	var cam: Camera2D = player.get_node_or_null("Camera2D") as Camera2D if player != null and is_instance_valid(player) else null
	if _camera_shake > 0.05:
		_camera_shake = maxf(0.0, _camera_shake - delta * 34.0)
		if cam != null:
			cam.offset = Vector2(randf_range(-_camera_shake, _camera_shake), randf_range(-_camera_shake, _camera_shake))
	elif cam != null and cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO

	if player == null or not is_instance_valid(player):
		return

	if "health" in player:
		var cur_hp: int = int(player.get("health"))
		if _last_player_hp >= 0 and cur_hp < _last_player_hp:
			trigger_camera_shake(9.0 if cur_hp > 0 else 16.0)
			if _impact_rect != null:
				_impact_rect.color = Color(0.05, 0.05, 0.05, 0.28)
				var tw := _impact_rect.create_tween()
				tw.tween_property(_impact_rect, "color:a", 0.0, 0.22)
		_last_player_hp = cur_hp

	if not _death_fx_played and "_is_dead" in player and bool(player.get("_is_dead")):
		_death_fx_played = true
		_spawn_player_death_fx(player.global_position)


func _spawn_player_death_fx(death_pos: Vector2) -> void:
	_play_fx_sfx(RESPAWN_SFX, death_pos, -6.0)
	var boom := Sprite2D.new()
	boom.texture = EXPLOSION_TEX
	boom.global_position = death_pos
	boom.scale = Vector2(0.28, 0.28)
	boom.z_index = 14
	add_child(boom)
	var b_tw := boom.create_tween()
	b_tw.set_parallel(true)
	b_tw.tween_property(boom, "scale", Vector2(0.68, 0.68), 0.35)
	b_tw.tween_property(boom, "modulate:a", 0.0, 0.35)
	b_tw.chain().tween_callback(boom.queue_free)

	if _title_label != null and not _title_label.visible:
		_title_label.text = "MEREKAM KEMATIAN..."
		_title_label.modulate.a = 0.0
		_title_label.visible = true
		var t_tw := _title_label.create_tween()
		t_tw.tween_property(_title_label, "modulate:a", 1.0, 0.16)

	if _fade_rect != null:
		var f_tw := _fade_rect.create_tween()
		f_tw.tween_interval(0.55)
		f_tw.tween_property(_fade_rect, "color:a", 0.92, 0.35)


func _poll_ammo_hud() -> void:
	if _ammo_row == null:
		return
	if _shoot_module_ref == null or not is_instance_valid(_shoot_module_ref):
		var player: Node = get_node_or_null("Player")
		if player == null:
			player = get_tree().get_first_node_in_group("player")
		if player != null:
			_shoot_module_ref = player.get_node_or_null("PlayerShootModule")
	if _shoot_module_ref == null:
		return

	var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
	var fire_debuffed: bool = pm != null and pm.has_method("is_adapt_to_hazard") and bool(pm.is_adapt_to_hazard(PlayerAdapt.HazardTypes.FIRE))
	var max_cap: int = int(_shoot_module_ref.get("_max_ammo_on_debuff")) if fire_debuffed else int(_shoot_module_ref.get("_max_ammo"))
	max_cap = maxi(max_cap, 1)
	var cur_ammo: int = clampi(int(_shoot_module_ref.get("_current_ammo")), 0, max_cap)
	var reload_t: float = float(_shoot_module_ref.get("_reload_timer"))

	if _ammo_icons.size() != max_cap or _reload_label == null:
		_ammo_icons.clear()
		for child in _ammo_row.get_children():
			child.queue_free()
		for _i in range(max_cap):
			var icon_rect := TextureRect.new()
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.texture = AMMO_TEX
			icon_rect.custom_minimum_size = Vector2(28.0, 28.0)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_ammo_row.add_child(icon_rect)
			_ammo_icons.append(icon_rect)
		_reload_label = Label.new()
		_reload_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reload_label.text = "RELOAD..."
		_reload_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_reload_label.add_theme_font_override("font", FONT_MAIN)
		_reload_label.add_theme_font_size_override("font_size", 20)
		_reload_label.add_theme_color_override("font_color", Color.BLACK)
		_reload_label.add_theme_color_override("font_outline_color", Color.WHITE)
		_reload_label.add_theme_constant_override("outline_size", 6)
		_reload_label.visible = false
		_ammo_row.add_child(_reload_label)

	for i in range(_ammo_icons.size()):
		_ammo_icons[i].modulate = Color.WHITE if i < cur_ammo else Color(1.0, 1.0, 1.0, 0.25)
	_reload_label.visible = reload_t > 0.0



func _on_level_child_entered(node: Node) -> void:
	if not (node is PlayerProjectile):
		return
	var mix_id: String = SafehouseScript.active_mix_id
	if mix_id.is_empty():
		return
	var bullet: PlayerProjectile = node as PlayerProjectile
	match mix_id:
		"explosive":
			bullet.tree_exiting.connect(_on_explosive_bullet_exiting.bind(bullet))
			_apply_shot_recoil(bullet.move_direction)
		"plasma":
			bullet.pierce = true
			bullet.scale = Vector2(2.1, 1.5)
			bullet._lifetime = 0.12
			bullet.area_entered.connect(_on_plasma_bullet_hit)
			_play_fx_sfx(LASER_SFX, bullet.global_position, -12.0)
		"boomerang":
			bullet.pierce = true
			bullet.homing_target = _get_player()
			bullet.return_after = 0.3
			bullet._lifetime = 1.6
		"static_smoke":
			pass
		"cremation":
			pass


func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _play_fx_sfx(stream: AudioStream, sfx_position: Vector2, volume_db: float) -> void:
	if stream == null:
		return
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = stream
	sfx.global_position = sfx_position
	sfx.volume_db = volume_db
	sfx.finished.connect(sfx.queue_free)
	add_child(sfx)
	sfx.play()


func _on_explosive_bullet_exiting(bullet: Node2D) -> void:
	if not is_inside_tree():
		return
	call_deferred("_spawn_hybrid_explosion", bullet.global_position)


func _spawn_hybrid_explosion(hit_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var boom := Sprite2D.new()
	boom.texture = EXPLOSION_TEX
	boom.global_position = hit_pos
	boom.scale = Vector2(0.34, 0.34)
	boom.z_index = 9
	add_child(boom)
	var tween := boom.create_tween()
	tween.set_parallel(true)
	tween.tween_property(boom, "scale", Vector2(0.62, 0.62), 0.26)
	tween.tween_property(boom, "modulate:a", 0.0, 0.26)
	tween.chain().tween_callback(boom.queue_free)
	_play_fx_sfx(BOOM_SFX, hit_pos, -14.0)

	for target in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(target) or not (target is Node2D):
			continue
		if (target as Node2D).global_position.distance_to(hit_pos) <= 230.0 and target.has_method("take_damage"):
			target.take_damage(1)


func _apply_shot_recoil(direction: Vector2) -> void:
	var player := _get_player()
	if player == null or not is_instance_valid(player):
		return
	if not player.has_method("apply_recoil"):
		return
	player.apply_recoil(-direction.normalized() * 800.0, 0.25)


func _on_plasma_bullet_hit(area: Area2D) -> void:
	if not is_instance_valid(area) or not area.is_in_group("enemy"):
		return
	if "health" in area and int(area.get("health")) <= 0:
		return
	if area.has_method("take_damage"):
		area.take_damage(2)


func _tick_static_aura(delta: float) -> void:
	if SafehouseScript.active_mix_id != "static_smoke":
		return
	var player := _get_player()
	if player == null or not is_instance_valid(player):
		return
	_static_aura_tick -= delta
	if _static_aura_tick > 0.0:
		return
	_static_aura_tick = 0.6
	for target in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(target) or not (target is Node2D):
			continue
		var enemy := target as Node2D
		if enemy.global_position.distance_to(player.global_position) > 170.0:
			continue
		if enemy.has_method("take_damage"):
			enemy.take_damage(1)
		_spawn_chain_lightning(player.global_position, enemy.global_position)


func _burn_enemy_shots() -> void:
	if SafehouseScript.active_mix_id != "cremation":
		return
	var player := _get_player()
	if player == null or not is_instance_valid(player):
		return
	for child in get_tree().get_nodes_in_group("enemy_shot"):
		if not (child is Node2D) or not is_instance_valid(child):
			continue
		var shot := child as Node2D
		if shot.global_position.distance_to(player.global_position) > 140.0:
			continue
		_spawn_burn_fx(shot.global_position)
		shot.queue_free()


func _spawn_burn_fx(burn_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var flame := Sprite2D.new()
	flame.texture = FIRE_TEX
	flame.global_position = burn_pos
	flame.scale = Vector2(0.16, 0.16)
	flame.z_index = 9
	add_child(flame)
	var tween := flame.create_tween()
	tween.set_parallel(true)
	tween.tween_property(flame, "scale", Vector2(0.24, 0.24), 0.2)
	tween.tween_property(flame, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(flame.queue_free)


func _spawn_chain_lightning(from_pos: Vector2, to_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var line := Line2D.new()
	line.width = 5.0
	line.default_color = Color.WHITE
	line.z_index = 9
	var mid: Vector2 = from_pos.lerp(to_pos, 0.5) + Vector2(randf_range(-28.0, 28.0), randf_range(-34.0, 34.0))
	line.points = PackedVector2Array([from_pos, mid, to_pos])
	add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.18)
	tween.tween_callback(line.queue_free)
	_play_fx_sfx(ZAP_CHAIN_SFX, to_pos, -12.0)
