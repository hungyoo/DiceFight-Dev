class_name SkillPanel
extends PanelContainer
## 主角技能說明框：平常是說明加「發動」按鈕；觀察發動中則顯示對手這回合會出什麼拳

signal cast_pressed
signal closed          ## 點了觀察結果，這回合先收起來


func _ready() -> void:
	$Box/Foot/Cast.pressed.connect(func(): cast_pressed.emit())


func show_info(skill: HeroSkill, g: Battle) -> void:
	_fill(skill.data.name, skill.data.summary, skill.why_not(g), "")
	$Box/Foot/Cast.show()
	$Box/Foot/Cast.disabled = not skill.can_use(g)


func show_observe(skill: HeroSkill, g: Battle, stance: String) -> void:
	var ty: Dictionary = GameData.TYPES[stance]
	_fill(skill.data.name, CardInfo.with_fists(tr("這回合牠會出「%s」 %s") % [tr(ty.name), ty.label]), "", tr_n("剩 %d 回合", "剩 %d 回合", skill.left(g.round_no)) % skill.left(g.round_no))
	$Box/Foot/Cast.hide()


func _fill(title: String, text: String, note: String, left: String) -> void:
	$Box/Title.text = title
	$Box/Text.text = text
	$Box/Foot/Note.text = note
	$Box/Foot/Left.text = left
	show()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not $Box/Foot/Cast.visible:
		closed.emit()
