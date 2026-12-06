class_name PlayerAdapt
extends Node


enum HazardTypes {
	ARROW,
	FIRE,
	ELECTRIC,
	GAS,
	EXPLOSION,
	PIERCE,
	COMBUSTION,
	PLASMA,
	CRESCENT,
	ION,
	CREMATION,
}

const MIN_HAZARD_HIT: int = 2
const MERGE_RECIPE_ORDER: Array = [
	HazardTypes.COMBUSTION,
	HazardTypes.PLASMA,
	HazardTypes.CRESCENT,
	HazardTypes.ION,
	HazardTypes.CREMATION,
]

# merged ability currently have no combat effect.
const MERGE_RECIPES: Dictionary = {
	# Ledakan
	HazardTypes.COMBUSTION: [HazardTypes.GAS, HazardTypes.FIRE],
	# Plasma
	HazardTypes.PLASMA: [HazardTypes.FIRE, HazardTypes.ELECTRIC],
	# Boomerang
	HazardTypes.CRESCENT: [HazardTypes.ARROW, HazardTypes.PIERCE],
	# Kabut statis
	HazardTypes.ION: [HazardTypes.GAS, HazardTypes.ELECTRIC],
	# Dinding api
	HazardTypes.CREMATION: [HazardTypes.FIRE, HazardTypes.ARROW],
}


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


func can_merge(result: HazardTypes) -> bool:
	if not MERGE_RECIPES.has(result):
		return false
	if is_adapt_to_hazard(result):
		return false
	var pair: Array = MERGE_RECIPES[result]
	return is_adapt_to_hazard(pair[0]) and is_adapt_to_hazard(pair[1])


func merge_ability(result: HazardTypes) -> bool:
	if not can_merge(result):
		return false
	var pair: Array = MERGE_RECIPES[result]
	remove_adaptation_status(pair[0])
	remove_adaptation_status(pair[1])
	_adaptation_status[result] = MIN_HAZARD_HIT
	return true
