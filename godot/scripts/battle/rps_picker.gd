class_name RpsPicker
extends Control
## 三張猜拳卡：滑鼠移上去浮起、點一下選定（黃框）。子節點名稱就是拳的代號：atk 剪刀、grb 布、def 石頭。

signal picked(stance: String)

var selected := "":
	set(v):
		selected = v
		for b in get_children():
			_update(b, false)


var locked := false:       ## true＝演出中，不能點
	set(v):
		locked = v
		for b: Button in get_children():
			b.disabled = v


func _ready() -> void:
	for b: Button in get_children():
		var sb := StyleBoxFlat.new()  # 卡片後面的陰影／光暈
		sb.bg_color = Color.BLACK
		sb.set_corner_radius_all(18)
		b.get_node("Face/Shadow").add_theme_stylebox_override("panel", sb)
		b.pivot_offset = b.size / 2.0
		b.pressed.connect(func():
			selected = b.name
			picked.emit(selected))
		b.mouse_entered.connect(_update.bind(b, true))
		b.mouse_exited.connect(_update.bind(b, false))
		_update(b, false)


func _update(b: Button, hover: bool) -> void:
	hover = hover and not locked
	if not is_node_ready() and not b.has_node("Face"):
		return
	var on := String(b.name) == selected
	var face: Control = b.get_node("Face")
	var sb := face.get_node("Shadow").get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		sb.shadow_size = 36 if on or hover else 20
		sb.shadow_color = Color("ffd400cc") if on else Color("b9a6ffcc") if hover else Color(0, 0, 0, 0.5)
	face.get_node("Check").visible = on
	create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD) \
		.tween_property(face, "position:y", -55.0 if hover else -30.0 if on else 0.0, 0.15)
