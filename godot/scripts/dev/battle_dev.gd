extends Control
## 戰鬥畫面測試（開發用）：選怪物、血量、輔助技能後直接開戰，不用從劇情打起。
## 在 Godot 打開 scenes/dev/battle_dev.tscn，按 F6 執行；按 F1 收起／打開測試選單。

const MONS := ["m_cloud", "m_shade", "m_lord"]

@onready var battle: BattleScreen = $Battle
@onready var panel: PanelContainer = $Panel
@onready var monster: OptionButton = $Panel/Box/Monster
@onready var hero_hp: HSlider = $Panel/Box/HeroHp
@onready var monster_hp: HSlider = $Panel/Box/MonsterHp
@onready var skill_box: GridContainer = $Panel/Box/Skills
@onready var hand_count: HSlider = $Panel/Box/HandCount
@onready var force: OptionButton = $Panel/Box/Force


func _ready() -> void:
	for id in MONS:
		monster.add_item(GameData.CHAR[id].name)
	for s in GameData.SKILLS:
		var c := CheckBox.new()
		c.text = s.name
		c.tooltip_text = s.desc
		c.add_theme_font_size_override("font_size", 20)
		c.add_theme_color_override("checkbox_unchecked_color", Color.WHITE)
		c.toggled.connect(func(_on): restart())
		skill_box.add_child(c)
	battle.quit_pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/hub/hub.tscn"))
	hero_hp.max_value = GameData.STORY_HP
	hero_hp.set_value_no_signal(GameData.STORY_HP)
	monster.item_selected.connect(func(_i): _pick_monster())
	hero_hp.value_changed.connect(func(_v): restart())
	monster_hp.value_changed.connect(func(_v): restart())
	hand_count.value_changed.connect(func(_v): restart())
	for t in ["怪物出拳：照習慣", "怪物出拳：剪刀", "怪物出拳：布", "怪物出拳：石頭"]:
		force.add_item(t)
	force.item_selected.connect(func(_i): restart())
	for f in [["特效：2 張", 2, 0], ["特效：4 張", 4, 0], ["特效：6 張", 6, 0], ["怪物打赤羽", 4, 1]]:
		var b := Button.new()
		b.text = f[0]
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): battle.attack_fx.play(f[1], f[2]))
		$Panel/Box/Fx.add_child(b)
	$Panel/Box/Restart.pressed.connect(restart.bind(true))
	_pick_monster()


func _pick_monster() -> void:
	var full: int = GameData.CHAR[MONS[monster.selected]].hp
	monster_hp.set_block_signals(true)
	monster_hp.max_value = full
	monster_hp.value = full
	monster_hp.set_block_signals(false)
	restart(true)


func restart(intro := false) -> void:
	var owned := []
	for i in GameData.SKILLS.size():
		if skill_box.get_child(i).button_pressed:
			owned.append(GameData.SKILLS[i].id)
	$Panel/Box/HeroHpText.text = "赤羽 HP：%d" % hero_hp.value
	$Panel/Box/MonsterHpText.text = "怪物 HP：%d" % monster_hp.value
	battle.force_stance = (["", "atk", "grb", "def"] as Array)[force.selected]
	battle.start({"monster": MONS[monster.selected], "hp": int(hero_hp.value),
		"monster_hp": int(monster_hp.value), "skills": owned, "intro": intro})
	_deal(int(hand_count.value))


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_F1:
		panel.visible = not panel.visible


## 把手牌換成指定張數，方便看排列（真正的牌組開局是 5 張）
func _deal(n: int) -> void:
	$Panel/Box/HandText.text = "手牌張數：%d" % n
	var p: Fighter = battle.g.P[0]
	while p.hand.size() > n:
		p.draw_pile.append(p.hand.pop_back())
	battle.g.draw(p, n - p.hand.size())
	battle.g.sort_hand(p, p.hand.size())
	battle.refresh()
