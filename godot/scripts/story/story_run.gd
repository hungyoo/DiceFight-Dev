class_name StoryRun
extends RefCounted
## 這一輪序章的進度：HP 和拿到的輔助技能，會一路帶到下一場戰鬥。
## 目前只記在記憶體裡，關掉遊戲就沒了；存檔在第 5 步。

static var hp: int = GameData.STORY_HP
static var owned: Array = []


static func reset() -> void:
	hp = GameData.STORY_HP
	owned = []
