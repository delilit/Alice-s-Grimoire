class_name Projectile
extends Sprite2D
## Снаряд куклы-мага. Летит вправо по лайну и бьёт первого врага, которого догонит.

const SPEED := 180.0  # пикселей в секунду
const HIT_RADIUS := 8.0

var board: Board
var lane: int
var damage: float


func setup(field: Board, on_lane: int, start: Vector2, amount: float) -> void:
	board = field
	lane = on_lane
	position = start
	damage = amount


func _physics_process(delta: float) -> void:
	position.x += SPEED * delta
	for enemy: Enemy in board.enemies_on_lane(lane):
		if absf(enemy.position.x - position.x) <= HIT_RADIUS:
			enemy.take_damage(damage)
			queue_free()
			return
	if position.x > board.field_size().x + Board.CELL_SIZE.x:
		queue_free()
