class_name PlayerAdapt
extends Node


enum HazardTypes {
	ARROW,
	FIRE,
	ELECTRIC,
	GAS,
	EXPLOSION,
	PIERCE,
}

const MIN_HAZARD_HIT: int = 2

var _adaptation_status: Dictionary = {}


func add_adaptation_status(type: HazardTypes) -> void:
	if _adaptation_status.has(type):
		_adaptation_status[type] += 1
	else:
		_adaptation_status[type] = 1


func remove_adaptation_status(type: HazardTypes) -> void:
	_adaptation_status.erase(type)


func is_adapt_to_hazard(type: HazardTypes) -> bool:
	if _adaptation_status.has(type) and _adaptation_status[type] >= MIN_HAZARD_HIT:
		return true
	else:
		return false
