extends Node
## Масштаб экрана. Картинка увеличивается в целое число раз — наибольшее,
## при котором в окно влезает основная сцена 480×270. Поле и интерфейс масштабируются
## одинаково, поэтому на большом мониторе карты не становятся мельче.
## Чёрных рамок нет: всё, что осталось от окна, становится дополнительным местом
## на экране, и сцена заполняет его окружением (дом, лес, стол).

## Основная сцена, под которую рисуется арт.
const BASE_SIZE := Vector2i(480, 270)

## Текущий множитель.
var factor := 1


func _ready() -> void:
	var root := get_tree().root
	root.min_size = BASE_SIZE
	root.size_changed.connect(_update)
	_update()


func _update() -> void:
	var root := get_tree().root
	var size := root.size
	var new_factor := maxi(1, mini(size.x / BASE_SIZE.x, size.y / BASE_SIZE.y))
	if new_factor == factor and is_equal_approx(root.content_scale_factor, float(factor)):
		return
	factor = new_factor
	root.content_scale_factor = factor
