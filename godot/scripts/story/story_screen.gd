class_name StoryScreen
extends Control
## 劇情畫面：背景、人物、名牌、逐字顯示的對話框。點對話框或按空白鍵／Enter 看下一句。
## 右上角：自動播放、快轉、對話紀錄、選單。遇到戰鬥會打開對戰前畫面，打完再接回來。

signal line_shown(index: int)

const HOME := "res://scenes/hub/hub.tscn"
const BATTLE := preload("res://scenes/battle/battle.tscn")
const TYPE_SPEED := 50.0   ## 每秒顯示幾個字
const AUTO_BASE := 1.4         ## 自動播放：整句顯示完後等幾秒
const AUTO_PER_CHAR := 0.045  ## 句子越長等越久
const AUTO_ON := Color("ffd400")
const TEXT_INK := Color("1d1726")
const NARRATOR_INK := Color("3a3245")
const TEXT_TOP := 109.0
const LINE3_UP := 24.0

static var start_index := 0   ## 從第幾句開始（起始畫面設定）

var index := 0
var typing := false

var auto := false
var battle: BattleScreen      ## 戰鬥中才有

var _shown := 0.0
var _auto_wait := 0.0

@onready var background: TextureRect = $Background
@onready var cast: StoryCast = $Cast
@onready var scene_title: Label = $SceneTitle
@onready var box: TextureRect = $Box
@onready var text: Label = $Box/Text
@onready var name_tag: Control = $Box/NameTag
@onready var next: Control = $Box/Next
@onready var fight_hint: Label = $Box/Next/Fight
@onready var overlay: StoryOverlay = $Overlay
@onready var vs: VsScreen = $Vs
@onready var result: ResultScreen = $Result
@onready var auto_button: TextureButton = $Buttons/Auto


func _ready() -> void:
	box.gui_input.connect(_on_box_input)
	auto_button.pressed.connect(func(): set_auto(not auto))
	$Buttons/Skip.pressed.connect(skip)
	$Buttons/Log.pressed.connect(func(): overlay.show_log(index))
	$Buttons/Menu.pressed.connect(overlay.show_menu)
	overlay.home_pressed.connect(_go_home)
	vs.start_pressed.connect(start_battle)
	result.reward_taken.connect(_on_reward_taken)
	result.retry_pressed.connect(start_battle)
	result.home_pressed.connect(_go_home)
	result.next_pressed.connect(_next_after_battle)
	result.survey_pressed.connect(_open_survey)
	for b: TextureButton in $Buttons.get_children():
		b.pivot_offset = b.size / 2
		b.mouse_entered.connect(func(): b.scale = Vector2.ONE * 1.06)
		b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
	var icon: Control = $Box/Next/Icon
	var bob := icon.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(icon, "position:y", 9.0, 0.5)
	bob.tween_property(icon, "position:y", 0.0, 0.5)
	Sound.music("story")
	show_line(start_index, true)


## 正在對話中（沒有打開選單、對戰前畫面、戰鬥或勝敗畫面）
func _talking() -> bool:
	return not (overlay.visible or vs.visible or result.visible or battle != null)


func _process(delta: float) -> void:
	if not _talking():
		return
	if not typing:
		_count_auto(delta)
		return
	_shown += delta * TYPE_SPEED
	text.visible_characters = int(_shown)
	if _shown >= text.text.length():
		_finish_typing()


func show_line(i: int, first := false) -> void:
	index = i
	StoryRun.index = i
	StoryRun.save()
	var line: Dictionary = StoryData.lines()[i]
	var who := StoryData.speaker(line.who)
	background.texture = StoryData.background(line)
	scene_title.text = line.scene
	cast.show_line(i, first)
	name_tag.visible = not who.is_empty()
	if not who.is_empty():
		$Box/NameTag/Fill.color = Color(who.color)
		$Box/NameTag/Name.text = who.name
	text.text = line.text
	text.position.y = TEXT_TOP - (LINE3_UP if text.get_line_count() > 2 else 0.0)   # 三行時往上移一點，不貼著下框
	text.add_theme_color_override("font_color", NARRATOR_INK if who.is_empty() else TEXT_INK)
	fight_hint.visible = StoryData.battle_of(line) != ""
	text.visible_characters = 0
	_shown = 0.0
	typing = true
	next.hide()
	line_shown.emit(i)


## 字還沒跑完：直接顯示整句；已經跑完：下一句
func advance() -> void:
	if typing:
		_finish_typing()
	elif StoryData.battle_of(StoryData.lines()[index]) != "":
		set_auto(false)
		vs.open(StoryData.battle_of(StoryData.lines()[index]), background.texture)
	elif StoryData.is_end(index):
		set_auto(false)
		StoryRun.done = true
		StoryRun.cleared = true
		StoryRun.save()
		result.show_end(StoryData.data().survey_url)
	else:
		show_line(index + 1)


func _finish_typing() -> void:
	typing = false
	text.visible_characters = -1
	next.show()
	_auto_wait = 0.0


func _on_box_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()


func set_auto(on: bool) -> void:
	auto = on
	_auto_wait = 0.0
	auto_button.self_modulate = AUTO_ON if on else Color.WHITE


## 自動播放：整句顯示完等一下，自己換下一句。到戰鬥前會停下來
func _count_auto(delta: float) -> void:
	if not auto:
		return
	if StoryData.battle_of(StoryData.lines()[index]) != "":
		set_auto(false)
		return
	_auto_wait += delta
	if _auto_wait >= AUTO_BASE + text.text.length() * AUTO_PER_CHAR:
		advance()


## 快轉：跳到下一場戰鬥前，或劇情的最後一句
func skip() -> void:
	set_auto(false)
	var i := index
	while not StoryData.is_end(i) and StoryData.battle_of(StoryData.lines()[i]) == "":
		i += 1
	if i == index:
		_finish_typing()
	else:
		show_line(i)


## 用瀏覽器打開試玩問卷
func _open_survey() -> void:
	OS.shell_open(StoryData.data().survey_url)


func _go_home() -> void:
	get_tree().change_scene_to_file(HOME)


## 空白鍵／Enter 看下一句；Esc 開關選單
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if overlay.visible:
			overlay.close()
		else:
			overlay.show_menu()
	elif event.is_action_pressed("ui_accept"):   # 按住不放不會一直跳
		get_viewport().set_input_as_handled()
		if _talking():
			advance()


# ====== 戰鬥 ======

## 從對戰前畫面進入戰鬥：用目前的 HP 和輔助技能開打
func start_battle() -> void:
	var line: Dictionary = StoryData.lines()[index]
	_show_story(false)
	battle = BATTLE.instantiate()
	add_child(battle)
	battle.finished.connect(_on_battle_finished)
	battle.quit_pressed.connect(_go_home)
	battle.start({"monster": StoryData.battle_of(line), "hp": StoryRun.hp, "skills": StoryRun.owned,
		"bg": StoryData.BG.get(line.bg, "Void"), "story": true})


func _on_battle_finished(winner) -> void:
	var monster: String = battle.g.P[1].char_id
	var left: int = battle.g.P[0].hp
	battle.queue_free()
	battle = null
	if winner != 0:
		result.show_lose(monster)   # StoryRun.hp 還是進場時的數字，重打就用它
		return
	StoryRun.hp = left
	if monster == "m_lord":
		result.show_clear(background.texture)
	else:
		result.show_win(monster, background.texture, left, ResultScreen.draw_rewards(StoryRun.owned))


## 選好輔助技能：回血、記下技能，接回劇情
func _on_reward_taken(skill_id: String) -> void:
	StoryRun.hp = ResultScreen.healed(StoryRun.hp)
	if skill_id != "":
		StoryRun.owned.append(skill_id)
	_next_after_battle()


func _next_after_battle() -> void:
	_show_story(true)
	Sound.music("story")   # 勝利畫面還是戰鬥音樂，回到對話才換
	show_line(index + 1, true)


func _show_story(on: bool) -> void:
	vs.hide()
	result.hide()
	for c: Control in [background, cast, scene_title, box, $Buttons]:
		c.visible = on
