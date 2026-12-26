extends Control
## 主畫面左下角的「測試」按鈕（開發用）：從序章的某一段開始，或進入戰鬥測試。
## 從這裡開始玩不會寫存檔，不影響真正的進度。
## 只有在 Godot 裡執行時看得到，正式匯出後不會出現。

const BATTLE := "res://scenes/dev/battle_dev.tscn"
const START_POINTS := [["從頭開始", "P01"], ["第一場戰鬥前", "P24"], ["第一場戰鬥後", "P26"],
	["第二場戰鬥前", "P36"], ["第二場戰鬥後", "P38"], ["魔王戰前", "P42"], ["魔王戰後", "P44"]]

var list := VBoxContainer.new()


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	var toggle := _button("測試", func(): list.visible = not list.visible)
	add_child(toggle)
	add_child(list)
	list.name = "List"
	list.hide()
	for p in START_POINTS:
		list.add_child(_button("序章：" + p[0], func(): owner.play_test(_line_index(p[1]))))
	list.add_child(_button("戰鬥測試", func(): get_tree().change_scene_to_file(BATTLE)))
	list.reset_size()
	list.position = Vector2(0, -list.get_combined_minimum_size().y - 10)


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_size_override("font_size", 40)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.75)
	box.set_content_margin_all(12)
	b.add_theme_stylebox_override("normal", box)
	b.pressed.connect(action)
	return b


func _line_index(id: String) -> int:
	for i in StoryData.lines().size():
		if StoryData.lines()[i].id == id:
			return i
	return 0
