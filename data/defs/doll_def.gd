class_name DollDef
extends Resource
## Описание типа куклы.

enum AttackKind { NONE, PROJECTILE, HITSCAN, MELEE }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Цена в деталях кукол.
@export var cost: int = 20
@export var max_hp: float = 50.0
## Скорость перехода между лайнами, лайнов в секунду. 0 — кукла не двигается.
@export var lane_speed: float = 0.5
## Сколько секунд после получения урона кукла не может начать движение.
@export var move_lock_on_hit: float = 1.0
@export var attack_kind: AttackKind = AttackKind.NONE
@export var damage: float = 10.0
## Пауза между атаками, секунды.
@export var attack_interval: float = 1.0
## Дальность атаки в клетках. 0 — весь лайн.
@export var attack_range: int = 0
## Своя сцена, если у куклы особое поведение. Пусто — базовая сцена куклы.
@export var scene: PackedScene
@export var texture: Texture2D


func can_move() -> bool:
	return lane_speed > 0.0


func can_attack() -> bool:
	return attack_kind != AttackKind.NONE
