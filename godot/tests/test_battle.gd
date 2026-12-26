extends Node
## 規則測試：用網頁版跑出來的整場對戰紀錄（tests/fixtures/battle_js.json），
## 讓 Godot 版用一模一樣的亂數再跑一次，逐回合比對 HP、手牌、骰子、出牌、傷害、戰鬥紀錄。
## 執行方式：在 Godot 打開 tests/test_battle.tscn 按 F6（執行目前場景），結果在下方「輸出」
## 或命令列（在 godot 資料夾）：godot --headless res://tests/test_battle.tscn

var fails := 0
var checked := 0


func _ready() -> void:
	Lang.use("zh")   # 比對資料是中文的
	var f := FileAccess.open("res://tests/fixtures/battle_js.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	for game in data.games:
		_run_game(game)
		if fails > 5:
			break
	print("比對 %d 場、%d 個回合，%s" % [data.games.size(), checked, "全部一致 ✓" if fails == 0 else "有 %d 處不一致 ✗" % fails])
	get_tree().quit(1 if fails else 0)


func _run_game(game: Dictionary) -> void:
	var cfg: Dictionary = game.cfg
	var dice := TestDice.new(int(cfg.seedA), int(cfg.seedB))
	var m: Dictionary = GameData.CHAR[cfg.mon]
	var g := Battle.new([
		{"char": cfg.pchar, "deck": GameData.DEFAULT_DECK, "hp": int(cfg.hp), "max": 50, "label": "赤羽", "passive": cfg.pas.duplicate(), "ai": true},
		{"char": cfg.mon, "deck": m.deck, "hp": m.hp, "ai": true, "label": m.name}], -1, dice)
	var rounds: Array = game.rounds
	_cmp(rounds[0], _snap(g), "%s 開局" % cfg.mon)
	var k := 1
	while g.phase != "GAME_OVER" and g.round_no < 40:
		var c := [BattleAI.choose(g, 0), BattleAI.choose(g, 1)]
		g.step_choose(c)
		g.step_matchup()
		if g.phase == "PLAY":
			g.step_play(BattleAI.play_choice(g, g.rep.winner))
		if g.phase == "BLOCK":
			g.step_block(BattleAI.block_choice(g, 1 - g.rep.winner))
		if g.phase == "RESOLVE":
			g.step_resolve()
		if k >= rounds.size():
			_fail("%s：Godot 版多打了回合" % cfg.mon)
			return
		if not _cmp(rounds[k], _snap(g), "%s 種子%d 第%d回合" % [cfg.mon, cfg.seedA, g.round_no]):
			printerr("  Godot 這回合的紀錄：\n    " + "\n    ".join(g.rep.get("lines", [])))
		checked += 1
		k += 1
		if g.phase == "ROUND_END":
			g.next_round()
	if k != rounds.size():
		_fail("%s：回合數不同（網頁 %d、Godot %d）" % [cfg.mon, rounds.size() - 1, k - 1])


func _snap(g: Battle) -> Dictionary:
	var s := {"phase": g.phase, "round": g.round_no, "winner": g.winner,
		"hp": g.P.map(func(p): return p.hp), "hand": g.P.map(func(p): return p.hand.duplicate()),
		"pile": g.P.map(func(p): return p.draw_pile.size()), "discard": g.P.map(func(p): return p.discard.duplicate()),
		"next": g.P.map(func(p): return p.next.duplicate()), "pend": g.P.map(func(p): return p.pending_draw), "rep": null}
	var r := g.rep
	if not r.is_empty():
		var pl = r.get("play")
		var bl = r.get("block")
		s.rep = {"roll": r.roll.map(func(x): return {"stance": x.stance, "die": x.die, "point": x.point, "mod": x.mod, "budget": x.budget, "rr": x.rr}),
			"winner": r.get("winner"), "reason": r.get("reason"), "lines": r.lines.duplicate(), "damage": r.get("damage"),
			"play": {"ids": pl.ids, "dmg": pl.dmg, "draws": pl.draws, "runs": pl.runs, "trig": pl.trig, "spent": pl.get("spent"), "budget": pl.get("budget")} if pl else null,
			"block": {"ids": bl.ids, "value": bl.value} if bl else null}
	return s


func _cmp(want, got, where: String, path := "") -> bool:
	if want is Dictionary and got is Dictionary:
		for key in want:
			if not _cmp(want[key], got.get(key), where, path + "." + str(key)):
				return false
		return true
	if want is Array and got is Array:
		if want.size() != got.size():
			_fail("%s %s：長度不同\n  網頁版 %s\n  Godot  %s" % [where, path, str(want), str(got)])
			return false
		for i in want.size():
			if not _cmp(want[i], got[i], where, "%s[%d]" % [path, i]):
				return false
		return true
	var same: bool
	if (want is float or want is int) and (got is float or got is int):
		same = is_equal_approx(float(want), float(got))
	elif want == null or got == null:
		same = want == null and got == null
	else:
		same = typeof(want) == typeof(got) and want == got
	if not same:
		_fail("%s %s：\n  網頁版 %s\n  Godot  %s" % [where, path, str(want), str(got)])
	return same


func _fail(msg: String) -> void:
	fails += 1
	printerr(msg)
