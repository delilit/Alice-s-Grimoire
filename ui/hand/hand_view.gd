class_name HandView
extends Control
## Рука карт на столе Алисы. Рисует карты внахлёст, карта под мышью приподнимается
## и над ней появляется описание. ЛКМ — выбрать карту, ПКМ — отменить выбор.
## Раскладка временная: веер и размер руки решаем на этапе Э8.
## Справа рисуются счётчики добора и сброса.

signal card_chosen(index: int)
signal cancel_requested

const CARD_SIZE := Vector2(64, 86)
## Верх карты в покое и под мышью (в координатах узла).
const REST_Y := 9.0
const RAISED_Y := -6.0
const FONT_SIZE := 8
const TIP_SIZE := Vector2(160, 80)

const KIND_COLORS := {
	CardDef.Kind.SUPPORT: Color("4f7fb8"),
	CardDef.Kind.ATTACK: Color("b8453a"),
	CardDef.Kind.DEFENSE: Color("4f9a58"),
}
const KIND_NAMES := {
	CardDef.Kind.SUPPORT: "вспомогательная",
	CardDef.Kind.ATTACK: "атакующая",
	CardDef.Kind.DEFENSE: "защитная",
}

const CARD_FACE := preload("res://assets/placeholder/card_face.png")
const CARD_BACK := preload("res://assets/placeholder/card_back.png")

## Выбранная карта (ждёт цель). -1 — нет.
var selected := -1:
	set(value):
		selected = value
		queue_redraw()

var _deck: Deck
var _hovered := -1


func setup(deck: Deck) -> void:
	_deck = deck
	mouse_filter = Control.MOUSE_FILTER_STOP
	Events.hand_changed.connect(_on_state_changed)
	Events.mana_changed.connect(func(_v: int, _c: int) -> void: queue_redraw())
	Events.phase_changed.connect(func(_p: int) -> void: queue_redraw())
	mouse_exited.connect(func() -> void: _set_hovered(-1))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hovered(_card_at(event.position))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var index := _card_at(event.position)
			if index >= 0:
				card_chosen.emit(index)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_requested.emit()
			accept_event()


func _on_state_changed() -> void:
	if _deck == null:
		return
	if _hovered >= _deck.hand.size():
		_hovered = -1
	queue_redraw()


func _set_hovered(index: int) -> void:
	if _hovered != index:
		_hovered = index
		queue_redraw()


## Расстояние между левыми краями соседних карт.
func _spacing() -> float:
	var count := _deck.hand.size()
	if count <= 1:
		return 0.0
	return minf(CARD_SIZE.x + 2.0, (size.x - CARD_SIZE.x) / (count - 1))


func _card_rect(index: int) -> Rect2:
	var raised := index == _hovered or index == selected
	return Rect2(Vector2(index * _spacing(), RAISED_Y if raised else REST_Y), CARD_SIZE)


## Какая карта под точкой. Поднятые карты лежат сверху, остальные — правая поверх левой.
func _card_at(point: Vector2) -> int:
	if _deck == null:
		return -1
	for index in [selected, _hovered]:
		if index >= 0 and index < _deck.hand.size() and _card_rect(index).has_point(point):
			return index
	for i in range(_deck.hand.size() - 1, -1, -1):
		if _card_rect(i).has_point(point):
			return i
	return -1


func _draw() -> void:
	if _deck == null:
		return
	var on_top: Array[int] = []
	for i in _deck.hand.size():
		if i == _hovered or i == selected:
			on_top.append(i)
		else:
			_draw_card(i)
	for i in on_top:
		_draw_card(i)
	_draw_piles()
	if _hovered >= 0 and _hovered < _deck.hand.size():
		_draw_tip(_hovered)


func _draw_card(index: int) -> void:
	var card := _deck.hand[index]
	var rect := _card_rect(index)
	var font := get_theme_default_font()
	var banned := _deck.is_banned(card)
	var playable := _deck.can_play(index)
	var tint := Color.WHITE if playable else Color(0.62, 0.6, 0.6)

	draw_texture(CARD_FACE, rect.position, tint)
	# Полоса типа карты и цена в мане в левом верхнем углу: они видны даже внахлёст.
	draw_rect(Rect2(rect.position, Vector2(CARD_SIZE.x, 12)), KIND_COLORS[card.kind] * tint)
	var cost_color := Color.WHITE if _deck.can_afford(card) else Color(1, 0.45, 0.45)
	draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(13, 10)), Color(0.08, 0.1, 0.2))
	draw_string(font, rect.position + Vector2(1, 9), str(card.mana_cost), HORIZONTAL_ALIGNMENT_CENTER, 13, FONT_SIZE, cost_color)
	draw_multiline_string(font, rect.position + Vector2(3, 22), card.display_name, HORIZONTAL_ALIGNMENT_LEFT, CARD_SIZE.x - 6, FONT_SIZE, 3, Color(0.15, 0.1, 0.08))

	if banned:
		draw_rect(rect, Color(0, 0, 0, 0.45))
		draw_line(rect.position + Vector2(8, 20), rect.position + Vector2(56, 68), Color(0.9, 0.2, 0.2), 2.0)
		draw_line(rect.position + Vector2(56, 20), rect.position + Vector2(8, 68), Color(0.9, 0.2, 0.2), 2.0)
	if index == selected:
		draw_rect(rect.grow(-0.5), Color(1, 0.9, 0.3), false, 1.0)
	else:
		draw_rect(rect.grow(-0.5), Color(0, 0, 0, 0.6), false, 1.0)


func _draw_piles() -> void:
	var font := get_theme_default_font()
	var x := size.x + 6.0
	var texts := ["Добор: %d" % _deck.draw_pile.size(), "Сброс: %d" % _deck.discard.size()]
	draw_texture_rect(CARD_BACK, Rect2(Vector2(x + 18, REST_Y), CARD_SIZE * 0.4), false)
	for i in texts.size():
		draw_string(font, Vector2(x, REST_Y + 44 + i * 10), texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.9, 0.85, 0.75))


## Подсказка над картой: название, цена, тип, описание и почему карту нельзя сыграть.
func _draw_tip(index: int) -> void:
	var card := _deck.hand[index]
	var font := get_theme_default_font()
	var card_rect := _card_rect(index)
	var x := clampf(card_rect.position.x, 0.0, size.x + 72.0 - TIP_SIZE.x)
	var rect := Rect2(Vector2(x, card_rect.position.y - TIP_SIZE.y - 2), TIP_SIZE)
	draw_rect(rect, Color(0.07, 0.05, 0.06, 0.92))
	draw_rect(rect.grow(-0.5), Color(0.6, 0.5, 0.4), false, 1.0)
	draw_string(font, rect.position + Vector2(4, 10), card.display_name, HORIZONTAL_ALIGNMENT_LEFT, TIP_SIZE.x - 8, FONT_SIZE, Color(1, 0.9, 0.6))
	var cost := "%d маны · %s" % [card.mana_cost, KIND_NAMES[card.kind]]
	draw_string(font, rect.position + Vector2(4, 20), cost, HORIZONTAL_ALIGNMENT_LEFT, TIP_SIZE.x - 8, FONT_SIZE, Color(0.6, 0.8, 1))
	draw_multiline_string(font, rect.position + Vector2(4, 32), card.description, HORIZONTAL_ALIGNMENT_LEFT, TIP_SIZE.x - 8, FONT_SIZE, 4, Color(0.9, 0.88, 0.85))
	var reason := _deck.block_reason(card)
	if reason != "":
		draw_string(font, rect.position + Vector2(4, TIP_SIZE.y - 4), reason, HORIZONTAL_ALIGNMENT_LEFT, TIP_SIZE.x - 8, FONT_SIZE, Color(1, 0.45, 0.45))

