class_name Beam
extends Node2D
## Короткая вспышка луча: только визуал, урон уже нанесён тем, кто выстрелил.
## Используется инженером (луч на весь лайн) и боевой куклой (удар на 3 клетки).

const LIFETIME := 0.15

var length := 0.0
var color := Color(1, 0.9, 0.5)
var width := 2.0


func setup(start: Vector2, beam_length: float, beam_color: Color, beam_width: float) -> void:
	position = start
	length = beam_length
	color = beam_color
	width = beam_width


func _ready() -> void:
	z_index = 5
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME)
	tween.tween_callback(queue_free)


func _draw() -> void:
	draw_rect(Rect2(0, -width / 2.0, length, width), color)
