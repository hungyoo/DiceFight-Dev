class_name InfoPage
extends Control
## 主畫面打開的說明頁：「卡牌資料」和「遊戲規則」。按「返回主畫面」或 Esc 關閉。
## 內容裡的數字都從 GameData 讀，改了數值這裡會跟著變。規則文字在 rules_text.gd。

const CARD := preload("res://scenes/battle/card.tscn")
const CARD_W := 280.0
const GEM := "[img=30x38]res://art/UI/Battle/Battle_Card_Gem_%s.webp[/img]"
const TAG := "[bgcolor=%s][color=white] %s [/color][/bgcolor] %s"
const PLAY_TAG := "#e0432f"
const BLOCK_TAG := "#5b6f8c"
const INK := Color("141414")
const MUTE := Color("55555f")

@onready var scroll: ScrollContainer = $Scroll
@onready var intro: Label = $Scroll/Box/Intro
@onready var columns: HBoxContainer = $Scroll/Box/Columns


func _ready() -> void:
	$Back.pressed.connect(hide)
	hide()


func show_cards() -> void:
	_open("卡牌資料", Lang.pick(
		"共 %d 種卡片。卡面左上角數字是技能點數，左下紅色是傷害、藍色是減傷，右下寶石是屬性" \
		+ "（紅＝力量、黃＝敏捷、藍＝技巧）。升冪是在出牌順序中連續打出 1→2、2→3 或 1→2→3 時觸發的技能；" \
		+ "每張卡另有出牌技能與減傷技能。",
		"There are %d cards. The top-left number is the card's points, red at the bottom left is damage, blue is Block, " \
		+ "and the gem at the bottom right is its attribute (red = Strength, yellow = Agility, blue = Technique). " \
		+ "A Chain skill triggers when you play 1→2, 2→3 or 1→2→3 in a row. Every card also has an Attack Skill and a Block Skill.") % GameData.CARDS.size())
	for i in GameData.CARDS.size():
		_box(i % 3).add_child(_card_row(GameData.CARDS[i]))


func show_rules() -> void:
	_open("遊戲規則", "")
	var sections := RulesText.sections()
	for i in sections.size():
		for s in sections[i]:
			var box := _box(i)
			box.add_child(_text("[font_size=44]%s[/font_size]" % s[0], INK, 44))
			box.add_child(_text(s[1], Color("33333b"), 32))


func _open(title: String, note: String) -> void:
	$Title.text = title
	intro.text = note
	intro.visible = note != ""
	for col in columns.get_children():
		for c in col.get_children():
			c.free()
	scroll.scroll_vertical = 0
	show()


## 在第 col 欄加一個白色方框，回傳可以放內容的容器
func _box(col: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", get_theme_stylebox("panel", "InfoBox"))
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	columns.get_child(col).add_child(panel)
	return v


func _card_row(c: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 26)
	var card: CardView = CARD.instantiate()
	var zoom := CARD_W / card.custom_minimum_size.x
	var holder := Control.new()
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = card.custom_minimum_size * zoom
	card.scale = Vector2.ONE * zoom
	holder.add_child(card)
	row.add_child(holder)
	var t := _text("\n".join([
		"[font_size=36][color=#141414]%s[/color] %s [color=#55555f]%s[/color][/font_size]" % [c.name, GEM % c.attr.capitalize(), GameData.ATTR[c.attr].name],
		"[color=#141414]%s[/color]" % tr("點數 %d　傷害 %d　減傷 %d") % [c.pts, c.dmg, c.block],
		"[color=#141414]%s[/color]　" % tr("升冪") + GameData.asc_text(c),
		TAG % [PLAY_TAG, tr("出牌技能"), c.pt],
		TAG % [BLOCK_TAG, tr("減傷技能"), c.bt]]), MUTE, 28)
	t.add_theme_constant_override("line_separation", 8)
	row.add_child(t)
	card.setup.call_deferred(c.id)   # 要等卡面放進畫面後才能填內容
	return row


func _text(bbcode: String, color: Color, font_size: int) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.add_theme_font_size_override("normal_font_size", font_size)
	t.add_theme_color_override("default_color", color)
	t.text = CardInfo.with_fists(bbcode, true)
	return t
