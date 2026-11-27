class_name BattleInput
extends Node
## Разбирает клики мыши по полю. Держит текущий режим выбора:
##   ЛКМ по кнопке куклы, затем по клетке — поставить куклу (только в подготовке).
##   ЛКМ по кукле, затем по клетке в её столбце — отправить на другой лайн (во время акта).
##   В подготовке и при остановке времени выбранную куклу можно переставить
##   в любую свободную клетку.
##   ЛКМ по карте в руке, затем по цели — сыграть карту (кукла, враг, лайн или два лайна).
##   ПКМ или Esc — отменить выбор. F3 — отладочный оверлей.

enum Mode { IDLE, PLACING, DOLL_SELECTED, CARD_TARGET }

const DOLL_SCENE := preload("res://units/dolls/doll.tscn")
## Как далеко по горизонтали от врага можно промахнуться мышью, выбирая его целью.
const ENEMY_PICK_RADIUS := 14.0

var mode := Mode.IDLE

var _battle: Battle
var _board: Board
var _panel: DollPanel
var _hand: HandView
var _placing_def: DollDef
var _selected_doll: Doll
var _card_index := -1
## Для карты на два лайна: первый выбранный лайн (откуда). -1 — ещё не выбран.
var _pair_from := -1
var _targeted_enemy: Enemy


func setup(battle: Battle, panel: DollPanel, hand: HandView) -> void:
	_battle = battle
	_board = battle.board
	_panel = panel
	_hand = hand
	_panel.doll_chosen.connect(_on_doll_chosen)
	_hand.card_chosen.connect(_on_card_chosen)
	_hand.cancel_requested.connect(cancel)
	Events.hand_changed.connect(_on_hand_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_on_left_click()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and mode != Mode.IDLE:
		cancel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_board.debug_overlay = not _board.debug_overlay


func _physics_process(_delta: float) -> void:
	# Подсветка целей меняется, пока кукла идёт и враги двигаются, поэтому обновляем её постоянно.
	match mode:
		Mode.DOLL_SELECTED:
			if not is_instance_valid(_selected_doll):
				cancel()
			else:
				_update_hover()
		Mode.CARD_TARGET:
			_update_hover()


## Сбросить выбор и вернуться в обычный режим.
func cancel() -> void:
	if is_instance_valid(_selected_doll):
		_selected_doll.is_selected = false
	_selected_doll = null
	_placing_def = null
	_card_index = -1
	_pair_from = -1
	_set_targeted_enemy(null)
	mode = Mode.IDLE
	_panel.clear_selection()
	_hand.selected = -1
	_board.selected_cell = Board.NO_CELL
	_board.valid_cells = []
	_update_hover()


# --- Куклы ---

func _on_doll_chosen(def: DollDef) -> void:
	cancel()
	if not _battle.can_build() or not _battle.parts.can_afford(def.cost):
		return
	_placing_def = def
	mode = Mode.PLACING
	_panel.clear_selection()
	_panel.get_child(_battle.level.available_dolls.find(def)).set_pressed_no_signal(true)
	_board.valid_cells = _board.free_cells()
	_update_hover()


func _on_left_click() -> void:
	var mouse := _board.get_global_mouse_position()
	var cell := _board.global_to_cell(mouse)
	match mode:
		Mode.PLACING:
			_try_place(cell)
		Mode.DOLL_SELECTED:
			_try_move_or_reselect(cell)
		Mode.CARD_TARGET:
			_try_play_card(mouse)
		Mode.IDLE:
			_try_select(cell)


func _try_place(cell: Vector2i) -> void:
	if not _board.is_free(cell):
		cancel()
		return
	if not _battle.can_build() or not _battle.parts.try_spend(_placing_def.cost):
		cancel()
		return
	var doll: Doll = DOLL_SCENE.instantiate()
	doll.setup(_placing_def, _board, cell)
	_battle.units.add_child(doll)
	Events.doll_placed.emit(doll)
	cancel()


func _try_select(cell: Vector2i) -> void:
	var doll := _board.get_occupant(cell) as Doll
	if doll == null:
		return
	# Во время акта кукла может только ходить по столбцу, а неподвижную выбирать незачем.
	if not _battle.can_rearrange() and not doll.def.can_move():
		return
	_selected_doll = doll
	doll.is_selected = true
	mode = Mode.DOLL_SELECTED
	_update_hover()


func _try_move_or_reselect(cell: Vector2i) -> void:
	var other := _board.get_occupant(cell) as Doll
	if other != null and other != _selected_doll:
		cancel()
		_try_select(cell)
		return
	if not is_instance_valid(_selected_doll):
		cancel()
		return
	if _battle.can_rearrange():
		if _board.is_free(cell):
			_selected_doll.relocate(cell)
		cancel()
		return
	if cell.x == _selected_doll.cell.x:
		if _selected_doll.lane_mover.move_to(cell.y):
			cancel()
			return
	cancel()


# --- Карты ---

func _on_card_chosen(index: int) -> void:
	var same := mode == Mode.CARD_TARGET and _card_index == index
	cancel()
	if same or not _battle.deck.can_play(index):
		return
	var card := _battle.deck.hand[index]
	if card.target == CardDef.Target.NONE:
		_battle.deck.play(index, null)
		return
	_card_index = index
	mode = Mode.CARD_TARGET
	_hand.selected = index
	_update_hover()


func _on_hand_changed() -> void:
	# Рука поменялась (карта сыграна, добор, бан): выбранная карта могла сдвинуться.
	if mode == Mode.CARD_TARGET:
		cancel()


func _try_play_card(mouse: Vector2) -> void:
	var card := _battle.deck.hand[_card_index]
	if card.target == CardDef.Target.LANE_PAIR and _pair_from < 0:
		var lane := _board.global_to_lane(mouse)
		if lane >= 0 and _is_pair_source(lane):
			_pair_from = lane
			_update_hover()
		else:
			cancel()
		return
	var target: Variant = _target_at(card, mouse)
	if target != null and _battle.deck.can_play_on(_card_index, target):
		_battle.deck.play(_card_index, target)
	cancel()


## Цель карты под мышью или null.
func _target_at(card: CardDef, mouse: Vector2) -> Variant:
	match card.target:
		CardDef.Target.DOLL:
			return _board.get_occupant(_board.global_to_cell(mouse)) as Doll
		CardDef.Target.ENEMY:
			return _enemy_at(mouse)
		CardDef.Target.LANE:
			var lane := _board.global_to_lane(mouse)
			return lane if lane >= 0 else null
		CardDef.Target.LANE_PAIR:
			var lane := _board.global_to_lane(mouse)
			return [_pair_from, lane] if lane >= 0 else null
	return null


func _enemy_at(mouse: Vector2) -> Enemy:
	var lane := _board.global_to_lane(mouse)
	if lane < 0:
		return null
	var x := _board.to_local(mouse).x
	var best: Enemy = null
	var best_dist := ENEMY_PICK_RADIUS
	for enemy: Enemy in _board.enemies_on_lane(lane):
		var dist := absf(enemy.position.x - x)
		if dist <= best_dist:
			best = enemy
			best_dist = dist
	return best


func _is_pair_source(lane: int) -> bool:
	return not _board.is_lane_breached(lane) and not _board.enemies_on_lane(lane).is_empty()


func _set_targeted_enemy(enemy: Enemy) -> void:
	if _targeted_enemy == enemy:
		return
	if is_instance_valid(_targeted_enemy):
		_targeted_enemy.is_targeted = false
	_targeted_enemy = enemy
	if enemy != null:
		enemy.is_targeted = true


# --- Подсветка ---

func _update_hover() -> void:
	var mouse := _board.get_global_mouse_position()
	var cell := _board.global_to_cell(mouse)
	_board.hovered_cell = cell
	match mode:
		Mode.PLACING:
			_board.hover_invalid = cell != Board.NO_CELL and not _board.is_free(cell)
		Mode.DOLL_SELECTED:
			var mover := _selected_doll.lane_mover
			var targets: Array[Vector2i] = []
			if _battle.can_rearrange():
				targets = _board.free_cells()
			elif not mover.is_moving and not mover.is_stunned():
				targets = _board.travel_targets(_selected_doll.cell)
			_board.selected_cell = _selected_doll.cell
			_board.valid_cells = targets
			_board.hover_invalid = cell != Board.NO_CELL and cell != _selected_doll.cell and not targets.has(cell)
		Mode.CARD_TARGET:
			_update_card_hover(mouse)
		_:
			_board.hover_invalid = false


func _update_card_hover(mouse: Vector2) -> void:
	var card := _battle.deck.hand[_card_index]
	var cells: Array[Vector2i] = []
	var enemy: Enemy = null
	match card.target:
		CardDef.Target.DOLL:
			for doll: Doll in _board.all_dolls():
				if _battle.deck.can_play_on(_card_index, doll):
					cells.append(doll.cell)
		CardDef.Target.ENEMY:
			enemy = _enemy_at(mouse)
		CardDef.Target.LANE:
			var lane := _board.global_to_lane(mouse)
			if lane >= 0 and _battle.deck.can_play_on(_card_index, lane):
				cells = _lane_cells(lane)
		CardDef.Target.LANE_PAIR:
			var lane := _board.global_to_lane(mouse)
			if _pair_from < 0:
				if lane >= 0 and _is_pair_source(lane):
					cells = _lane_cells(lane)
			else:
				cells = _lane_cells(_pair_from)
				if lane >= 0 and _battle.deck.can_play_on(_card_index, [_pair_from, lane]):
					cells.append_array(_lane_cells(lane))
	_set_targeted_enemy(enemy)
	_board.valid_cells = cells
	_board.hover_invalid = false


func _lane_cells(lane: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for column in Board.COLUMNS:
		cells.append(Vector2i(column, lane))
	return cells
