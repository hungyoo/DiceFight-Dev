class_name Sound
extends Node
## 背景音樂與音效。任何地方直接呼叫 Sound.music("battle")、Sound.sfx("hit")。
## 換畫面時音樂不會中斷；開關記在 user://settings.cfg，跟遊戲進度分開。
## 聲音檔在 audio/，由網頁版的 systems/audio.js 算出來（tests/tools/render_audio.ps1）。

const FILE := "res://audio/%s.wav"
const SETTINGS := "user://settings.cfg"
const MUSIC := ["story", "battle"]
const SFX := {   ## 音效名稱 → 檔案（有好幾個時隨機挑一個）
	"dice": ["dice_1", "dice_2", "dice_3"], "dice_stop": ["dice_stop"], "deal": ["deal"], "hit": ["hit"], "block": ["block"]}
const FADE := 0.4            ## 換音樂時，舊的淡出幾秒
const SILENT := -60.0

static var muted := false    ## 預設開啟

static var _me: Sound
static var _want := ""

var _playing := ""
var _players := {}
var _fades := {}


## 換背景音樂（story／battle）；已經在播同一首就繼續播，不會從頭
static func music(track: String) -> void:
	_want = track
	if _me:
		_me._switch()
	else:
		_create()


static func sfx(id: String) -> void:
	if _me and not muted:
		_me._players[id].play()


static func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(0, on)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("audio", "muted", on)
	var err := cfg.save(SETTINGS)
	if err != OK:
		push_warning("設定存檔失敗：%s" % error_string(err))


## 第一次用到時，在畫面之外建立播放器，之後一直留著
static func _create() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	muted = cfg.get_value("audio", "muted", false) == true
	AudioServer.set_bus_mute(0, muted)
	_me = Sound.new()
	_me.name = "Sound"
	for track in MUSIC:
		_me._add(track, load(FILE % ("music_" + track)))
	for id in SFX:
		var pick := AudioStreamRandomizer.new()
		for f in SFX[id]:
			pick.add_stream(-1, load(FILE % f))
		_me._add(id, pick)
		_me._players[id].max_polyphony = 4
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)


func _add(id: String, stream: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	_players[id] = p


func _ready() -> void:
	_switch()


func _switch() -> void:
	if not is_inside_tree() or _want == _playing:
		return
	if _playing != "":
		var old: AudioStreamPlayer = _players[_playing]
		var t := create_tween()
		t.tween_property(old, "volume_db", SILENT, FADE)
		t.tween_callback(old.stop)
		_fades[_playing] = t
	if _fades.has(_want):
		_fades[_want].kill()
	_playing = _want
	_players[_playing].volume_db = 0.0
	_players[_playing].play()
