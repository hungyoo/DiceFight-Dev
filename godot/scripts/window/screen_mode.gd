extends Node
## 視窗／全螢幕（自動載入，名稱 ScreenMode）。任何畫面按 F11 都能切換，選擇記在 user://settings.cfg。
## 在 Godot 裡用「內嵌」方式執行時，遊戲不是獨立視窗，不能切換。

signal changed

const SETTINGS := "user://settings.cfg"

var _before := DisplayServer.WINDOW_MODE_WINDOWED   ## 進全螢幕前的樣子（一般或最大化），回來時還原


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	if cfg.get_value("display", "fullscreen", false) == true and can_switch():
		_apply(true)


func can_switch() -> bool:
	return not Engine.is_embedded_in_editor()


func is_full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


func toggle() -> void:
	if not can_switch():
		return
	var on := not is_full()
	_apply(on)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("display", "fullscreen", on)
	var err := cfg.save(SETTINGS)
	if err != OK:
		push_warning("設定存檔失敗：%s" % error_string(err))
	changed.emit()


func _apply(on: bool) -> void:
	if on:
		_before = DisplayServer.window_get_mode()
	# EXCLUSIVE：一般的 FULLSCREEN 在 Windows 上會留 1 像素的邊
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if on else _before)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11 and event.pressed:
		get_viewport().set_input_as_handled()
		if not event.echo:
			toggle()
