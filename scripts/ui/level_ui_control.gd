extends CanvasLayer

# UI
@onready var _main_ui: Control = $Control/MainUi
@onready var _pause_ui: Control = $Control/PauseUi

# Buttons
@onready var _pause_button: Button = $Control/MainUi/PauseButton
@onready var _resume_button: Button = $Control/PauseUi/ResumeButton
@onready var _restart_button: Button = $Control/PauseUi/RestartButton
@onready var _menu_button: Button = $Control/PauseUi/MenuButton

# Health
@onready var _health_1: TextureRect = $Control/MainUi/Health/Health1
@onready var _health_2: TextureRect = $Control/MainUi/Health/Health2
@onready var _health_3: TextureRect = $Control/MainUi/Health/Health3


@export var _menu_scene: PackedScene

var _is_paused := false
var _player: PlayerControl = null


func _ready() -> void:
	_pause_button.pressed.connect(_pause_game)
	_resume_button.pressed.connect(_resume_game)
	_restart_button.pressed.connect(_restart_scene)
	_menu_button.pressed.connect(_on_menu_button_pressed)
	
	_player = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_health_3.visible = _player.health >= 3
	_health_2.visible = _player.health >= 2
	_health_1.visible = _player.health >= 1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		get_viewport().set_input_as_handled()

	if event.is_action_pressed("game_restart"):
		_restart_scene()



func _restart_scene() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _resume_game() -> void:
	_main_ui.visible = true
	_pause_ui.visible = false

	get_tree().paused = false


func _pause_game() -> void:
	_main_ui.visible = false
	_pause_ui.visible = true

	get_tree().paused = true


func _toggle_pause() -> void:
	_is_paused = !_is_paused

	if _is_paused:
		_pause_game()
	else:
		_resume_game()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_packed(_menu_scene)
