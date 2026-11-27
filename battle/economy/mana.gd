class_name Mana
extends Node
## Мана для спелл-карт. Капает за убийства, не больше капа.
## Правила временные: мана «в разработке» до этапа Э8.

var value := 0
var cap := 0

var _per_weight := 0.0


func setup(level: LevelDef) -> void:
	cap = level.mana_cap
	_per_weight = level.mana_per_weight
	_set_value(level.start_mana)
	Events.enemy_killed.connect(_on_enemy_killed)


func can_afford(cost: int) -> bool:
	return value >= cost


func try_spend(cost: int) -> bool:
	if not can_afford(cost):
		return false
	_set_value(value - cost)
	return true


func add(amount: int) -> void:
	_set_value(value + amount)


func _set_value(v: int) -> void:
	value = clampi(v, 0, cap)
	Events.mana_changed.emit(value, cap)


func _on_enemy_killed(_enemy: Node, def: EnemyDef) -> void:
	add(roundi(def.weight * _per_weight))
