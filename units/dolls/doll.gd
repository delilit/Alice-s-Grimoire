class_name Doll
extends Node2D
## Кукла на поле. Тип и параметры — в def (DollDef).
## Перед добавлением в дерево вызвать setup().

const PROJECTILE_SCENE := preload("res://units/projectiles/projectile.tscn")
const FLASH_TIME := 0.08
## Откуда вылетают снаряды и лучи относительно ног куклы.
const MUZZLE := Vector2(10, -18)
## Пороги HP, на которых меняется вид разрушенной куклы (таблица, лист «Спрайты Персонажи»).
const BROKEN_STAGES: Array[float] = [0.7, 0.4, 0.2]

var def: DollDef
var board: Board
## Домашняя клетка куклы. Во время перемещения — клетка, откуда она вышла.
var cell: Vector2i
## Множитель урона (карта «Ярость»).
var damage_mult := 1.0
## Сколько секунд ещё действует ярость.
var rage_left := 0.0

var is_selected := false:
	set(value):
		is_selected = value
		if is_node_ready():
			_update_tint()

@onready var health: Health = $Health
@onready var attacker: Attacker = $Attacker
@onready var lane_mover: LaneMover = $LaneMover
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _hp_bar: HpBar = $HpBar


func setup(doll_def: DollDef, field: Board, at_cell: Vector2i) -> void:
	def = doll_def
	board = field
	cell = at_cell


func _ready() -> void:
	_sprite.texture = def.texture
	position = board.cell_feet(cell)
	board.occupy(cell, self)
	board.register_doll(self, cell.y)
	health.setup(def.max_hp)
	health.damaged.connect(_on_damaged)
	health.healed.connect(func(_a: float) -> void: _update_tint())
	health.died.connect(_on_died)
	attacker.setup(def.attack_interval)
	_hp_bar.bind(health)


func _physics_process(delta: float) -> void:
	if rage_left > 0.0:
		rage_left -= delta
		if rage_left <= 0.0:
			rage_left = 0.0
			damage_mult = 1.0
			_update_tint()
	if health.is_dead or not def.can_attack():
		return
	# Во время перемещения кукла не атакует.
	var targets := [] if lane_mover.is_moving else _find_targets()
	attacker.set_has_target(not targets.is_empty())
	if attacker.is_ready():
		_attack(targets)
		attacker.restart()


func take_damage(amount: float) -> void:
	health.take_damage(amount)


## Карта «Ярость»: урон × mult на seconds секунд. Повтор обновляет длительность.
func apply_rage(mult: float, seconds: float) -> void:
	damage_mult = mult
	rage_left = maxf(rage_left, seconds)
	_update_tint()


## Кукла уходит с поля.
func remove_from_board() -> void:
	board.release(cell, self)
	board.unregister_doll_everywhere(self)
	if lane_mover.is_moving:
		lane_mover.cancel()


## Мгновенно переставить куклу в свободную клетку.
func relocate(to_cell: Vector2i) -> void:
	remove_from_board()
	cell = to_cell
	position = board.cell_feet(cell)
	board.occupy(cell, self)
	board.register_doll(self, cell.y)


func _find_targets() -> Array[Node2D]:
	var max_dist := INF if def.attack_range == 0 else (def.attack_range + 0.5) * Board.CELL_SIZE.x
	return board.enemies_ahead(cell.y, position.x, max_dist)


func _attack(targets: Array[Node2D]) -> void:
	var damage := def.damage * damage_mult
	match def.attack_kind:
		DollDef.AttackKind.PROJECTILE:
			var projectile: Projectile = PROJECTILE_SCENE.instantiate()
			projectile.setup(board, cell.y, position + MUZZLE, damage)
			get_parent().add_child(projectile)
		DollDef.AttackKind.HITSCAN:
			# Луч пробивает весь лайн: урон получают все враги впереди.
			for enemy: Enemy in targets:
				enemy.take_damage(damage)
			_spawn_beam(board.field_size().x - position.x, Color(1, 0.85, 0.4), 2.0)
		DollDef.AttackKind.MELEE:
			# Удар задевает всех врагов в радиусе, в том числе за стоящей впереди куклой.
			for enemy: Enemy in targets:
				enemy.take_damage(damage)
			_spawn_beam((def.attack_range + 0.5) * Board.CELL_SIZE.x, Color(1, 1, 1, 0.6), 6.0)


func _spawn_beam(length: float, color: Color, width: float) -> void:
	var beam := Beam.new()
	beam.setup(position + MUZZLE, length, color, width)
	get_parent().add_child(beam)


func _on_damaged(_amount: float) -> void:
	# После урона кукла какое-то время не может начать движение.
	lane_mover.stun(def.move_lock_on_hit)
	_update_tint()
	_sprite.self_modulate = Color(2, 1.4, 1.4)
	create_tween().tween_property(_sprite, "self_modulate", Color.WHITE, FLASH_TIME)


func _on_died() -> void:
	remove_from_board()
	Events.doll_died.emit(self)
	queue_free()


## Цвет спрайта: выделение и (у разрушенной куклы) стадия повреждения.
## Пока это заглушка: когда появятся кадры 70/40/20% HP, здесь будет смена кадра.
func _update_tint() -> void:
	var tint := Color.WHITE
	if def.attack_kind == DollDef.AttackKind.NONE:
		var stage := 0
		for threshold in BROKEN_STAGES:
			if health.ratio() <= threshold:
				stage += 1
		tint = tint.darkened(stage * 0.18)
	if rage_left > 0.0:
		tint = tint * Color(1.3, 0.75, 0.75)
	if is_selected:
		tint = tint.lightened(0.25)
	_sprite.modulate = tint
