class_name OrbitalBeamEffect
extends CardEffect
## «Орбитальный луч»: из дома Алисы вдоль лайна бьёт луч по выбранному зомби.

const COLOR := Color(0.55, 0.9, 1.0)
const WIDTH := 4.0

## Урон по цели (решение на обсуждении 2026-11-25).
@export var damage := 100.0


func can_apply(_battle: Battle, target: Variant) -> bool:
	return is_live_enemy(target)


func apply(battle: Battle, target: Variant) -> void:
	var enemy := target as Enemy
	var beam := Beam.new()
	beam.setup(Vector2(0, enemy.position.y + Enemy.BODY_CENTER_Y), enemy.position.x, COLOR, WIDTH)
	battle.units.add_child(beam)
	enemy.take_damage(damage)
