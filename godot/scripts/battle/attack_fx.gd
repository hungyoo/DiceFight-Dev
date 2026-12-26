class_name AttackFx
extends Control
## 攻擊特效：在防守方身上播放 8 格連續圖，依出牌數換圖；敵人攻擊時左右反轉。
## 兩個子節點就是播放的位置，在編輯器裡拖動即可調整。

const SHEET := [
	preload("res://art/Effect/Fx_Comic.webp"),      # 2 張以下 BAM
	preload("res://art/Effect/Fx_Ultimate.webp"),   # 3～5 張 KABOOM
	preload("res://art/Effect/Fx_Heavy.webp"),      # 6 張以上 SMASH
]
const FRAMES := 8
const TIME := 0.76
const FADE := 0.22

var _tween: Tween
var _frame := AtlasTexture.new()


func _ready() -> void:
	stop()


static func sheet_for(count: int) -> int:
	return 0 if count <= 2 else 1 if count <= 5 else 2


## count 攻擊方出了幾張牌、by 攻擊方（0 赤羽、1 怪物）
func play(count: int, by: int) -> void:
	stop()
	_frame.atlas = SHEET[sheet_for(count)]
	var r: TextureRect = $OnMonster if by == 0 else $OnHero
	r.texture = _frame
	r.modulate.a = 1.0
	_show_frame(0.0)
	r.show()
	_tween = create_tween()
	_tween.tween_method(_show_frame, 0.0, float(FRAMES), TIME)
	_tween.tween_property(r, "modulate:a", 0.0, FADE)
	_tween.tween_callback(r.hide)


func stop() -> void:
	if _tween:
		_tween.kill()
	$OnMonster.hide()
	$OnHero.hide()


func _show_frame(f: float) -> void:
	var w := _frame.atlas.get_width() / float(FRAMES)
	_frame.region = Rect2(mini(int(f), FRAMES - 1) * w, 0, w, _frame.atlas.get_height())
