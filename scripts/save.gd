extends Node
# 存档：闯关星星、解锁、音量、常用角色
const PATH := "user://save.cfg"
var d := { stars = [0, 0, 0, 0, 0, 0, 0, 0], music = true, sfx = true, who = 0, seen = {}, p1 = 0, p2 = 1, arena = 0 }

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in d: d[k] = c.get_value("s", k, d[k])
	if d.stars.size() != 8: d.stars = [0, 0, 0, 0, 0, 0, 0, 0]

func put() -> void:
	var c := ConfigFile.new(); for k in d: c.set_value("s", k, d[k])
	c.save(PATH)

func reached() -> int: # 打到第几关
	for i in 8: if d.stars[i] == 0: return i
	return 8

func has_char(i: int) -> bool: # 打赢谁就能用谁
	if i == 0: return true
	for k in 8: if Data.LADDER[k].who == i: return d.stars[k] > 0
	return false
