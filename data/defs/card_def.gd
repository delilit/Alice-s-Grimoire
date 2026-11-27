class_name CardDef
extends Resource
## Описание спелл-карты.

enum Kind { SUPPORT, ATTACK, DEFENSE }
## На что указывает игрок, когда применяет карту.
enum Target {
	NONE,       ## без цели
	DOLL,       ## своя кукла
	ENEMY,      ## один враг
	LANE,       ## лайн
	LANE_PAIR,  ## два лайна: откуда и куда
}

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var mana_cost: int = 10
@export var kind: Kind = Kind.SUPPORT
@export var target: Target = Target.NONE
## Что делает карта. Заполняется на этапе Э4.
@export var effect: CardEffect
@export var art: Texture2D
