extends SceneTree
## Генерирует картинки-заглушки в assets/placeholder/.
## Запуск из папки проекта:
##   godot --headless --script res://tools/make_placeholders.gd
## Готовые файлы можно перезаписывать: если размер совпадает, сцены не ломаются.

const OUT_DIR := "res://assets/placeholder/"

# имя: [ширина, высота, цвет]
const SPRITES := {
	# окружение и интерфейс
	"background": [480, 270, Color("2b3a2a")],
	"forest_strip": [400, 52, Color("1c2a1e")],
	"panel_dolls": [200, 30, Color("4a3b2f")],
	"panel_doll_slot": [145, 24, Color("5c4a3a")],
	"panel_resource_slot": [44, 22, Color("5c4a3a")],
	"table": [480, 67, Color("3d2a1f")],
	"table_hand_slot": [202, 58, Color("1a1210")],
	"table_deck_slot": [68, 58, Color("1a1210")],
	"card_back": [64, 86, Color("6e1a2a")],
	"card_face": [64, 86, Color("d8ccb4")],
	"cell_light": [32, 30, Color("4f6b3f")],
	"cell_dark": [32, 30, Color("466138")],
	"icon_mana": [8, 8, Color("4fa3e0")],
	"icon_parts": [8, 8, Color("e0d4c0")],
	# куклы
	"doll_magican": [32, 42, Color("7a5cc9")],
	"doll_engeneer": [32, 42, Color("c99a3c")],
	"doll_fighter": [32, 42, Color("c0453a")],
	"doll_broken": [32, 42, Color("8c8378")],
	# враги
	"zombie_warrior": [32, 42, Color("c2b48a")],
	"zombie_tank": [32, 42, Color("6b5a80")],
	"zombie_summoner": [32, 42, Color("3f8f9f")],
	"zombie_berserker": [32, 42, Color("a8452f")],
	# снаряды
	"projectile_magic": [6, 4, Color("c8b4ff")],
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for sprite_name: String in SPRITES:
		var spec: Array = SPRITES[sprite_name]
		var img := _make(spec[0], spec[1], spec[2])
		var path := OUT_DIR + sprite_name + ".png"
		var err := img.save_png(path)
		print("%s %s" % ["OK  " if err == OK else "FAIL", path])
	quit()


## Заливка цветом с рамкой в 1 пиксель потемнее, чтобы были видны границы.
func _make(w: int, h: int, color: Color) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(color.darkened(0.45))
	if w > 2 and h > 2:
		img.fill_rect(Rect2i(1, 1, w - 2, h - 2), color)
	return img
