extends Control
## 第 1 步：環境測試畫面
## 打開 Godot 按 F5（執行專案）會看到這個畫面，代表專案、美術圖、中文字都正常。

const VERSION := "0.1.0"

@onready var info: Label = $Info


func _ready() -> void:
	info.text = "Godot 版 v%s　環境設定成功！\nGodot %s" % [VERSION, Engine.get_version_info().string]


func _unhandled_input(event: InputEvent) -> void:
	# 按 Esc 關閉遊戲（方便測試）
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
