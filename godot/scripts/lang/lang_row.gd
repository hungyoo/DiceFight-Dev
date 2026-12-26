extends HBoxContainer
## 設定裡的「中文／English」。目前的語言是黃字。

const ON := Color("ffd400")


func _ready() -> void:
	$Zh.pressed.connect(_pick.bind("zh"))
	$En.pressed.connect(_pick.bind("en"))
	_draw_state()


func _pick(lang: String) -> void:
	if lang != Lang.code:
		Lang.choose(lang)
		_draw_state()


func _draw_state() -> void:
	for b: Button in [$Zh, $En]:
		var on := (b == $En) == Lang.is_en()
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, ON if on else Color.WHITE)
