class_name TimeStopEffect
extends CardEffect
## «Остановка времени»: время стоит, пока игрок не нажмёт «Продолжить».
## В это время кукол можно переставить в любые свободные клетки, атаки не работают.


func can_apply(battle: Battle, _target: Variant) -> bool:
	return not battle.time_stopped


func apply(battle: Battle, _target: Variant) -> void:
	battle.stop_time()
