class_name Board
extends Node2D
## Игровое поле: сетка лайнов и клеток. Хранит, кто где стоит, и отвечает на вопросы о поле.
## Клетка — Vector2i(столбец, лайн). Столбец 0 — у дома Алисы (слева), лайн 0 — верхний.

## Допустимое число лайнов. Конкретное число задаёт уровень.
const MIN_LANES := 5
const MAX_LANES := 7
const COLUMNS := 12
const CELL_SIZE := Vector2i(32, 30)
const NO_CELL := Vector2i(-1, -1)
## Насколько враг может выйти за правый край поля и всё ещё быть целью кукол.
const ENEMY_VISIBLE_MARGIN := 8.0

const CELL_LIGHT := preload("res://assets/placeholder/cell_light.png")
const CELL_DARK := preload("res://assets/placeholder/cell_dark.png")

const COLOR_HOVER := Color(1, 1, 1, 0.9)
const COLOR_VALID := Color(0.55, 1, 0.55, 0.35)
const COLOR_INVALID := Color(1, 0.35, 0.35, 0.35)
const COLOR_SELECTED := Color(1, 0.9, 0.3, 1)
const COLOR_BREACHED := Color(0, 0, 0, 0.55)
const COLOR_BARRIER_BROKEN := Color(0.85, 0.2, 0.25)
const COLOR_WIND := Color(0.6, 0.85, 1, 0.22)

## Клетка под курсором. NO_CELL — курсор вне поля.
var hovered_cell := NO_CELL:
	set(value):
		if hovered_cell != value:
			hovered_cell = value
			queue_redraw()
## Клетки, куда сейчас можно сходить или поставить куклу (подсвечиваются зелёным).
var valid_cells: Array[Vector2i] = []:
	set(value):
		valid_cells = value
		queue_redraw()
## Подсветить клетку под курсором красным, если туда нельзя.
var hover_invalid := false:
	set(value):
		hover_invalid = value
		queue_redraw()
## Клетка выбранной куклы (жёлтая рамка).
var selected_cell := NO_CELL:
	set(value):
		selected_cell = value
		queue_redraw()
## Отладочный оверлей (F3): занятость лайнов.
var debug_overlay := false:
	set(value):
		debug_overlay = value
		queue_redraw()

# Клетка → нода, которая её занимает (кукла или кукла, которая туда идёт).
var _occupants: Dictionary = {}
# Для каждого лайна — куклы, которых могут атаковать враги этого лайна.
# Кукла в движении числится сразу на двух лайнах.
var _lane_dolls: Array[Array] = []
var _lane_enemies: Array[Array] = []
var _breached: Array[bool] = []
# Ветер на лайне (карта «Ветер»): сколько секунд ещё дует и множитель скорости зомби.
var _wind_left: Array[float] = []
var _wind_scale: Array[float] = []


## Число лайнов на этом уровне. Меняется только через setup() при старте уровня.
var lanes := MIN_LANES


func _init() -> void:
	setup(MIN_LANES)


## Подготовить пустое поле на lane_count лайнов. Вызывается один раз при старте уровня,
## до того как на поле появятся юниты.
func setup(lane_count: int) -> void:
	assert(lane_count >= MIN_LANES and lane_count <= MAX_LANES, "Недопустимое число лайнов: %d" % lane_count)
	lanes = clampi(lane_count, MIN_LANES, MAX_LANES)
	_occupants.clear()
	_lane_dolls.clear()
	_lane_enemies.clear()
	_breached.clear()
	_wind_left.clear()
	_wind_scale.clear()
	for i in lanes:
		_lane_dolls.append([])
		_lane_enemies.append([])
		_breached.append(false)
		_wind_left.append(0.0)
		_wind_scale.append(1.0)
	queue_redraw()


func _process(_delta: float) -> void:
	# Оверлей показывает движение кукол, поэтому перерисовываем его каждый кадр.
	if debug_overlay:
		queue_redraw()


func _physics_process(delta: float) -> void:
	for lane in lanes:
		if _wind_left[lane] > 0.0:
			_wind_left[lane] = maxf(_wind_left[lane] - delta, 0.0)
			if _wind_left[lane] == 0.0:
				_wind_scale[lane] = 1.0
				queue_redraw()


# --- Координаты ---

func field_size() -> Vector2:
	return Vector2(COLUMNS * CELL_SIZE.x, lanes * CELL_SIZE.y)


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS and cell.y >= 0 and cell.y < lanes


## Центр клетки в локальных координатах поля.
func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * CELL_SIZE) + Vector2(CELL_SIZE) / 2.0


## Точка, где стоят ноги юнита в клетке (чуть выше нижней границы).
func cell_feet(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * CELL_SIZE.x + CELL_SIZE.x / 2.0, (cell.y + 1) * CELL_SIZE.y - 3)


## Нижняя линия лайна, где стоят ноги юнитов (по y, в локальных координатах).
func lane_feet_y(lane: float) -> float:
	return (lane + 1.0) * CELL_SIZE.y - 3.0


func global_to_cell(global_pos: Vector2) -> Vector2i:
	var local := to_local(global_pos)
	var cell := Vector2i(floori(local.x / CELL_SIZE.x), floori(local.y / CELL_SIZE.y))
	return cell if is_inside(cell) else NO_CELL


# --- Клетки ---

func is_free(cell: Vector2i) -> bool:
	return is_inside(cell) and not _occupants.has(cell) and not _breached[cell.y]


func get_occupant(cell: Vector2i) -> Node:
	return _occupants.get(cell)


func occupy(cell: Vector2i, node: Node) -> void:
	assert(is_free(cell), "Клетка %s уже занята" % cell)
	_occupants[cell] = node


func release(cell: Vector2i, node: Node) -> void:
	if _occupants.get(cell) == node:
		_occupants.erase(cell)


## Свободные клетки, куда можно поставить новую куклу.
func free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for lane in lanes:
		for column in COLUMNS:
			var cell := Vector2i(column, lane)
			if is_free(cell):
				result.append(cell)
	return result


# --- Лайны ---

func register_doll(doll: Node, lane: int) -> void:
	if not _lane_dolls[lane].has(doll):
		_lane_dolls[lane].append(doll)


func unregister_doll(doll: Node, lane: int) -> void:
	_lane_dolls[lane].erase(doll)


func unregister_doll_everywhere(doll: Node) -> void:
	for lane in lanes:
		_lane_dolls[lane].erase(doll)


func dolls_on_lane(lane: int) -> Array:
	return _lane_dolls[lane]


## Все куклы на поле (каждая один раз).
func all_dolls() -> Array[Node]:
	var result: Array[Node] = []
	for node: Node in _occupants.values():
		if not result.has(node):
			result.append(node)
	return result


func register_enemy(enemy: Node, lane: int) -> void:
	if not _lane_enemies[lane].has(enemy):
		_lane_enemies[lane].append(enemy)


func unregister_enemy(enemy: Node, lane: int) -> void:
	_lane_enemies[lane].erase(enemy)


func enemies_on_lane(lane: int) -> Array:
	return _lane_enemies[lane]


## Сколько живых врагов на всём поле (включая тех, что ещё не вошли на поле справа).
func enemy_count() -> int:
	var n := 0
	for lane in lanes:
		n += _lane_enemies[lane].size()
	return n


## Суммарный вес врагов на лайне.
func enemy_weight_on_lane(lane: int) -> float:
	var sum := 0.0
	for enemy: Enemy in _lane_enemies[lane]:
		sum += enemy.def.weight
	return sum


## Враги на лайне, стоящие правее from_x не дальше чем на max_dist (INF — до конца поля).
## Отсортированы от ближнего к дальнему. Враги, которые ещё не вошли на поле, не считаются.
func enemies_ahead(lane: int, from_x: float, max_dist: float = INF) -> Array[Node2D]:
	var result: Array[Node2D] = []
	var limit := minf(from_x + max_dist, field_size().x + ENEMY_VISIBLE_MARGIN)
	for enemy: Node2D in _lane_enemies[lane]:
		if enemy.position.x >= from_x - CELL_SIZE.x * 0.25 and enemy.position.x <= limit:
			result.append(enemy)
	result.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
	return result


## Откуда выходят враги (x в координатах поля): чуть правее последней клетки.
func enemy_spawn_x() -> float:
	return field_size().x + CELL_SIZE.x * 0.5


## Ветер на лайне: зомби идут медленнее (speed_scale) ещё seconds секунд.
func blow_wind(lane: int, speed_scale: float, seconds: float) -> void:
	_wind_scale[lane] = speed_scale
	_wind_left[lane] = maxf(_wind_left[lane], seconds)
	queue_redraw()


## Множитель скорости зомби на лайне (1 — без ветра).
func lane_speed_scale(lane: int) -> float:
	return _wind_scale[lane]


## Номер лайна по точке в глобальных координатах (только по высоте). -1 — вне поля.
func global_to_lane(global_pos: Vector2) -> int:
	var local := to_local(global_pos)
	if local.y < 0.0 or local.x < 0.0 or local.x > field_size().x + CELL_SIZE.x:
		return -1
	var lane := floori(local.y / CELL_SIZE.y)
	return lane if lane < lanes else -1


func is_lane_breached(lane: int) -> bool:
	return _breached[lane]


func set_lane_breached(lane: int) -> void:
	_breached[lane] = true
	queue_redraw()


## Можно ли пройти по столбцу из лайна from в лайн to: все лайны по пути целы, целевая клетка свободна.
func can_travel(column: int, from_lane: int, to_lane: int) -> bool:
	if from_lane == to_lane or not is_free(Vector2i(column, to_lane)):
		return false
	var step := signi(to_lane - from_lane)
	var lane := from_lane + step
	while lane != to_lane + step:
		if _breached[lane]:
			return false
		lane += step
	return true


## Клетки в столбце, куда кукла из клетки from может уйти.
func travel_targets(from: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for lane in lanes:
		if can_travel(from.x, from.y, lane):
			result.append(Vector2i(from.x, lane))
	return result


# --- Отрисовка ---

func _draw() -> void:
	for lane in lanes:
		for column in COLUMNS:
			var tex := CELL_LIGHT if (lane + column) % 2 == 0 else CELL_DARK
			draw_texture(tex, Vector2(column * CELL_SIZE.x, lane * CELL_SIZE.y))
		if _breached[lane]:
			_draw_breached(lane)
		elif _wind_left[lane] > 0.0:
			draw_rect(Rect2(0, lane * CELL_SIZE.y, field_size().x, CELL_SIZE.y), COLOR_WIND)

	for cell in valid_cells:
		draw_rect(_cell_rect(cell), COLOR_VALID)

	if is_inside(hovered_cell):
		if hover_invalid:
			draw_rect(_cell_rect(hovered_cell), COLOR_INVALID)
		draw_rect(_cell_rect(hovered_cell).grow(-0.5), COLOR_HOVER, false, 1.0)

	if is_inside(selected_cell):
		draw_rect(_cell_rect(selected_cell).grow(-0.5), COLOR_SELECTED, false, 1.0)

	if debug_overlay:
		_draw_debug()


## Пробитый лайн: затемнение, косые полосы и красный разлом барьера у дома.
func _draw_breached(lane: int) -> void:
	var top := lane * CELL_SIZE.y
	var rect := Rect2(0, top, field_size().x, CELL_SIZE.y)
	draw_rect(rect, COLOR_BREACHED)
	var x := 0.0
	while x + CELL_SIZE.y <= rect.size.x:
		draw_line(Vector2(x, top + CELL_SIZE.y), Vector2(x + CELL_SIZE.y, top), Color(0, 0, 0, 0.35), 2.0)
		x += 12.0
	draw_rect(Rect2(0, top + 1, 3, CELL_SIZE.y - 2), COLOR_BARRIER_BROKEN)


func _draw_debug() -> void:
	var font := ThemeDB.fallback_font
	for lane in lanes:
		var y := lane * CELL_SIZE.y
		draw_string(font, Vector2(-14, y + 18), str(lane), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.YELLOW)
		var text := "к:%d в:%d" % [_lane_dolls[lane].size(), _lane_enemies[lane].size()]
		draw_string(font, Vector2(field_size().x + 2, y + 18), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.YELLOW)
		# Метка на каждой кукле, которая числится на этом лайне.
		for doll: Node2D in _lane_dolls[lane]:
			var mark := Rect2(doll.position.x - 3, y + 2, 6, 4)
			draw_rect(mark, Color.ORANGE if _lane_count(doll) > 1 else Color.YELLOW)
	for cell: Vector2i in _occupants:
		draw_rect(_cell_rect(cell).grow(-3), Color(0.3, 0.6, 1, 0.8), false, 1.0)


func _lane_count(doll: Node) -> int:
	var n := 0
	for lane in lanes:
		if _lane_dolls[lane].has(doll):
			n += 1
	return n


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell * CELL_SIZE), Vector2(CELL_SIZE))
