extends Control

@export var game_scene: PackedScene


@onready var play_button: Button = $"Play Button"
@onready var quit_button: Button = $"Quit Button"


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)

func _on_play_pressed():
	if game_scene:
		get_tree().change_scene_to_packed(game_scene)

func _on_quit_pressed():
	get_tree().quit()
