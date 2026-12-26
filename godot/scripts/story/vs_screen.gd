class_name VsScreen
extends Control
## 對戰前畫面：雙方立繪、HP、特性、已拿到的輔助技能。按「開始」進入戰鬥。

signal start_pressed

const HERO_ID := "akabane"
const SLIDE := 182.0        ## 兩側滑入的距離
const TAG_GAP := 228.0
const MAX_TAGS := 4
const TITLE := "[b]%s[/b]   [font_size=30][color=#6b5a7a]HP %s[/color][/font_size]"

var _anims: Array[Tween] = []
var _home := {}

@onready var glow: Material = $Monster.material   ## 只有黑雲魔物有紫色光暈
@onready var tag_sample: Control = $SkillTag
@onready var tip: PanelContainer = $Tip


func _ready() -> void:
	for c: Control in [$Hero, $Monster, $BoxL, $BoxR]:
		_home[c] = c.position
	for c: Control in [$Emblem, $Start]:
		c.pivot_offset = c.size / 2.0
	$Start.pressed.connect(func(): start_pressed.emit())
	$Start.mouse_entered.connect(func(): $Start/Text.scale = Vector2.ONE * 1.08)
	$Start.mouse_exited.connect(func(): $Start/Text.scale = Vector2.ONE)
	$Start/Text.pivot_offset = $Start/Text.size / 2.0
	tip.minimum_size_changed.connect(tip.reset_size)
	hide()


func open(monster_id: String, bg: Texture2D) -> void:
	var a: Dictionary = GameData.CHAR[HERO_ID]
	var m: Dictionary = GameData.CHAR[monster_id]
	$Background.texture = bg
	$Monster.texture = load(StoryData.MONSTER_ART[monster_id])
	$Monster.material = glow if monster_id == "m_cloud" else null
	$HeroName.text = TITLE % [a.name, "%d / %d" % [StoryRun.hp, GameData.STORY_HP]]
	$MonsterName.text = TITLE % [m.name, str(m.hp)]
	$HeroTrait/Text.text = a.trait
	$MonsterTrait/Text.text = m.trait
	Lang.fit($HeroTrait/Text, 0.9)
	Lang.fit($MonsterTrait/Text, 0.9)
	$HeroDesc.text = CardInfo.with_fists(a.desc, true)
	$MonsterDesc.text = CardInfo.with_fists(m.desc, true)
	Lang.fit($Start/Text, 0.7)
	_build_tags()
	show()
	_play()


## 已拿到的輔助技能，滑鼠移上去會顯示說明
func _build_tags() -> void:
	tip.hide()
	for c in $Skills.get_children():
		c.free()
	for i in mini(StoryRun.owned.size(), MAX_TAGS):
		var skill: Dictionary = GameData.SKILL[StoryRun.owned[i]]
		var t: Control = tag_sample.duplicate()
		t.position = Vector2(i * TAG_GAP, 0)
		t.get_node("Text").text = skill.name
		t.mouse_entered.connect(_show_tip.bind(t, skill))
		t.mouse_exited.connect(tip.hide)
		t.show()
		$Skills.add_child(t)
		Lang.fit(t.get_node("Text"), 0.9)


func _show_tip(tag: Control, skill: Dictionary) -> void:
	$Tip/Text.text = tr("[color=#ffd400]輔助技能「%s」[/color]\n%s（本關持續生效）") % [skill.name, skill.desc]
	tip.show()
	await get_tree().process_frame   # 等文字排好，才知道框有多高
	tip.position = Vector2(tag.global_position.x, tag.global_position.y - tip.size.y - 12)


## 進場：兩側滑入，VS 和「開始」彈出來
func _play() -> void:
	for t in _anims:
		t.kill()
	_anims.clear()
	for c: Control in _home:
		var from := -SLIDE if c in [$Hero, $BoxL] else SLIDE
		_anims.append(Entrance.slide(c, _home[c], Vector2(from, 0), 0.05 if c in [$BoxL, $BoxR] else 0.0))
	_anims.append(Entrance.pop($Emblem, 0.15))
	_anims.append(Entrance.pop($Start, 0.3))
