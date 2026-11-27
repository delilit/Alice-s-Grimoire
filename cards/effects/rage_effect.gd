class_name RageEffect
extends CardEffect
## «Ярость»: выбранная кукла какое-то время наносит больше урона.
## Повторная ярость на ту же куклу не складывается, а обновляет длительность.

## Множитель урона (таблица, лист «Спелл Карты»: 1.5×).
@export var damage_mult := 1.5
## Длительность, секунды (решение на обсуждении 2026-11-25).
@export var duration := 15.0


func can_apply(_battle: Battle, target: Variant) -> bool:
	return is_live_doll(target) and (target as Doll).def.can_attack()


func apply(_battle: Battle, target: Variant) -> void:
	(target as Doll).apply_rage(damage_mult, duration)
