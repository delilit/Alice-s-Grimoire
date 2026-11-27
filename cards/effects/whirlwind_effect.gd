class_name WhirlwindEffect
extends CardEffect
## «Вихрь»: мгновенно переносит всех зомби с одного лайна на другой.
## Зомби остаются на том же расстоянии от дома.


func can_apply(battle: Battle, target: Variant) -> bool:
	if not (target is Array and (target as Array).size() == 2):
		return false
	var from: int = target[0]
	var to: int = target[1]
	var board := battle.board
	return from != to and not board.is_lane_breached(from) and not board.is_lane_breached(to) \
		and not board.enemies_on_lane(from).is_empty()


func apply(battle: Battle, target: Variant) -> void:
	var to: int = target[1]
	for enemy: Enemy in battle.board.enemies_on_lane(target[0]).duplicate():
		enemy.move_to_lane(to)
