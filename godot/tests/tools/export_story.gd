extends SceneTree
## 把網頁版的劇本 data/story.js 轉成 godot/data/story.json。改了網頁版劇本後重跑一次。
## 用法：godot --headless --path godot -s res://tests/tools/export_story.gd -- <story.js 的完整路徑>
## 加上 --check 只比對、不寫檔。

const OUT := "res://data/story.json"
const KEYS := ["id", "scene", "bg", "who", "face", "pos", "text", "jump", "pose"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var js := FileAccess.get_file_as_string(args[0]) if args.size() > 0 else ""
	if js == "":
		print("讀不到 story.js，請在 -- 後面給完整路徑")
		quit(1)
		return
	var lines: Array = _const(js, "STORY").prologue
	var speakers: Dictionary = _const(js, "STORY_SPEAKERS")
	var stage: Dictionary = _const(js, "STORY_STAGE")
	var rows := []
	for r in lines:
		var d := {}
		for i in KEYS.size():
			d[KEYS[i]] = r[i]
		rows.append("    " + JSON.stringify(d, "", false))
	var url := RegEx.create_from_string("SURVEY_URL='([^']*)'").search(js).get_string(1)
	var text := "{\n  \"prologue\": [\n%s\n  ],\n  \"speakers\": %s,\n  \"stage\": %s,\n  \"survey_url\": %s\n}\n" % [
		",\n".join(rows), JSON.stringify(speakers, "", false), JSON.stringify(stage, "", false), JSON.stringify(url)]
	if "--check" in args:
		var same := FileAccess.get_file_as_string(OUT).replace("\r", "") == text
		print("劇本 %d 句，%s" % [lines.size(), "與網頁版一致 ✓" if same else "與網頁版不同 ✗"])
		quit(0 if same else 1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("已匯出 %d 句" % lines.size())
	quit()


## 取出 const 名稱=…; 的內容。JS 的寫法（單引號、鍵沒加引號）先換成 JSON
func _const(js: String, key: String) -> Dictionary:
	var from := js.find("const %s=" % key) + key.length() + 7
	var body := js.substr(from, js.find("};", from) + 1 - from)
	if key != "STORY":
		body = body.replace("'", "\"")
		body = RegEx.create_from_string("([{,])\\s*([A-Za-z_][A-Za-z0-9_]*):").sub(body, "$1\"$2\":", true)
	else:
		body = body.replace("{prologue:", "{\"prologue\":")
	var out = JSON.parse_string(body)
	assert(out is Dictionary, "%s 格式讀不懂" % key)
	return out
