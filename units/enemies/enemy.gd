class_name Enemy
extends Node2D
## Враг. Идёт по своему лайну справа налево, останавливается у первой куклы и бьёт её.
## Дойдя до левого края поля, сообщает Events.enemy_reached_end: лайн пробит (battle/barrier).
## Параметры — в def (EnemyDef). Перед добавлением в дерево вызвать setup().

## На каком расстоянии от куклы враг останавливается, в долях клетки (для атаки на 1 клетку).
const STOP_DISTANCE_CELLS := 0.6
const FLASH_TIME := 0.08
## Середина тела над ногами (спрайт 32×42 стоит на ногах).
const BODY_CENTER_Y := -21.0
const TARGET_TINT := Color(1.5, 1.5, 0.7)

var def: EnemyDef
var board: Board
var lane: int
## Множитель скорости ходьбы (карта «Ветер» и т. п.).
var walk_speed_scale := 1.0
## Множитель урона (штрафы за пробитые лайны).
var damage_mult := 1.0
## Множитель HP и урона от штрафов за пробитие. Задаётся до добавления в дерево.
var stat_mult := 1.0
## Враг под прицелом карты: подсвечивается.
var is_targeted := false:
	set(value):
		is_targeted = value
		if is_node_ready():
			_sprite.self_modulate = TARGET_TINT if value else Color.WHITE

var _target: Doll
## Враг ушёл с поля (дошёл до края или отброшен в пул).
var _gone := false

@onready var health: Health = $Health
@onready var attacker: Attacker = $Attacker
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _hp_bar: HpBar = $HpBar


func setup(enemy_def: EnemyDef, field: Board, on_lane: int, start_x: float) -> void:
	def = enemy_def
	board = field
	lane = on_lane
	position = Vector2(start_x, field.lane_feet_y(on_lane))


func _ready() -> void:
	_sprite.texture = def.texture
	health.setup(def.max_hp * stat_mult)
	damage_mult = stat_mult
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	attacker.setup(def.attack_interval)
	_hp_bar.bind(health)
	board.register_enemy(self, lane)


func _physics_process(delta: float) -> void:
	if health.is_dead or _gone:
		return
	_target = _find_blocking_doll()
	attacker.set_has_target(_target != null)
	if _target != null:
		if attacker.is_ready():
			_target.take_damage(def.damage * damage_mult)
			attacker.restart()
		return

	var speed_scale := walk_speed_scale * board.lane_speed_scale(lane)
	position.x -= def.speed * Board.CELL_SIZE.x * speed_scale * delta
	if position.x <= 0.0:
		_reach_end()


## Ближайшая кукла впереди на этом лайне, до которой враг уже дотягивается.
func _find_blocking_doll() -> Doll:
	var reach := (def.attack_range - 1 + STOP_DISTANCE_CELLS) * Board.CELL_SIZE.x
	var best: Doll = null
	var best_dist := INF
	for doll: Doll in board.dolls_on_lane(lane):
		var dist := position.x - doll.position.x
		# Кукла должна быть впереди (левее) или почти вплотную.
		if dist >= -Board.CELL_SIZE.x * 0.25 and dist <= reach and dist < best_dist:
			best = doll
			best_dist = dist
	return best


func take_damage(amount: float) -> void:
	health.take_damage(amount)


## Мгновенно перейти на другой лайн на той же высоте поля (карта «Вихрь»).
func move_to_lane(new_lane: int) -> void:
	board.unregister_enemy(self, lane)
	lane = new_lane
	board.register_enemy(self, lane)
	position.y = board.lane_feet_y(lane)


func _on_damaged(_amount: float) -> void:
	_sprite.modulate = Color(2, 2, 2)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, FLASH_TIME)


func _on_died() -> void:
	board.unregister_enemy(self, lane)
	Events.enemy_killed.emit(self, def)
	queue_free()


## Убрать врага с поля без смерти и без маны (отброшен барьером в пул).
func retreat() -> void:
	if _gone:
		return
	_gone = true
	board.unregister_enemy(self, lane)
	queue_free()


func _reach_end() -> void:
	# Пока враг ещё числится на лайне, барьер вернёт в пул и его, и остальных.
	Events.enemy_reached_end.emit(lane)
	retreat()
