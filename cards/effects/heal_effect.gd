class_name HealEffect
extends CardEffect
## «Лечение»: полностью лечит выбранную куклу.


func can_apply(_battle: Battle, target: Variant) -> bool:
	return is_live_doll(target)


func apply(_battle: Battle, target: Variant) -> void:
	(target as Doll).health.heal_full()
