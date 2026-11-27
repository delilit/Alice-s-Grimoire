class_name Deck
extends Node
## Колода спелл-карт: добор, рука, сброс.
## Правила добора временные: систему добора делаем на этапе Э8.
##   В начале уровня все карты в доборе, игрок добирает руку до hand_size.
##   Сыгранная карта уходит в сброс.
##   После акта сброс замешивается в добор, рука добирается до hand_size.

var draw_pile: Array[CardDef] = []
var hand: Array[CardDef] = []
var discard: Array[CardDef] = []
## id карт, которые сейчас нельзя играть (штрафы за пробитые лайны, этап Э5).
var banned: Array[StringName] = []

var _battle: Battle
var _hand_size := 10


func setup(battle: Battle) -> void:
	_battle = battle
	_hand_size = battle.level.hand_size
	draw_pile = battle.level.start_deck.duplicate()
	draw_pile.shuffle()
	hand.clear()
	discard.clear()
	banned.clear()
	_refill_hand()
	Events.act_finished.connect(_on_act_finished)


func is_banned(card: CardDef) -> bool:
	return banned.has(card.id)


## Запретить играть карту (штраф за пробитие лайна).
func ban(card_id: StringName) -> void:
	if not banned.has(card_id):
		banned.append(card_id)
		Events.hand_changed.emit()


func can_afford(card: CardDef) -> bool:
	return _battle.mana.can_afford(card.mana_cost)


## Почему карту сейчас нельзя сыграть. Пустая строка — можно.
func block_reason(card: CardDef) -> String:
	if is_banned(card):
		return "Запрещена пробитым лайном"
	if not can_afford(card):
		return "Не хватает маны"
	if not _battle.can_play_cards():
		return "Сейчас карты играть нельзя" if _battle.time_stopped else "Карты играются только во время акта"
	if card.effect == null:
		return "Эффект карты не задан"
	return ""


## Можно ли сейчас сыграть карту из руки, не глядя на цель.
func can_play(index: int) -> bool:
	return index >= 0 and index < hand.size() and block_reason(hand[index]) == ""


## Можно ли сыграть карту на эту цель.
func can_play_on(index: int, target: Variant) -> bool:
	return can_play(index) and hand[index].effect.can_apply(_battle, target)


## Сыграть карту: списать ману, применить эффект, отправить в сброс.
func play(index: int, target: Variant) -> bool:
	if not can_play_on(index, target):
		return false
	var card := hand[index]
	_battle.mana.try_spend(card.mana_cost)
	hand.remove_at(index)
	discard.append(card)
	card.effect.apply(_battle, target)
	Events.card_played.emit(card)
	Events.hand_changed.emit()
	return true


func _on_act_finished(_act_index: int) -> void:
	draw_pile.append_array(discard)
	discard.clear()
	draw_pile.shuffle()
	_refill_hand()


func _refill_hand() -> void:
	while hand.size() < _hand_size and not draw_pile.is_empty():
		hand.append(draw_pile.pop_back())
	Events.hand_changed.emit()
