class_name ThrowView
extends Control
## 猜拳演出：兩張猜拳卡飛進場、骰子轉動 → 翻開對手的拳、骰子停在點數 → 一起往上淡出

const RPS := "res://art/UI/Battle/Battle_RPS_%s.webp"
const FACE := "res://art/UI/Battle/Battle_Dice_%d.webp"
const ROLL := preload("res://art/UI/Battle/Battle_Dice_Roll.webp")   ## 6 格連續圖
const ROLL_LOOP := 0.15       ## 轉一輪的時間
const RISE := 212.0           ## 退場往上移多少
const DIM := Color(0.5, 0.5, 0.5)

var _rolling := false
var _time := 0.0
var _home := {}
var _tweens: Array[Tween] = []
var _frame := AtlasTexture.new()

@onready var cards: Array = [$CardL, $CardR]
@onready var dice: Array = [$DieL, $DieR]
@onready var rerolls: Array = [$RerollL, $RerollR]


func _ready() -> void:
	_frame.atlas = ROLL
	for c: Control in get_children():
		_home[c] = c.position
		c.pivot_offset = c.size / 2.0
	for box in rerolls:
		for i in 2:
			var d: Control = box.get_child(i)
			d.pivot_offset = d.size / 2.0


func _process(delta: float) -> void:
	if not _rolling:
		return
	_time += delta
	var w := ROLL.get_width() / 6.0
	_frame.region = Rect2(floorf(fmod(_time / ROLL_LOOP, 1.0) * 6.0) * w, 0, w, ROLL.get_height())


func reset() -> void:
	for t in _tweens:
		t.kill()
	_tweens.clear()
	_rolling = false
	for c: Control in _home:
		c.position = _home[c]
		c.scale = Vector2.ONE
		c.modulate = Color.WHITE
	for box in rerolls:
		box.hide()
	for d in dice:
		d.show()
	$Msg.text = ""
	hide()


## 出拳：自己的拳從下方飛入，對手的蓋著從上方飛入，骰子開始轉
func play_throw(roll: Array) -> void:
	reset()
	show()
	_rolling = true
	for i in 2:
		var c: Control = cards[i]
		c.get_node("Face").texture = load(RPS % BattleScreen.STANCE_FILE[roll[i].stance])
		c.get_node("Glow").hide()
		c.get_node("Back").visible = i == 1
		c.get_node("Face").visible = i == 0  # 翻開前不畫，免得淡入時透出對手的拳
		dice[i].texture = _frame
		c.position.y = _home[c].y + (364.0 if i == 0 else -243.0)
		c.scale = Vector2.ONE * 0.7
		c.modulate.a = 0.0
		var t := _tw(Tween.TRANS_QUAD)
		t.tween_property(c, "position", _home[c], 0.5)
		t.tween_property(c, "scale", Vector2.ONE, 0.5)
		t.tween_property(c, "modulate:a", 1.0, 0.5)


## 輔助技能「重擲」：先停下來，把兩次擲出的點數都秀出來
func show_reroll(roll: Array) -> void:
	_rolling = false
	for i in 2:
		var rr = roll[i].rr
		dice[i].visible = rr == null
		rerolls[i].visible = rr != null
		dice[i].texture = load(FACE % roll[i].die)
		if rr != null:
			for k in 2:
				var d: TextureRect = rerolls[i].get_child(k)
				d.texture = load(FACE % rr[k])
				d.scale = Vector2.ONE
				d.modulate = Color.WHITE


## 重擲取較高的那顆：放大，另一顆變淡
func pick_reroll(roll: Array) -> void:
	for i in 2:
		var rr = roll[i].rr
		if rr == null:
			continue
		var best := 0 if rr[0] >= rr[1] else 1
		for k in 2:
			var d: TextureRect = rerolls[i].get_child(k)
			var t := _tw(Tween.TRANS_QUAD)
			t.tween_property(d, "scale", Vector2.ONE * (1.2 if k == best else 0.85), 0.35)
			t.tween_property(d, "modulate:a", 1.0 if k == best else 0.3, 0.35)


## 翻開對手的拳、骰子停下，顯示誰進攻
func show_result(roll: Array, winner, text: String) -> void:
	_rolling = false
	$Msg.text = text
	for i in 2:
		rerolls[i].hide()
		dice[i].show()
		dice[i].texture = load(FACE % roll[i].die)
	var back: Control = $CardR/Back
	if back.visible:
		var t := create_tween()
		_tweens.append(t)
		t.tween_property($CardR, "scale:x", 0.0, 0.1)
		t.tween_callback(back.hide)
		t.tween_callback($CardR/Face.show)
		t.tween_property($CardR, "scale:x", 1.0, 0.12)
		t.tween_callback(_mark.bind(winner))
	else:
		_mark(winner)


## 贏的發光、輸的變暗；平手都不變
func _mark(winner) -> void:
	if winner == null:
		return
	cards[winner].get_node("Glow").show()
	cards[1 - winner].modulate = DIM


## 退場：卡片和骰子往上淡出（文字留著）
func play_out() -> void:
	for c: Control in _home:
		if c == $Msg:
			continue
		var t := _tw(Tween.TRANS_QUAD, Tween.EASE_IN)
		t.tween_property(c, "position:y", _home[c].y - RISE, 0.45)
		t.tween_property(c, "modulate:a", 0.0, 0.45)


func _tw(trans: Tween.TransitionType, ease_type := Tween.EASE_OUT) -> Tween:
	var t := create_tween().set_parallel().set_trans(trans).set_ease(ease_type)
	_tweens.append(t)
	return t
