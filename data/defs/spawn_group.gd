class_name SpawnGroup
extends Resource
## Одна запись в последовательности выхода врагов.
## Если врагов в группе несколько, это пакет: они выходят вместе на один лайн.

@export var enemies: Array[EnemyDef] = []
## Сколько раз подряд выпустить эту группу.
@export var repeat: int = 1
## Дополнительная пауза перед первым выходом этой группы, секунды.
## Нужна, чтобы дать игроку передышку перед новой волной.
@export var pause_before: float = 0.0


func total_weight() -> float:
	var sum := 0.0
	for e in enemies:
		sum += e.weight
	return sum * repeat
