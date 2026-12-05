extends Camera2D


const START_POS_SMOOTH_FRAME = 1

var _frame_delay := 0


func _process(delta: float) -> void:
	if _frame_delay >= START_POS_SMOOTH_FRAME:
		position_smoothing_enabled = true
		return
	
	_frame_delay += 1
