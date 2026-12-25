class_name Fighter
extends RefCounted
## 戰鬥中的一方（玩家或怪物）：HP、牌庫、手牌、棄牌與回合間的效果

var idx := 0                 ## 0 = 玩家、1 = 對手
var label := ""              ## 戰鬥紀錄裡的名字
var ai := false
var passive: Array = []      ## 輔助技能（重擲、鼓舞、集中…）
var char_id := ""
var hp := 0
var max_hp := 0
var draw_pile: Array = []
var hand: Array = []
var discard: Array = []
var new_idx: Array = []      ## 這回合新抽到的牌在手牌中的位置（給發牌動畫用）
var penalty := false
var drew := -1               ## 最後一次抽牌的回合
var drew_extra := 0
var pending_draw := 0        ## 下回合多抽幾張
var next := {"point": 0, "blockMinus": 0}   ## 下回合的行動點數加減、減傷扣除
var cur := {"point": 0, "blockMinus": 0}    ## 本回合生效中的
var fx: Dictionary = {}


## 特性：怪物可以借用角色的特性（例如黑暗魔王借「鐵壁」）
var tr: String:
	get:
		var c: Dictionary = GameData.CHAR.get(char_id, {})
		return c.get("as", char_id)


func char_data() -> Dictionary:
	return GameData.CHAR.get(char_id, {})


## 基礎攻擊／防禦：有出牌的回合加一次
func base_atk() -> int:
	return int(GameData.BASE_STATS.get(char_id, {}).get("atk", 0))


func base_def() -> int:
	return int(GameData.BASE_STATS.get(char_id, {}).get("def", 0))
