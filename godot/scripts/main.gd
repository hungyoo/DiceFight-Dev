extends Control
## 起始畫面：目前是環境測試畫面，加上「玩序章」和「戰鬥測試」的按鈕。
## 打開 Godot 按 F5（執行專案）會看到這個畫面。第 5 步會換成正式的主畫面。

const VERSION := "0.1.0"
const BATTLE := "res://scenes/dev/battle_dev.tscn"
const STORY := "res://scenes/story/story.tscn"
## 測試用：從序章的哪一句開始
const START_POINTS := [["從頭開始", "P01"], ["第一場戰鬥前", "P24"], ["第一場戰鬥後", "P26"],
	["第二場戰鬥前", "P36"], ["第二場戰鬥後", "P38"], ["魔王戰前", "P42"], ["魔王戰後", "P44"]]

@onready var info: Label = $Info


func _ready() -> void:
	info.text = "Godot 版 v%s　環境設定成功！\nGodot %s" % [VERSION, Engine.get_version_info().string]
	var story := _button("StoryButton", "玩序章", Rect2(1280, 940, 560, 150), 72)
	var from := OptionButton.new()
	from.name = "StartPoint"
	from.position = Vector2(1880, 940)
	from.size = Vector2(560, 150)
	from.add_theme_font_size_override("font_size", 52)
	from.get_popup().add_theme_font_size_override("font_size", 52)
	for p in START_POINTS:
		from.add_item(p[0])
	add_child(from)
	story.pressed.connect(func():
		StoryRun.reset()
		StoryScreen.start_index = _line_index(START_POINTS[from.selected][1])
		get_tree().change_scene_to_file(STORY))
	var battle := _button("BattleButton", "進入戰鬥測試", Rect2(1280, 1130, 1160, 150), 72)
	battle.pressed.connect(func(): get_tree().change_scene_to_file(BATTLE))
	story.grab_focus()  # 直接按 Enter 也可以


func _button(node_name: String, text: String, rect: Rect2, font_size: int) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", font_size)
	add_child(b)
	return b


func _line_index(id: String) -> int:
	for i in StoryData.lines().size():
		if StoryData.lines()[i].id == id:
			return i
	return 0


func _unhandled_input(event: InputEvent) -> void:
	# 按 Esc 關閉遊戲（方便測試）
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
