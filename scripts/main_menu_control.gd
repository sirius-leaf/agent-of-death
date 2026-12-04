extends Control

@export var _game_scene: PackedScene


@onready var _play_button: Button = $"PlayButton"
@onready var _quit_button: Button = $"QuitButton"


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)

func _on_play_pressed() -> void:
	if _game_scene:
		get_tree().change_scene_to_packed(_game_scene)

func _on_quit_pressed() -> void:
	get_tree().quit()
