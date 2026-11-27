class_name CardEffect
extends Resource
## Базовый эффект карты. Каждая карта получает свой наследник с методами can_apply() и apply().
## Параметры эффекта (урон, длительность и т. п.) — экспортируемые поля наследника,
## их значения лежат в .tres карты.
##
## target — то, что выбрал игрок, по типу цели карты (CardDef.Target):
##   NONE — null, DOLL — Doll, ENEMY — Enemy, LANE — номер лайна (int),
##   LANE_PAIR — [откуда, куда] (Array[int]).


## Можно ли применить карту к этой цели прямо сейчас.
func can_apply(_battle: Battle, _target: Variant) -> bool:
	return true


func apply(_battle: Battle, _target: Variant) -> void:
	push_warning("У карты не задан эффект: %s" % resource_path)


## Общая проверка для карт, которые бьют по кукле.
static func is_live_doll(target: Variant) -> bool:
	return target is Doll and is_instance_valid(target) and not (target as Doll).health.is_dead


static func is_live_enemy(target: Variant) -> bool:
	return target is Enemy and is_instance_valid(target) and not (target as Enemy).health.is_dead
