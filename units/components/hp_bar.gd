class_name HpBar
extends Node2D
## Полоска здоровья над юнитом. Видна, только если юнит ранен или у него есть щит.

const WIDTH := 20.0
const HEIGHT := 2.0

var health: Health


## Привязать к здоровью юнита. Вызывается из _ready() юнита, когда Health уже готов.
func bind(unit_health: Health) -> void:
	health = unit_health
	health.changed.connect(queue_redraw)


func _draw() -> void:
	if health == null or (health.hp >= health.max_hp and health.shield <= 0.0):
		return
	var left := -WIDTH / 2.0
	draw_rect(Rect2(left - 1, -1, WIDTH + 2, HEIGHT + 2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(left, 0, WIDTH * health.ratio(), HEIGHT), Color(0.85, 0.2, 0.2))
	if health.shield > 0.0:
		var shield_w := WIDTH * minf(health.shield / health.max_hp, 1.0)
		draw_rect(Rect2(left, -2, shield_w, 1), Color(0.5, 0.8, 1.0))
