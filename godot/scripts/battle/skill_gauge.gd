class_name SkillGauge
extends Control
## 左上角的主角技能：六角形按鈕、計量表、GO 標籤

signal pressed

const GO_PIVOT := Vector2(21, 67.5)   ## GO 以六角形右側尖角為圓心轉動
const GO_HIDDEN := 25.0               ## 收起時轉到幾度

var _go_on := false
var _tweens := {}
var _pulse: Tween

@onready var go: TextureRect = $SkillGo
@onready var button: TextureButton = $SkillButton
@onready var icon: Control = $SkillButton/Icon
@onready var cover: ColorRect = $GaugeCover
@onready var _cover_right := cover.position.x + cover.size.x
@onready var _cover_w := cover.size.x


func _ready() -> void:
	go.pivot_offset = GO_PIVOT
	icon.pivot_offset = icon.size / 2.0
	cover.show()
	go.modulate.a = 0.0
	button.pressed.connect(func(): pressed.emit())
	go.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit())


## delay：GO 晚多久才轉出來（進場時等上方底板先降下）；instant 不播動畫
func show_state(skill: HeroSkill, g: Battle, delay := 0.0, instant := false) -> void:
	var usable := skill.can_use(g)
	var active := skill.active(g.round_no)
	icon.modulate = Color.WHITE if usable or active else Color(0.45, 0.45, 0.45, 0.8)
	button.self_modulate = Color(1.0, 0.86, 0.35) if active else Color.WHITE
	var w: float = _cover_w * (1.0 - float(skill.charge) / skill.data.charge)
	if instant:
		_kill("cover")
		cover.size.x = w
		cover.position.x = _cover_right - w
	elif not is_equal_approx(cover.get_meta("target", -1.0), w):
		var t := _new("cover").set_parallel()
		t.tween_property(cover, "size:x", w, 0.6)
		t.tween_property(cover, "position:x", _cover_right - w, 0.6)
	cover.set_meta("target", w)
	_set_go(skill.full() and not active, delay, instant)
	_set_pulse(usable)


## GO 標籤：計量表滿了就轉出來（轉過頭再彈回兩次），用掉時反方向收起
func _set_go(on: bool, delay: float, instant: bool) -> void:
	go.mouse_filter = MOUSE_FILTER_STOP if on else MOUSE_FILTER_IGNORE
	if instant:
		_kill("go")
		go.rotation_degrees = 0.0 if on else GO_HIDDEN
		go.modulate.a = 1.0 if on else 0.0
		_go_on = on
		return
	if on == _go_on:
		return
	_go_on = on
	var t := _new("go").set_trans(Tween.TRANS_SINE)
	if on:
		go.rotation_degrees = GO_HIDDEN
		go.modulate.a = 0.0
		t.tween_property(go, "modulate:a", 1.0, 0.06).set_delay(delay)
		t.parallel().tween_property(go, "rotation_degrees", -4.0, 0.2).set_delay(delay).set_ease(Tween.EASE_OUT)
		for step in [[1.8, 0.07], [-0.8, 0.065], [0.0, 0.065]]:
			t.tween_property(go, "rotation_degrees", step[0], step[1])
	else:
		t.tween_property(go, "rotation_degrees", -3.5, 0.08).set_ease(Tween.EASE_OUT)
		t.tween_property(go, "rotation_degrees", GO_HIDDEN, 0.22).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(go, "modulate:a", 0.0, 0.1).set_delay(0.12)


## 重新開戰：收起來，等著重播
func reset() -> void:
	_kill("go")
	_go_on = false
	go.modulate.a = 0.0


## 可以發動時，圖示一大一小地跳動
func _set_pulse(on: bool) -> void:
	if on == (_pulse != null):
		return
	if on:
		_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(icon, "scale", Vector2.ONE * 1.15, 1.0)
		_pulse.tween_property(icon, "scale", Vector2.ONE, 1.0)
	else:
		_pulse.kill()
		_pulse = null
		icon.scale = Vector2.ONE


func _new(key: String) -> Tween:
	_kill(key)
	_tweens[key] = create_tween()
	return _tweens[key]


func _kill(key: String) -> void:
	if _tweens.has(key):
		_tweens[key].kill()
