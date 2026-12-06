@tool
class_name HelipadMarking
extends Node2D


@export var pad_width: float = 2200.0:
	set(value):
		pad_width = value
		queue_redraw()


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var half_w: float = pad_width * 0.5
	var ink_dark := Color(0.08, 0.08, 0.08, 0.78)
	var ink_soft := Color(0.10, 0.10, 0.10, 0.42)
	var chalk := Color(0.96, 0.96, 0.96, 0.85)

	# Rooftop perimeter railing silhouette behind arena floor
	draw_line(Vector2(-half_w, -108.0), Vector2(half_w, -108.0), ink_soft, 4.0)
	draw_line(Vector2(-half_w, -58.0), Vector2(half_w, -58.0), Color(0.10, 0.10, 0.10, 0.28), 3.0)
	var post_x: float = -half_w
	while post_x <= half_w + 1.0:
		draw_line(Vector2(post_x, 0.0), Vector2(post_x, -116.0), ink_soft, 4.0)
		post_x += 220.0

	# Helipad deck stripe along floor surface (Y = 0)
	draw_rect(Rect2(-half_w, -14.0, pad_width, 14.0), Color(0.08, 0.08, 0.08, 0.85), true)
	draw_line(Vector2(-half_w, -16.0), Vector2(half_w, -16.0), chalk, 3.0)

	# Caution dashed blocks on left and right landing ends
	for end_sign in [-1.0, 1.0]:
		var start_x: float = -half_w + 24.0 if end_sign < 0.0 else half_w - 336.0
		for i in range(6):
			var bx: float = start_x + float(i) * 52.0
			draw_rect(Rect2(bx, -12.0, 28.0, 10.0), chalk, true)

	# Central subtle architectural [ H ] landing sign
	var h_center := Vector2(0.0, -185.0)
	draw_rect(Rect2(h_center.x - 68.0, h_center.y - 68.0, 136.0, 136.0), Color(0.96, 0.96, 0.96, 0.35), true)
	draw_rect(Rect2(h_center.x - 68.0, h_center.y - 68.0, 136.0, 136.0), ink_dark, false, 5.0)
	draw_line(h_center + Vector2(-28.0, -40.0), h_center + Vector2(-28.0, 40.0), ink_dark, 12.0)
	draw_line(h_center + Vector2(28.0, -40.0), h_center + Vector2(28.0, 40.0), ink_dark, 12.0)
	draw_line(h_center + Vector2(-28.0, 0.0), h_center + Vector2(28.0, 0.0), ink_dark, 12.0)
