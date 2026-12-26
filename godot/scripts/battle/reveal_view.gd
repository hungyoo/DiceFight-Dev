class_name RevealView
extends Control
## 回合結束的結算區：雙方出的牌、傷害與減傷合計、本回合損血

signal card_hovered(id: String, defending: bool)   ## 滑鼠移到小卡上；移開時傳空字串

const CHIP := preload("res://scenes/battle/card_chip.tscn")
const CHIP_W := 152.0
const GAP := 18.0


func show_round(g: Battle) -> void:
	var r := g.rep
	for i in 2:
		var side: Control = [$Left, $Right][i]
		var attacking: bool = r.winner == i
		var got = r.get("play") if attacking else r.get("block")
		var value: int = (got.dmg if attacking else got.value) if got else 0
		side.get_node("Title").text = "%s　[color=#ffd400]%s %d[/color]" % [g.P[i].label, tr("攻擊") if attacking else tr("減傷"), value]
		side.get_node("Atk").visible = attacking
		side.get_node("Def").visible = not attacking
		Lang.fit(side.get_node("Atk"), 0.94)
		Lang.fit(side.get_node("Def"), 0.94)
		_fill(side, got.ids if got else [], not attacking)
	$Sub.text = tr("本回合損血：%s [color=#ffd400]%d[/color]・%s [color=#ffd400]%d[/color]") % [g.P[0].label, r.damage[0], g.P[1].label, r.damage[1]]


func _fill(side: Control, ids: Array, defending: bool) -> void:
	var row: HBoxContainer = side.get_node("Cards")
	for c in row.get_children():
		c.free()
	var gap := GAP
	if ids.size() > 1:  # 張數很多時互相重疊，不超出範圍
		gap = minf(GAP, (row.size.x - CHIP_W) / (ids.size() - 1) - CHIP_W)
	row.add_theme_constant_override("separation", floori(gap))
	for id in ids:
		var c: CardChip = CHIP.instantiate()
		row.add_child(c)
		c.setup(id)
		c.mouse_entered.connect(func(): card_hovered.emit(id, defending))
		c.mouse_exited.connect(func(): card_hovered.emit("", defending))
	side.get_node("None").visible = ids.is_empty()
