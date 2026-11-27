class_name Battle
extends Node2D
## Сцена боя: собирает системы и переключает фазы:
##   PREPARE ──«Начать акт»──▶ ACT ──пул пуст и врагов нет──▶ PREPARE или VICTORY
##   ACT ──все лайны пробиты──▶ DEFEAT (battle/barrier)
## Внутри акта время можно остановить картой «Остановка времени»: поле замирает,
## кукол можно переставлять, пока игрок не нажмёт «Продолжить».

## Игрок хочет выйти в главное меню.
signal exit_requested
## Игрок хочет начать этот уровень заново.
signal restart_requested

enum Phase { PREPARE, ACT, VICTORY, DEFEAT }

const ENEMY_SCENE := preload("res://units/enemies/enemy.tscn")
## Ширина основной сцены. Всё, что шире, занимает окружение.
const CORE_WIDTH := 480.0
## Верх поля в полной раскладке: над ним полоса леса с панелями.
const FULL_TOP_HEIGHT := 52.0
## Верх поля в сжатой раскладке: над ним только тонкая полоса с ресурсами.
const COMPACT_TOP_HEIGHT := 30.0
## Между полем и столом 1 px, высота стола — по спрайту.
const TABLE_GAP := 1.0
const TABLE_HEIGHT := 67.0
## На сколько поднимается верхняя панель в сжатой раскладке.
const FULL_TOP_PANEL_Y := 11.0

## Уровень, который играем. Задаётся снаружи перед добавлением в дерево.
var level: LevelDef
var phase := Phase.PREPARE:
	set(value):
		phase = value
		Events.phase_changed.emit(phase)
## Номер текущего акта (с нуля). В подготовке — номер акта, который сейчас начнётся.
var act_index := 0
## Время остановлено картой «Остановка времени».
var time_stopped := false
## Множитель HP и урона новых врагов: растёт со штрафами за пробитие.
var enemy_stat_mult := 1.0

var _compact := false
## Позиции и размеры элементов HUD из сцены (полная раскладка), чтобы раскладку
## можно было переключать туда и обратно при смене размера окна.
var _full_hud := {}

@onready var board: Board = %Board
@onready var units: Node2D = %Units
@onready var parts: Parts = %Parts
@onready var mana: Mana = %Mana
@onready var director: Director = %Director
@onready var deck: Deck = %Deck
@onready var barrier: Barrier = %Barrier
@onready var _message_label: Label = %MessageLabel
@onready var _systems: Node = $Systems
@onready var _hand_view: HandView = %HandView
@onready var _input: BattleInput = %BattleInput
@onready var _doll_panel: DollPanel = %DollPanel
@onready var _parts_label: Label = %PartsLabel
@onready var _mana_label: Label = %ManaLabel
@onready var _act_label: Label = %ActLabel
@onready var _start_button: Button = %StartActButton
@onready var _pause_menu: PauseMenu = %PauseMenu


func _ready() -> void:
	if level == null:
		push_error("Сцена боя запущена без уровня")
		return
	board.setup(level.lanes)
	for node: Control in _layout_nodes():
		_full_hud[node] = Rect2(node.position, node.size)
	_apply_layout()
	get_viewport().size_changed.connect(_apply_layout)
	Events.parts_changed.connect(_on_parts_changed)
	Events.mana_changed.connect(_on_mana_changed)
	Events.phase_changed.connect(_on_phase_changed)
	_doll_panel.setup(level.available_dolls)
	_input.setup(self, _doll_panel, _hand_view)
	_pause_menu.restart_pressed.connect(restart_requested.emit)
	_pause_menu.main_menu_pressed.connect(exit_requested.emit)
	_start_button.pressed.connect(_on_start_button_pressed)
	director.setup(self, board)
	parts.setup(level)
	mana.setup(level)
	deck.setup(self)
	barrier.setup(self)
	_hand_view.setup(deck)
	phase = Phase.PREPARE


func _physics_process(_delta: float) -> void:
	if phase != Phase.ACT or time_stopped:
		return
	_update_act_label()
	# Акт кончается, когда все враги вышли и убиты.
	if director.is_pool_empty() and board.enemy_count() == 0:
		_finish_act()


## Раскладка экрана под размер окна и число лайнов.
## Масштаб всегда целый и одинаковый для поля и интерфейса, поэтому лишнее место экрана
## не растягивает картинку, а показывает окружение (дом, лес, стол).
## По горизонтали основная сцена 480 px стоит по центру. По вертикали верхняя полоса
## с ресурсами прижата к верху экрана, стол с рукой — к низу (карты выглядывают из стола
## и обрезаются краем экрана), а поле стоит посередине между ними.
## Если полная раскладка (лес сверху, стол снизу) не влезает по высоте — сжатая:
## верхняя полоса 30 px, а стол уходит вниз за край. Выдвижной стол сделаем позже.
func _apply_layout() -> void:
	var screen := get_viewport_rect().size
	var field_height := board.field_size().y
	var full_height := FULL_TOP_HEIGHT + field_height + TABLE_GAP + TABLE_HEIGHT
	_compact = screen.y < full_height
	var offset_x := floorf((screen.x - CORE_WIDTH) / 2.0)
	position = Vector2(offset_x, 0)
	$HUD.offset = Vector2(offset_x, 0)

	var top := COMPACT_TOP_HEIGHT if _compact else FULL_TOP_HEIGHT
	# Стол всегда прижат к низу экрана. Если в сжатой раскладке ему не хватает места,
	# он стоит сразу под полем и уходит за нижний край (пока нет выдвижного стола).
	var table_y := maxf(top + field_height + TABLE_GAP, floorf(screen.y - TABLE_HEIGHT))
	board.position.y = top + floorf((table_y - TABLE_GAP - top - field_height) / 2.0)
	$Table.position.y = table_y
	# Задник нарисован под поле: его верх — на высоте верхней полосы над полем.
	$Background.position.y = board.position.y - top
	$ForestStrip.visible = not _compact
	$HUD/CompactBar.visible = _compact
	$HUD/PartsSlot.visible = not _compact
	for node: Control in _layout_nodes():
		var rect: Rect2 = _full_hud[node]
		node.position = rect.position
		node.size = rect.size
	_hand_view.position.y = $Table.position.y
	if _compact:
		for node: Control in [$HUD/DollPanelBg, $HUD/DollPanel]:
			node.position.y -= FULL_TOP_PANEL_Y
		$HUD/PartsLabel.position = Vector2(4, 3)
		$HUD/ManaLabel.position = Vector2(4, 15)
		$HUD/StartActButton.position = Vector2(344, 4)
		$HUD/StartActButton.size = Vector2(64, 22)
		$HUD/ActLabel.position = Vector2(410, 3)
		$HUD/ActLabel.size = Vector2(68, 24)

	_message_label.position.y = board.position.y + 8.0
	var field := Rect2(board.position, board.field_size())
	$Surroundings.show_area(Rect2(Vector2(-offset_x, 0), screen), field, $Table.position.y)
	_update_act_label()


## Элементы HUD, которые двигает раскладка.
func _layout_nodes() -> Array[Control]:
	return [$HUD/DollPanelBg, $HUD/DollPanel, $HUD/PartsLabel, $HUD/ManaLabel,
		$HUD/StartActButton, $HUD/ActLabel, _hand_view]


## Начать текущий акт. Только из подготовки.
func start_act() -> void:
	if phase != Phase.PREPARE or act_index >= level.acts.size():
		return
	_input.cancel()
	phase = Phase.ACT
	Events.act_started.emit(act_index)
	director.start(level.acts[act_index])


## Выпустить врага на лайн. Им пользуются Director и песочница.
## x — откуда выходит враг; по умолчанию сразу за правым краем поля.
func spawn_enemy(def: EnemyDef, lane: int, x: float = NAN) -> Enemy:
	var scene: PackedScene = def.scene if def.scene != null else ENEMY_SCENE
	var enemy: Enemy = scene.instantiate()
	enemy.setup(def, board, lane, board.enemy_spawn_x() if is_nan(x) else x)
	enemy.stat_mult = enemy_stat_mult
	units.add_child(enemy)
	Events.enemy_spawned.emit(enemy)
	return enemy


## Закончить бой победой или поражением и показать итоговый экран.
## Победу вызывает конец последнего акта, поражение — барьер.
func finish(victory: bool) -> void:
	if phase == Phase.VICTORY or phase == Phase.DEFEAT:
		return
	director.stop()
	resume_time()
	phase = Phase.VICTORY if victory else Phase.DEFEAT
	_input.cancel()
	_pause_menu.open(PauseMenu.Mode.VICTORY if victory else PauseMenu.Mode.DEFEAT)


## Показать игроку короткое сообщение посреди поля на несколько секунд.
func show_message(text: String, seconds: float = 3.0) -> void:
	_message_label.text = text
	_message_label.modulate.a = 1.0
	_message_label.show()
	var tween := _message_label.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(_message_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_message_label.hide)


## Можно ли сейчас создавать и ставить кукол.
func can_build() -> bool:
	return phase == Phase.PREPARE


## Можно ли переставлять кукол в любую свободную клетку:
## в подготовке и пока время остановлено.
func can_rearrange() -> bool:
	return phase == Phase.PREPARE or (phase == Phase.ACT and time_stopped)


## Карты играются только во время акта и не во время остановки времени.
func can_play_cards() -> bool:
	return phase == Phase.ACT and not time_stopped


## Остановить время: поле, враги, куклы и выпуск врагов замирают.
func stop_time() -> void:
	if time_stopped or phase != Phase.ACT:
		return
	_set_time_stopped(true)


## Снова пустить время.
func resume_time() -> void:
	if time_stopped:
		_set_time_stopped(false)


func _set_time_stopped(value: bool) -> void:
	time_stopped = value
	var mode := Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	board.process_mode = mode
	_systems.process_mode = mode
	_input.cancel()
	_start_button.text = "Продолжить" if value else "Начать акт"
	_start_button.visible = value or phase == Phase.PREPARE
	_doll_panel.visible = not value
	_update_act_label()
	Events.hand_changed.emit()


func _on_start_button_pressed() -> void:
	if time_stopped:
		resume_time()
	else:
		start_act()


func _finish_act() -> void:
	Events.act_finished.emit(act_index)
	act_index += 1
	if act_index >= level.acts.size():
		finish(true)
	else:
		phase = Phase.PREPARE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_input.cancel()
		_pause_menu.open(PauseMenu.Mode.PAUSE)
		get_viewport().set_input_as_handled()


func _on_phase_changed(_phase: int) -> void:
	var preparing := phase == Phase.PREPARE
	_doll_panel.set_enabled(preparing)
	_start_button.visible = preparing
	# Режим выбора в подготовке и в акте разный, поэтому выбор сбрасываем.
	_input.cancel()
	_update_act_label()


func _update_act_label() -> void:
	var total := level.acts.size()
	var number := mini(act_index + 1, total)
	var separator := "\n" if _compact else " · "
	match phase:
		Phase.PREPARE:
			_act_label.text = "Акт %d/%d%sподготовка" % [number, total, separator]
		Phase.ACT:
			if time_stopped:
				_act_label.text = "Акт %d/%d%sвремя стоит" % [number, total, separator]
			else:
				var left := director.pending_count() + board.enemy_count()
				_act_label.text = "Акт %d/%d%sврагов: %d" % [number, total, separator, left]
		_:
			_act_label.text = ""


func _on_parts_changed(value: int) -> void:
	_parts_label.text = "Детали: %d" % value


func _on_mana_changed(value: int, cap: int) -> void:
	_mana_label.text = "Мана: %d/%d" % [value, cap]
