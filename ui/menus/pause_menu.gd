class_name PauseMenu
extends CanvasLayer
## Меню паузы и экран итога боя (победа / поражение).
## Пока меню открыто, игра стоит на паузе. Узел работает и во время паузы (process_mode = Always).

signal restart_pressed
signal main_menu_pressed

enum Mode { PAUSE, VICTORY, DEFEAT }

var mode := Mode.PAUSE

@onready var _title: Label = %Title
@onready var _resume_button: Button = %ResumeButton
@onready var _restart_button: Button = %RestartButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	hide()
	_resume_button.pressed.connect(close)
	_restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	_menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())


func open(new_mode: Mode = Mode.PAUSE) -> void:
	mode = new_mode
	_title.text = {Mode.PAUSE: "Пауза", Mode.VICTORY: "Победа", Mode.DEFEAT: "Поражение"}[mode]
	_resume_button.visible = mode == Mode.PAUSE
	show()
	get_tree().paused = true
	(_resume_button if mode == Mode.PAUSE else _restart_button).grab_focus()


func close() -> void:
	# Итоговый экран закрыть нельзя: из него только заново или в меню.
	if mode != Mode.PAUSE:
		return
	hide()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
