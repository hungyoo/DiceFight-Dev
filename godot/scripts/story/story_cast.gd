class_name StoryCast
extends Control
## 對話畫面上的人物：主角在右、赤羽在左、怪物在中央。
## 說話的人變亮、其他人變暗；上場時淡入，驚訝和笑會跳一下。

const DIM_TIME := 0.25
const ENTER_TIME := 0.45
const ENTER_DROP := 49.0    ## 上場時從下方多少距離升上來
const HOP := {"驚訝": 0.35, "笑": 0.5}
const HOP_HEIGHT := 36.0

var _home := {}
var _moves := {}    ## 節點 → 正在播的上場／跳動動畫
var _dims := {}
var _monster_id := ""

@onready var portraits := {"[主角]": $Hero, "赤羽": $RedWing}
@onready var monster: TextureRect = $Monster
@onready var glow: Material = monster.material    ## 只有黑雲魔物有紫色光暈


func _ready() -> void:
	for p in portraits.values():
		_home[p] = p.position
	var pulse := monster.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(monster, "scale", Vector2.ONE * 1.05, 1.5)
	pulse.tween_property(monster, "scale", Vector2.ONE, 1.5)


## first：剛打開劇情畫面，直接擺好，不播變暗的過渡
func show_line(i: int, first: bool) -> void:
	var line: Dictionary = StoryData.lines()[i]
	var now := StoryData.stage_at(i)
	for who in portraits:
		var p: TextureRect = portraits[who]
		_reset(p)
		p.visible = now.chars.has(who)
		if not p.visible:
			continue
		var c: Dictionary = now.chars[who]
		var speaking: bool = who == line.who
		var entering: bool = c.enter_at == i
		p.texture = StoryData.pose_art(who, c.pose)
		_set_dim(p, 0.0 if speaking else 1.0, first or entering)
		if entering:
			p.modulate.a = 0.0
			p.position.y += ENTER_DROP
			_moves[p] = p.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_moves[p].tween_property(p, "modulate:a", 1.0, ENTER_TIME)
			_moves[p].tween_property(p, "position:y", _home[p].y, ENTER_TIME)
		elif speaking and HOP.has(c.pose):
			var time: float = HOP[c.pose]
			_moves[p] = p.create_tween().set_trans(Tween.TRANS_SINE)
			_moves[p].tween_property(p, "position:y", _home[p].y - HOP_HEIGHT, time * 0.4)
			_moves[p].tween_property(p, "position:y", _home[p].y, time * 0.6)
	_show_monster(now.monster, first)


func _show_monster(id: String, first: bool) -> void:
	if id == _monster_id:
		return
	_monster_id = id
	if _moves.has(monster):
		_moves[monster].kill()
	if id != "":
		monster.texture = load(StoryData.MONSTER_ART[id])
		monster.material = glow if id == "m_cloud" else null
		monster.modulate.a = 0.0
		monster.show()
	var to := 0.95 if id != "" else 0.0
	if first:
		monster.modulate.a = to
		return
	_moves[monster] = monster.create_tween()
	_moves[monster].tween_property(monster, "modulate:a", to, ENTER_TIME)


func _reset(p: TextureRect) -> void:
	if _moves.has(p):
		_moves[p].kill()
	p.position = _home[p]
	p.modulate.a = 1.0


func _set_dim(p: TextureRect, to: float, at_once: bool) -> void:
	if _dims.has(p):
		_dims[p].kill()
	if at_once:
		p.material.set_shader_parameter("dim", to)
		return
	_dims[p] = p.create_tween()
	_dims[p].tween_property(p.material, "shader_parameter/dim", to, DIM_TIME)
