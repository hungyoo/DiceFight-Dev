class_name RewardCard
extends Control
## 勝利畫面的輔助技能卡

signal pressed

const LIFT := -18.0
const HOVER_LIFT := -12.0

var skill_id := ""
var chosen := false:
	set(on):
		chosen = on
		$Body/Glow.visible = on
		_move()

var _hover := false
var _tween: Tween


func _ready() -> void:
	mouse_entered.connect(func(): _hover = true; _move())
	mouse_exited.connect(func(): _hover = false; _move())


func setup(id: String) -> void:
	skill_id = id
	chosen = false
	$Body/Title.text = GameData.SKILL[id].name
	$Body/Desc.text = GameData.SKILL[id].desc
	Lang.fit($Body/Title)
	Lang.fit($Body/Note)


func _move() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property($Body, "position:y", LIFT if chosen else HOVER_LIFT if _hover else 0.0, 0.15)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
