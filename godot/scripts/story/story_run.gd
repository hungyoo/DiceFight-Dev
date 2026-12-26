class_name StoryRun
extends RefCounted
## 這一輪序章的進度：看到第幾句、HP、拿到的輔助技能。每換一句就存檔，關掉遊戲也能接著玩。
## 存檔在 user://save.json（Windows：%APPDATA%\Godot\app_userdata\DICE FIGHT\）。
## 戰鬥打到一半不會存，回來時從那場戰鬥開打前繼續。

const PATH := "user://save.json"
const TEMP := "user://save.tmp"

static var index := 0
static var hp: int = GameData.STORY_HP
static var owned: Array = []
static var cleared := false   ## 曾經通關過（重玩也會保留）
static var done := false      ## 這一輪已經看到「序章　完」
static var saving := true     ## 從「測試」按鈕跳關時關掉，不蓋掉真正的進度


static func reset() -> void:
	index = 0
	hp = GameData.STORY_HP
	owned = []
	done = false


## 有沒有玩到一半的進度可以繼續
static func can_continue() -> bool:
	return index > 0 and not done


## 進度百分比
static func percent() -> int:
	return 100 if done else roundi(index * 100.0 / StoryData.lines().size())


static func save() -> void:
	if not saving:
		return
	# 先寫到暫存檔再換過去，寫到一半當機也不會弄壞原本的存檔
	var f := FileAccess.open(TEMP, FileAccess.WRITE)
	if f == null:
		push_warning("存檔失敗：%s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": 1, "index": index, "hp": hp, "owned": owned,
		"cleared": cleared, "done": done}))
	f.close()
	var err := DirAccess.rename_absolute(TEMP, PATH)
	if err != OK:
		push_warning("存檔失敗：%s" % error_string(err))


## 讀存檔。沒有存檔或內容壞掉時，當作全新開始
static func load_save() -> void:
	reset()
	cleared = false
	saving = true
	if not FileAccess.file_exists(PATH):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK or not json.data is Dictionary:
		push_warning("存檔讀不懂，從頭開始")
		return
	var d: Dictionary = json.data
	cleared = d.get("cleared") == true
	if not (d.get("index") is float and d.get("hp") is float and d.get("owned") is Array):
		return
	index = clampi(int(d.index), 0, StoryData.lines().size() - 1)
	hp = clampi(int(d.hp), 1, GameData.STORY_HP)
	for id in d.owned:
		if id is String and GameData.SKILL.has(id) and not owned.has(id):
			owned.append(id)
	done = d.get("done") == true
