extends SceneTree
## 把網頁版的英文資料 data/lang/en.js（卡片、角色、技能、劇情）轉成 godot/data/lang/en.json。改了英文後重跑一次。
## 用法：godot --headless --path godot -s res://tests/tools/export_lang.gd -- <en.js 的完整路徑>
## 加上 --check 只比對、不寫檔。介面文字不在這裡，直接改 godot/data/lang/en_ui.json。

const OUT := "res://data/lang/en.json"
const STR := "'((?:\\\\.|[^'\\\\])*)'"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var js := FileAccess.get_file_as_string(args[0]) if args.size() > 0 else ""
	if js == "":
		print("讀不到 en.js，請在 -- 後面給完整路徑")
		quit(1)
		return
	var out := {
		"cards": _named(_object(js, "const CARD_EN="), ["name", "ps", "pt", "bs", "bt"]),
		"attr": _fields(js, "ATTR\\.(\\w+)\\.(name)="),
		"characters": _named(_object(js, "const CHAR_EN="), ["name", "cls", "trait", "desc"]),
		"obs_text": _object(js, "const OBS_EN="),
		"skills": _named(_object(js, "const SKILL_EN="), ["name", "desc"]),
		"hero_skills": _fields(js, "HERO_SKILLS\\.(\\w+)\\.(\\w+)="),
		"hero_use_text": _object(js, "Object.assign(HERO_USE_TEXT,"),
		"speakers": _fields(js, "STORY_SPEAKERS\\['([^']+)'\\]\\.(name)="),
		"story": _object(js, "const STORY_EN="),
	}
	var text := JSON.stringify(out, "\t", false) + "\n"
	if "--check" in args:
		var same := FileAccess.get_file_as_string(OUT).replace("\r", "") == text
		print("英文劇情 %d 句，%s" % [out.story.size(), "與網頁版一致 ✓" if same else "與網頁版不同 ✗"])
		quit(0 if same else 1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("已匯出：卡片 %d、角色 %d、劇情 %d 句" % [out.cards.size(), out.characters.size(), out.story.size()])
	quit()


## 取出 key 後面的 {…}。JS 的寫法（單引號、鍵沒加引號）先換成 JSON；只動引號外面的字，句子內容不會被改到
func _object(js: String, key: String) -> Dictionary:
	var from := js.find(key)
	assert(from >= 0, "en.js 裡找不到 " + key)
	var out := ""
	var i := from + key.length()
	var quote := RegEx.create_from_string(STR)
	var word := RegEx.create_from_string("[A-Za-z_]\\w*")
	while true:
		var c := js[i]
		if c == "'":
			var m := quote.search(js, i)
			out += JSON.stringify(m.get_string(1).c_unescape())
			i = m.get_end()
			continue
		if c == "_" or c.to_upper() != c.to_lower():
			var m := word.search(js, i)
			out += "\"%s\"" % m.get_string()
			i = m.get_end()
			continue
		out += c
		i += 1
		if c == "}":
			break
	var data = JSON.parse_string(out)
	assert(data is Dictionary, "%s 格式讀不懂" % key)
	return data


## {編號: [一, 二]} → {編號: {欄位一: 一, 欄位二: 二}}
func _named(d: Dictionary, keys: Array) -> Dictionary:
	for id in d:
		var row := {}
		for i in keys.size():
			row[keys[i]] = d[id][i]
		d[id] = row
	return d


## 收集「某某.編號.欄位='文字'」這種一行一個的寫法
func _fields(js: String, pattern: String) -> Dictionary:
	var out := {}
	for m in RegEx.create_from_string(pattern + STR).search_all(js):
		out.get_or_add(m.get_string(1), {})[m.get_string(2)] = m.get_string(3).c_unescape()
	return out
