class_name StoryData
extends RefCounted
## 序章劇本（data/story.json，由網頁版 data/story.js 匯出）

const PATH := "res://data/story.json"
const BG_ART := "res://art/UI/Story/Story_BG_%s.webp"
## 劇本裡的背景名稱 → 背景圖。「深處」和虛無空間共用同一張
const BG := {
	"日常街道（傍晚）": "Street", "街道轉角（傍晚）": "Corner", "未知空間": "Unknown",
	"黑暗虛無空間": "Void", "黑暗虛無空間深處": "Void", "未知空間／出口": "Exit",
}

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_translate(Lang.data())
	return _data


## 換語言後重讀
static func reload() -> void:
	_data = {}


## 只換顯示用的字；背景、表情、跳轉這些欄位程式要用，保持中文
static func _translate(en: Dictionary) -> void:
	if en.is_empty():
		return
	for line in _data.prologue:
		line.text = en.story.get(line.id, line.text)
		line.scene = line.scene.replace("序章", "Prologue")
	for who in en.speakers:
		_data.speakers[who].merge(en.speakers[who], true)


static func lines() -> Array:
	return data().prologue


static func speaker(who: String) -> Dictionary:
	return data().speakers.get(who, {})


static func background(line: Dictionary) -> Texture2D:
	return load(BG_ART % BG.get(line.bg, "Void"))


## 這一句後面接哪場戰鬥（怪物編號），沒有就是空字串
static func battle_of(line: Dictionary) -> String:
	var jump: String = line.jump
	if not jump.begins_with("戰鬥："):
		return ""
	if jump.contains("黑雲"):
		return "m_cloud"
	if jump.contains("魔王"):
		return "m_lord"
	if jump.contains("魔物二") or jump.contains("影觸"):
		return "m_shade"
	return ""


static func is_end(i: int) -> bool:
	return i >= lines().size() - 1 or lines()[i].jump.begins_with("前往：")


const POSE_ART := "res://art/Character/%s/%s_%s.webp"
const MONSTER_ART := {
	"m_cloud": "res://art/Monster/Shade01/Shade01.webp",
	"m_shade": "res://art/Monster/Shade02/Shade02_分裂形態.webp",
	"m_lord": "res://art/Monster/ShadeMaster/ShadeMaster.webp",
}


## 第 i 句時畫面上有誰：chars＝{說話角色: {pose 表情, enter_at 第幾句上場}}、monster＝怪物編號或空字串。
## 每次都從第 1 句推算，從中間開始玩也會正確
static func stage_at(i: int) -> Dictionary:
	var chars := {}
	var monster := ""
	var stage: Dictionary = data().stage
	for k in i + 1:
		var line: Dictionary = lines()[k]
		for who in stage.enter:
			if stage.enter[who] == line.id:
				chars[who] = {"pose": "普通", "enter_at": k}
		if not speaker(line.who).is_empty():
			if not chars.has(line.who):
				chars[line.who] = {"pose": "普通", "enter_at": k}
			if line.pose != "":
				chars[line.who].pose = line.pose
		if stage.monster.has(line.id):
			var id = stage.monster[line.id]
			monster = id if id != null else ""
	return {"chars": chars, "monster": monster}


## 立繪；沒有這個表情的圖就用「普通」
static func pose_art(who: String, pose: String) -> Texture2D:
	var s := speaker(who)
	return load(POSE_ART % [s.code, s.code, pose if pose in s.poses else "普通"])
