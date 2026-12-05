extends Area2D


@export var _hazard_type: PlayerAdapt.HazardTypes

var _player_adapt_manager: PlayerAdapt


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	
	_player_adapt_manager = PlayerAdaptManager


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_adapt_manager.add_adaptation_status(_hazard_type)
		
		if !_player_adapt_manager.is_adapt_to_hazard(_hazard_type):
			body.take_damage()
