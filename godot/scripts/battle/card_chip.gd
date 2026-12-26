class_name CardChip
extends Control
## 結算區的小卡：縮圖、點數、卡名

const PTS_COLOR := {1: Color("2fbf5b"), 2: Color("9b59ff"), 3: Color("ff3b5c")}


func setup(id: String) -> void:
	var c: Dictionary = GameData.CARD[id]
	var col: Color = PTS_COLOR[c.pts]
	$Box/Art.texture = load(CardView.ART % id.substr(1))
	_tint($Box, "panel", col)
	_tint($Tag, "normal", col)
	$Tag.text = "%d %s" % [c.pts, c.name]
	Lang.fit($Tag, 0.94)


func _tint(n: Control, style: String, col: Color) -> void:
	var sb: StyleBoxFlat = n.get_theme_stylebox(style).duplicate()
	if style == "panel":
		sb.border_color = col
	else:
		sb.bg_color = col
	n.add_theme_stylebox_override(style, sb)
