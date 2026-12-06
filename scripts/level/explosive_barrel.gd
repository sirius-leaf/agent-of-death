class_name ExplosiveBarrel
extends Area2D


const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")
const EXPLOSION_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/Molotov.wav")
const HIT_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/EnemyHit/punch-light-2.wav")

@export var health: int = 2
@export var explosion_radius: float = 340.0
@export var enemy_damage: int = 10
@export var barrel_label: String = ""
@export var show_label: bool = false

@onready var _drum_sprite: Sprite2D = get_node_or_null("DrumSprite")
@onready var _danger_icon: Sprite2D = get_node_or_null("DangerIcon")
@onready var _label: Label = get_node_or_null("Label")
@onready var _solid_body: StaticBody2D = get_node_or_null("SolidBody")

var _max_hp: int = 2
var _exploded: bool = false
var _anim_time: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	_max_hp = maxi(health, 1)
	if _solid_body:
		_solid_body.add_to_group("cover")
	_refresh_label()
	queue_redraw()


func _process(delta: float) -> void:
	_anim_time += delta
	if _danger_icon:
		var pulse: float = 0.125 + 0.014 * sin(_anim_time * 6.0)
		_danger_icon.scale = Vector2(pulse, pulse)
	queue_redraw()


func _draw() -> void:
	var pulse_alpha: float = 0.65 + 0.30 * sin(_anim_time * 6.0)
	draw_arc(Vector2(0.0, -14.0), 22.0, 0.0, TAU, 20, Color(0.06, 0.06, 0.06, pulse_alpha), 3.0, true)
	if health < _max_hp and health > 0:
		var ratio: float = clampf(float(health) / float(_max_hp), 0.0, 1.0)
		draw_rect(Rect2(-34.0, -76.0, 68.0, 9.0), Color(0.05, 0.05, 0.05, 0.94), true)
		draw_rect(Rect2(-31.0, -73.0, 62.0, 3.5), Color.WHITE, true)
		draw_rect(Rect2(-31.0, -73.0, 62.0 * ratio, 3.5), Color(0.08, 0.08, 0.08, 1.0), true)


func take_damage(amount: int = 1) -> void:
	if _exploded:
		return
	health -= amount
	_refresh_label()
	queue_redraw()
	if _drum_sprite:
		_drum_sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
		var tween := create_tween()
		tween.tween_property(_drum_sprite, "modulate", Color.WHITE, 0.12)
	if _danger_icon:
		_danger_icon.modulate = Color(2.2, 2.2, 2.2, 1.0)
		var icon_tween := create_tween()
		icon_tween.tween_property(_danger_icon, "modulate", Color.WHITE, 0.12)
	if health <= 0:
		_detonate()
	else:
		var scene_root: Node = get_tree().current_scene
		if scene_root:
			var hsfx := AudioStreamPlayer2D.new()
			hsfx.stream = HIT_SFX
			hsfx.global_position = global_position
			hsfx.volume_db = -9.0
			hsfx.pitch_scale = 1.35
			hsfx.finished.connect(hsfx.queue_free)
			scene_root.add_child(hsfx)
			hsfx.play()


func _detonate() -> void:
	if _exploded:
		return
	_exploded = true

	var scene_root: Node = get_tree().current_scene
	if scene_root:
		if scene_root.has_method("trigger_camera_shake"):
			scene_root.trigger_camera_shake(14.0)

		var boom := Sprite2D.new()
		boom.texture = EXPLOSION_TEX
		boom.global_position = global_position
		boom.scale = Vector2(0.35, 0.35)
		boom.z_index = 10
		scene_root.add_child(boom)
		var tween := boom.create_tween()
		tween.set_parallel(true)
		tween.tween_property(boom, "scale", Vector2(0.88, 0.88), 0.32)
		tween.tween_property(boom, "modulate:a", 0.0, 0.32)
		tween.chain().tween_callback(boom.queue_free)

		for i in range(8):
			var ray := Line2D.new()
			var ang: float = float(i) * (TAU / 8.0) + randf_range(-0.18, 0.18)
			var dir := Vector2(cos(ang), sin(ang))
			ray.points = PackedVector2Array([dir * 24.0, dir * 135.0])
			ray.width = 4.5
			ray.default_color = Color(0.06, 0.06, 0.06, 0.92)
			ray.global_position = global_position
			ray.z_index = 11
			scene_root.add_child(ray)
			var r_tw := ray.create_tween()
			r_tw.set_parallel(true)
			r_tw.tween_property(ray, "scale", Vector2(1.45, 1.45), 0.24)
			r_tw.tween_property(ray, "modulate:a", 0.0, 0.24)
			r_tw.chain().tween_callback(ray.queue_free)

		var sfx := AudioStreamPlayer2D.new()
		sfx.stream = EXPLOSION_SFX
		sfx.global_position = global_position
		sfx.volume_db = -3.5
		sfx.finished.connect(sfx.queue_free)
		scene_root.add_child(sfx)
		sfx.play()

	for target in get_tree().get_nodes_in_group("enemy"):
		if target == self or not is_instance_valid(target):
			continue
		if target is Node2D and (target as Node2D).global_position.distance_to(global_position) <= explosion_radius:
			if target.has_method("take_damage"):
				target.take_damage(enemy_damage)

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player and is_instance_valid(player) and player.global_position.distance_to(global_position) <= explosion_radius * 0.72:
		var pm: Node = get_node_or_null("/root/PlayerAdaptManager")
		var adapted: bool = pm != null and pm.has_method("is_adapt_to_hazard") and bool(pm.is_adapt_to_hazard(PlayerAdapt.HazardTypes.EXPLOSION))
		if not adapted and player.has_method("take_damage"):
			player.take_damage(PlayerAdapt.HazardTypes.EXPLOSION)

	queue_free()


func _refresh_label() -> void:
	if _label:
		_label.visible = show_label and not barrel_label.is_empty()
		if _label.visible:
			_label.text = barrel_label
