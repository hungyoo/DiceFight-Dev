class_name BattleScreen
extends Control
## 戰鬥畫面：把規則引擎（Battle）的狀態畫出來，並把玩家的操作交給它。規則都在 scripts/core/，這裡不算規則。
## 位置都用設計稿座標（2560×1440），直接在編輯器裡拖動節點就能調整版面。
## 勝利、失敗畫面不在這裡，由劇情畫面（scripts/story/）接手。
##
## 一回合：選猜拳卡 → 出拳 → 進攻方出牌／防守方減傷 → 結算 → 下一回合

signal finished(winner)   ## 分出勝負（0 赤羽、1 怪物、null 同歸於盡）
signal quit_pressed        ## 在選單按了「放棄戰鬥」

const HERO_ID := "akabane"
const DEFAULT_SETUP := {"monster": "m_cloud", "hp": GameData.STORY_HP, "skills": []}
const BG := "res://art/UI/Story/Story_BG_%s.webp"
const HERO_ART := "res://art/Character/RedWind/RedWind_%s.webp"
const MONSTER_ART := "res://art/Monster/%s.webp"
const STANCE_ART := "res://art/UI/Battle/Battle_Stance_%s.webp"
const STANCE_FILE := {"atk": "Scissors", "grb": "Paper", "def": "Rock"}
const TAG_STAGE := preload("res://art/UI/Battle/Battle_Tag_Stage.webp")
const TAG_ATTACK := preload("res://art/UI/Battle/Battle_Tag_Attack.webp")
const TAG_DEFEND := preload("res://art/UI/Battle/Battle_Tag_Defend.webp")
const GLOW := preload("res://scripts/battle/glow.gdshader")
const HAND_ENDED := Vector2(0, 455)   ## 結算時手牌往下退多少
const CENTER_ENDED := 790.0           ## 結算時提示移到結算區下方
enum { KO_NONE, KO_PLAYING, KO_DONE }

var g: Battle
var skills: Array = []    ## 已取得的輔助技能
var form2 := false        ## 黑暗魔王第二階段
var hero_skill: HeroSkill ## 主角技能「觀察」
var seq: Array = []       ## 玩家點選的牌（手牌位置，依順序）
var force_stance := ""    ## 測試用：指定怪物出的拳
var fast := false         ## 測試用：跳過所有演出

var _setup: Dictionary = {}
var _ai_pick: Dictionary = {}
var _info := ""           ## 最後點選的牌，滑鼠移開時顯示它的說明
var _hand_home := Vector2.ZERO
var _busy := false        ## 演出中，玩家不能操作
var _throwing := false    ## 猜拳演出中，上方還不能顯示結果
var _dealing := false     ## 發牌中
var _run := 0             ## 每次重新開戰加 1，讓舊的演出知道要停
var _home := {}           ## 會動的元件原本的位置
var _tweens: Array[Tween] = []
var _fx: Array[Tween] = []        ## 結算演出用的
var _ko := KO_NONE                ## 勝敗演出進度
var _bar_hp := [-1, -1]           ## 血條目前顯示的 HP，-1＝還沒顯示過
var _bar_tween: Array = [null, null]
var _hand_down := false
var _hand_tween: Tween
var _tip := ""                    ## 打開中的說明：hero 主角技能、me／mon 特性、或輔助技能編號
var _obs_hidden := 0              ## 哪一回合的觀察結果被收起來了
var _notes: Array = []            ## 這回合「洞悉」「預判」的提示
var _alert := ""                  ## 赤羽的提醒（例如魔王變身）
var _hint := ""                   ## 目前的提示內容
var _hint_off := false            ## 這則提示已經關掉了
var _say_id := 0

@onready var action: TextureButton = $Bottom/Action
@onready var hand: HandView = $Hand
@onready var rps: RpsPicker = $Rps
@onready var throw_view: ThrowView = $Throw
@onready var card_info: CardInfo = $CardInfo
@onready var reveal: RevealView = $Reveal
@onready var attack_fx: AttackFx = $AttackFx
@onready var skill_gauge: SkillGauge = $Top/Skill
@onready var panel: BattlePanel = $Panel


func _ready() -> void:
	_hand_home = hand.position
	Sound.music("battle")
	for c: Control in [$Top, $Bottom, $Hero, $Monster, $Center] + rps.get_children() + \
			["HeroStance", "MonsterStance", "HeroDie", "MonsterDie", "HeroTag", "MonsterTag", "HeroPop", "MonsterPop"].map(func(n): return $Top.get_node(n)):
		_home[c] = c.position
	hand.card_hovered.connect(func(id): card_info.show_card(id if id != "" else _info, _defending()))
	hand.card_clicked.connect(_toggle_card)
	reveal.card_hovered.connect(card_info.show_card)
	rps.picked.connect(func(_s): refresh())
	action.pressed.connect(_on_action)
	$Tip.minimum_size_changed.connect($Tip.reset_size)  # 文字換行後，框跟著縮回剛好的高度
	skill_gauge.pressed.connect(_on_skill_pressed)
	$Center/SkillPanel.cast_pressed.connect(_on_cast)
	$Center/SkillPanel.closed.connect(func():
		_obs_hidden = g.round_no
		_draw_tips())
	$Center/Say.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_hint())
	$Top/HeroTrait.pressed.connect(_toggle_tip.bind("me"))
	$Top/Settings.pressed.connect(func(): panel.show_menu())
	$Top/History.pressed.connect(func(): panel.show_history(g))
	panel.quit_pressed.connect(func(): quit_pressed.emit())
	$Top/MonsterTrait.pressed.connect(_toggle_tip.bind("mon"))
	$Bottom/Clear.pressed.connect(func():
		seq = []
		refresh())
	if g == null:
		start(DEFAULT_SETUP)


## 開始一場戰鬥。setup 可以有：
##   monster 怪物編號、hp 赤羽 HP、monster_hp 怪物 HP（不填＝滿血）、skills 輔助技能、bg 背景
##   intro 要不要播進場動畫（預設要）
##   tutorial 要不要教學提示（預設只有黑雲魔物有）、howto 第 1 回合的操作說明（預設魔王沒有）
##   story 劇情模式：分出勝負後發出 finished，由劇情畫面接手
func start(setup: Dictionary) -> void:
	_stop_anims()
	_bar_hp = [-1, -1]
	_setup = setup
	var m: Dictionary = GameData.CHAR[setup.get("monster", "m_cloud")]
	skills = setup.get("skills", []).duplicate()
	g = Battle.new([
		{"char": HERO_ID, "deck": GameData.DEFAULT_DECK, "hp": setup.get("hp", GameData.STORY_HP),
			"max": GameData.STORY_HP, "label": GameData.CHAR[HERO_ID].name, "passive": skills},
		{"char": m.id, "deck": m.deck, "hp": setup.get("monster_hp", m.hp), "max": m.hp, "ai": true, "label": m.name}])
	form2 = false
	hero_skill = HeroSkill.new(HERO_ID)
	_obs_hidden = 0
	_hint = ""
	panel.clear()
	skill_gauge.reset()
	$Background.texture = load(BG % setup.get("bg", "Void"))
	_build_skill_tags()
	_begin_round()
	if setup.get("intro", true) and not fast:
		_play_intro()


# ====== 流程 ======

## 回合開始：怪物先決定要出什麼拳（玩家看不到）
func _begin_round() -> void:
	_clear_fx()
	_hush()
	_check_form()
	_tip = ""
	hero_skill.tick(g.round_no)
	_ai_pick = BattleAI.choose(g, 1)
	if force_stance != "":
		_ai_pick = {"stance": force_stance}
	_make_notes()
	rps.selected = ""
	_busy = false
	_dealing = false
	_clear_picks()
	var old: Texture2D = $Monster.texture
	refresh()
	if g.round_no > 1 and not fast and $Monster.texture != old:
		_morph(old, 2.4 if form2 else 0.6)


## 右下角的按鈕：依目前階段做不同的事
func _on_action() -> void:
	if _busy or _ko == KO_PLAYING:
		return
	match g.phase:
		"CHOOSE":
			_throw()
		"PLAY":
			if _attacking() and g.step_play(seq):
				_advance(true)
		"BLOCK":
			if _defending() and g.step_block(seq):
				_advance(true)
		"RESOLVE":
			_advance(true)
		"ROUND_END":
			g.next_round()
			_begin_round()
		"GAME_OVER":
			if not _setup.get("story", false):   # 劇情模式由劇情畫面接手
				start(_setup)


## 出拳：擲骰演出 → 翻拳 → 上方顯示結果 → 發牌 → 進攻方出牌。平手時自動進下一回合
func _throw() -> void:
	if rps.selected == "" or not g.step_choose([{"stance": rps.selected}, _ai_pick]):
		return
	var run := _run
	var roll: Array = g.rep.roll
	_tip = ""
	_hush()
	_busy = true
	_throwing = true
	refresh()
	if not fast:
		throw_view.play_throw(roll)
		Sound.sfx("dice")
		if not await _wait(1.3, run): return
		if roll.any(func(x): return x.rr != null):
			throw_view.show_reroll(roll)
			if not await _wait(1.0, run): return
			throw_view.pick_reroll(roll)
			if not await _wait(0.9, run): return
	g.step_matchup()
	var tie: bool = g.rep.winner == null
	if not fast:
		throw_view.show_result(roll, g.rep.winner, _result_text())
		Sound.sfx("dice_stop")
		if not await _wait(0.8, run): return
	_throwing = false
	refresh()
	if not fast:
		throw_view.play_out()
		_animate_matchup()
		if not await _wait(1.5 if tie else 0.9, run): return
	throw_view.reset()
	if tie:
		g.next_round()
		_begin_round()
		return
	if not fast:
		_dealing = true
		refresh()
		var deck: Vector2 = $Bottom/Deck.position + Vector2(170, 90) - _hand_home
		if not await _wait(hand.deal(g.P[0].new_idx, deck), run): return
	_advance(false)


## 等待 t 秒；期間如果重新開戰（run 變了）就回傳 false，中止舊的演出
func _wait(t: float, run: int) -> bool:
	if t > 0.0:
		await get_tree().create_timer(t).timeout
	return run == _run


func _result_text() -> String:
	if g.rep.winner == null:
		return tr("平手！雙方都不能出牌")
	var by_stance: bool = g.rep.reason == "stance"
	if g.rep.winner == 0:
		return (tr("克制！") if by_stance else tr("比點勝！")) + tr("赤羽進攻")
	return (tr("被克制！") if by_stance else tr("比點輸！")) + tr("赤羽防守")


# ====== 主角技能、輔助技能提示、特性說明 ======

## 點六角形或 GO：打開／收起技能說明
func _on_skill_pressed() -> void:
	if _busy or _ko == KO_PLAYING:
		return
	_tip = "" if _tip == "hero" else "hero"
	_draw_tips()


func _on_cast() -> void:
	if _busy or not hero_skill.cast(g):
		return
	_tip = ""
	refresh()


## 觀察發動中，而且這回合還沒被收起來
func _observing() -> bool:
	return hero_skill.data.id == "observe" and hero_skill.active(g.round_no) and g.phase == "CHOOSE" \
		and not _busy and _obs_hidden != g.round_no


## 點特性或輔助技能標籤：在旁邊顯示說明，再點一次或點別處收起
func _toggle_tip(key: String) -> void:
	_tip = "" if _tip == key else key
	_draw_tips()


func _draw_tips() -> void:
	var panel: SkillPanel = $Center/SkillPanel
	panel.hide()
	if _tip == "hero":
		panel.show_info(hero_skill, g)
	elif _observing():
		panel.show_observe(hero_skill, g, _ai_pick.stance)
	var box: PanelContainer = $Tip
	box.visible = _tip != "" and _tip != "hero"
	if not box.visible:
		return
	var title := ""
	var text := ""
	var pos := Vector2(262, 272)
	match _tip:
		"me":
			title = tr("特性「%s」") % g.P[0].char_data().trait
			text = g.P[0].char_data().desc
		"mon":
			title = tr("特性「%s」") % g.P[1].char_data().trait
			text = _monster_trait_text(g.P[1])
			pos = Vector2(2295 - box.custom_minimum_size.x, 274)
		_:
			title = tr("輔助技能「%s」") % GameData.SKILL[_tip].name
			text = GameData.SKILL[_tip].desc + tr("（本關持續生效）")
			pos = Vector2(275, 282 + skills.find(_tip) * 74)
	box.get_node("Text").text = "[color=#ffd400]%s[/color]\n%s" % [title, CardInfo.with_fists(text)]
	box.position = pos
	box.reset_size()


## 怪物特性說明：故意不把出拳習慣講白，讓玩家自己觀察（跟網頁版 monTraitText 一樣）
func _monster_trait_text(m: Fighter) -> String:
	match m.char_id:
		"m_lord": return tr("擁有「層疊之軀」（減傷 +3）；HP 降低後出拳方式似乎會改變")
		"m_guard": return tr("擁有「鐵壁」（減傷 +3）；出拳習慣：觀察看看")
		"m_cloud": return m.char_data().desc
	return tr("出拳有固定習慣，觀察戰鬥紀錄找出規律")


## 點畫面其他地方就收起說明
func _input(event: InputEvent) -> void:
	if _tip == "" or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var keep: Array = [skill_gauge.button, skill_gauge.go, $Top/HeroTrait, $Top/MonsterTrait] + $Top/Skills.get_children()
	if _tip == "hero":
		keep.append($Center/SkillPanel)
	for c: Control in keep:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(event.position):
			return
	_tip = ""
	_draw_tips()


## 「洞悉」「預判」：每回合開始算一次。用畫面自己的亂數，不影響戰鬥的骰子
func _make_notes() -> void:
	_notes = []
	var foe: Fighter = g.P[1]
	if skills.has("peek") and not foe.hand.is_empty():
		var c: Dictionary = GameData.CARD[foe.hand.pick_random()]
		_notes.append(tr("「洞悉」：%s 手上有「%s」（%d 點，傷害 %d，減傷 %d）") % [foe.label, c.name, c.pts, c.dmg, c.block])
	if skills.has("predict"):
		var no: Array = GameData.STANCES.filter(func(s): return s != _ai_pick.stance)
		_notes.append(tr("「預判」：%s 本回合不會出 %s") % [foe.label, GameData.TYPES[no.pick_random()].label])


## 赤羽的提醒（紅框），優先於教學提示
func _say(text: String) -> void:
	_alert = text


func _hush() -> void:
	_alert = ""


## 教學提示：只有第一場（黑雲魔物）有，依目前該做的事換內容
func _tutor_text() -> String:
	if not _setup.get("tutorial", g.P[1].char_id == "m_cloud"):
		return ""
	if g.phase == "CHOOSE":
		if g.round_no == 2 and hero_skill.can_use(g):
			return tr("猜不到牠要出什麼嗎？點左上角的[y]眼睛[/y]發動「[y]%s[/y]」，接下來 %d 回合都能看穿牠的拳！") % [hero_skill.data.name, hero_skill.data.dur]
		return tr("牠好像很愛出 ✊……出 ✋ 就能克制牠，成為[y]進攻方[/y]！") if g.round_no == 1 else \
			tr("看穿對手的出拳習慣，就能一直壓制牠。手上的牌也可以當作選拳參考。")
	if _attacking():
		return tr("點數骰決定這回合能出幾點的牌。依序點選手牌，排成 [y]1→2[/y]、[y]2→3[/y] 或 [y]1→2→3[/y] 的升冪會觸發技能！")
	if _defending():
		return tr("被克制了，這回合我們是[y]防守方[/y]。別慌，可以依升冪順序出牌來[y]減傷[/y]，減傷會累加。") if g.rep.reason == "stance" else \
			tr("出一樣的拳，但點數比較小，這回合我們是[y]防守方[/y]。別慌，可以依升冪順序出牌來[y]減傷[/y]，減傷會累加。")
	if g.phase == "ROUND_END":
		return tr("看看雙方各受到多少傷害。準備好就進入下一回合。")
	return ""


## 顯示赤羽的話：換成新內容時重新出現，10 秒後自動關閉，點一下也會關；開始選牌後先讓開
func _draw_hint() -> void:
	var box: PanelContainer = $Center/Say
	if _busy:
		box.hide()
		return
	var text := _alert if _alert != "" else _tutor_text()
	if text != _hint:
		_hint = text
		_hint_off = false
		_say_id += 1
		if text != "":
			_close_hint_later(_say_id)
	box.visible = text != "" and not _hint_off and seq.is_empty()
	if not box.visible:
		return
	(box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color("ff3b5c") if _alert != "" else Color("c77dff")
	text = text.replace("[y]", "[color=#ffd400]").replace("[/y]", "[/color]")
	$Center/Say/Row/Text.text = CardInfo.with_fists("[color=#ffd400]%s[/color]　%s" % [g.P[0].label, text])


func _close_hint_later(id: int) -> void:
	await get_tree().create_timer(10.0).timeout
	if id == _say_id:
		_close_hint()


func _close_hint() -> void:
	_hint_off = true
	$Center/Say.hide()


## 黑暗魔王 HP 剩 2/3 以下：從下一回合開始換第二階段，只提醒一次
func _check_form() -> void:
	var m: Fighter = g.P[1]
	if m.char_id == "m_lord" and not form2 and g.round_no > 1 and m.hp <= m.max_hp * 2.0 / 3.0:
		form2 = true
		_say(tr("小心！牠的型態改變了，或許出拳的規則也變了。"))


## 換形態：舊圖發亮淡出、新圖淡入
func _morph(old: Texture2D, time: float) -> void:
	var ghost: TextureRect = $MonsterOld
	ghost.texture = old
	ghost.modulate = Color.WHITE
	ghost.show()
	var out := _fx_tween()
	out.tween_property(ghost, "modulate", Color(2.5, 2.5, 2.5, 0.0), time * 0.7)
	out.tween_callback(ghost.hide)
	$Monster.modulate = Color(2.5, 2.5, 2.5, 0.0)
	_fx_tween().tween_property($Monster, "modulate", Color.WHITE, time * 0.75).set_delay(time * 0.25)


# ====== 動畫 ======

## 進場：上下底板滑入 → 兩邊角色滑入 → 猜拳卡一張張出現
func _play_intro() -> void:
	var run := _run
	_busy = true
	refresh()
	_slide($Top, Vector2(0, -520), 0.0, 0.55)
	_slide($Bottom, Vector2(0, 640), 0.0, 0.55)
	_slide($Hero, Vector2(-820, 0), 0.55, 0.55)
	_slide($Monster, Vector2(1380, 0), 0.55, 0.55)
	for i in rps.get_child_count():
		_slide(rps.get_child(i), Vector2(0, 180), 1.15 + i * 0.1, 0.4, true)
	_slide($Center, Vector2.ZERO, 1.5, 0.3, true)
	if not await _wait(1.9, run): return
	_busy = false
	refresh()


## 上方的拳與點數由下往上淡入，ATTACK／DEFEND 標籤原地翻牌
func _animate_matchup() -> void:
	for n in ["HeroStance", "MonsterStance", "HeroDie", "MonsterDie"]:
		_slide($Top.get_node(n), Vector2(0, 182), 0.0, 0.45, true)
	for n in ["HeroTag", "MonsterTag"]:
		var tag: Control = $Top.get_node(n)
		tag.pivot_offset = tag.size / 2.0
		tag.scale.x = 0.0
		var t := _tween()
		t.tween_property(tag, "scale:x", 1.0, 0.45).set_delay(0.25).set_trans(Tween.TRANS_BACK)


## 結算演出：攻擊特效、受擊晃動、扣血數字、結算區淡入。播放中就可以按「下一回合」
func _play_hit() -> void:
	var r := g.rep
	var count: int = r.play.ids.size()
	if count > 0:
		attack_fx.play(count, r.winner)
		Sound.sfx("hit" if r.damage.max() > 0 else "block")
	for i in 2:
		if r.damage[i] > 0:
			_shake([$Hero, $Monster][i])
			_pop([$Top/HeroPop, $Top/MonsterPop][i], r.damage[i])
	reveal.modulate.a = 0.0
	_fx_tween().tween_property(reveal, "modulate:a", 1.0, 0.35)


## 受擊：左右晃動
func _shake(c: Control) -> void:
	var t := _fx_tween()
	for dx in [-24, 21, -15, 9, 0]:
		t.tween_property(c, "position:x", _home[c].x + dx, 0.09)


## 血條旁跳出扣血數字，停留到下一回合
func _pop(label: Label, damage: int) -> void:
	label.text = "-%d" % damage
	label.pivot_offset = label.size / 2.0
	label.position = _home[label] + Vector2(0, 24)
	label.scale = Vector2.ONE * 0.6
	label.modulate.a = 0.0
	label.show()
	var t := _fx_tween().set_parallel().set_ease(Tween.EASE_OUT)
	t.tween_property(label, "position", _home[label], 0.28)
	t.tween_property(label, "scale", Vector2.ONE * 1.2, 0.28)
	t.tween_property(label, "modulate:a", 1.0, 0.2)
	t.tween_property(label, "scale", Vector2.ONE, 1.1).set_delay(0.28)
	t.tween_property(label, "position", _home[label] - Vector2(0, 30), 1.1).set_delay(0.28)


## 分出勝負：停一下 → 倒下淡出 → 勝敗字樣
func _play_ko() -> void:
	var run := _run
	_ko = KO_PLAYING
	refresh()
	if not await _wait(1.0, run): return
	for i in 2:
		if g.P[i].hp > 0:
			continue
		var c: Control = [$Hero, $Monster][i]
		c.pivot_offset = c.size / 2.0
		var t := _fx_tween()
		t.tween_property(c, "modulate", Color(2.2, 2.2, 2.2, 1.0), 0.24)   # 閃一下白光
		t.tween_property(c, "modulate", Color(0.45, 0.45, 0.5, 0.0), 0.96)
		var m := _fx_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		m.tween_property(c, "position:y", _home[c].y + 760.0, 0.96).set_delay(0.24)
		m.tween_property(c, "scale", Vector2.ONE * 0.9, 0.96).set_delay(0.24)
	_fx_tween().tween_property(reveal, "modulate:a", 0.0, 1.0)
	if not await _wait(1.2, run): return
	var story: bool = _setup.get("story", false)
	if story and g.winner == 0:   # 劇情模式打贏：怪物淡出後直接進勝利畫面
		_ko = KO_DONE
		finished.emit(g.winner)
		return
	_show_ko_text()
	var text: Label = $Ko
	text.pivot_offset = text.size / 2.0
	text.scale = Vector2.ONE * 2.4
	text.modulate.a = 0.0
	var k := _fx_tween().set_parallel().set_ease(Tween.EASE_OUT)
	k.tween_property(text, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK)
	k.tween_property(text, "modulate:a", 1.0, 0.25)
	if not await _wait(0.8, run): return
	if story and not await _wait(1.2, run): return   # 讓「敗北」停一下再換畫面
	_ko = KO_DONE
	refresh()
	finished.emit(g.winner)


func _show_ko_text() -> void:
	$Ko.text = tr("勝利！") if g.winner == 0 else tr("敗北") if g.winner == 1 else tr("同歸於盡")
	Lang.fit($Ko)
	$Ko.add_theme_color_override("font_color", Color("ffd400") if g.winner == 0 else Color("9aa0b4"))
	$Ko.show()


func _fx_tween() -> Tween:
	var t := create_tween()
	_fx.append(t)
	return t


## 收掉結算演出（進下一回合或重新開戰時）
func _clear_fx() -> void:
	for t in _fx:
		t.kill()
	_fx.clear()
	attack_fx.stop()
	$Top/HeroPop.hide()
	$Top/MonsterPop.hide()
	$Ko.hide()
	$MonsterOld.hide()
	$Ko.scale = Vector2.ONE
	$Ko.modulate.a = 1.0
	reveal.modulate.a = 1.0
	_ko = KO_NONE
	for c: Control in [$Hero, $Monster]:
		c.position = _home[c]
		c.scale = Vector2.ONE
		c.modulate = Color.WHITE


## 血條縮短／變長到目前 HP；剛開戰時直接到位
func _move_bar(i: int) -> void:
	var p: Fighter = g.P[i]
	if _bar_hp[i] == p.hp:
		return
	var instant: bool = _bar_hp[i] < 0 or fast
	_bar_hp[i] = p.hp
	var box: ColorRect = [$Top/HeroHp, $Top/MonsterHp][i]
	var fill: ColorRect = box.get_node("Fill")
	var w := box.size.x * p.hp / p.max_hp
	var x := box.size.x - w if i == 0 else 0.0   # 赤羽的血條靠右、怪物的靠左，都往外側扣
	if _bar_tween[i]:
		_bar_tween[i].kill()
	if instant:
		fill.size.x = w
		fill.position.x = x
		return
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(fill, "size:x", w, 0.5)
	t.tween_property(fill, "position:x", x, 0.5)
	_bar_tween[i] = t


## 從偏移 offset 的地方滑回原位
func _slide(c: Control, offset: Vector2, delay: float, time: float, fade := false) -> void:
	c.position = _home[c] + offset
	var t := _tween()
	t.tween_property(c, "position", _home[c], time).set_delay(delay)
	if fade:
		c.modulate.a = 0.0
		t.tween_property(c, "modulate:a", 1.0, time).set_delay(delay)


func _tween() -> Tween:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tweens.append(t)
	return t


## 中止所有演出，全部回到原位
func _stop_anims() -> void:
	_run += 1
	_clear_fx()
	for t in _tweens:
		t.kill()
	_tweens.clear()
	for c: Control in _home:
		c.position = _home[c]
		c.scale = Vector2.ONE
		c.modulate.a = 1.0
	throw_view.reset()
	_busy = false
	_throwing = false
	_dealing = false


## 替怪物行動，直到需要玩家操作。
## ready_to_hit：玩家已經按過「行動」；沒有牌能減傷時，要等玩家按了才結算
func _advance(ready_to_hit: bool) -> void:
	_busy = false
	_dealing = false
	_clear_picks()
	if g.phase == "PLAY" and g.rep.winner == 1:
		g.step_play(BattleAI.play_choice(g, 1))
	if g.phase == "BLOCK" and g.rep.winner == 0:
		g.step_block(BattleAI.block_choice(g, 1))
	var hit: bool = g.phase == "RESOLVE" and (g.rep.winner == 0 or ready_to_hit)
	if hit:
		g.step_resolve()
	refresh()
	if hit and not fast:
		_play_hit()
	if g.phase == "GAME_OVER":
		if fast:
			_ko = KO_DONE
			_show_ko_text()
			refresh()
			finished.emit(g.winner)
		else:
			_play_ko()


func _toggle_card(h: int) -> void:
	if not _picking():
		return
	_info = g.P[0].hand[h]
	if seq.has(h):
		seq.erase(h)
	else:
		seq.append(h)
	refresh()


func _clear_picks() -> void:
	seq = []
	_info = ""


func _attacking() -> bool:
	return g.phase == "PLAY" and g.rep.winner == 0


func _defending() -> bool:
	return g.phase == "BLOCK" and g.rep.winner == 1


func _picking() -> bool:
	return not _busy and (_attacking() or _defending())


## 目前點選的牌合不合法、合計多少（交給規則引擎算）
func _eval(idxs: Array) -> Dictionary:
	return g.eval_play(0, idxs) if _attacking() else g.eval_block(0, idxs)


# ====== 畫面 ======

## 依目前的戰鬥狀態更新整個畫面
func refresh() -> void:
	_draw_fighters()
	_draw_matchup()
	_draw_bottom()
	_draw_hand()
	_draw_message()
	_draw_skill()
	_draw_hint()
	_draw_tips()


## 猜拳結果可以顯示在上方了嗎
func _known() -> bool:
	return g.phase != "CHOOSE" and not _throwing


func _ended() -> bool:
	return not _busy and (g.phase == "ROUND_END" or g.phase == "GAME_OVER")


func _draw_fighters() -> void:
	var p: Fighter = g.P[0]
	var m: Fighter = g.P[1]
	var pose := "普通"
	if _ended():
		pose = "嚴肅" if g.rep.damage[0] > 0 else "笑" if g.rep.damage[1] > 0 else "普通"
	$Hero.texture = load(HERO_ART % pose)
	var art := _monster_art(m)
	$Monster.texture = art
	$Top/MonsterHead/Art.texture = art
	# 黑雲魔物太暗，外圍加紫色光暈；頭像縮得比較小，光暈相對要放大
	$Monster.material = _glow(1.0) if m.char_id == "m_cloud" else null
	$Top/MonsterHead/Art.material = _glow(5.0) if m.char_id == "m_cloud" else null

	$Top/HeroName.text = p.char_data().name
	$Top/MonsterName.text = m.char_data().name
	$Top/HeroTrait.text = p.char_data().trait
	$Top/MonsterTrait.text = m.char_data().trait
	for c: Control in [$Top/HeroName, $Top/MonsterName, $Top/HeroTrait]:
		Lang.fit(c)
	Lang.fit($Top/MonsterTrait, 0.54)   # 按鈕比標籤圖寬，字要留在圖裡
	$Top/HeroAtk.text = "%02d" % p.base_atk()
	$Top/HeroDef.text = "%02d" % p.base_def()
	$Top/MonsterAtk.text = "%02d" % m.base_atk()
	$Top/MonsterDef.text = "%02d" % m.base_def()

	$Top/HeroHpText.text = "%d/%d" % [p.hp, p.max_hp]
	$Top/MonsterHpText.text = "%d/%d" % [m.hp, m.max_hp]
	_move_bar(0)
	_move_bar(1)


## 上方中央：回合數、雙方的拳與點數、攻擊／防守標籤
func _draw_matchup() -> void:
	$Top/Round.text = str(g.round_no)
	var known := _known()
	var names := ["Hero", "Monster"]
	for i in 2:
		var icon: TextureRect = $Top.get_node(names[i] + "Stance")
		var tag: TextureRect = $Top.get_node(names[i] + "Tag")
		icon.visible = known
		tag.visible = known and g.rep.winner != null
		$Top.get_node(names[i] + "Die").text = str(g.rep.roll[i].die) if known else "?"
		if known:
			icon.texture = load(STANCE_ART % STANCE_FILE[g.rep.roll[i].stance])
			tag.texture = TAG_ATTACK if g.rep.winner == i else TAG_DEFEND


## 左下角點數、牌庫、棄牌；右下角按鈕
func _draw_bottom() -> void:
	var p: Fighter = g.P[0]
	$Bottom/Deck/Text.text = str(p.draw_pile.size())
	$Bottom/Discard/Text.text = "%02d" % p.discard.size()
	var ev := _eval(seq) if _picking() else {}
	var extra := 0
	if not _known() or g.rep.winner == null:
		$Bottom/Budget/Text.text = "?"
	else:
		var base: int = g.rep.roll[0].budget
		var total: int = ev.get("budget", base)
		extra = total - base  # 升冪技能加的點數
		$Bottom/Budget/Text.text = "%d/%d" % [ev.get("spent", 0), total]
	$Bottom/Bonus.visible = extra > 0
	$Bottom/Bonus/Text.text = "+%d" % extra
	$Bottom/Clear.visible = not seq.is_empty()
	action.visible = (not _busy or g.phase == "CHOOSE") and _ko != KO_PLAYING
	if g.phase == "GAME_OVER" and _setup.get("story", false):
		action.hide()
	match g.phase:
		"CHOOSE": _set_action(tr("出拳"), rps.selected != "")
		"ROUND_END": _set_action(tr("下一回合"), true)
		"GAME_OVER": _set_action(tr("再打一次"), true)
		_: _set_action(tr("行動"), ev.get("ok", true))


func _set_action(text: String, enabled: bool) -> void:
	$Bottom/Action/Text.text = text
	Lang.fit($Bottom/Action/Text, 0.82, 60 if text.length() <= 2 or Lang.is_en() else 46)
	action.disabled = not enabled
	action.modulate = Color.WHITE if enabled else Color(0.45, 0.45, 0.5, 0.4)


## 選拳時顯示猜拳卡，其他時候顯示手牌
func _draw_hand() -> void:
	var choosing := g.phase == "CHOOSE"
	rps.visible = choosing
	rps.locked = _busy
	hand.visible = not choosing and (not _busy or _dealing)
	hand.enabled = _picking()
	_drop_hand(_ended())
	var ids: Array = g.P[0].hand
	var blocked := []  # 點數不夠、或防守時接不上升冪的牌
	if _picking():
		for h in ids.size():
			if not seq.has(h) and not _eval(seq + [h]).ok:
				blocked.append(h)
	hand.show_hand(ids, seq, blocked)
	card_info.show_card(_info, _defending())


## 結算時手牌往下退開並變淡；其他時候在原位
func _drop_hand(down: bool) -> void:
	if down == _hand_down:
		return
	_hand_down = down
	if _hand_tween:
		_hand_tween.kill()
	if down and not fast:
		_hand_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hand_tween.tween_property(hand, "position", _hand_home + HAND_ENDED, 0.3)
		_hand_tween.tween_property(hand, "modulate:a", 0.4, 0.3)
	else:
		hand.position = _hand_home + (HAND_ENDED if down else Vector2.ZERO)
		hand.modulate.a = 0.4 if down else 1.0


## 中央的提示文字與結算區
func _draw_message() -> void:
	reveal.visible = _ended() and _ko != KO_DONE
	$Center.visible = _ended() or (not _busy or _dealing or g.phase == "CHOOSE")
	$Center.position.y = CENTER_ENDED if _ended() else _home[$Center].y
	if _ended():
		reveal.show_round(g)
	var msg := ""
	var sub := ""
	var warn := ""
	var howto: bool = g.round_no == 1 and _setup.get("howto", g.P[1].char_id != "m_lord")  # 操作說明只在第 1 回合顯示，魔王戰不顯示
	var notes := g.phase == "CHOOSE" and not _notes.is_empty()
	$Center/Notes.visible = notes
	$Center/Notes/Text.text = CardInfo.with_fists("\n".join(_notes))
	if _ended():
		pass
	elif g.phase == "CHOOSE":
		msg = tr("選一張猜拳卡，再按「出拳」") if howto else ""
	elif _picking() and not seq.is_empty():
		var ev := _eval(seq)
		if not ev.ok:
			warn = ev.reason
		if _attacking():
			sub = tr("傷害 [color=#ffd400]%d[/color]") % ev.dmg
			if ev.active:
				sub += tr("・升冪 %s 成立") % g.run_text(ev)
		elif ev.ok:
			sub = tr("減傷 [color=#ffd400]%d[/color]") % ev.block
	elif _attacking():
		msg = _result_text()
		sub = tr("依序點選手牌，按「行動」") if howto else ""
	elif _defending():
		msg = _result_text()
		sub = tr("對手已蓋牌。可出 1 張，或依升冪（1→2、2→3、1→2→3）出多張減傷") if howto else ""
	elif g.phase == "RESOLVE":
		msg = tr("防守：沒有點數 ≤ %d 的牌，無法減傷") % g.rep.roll[0].budget
		sub = tr("按「行動」承受這一擊")
	$Center/Msg.text = msg
	$Center/Sub.text = sub
	$Center/Warn.text = warn
	$Center/Msg.visible = msg != ""
	$Center/Sub.visible = sub != ""
	$Center/Warn.visible = warn != ""


func _draw_skill() -> void:
	skill_gauge.show_state(hero_skill, g, 0.6 if g.round_no == 1 and _setup.get("intro", true) else 0.0, fast)


## 怪物圖：影觸依回合分裂／聚合，黑暗魔王受傷後換第二階段
func _monster_art(m: Fighter) -> Texture2D:
	var file := "Shade01/Shade01"
	match m.char_id:
		"m_shade":
			file = "Shade02/Shade02_%s形態" % ("分裂" if g.round_no % 2 == 1 else "聚合")
		"m_lord":
			file = "ShadeMaster/ShadeMaster" + ("_第二階段" if form2 else "")
	return load(MONSTER_ART % file)


## 左上角的輔助技能標籤，一個技能一條
func _build_skill_tags() -> void:
	for c in $Top/Skills.get_children():
		c.free()
	for i in skills.size():
		var tag := TextureButton.new()
		tag.texture_normal = TAG_STAGE
		tag.pressed.connect(_toggle_tip.bind(skills[i]))
		tag.position = Vector2(0, i * 74)
		$Top/Skills.add_child(tag)
		var t := Label.new()
		t.text = GameData.SKILL[skills[i]].name
		t.position = Vector2(42, 0)
		t.size = Vector2(200, 81)
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 36)
		tag.add_child(t)
		Lang.fit(t)


func _glow(scale_by: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GLOW
	mat.set_shader_parameter("inner_radius", 12.0 * scale_by)
	mat.set_shader_parameter("outer_radius", 28.0 * scale_by)
	return mat


## Esc：關掉面板；沒有面板時打開選單
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if panel.visible:
			panel.close()
		else:
			panel.show_menu()
		get_viewport().set_input_as_handled()
