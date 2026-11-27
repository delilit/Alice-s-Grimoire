class_name DollPanel
extends HBoxContainer
## Панель кукол сверху экрана: по кнопке на каждый доступный тип куклы.
## Кнопка неактивна, если деталей не хватает или сейчас нельзя создавать кукол.

signal doll_chosen(def: DollDef)

const FONT_SIZE := 9

var _buttons: Dictionary = {}  # DollDef → Button
var _parts := 0
var _enabled := true


func setup(dolls: Array[DollDef]) -> void:
	for child in get_children():
		child.queue_free()
	_buttons.clear()
	for def in dolls:
		var button := Button.new()
		button.text = "%s %d" % [_short_name(def), def.cost]
		button.tooltip_text = "%s — %d дет.\n%s" % [def.display_name, def.cost, def.description]
		button.add_theme_font_size_override("font_size", FONT_SIZE)
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.pressed.connect(_on_button_pressed.bind(def))
		add_child(button)
		_buttons[def] = button
	Events.parts_changed.connect(_on_parts_changed)


func set_enabled(value: bool) -> void:
	_enabled = value
	_refresh()


## Снять выделение со всех кнопок (когда выбор куклы отменён).
func clear_selection() -> void:
	for button: Button in _buttons.values():
		button.set_pressed_no_signal(false)


func _on_button_pressed(def: DollDef) -> void:
	for d: DollDef in _buttons:
		_buttons[d].set_pressed_no_signal(d == def)
	doll_chosen.emit(def)


func _on_parts_changed(value: int) -> void:
	_parts = value
	_refresh()


func _refresh() -> void:
	for def: DollDef in _buttons:
		_buttons[def].disabled = not _enabled or _parts < def.cost


## Короткое имя для кнопки: «Кукла-маг» → «Маг», «Разрушенная кукла» → «Разрушенная».
static func _short_name(def: DollDef) -> String:
	var words := def.display_name.replace("Кукла-", "").replace(" кукла", "").split(" ")
	return words[0].capitalize() if not words.is_empty() else def.display_name
