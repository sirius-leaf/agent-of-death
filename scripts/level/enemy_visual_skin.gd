class_name EnemyVisualSkin
extends Node2D


const TEX_STAND: Texture2D = preload("res://Assets/Sprites/Enemy/EnemyAll_Standing.png")
const TEX_RUN1: Texture2D = preload("res://Assets/Sprites/Enemy/EnemyAll_Running1.png")
const TEX_RUN2: Texture2D = preload("res://Assets/Sprites/Enemy/EnemyAll_Running2.png")
const TEX_SHOOT: Texture2D = preload("res://Assets/Sprites/Enemy/Enemy_Shooting.png")
const TEX_MOLOTOV: Texture2D = preload("res://Assets/Sprites/Enemy/Enemy_Molotov.png")
const TEX_TASER: Texture2D = preload("res://Assets/Sprites/Enemy/Enemy_Taser.png")
const TEX_GAS: Texture2D = preload("res://Assets/Sprites/Enemy/Enemy_ToxicSmoke.png")
const TEX_KNIFE: Texture2D = preload("res://Assets/Sprites/Enemy/Enemy_Knife.png")
const TEX_BOMB: Texture2D = preload("res://Assets/Sprites/Enemy/Enemy_Grenade.png")
const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")

var _enemy: Node2D = null
var _sprite: Sprite2D = null
var _shoot_mod: Node = null
var _player_ref: Node2D = null

var _variant: String = "shoot"
var _action_tex: Texture2D = TEX_SHOOT
var _action_scale: float = 0.21
var _is_melee: bool = false

var _max_hp: int = 12
var _last_hp: int = 12
var _prev_x: float = 0.0
var _facing_left: bool = false
var _run_time: float = 0.0
var _attack_pose_timer: float = 0.0
var _hit_flash: float = 0.0
var _prev_shoot_timer: float = 0.0


func _ready() -> void:
	_enemy = get_parent() as Node2D
	if _enemy == null:
		return

	_detect_variant()
	_hide_placeholders()

	_sprite = Sprite2D.new()
	_sprite.name = "SkinSprite"
	_sprite.position = Vector2(0.0, -2.5)
	_sprite.texture = TEX_STAND
	_sprite.scale = Vector2(0.21, 0.21)
	add_child(_sprite)

	if "health" in _enemy:
		var hp: int = int(_enemy.get("health"))
		_max_hp = maxi(hp, 1)
		_last_hp = hp

	_prev_x = _enemy.global_position.x
	_shoot_mod = _enemy.get_node_or_null("EnemyShootModule")
	if _shoot_mod != null and "_shoot_timer" in _shoot_mod:
		_prev_shoot_timer = float(_shoot_mod.get("_shoot_timer"))

	_enemy.tree_exiting.connect(_on_enemy_exiting)


func _detect_variant() -> void:
	var key: String = _enemy.scene_file_path.to_lower()
	if key.is_empty():
		key = _enemy.name.to_lower()

	if key.contains("molotov"):
		_variant = "molotov"
		_action_tex = TEX_MOLOTOV
		_action_scale = 0.21
		_is_melee = false
	elif key.contains("taser"):
		_variant = "taser"
		_action_tex = TEX_TASER
		_action_scale = 0.21
		_is_melee = true
	elif key.contains("gas"):
		_variant = "gas"
		_action_tex = TEX_GAS
		_action_scale = 0.21
		_is_melee = false
	elif key.contains("shadow") or key.contains("bayangan") or key.contains("knife"):
		_variant = "knife"
		_action_tex = TEX_KNIFE
		_action_scale = 0.179
		_is_melee = true
	elif key.contains("bomb") or key.contains("pembom"):
		_variant = "bomb"
		_action_tex = TEX_BOMB
		_action_scale = 0.21
		_is_melee = false
	else:
		_variant = "shoot"
		_action_tex = TEX_SHOOT
		_action_scale = 0.179
		_is_melee = false


func _hide_placeholders() -> void:
	var ph_sprite: Sprite2D = _enemy.get_node_or_null("Sprite2D") as Sprite2D
	if ph_sprite != null and (ph_sprite.texture == null or ph_sprite.texture.resource_path.ends_with("icon.svg")):
		ph_sprite.visible = false
	var vis: CanvasItem = _enemy.get_node_or_null("Visual") as CanvasItem
	if vis != null:
		vis.visible = false
	var info_lbl: CanvasItem = _enemy.get_node_or_null("InfoLabel") as CanvasItem
	if info_lbl != null:
		info_lbl.visible = false


func _process(delta: float) -> void:
	if _enemy == null or _sprite == null:
		return

	if "health" in _enemy:
		var cur_hp: int = int(_enemy.get("health"))
		if cur_hp < _last_hp:
			_hit_flash = 1.0
			_last_hp = cur_hp
			queue_redraw()

	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 6.5)

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D

	var dx: float = _enemy.global_position.x - _prev_x
	_prev_x = _enemy.global_position.x

	if _player_ref != null and is_instance_valid(_player_ref):
		_facing_left = _player_ref.global_position.x < _enemy.global_position.x
	elif absf(dx) > 0.2:
		_facing_left = dx < 0.0
	_sprite.flip_h = _facing_left

	if _attack_pose_timer > 0.0:
		_attack_pose_timer = maxf(0.0, _attack_pose_timer - delta)

	if not _is_melee and _shoot_mod != null and is_instance_valid(_shoot_mod):
		if "_shoot_timer" in _shoot_mod and "_shoot_interval" in _shoot_mod:
			var cur_timer: float = float(_shoot_mod.get("_shoot_timer"))
			var interval: float = float(_shoot_mod.get("_shoot_interval"))
			var target_player: Variant = _shoot_mod.get("_player")
			if cur_timer < _prev_shoot_timer - 0.1 or (target_player != null and cur_timer >= maxf(0.0, interval - 0.28)):
				_attack_pose_timer = 0.42
			_prev_shoot_timer = cur_timer
	elif _is_melee and _player_ref != null and is_instance_valid(_player_ref):
		if _player_ref.global_position.distance_to(_enemy.global_position) <= 290.0:
			_attack_pose_timer = 0.25

	var tex: Texture2D = TEX_STAND
	var base_scale: float = 0.21
	if _attack_pose_timer > 0.0:
		tex = _action_tex
		base_scale = _action_scale
	elif absf(dx) > 0.35:
		_run_time += delta * 7.5
		tex = TEX_RUN1 if int(floorf(_run_time)) % 2 == 0 else TEX_RUN2
		base_scale = 0.21

	_sprite.texture = tex
	var punch: float = 1.0 + _hit_flash * 0.08
	_sprite.scale = Vector2(base_scale * punch, base_scale * punch)
	if _hit_flash > 0.0:
		var boost: float = 1.0 + _hit_flash * 1.4
		_sprite.modulate = Color(boost, boost, boost, 1.0)
	else:
		_sprite.modulate = Color.WHITE


func _draw() -> void:
	if _last_hp >= _max_hp or _last_hp <= 0:
		return
	var ratio: float = clampf(float(_last_hp) / float(maxi(_max_hp, 1)), 0.0, 1.0)
	draw_rect(Rect2(-44.0, -98.0, 88.0, 12.0), Color(0.05, 0.05, 0.05, 0.95), true)
	draw_rect(Rect2(-41.0, -95.0, 82.0, 6.0), Color.WHITE, true)
	draw_rect(Rect2(-41.0, -95.0, 82.0 * ratio, 6.0), Color(0.05, 0.05, 0.05, 1.0), true)


func _on_enemy_exiting() -> void:
	if _enemy == null:
		return
	var final_hp: int = _last_hp
	if "health" in _enemy:
		final_hp = int(_enemy.get("health"))
	if final_hp > 0:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var scene_root: Node = tree.current_scene
	if scene_root == null or not is_instance_valid(scene_root) or not scene_root.is_inside_tree():
		return
	if scene_root.has_method("trigger_camera_shake"):
		scene_root.call_deferred("trigger_camera_shake", 3.5)

	var boom := Sprite2D.new()
	boom.texture = EXPLOSION_TEX
	boom.global_position = _enemy.global_position
	boom.scale = Vector2(0.16, 0.16)
	boom.z_index = 10
	boom.tree_entered.connect(func() -> void:
		var tween := boom.create_tween()
		tween.set_parallel(true)
		tween.tween_property(boom, "scale", Vector2(0.34, 0.34), 0.22)
		tween.tween_property(boom, "modulate:a", 0.0, 0.22)
		tween.chain().tween_callback(boom.queue_free)
	, CONNECT_ONE_SHOT)
	scene_root.call_deferred("add_child", boom)
