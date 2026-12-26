class_name StoryOverlay
extends Control
## 蓋在對話上面的「對話紀錄」和「選單」。打開時後面的對話不能點，自動播放也會暫停。

signal home_pressed

const NAME_INK := Color("ffd400")

@onready var log_view: Control = $Log
@onready var menu: Control = $Menu
@onready var scroll: ScrollContainer = $Log/Scroll
@onready var rows: VBoxContainer = $Log/Scroll/Rows


func _ready() -> void:
	$Log/Close.pressed.connect(close)
	$Menu/Panel/Box/Close.pressed.connect(close)
	$Menu/Panel/Box/Home.pressed.connect(func(): home_pressed.emit())
	gui_input.connect(_on_backdrop_input)
	close()


func close() -> void:
	hide()


func show_menu() -> void:
	log_view.hide()
	menu.show()
	show()


## 列出第 1 句到目前這一句，打開時停在最新的一句
func show_log(index: int) -> void:
	menu.hide()
	log_view.show()
	show()
	for c in rows.get_children():
		c.free()
	for i in index + 1:
		rows.add_child(_row(StoryData.lines()[i]))
	# 文字換行後高度才會確定，等版面排好再捲到底
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _row(line: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 24)
	var who := Label.new()
	who.text = StoryData.speaker(line.who).get("name", "")
	who.custom_minimum_size.x = 194
	who.size_flags_vertical = SIZE_SHRINK_BEGIN
	who.add_theme_color_override("font_color", NAME_INK)
	var words := Label.new()
	words.text = line.text
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [who, words]:
		l.add_theme_font_size_override("font_size", 42)
		h.add_child(l)
	return h


## 點選單外面的暗處也會關
func _on_backdrop_input(event: InputEvent) -> void:
	if menu.visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()
