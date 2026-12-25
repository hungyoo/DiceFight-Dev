class_name Dice
extends RefCounted
## 擲骰與洗牌。測試時可以：
##   queue：指定接下來骰出的點數
##   rand_queue：指定接下來的隨機小數（0～1）
##   seed_with()：固定亂數種子，結果可以重現

var queue: Array = []
var rand_queue: Array = []
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func seed_with(s: int) -> void:
	rng.seed = s


## 0～1 之間的隨機小數
func rand() -> float:
	if not rand_queue.is_empty():
		return float(rand_queue.pop_front())
	return rng.randf()


## 擲一顆六面骰
func d6() -> int:
	if not queue.is_empty():
		return clampi(roundi(float(queue.pop_front())), 1, GameData.DIE_SIDES)
	return 1 + int(floor(rand() * GameData.DIE_SIDES))


## 洗牌用的亂數（測試時可以換掉）
func shuffle_rand() -> float:
	return rng.randf()


## 洗牌（回傳新的陣列，不改原本的）
func shuffle(a: Array) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := int(floor(shuffle_rand() * (i + 1)))
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out
