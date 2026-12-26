extends Button
## 選單裡的「音樂與音效」開關。主畫面設定、劇情選單、戰鬥選單共用。


func _ready() -> void:
	pressed.connect(func():
		Sound.set_muted(not Sound.muted)
		_draw_text())
	visibility_changed.connect(_draw_text)
	_draw_text()


func _draw_text() -> void:
	text = "🔇 音樂與音效：關（點一下開啟）" if Sound.muted else "🔊 音樂與音效：開（點一下關閉）"
