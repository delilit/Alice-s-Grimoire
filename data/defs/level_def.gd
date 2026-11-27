class_name LevelDef
extends Resource
## Уровень: акты, доступные куклы, стартовая колода и экономика.
## Мана и добор карт пока в разработке.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Число лайнов на уровне (5–7). Внутри уровня не меняется, между актами тоже.
@export_range(5, 7) var lanes: int = 5
@export var acts: Array[ActDef] = []
@export var available_dolls: Array[DollDef] = []
@export var start_deck: Array[CardDef] = []

@export_group("Детали кукол")
## Детали на старте уровня.
@export var start_parts: int = 60
## Базовый доход деталей в секунду в начале акта.
@export var parts_base_rate: float = 0.12
## Рост дохода за каждую секунду акта.
@export var parts_time_mult: float = 1.003
## Какая доля цены погибшей куклы возвращается деталями.
@export_range(0.0, 1.0) var doll_refund_ratio: float = 0.5

@export_group("Мана")
## Мана на старте уровня.
@export var start_mana: int = 0
## Кап маны.
@export var mana_cap: int = 60
## Мана за убийство = вес врага × этот множитель.
@export var mana_per_weight: float = 2.0

@export_group("Пробитие лайнов")
## Штрафы по порядку пробитий. Последний повторяется для следующих пробитий.
@export var breach_penalties: Array[BreachPenalty] = []

@export_group("Карты")
## Размер руки. Добор пока в разработке.
@export var hand_size: int = 10
