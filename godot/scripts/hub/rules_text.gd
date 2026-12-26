class_name RulesText
extends RefCounted
## 規則頁的文字，中文和英文各一份：改了一邊，另一邊也要改。
## 三欄，每欄是 [標題, 內文] 的清單。{名稱} 會換成 values() 裡的數值，[v]…[/v] 是紫色重點字。


static func sections() -> Array:
	var v := values()
	return (_en() if Lang.is_en() else _zh()).map(func(col): return col.map(func(s):
		return s.map(func(t): return t.format(v).replace("[v]", "[color=#7a3fd0]").replace("[/v]", "[/color]"))))


static func values() -> Dictionary:
	var hero: Dictionary = GameData.CHAR[BattleScreen.HERO_ID]
	var base: Dictionary = GameData.BASE_STATS[BattleScreen.HERO_ID]
	var skill: Dictionary = GameData.HERO_SKILLS[BattleScreen.HERO_ID]
	var row := Lang.pick("・[v]%s[/v]：%s", "・[v]%s[/v]: %s")
	return {"hero": hero.name, "cls": hero.cls, "trait": hero.trait, "trait_desc": hero.desc,
		"hp": GameData.STORY_HP, "heal": GameData.STORY_HEAL, "sides": GameData.DIE_SIDES,
		"start": GameData.START_HAND, "draw": GameData.DRAW_PER_ROUND, "deck": GameData.deck_count(GameData.DEFAULT_DECK),
		"atk": base.atk, "def": base.def, "skill": skill.name, "skill_desc": skill.summary, "charge": skill.charge,
		"helpers": "\n".join(GameData.SKILLS.map(func(s): return row % [s.name, s.desc]))}


static func _zh() -> Array:
	return [[
		["勝利條件", "對手的 HP 歸零就獲勝；自己的 HP 歸零就落敗，同時歸零也算落敗。\n" \
			+ "{hero}的 HP 上限是 {hp}，剩下的 HP 會帶到下一場戰鬥。"],
		["出拳與擲骰", "每回合雙方先[v]暗中選擇出拳[/v]（✌️／✊／✋），再各擲一顆[v]點數骰[/v]（1～{sides}），一起揭曉。\n" \
			+ "點數骰加上技能的影響，就是這回合的[v]行動點數[/v]（最低 1）。"],
		["姿態對決", "就像猜拳：✌️ 克 ✋，✋ 克 ✊，✊ 克 ✌️。贏的一方成為[v]進攻方[/v]，輸的一方成為[v]防守方[/v]。\n" \
			+ "出一樣的拳時比點數骰，高的一方進攻；點數也相同就平手，雙方都不抽牌、不出牌，直接進入下一回合。"],
		["抽牌與牌組", "一開始有 {start} 張手牌。每回合分出攻守後，雙方各抽 {draw} 張，手牌沒有上限。\n" \
			+ "{hero}的牌組有 {deck} 張。用過的牌（含減傷的牌）進棄牌堆，牌庫抽完時再洗回來。"],
	], [
		["進攻：出牌", "進攻方把[v]行動點數當預算[/v]出牌：可以打出多張卡，技能點數加起來不能超過預算。順序自己決定，也可以不出。\n" \
			+ "每張卡造成它的傷害；有出牌時，再加上角色的基礎攻擊（{hero} +{atk}）。"],
		["升冪技能", "照順序連續打出 [v]1→2[/v]、[v]2→3[/v] 或 [v]1→2→3[/v]，這一串卡的升冪技能會全部觸發：加傷害、下回合多抽牌，或增加這回合的預算（可以接著出更多卡）。\n" \
			+ "・不一定要從第一張開始：1→1→2 會觸發後面的 1→2。\n" \
			+ "・升冪到 3 之後可以再接 1，例如 2→3→1；但單獨的 3→1 不算。\n" \
			+ "・沒有形成升冪的卡，不會觸發升冪技能。"],
		["防守：減傷", "防守方看不到對手出了什麼牌，雙方的牌會一起揭露。\n" \
			+ "可以出 1 張，或照升冪順序出多張（1→2、2→3、1→2→3），點數加起來不能超過自己的行動點數。也可以不出。\n" \
			+ "每張卡的減傷會加起來抵銷傷害；有出牌時，再加上角色的基礎防禦（{hero} +{def}）。減傷時不會觸發升冪技能。"],
	], [
		["卡片技能", "每張卡有兩個技能：[v]出牌技能[/v]在進攻打出時觸發，[v]減傷技能[/v]在防守打出時觸發。\n" \
			+ "有些技能會影響下一回合的行動點數或減傷。卡片技能和升冪技能可以同時觸發。"],
		["角色特性", "{hero}（{cls}）「[v]{trait}[/v]」：{trait_desc}。\n" \
			+ "怪物也有自己的特性和出拳習慣，戰鬥中點血條下方的特性名稱就能查看。"],
		["主角技能：{skill}", "{skill_desc}。\n計量表集滿時，在猜拳階段可以發動。效果結束後每回合回復一格，集滿 {charge} 格就能再用。"],
		["輔助技能", "打贏一場戰鬥會回復 {heal} HP，並從三個輔助技能中選一個，之後的戰鬥都有效：\n{helpers}"],
	]]


static func _en() -> Array:
	return [[
		["How to Win", "Bring the opponent's HP to 0 to win. If your own HP reaches 0 you lose, even if both sides fall at the same time.\n" \
			+ "{hero} has up to {hp} HP. Whatever is left carries over to the next battle."],
		["Fists and Dice", "Each round, both sides [v]secretly pick a fist[/v] (✌️ / ✋ / ✊) and roll a [v]point die[/v] (1–{sides}). Both are revealed together.\n" \
			+ "Your point die plus any skill effects gives your [v]Action Points[/v] for the round (minimum 1)."],
		["Stance Duel", "Just like rock-paper-scissors: ✌️ beats ✋, ✋ beats ✊, ✊ beats ✌️. The winner becomes the [v]attacker[/v] and the loser becomes the [v]defender[/v].\n" \
			+ "If both throw the same fist, the higher point die attacks. If the points match too, it's a tie: nobody draws or plays cards, and the next round begins."],
		["Drawing and Deck", "You start with {start} cards. Once attacker and defender are decided, both sides draw {draw} cards. There is no hand limit.\n" \
			+ "{hero}'s deck holds {deck} cards. Used cards (block cards included) go to the discard pile, which is shuffled back in when the deck runs out."],
	], [
		["Attacking", "The attacker spends [v]Action Points as a budget[/v]: play any number of cards as long as their total points stay within it. You choose the order, or play nothing.\n" \
			+ "Each card deals its damage. If you play at least one card, your base attack is added ({hero} +{atk})."],
		["Chain Skills", "Play [v]1→2[/v], [v]2→3[/v] or [v]1→2→3[/v] in a row and every card in that Chain triggers its Chain skill: extra damage, extra draws next round, or a bigger budget this round (so you can keep playing).\n" \
			+ "・A Chain doesn't have to start with your first card: in 1→1→2, the last 1→2 triggers.\n" \
			+ "・After a Chain reaches 3, a 1 can continue it, as in 2→3→1. But 3→1 alone doesn't count.\n" \
			+ "・Cards outside a Chain don't trigger their Chain skill."],
		["Blocking", "The defender can't see the attacker's cards. Both sides' cards are revealed together.\n" \
			+ "Play 1 card, or several in a Chain (1→2, 2→3, 1→2→3), with total points within your own Action Points. You may also play nothing.\n" \
			+ "Block values add up and cancel damage. If you play at least one card, your base defense is added ({hero} +{def}). Chain skills don't trigger when blocking."],
	], [
		["Card Skills", "Every card has two skills: the [v]Attack Skill[/v] triggers when you attack with it, and the [v]Block Skill[/v] triggers when you defend with it.\n" \
			+ "Some skills change Action Points or Block in the next round. Card skills and Chain skills can trigger together."],
		["Character Traits", "{hero} ({cls}), [v]{trait}[/v]: {trait_desc}.\n" \
			+ "Monsters have traits and fist habits of their own. In battle, click the trait name under a health bar to read about it."],
		["Hero Skill: {skill}", "{skill_desc}.\nYou can activate it in the fist phase when its gauge is full. After the effect ends, the gauge refills by one each round. At {charge} it's ready again."],
		["Support Skills", "Winning a battle restores {heal} HP and lets you choose one of three support skills. It stays active for all later battles:\n{helpers}"],
	]]
