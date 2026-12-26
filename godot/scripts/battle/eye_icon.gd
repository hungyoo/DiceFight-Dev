@tool
extends Control
## 主角技能「觀察」的眼睛圖示（用畫的，不靠系統表情符號，每台電腦看起來都一樣）

@export var color := Color("5a2a7a"):
	set(v):
		color = v
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var w := size.x * 0.46
	var h := size.y * 0.30
	var pts := PackedVector2Array()
	for i in 33:  # 上眼皮
		var t := i / 32.0
		pts.append(c + Vector2(lerpf(-w, w, t), -h * sin(t * PI)))
	for i in range(1, 33):  # 下眼皮
		var t := i / 32.0
		pts.append(c + Vector2(lerpf(w, -w, t), h * sin(t * PI)))
	draw_polyline(pts, color, size.x * 0.07, true)
	draw_circle(c, h * 0.62, color, true, -1.0, true)
	draw_circle(c + Vector2(-h, -h) * 0.2, h * 0.2, Color.WHITE, true, -1.0, true)
