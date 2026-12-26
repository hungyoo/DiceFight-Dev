extends Control
## 舊的起始畫面，現在只負責轉到正式的主畫面（scenes/hub/hub.tscn）。


func _ready() -> void:
	hide()
	get_tree().change_scene_to_file.call_deferred("res://scenes/hub/hub.tscn")
