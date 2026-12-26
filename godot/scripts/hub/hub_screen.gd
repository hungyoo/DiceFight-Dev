class_name HubScreen
extends Control
## 主畫面：章節框、出發、其他關卡、卡牌資料、規則、設定。遊戲一開始就是這裡。
## 有玩到一半的進度時，「出發!」會變成「繼續!」。
## 設定裡可以換語言，換了之後畫面會馬上更新。

const STORY := "res://scenes/story/story.tscn"
const TOAST_TIME := 1.8

var _toast_id := 0

@onready var settings: Control = $Settings
@onready var toast: PanelContainer = $Toast
@onready var page: InfoPage = $Page


func _ready() -> void:
	$Version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	_fit_picture($Chapter/Picture)
	StoryRun.load_save()
	Sound.music("story")
	_draw_text()
	$Go.pressed.connect(_on_go)
	$Settings/Panel/Box/Restart.pressed.connect(new_game)
	$Levels.pressed.connect(show_toast.bind("其他關卡即將開放"))
	$Cards.pressed.connect(page.show_cards)
	$Rules.pressed.connect(page.show_rules)
	$Gear.pressed.connect(settings.show)
	$Settings/Panel/Box/Close.pressed.connect(settings.hide)
	$Settings/Panel/Box/Quit.pressed.connect(func(): get_tree().quit())
	settings.gui_input.connect(_on_backdrop_input)
	toast.resized.connect(_center_toast)
	$Settings/Panel.resized.connect(_center_settings)
	for b: TextureButton in [$Go, $Levels, $Cards, $Rules, $Gear]:
		b.pivot_offset = b.size / 2.0
		b.mouse_entered.connect(func(): b.scale = Vector2.ONE * 1.05)
		b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
		b.button_down.connect(func(): b.scale = Vector2.ONE * 0.95)
		b.button_up.connect(func(): b.scale = Vector2.ONE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_draw_text()


func _draw_text() -> void:
	_draw_progress()
	for l: Label in [$Chapter/Title, $Chapter/Intro, $Chapter/Progress]:
		Lang.fit(l)
	for b: Control in [$Go, $Levels, $Cards, $Rules]:
		Lang.fit(b.get_node("Text"), 0.7)


## 進度文字、「出發!／繼續!」、設定裡的「從頭開始序章」
func _draw_progress() -> void:
	var going := StoryRun.can_continue()
	$Go/Text.text = "繼續!" if going else "出發!"
	$Settings/Panel/Box/Restart.visible = going
	$Chapter/Progress.visible = going or StoryRun.cleared
	$Chapter/Progress.text = "✓ 已通關" if StoryRun.cleared else \
		tr("進度 %d%%・%s HP %d/%d") % [StoryRun.percent(), GameData.CHAR[BattleScreen.HERO_ID].name, StoryRun.hp, GameData.STORY_HP]


func _on_go() -> void:
	if StoryRun.can_continue():
		_open_story(StoryRun.index)
	else:
		new_game()


## 從頭開始（通關過的紀錄會保留）
func new_game() -> void:
	StoryRun.reset()
	_open_story(0)


## 測試用：從指定的句子開始，不寫存檔
func play_test(index: int) -> void:
	StoryRun.reset()
	StoryRun.saving = false
	_open_story(index)


func _open_story(index: int) -> void:
	StoryScreen.start_index = index
	get_tree().change_scene_to_file(STORY)


func _center_settings() -> void:
	var p: Control = $Settings/Panel
	p.position = (settings.size - p.size) / 2.0


## 畫面中間的短提示，過一下自動消失
func show_toast(text: String) -> void:
	_toast_id += 1
	var id := _toast_id
	$Toast/Text.text = text
	toast.show()
	toast.reset_size()
	_center_toast()
	await get_tree().create_timer(TOAST_TIME).timeout
	if id == _toast_id:
		toast.hide()


func _center_toast() -> void:
	toast.position = Vector2(1280, 634) - toast.size / 2.0


## 章節圖裁成框內的形狀：把背景圖等比放大到蓋滿整個框
func _fit_picture(p: Polygon2D) -> void:
	var frame: Vector2 = $Chapter.size
	var art := p.texture.get_size()
	var zoom := maxf(frame.x / art.x, frame.y / art.y)
	var margin := (art * zoom - frame) / 2.0
	var uv := PackedVector2Array()
	for v in p.polygon:
		uv.append((v + margin) / zoom)
	p.uv = uv


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		settings.hide()


## Esc：關掉說明頁，或開關設定
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if page.visible:
			page.hide()
		else:
			settings.visible = not settings.visible
