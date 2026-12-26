class_name HandView
extends Control
## 玩家手牌：扇形排列、張數多時自動重疊、滑鼠移上去浮起；點選的牌移到上方出牌區。
## 節點的底邊＝卡片底部、水平中央＝整把牌的中央，在編輯器移動 Hand 節點就能調整位置。

signal card_hovered(id: String)   ## 滑鼠移到某張牌上；移開時傳空字串
signal card_clicked(index: int)   ## 點了手牌的第幾張（從 0 開始）；點出牌區的牌也是傳它在手牌的位置

const CARD := preload("res://scenes/battle/card.tscn")
const FACE := Vector2(458, 640)
const CARD_W := 340.0        ## 手牌上的卡寬
const MAX_W := 1608.0        ## 整把牌最寬，超過就互相重疊
const MAX_GAP := 12.0        ## 張數少時，牌和牌的間隔
const LIFT := 55.0           ## 滑鼠移上去浮起多高
const FAN_ANGLE := 11.0      ## 最外側那張最多轉幾度
const PICK_W := 230.0        ## 出牌區的卡寬
const PICK_GAP := 18.0       ## 出牌區牌和牌的間隔
const PICK_MAX_W := 1680.0   ## 出牌區最寬
const PICK_Y := -206.0       ## 出牌區卡片中心的高度（相對於 Hand 節點上緣）
const MOVE_TIME := 0.26      ## 牌在手牌和出牌區之間移動的時間

# 發牌三段：手牌收成一疊 → 新牌一張張從牌庫飛來 → 一起展開（秒）
const DEAL_GATHER := 0.245
const DEAL_FLY := 0.315      ## 每張飛多久
const DEAL_GAP := 0.21       ## 隔多久發下一張
const DEAL_HOLD := 0.105
const DEAL_SPREAD := 0.3

var enabled := true:         ## false＝只能看，不會浮起也不能點
	set(v):
		enabled = v
		_set_hover(-1)

var _cards: Array[CardView] = []
var _ids: Array = []
var _picked: Array = []      ## 出牌區的牌（手牌位置，依點選順序）
var _rest: Array = []        ## 還在手上的牌（手牌位置）
var _blocked: Array = []     ## 現在不能接著打的牌
var _hover := -1
var _wait_move := false      ## 牌剛移位，等滑鼠真的移動才再浮起，避免畫面跳動
var _tweens := {}


## ids 手牌、picked 出牌區（手牌位置）、blocked 蓋遮罩且不能點的牌（手牌位置）
func show_hand(ids: Array, picked: Array = [], blocked: Array = []) -> void:
	var same := ids == _ids
	_set_hover(-1)
	_wait_move = true
	_ids = ids.duplicate()
	_picked = picked.duplicate()
	_blocked = blocked.duplicate()
	_rest = range(ids.size()).filter(func(h): return not picked.has(h))
	while _cards.size() > ids.size():
		var c: CardView = _cards.pop_back()
		_tweens.erase(c)
		c.queue_free()
	while _cards.size() < ids.size():
		var c: CardView = CARD.instantiate()
		c.pivot_offset = FACE / 2.0
		add_child(c)
		_cards.append(c)
	for h in ids.size():
		if not same:
			_cards[h].setup(ids[h])
		_cards[h].modulate.a = 1.0
		_cards[h].set_dimmed(_blocked.has(h))
		_cards[h].set_order(_picked.find(h) + 1)
		_place(h, MOVE_TIME if same else 0.0)


## 相鄰兩張牌的中心距離
static func pitch(n: int) -> float:
	if n < 2:
		return CARD_W
	return CARD_W + minf(MAX_GAP, (MAX_W - CARD_W) / (n - 1) - CARD_W)


## 手上第 i 張（共 n 張）的中心位置與角度：所有牌的中心排在同一個大圓弧上，角度順著圓弧
func slot(i: int, n: int) -> Transform2D:
	var base := Vector2(size.x / 2.0, size.y - CARD_W * FACE.y / FACE.x / 2.0)
	if n < 2:
		return Transform2D(0.0, base)
	var x := (i - (n - 1) / 2.0) * pitch(n)
	var max_x := (n - 1) / 2.0 * pitch(n)
	var r := maxf(2730.0, max_x / sin(deg_to_rad(FAN_ANGLE)))
	var drop := r - sqrt(r * r - x * x)
	var max_drop := r - sqrt(r * r - max_x * max_x)
	return Transform2D(asin(x / r), base + Vector2(x, drop - max_drop * 0.6))


## 出牌區第 k 張（共 n 張）的中心位置
func pick_slot(k: int, n: int) -> Transform2D:
	var step := PICK_W + PICK_GAP
	if n > 1:
		step = minf(step, (PICK_MAX_W - PICK_W) / (n - 1))
	return Transform2D(0.0, Vector2(size.x / 2.0 + (k - (n - 1) / 2.0) * step, PICK_Y))


## 手牌第 h 張現在該在的位置（可能在手上，也可能在出牌區）
func spot(h: int) -> Transform2D:
	var k := _picked.find(h)
	return pick_slot(k, _picked.size()) if k >= 0 else slot(_rest.find(h), _rest.size())


func _place(h: int, time: float) -> void:
	var c := _cards[h]
	var t := spot(h)
	var picked := _picked.has(h)
	var lifted := h == _hover and not _blocked.has(h)
	var lift := (18.0 if picked else LIFT) if lifted else 0.0
	var pos := t.origin - FACE / 2.0 - Vector2(0, lift)
	var s := Vector2.ONE * (PICK_W if picked else CARD_W) / FACE.x
	c.z_index = 1 if lifted or picked else 0
	if _tweens.has(c):
		_tweens[c].kill()
		_tweens.erase(c)
	if time > 0.0:
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", pos, time)
		tw.tween_property(c, "rotation", t.get_rotation(), time)
		tw.tween_property(c, "scale", s, time)
		_tweens[c] = tw
	else:
		c.position = pos
		c.rotation = t.get_rotation()
		c.scale = s


## 滑鼠在手牌第幾張上。用「沒浮起時的位置」判斷，牌浮起來也不會上下抖動；
## 重疊時只有露出來的部分算，跟網頁版一樣。
func index_at(p: Vector2) -> int:
	for k in range(_picked.size() - 1, -1, -1):
		if _box(PICK_W).has_point(pick_slot(k, _picked.size()).affine_inverse() * p):
			return _picked[k]
	for i in range(_rest.size() - 1, -1, -1):
		if _box(CARD_W).has_point(slot(i, _rest.size()).affine_inverse() * p):
			return _rest[i]
	# 浮起後超出原本範圍的上緣，也還算在這張牌上
	if _rest.has(_hover) and not _blocked.has(_hover) and _box(CARD_W).has_point(spot(_hover).affine_inverse() * (p + Vector2(0, LIFT))):
		return _hover
	return -1


static func _box(w: float) -> Rect2:
	var s := Vector2(w, w * FACE.y / FACE.x)
	return Rect2(-s / 2.0, s)


func _set_hover(h: int) -> void:
	if h == _hover:
		return
	var old := _hover
	_hover = h
	if old >= 0 and old < _cards.size():
		_cards[old].set_glow(false)
		_place(old, 0.15)
	var usable := h >= 0 and not _blocked.has(h)
	if usable:
		_cards[h].set_glow(true)
		_place(h, 0.15)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if usable else CURSOR_ARROW
	card_hovered.emit(_cards[h].card_id if h >= 0 else "")


## 只有滑鼠真的在牌上時才接收，不擋住後面的東西
func _has_point(p: Vector2) -> bool:
	return enabled and index_at(p) >= 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _wait_move and event.relative.length() < 2.0:
			return
		_wait_move = false
		_set_hover(index_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := index_at(event.position)
		if h >= 0 and not _blocked.has(h):
			card_clicked.emit(h)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hover(-1)


## 播放發牌動畫，回傳總長度（秒）。要先用 show_hand 放好發完之後的手牌。
## new_idx 新牌在手牌的位置、deck 牌庫的位置（相對於 Hand 節點）
func deal(new_idx: Array, deck: Vector2) -> float:
	if new_idx.is_empty():
		return 0.0
	_wait_move = true
	var n := _cards.size()
	var old := range(n).filter(func(h): return not new_idx.has(h))
	var spread := DEAL_GATHER + (new_idx.size() - 1) * DEAL_GAP + DEAL_FLY + DEAL_HOLD
	var stack := slot(0, 1).origin
	for h in n:
		var c := _cards[h]
		var o := new_idx.find(h)
		var k: int = old.find(h) if o < 0 else old.size() + o   # 在牌堆的第幾層
		var pile := stack + Vector2((k % 3 - 1) * 4.5, -k * 3.6)
		var pile_rot := deg_to_rad((1 if k % 2 else -1) * (1 + k % 3))
		if _tweens.has(c):
			_tweens[c].kill()
		var from := slot(k, old.size()) if o < 0 else Transform2D(deg_to_rad(-10), deck)
		var start := 0.0 if o < 0 else DEAL_GATHER + o * DEAL_GAP
		var time := DEAL_GATHER if o < 0 else DEAL_FLY
		c.position = from.origin - FACE / 2.0
		c.rotation = from.get_rotation()
		c.scale = Vector2.ONE * CARD_W / FACE.x * (1.0 if o < 0 else 0.7)
		c.modulate.a = 1.0 if o < 0 else 0.0
		c.z_index = 0 if o < 0 else 1 + o
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tweens[c] = t
		t.tween_property(c, "position", pile - FACE / 2.0, time).set_delay(start)
		t.tween_property(c, "rotation", pile_rot, time).set_delay(start)
		t.tween_property(c, "scale", Vector2.ONE * CARD_W / FACE.x, time).set_delay(start)
		t.tween_property(c, "modulate:a", 1.0, 0.04).set_delay(start)
		if o >= 0:
			t.tween_callback(Sound.sfx.bind("deal")).set_delay(start)
		var to := spot(h)
		t.tween_property(c, "z_index", 0, 0.0).set_delay(spread)
		t.tween_property(c, "position", to.origin - FACE / 2.0, DEAL_SPREAD).set_delay(spread)
		t.tween_property(c, "rotation", to.get_rotation(), DEAL_SPREAD).set_delay(spread)
	return spread + DEAL_SPREAD + 0.06
