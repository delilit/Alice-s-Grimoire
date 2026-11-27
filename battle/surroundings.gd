class_name Surroundings
extends Node2D
## Окружение вокруг основной сцены 480×270: то, что видно на экранах шире или выше базового.
## Слева дом Алисы, справа лес, сверху кроны, снизу продолжение стола.
## Пока это заглушки из простых фигур. Когда появится арт, здесь будут спрайты с запасом
## по краям.
##
## Координаты — локальные координаты сцены боя: основная сцена занимает (0, 0)–(480, 270),
## поле боя, стол и видимая область задаются из Battle через show_area().

const GROUND := Color("2e3b2e")
const HOUSE_WALL := Color("5a4636")
const HOUSE_SEAM := Color("4a382b")
const HOUSE_TRIM := Color("7a5f48")
const WINDOW := Color("e8c870")
const FOREST := Color("1f2a20")
const TREE_DARK := Color("17201a")
const TREE_LIGHT := Color("2c3d2b")
const WOOD := Color("3d2a1f")
const WOOD_SEAM := Color("30211a")
## Шаг деревьев в лесу.
const TREE_STEP := Vector2(22, 26)

## Видимая область экрана (в координатах сцены).
var _visible := Rect2()
## Поле боя: по нему решаем, где кончается дом и начинается лес.
var _field := Rect2()
## Верх стола; ниже него по всей ширине экрана тянется столешница.
var _table_top := 0.0


func show_area(visible_rect: Rect2, field: Rect2, table_top: float) -> void:
	_visible = visible_rect
	_field = field
	_table_top = table_top
	queue_redraw()


func _draw() -> void:
	draw_rect(_visible, GROUND)
	_draw_forest(Rect2(_visible.position, Vector2(_visible.size.x, _field.position.y - _visible.position.y)))
	_draw_forest(Rect2(Vector2(_field.end.x, _visible.position.y), Vector2(_visible.end.x - _field.end.x, _table_top - _visible.position.y)))
	_draw_house()
	_draw_table()


## Дом Алисы: стена с кладкой и окнами вдоль всего левого края.
func _draw_house() -> void:
	# Внутри основной сцены дом нарисован на заднике, здесь — только его продолжение влево.
	var right := 0.0
	var rect := Rect2(_visible.position.x, _visible.position.y, right - _visible.position.x, _table_top - _visible.position.y)
	if rect.size.x <= 0.0:
		return
	draw_rect(rect, HOUSE_WALL)
	var y := rect.position.y - fposmod(rect.position.y, 8.0)
	var row := 0
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), HOUSE_SEAM)
		var x := rect.end.x - (8.0 if row % 2 == 0 else 16.0)
		while x > rect.position.x:
			draw_line(Vector2(x, y), Vector2(x, y + 8.0), HOUSE_SEAM)
			x -= 16.0
		y += 8.0
		row += 1
	# Окна на высоте лайнов, если дом виден достаточно широко.
	if rect.size.x >= 28.0:
		var lane_y := _field.position.y + 6.0
		while lane_y + 16.0 < _field.end.y:
			draw_rect(Rect2(right - 22.0, lane_y, 12, 14), WINDOW)
			draw_rect(Rect2(right - 22.0, lane_y, 12, 14), HOUSE_TRIM, false, 1.0)
			draw_line(Vector2(right - 16.0, lane_y), Vector2(right - 16.0, lane_y + 14.0), HOUSE_TRIM)
			lane_y += 60.0
	draw_rect(Rect2(right, rect.position.y, 4.0, rect.size.y), HOUSE_TRIM)


## Лес: ряды ёлок со сдвигом через ряд.
func _draw_forest(area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	draw_rect(area, FOREST)
	var first_row := floori(area.position.y / TREE_STEP.y) - 1
	var last_row := ceili(area.end.y / TREE_STEP.y) + 1
	for row in range(first_row, last_row):
		var shift := TREE_STEP.x * 0.5 if row % 2 != 0 else 0.0
		var first_col := floori((area.position.x - shift) / TREE_STEP.x) - 1
		var last_col := ceili((area.end.x - shift) / TREE_STEP.x) + 1
		for col in range(first_col, last_col):
			var base := Vector2(col * TREE_STEP.x + shift, row * TREE_STEP.y)
			_draw_tree(base)


## Ёлки, которые залезают на основную сцену, закрывает задник: он рисуется поверх.
func _draw_tree(base: Vector2) -> void:
	var half := 10.0
	var height := 30.0
	var points := PackedVector2Array([
		base + Vector2(-half, 0), base + Vector2(0, -height), base + Vector2(half, 0)])
	draw_colored_polygon(points, TREE_DARK)
	draw_line(points[0], points[1], TREE_LIGHT)


## Столешница по всей ширине экрана под основной сценой.
func _draw_table() -> void:
	var rect := Rect2(_visible.position.x, _table_top, _visible.size.x, _visible.end.y - _table_top)
	if rect.size.y <= 0.0:
		return
	draw_rect(rect, WOOD)
	var y := _table_top + 12.0
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), WOOD_SEAM)
		y += 12.0
