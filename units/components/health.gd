class_name Health
extends Node
## Здоровье юнита. Щит (карта «Щит») поглощает урон раньше здоровья.

signal damaged(amount: float)
signal healed(amount: float)
signal died
## Изменилось что угодно: здоровье или щит (для полоски HP).
signal changed

var max_hp := 1.0
var hp := 1.0
var shield := 0.0
var is_dead := false


func setup(max_value: float) -> void:
	max_hp = max_value
	hp = max_value
	shield = 0.0
	is_dead = false


func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var absorbed := minf(shield, amount)
	shield -= absorbed
	hp = maxf(hp - (amount - absorbed), 0.0)
	damaged.emit(amount)
	changed.emit()
	if hp <= 0.0:
		is_dead = true
		died.emit()


func heal_full() -> void:
	if is_dead:
		return
	var amount := max_hp - hp
	hp = max_hp
	healed.emit(amount)
	changed.emit()


func add_shield(amount: float) -> void:
	shield += amount
	changed.emit()


func ratio() -> float:
	return hp / max_hp if max_hp > 0.0 else 0.0
