class_name Lang
extends RefCounted
## 語言：中文 zh、英文 en。選過的記在 user://settings.cfg；沒選過就看電腦的語言（中文用中文，其他用英文）。
##   data/lang/en.json     卡片、角色、技能、劇情的英文，由網頁版 data/lang/en.js 匯出（tests/tools/export_lang.gd）
##   data/lang/en_ui.json  介面文字「中文 → 英文」，直接改這個檔。值是兩句的清單時，前面是單數、後面是複數
## 介面文字寫中文就好：場景裡的字 Godot 會自動翻，程式裡組合的句子用 tr("中文 %d") % 數字。

const DATA := "res://data/lang/en.json"
const UI := "res://data/lang/en_ui.json"
const SETTINGS := "user://settings.cfg"

static var code := "zh"

static var _ui: Translation


## 遊戲一打開時由 GameData 呼叫，要在讀資料之前
static func start() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	var saved = cfg.get_value("game", "lang", "")
	code = saved if saved in ["zh", "en"] else "zh" if OS.get_locale_language() == "zh" else "en"
	_apply_ui()


static func is_en() -> bool:
	return code == "en"


## 玩家在設定裡選的，會記住
static func choose(lang: String) -> void:
	use(lang)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("game", "lang", lang)
	var err := cfg.save(SETTINGS)
	if err != OK:
		push_warning("設定存檔失敗：%s" % error_string(err))


## 換語言：重讀資料，最後才通知畫面更新（NOTIFICATION_TRANSLATION_CHANGED）
static func use(lang: String) -> void:
	code = lang
	GameData.load_all()
	StoryData.reload()
	_apply_ui()


## 遊戲資料的英文（中文時是空的）
static func data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA)) if is_en() else {}


## 整段文章中英文各寫一份時用
static func pick(zh: String, en: String) -> String:
	return en if is_en() else zh


## 字太長時縮小到剛好一行；短的字會回到原本的大小。文字換掉後呼叫一次就好（Label、Button 都可以）。
## ratio：可以用框的幾成寬（按鈕圖兩側有斜角時用）；size：指定原本的字級，不給就用場景裡設定的
static func fit(c: Control, ratio := 1.0, size := 0) -> void:
	if not c.has_meta("fit"):
		# 不能用 c.size：字太長時，框已經被撐大了
		c.set_meta("fit", [c.get_theme_font_size("font_size"), Vector2(c.offset_right - c.offset_left, c.offset_bottom - c.offset_top)])
	var base: int = size if size > 0 else c.get_meta("fit")[0]
	var box: Vector2 = c.get_meta("fit")[1]
	var room := box.x * ratio - c.get_theme_stylebox("normal").get_minimum_size().x
	var wide := c.get_theme_font("font").get_string_size(c.atr(c.text), HORIZONTAL_ALIGNMENT_LEFT, -1, base).x
	c.add_theme_font_size_override("font_size", base if wide <= room else int(base * room / wide))
	c.size = box


static func _apply_ui() -> void:
	if _ui:
		TranslationServer.remove_translation(_ui)   # 中文時要拿掉，不然找不到翻譯時會退回英文
		_ui = null
	if is_en():
		_ui = Translation.new()
		_ui.locale = "en"
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UI))
		for zh in table:
			if table[zh] is Array:
				_ui.add_plural_message(zh, PackedStringArray(table[zh]))
			else:
				_ui.add_message(zh, table[zh])
		TranslationServer.add_translation(_ui)
	TranslationServer.set_locale("en" if is_en() else "zh_TW")
