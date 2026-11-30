extends Control

var kind := ""
var ink := Color.WHITE

func setup(id: String, color: Color) -> void:
	kind = id
	ink = color
	custom_minimum_size = Vector2(34, 25)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	match kind:
		"account":
			draw_rect(Rect2(2,4,28,17),ink,false,1.8,true)
			draw_line(Vector2(3,9),Vector2(30,9),ink,2,true)
			draw_line(Vector2(7,16),Vector2(13,16),ink,1.7,true)
		"witness":
			draw_polyline(PackedVector2Array([Vector2(1,13),Vector2(7,8),Vector2(12,6),Vector2(17,5),Vector2(23,7),Vector2(31,13),Vector2(24,18),Vector2(17,20),Vector2(11,19),Vector2(6,17),Vector2(1,13)]),ink,1.7,true)
			draw_circle(Vector2(16,12.5),4,ink,true,-1,true)
		"document":
			draw_rect(Rect2(8,2,16,21),ink,false,1.6,true)
			for i in 3:
				draw_line(Vector2(11,7+4*i),Vector2(21,7+4*i),ink,1.3,true)
		_:
			draw_circle(Vector2(13,10),6.8,ink,false,1.7,true)
			draw_line(Vector2(18,16),Vector2(25,23),ink,2.6,true)
