extends Node
## Глобальная шина сигналов. Системы боя общаются через неё, а не держат ссылки друг на друга.

@warning_ignore_start("unused_signal")

# Фазы и акты
signal phase_changed(phase: int)
signal act_started(act_index: int)
signal act_finished(act_index: int)
signal act_pool_empty()

# Враги
signal enemy_spawned(enemy: Node)
signal enemy_killed(enemy: Node, def: EnemyDef)
signal enemy_reached_end(lane: int)

# Лайны
signal lane_breached(lane: int)

# Куклы
signal doll_placed(doll: Node)
signal doll_died(doll: Node)

# Ресурсы
signal mana_changed(value: int, cap: int)
signal parts_changed(value: int)

# Карты
signal card_played(card: CardDef)
signal hand_changed()

@warning_ignore_restore("unused_signal")
