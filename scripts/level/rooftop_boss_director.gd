class_name RooftopBossDirector
extends Area2D


signal defeated

const ARROW_SCENE: PackedScene = preload("res://game_objects/hazards/enemy_arrow.tscn")
const MOLOTOV_SCENE: PackedScene = preload("res://game_objects/hazards/molotov_projectile.tscn")
const SMOKE_SCENE: PackedScene = preload("res://game_objects/hazards/smoke_projectile.tscn")
const BOMB_SCENE: PackedScene = preload("res://game_objects/hazards/bomb_projectile.tscn")
const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")
const TEX_BOSS_STAND: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Stand.png")
const TEX_BOSS_RUN1: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Run1.png")
const TEX_BOSS_RUN2: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Run2.png")
const TEX_BOSS_SHOOT: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Shoot.png")
const TEX_BOSS_MOLOTOV: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Molotov.png")
const TEX_BOSS_TASER: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Taser.png")
const TEX_BOSS_GAS: Texture2D = preload("res://Assets/Sprites/Boss/Boss_ToxicSmoke.png")
const TEX_BOSS_KNIFE: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Knife.png")
const TEX_BOSS_BOMB: Texture2D = preload("res://Assets/Sprites/Boss/Boss_Grenade.png")

const STAND_SCALE: float = 0.255
const FRAME_SCALE: float = 0.30
const FONT_MAIN: FontFile = preload("res://Assets/Fonts/FreckleFace-Regular.ttf")
const HIT_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/EnemyHit/punch-light-2.wav")
const ZAP_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/lightning-zap-1.wav")
const SLASH_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/KnifeSlash.wav")
const BOOM_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/Molotov.wav")
const VICTORY_SFX: AudioStream = preload("res://Assets/Sounds/UI/AbilityUnlocked.wav")

@export var max_health: int = 45
@export var arena_left_x: float = 11050.0
@export var arena_right_x: float = 13650.0
@export var floor_y: float = -640.0

@onready var _boss_sprite: Sprite2D = get_node_or_null("BossSprite")

var health: int = 45
var _active: bool = false
var _dead: bool = false
var _hit_flash: float = 0.0
var _anim_time: float = 0.0
var _prev_x: float = 0.0
var _facing_left: bool = true
var _run_time: float = 0.0
var _action_tex: Texture2D = null
var _action_scale: float = FRAME_SCALE
var _action_timer: float = 0.0
var _last_phase: int = 1
var _phase_banner_timer: float = 0.0

var _velocity_y: float = 0.0
var _is_grounded: bool = true
var _patrol_dir: float = -1.0
var _jump_cooldown: float = 2.8

var _shoot_timer: float = 1.2
var _attack_step: int = 0
var _surge_cooldown: float = 4.5
var _surge_state: String = "idle"
var _surge_timer: float = 0.0
var _surge_dealt: bool = false

var _dash_cooldown: float = 3.8
var _dash_state: String = "idle"
var _dash_timer: float = 0.0
var _dash_dir: float = -1.0
var _dash_dealt: bool = false

var _player_ref: Node2D = null
var _sfx_player: AudioStreamPlayer2D = null

var _hud_layer: CanvasLayer = null
var _hp_fill: ColorRect = null
var _phase_label: Label = null
var _warning_label: Label = null
var _offscreen_label: Label = null


func _ready() -> void:
	health = max_health
	_prev_x = global_position.x
	add_to_group("enemy")
	if _boss_sprite == null:
		_boss_sprite = Sprite2D.new()
		_boss_sprite.name = "BossSprite"
		_boss_sprite.texture = TEX_BOSS_STAND
		_boss_sprite.position = Vector2.ZERO
		_boss_sprite.scale = Vector2(STAND_SCALE, STAND_SCALE)
		add_child(_boss_sprite)
	_sfx_player = AudioStreamPlayer2D.new()
	_sfx_player.name = "BossSfx"
	_sfx_player.volume_db = -6.0
	add_child(_sfx_player)
	queue_redraw()


func _exit_tree() -> void:
	if _hud_layer and is_instance_valid(_hud_layer):
		_hud_layer.queue_free()
		_hud_layer = null


func activate_boss() -> void:
	if _active or _dead:
		return
	_active = true
	_ensure_boss_hud()
	_update_boss_hud()
	_shake_scene(8.0)


func _shake_scene(strength: float) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root and scene_root.has_method("trigger_camera_shake"):
		scene_root.trigger_camera_shake(strength)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 6.0)
	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
	if _phase_banner_timer > 0.0:
		_phase_banner_timer = maxf(0.0, _phase_banner_timer - delta)
		if _phase_banner_timer <= 0.0 and _warning_label and _surge_state == "idle" and _dash_state == "idle":
			_warning_label.visible = false

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D

	if not _active:
		if _player_ref and _player_ref.global_position.x > 10880.0 and absf(_player_ref.global_position.x - global_position.x) < 1650.0:
			activate_boss()
		else:
			_update_boss_sprite(delta)
			queue_redraw()
			return

	_update_movement(delta)
	_update_attacks(delta)
	_update_surge(delta)
	_update_dash(delta)
	_update_boss_sprite(delta)
	_update_offscreen_indicator()
	queue_redraw()


func _get_phase() -> int:
	if health <= 15:
		return 3
	if health <= 30:
		return 2
	return 1


func _update_movement(delta: float) -> void:
	var grounded_center_y: float = floor_y - 95.0
	if _dash_state != "dashing":
		var phase: int = _get_phase()
		var spd: float = 220.0 + float(phase - 1) * 60.0
		if _player_ref and absf(_player_ref.global_position.x - global_position.x) > 340.0:
			_patrol_dir = signf(_player_ref.global_position.x - global_position.x)
		elif global_position.x <= arena_left_x + 120.0:
			_patrol_dir = 1.0
		elif global_position.x >= arena_right_x - 120.0:
			_patrol_dir = -1.0
		if _dash_state == "idle":
			global_position.x = clampf(global_position.x + _patrol_dir * spd * delta, arena_left_x + 80.0, arena_right_x - 80.0)

	_jump_cooldown -= delta
	if _is_grounded and _dash_state == "idle" and _jump_cooldown <= 0.0:
		_velocity_y = -1320.0
		_is_grounded = false
		_jump_cooldown = 3.2 if _get_phase() < 3 else 2.4

	if not _is_grounded:
		_velocity_y += 2400.0 * delta
		global_position.y += _velocity_y * delta
		if global_position.y >= grounded_center_y:
			global_position.y = grounded_center_y
			_velocity_y = 0.0
			_is_grounded = true


func _update_attacks(delta: float) -> void:
	if _dash_state != "idle":
		return
	_shoot_timer -= delta
	if _shoot_timer > 0.0 or _player_ref == null:
		return

	var phase: int = _get_phase()
	_shoot_timer = 1.65 if phase == 1 else (1.40 if phase == 2 else 1.25)
	_attack_step += 1

	var cycle: int = _attack_step % (4 if phase >= 3 else (3 if phase == 2 else 2))
	if cycle == 0:
		_fire_arrow_spread()
	elif cycle == 1:
		_fire_lob_projectile(MOLOTOV_SCENE)
	elif cycle == 2:
		_fire_lob_projectile(SMOKE_SCENE if phase == 2 else BOMB_SCENE)
	else:
		_fire_lob_projectile(SMOKE_SCENE)


func _trigger_pose(tex: Texture2D, scale_val: float, duration: float) -> void:
	_action_tex = tex
	_action_scale = scale_val
	_action_timer = duration


func _fire_arrow_spread() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null or _player_ref == null:
		return
	_trigger_pose(TEX_BOSS_SHOOT, FRAME_SCALE, 0.50)
	var base_dir: Vector2 = (_player_ref.global_position - global_position).normalized()
	for angle_deg in [-14.0, 0.0, 14.0]:
		var arrow: Area2D = ARROW_SCENE.instantiate() as Area2D
		if arrow == null:
			continue
		arrow.global_position = global_position + Vector2(signf(base_dir.x) * 48.0, -20.0)
		arrow.set("move_direction", base_dir.rotated(deg_to_rad(angle_deg)))
		arrow.set("_move_speed", 1350.0)
		scene_root.add_child(arrow)


func _fire_lob_projectile(proj_scene: PackedScene) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null or proj_scene == null or _player_ref == null:
		return
	if proj_scene == MOLOTOV_SCENE:
		_trigger_pose(TEX_BOSS_MOLOTOV, FRAME_SCALE, 0.50)
	elif proj_scene == SMOKE_SCENE:
		_trigger_pose(TEX_BOSS_GAS, FRAME_SCALE, 0.50)
	elif proj_scene == BOMB_SCENE:
		_trigger_pose(TEX_BOSS_BOMB, FRAME_SCALE, 0.50)
	var proj: Area2D = proj_scene.instantiate() as Area2D
	if proj == null:
		return
	var dx: float = _player_ref.global_position.x - global_position.x
	var lob_dir: Vector2 = Vector2(clampf(dx / 900.0, -1.0, 1.0), -0.45).normalized()
	proj.global_position = global_position + Vector2(0.0, -42.0)
	proj.set("move_direction", lob_dir)
	scene_root.add_child(proj)


func _update_surge(delta: float) -> void:
	if _get_phase() < 2:
		return
	if _surge_state == "idle":
		_surge_cooldown -= delta
		if _surge_cooldown <= 0.0:
			_surge_state = "telegraph"
			_surge_timer = 0.85
			_surge_dealt = false
			if _warning_label:
				_warning_label.text = "! AWAS LANTAI LISTRIK — NAIK KE PLATFORM !"
				_warning_label.visible = true
	elif _surge_state == "telegraph":
		_surge_timer -= delta
		if _surge_timer <= 0.0:
			_surge_state = "active"
			_surge_timer = 0.35
			_play_sfx(ZAP_SFX, -7.0)
			_shake_scene(8.5)
			if _warning_label:
				_warning_label.visible = false
	elif _surge_state == "active":
		_surge_timer -= delta
		if not _surge_dealt and _player_ref != null and is_instance_valid(_player_ref):
			if _player_ref.global_position.y > floor_y - 140.0 and _player_ref.global_position.x >= arena_left_x and _player_ref.global_position.x <= arena_right_x:
				if not _is_player_adapted(PlayerAdapt.HazardTypes.ELECTRIC) and _player_ref.has_method("take_damage"):
					_player_ref.take_damage(PlayerAdapt.HazardTypes.ELECTRIC)
				_surge_dealt = true
		if _surge_timer <= 0.0:
			_surge_state = "idle"
			_surge_cooldown = 5.2


func _update_dash(delta: float) -> void:
	if _get_phase() < 3:
		return
	if _dash_state == "idle":
		_dash_cooldown -= delta
		if _dash_cooldown <= 0.0 and _is_grounded and _player_ref != null:
			_dash_state = "telegraph"
			_dash_timer = 0.65
			_dash_dir = signf(_player_ref.global_position.x - global_position.x)
			if _dash_dir == 0.0:
				_dash_dir = -1.0
			_dash_dealt = false
			if _warning_label and _surge_state == "idle":
				_warning_label.text = "! WASPADA TEBASAN EKSEKUTIF !"
				_warning_label.visible = true
	elif _dash_state == "telegraph":
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_dash_state = "dashing"
			_dash_timer = 0.32
			_play_sfx(SLASH_SFX, -5.0)
			_shake_scene(7.0)
			if _warning_label and _surge_state == "idle":
				_warning_label.visible = false
	elif _dash_state == "dashing":
		_dash_timer -= delta
		global_position.x = clampf(global_position.x + _dash_dir * 2400.0 * delta, arena_left_x + 80.0, arena_right_x - 80.0)
		if not _dash_dealt and _player_ref != null and is_instance_valid(_player_ref):
			if absf(_player_ref.global_position.x - global_position.x) < 106.0 and absf(_player_ref.global_position.y - global_position.y) < 115.0:
				if not _is_player_adapted(PlayerAdapt.HazardTypes.PIERCE) and _player_ref.has_method("take_damage"):
					_player_ref.take_damage(PlayerAdapt.HazardTypes.PIERCE)
				_dash_dealt = true
		if _dash_timer <= 0.0:
			_dash_state = "idle"
			_dash_cooldown = 4.2


func take_damage(amount: int = 1) -> void:
	if _dead:
		return
	if not _active:
		activate_boss()
	health = maxi(0, health - amount)
	_hit_flash = 1.0
	_play_sfx(HIT_SFX, -10.0)
	var cur_phase: int = _get_phase()
	if cur_phase > _last_phase:
		_last_phase = cur_phase
		_on_phase_advance(cur_phase)
	_update_boss_hud()
	if health <= 0:
		_on_defeated()


func _on_phase_advance(new_phase: int) -> void:
	_shake_scene(11.0)
	_play_sfx(ZAP_SFX, -5.0)
	var scene_root: Node = get_tree().current_scene
	if scene_root:
		var ring := Line2D.new()
		var pts := PackedVector2Array()
		for i in range(25):
			var a: float = float(i) / 24.0 * TAU
			pts.append(Vector2(cos(a), sin(a)) * 42.0)
		ring.points = pts
		ring.width = 5.0
		ring.default_color = Color(0.06, 0.06, 0.06, 0.95)
		ring.global_position = global_position
		ring.z_index = 12
		scene_root.add_child(ring)
		var r_tw := ring.create_tween()
		r_tw.set_parallel(true)
		r_tw.tween_property(ring, "scale", Vector2(4.2, 4.2), 0.34)
		r_tw.tween_property(ring, "modulate:a", 0.0, 0.34)
		r_tw.chain().tween_callback(ring.queue_free)

	if _warning_label:
		_warning_label.text = "FASE 2: ARUS TEGANGAN TINGGI!" if new_phase == 2 else "FASE 3: PROTOKOL EKSEKUSI!"
		_warning_label.visible = true
		_phase_banner_timer = 1.6


func _on_defeated() -> void:
	if _dead:
		return
	_dead = true
	_shake_scene(16.0)
	_spawn_victory_bursts()
	if _hud_layer and is_instance_valid(_hud_layer):
		_hud_layer.queue_free()
		_hud_layer = null
	var dm: Node = get_node_or_null("/root/DialogueManager")
	if dm and dm.has_method("show_dialogue"):
		dm.show_dialogue([
			{"name": "Jim the Reaper", "text": "Kontrak selesai, Pak Direktur. Sekarang jatah liburanku resmi dimulai!"}
		])
	defeated.emit()
	queue_free()


func _spawn_victory_bursts() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = BOOM_SFX
	sfx.global_position = global_position
	sfx.volume_db = -3.0
	sfx.finished.connect(sfx.queue_free)
	scene_root.add_child(sfx)
	sfx.play()

	var fanfare := AudioStreamPlayer.new()
	fanfare.stream = VICTORY_SFX
	fanfare.volume_db = -5.0
	fanfare.finished.connect(fanfare.queue_free)
	scene_root.add_child(fanfare)
	fanfare.play()

	var offsets: Array[Vector2] = [Vector2.ZERO, Vector2(-68.0, -52.0), Vector2(72.0, 22.0), Vector2(-28.0, 34.0)]
	for i in range(offsets.size()):
		var boom := Sprite2D.new()
		boom.texture = EXPLOSION_TEX
		boom.global_position = global_position + offsets[i]
		boom.scale = Vector2(0.32, 0.32)
		boom.z_index = 12
		scene_root.add_child(boom)
		var tween := boom.create_tween()
		tween.tween_interval(float(i) * 0.11)
		tween.set_parallel(true)
		tween.tween_property(boom, "scale", Vector2(0.82, 0.82), 0.35)
		tween.tween_property(boom, "modulate:a", 0.0, 0.35)
		tween.chain().tween_callback(boom.queue_free)


func _update_boss_sprite(delta: float) -> void:
	if _boss_sprite == null:
		return
	var dx: float = global_position.x - _prev_x
	_prev_x = global_position.x
	if _dash_state == "dashing":
		_facing_left = _dash_dir < 0.0
	elif _player_ref != null and is_instance_valid(_player_ref):
		_facing_left = _player_ref.global_position.x < global_position.x
	elif absf(dx) > 0.25:
		_facing_left = dx < 0.0
	_boss_sprite.flip_h = _facing_left

	var tex: Texture2D = TEX_BOSS_STAND
	var base_scale: float = STAND_SCALE
	var y_off: float = 0.0
	if _dash_state == "telegraph" or _dash_state == "dashing":
		tex = TEX_BOSS_KNIFE
		base_scale = FRAME_SCALE
		y_off = 12.0
	elif _surge_state == "telegraph" or _surge_state == "active":
		tex = TEX_BOSS_TASER
		base_scale = FRAME_SCALE
		y_off = 12.0
	elif _action_timer > 0.0 and _action_tex != null:
		tex = _action_tex
		base_scale = _action_scale
		y_off = 12.0
	elif absf(dx) > 0.35 or not _is_grounded:
		_run_time += delta * 7.0
		tex = TEX_BOSS_RUN1 if int(floorf(_run_time)) % 2 == 0 else TEX_BOSS_RUN2
		base_scale = FRAME_SCALE
		y_off = 12.0

	_boss_sprite.texture = tex
	_boss_sprite.position = Vector2(0.0, y_off)
	var punch: float = 1.0 + _hit_flash * 0.08
	_boss_sprite.scale = Vector2(base_scale * punch, base_scale * punch)
	if _hit_flash > 0.0:
		var boost: float = 1.0 + _hit_flash * 1.4
		_boss_sprite.modulate = Color(boost, boost, boost, 1.0)
	else:
		_boss_sprite.modulate = Color.WHITE


func _update_offscreen_indicator() -> void:
	if _offscreen_label == null or _player_ref == null or not is_instance_valid(_player_ref):
		return
	var diff_x: float = global_position.x - _player_ref.global_position.x
	if absf(diff_x) > 580.0:
		_offscreen_label.visible = true
		var urgent: bool = _dash_state == "telegraph" or _dash_state == "dashing"
		if diff_x < 0.0:
			_offscreen_label.text = "<< !! DASH BOSS !!" if urgent else "<< BOSS"
			_offscreen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_offscreen_label.anchor_left = 0.0
			_offscreen_label.anchor_right = 0.0
			_offscreen_label.offset_left = 24.0
			_offscreen_label.offset_right = 280.0
		else:
			_offscreen_label.text = "!! DASH BOSS !! >>" if urgent else "BOSS >>"
			_offscreen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_offscreen_label.anchor_left = 1.0
			_offscreen_label.anchor_right = 1.0
			_offscreen_label.offset_left = -280.0
			_offscreen_label.offset_right = -24.0
	else:
		_offscreen_label.visible = false


func _draw() -> void:
	var phase: int = _get_phase()
	if phase >= 2:
		draw_arc(Vector2(0.0, 0.0), 78.0, 0.0, TAU, 28, Color(0.08, 0.08, 0.08, 0.35), 2.5, true)
	if phase >= 3:
		draw_arc(Vector2(0.0, 0.0), 90.0, 0.0, TAU, 28, Color(0.06, 0.06, 0.06, 0.65), 3.0, true)

	if _surge_state == "telegraph" or _surge_state == "active":
		var left_local: Vector2 = to_local(Vector2(arena_left_x, floor_y))
		var right_local: Vector2 = to_local(Vector2(arena_right_x, floor_y))
		if _surge_state == "telegraph":
			var blink: float = 0.35 + 0.50 * absf(sin(_anim_time * 18.0))
			draw_rect(Rect2(left_local.x, left_local.y - 26.0, right_local.x - left_local.x, 26.0), Color(0.08, 0.08, 0.08, blink * 0.45), true)
			draw_line(left_local + Vector2(0.0, -26.0), right_local + Vector2(0.0, -26.0), Color.BLACK, 4.0)
		else:
			var pts: PackedVector2Array = PackedVector2Array()
			var segs: int = 36
			for i in range(segs + 1):
				var t: float = float(i) / float(segs)
				var sx: float = lerpf(left_local.x, right_local.x, t)
				var sy: float = left_local.y - 34.0 + sin(_anim_time * 60.0 + float(i) * 1.9) * 22.0
				pts.append(Vector2(sx, sy))
			draw_polyline(pts, Color.BLACK, 9.0, true)
			draw_polyline(pts, Color.WHITE, 4.0, true)

	if _dash_state == "telegraph":
		var line_col: Color = Color(0.95, 0.95, 0.95, 0.90)
		draw_line(Vector2(0.0, 0.0), Vector2(_dash_dir * 720.0, 0.0), Color.BLACK, 10.0)
		draw_line(Vector2(0.0, 0.0), Vector2(_dash_dir * 720.0, 0.0), line_col, 4.0)


func _ensure_boss_hud() -> void:
	if _hud_layer != null:
		return
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "BossHudLayer"
	_hud_layer.layer = 15
	add_child(_hud_layer)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -280.0
	panel.offset_top = 14.0
	panel.offset_right = 280.0
	panel.offset_bottom = 78.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.06, 0.94)
	style.border_color = Color.WHITE
	style.set_border_width_all(3)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	_hud_layer.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	_phase_label = Label.new()
	_phase_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.add_theme_font_override("font", FONT_MAIN)
	_phase_label.add_theme_font_size_override("font_size", 20)
	_phase_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(_phase_label)

	var bar_bg := ColorRect.new()
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.color = Color(0.24, 0.24, 0.24, 1.0)
	bar_bg.custom_minimum_size = Vector2(540.0, 16.0)
	vbox.add_child(bar_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill.color = Color.WHITE
	_hp_fill.position = Vector2(2.0, 2.0)
	_hp_fill.size = Vector2(536.0, 12.0)
	bar_bg.add_child(_hp_fill)

	_warning_label = Label.new()
	_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning_label.visible = false
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_warning_label.anchor_left = 0.5
	_warning_label.anchor_right = 0.5
	_warning_label.offset_left = -320.0
	_warning_label.offset_top = 84.0
	_warning_label.offset_right = 320.0
	_warning_label.offset_bottom = 122.0
	_warning_label.add_theme_font_override("font", FONT_MAIN)
	_warning_label.add_theme_font_size_override("font_size", 25)
	_warning_label.add_theme_color_override("font_color", Color.BLACK)
	_warning_label.add_theme_color_override("font_outline_color", Color.WHITE)
	_warning_label.add_theme_constant_override("outline_size", 8)
	_hud_layer.add_child(_warning_label)

	_offscreen_label = Label.new()
	_offscreen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_offscreen_label.visible = false
	_offscreen_label.anchor_top = 0.5
	_offscreen_label.anchor_bottom = 0.5
	_offscreen_label.offset_top = -20.0
	_offscreen_label.offset_bottom = 20.0
	_offscreen_label.add_theme_font_override("font", FONT_MAIN)
	_offscreen_label.add_theme_font_size_override("font_size", 24)
	_offscreen_label.add_theme_color_override("font_color", Color.BLACK)
	_offscreen_label.add_theme_color_override("font_outline_color", Color.WHITE)
	_offscreen_label.add_theme_constant_override("outline_size", 8)
	_hud_layer.add_child(_offscreen_label)


func _update_boss_hud() -> void:
	if _phase_label:
		_phase_label.text = "THE DIRECTOR — FASE %d (%d/%d)" % [_get_phase(), health, max_health]
	if _hp_fill:
		var ratio: float = clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)
		_hp_fill.size.x = 536.0 * ratio


func _is_player_adapted(ht: PlayerAdapt.HazardTypes) -> bool:
	var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
	if pm and pm.has_method("is_adapt_to_hazard"):
		return bool(pm.is_adapt_to_hazard(ht))
	return false


func _play_sfx(stream: AudioStream, vol_db: float) -> void:
	if _sfx_player and stream:
		_sfx_player.stream = stream
		_sfx_player.volume_db = vol_db
		_sfx_player.play()
