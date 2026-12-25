class_name TestDice
extends Dice
## 測試用的骰子：用固定公式產生亂數，網頁版用同一個公式，結果才能逐回合比對

var a := 0
var b := 0


func _init(seed_a: int = 1, seed_b: int = 2) -> void:
	a = seed_a & 0xFFFFFFFF
	b = seed_b & 0xFFFFFFFF


static func _step(x: int) -> int:
	return (x * 1664525 + 1013904223) & 0xFFFFFFFF


func rand() -> float:
	if not rand_queue.is_empty():
		return float(rand_queue.pop_front())
	a = _step(a)
	return a / 4294967296.0


func shuffle_rand() -> float:
	b = _step(b)
	return b / 4294967296.0
