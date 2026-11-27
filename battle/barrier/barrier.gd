class_name Barrier
extends Node
## Барьер вокруг дома Алисы: пробитие лайнов.
## Когда враг доходит до левого края, лайн пробит:
##   1. все враги этого лайна возвращаются в пул акта и потом выйдут с полным HP;
##   2. все куклы на лайне, в том числе пересекающие его, гибнут;
##   3. лайн выходит из игры: враги туда не идут, куклы его не пересекают;
##   4. применяется следующий штраф из LevelDef.breach_penalties;
##   5. если пробиты все лайны — поражение.

var _battle: Battle
var _breaches := 0


func setup(battle: Battle) -> void:
	_battle = battle
	Events.enemy_reached_end.connect(_on_enemy_reached_end)


## Сколько лайнов уже пробито.
func breach_count() -> int:
	return _breaches


## Пробить лайн. Вызывается, когда враг дошёл до края, и из песочницы.
func breach(lane: int) -> void:
	var board := _battle.board
	if board.is_lane_breached(lane):
		return
	board.set_lane_breached(lane)
	for enemy: Enemy in board.enemies_on_lane(lane).duplicate():
		_battle.director.return_to_pool(enemy.def)
		enemy.retreat()
	for doll: Doll in board.dolls_on_lane(lane).duplicate():
		doll.take_damage(INF)
	_breaches += 1
	var message := "Лайн %d пробит!" % (lane + 1)
	var penalty_text := _apply_penalty()
	if penalty_text != "":
		message += " " + penalty_text
	Events.lane_breached.emit(lane)
	if _all_breached():
		_battle.finish(false)
	else:
		_battle.show_message(message)


func _on_enemy_reached_end(lane: int) -> void:
	breach(lane)


## Применить штраф за очередное пробитие. Возвращает текст для игрока.
func _apply_penalty() -> String:
	var penalties := _battle.level.breach_penalties
	if penalties.is_empty():
		return ""
	var penalty: BreachPenalty = penalties[mini(_breaches, penalties.size()) - 1]
	var parts: Array[String] = []
	for card_id in penalty.ban_cards:
		_battle.deck.ban(card_id)
		parts.append("Запрещена карта «%s»." % _card_name(card_id))
	if not is_equal_approx(penalty.enemy_stat_mult, 1.0):
		_battle.enemy_stat_mult *= penalty.enemy_stat_mult
		parts.append("Враги сильнее: ×%.2f." % _battle.enemy_stat_mult)
	return " ".join(parts)


func _card_name(card_id: StringName) -> String:
	for card in _battle.level.start_deck:
		if card.id == card_id:
			return card.display_name
	return String(card_id)


func _all_breached() -> bool:
	for lane in _battle.board.lanes:
		if not _battle.board.is_lane_breached(lane):
			return false
	return true
