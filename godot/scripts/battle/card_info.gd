class_name CardInfo
extends PanelContainer
## 手牌上方的技能說明列。進攻時顯示傷害、升冪、出牌技能；防守時顯示減傷與減傷技能。

const FIST := {"✌️": "Scissors", "✋": "Paper", "✊": "Rock"}
const FIST_IMG := "[img=42x40 region=28,42,100,95]res://art/UI/Battle/Battle_Stance_%s.webp[/img]"
const FIST_BADGE := "[img=50x50]res://art/UI/Battle/Battle_Stance_%s.webp[/img]"   ## 白底用：整張徽章


func show_card(id: String, defending := false) -> void:
	visible = id != ""
	if id == "":
		return
	var c: Dictionary = GameData.CARD[id]
	var at: Dictionary = GameData.ATTR[c.attr]
	var parts := []
	if defending:
		parts = [tr("減傷 %d") % c.block, tr("減傷技能：") + c.bt]
	else:
		parts = [tr("傷害 %d") % c.dmg, tr("升冪：") + GameData.asc_text(c), tr("出牌技能：") + c.pt]
	var t := "[color=#ffd400]%s[/color]  [bgcolor=%s][color=#141414] %s [/color][/bgcolor]　%s" % [
		c.name, at.color, at.name, "　｜　".join(parts)]
	$Text.text = with_fists(t)


## 把文字裡的拳（表情符號）換成遊戲裡的圖，每台電腦看起來都一樣。白底的地方 on_white 要填 true
static func with_fists(t: String, on_white := false) -> String:
	for f in FIST:
		t = t.replace(f, (FIST_BADGE if on_white else FIST_IMG) % FIST[f])
	return t
