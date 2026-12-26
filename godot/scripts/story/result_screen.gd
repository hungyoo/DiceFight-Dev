class_name ResultScreen
extends Control
## 戰鬥結束後的畫面。勝利：回血、三選一輔助技能；失敗：再挑戰一次或回主畫面；
## 通關：擊敗魔王的 STAGE CLEAR；結束：「序章　完」和問卷。

signal reward_taken(skill_id: String)
signal retry_pressed
signal home_pressed
signal next_pressed      ## STAGE CLEAR 按了「下一關」
signal survey_pressed

const CHOICES := 3
const BLUE := "#6f6bff"

var _picked := ""
var _anims: Array[Tween] = []
var _home := {}

@onready var win: Control = $Win
@onready var lose: Control = $Lose
@onready var clear: Control = $Clear
@onready var end: Control = $End
@onready var start: TextureButton = $Win/Start
@onready var cards := [$Win/Card1, $Win/Card2, $Win/Card3]
@onready var glow: Material = $Lose/Box/Monster.material   ## 只有黑雲魔物有紫色光暈


func _ready() -> void:
	for c: Control in [$Win/Hero, $Win/Bar1, $Win/Bar2, $Win/Pick, $Clear/Hero, $Clear/Box, $Clear/Name, $Clear/Line]:
		_home[c] = c.position
	$Win/Panel.pivot_offset = $Win/Panel.size * Vector2(0.6, 0.3)
	start.pivot_offset = start.size / 2.0
	Lang.fit($Win/Start/Text, 0.7)
	Lang.fit($Clear/Next/Text, 0.7)
	$Clear/Title.pivot_offset = $Clear/Title.size * Vector2(0.5, 0.6)
	$Clear/Next.pivot_offset = $Clear/Next.size / 2.0
	for card: RewardCard in cards:
		card.pivot_offset = card.size / 2.0
		card.pressed.connect(func(): _choose(card.skill_id))
	start.pressed.connect(_on_start)
	$Lose/Box/Buttons/Retry.pressed.connect(func(): retry_pressed.emit())
	$Lose/Box/Buttons/Home.pressed.connect(func(): home_pressed.emit())
	$Clear/Next.pressed.connect(func(): next_pressed.emit())
	$End/Box/Buttons/Survey.pressed.connect(func(): survey_pressed.emit())
	$End/Box/Buttons/Home.pressed.connect(func(): home_pressed.emit())
	hide()


## 還沒拿過的技能隨機抽幾個
static func draw_rewards(owned: Array) -> Array:
	var left := GameData.SKILLS.map(func(s): return s.id).filter(func(id): return not owned.has(id))
	left.shuffle()
	return left.slice(0, CHOICES)


static func healed(hp: int) -> int:
	return mini(GameData.STORY_HP, hp + GameData.STORY_HEAL)


func show_win(monster_id: String, bg: Texture2D, hp: int, rewards: Array) -> void:
	_open(win)
	$Win/Background.texture = bg
	$Win/Bar1.text = tr("擊敗") + GameData.CHAR[monster_id].name
	Lang.fit($Win/Bar1)
	$Win/Bar2.text = tr("HP 恢復   [color=%s]%d → %d[/color]") % [BLUE, hp, healed(hp)]
	for i in cards.size():
		cards[i].visible = i < rewards.size()
		if cards[i].visible:
			cards[i].setup(rewards[i])
	$Win/Pick.visible = not rewards.is_empty()
	_choose("")
	_play_win()


func show_lose(monster_id: String) -> void:
	_open(lose)
	var m: Dictionary = GameData.CHAR[monster_id]
	$Lose/Box/Monster.texture = load(StoryData.MONSTER_ART[monster_id])
	$Lose/Box/Monster.material = glow if monster_id == "m_cloud" else null
	$Lose/Box/Line.text = tr("赤羽倒在了%s面前。") % m.name
	$Lose/Box/Habit/Text.text = CardInfo.with_fists(tr("[center]%s的習性：%s[/center]") % [m.name, m.desc])
	$Lose/Box/Tip.visible = monster_id == "m_lord"   # 一次只出一張牌很難打贏魔王


func show_clear(bg: Texture2D) -> void:
	$Clear/Background.texture = bg
	_open(clear)
	_anims.append(Entrance.slide($Clear/Hero, _home[$Clear/Hero], Vector2(-182, 0)))
	_anims.append(Entrance.pop($Clear/Title, 0.1, 0.6, -6.0))
	var delay := 0.25
	for c: Control in [$Clear/Box, $Clear/Name, $Clear/Line]:
		_anims.append(Entrance.slide(c, _home[c], Vector2(0, 121), delay))
		delay += 0.05
	_anims.append(Entrance.pop($Clear/Next, 0.3))


## 「序章　完」。沒有問卷網址時不顯示問卷按鈕
func show_end(survey_url: String) -> void:
	_open(end)
	$End/Box/Buttons/Survey.visible = survey_url != ""
	$End/Box.modulate.a = 0.0
	var t := create_tween()
	t.tween_property($End/Box, "modulate:a", 1.0, 0.8)
	_anims.append(t)


## 四個畫面一次只開一個
func _open(page: Control) -> void:
	for t in _anims:
		t.kill()
	_anims.clear()
	for p: Control in [win, lose, clear, end]:
		p.visible = p == page
	show()


func _choose(id: String) -> void:
	_picked = id
	for card: RewardCard in cards:
		if card.visible:
			card.chosen = id != "" and card.skill_id == id
	start.disabled = id == "" and $Win/Pick.visible   # 技能全拿完時沒得選，直接能按
	start.self_modulate = Color(0.55, 0.55, 0.55) if start.disabled else Color.WHITE
	$Win/Start/Text.modulate = Color(0.75, 0.75, 0.75) if start.disabled else Color.WHITE


func _on_start() -> void:
	reward_taken.emit(_picked)


func _play_win() -> void:
	_anims.append(Entrance.slide($Win/Hero, _home[$Win/Hero], Vector2(-182, 0)))
	_anims.append(Entrance.pop($Win/Panel, 0.05, 0.6, -6.0))
	for c: Control in [$Win/Bar1, $Win/Bar2, $Win/Pick]:
		_anims.append(Entrance.slide(c, _home[c], Vector2(182, 0), 0.2))
	for i in cards.size():
		_anims.append(Entrance.pop(cards[i], 0.35 + i * 0.08))
	_anims.append(Entrance.pop(start, 0.3))
