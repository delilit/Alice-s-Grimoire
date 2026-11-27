class_name Director
extends Node
## Выпускает врагов акта.
## Берёт последовательность групп из ActDef и выпускает их по одной через случайные паузы.
## Группа из нескольких врагов — пакет: все выходят на один лайн друг за другом.
## Лайн выбирается так, чтобы враги расходились равномерно.
## В пул можно вернуть врагов: они выйдут в конце очереди.

## Насколько враги пакета отстают друг от друга при выходе, в клетках.
const PACKET_SPACING_CELLS := 0.75

var _battle: Battle
var _board: Board
var _act: ActDef
## Очередь выхода. Каждый элемент — пакет: {"enemies": Array[EnemyDef], "pause": float}.
var _queue: Array[Dictionary] = []
var _wait := 0.0
var _running := false


func setup(battle: Battle, board: Board) -> void:
	_battle = battle
	_board = board


## Начать выпуск врагов акта.
func start(act: ActDef) -> void:
	_act = act
	_queue.clear()
	for group in act.sequence:
		for i in group.repeat:
			_queue.append({
				"enemies": group.enemies,
				"pause": group.pause_before if i == 0 else 0.0,
			})
	_running = true
	_wait = act.start_delay + (_queue[0].pause as float if not _queue.is_empty() else 0.0)


## Остановить выпуск и очистить очередь (конец уровня, отладка).
func stop() -> void:
	_running = false
	_queue.clear()


## Вернуть врага в пул: он выйдет снова, когда до него дойдёт очередь.
func return_to_pool(def: EnemyDef) -> void:
	if _queue.is_empty() and _act != null:
		_wait = randf_range(_act.spawn_interval.x, _act.spawn_interval.y)
	var enemies: Array[EnemyDef] = [def]
	_queue.append({"enemies": enemies, "pause": 0.0})


## Все враги акта уже вышли (или акт не идёт).
func is_pool_empty() -> bool:
	return _queue.is_empty()


## Сколько врагов ещё не вышло.
func pending_count() -> int:
	var n := 0
	for packet in _queue:
		n += (packet.enemies as Array).size()
	return n


func _physics_process(delta: float) -> void:
	if not _running or _queue.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var lane := _pick_lane()
	if lane < 0:
		return  # открытых лайнов нет: ждём, исход решит барьер
	var packet: Dictionary = _queue.pop_front()
	_spawn_packet(packet.enemies, lane)
	if _queue.is_empty():
		Events.act_pool_empty.emit()
	else:
		var interval := _act.spawn_interval
		_wait = randf_range(interval.x, interval.y) + (_queue[0].pause as float)


func _spawn_packet(enemies: Array, lane: int) -> void:
	for i in enemies.size():
		var x := _board.enemy_spawn_x() + i * PACKET_SPACING_CELLS * Board.CELL_SIZE.x
		_battle.spawn_enemy(enemies[i], lane, x)


## Случайный лайн с шансом 1 / (1 + вес врагов на лайне). Пробитые лайны не участвуют.
## -1 — открытых лайнов нет.
func _pick_lane() -> int:
	var lanes: Array[int] = []
	var chances: Array[float] = []
	var total := 0.0
	for lane in _board.lanes:
		if _board.is_lane_breached(lane):
			continue
		var chance := 1.0 / (1.0 + _board.enemy_weight_on_lane(lane))
		lanes.append(lane)
		chances.append(chance)
		total += chance
	if lanes.is_empty():
		return -1
	var roll := randf() * total
	for i in lanes.size():
		roll -= chances[i]
		if roll <= 0.0:
			return lanes[i]
	return lanes.back()
