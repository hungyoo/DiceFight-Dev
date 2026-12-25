class_name BattleAI
extends RefCounted
## 電腦對手：怪物的出拳習慣、選牌與減傷判斷（跟網頁版 core/ai.js 一致）

const DRAW_VALUE := 2.0
const CARD_COST := 0.6
const KILL_BONUS := 40.0
## 減傷技能的價值（選減傷牌時參考）
const SKV := {"k03": 1.5, "k06": 1.5, "k07": 1.5, "k08": 2.0, "k09": 3.5, "k10": 1.5, "k11": 1.5, "k12": 1.5}


## 依怪物的習慣出拳
static func habit_stance(g: Battle, i: int, hb: String) -> String:
	var p: Fighter = g.P[i]
	var o: Fighter = g.P[1 - i]
	var R := func(): return GameData.STANCES[int(floor(g.dice.rand() * 3))]
	var last := g.last_round()
	match hb:
		"rock":
			return "def" if g.dice.rand() < 0.5 else R.call()
		"rock90":
			return "def" if g.dice.rand() < 0.9 else R.call()
		"alt":
			return ("atk" if g.round_no % 2 == 1 else "def") if g.dice.rand() < 0.8 else R.call()
		"lord":
			if p.hp > p.max_hp * 2.0 / 3.0 or last.is_empty():
				return R.call()
			return GameData.beats(last.roll[1 - i].stance)
		"cycle":
			return GameData.STANCES[(g.round_no - 1) % 3] if g.dice.rand() < 0.8 else R.call()
		"mirror":
			return last.roll[1 - i].stance if (not last.is_empty() and g.dice.rand() < 0.75) else R.call()
		"guard":
			return "def" if p.hp <= p.max_hp / 2.0 else R.call()
		"boss":
			if p.hp > p.max_hp / 2.0:
				return R.call()
			var h := o.hand
			if h.has("k07") and not h.has("k05"): return GameData.beats("grb")
			if h.has("k05") and not h.has("k07"): return GameData.beats("atk")
			return GameData.beats(last.roll[1 - i].stance) if not last.is_empty() else R.call()
	return R.call()


## 選拳：怪物照習慣，其他依手牌加權隨機
static func choose(g: Battle, i: int) -> Dictionary:
	var p: Fighter = g.P[i]
	var hb: String = p.char_data().get("habit", "")
	if hb != "":
		return {"stance": habit_stance(g, i, hb)}
	var w := {"atk": 1.0, "grb": 1.0, "def": 1.0}
	if p.hand.has("k05"): w.atk += 0.5
	if p.hand.has("k07"): w.grb += 0.6
	var x: float = g.dice.rand() * (w.atk + w.grb + w.def)
	var stance := "def"
	for k in GameData.STANCES:
		if x < w[k]:
			stance = k
			break
		x -= w[k]
	return {"stance": stance}


## 進攻：試過最多 4 張的所有出牌順序，選分數最高的
static func play_choice(g: Battle, i: int) -> Array:
	var best := {"seq": [], "v": 0.0}
	_play_rec(g, i, [], best)
	return best.seq


static func _play_rec(g: Battle, i: int, seq: Array, best: Dictionary) -> void:
	var o: Fighter = g.P[1 - i]
	if not seq.is_empty():
		var ev := g.eval_play(i, seq)
		if not ev.ok:
			return
		var v: float = mini(ev.dmg, o.hp) + (KILL_BONUS if ev.dmg >= o.hp + 3 else 0.0) + ev.draws * DRAW_VALUE - seq.size() * CARD_COST
		if v > best.v:
			best.v = v
			best.seq = seq.duplicate()
	if seq.size() >= 4:
		return
	for h in g.P[i].hand.size():
		if not seq.has(h):
			_play_rec(g, i, seq + [h], best)


## 防守：看不到攻擊牌，用對手的行動點數估計傷害，選最划算的減傷
static func block_choice(g: Battle, i: int):
	var p: Fighter = g.P[i]
	var foe: Fighter = g.P[1 - i]
	var wb: int = g.rep.roll[1 - i].budget
	var dmg := 0.0
	if not foe.hand.is_empty():
		dmg = minf(wb * 3.2 + (GameData.HAYATE_CHAIN_BONUS if (foe.tr == "hayate" and wb >= 3) else 0.0), 99.0)
	var opts := []
	for h in p.hand.size():
		opts.append([h])
	var by := func(n: int) -> Array:
		var out := []
		for h in p.hand.size():
			if GameData.CARD[p.hand[h]].pts == n:
				out.append(h)
		return out
	for a in by.call(1):
		for b in by.call(2):
			opts.append([a, b])
			for c in by.call(3):
				opts.append([a, b, c])
	var best = null
	var bv := 0.0
	for o in opts:
		var ev := g.eval_block(i, o)
		if not ev.ok:
			continue
		# 計算順序跟網頁版一樣（小數加減的順序不同，平手時可能選到不同的牌）
		var s := 0.0
		for id in ev.ids:
			s = s + SKV.get(id, 0.0) - GameData.CARD[id].dmg * 0.15
		var v: float = minf(ev.block, dmg) + s - (o.size() - 1) * 1.2
		if v > bv:
			bv = v
			best = o
	return best
