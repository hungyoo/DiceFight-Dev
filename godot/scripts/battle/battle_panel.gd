class_name BattlePanel
extends Control
## 蓋在戰鬥上面的面板：選單、戰鬥歷程。打開時後面的戰鬥不能點。

signal quit_pressed

const WHY := {"stance": "克制", "point": "比點", "tie": "平手"}
const INK := Color("141414")
const MUTE := Color("777777")
const WIN := Color("ffd400")
const CELL := Color("e6e2ee")

var _open_rounds := {}   ## 展開了哪幾回合

@onready var menu: Control = $Menu
@onready var history: Control = $History
@onready var strip: HBoxContainer = $History/Box/Strip/Row
@onready var log_box: VBoxContainer = $History/Box/Log/Rows


func _ready() -> void:
	$Menu/Box/Resume.pressed.connect(close)
	$Menu/Box/Quit.pressed.connect(func():
		close()
		quit_pressed.emit())
	$History/Box/Head/Close.pressed.connect(close)
	close()


func close() -> void:
	hide()


func show_menu() -> void:
	menu.show()
	history.hide()
	show()


func show_history(g: Battle) -> void:
	menu.hide()
	history.show()
	show()
	var rounds: Array = g.history.filter(func(e): return e is Dictionary)   # 最新的在最前面
	$History/Box/Note.text = tr("還沒有紀錄。") if rounds.is_empty() else \
		tr("猜拳歷程（上：%s／下：%s，黃底為進攻方）　點下面的回合可以展開細節") % [g.P[0].label, g.P[1].label]
	for box in [strip, log_box]:
		for c in box.get_children():
			c.free()
	for i in range(rounds.size() - 1, -1, -1):
		strip.add_child(_strip_cell(rounds[i]))
	for e in rounds:
		_add_round(e, g)
	$History/Box/Strip.visible = not rounds.is_empty()
	# 猜拳歷程很長時，捲到最新的一回合
	await get_tree().process_frame
	$History/Box/Strip.scroll_horizontal = 1000000


func clear() -> void:
	_open_rounds = {}
	close()


## 猜拳歷程的一格：回合、雙方的拳、為什麼贏
func _strip_cell(e: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.add_child(_label("R%d" % e.round_no, 28, MUTE))
	for i in 2:
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = WIN if e.winner == i else CELL
		sb.set_corner_radius_all(14)
		sb.set_content_margin_all(6)
		p.add_theme_stylebox_override("panel", sb)
		var t := TextureRect.new()
		t.texture = load(BattleScreen.STANCE_ART % BattleScreen.STANCE_FILE[e.roll[i].stance])
		t.custom_minimum_size = Vector2(76, 76)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		p.add_child(t)
		v.add_child(p)
	v.add_child(_label(WHY[e.reason], 26, MUTE))
	return v


## 一回合的紀錄：一行摘要，點了展開詳細過程
func _add_round(e: Dictionary, g: Battle) -> void:
	var side := func(i: int) -> String:
		return tr("%s　攻擊 %d／減傷 %d／受到 %d") % [g.P[i].label, e.atk[i], e.blk[i], e.dmg[i]]
	var b := Button.new()
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_size_override("font_size", 36)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, INK)
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("ece8f4") if s == "normal" else Color("dcd4ee")
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(s, sb)
	var d := RichTextLabel.new()
	d.bbcode_enabled = true
	d.fit_content = true
	d.scroll_active = false
	d.mouse_filter = MOUSE_FILTER_IGNORE
	d.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	d.add_theme_font_size_override("normal_font_size", 32)
	d.add_theme_color_override("default_color", Color("333333"))
	var roll := " vs ".join(e.roll.map(func(r): return "%s %d" % [GameData.TYPES[r.stance].label, r.point]))
	d.text = CardInfo.with_fists("[color=#777777]%s・HP %d : %d[/color]\n%s" % [roll, e.hp[0], e.hp[1], "\n".join(e.lines)], true)
	var toggle := func(on: bool):
		_open_rounds[e.round_no] = on
		d.visible = on
		b.text = "%s R%d　%s　｜　%s" % ["▼" if on else "▶", e.round_no, side.call(0), side.call(1)]
	b.toggled.connect(toggle)
	log_box.add_child(b)
	log_box.add_child(d)
	b.set_pressed_no_signal(_open_rounds.get(e.round_no, false))
	toggle.call(b.button_pressed)


func _label(text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	return l
