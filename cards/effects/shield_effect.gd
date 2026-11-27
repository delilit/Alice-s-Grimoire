class_name ShieldEffect
extends CardEffect
## «Щит»: даёт кукле щит размером с долю её максимального здоровья.

## Размер щита в долях максимального HP куклы (таблица, лист «Спелл Карты»: 1×).
@export var hp_ratio := 1.0


func can_apply(_battle: Battle, target: Variant) -> bool:
	return is_live_doll(target)


func apply(_battle: Battle, target: Variant) -> void:
	var health := (target as Doll).health
	health.add_shield(health.max_hp * hp_ratio)
