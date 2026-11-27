class_name Attacker
extends Node
## Перезарядка атаки. Сам не ищет цели и не бьёт:
## юнит спрашивает is_ready(), атакует и вызывает restart().
## Первая атака случается через полный интервал после того, как цель появилась,
## поэтому время убийства совпадает с расчётом TTK в таблице баланса.

var interval := 1.0
## Множитель скорости времени: замедление и прочие эффекты (1 — обычная скорость).
var speed_scale := 1.0

var _left := 0.0
var _has_target := false


func setup(attack_interval: float) -> void:
	interval = attack_interval
	_left = attack_interval


## Сообщить, есть ли сейчас цель. Без цели перезарядка сбрасывается к полной.
func set_has_target(value: bool) -> void:
	if value and not _has_target:
		_left = interval
	_has_target = value


func is_ready() -> bool:
	return _has_target and _left <= 0.0


func restart() -> void:
	_left += interval


func _physics_process(delta: float) -> void:
	if _has_target:
		_left -= delta * speed_scale
