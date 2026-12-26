class_name Battle
extends RefCounted
## 戰鬥規則引擎：開局、抽牌、猜拳、出牌、減傷、結算、下一回合
## 只處理邏輯、不碰畫面，跟網頁版 core/battle.js 的規則一致。
##
## 一回合的流程（phase）：
##   CHOOSE（選拳）→ step_choose → ROLLED（擲完骰）→ step_matchup
##   → PLAY（進攻方出牌）→ step_play → BLOCK（防守方減傷）→ step_block
##   → RESOLVE（結算）→ step_resolve → ROUND_END → next_round → CHOOSE …
##   有人 HP 歸零 → GAME_OVER

var phase := "ROUND_START"
var round_no := 0
var history: Array = []      ## 每回合的紀錄（最新的在最前面）
var rep: Dictionary = {}     ## 本回合的結果
var winner = null            ## 勝方 0／1，平手 null
var P: Array = []            ## 兩位戰鬥者（Fighter）
var dice := Dice.new()


## setup[i] = {char, deck, hp, max, label, ai, passive}
func _init(setup: Array, seed := -1, dice_override: Dice = null) -> void:
	if dice_override:
		dice = dice_override
	if seed >= 0:
		dice.seed_with(seed)
	for i in setup.size():
		var s: Dictionary = setup[i]
		var f := Fighter.new()
		f.idx = i
		f.char_id = s.char
		f.hp = int(s.get("hp", GameData.HP))
		f.max_hp = int(s.get("max", f.hp))
		f.ai = bool(s.get("ai", false))
		f.label = s.get("label", tr("電腦") if f.ai else tr("玩家 %d") % (i + 1))
		f.passive = s.get("passive", []).duplicate()
		f.draw_pile = dice.shuffle(GameData.expand(s.deck))
		P.append(f)
	for f in P:
		draw(f, GameData.START_HAND, true)
		sort_hand(f, f.hand.size())
	start_round()


## 抽牌：牌庫空了就把棄牌洗回去
func draw(p: Fighter, n: int, initial := false) -> int:
	var got := 0
	for k in n:
		if p.draw_pile.is_empty():
			if p.discard.is_empty():
				break
			p.draw_pile = dice.shuffle(p.discard)
			p.discard = []
			if not initial:
				history.append(tr("%s 牌庫耗盡，棄牌堆洗回牌庫。") % p.label)
		p.hand.append(p.draw_pile.pop_back())
		got += 1
	return got


## 手牌依點數由小到大排列；新抽到的牌排在同點數的最右邊
func sort_hand(p: Fighter, before: int) -> void:
	var tagged := []
	for k in p.hand.size():
		tagged.append({"id": p.hand[k], "new": 1 if k >= before else 0, "k": k})
	tagged.sort_custom(func(a, b):
		var pa: int = GameData.CARD[a.id].pts
		var pb: int = GameData.CARD[b.id].pts
		if pa != pb: return pa < pb
		if a.new != b.new: return a.new < b.new
		return a.k < b.k)  # 跟網頁版一樣是穩定排序
	p.hand = tagged.map(func(x): return x.id)
	p.new_idx = []
	for k in tagged.size():
		if tagged[k].new:
			p.new_idx.append(k)


func start_round() -> void:
	round_no += 1
	rep = {}
	for p: Fighter in P:
		p.penalty = false
		p.new_idx = []
	phase = "CHOOSE"


func _tr_who(p: Fighter, id: String) -> String:
	var n: String = GameData.CHAR[id].name
	return p.label if (n.begins_with(p.label) or p.label == n or p.char_id == "akabane") else tr("%s（%s）") % [p.label, n]


func _tie_value(p: Fighter, point: int) -> int:
	return point + (GameData.ARASHI_TIE_BONUS if p.tr == "arashi" else 0)


## 選拳：choices[i] = {stance:"atk"/"grb"/"def"}；之後擲點數骰
func step_choose(choices: Array) -> bool:
	if phase != "CHOOSE":
		return false
	for i in 2:
		var c: Dictionary = choices[i] if choices[i] else {}
		if not GameData.TYPES.has(c.get("stance", "")):
			return false
	var lines := []
	var roll := []
	for i in 2:
		var p: Fighter = P[i]
		p.cur = p.next
		p.next = {"point": 0, "blockMinus": 0}
		var die := dice.d6()
		var rr = null
		if p.fx.get("reroll", false) or p.passive.has("reroll"):
			var d2 := dice.d6()
			rr = [die, d2]
			lines.append(tr("%s 輔助技能「重擲」：點數骰 %d 與 %d，取 %d") % [p.label, die, d2, maxi(die, d2)])
			die = maxi(die, d2)
		var point := die  # 比點只看骰子本身；卡牌效果只加在行動點數
		var act := maxi(1, die + int(p.cur.point))
		if p.cur.point:
			lines.append(tr("%s 上回合技能影響：行動點數 %d %s %d = %d") % [p.label, die, "+" if p.cur.point > 0 else "−", absi(p.cur.point), act])
		if p.cur.blockMinus:
			lines.append(tr("%s 上回合技能影響：本回合減傷合計 −%d") % [p.label, p.cur.blockMinus])
		p.fx = {}
		roll.append({"stance": choices[i].stance, "die": die, "point": point, "mod": int(p.cur.point), "budget": act, "rr": rr})
	rep = {"roll": roll, "lines": lines}
	phase = "ROLLED"
	return true


## 猜拳結果：相剋 → 同拳比點數 → 平手
func step_matchup() -> bool:
	if phase != "ROLLED":
		return false
	for p: Fighter in P:
		p.new_idx = []
	var r := rep
	var a: Dictionary = r.roll[0]
	var b: Dictionary = r.roll[1]
	var base := GameData.base_matchup(a.stance, b.stance)
	r.tie = [_tie_value(P[0], a.point), _tie_value(P[1], b.point)]
	if base != 0:
		r.winner = 0 if base > 0 else 1
		r.reason = "stance"
	elif r.tie[0] != r.tie[1]:
		r.winner = 0 if r.tie[0] > r.tie[1] else 1
		r.reason = "point"
	else:
		r.winner = null
		r.reason = "tie"
	if r.winner != null:
		# 每回合抽 2 張，加上「下回合多抽」；平手時不抽
		for p: Fighter in P:
			if p.hp > 0 and p.drew != round_no:
				var before: int = p.hand.size()
				var extra: int = p.pending_draw
				draw(p, GameData.DRAW_PER_ROUND + extra)
				p.pending_draw = 0
				p.drew = round_no
				p.drew_extra = extra
				sort_hand(p, before)
	var T := GameData.TYPES
	if r.reason == "stance":
		var w: int = r.winner
		r.lines.append(tr("%s 的「%s」克制「%s」，成為進攻方") % [P[w].label, T[r.roll[w].stance].label, T[r.roll[1 - w].stance].label])
		if P[w].tr == "rin":
			r.roll[w].budget += GameData.RIN_BUDGET_BONUS
			r.rinBonus = true
		if P[w].passive.has("focus"):
			r.roll[w].budget += GameData.FOCUS_BONUS
			r.focusBonus = true
			r.lines.append(tr("%s 輔助技能「集中」：出牌預算 +%d") % [P[w].label, GameData.FOCUS_BONUS])
	elif r.reason == "point":
		r.lines.append(tr("雙方都是「%s」，比點數骰 %d : %d，%s 成為進攻方") % [T[a.stance].label, r.tie[0], r.tie[1], P[r.winner].label])
		for p: Fighter in P:
			if p.tr == "arashi":
				r.lines.append(tr("%s特性「洞察」：比點數時 +%d") % [_tr_who(p, "arashi"), GameData.ARASHI_TIE_BONUS])
	else:
		r.lines.append(tr("雙方都是「%s」，點數也相同（%d : %d），平手，雙方都不能出牌") % [T[a.stance].label, r.tie[0], r.tie[1]])
		finish_round()
		return true
	if P[r.winner].penalty:
		r.lines.append(tr("%s 本回合換人，無法出牌") % P[r.winner].label)
		r.play = {"ids": [], "dmg": 0, "draws": 0, "trig": [], "runs": [], "sk": []}
		r.block = null
		r.revealed = true
		finish_round()
		return true
	phase = "PLAY"
	return true


## 升冪的下一張：點數 +1，或升冪到 3 之後接 1
static func asc_next(prev: int, pts: int, length: int) -> bool:
	return pts == prev + 1 or (prev == 3 and pts == 1 and length >= 2)


## 評估一組依序打出的手牌（手牌索引）：是否合法、升冪、傷害、抽卡
func eval_play(i: int, idxs: Array) -> Dictionary:
	var p: Fighter = P[i]
	var base: int = rep.roll[i].budget
	var out := {"ok": true, "reason": "", "ids": [], "chain": 0, "active": false, "base": base, "budget": base, "spent": 0, "dmg": 0, "draws": 0, "trig": [], "runs": [], "sk": []}
	if not _valid_idxs(p, idxs):
		out.ok = false
		out.reason = tr("選牌不正確")
		return out
	var ids: Array = idxs.map(func(h): return p.hand[h])
	out.ids = ids
	var C := GameData.CARD
	# 升冪：出牌順序中任何位置、點數依序 +1 的連續段都算（1→2、2→3、1→2→3；到 3 之後可再接 1）
	var runs := []
	var cur = null
	for k in ids.size():
		var c: Dictionary = C[ids[k]]
		out.spent += c.pts
		if cur != null and k > 0 and cur[0] + cur[1] == k and asc_next(C[ids[k - 1]].pts, c.pts, cur[1]):
			cur[1] += 1
		else:
			cur = [k, 1]
		if cur[1] >= GameData.MIN_CHAIN:
			if not runs.is_empty() and runs[-1][0] == cur[0]:
				runs[-1][1] = cur[1]
			else:
				runs.append([cur[0], cur[1]])
		var bonus := 0
		for j in ids.size():
			if _in_runs(runs, j) and C[ids[j]].asc == "pts":
				bonus += C[ids[j]].av
		out.budget = base + bonus
		if out.spent > out.budget:
			out.ok = false
			out.reason = tr("點數不足：已用 %d，預算 %d") % [out.spent, out.budget]
	out.runs = runs
	out.active = not runs.is_empty()
	for rn in runs:
		out.chain = maxi(out.chain, rn[1])
	out.trig = []
	for j in ids.size():
		out.trig.append(_in_runs(runs, j))
	var b_atk := p.base_atk() if not ids.is_empty() else 0
	out.baseAtk = b_atk
	out.dmg += b_atk
	for k in ids.size():
		var c: Dictionary = C[ids[k]]
		out.dmg += c.dmg
		if out.trig[k]:
			if c.asc == "dmg": out.dmg += c.av
			if c.asc == "draw": out.draws += c.av
	if out.active and p.tr == "hayate":
		out.dmg += GameData.HAYATE_CHAIN_BONUS
	# 卡片出牌技能（傷害加成類）
	out.sk = [tr("基礎攻擊 +%d") % b_atk] if b_atk else []
	var st: String = rep.roll[i].stance
	var add := func(id: String, v: int):
		out.dmg += v
		out.sk.append(tr("「%s」出牌技能：傷害 +%d") % [C[id].name, v])
	for k in ids.size():
		var id: String = ids[k]
		if id == "k01" and k == 0: add.call(id, 1)
		if id == "k02" and ids.size() >= 3: add.call(id, 2)
		if id == "k05" and st == "atk": add.call(id, 2)
		if id == "k06" and out.active: add.call(id, 2)
		if id == "k07" and st == "grb": add.call(id, 3)
		if id == "k10" and rep.reason == "stance": add.call(id, 2)
	return out


func run_text(ev: Dictionary) -> String:
	var parts := []
	for rn in ev.runs:
		var pts := []
		for j in range(rn[0], rn[0] + rn[1]):
			pts.append(str(GameData.CARD[ev.ids[j]].pts))
		parts.append("→".join(pts))
	return tr("、").join(parts)


func can_block_with(i: int, h: int) -> bool:
	var p: Fighter = P[i]
	return h >= 0 and h < p.hand.size() and GameData.CARD[p.hand[h]].pts <= rep.roll[i].budget


## 進攻方出牌（idxs 依出牌順序；空陣列 = 不出牌）
func step_play(idxs: Array) -> bool:
	if phase != "PLAY":
		return false
	var w: int = rep.winner
	var p: Fighter = P[w]
	var ev := eval_play(w, idxs)
	if not ev.ok:
		return false
	_discard(p, idxs)
	rep.play = ev
	var r := rep
	var PL := []
	r.playLines = PL
	var C := GameData.CARD
	if ev.ids.is_empty():
		PL.append(tr("%s 沒有出牌") % p.label)
	else:
		PL.append(tr("%s 依序打出 %s，點數 %d / %d") % [p.label, " → ".join(ev.ids.map(func(id): return tr("「%s」(%d)") % [C[id].name, C[id].pts])), ev.spent, ev.budget])
		if ev.active:
			var tl := []
			for k in ev.ids.size():
				if ev.trig[k]:
					tl.append(tr("「%s」%s") % [C[ev.ids[k]].name, GameData.asc_text(C[ev.ids[k]])])
			PL.append(tr("升冪 %s 成立！%s") % [run_text(ev), tr("、").join(tl)])
			if p.tr == "hayate":
				PL.append(tr("%s特性「豪腕」：升冪額外 +%d 傷害") % [_tr_who(p, "hayate"), GameData.HAYATE_CHAIN_BONUS])
		PL.append_array(ev.sk)
		if r.get("rinBonus", false):
			PL.append(tr("%s特性「連擊」：出牌預算 +%d") % [_tr_who(p, "rin"), GameData.RIN_BUDGET_BONUS])
	var L: Fighter = P[1 - w]
	# 攻擊牌先蓋著：防守方看不到攻擊牌就要選減傷，結算時一起揭露
	phase = "RESOLVE"
	for h in L.hand.size():
		if can_block_with(L.idx, h):
			phase = "BLOCK"
			break
	if phase == "RESOLVE":
		r.block = null
		r.blockLines = [tr("%s 沒有點數 ≤ %d 的卡，無法減傷") % [L.label, r.roll[L.idx].budget]]
	return true


## 防守方減傷：單張，或依升冪順序出多張，點數加總 ≤ 自己的行動點數
func eval_block(i: int, idxs: Array) -> Dictionary:
	var p: Fighter = P[i]
	var budget: int = rep.roll[i].budget
	var out := {"ok": true, "reason": "", "ids": [], "spent": 0, "block": 0, "budget": budget, "sk": []}
	if not _valid_idxs(p, idxs):
		out.ok = false
		out.reason = tr("選牌不正確")
		return out
	var ids: Array = idxs.map(func(h): return p.hand[h])
	out.ids = ids
	var C := GameData.CARD
	var b_def := p.base_def() if not ids.is_empty() else 0
	out.baseDef = b_def
	out.block += b_def
	for id in ids:
		out.spent += C[id].pts
		out.block += C[id].block
	if not ids.is_empty() and p.tr == "gou":
		out.block += GameData.GOU_BLOCK_BONUS
	out.sk = [tr("基礎防禦 +%d") % b_def] if b_def else []
	var ost: String = rep.roll[1 - i].stance
	var add := func(id: String, v: int):
		out.block += v
		out.sk.append(tr("「%s」減傷技能：減傷 +%d") % [C[id].name, v])
	for id in ids:
		if id == "k01" and ids.size() == 1: add.call(id, 2)
		if id == "k02": add.call(id, 2)
		if id == "k04" and ost == "grb": add.call(id, 3)
		if id == "k05" and ost == "atk": add.call(id, 2)
	if not ids.is_empty() and p.cur.blockMinus:
		var m := mini(out.block, p.cur.blockMinus)
		out.block -= m
		out.sk.append(tr("「鐵山靠」出牌技能影響：減傷 −%d") % m)
	var chain_ok := true
	for k in range(1, ids.size()):
		if not asc_next(C[ids[k - 1]].pts, C[ids[k]].pts, k):
			chain_ok = false
	if ids.size() > 1 and not chain_ok:
		out.ok = false
		out.reason = tr("多張減傷必須依升冪順序：1→2、2→3、1→2→3（到 3 之後可再接 1）")
	elif out.spent > budget:
		out.ok = false
		out.reason = tr("點數不足：已用 %d，預算 %d") % [out.spent, budget]
	return out


func step_block(idxs) -> bool:
	if phase != "BLOCK":
		return false
	if idxs is int:
		idxs = [idxs]
	var l: int = 1 - rep.winner
	var L: Fighter = P[l]
	var r := rep
	if idxs == null or idxs.is_empty():
		r.block = null
		r.blockLines = [tr("%s 不減傷") % L.label]
	else:
		var ev := eval_block(l, idxs)
		if not ev.ok:
			return false
		_discard(L, idxs)
		r.block = {"ids": ev.ids, "value": ev.block}
		var C := GameData.CARD
		var bl := [tr("%s %s打出 %s 減傷 %s%s = %d") % [L.label, tr("依序") if ev.ids.size() > 1 else "",
			" → ".join(ev.ids.map(func(id): return tr("「%s」(%d)") % [C[id].name, C[id].pts])),
			" + ".join(ev.ids.map(func(id): return str(C[id].block))),
			(tr(" + %d（%s「鐵壁」）") % [GameData.GOU_BLOCK_BONUS, GameData.CHAR.gou.name]) if L.char_id == "gou" else "", ev.block]]
		bl.append_array(ev.sk)
		r.blockLines = bl
	phase = "RESOLVE"
	return true


## 結算傷害與卡片技能
func step_resolve() -> bool:
	if phase != "RESOLVE":
		return false
	var r := rep
	var w: int = r.winner
	var W: Fighter = P[w]
	var L: Fighter = P[1 - w]
	var raw: int = r.play.dmg
	var blk = r.get("block")
	var bl: int = blk.value if blk else 0
	var pids: Array = r.play.ids
	var bids: Array = blk.ids if blk else []
	var C := GameData.CARD
	var d := maxi(0, raw - bl)
	r.revealed = true
	r.lines.append(tr("雙方同時揭露出牌"))
	r.lines.append_array(r.get("playLines", []))
	r.lines.append_array(r.get("blockLines", []))
	if pids.has("k09") and d < mini(4, raw):
		d = mini(4, raw)
		r.lines.append(tr("「重拳」出牌技能：至少造成 4 點傷害"))
	var hp_before := [P[0].hp, P[1].hp]
	var taken := [0, 0]  # 本回合各自受到的傷害
	L.hp = maxi(0, L.hp - d)
	taken[L.idx] += d
	if raw > 0:
		r.lines.append(tr("傷害 %d%s = %d，%s 受到 %d 點傷害%s") % [raw, (tr(" − 減傷 %d") % bl) if bl else "", d, L.label, d, tr("，HP 歸零") if L.hp <= 0 else tr("（剩餘 HP %d）") % L.hp])
	var dealt: int = hp_before[L.idx] - L.hp
	var sk := func(t: String): r.lines.append(t)
	var heal := func(p: Fighter, v: int, id: String, n: String):
		if p.hp <= 0:
			sk.call(tr("%s「%s」%s：已被擊倒，無法回復") % [p.label, C[id].name, n])
			return
		var b := p.hp
		p.hp = mini(p.max_hp, p.hp + v)
		sk.call(tr("%s「%s」%s：%s") % [p.label, C[id].name, n, (tr("回復 %d HP") % (p.hp - b)) if p.hp > b else tr("HP 已滿，沒有回復")])
	var hurt := func(p: Fighter, v: int, id: String, n: String):
		p.hp = maxi(0, p.hp - v)
		taken[p.idx] += v
		sk.call(tr("%s「%s」%s：%s 受到 %d 點傷害") % [L.label if p.label == W.label else W.label, C[id].name, n, p.label, v])
	# 出牌技能（結算效果）
	for id in pids:
		if id == "k03":
			W.next.point += 1
			sk.call(tr("%s「蓄氣」出牌技能：下回合行動點數 +1") % W.label)
		if id == "k04" and dealt > 0:
			L.next.point -= 1
			sk.call(tr("%s「掃腿」出牌技能：%s 下回合行動點數 −1") % [W.label, L.label])
		if id == "k08":
			heal.call(W, 2, id, tr("出牌技能"))
		if id == "k11" and dealt > 0 and not L.hand.is_empty():
			var h := int(floor(dice.rand() * L.hand.size()))
			var c: String = L.hand[h]
			L.hand.remove_at(h)
			L.discard.append(c)
			sk.call(tr("%s「過肩摔」出牌技能：%s 隨機棄掉「%s」") % [W.label, L.label, C[c].name])
		if id == "k12":
			L.next.blockMinus += 3
			sk.call(tr("%s「鐵山靠」出牌技能：%s 下回合減傷合計 −3") % [W.label, L.label])
	# 減傷技能（結算效果）
	for id in bids:
		if id == "k03":
			heal.call(L, 2, id, tr("減傷技能"))
		if id == "k06":
			L.pending_draw += 1
			sk.call(tr("%s「側踢」減傷技能：下回合多抽 1 張") % L.label)
		if id == "k07":
			W.next.point -= 1
			sk.call(tr("%s「抱摔」減傷技能：%s 下回合行動點數 −1") % [L.label, W.label])
		if id == "k08":
			hurt.call(W, 2, id, tr("減傷技能"))
		if id == "k09":
			hurt.call(W, 4, id, tr("減傷技能"))
		if id == "k10":
			L.pending_draw += 1
			sk.call(tr("%s「迴旋踢」減傷技能：下回合多抽 1 張") % L.label)
		if id == "k11":
			W.next.point -= 1
			sk.call(tr("%s「過肩摔」減傷技能：%s 下回合行動點數 −1") % [L.label, W.label])
		if id == "k12":
			var v := mini(bl, raw) / 2
			if v > 0:
				hurt.call(W, v, id, tr("減傷技能"))
	r.damage = taken
	if r.play.draws:
		W.pending_draw += r.play.draws
		r.drew = r.play.draws
		r.lines.append(tr_n("%s 升冪抽卡：下回合多抽 %d 張", "%s 升冪抽卡：下回合多抽 %d 張", r.play.draws) % [W.label, r.play.draws])
	finish_round()
	return true


func finish_round() -> void:
	var r := rep
	if not r.has("damage"):
		r.damage = [0, 0]
	var atk := [0, 0]
	var blk := [0, 0]
	if r.winner != null and r.has("play"):
		atk[r.winner] = r.play.dmg
		blk[1 - r.winner] = r.block.value if r.get("block") else 0
	var out := []
	for p: Fighter in P:
		if p.hp <= 0:
			out.append(p)
	if out.is_empty():
		for p: Fighter in P:
			if p.passive.has("cheer") and p.hp > 0 and p.hp < p.max_hp:
				var b := p.hp
				p.hp = mini(p.max_hp, p.hp + GameData.CHEER_HEAL)
				r.lines.append(tr("%s 輔助技能「鼓舞」：回復 %d HP（HP %d）") % [p.label, p.hp - b, p.hp])
	history.push_front({"round_no": round_no, "roll": r.roll, "winner": r.winner, "reason": r.reason, "lines": r.lines,
		"hp": [P[0].hp, P[1].hp], "atk": atk, "blk": blk, "dmg": r.damage.duplicate()})
	if not out.is_empty():
		winner = null if out.size() == 2 else 1 - out[0].idx
		phase = "GAME_OVER"
	else:
		phase = "ROUND_END"


func next_round() -> bool:
	if phase != "ROUND_END":
		return false
	start_round()
	return true


## 最近一回合的紀錄（沒有就回傳空字典）
func last_round() -> Dictionary:
	for e in history:
		if e is Dictionary:
			return e
	return {}


func _valid_idxs(p: Fighter, idxs: Array) -> bool:
	var seen := {}
	for h in idxs:
		if h == null or h < 0 or h >= p.hand.size() or seen.has(h):
			return false
		seen[h] = true
	return true


func _in_runs(runs: Array, j: int) -> bool:
	for rn in runs:
		if j >= rn[0] and j < rn[0] + rn[1]:
			return true
	return false


func _discard(p: Fighter, idxs: Array) -> void:
	var s := idxs.duplicate()
	s.sort()
	s.reverse()
	for h in s:
		p.discard.append(p.hand[h])
		p.hand.remove_at(h)
