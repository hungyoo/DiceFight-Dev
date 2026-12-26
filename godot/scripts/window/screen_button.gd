extends Button
## 設定裡的「全螢幕」開關。按 F11 切換時，文字也會跟著變。


func _ready() -> void:
	pressed.connect(ScreenMode.toggle)
	ScreenMode.changed.connect(_draw_text)
	visibility_changed.connect(_draw_text)
	disabled = not ScreenMode.can_switch()
	_draw_text()


func _draw_text() -> void:
	if disabled:
		text = "🖥️ 全螢幕：在 Godot 內嵌執行時不能切換"
	else:
		text = "🖥️ 全螢幕：開（F11 切換）" if ScreenMode.is_full() else "🖥️ 全螢幕：關（F11 切換）"
