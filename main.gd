extends Node
## Точка входа. Держит один текущий экран и переключает экраны: меню ↔ бой.

const MAIN_MENU := preload("res://ui/menus/main_menu.tscn")
const BATTLE := preload("res://battle/battle.tscn")
const FIRST_LEVEL := preload("res://data/levels/level_01.tres")

var _screen: Node


func _ready() -> void:
	show_main_menu()


func show_main_menu() -> void:
	var menu := MAIN_MENU.instantiate()
	menu.play_pressed.connect(start_level.bind(FIRST_LEVEL))
	menu.test_lanes_pressed.connect(_start_test_level)
	_set_screen(menu)


func start_level(level: LevelDef) -> void:
	var battle := BATTLE.instantiate()
	battle.level = level
	battle.exit_requested.connect(show_main_menu)
	battle.restart_requested.connect(start_level.bind(level))
	_set_screen(battle)


## Первый уровень с другим числом лайнов — для проверки раскладки.
func _start_test_level(lanes: int) -> void:
	var level: LevelDef = FIRST_LEVEL.duplicate()
	level.lanes = lanes
	level.display_name = "%s (%d лайнов)" % [FIRST_LEVEL.display_name, lanes]
	start_level(level)


func _set_screen(screen: Node) -> void:
	if _screen != null:
		# Сразу убираем старый экран из дерева, чтобы он не успел поймать события нового.
		remove_child(_screen)
		_screen.queue_free()
	_screen = screen
	add_child(screen)
	get_tree().paused = false
