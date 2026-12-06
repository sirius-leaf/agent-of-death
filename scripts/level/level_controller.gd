extends Node2D


const CheckpointScript = preload("res://scripts/level/checkpoint.gd")
const HazardScript = preload("res://scripts/level/placeholder_hazard.gd")
const SafehouseScript = preload("res://scripts/level/safehouse_station.gd")

const PLAYER_BULLET_SCENE: PackedScene = preload("res://game_objects/player/player_bullet.tscn")
const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")
const FONT_MAIN: FontFile = preload("res://Assets/Fonts/FreckleFace-Regular.ttf")
const UNLOCK_SFX: AudioStream = preload("res://Assets/Sounds/UI/AbilityUnlocked.wav")
const BOOM_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/Molotov.wav")
const ZAP_CHAIN_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/lightning-zap-2.wav")

const TRAIT_BULLET_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalPeluru.png")
const TRAIT_FIRE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalApi.png")
const TRAIT_ELECTRIC_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalLIstrik.png")
const TRAIT_GAS_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalAsap.png")
const TRAIT_PIERCE_TEX: Texture2D = preload("res://Assets/Sprites/Ability/Ability_KebalTebasan.png")

static var _last_titled_scene: String = ""
static var _announced_traits: Dictionary = {}

@export var background_color: Color = Color(0.95, 0.95, 0.95, 1.0)
@export var background_texture: Texture2D
@export var background_tint: Color = Color(1.0, 1.0, 1.0, 0.30)
@export var background_scale: float = 2.6
@export var background_offset_y: float = -180.0
@export var background_parallax: Vector2 = Vector2(0.25, 0.05)
@export var level_title: String = ""
@export var dress_platforms: bool = true
@export var show_adaptation_hud: bool = true

var _hud_layer: CanvasLayer = null
var _trait_strip: HBoxContainer = null
var _toast_panel: PanelContainer = null
var _toast_icon: TextureRect = null
var _toast_label: Label = null
var _toast_tween: Tween = null
var _title_label: Label = null
var _hud_sfx: AudioStreamPlayer = null
var _last_mix_id_shown: String = "__init__"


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
	_setup_background()
	_restore_checkpoint()
	if show_adaptation_hud:
		_setup_adaptation_hud()
		_poll_adaptations(false)
		_show_level_intro_if_needed()
	child_entered_tree.connect(_on_level_child_entered)


func _process(_delta: float) -> void:
	if show_adaptation_hud and _hud_layer != null:
		_poll_adaptations(true)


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


func _setup_background() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	bg_layer.name = "LevelBackgroundLayer"
	var bg_rect := ColorRect.new()
	bg_rect.color = background_color
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_layer.add_child(bg_rect)
	add_child(bg_layer)

	if background_texture == null:
		return

	var parallax_bg := ParallaxBackground.new()
	parallax_bg.layer = -9
	parallax_bg.name = "LevelParallaxBackground"

	var tile_w: float = float(background_texture.get_width()) * background_scale
	var parallax_layer := ParallaxLayer.new()
	parallax_layer.name = "CityLayer"
	parallax_layer.motion_scale = background_parallax
	parallax_layer.motion_mirroring = Vector2(tile_w * 2.0, 0.0)

	for i in range(2):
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


func _restore_checkpoint() -> void:
	var current_path: String = scene_file_path
	if CheckpointScript.has_checkpoint_for(current_path):
		var player: Node2D = get_node_or_null("Player") as Node2D
		if player == null:
			player = get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			player.global_position = CheckpointScript.get_checkpoint_pos()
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

	_trait_strip = HBoxContainer.new()
	_trait_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait_strip.position = Vector2(18.0, 76.0)
	_trait_strip.add_theme_constant_override("separation", 6)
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


func _rebuild_trait_strip(pm: Node) -> void:
	if _trait_strip == null:
		return
	for child in _trait_strip.get_children():
		child.queue_free()
	for entry in _get_trait_catalog():
		var ht: PlayerAdapt.HazardTypes = entry["type"] as PlayerAdapt.HazardTypes
		if not bool(pm.is_adapt_to_hazard(ht)):
			continue
		var tex_rect := TextureRect.new()
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.texture = entry["icon"] as Texture2D
		tex_rect.custom_minimum_size = Vector2(42.0, 56.0)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_trait_strip.add_child(tex_rect)

	_last_mix_id_shown = SafehouseScript.active_mix_id
	var mix_info: Dictionary = SafehouseScript.get_active_mix_info()
	if not mix_info.is_empty():
		var mix_rect := TextureRect.new()
		mix_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mix_rect.texture = mix_info["icon"] as Texture2D
		mix_rect.custom_minimum_size = Vector2(42.0, 56.0)
		mix_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mix_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_trait_strip.add_child(mix_rect)

		var mix_lbl := Label.new()
		mix_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mix_lbl.text = str(mix_info["name"])
		mix_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mix_lbl.add_theme_font_override("font", FONT_MAIN)
		mix_lbl.add_theme_font_size_override("font_size", 20)
		mix_lbl.add_theme_color_override("font_color", Color.BLACK)
		mix_lbl.add_theme_color_override("font_outline_color", Color.WHITE)
		mix_lbl.add_theme_constant_override("outline_size", 6)
		_trait_strip.add_child(mix_lbl)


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
		"plasma":
			bullet.scale = Vector2(2.1, 2.1)
			bullet.area_entered.connect(_on_plasma_bullet_hit)
		"static_smoke":
			bullet.modulate = Color(0.85, 0.95, 1.0, 1.0)
			bullet.area_entered.connect(_on_static_bullet_hit.bind(bullet))
		"boomerang":
			if not bullet.has_meta("reaper_boom_clone"):
				var dir: Vector2 = bullet.move_direction
				bullet.tree_exiting.connect(_on_boomerang_bullet_exiting.bind(bullet, dir))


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
	boom.scale = Vector2(0.22, 0.22)
	boom.z_index = 9
	add_child(boom)
	var tween := boom.create_tween()
	tween.set_parallel(true)
	tween.tween_property(boom, "scale", Vector2(0.48, 0.48), 0.24)
	tween.tween_property(boom, "modulate:a", 0.0, 0.24)
	tween.chain().tween_callback(boom.queue_free)

	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = BOOM_SFX
	sfx.global_position = hit_pos
	sfx.volume_db = -14.0
	sfx.pitch_scale = 1.35
	sfx.finished.connect(sfx.queue_free)
	add_child(sfx)
	sfx.play()

	for target in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(target) or not (target is Node2D):
			continue
		if (target as Node2D).global_position.distance_to(hit_pos) <= 180.0 and target.has_method("take_damage"):
			target.take_damage(1)


func _on_plasma_bullet_hit(area: Area2D) -> void:
	if not is_instance_valid(area) or not area.is_in_group("enemy"):
		return
	if "health" in area and int(area.get("health")) <= 0:
		return
	if area.has_method("take_damage"):
		area.take_damage(2)


func _on_static_bullet_hit(area: Area2D, bullet: Area2D) -> void:
	if not is_instance_valid(area) or not area.is_in_group("enemy"):
		return
	if is_instance_valid(bullet):
		if bullet.has_meta("reaper_zapped"):
			return
		bullet.set_meta("reaper_zapped", true)
	var origin_pos: Vector2 = area.global_position
	var nearest: Node2D = null
	var best_dist: float = 320.0
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if candidate == area or not is_instance_valid(candidate) or not (candidate is Node2D):
			continue
		var d: float = (candidate as Node2D).global_position.distance_to(origin_pos)
		if d <= best_dist and candidate.has_method("take_damage"):
			best_dist = d
			nearest = candidate as Node2D
	if nearest != null:
		nearest.take_damage(1)
		call_deferred("_spawn_chain_lightning", origin_pos, nearest.global_position)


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

	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = ZAP_CHAIN_SFX
	sfx.global_position = to_pos
	sfx.volume_db = -12.0
	sfx.finished.connect(sfx.queue_free)
	add_child(sfx)
	sfx.play()


func _on_boomerang_bullet_exiting(bullet: Node2D, dir: Vector2) -> void:
	if not is_inside_tree():
		return
	call_deferred("_spawn_boomerang_return", bullet.global_position, -dir)


func _spawn_boomerang_return(spawn_pos: Vector2, return_dir: Vector2) -> void:
	if not is_inside_tree():
		return
	var ret_bullet: PlayerProjectile = PLAYER_BULLET_SCENE.instantiate() as PlayerProjectile
	if ret_bullet == null:
		return
	ret_bullet.set_meta("reaper_boom_clone", true)
	ret_bullet.global_position = spawn_pos
	ret_bullet.move_direction = return_dir
	ret_bullet.set("_lifetime", 0.45)
	add_child(ret_bullet)
