extends Control
## 規則試玩（開發用）：赤羽和怪物都由電腦操作，一回合一回合看戰鬥紀錄，確認規則有沒有跑對。
## 在 Godot 打開 scenes/dev/battle_sim.tscn，按 F6 執行。

const MONS := ["m_cloud", "m_shade", "m_lord"]

var g: Battle
var mon_i := 0

@onready var log_box: RichTextLabel = $Log
@onready var status: Label = $Status
@onready var next_btn: Button = $Buttons/Next
@onready var mon_btn: Button = $Buttons/Monster


func _ready() -> void:
	next_btn.pressed.connect(_next)
	$Buttons/Auto.pressed.connect(_auto)
	mon_btn.pressed.connect(func():
		mon_i = (mon_i + 1) % MONS.size()
		_start())
	_start()


func _start() -> void:
	var m: Dictionary = GameData.CHAR[MONS[mon_i]]
	g = Battle.new([
		{"char": "akabane", "deck": GameData.DEFAULT_DECK, "hp": GameData.STORY_HP, "label": "赤羽", "ai": true},
		{"char": m.id, "deck": m.deck, "hp": m.hp, "ai": true, "label": m.name}])
	mon_btn.text = "換對手（%s）" % m.name
	log_box.clear()
	log_box.append_text("[b]赤羽 vs %s[/b]　按「下一回合」開始\n" % m.name)
	_show_status()


## 跑一回合：雙方選拳 → 猜拳 → 出牌 → 減傷 → 結算
func _next() -> void:
	if g.phase == "GAME_OVER":
		_start()
		return
	if g.phase == "ROUND_END":
		g.next_round()
	g.step_choose([BattleAI.choose(g, 0), BattleAI.choose(g, 1)])
	g.step_matchup()
	if g.phase == "PLAY":
		g.step_play(BattleAI.play_choice(g, g.rep.winner))
	if g.phase == "BLOCK":
		g.step_block(BattleAI.block_choice(g, 1 - g.rep.winner))
	if g.phase == "RESOLVE":
		g.step_resolve()
	var r := g.rep
	var T := GameData.TYPES
	log_box.append_text("\n[color=#ffd400][b]第 %d 回合[/b][/color]　赤羽 %s %d 點　vs　%s %d 點\n" % [
		g.round_no, T[r.roll[0].stance].label, r.roll[0].die, T[r.roll[1].stance].label, r.roll[1].die])
	for line in r.lines:
		log_box.append_text("　" + line + "\n")
	if g.phase == "GAME_OVER":
		log_box.append_text("\n[color=#ff6b6b][b]%s[/b][/color]　按「下一回合」重新開始\n" % ("赤羽獲勝！" if g.winner == 0 else "赤羽倒下了…" if g.winner == 1 else "同歸於盡"))
	_show_status()


## 一路打到分出勝負
func _auto() -> void:
	if g.phase == "GAME_OVER":
		_start()
	while g.phase != "GAME_OVER" and g.round_no < 60:
		_next()


func _show_status() -> void:
	var a: Fighter = g.P[0]
	var b: Fighter = g.P[1]
	status.text = "赤羽 HP %d/%d　手牌 %d　牌庫 %d　　｜　　%s HP %d/%d　手牌 %d" % [a.hp, a.max_hp, a.hand.size(), a.draw_pile.size(), b.label, b.hp, b.max_hp, b.hand.size()]
