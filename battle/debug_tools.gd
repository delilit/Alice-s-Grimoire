class_name DebugTools
extends Node
## Песочница для проверки боя. Работает только в отладочной сборке (запуск из редактора).
##   1–4 — выпустить врага на лайн под курсором (или на случайный):
##         1 хилый зомби, 2 танк, 3 призыватель, 4 берсерк
##   P   — +50 деталей
##   K   — убить всех врагов
##   N   — закончить акт: очистить очередь врагов и убить всех на поле
##   B   — пробить лайн под курсором
##   F9 / F10 — сразу победа / поражение (проверка итоговых экранов)

const ENEMIES: Array[EnemyDef] = [
	preload("res://data/enemies/zombie_warrior.tres"),
	preload("res://data/enemies/zombie_tank.tres"),
	preload("res://data/enemies/zombie_summoner.tres"),
	preload("res://data/enemies/zombie_berserker.tres"),
]

@onready var _battle: Battle = owner


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_spawn(ENEMIES[key.keycode - KEY_1])
		KEY_P:
			_battle.parts.add(50)
		KEY_K:
			_kill_all()
		KEY_N:
			if _battle.phase == Battle.Phase.ACT:
				_battle.director.stop()
				_kill_all()
		KEY_B:
			var cell := _battle.board.global_to_cell(_battle.board.get_global_mouse_position())
			if cell != Board.NO_CELL:
				_battle.barrier.breach(cell.y)
		KEY_F9:
			_battle.finish(true)
		KEY_F10:
			_battle.finish(false)
		_:
			return
	get_viewport().set_input_as_handled()


func _kill_all() -> void:
	for lane in _battle.board.lanes:
		for enemy: Enemy in _battle.board.enemies_on_lane(lane).duplicate():
			enemy.take_damage(INF)


func _spawn(def: EnemyDef) -> void:
	var board := _battle.board
	var cell := board.global_to_cell(board.get_global_mouse_position())
	var lane := cell.y if cell != Board.NO_CELL else randi() % board.lanes
	if board.is_lane_breached(lane):
		return
	_battle.spawn_enemy(def, lane)
