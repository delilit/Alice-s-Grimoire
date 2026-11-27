class_name WindEffect
extends CardEffect
## «Ветер»: на выбранном лайне дует ветер и замедляет всех зомби на нём.
## Ветер действует на лайн: замедляются и те, кто выйдет на него, пока ветер дует.

## Множитель скорости зомби (решение на обсуждении 2026-11-25: −50%).
@export var speed_scale := 0.5
## Длительность, секунды (таблица, лист «Спелл Карты»).
@export var duration := 20.0


func can_apply(battle: Battle, target: Variant) -> bool:
	return target is int and not battle.board.is_lane_breached(target)


func apply(battle: Battle, target: Variant) -> void:
	battle.board.blow_wind(target as int, speed_scale, duration)
