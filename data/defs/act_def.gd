class_name ActDef
extends Resource
## Один акт уровня: какие враги выходят и в каком порядке.

## Последовательность выхода. Лайн для каждой группы выбирается во время игры.
@export var sequence: Array[SpawnGroup] = []
## Пауза между выходами групп, секунды (случайно от x до y).
@export var spawn_interval: Vector2 = Vector2(3.0, 6.0)
## Пауза перед первым врагом, секунды.
@export var start_delay: float = 3.0


func enemy_count() -> int:
	var n := 0
	for g in sequence:
		n += g.enemies.size() * g.repeat
	return n
