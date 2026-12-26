class_name CardView
extends Control
## 一張技能卡的卡面（設計尺寸 458×640，用 scale 縮放）。
## 所有畫面的卡都用 scenes/battle/card.tscn，改卡面只要改那裡。

const ART := "res://art/Card/Card_%s.webp"
const GEM := "res://art/UI/Battle/Battle_Card_Gem_%s.webp"
const PTS_COLOR := {1: Color("1f9e48"), 2: Color("8a3ff0"), 3: Color("e8253f")}

var card_id := ""

var _shadow := StyleBoxFlat.new()


func _ready() -> void:
	_shadow.bg_color = Color.BLACK
	_shadow.set_corner_radius_all(24)
	$Shadow.add_theme_stylebox_override("panel", _shadow)
	set_glow(false)


func setup(id: String) -> void:
	card_id = id
	var c: Dictionary = GameData.CARD[id]
	$Art.texture = load(ART % id.substr(1))
	$Gem.texture = load(GEM % c.attr.capitalize())
	$Pts.text = str(c.pts)
	$Pts.add_theme_color_override("font_color", PTS_COLOR[c.pts])
	$Name.text = c.name
	Lang.fit($Name)
	$Dmg.text = str(c.dmg)
	$Block.text = str(c.block)


## 發光（滑鼠移上去時）：顏色依卡片屬性；不發光時是一般的黑色陰影
func set_glow(on: bool) -> void:
	if on:
		_shadow.shadow_color = Color(Color(GameData.ATTR[GameData.CARD[card_id].attr].color), 0.75)
		_shadow.shadow_size = 40
		_shadow.shadow_offset = Vector2.ZERO
	else:
		_shadow.shadow_color = Color(0, 0, 0, 0.45)
		_shadow.shadow_size = 18
		_shadow.shadow_offset = Vector2(0, 12)


## 不能打出的牌：蓋上半透明黑色遮罩
func set_dimmed(on: bool) -> void:
	$Dim.visible = on


## 左上角的出牌順序（1、2、3…），0＝不顯示
func set_order(n: int) -> void:
	$Order.visible = n > 0
	$Order.text = str(n)
