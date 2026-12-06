class_name ExplosiveBarrel
extends Area2D


const EXPLOSION_TEX: Texture2D = preload("res://Assets/Sprites/Effects/Explosion.png")
const EXPLOSION_SFX: AudioStream = preload("res://Assets/Sounds/Gameplay/Weapon/Molotov.wav")

@export var health: int = 2
@export var explosion_radius: float = 340.0
@export var enemy_damage: int = 10
@export var barrel_label: String = "TONG LEDAK"

@onready var _drum_sprite: Sprite2D = get_node_or_null("DrumSprite")
@onready var _danger_icon: Sprite2D = get_node_or_null("DangerIcon")
@onready var _label: Label = get_node_or_null("Label")
@onready var _solid_body: StaticBody2D = get_node_or_null("SolidBody")

var _exploded: bool = false


func _ready() -> void:
	add_to_group("enemy")
	if _solid_body:
		_solid_body.add_to_group("cover")
	_refresh_label()


func take_damage(amount: int = 1) -> void:
	if _exploded:
		return
	health -= amount
	_refresh_label()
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


func _detonate() -> void:
	if _exploded:
		return
	_exploded = true

	var scene_root: Node = get_tree().current_scene
	if scene_root:
		var boom := Sprite2D.new()
		boom.texture = EXPLOSION_TEX
		boom.global_position = global_position
		boom.scale = Vector2(0.35, 0.35)
		boom.z_index = 10
		scene_root.add_child(boom)
		var tween := boom.create_tween()
		tween.set_parallel(true)
		tween.tween_property(boom, "scale", Vector2(0.85, 0.85), 0.32)
		tween.tween_property(boom, "modulate:a", 0.0, 0.32)
		tween.chain().tween_callback(boom.queue_free)

		var sfx := AudioStreamPlayer2D.new()
		sfx.stream = EXPLOSION_SFX
		sfx.global_position = global_position
		sfx.volume_db = -4.0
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
		_label.text = "%s\n(%d)" % [barrel_label, maxi(health, 0)]
