class_name Parts
extends Node
## Детали кукол. Копятся во время акта, тратятся на создание кукол между актами.
## Доход в секунду: base × mult^t, где t — секунды с начала акта.
## За погибшую куклу возвращается часть её цены.

var value := 0:
	set(v):
		value = v
		Events.parts_changed.emit(value)

var _base_rate := 0.0
var _time_mult := 1.0
var _refund_ratio := 0.0
var _earning := false
var _act_time := 0.0
## Накопленная дробная часть дохода: на счёт идут только целые детали.
var _fraction := 0.0


func setup(level: LevelDef) -> void:
	_base_rate = level.parts_base_rate
	_time_mult = level.parts_time_mult
	_refund_ratio = level.doll_refund_ratio
	value = level.start_parts
	Events.act_started.connect(_on_act_started)
	Events.act_finished.connect(_on_act_finished)
	Events.doll_died.connect(_on_doll_died)


func can_afford(cost: int) -> bool:
	return value >= cost


func try_spend(cost: int) -> bool:
	if not can_afford(cost):
		return false
	value -= cost
	return true


func add(amount: int) -> void:
	value += amount


## Текущий доход в секунду.
func income_rate() -> float:
	return _base_rate * pow(_time_mult, _act_time) if _earning else 0.0


func _physics_process(delta: float) -> void:
	if not _earning:
		return
	_fraction += income_rate() * delta
	_act_time += delta
	if _fraction >= 1.0:
		var whole := floori(_fraction)
		_fraction -= whole
		add(whole)


func _on_act_started(_act_index: int) -> void:
	_earning = true
	_act_time = 0.0


func _on_act_finished(_act_index: int) -> void:
	_earning = false


func _on_doll_died(doll: Node) -> void:
	var refund := roundi((doll as Doll).def.cost * _refund_ratio)
	if refund > 0:
		add(refund)
