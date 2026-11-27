extends Control
## Главное меню.

signal play_pressed
## Отладочная сборка: проверить раскладку на уровне с другим числом лайнов.
signal test_lanes_pressed(lanes: int)

@onready var _play_button: Button = %PlayButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_play_button.pressed.connect(play_pressed.emit)
	_quit_button.pressed.connect(get_tree().quit)
	_play_button.grab_focus()
	if OS.is_debug_build():
		_add_test_buttons()


## Кнопки «Проверка: 6/7 лайнов» видны только при запуске из редактора.
func _add_test_buttons() -> void:
	var box := _quit_button.get_parent()
	for lanes in [6, 7]:
		var button := Button.new()
		button.text = "Проверка: %d лайнов" % lanes
		button.add_theme_font_size_override("font_size", 9)
		button.pressed.connect(test_lanes_pressed.emit.bind(lanes))
		box.add_child(button)
		box.move_child(button, _quit_button.get_index())
