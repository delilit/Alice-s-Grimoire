class_name LaneMover
extends Node
## Перемещение куклы вверх-вниз по своему столбцу.
## Кукла идёт лайн за лайном. Пока она пересекает границу двух лайнов, она числится на обоих.
## Целевая клетка бронируется сразу, исходная освобождается по прибытии.
## Если лайн впереди пробили, пока кукла идёт, она поворачивает назад в свою клетку.
## Если пробит и обратный путь, кукла гибнет: стоять ей негде.

signal move_started(target_lane: int)
signal move_finished(lane: int)

var is_moving := false

var _doll: Doll
var _target_lane := -1
var _from_lane := -1   # лайн, с которого идёт текущий шаг
var _to_lane := -1     # лайн, на который идёт текущий шаг
var _step_progress := 0.0
var _stunned_left := 0.0


func _ready() -> void:
	_doll = get_parent() as Doll
	assert(_doll != null, "LaneMover должен быть дочерним узлом Doll")


## Запретить начинать движение на seconds секунд (после получения урона, Э2).
func stun(seconds: float) -> void:
	_stunned_left = maxf(_stunned_left, seconds)


func is_stunned() -> bool:
	return _stunned_left > 0.0


func can_move_to(target_lane: int) -> bool:
	if is_moving or is_stunned() or not _doll.def.can_move():
		return false
	return _doll.board.can_travel(_doll.cell.x, _doll.cell.y, target_lane)


## Время пути до лайна в секундах.
func travel_time(target_lane: int) -> float:
	if not _doll.def.can_move():
		return INF
	return absi(target_lane - _doll.cell.y) / _doll.def.lane_speed


func move_to(target_lane: int) -> bool:
	if not can_move_to(target_lane):
		return false
	is_moving = true
	_target_lane = target_lane
	_doll.board.occupy(Vector2i(_doll.cell.x, target_lane), _doll)
	_begin_step(_doll.cell.y)
	move_started.emit(target_lane)
	return true


## Прервать движение (кукла погибла по дороге): снять бронь целевой клетки.
func cancel() -> void:
	if not is_moving:
		return
	_doll.board.release(Vector2i(_doll.cell.x, _target_lane), _doll)
	is_moving = false
	_target_lane = -1


func _physics_process(delta: float) -> void:
	if _stunned_left > 0.0:
		_stunned_left = maxf(_stunned_left - delta, 0.0)
	if not is_moving:
		return

	_step_progress += delta * _doll.def.lane_speed
	var t := minf(_step_progress, 1.0)
	_doll.position.y = _doll.board.lane_feet_y(lerpf(_from_lane, _to_lane, t))
	if _step_progress < 1.0:
		return

	# Шаг закончен: кукла полностью на новом лайне.
	_doll.board.unregister_doll(_doll, _from_lane)
	if _to_lane == _target_lane:
		_finish()
	else:
		_begin_step(_to_lane)


func _begin_step(from_lane: int) -> void:
	var home := _doll.cell
	if _target_lane != home.y and _is_blocked_ahead(from_lane):
		_doll.board.release(Vector2i(home.x, _target_lane), _doll)
		_target_lane = home.y
	if from_lane == _target_lane:
		_finish()
		return
	if _is_blocked_ahead(from_lane):
		_doll.take_damage(INF)
		return
	_from_lane = from_lane
	_to_lane = from_lane + signi(_target_lane - from_lane)
	_step_progress = 0.0
	_doll.board.register_doll(_doll, _to_lane)


func _is_blocked_ahead(from_lane: int) -> bool:
	return _doll.board.is_lane_breached(from_lane + signi(_target_lane - from_lane))


func _finish() -> void:
	var old_cell := _doll.cell
	if _target_lane != old_cell.y:
		_doll.board.release(old_cell, _doll)
	_doll.cell = Vector2i(old_cell.x, _target_lane)
	_doll.position = _doll.board.cell_feet(_doll.cell)
	is_moving = false
	_target_lane = -1
	move_finished.emit(_doll.cell.y)
