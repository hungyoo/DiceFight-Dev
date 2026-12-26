extends Node
## 遊戲資料與規則參數（自動載入，名稱 GameData）
## 資料放在 res://data/*.json，跟網頁版的 data/*.js 內容一致；要改數值就改 JSON。
## 英文版時，文字會換成 data/lang/en.json 的內容（見 Lang）。

# ====== 可調整參數 ======
const HP := 50
const DECK_SIZE := 30
const MAX_COPIES := 3
const START_HAND := 5
const DRAW_PER_ROUND := 2
const DIE_SIDES := 6
const MIN_CHAIN := 2              ## 升冪至少要 1→2 兩張
const HAYATE_CHAIN_BONUS := 5     ## 「豪腕」：升冪成立時額外傷害
const RIN_BUDGET_BONUS := 2       ## 「連擊」：靠姿態克制取得出牌權時，出牌預算加成
const ARASHI_TIE_BONUS := 2       ## 「洞察」：姿態相同比點數時的加成
const GOU_BLOCK_BONUS := 3        ## 「鐵壁」：減傷值加成
const CHEER_HEAL := 2             ## 輔助技能「鼓舞」
const FOCUS_BONUS := 1            ## 輔助技能「集中」
const STORY_HP := 50
const STORY_HEAL := 20

## 三種拳：atk=剪刀 ✌️、grb=布 ✋、def=石頭 ✊
const TYPES := {
	"atk": {"label": "✌️", "name": "剪刀", "beats": "grb"},
	"grb": {"label": "✋", "name": "布", "beats": "def"},
	"def": {"label": "✊", "name": "石頭", "beats": "atk"},
}
const STANCES := ["atk", "grb", "def"]

var CARDS: Array = []          ## 卡片清單（依編號）
var CARD: Dictionary = {}      ## 卡片編號 → 卡片
var DEFAULT_DECK: Dictionary = {}
var ATTR: Dictionary = {}
var CHAR: Dictionary = {}      ## 角色／怪物編號 → 資料
var MONSTERS: Array = []
var BASE_STATS: Dictionary = {}
var OBS_TEXT: Dictionary = {}
var SKILLS: Array = []
var SKILL: Dictionary = {}
var HERO_SKILLS: Dictionary = {}
var HERO_USE_TEXT: Dictionary = {}

const INT_KEYS := ["pts", "dmg", "block", "av", "hp", "atk", "def", "charge", "dur"]


func _init() -> void:
	Lang.start()
	load_all()


func load_all() -> void:
	var c: Dictionary = _read("res://data/cards.json")
	CARDS = c.cards
	for card in CARDS:
		_ints(card)
		CARD[card.id] = card
	DEFAULT_DECK = _deck(c.default_deck)
	ATTR = c.attr

	var ch: Dictionary = _read("res://data/characters.json")
	for list in [ch.alter_egos, ch.heroes]:
		for x in list:
			CHAR[x.id] = x
	MONSTERS = ch.monsters
	for m in MONSTERS:
		_ints(m)
		m.deck = _deck(m.deck)
		CHAR[m.id] = m
	BASE_STATS = ch.base_stats
	for k in BASE_STATS:
		_ints(BASE_STATS[k])
	OBS_TEXT = ch.obs_text

	var s: Dictionary = _read("res://data/skills.json")
	SKILLS = s.skills
	for k in SKILLS:
		SKILL[k.id] = k
	HERO_SKILLS = s.hero_skills
	for k in HERO_SKILLS:
		_ints(HERO_SKILLS[k])
	HERO_USE_TEXT = s.hero_use_text
	_translate(Lang.data())


## 把資料裡的文字換成英文（只換顯示用的字，編號和數值不動）
func _translate(en: Dictionary) -> void:
	if en.is_empty():
		return
	for pair in [[CARD, en.cards], [ATTR, en.attr], [CHAR, en.characters], [SKILL, en.skills], [HERO_SKILLS, en.hero_skills]]:
		for id in pair[1]:
			pair[0][id].merge(pair[1][id], true)
	OBS_TEXT.merge(en.obs_text, true)
	HERO_USE_TEXT.merge(en.hero_use_text, true)


## 升冪技能說明，例如「傷害 +3」「下回合多抽 1 張」
func asc_text(c: Dictionary) -> String:
	match c.asc:
		"none": return tr("無")
		"draw": return tr_n("下回合多抽 %d 張", "下回合多抽 %d 張", c.av) % c.av
		"dmg": return tr("傷害 +%d") % c.av
		"pts": return tr("點數預算 +%d") % c.av
	return ""


## 猜拳比較：a 贏回傳 1、輸回傳 -1、一樣回傳 0
func base_matchup(a: String, b: String) -> int:
	if a == b:
		return 0
	return 1 if TYPES[a].beats == b else -1


## 能克制 t 的拳
func beats(t: String) -> String:
	return {"atk": "def", "grb": "atk", "def": "grb"}[t]


func deck_count(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


func deck_valid(d: Dictionary) -> bool:
	if deck_count(d) != DECK_SIZE:
		return false
	for id in d:
		if not CARD.has(id) or d[id] < 0 or d[id] > MAX_COPIES:
			return false
	return true


## 牌組 {編號: 張數} 展開成一張張的清單
func expand(d: Dictionary) -> Array:
	var out := []
	for id in d:
		for i in int(d[id]):
			out.append(id)
	return out


func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "讀不到資料檔：" + path)
	var data = JSON.parse_string(f.get_as_text())
	assert(data is Dictionary, "資料檔格式錯誤：" + path)
	return data


func _ints(d: Dictionary) -> void:
	# JSON 的數字讀進來是小數，這裡轉回整數
	for k in INT_KEYS:
		if d.has(k) and (d[k] is float):
			d[k] = int(d[k])


func _deck(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = int(d[k])
	return out
