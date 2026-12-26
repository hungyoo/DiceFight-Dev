class_name HeroSkill
extends RefCounted
## 主角技能的計量表與持續回合（不碰畫面）。規則都照 data/skills.json 的 hero_skills。
##   用掉後計量表歸零；效果結束後，每過一回合回復一格，回滿才能再用。

var data: Dictionary
var charge := 0          ## 計量表目前幾格
var until := 0           ## 效果持續到第幾回合（0＝沒發動）
var _round := 0


func _init(hero_id: String) -> void:
	data = GameData.HERO_SKILLS[hero_id]
	charge = 0 if data.start == "empty" else data.charge


## 每回合開始時呼叫：效果結束後才開始回復
func tick(round_no: int) -> void:
	if round_no == _round:
		return
	if _round > 0 and not active(round_no):
		charge = mini(data.charge, charge + 1)
	_round = round_no


func active(round_no: int) -> bool:
	return round_no <= until


## 還剩幾回合（含這回合）
func left(round_no: int) -> int:
	return until - round_no + 1 if active(round_no) else 0


func full() -> bool:
	return charge >= data.charge


## 現在能不能發動：計量表要滿，而且是這個技能允許的時機
func can_use(g: Battle) -> bool:
	if not full() or active(g.round_no):
		return false
	var now := ""
	match g.phase:
		"CHOOSE": now = "rps"
		"PLAY": now = "play" if g.rep.winner == 0 else ""
		"BLOCK": now = "block" if g.rep.winner == 1 else ""
	return now != "" and data.use.has(now)


func cast(g: Battle) -> bool:
	if not can_use(g):
		return false
	charge = 0
	until = g.round_no + data.dur - 1
	return true


## 不能發動的原因（可以發動時是空字串）
func why_not(g: Battle) -> String:
	if active(g.round_no):
		return tr_n("發動中，還剩 %d 回合", "發動中，還剩 %d 回合", left(g.round_no)) % left(g.round_no)
	if not full():
		return tr("計量表回復中（%d/%d）") % [charge, data.charge]
	if can_use(g):
		return ""
	return tr("%s才能發動") % tr("、").join(data.use.map(func(u): return GameData.HERO_USE_TEXT[u]))
