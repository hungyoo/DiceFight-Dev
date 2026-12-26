class_name Entrance
extends RefCounted
## 對戰前、勝利畫面共用的進場動畫


## 從旁邊滑進來並淡入。home 是最後的位置，offset 是從多遠的地方來
static func slide(c: Control, home: Vector2, offset: Vector2, delay := 0.0) -> Tween:
	c.position = home + offset
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(c, "position", home, 0.45).set_delay(delay)
	t.tween_property(c, "modulate:a", 1.0, 0.45).set_delay(delay)
	return t


## 從小放大彈出來（以 pivot_offset 為中心）
static func pop(c: Control, delay := 0.0, from := 0.3, turn := 0.0) -> Tween:
	c.scale = Vector2.ONE * from
	c.rotation_degrees = turn
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	t.tween_property(c, "scale", Vector2.ONE, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK)
	t.tween_property(c, "rotation_degrees", 0.0, 0.45).set_delay(delay).set_trans(Tween.TRANS_BACK)
	t.tween_property(c, "modulate:a", 1.0, 0.25).set_delay(delay)
	return t
