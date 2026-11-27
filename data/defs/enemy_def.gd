class_name EnemyDef
extends Resource
## Описание типа врага.

@export var id: StringName
@export var display_name: String
## Вес (цена) врага: используется при выборе лайна и для начисления маны.
@export var weight: float = 1.0
@export var max_hp: float = 50.0
## Скорость движения по лайну, клеток в секунду.
@export var speed: float = 1.0
@export var damage: float = 5.0
## Пауза между атаками, секунды.
@export var attack_interval: float = 1.0
## Дальность атаки в клетках.
@export var attack_range: int = 1
## Своя сцена, если у врага особое поведение. Пусто — базовая сцена врага.
@export var scene: PackedScene
@export var texture: Texture2D
