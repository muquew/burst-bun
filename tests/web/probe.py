# 给一份工程副本装上探头：网页里每 0.08 秒把“在哪一页、屏幕上有哪些按钮、双方在哪”写进 window.__st，flow.js 就照着点
# 用法：python3 tests/web/probe.py <工程副本>。只改副本，别对着仓库跑
import sys

p = sys.argv[1] + "/scripts/main.gd"
s = open(p, encoding="utf8").read()


def before(mark, code):
    global s
    if s.count(mark) != 1:
        sys.exit("probe: main.gd 变了，找不到：" + mark)
    s = s.replace(mark, code + mark)


before(
    "func _notification(n: int) -> void:",
    """var _zt := 0.0


# 光标停在哪个按钮上：[字, 横, 竖]。没亮出来就是空的
func _spot() -> Array:
	var b := _hand()
	if not nav or b == null:
		return []
	var t: String = b.text if b is Button and b.text != "" else str(b.get_meta("k", ""))
	return [t, _mid_of(b).x / view.x, _mid_of(b).y / view.y, b.get_meta("v", 0)]


func _physics_process(d: float) -> void:
	_zt += d
	if _zt < 0.08:
		return
	_zt = 0
	var btns := []
	var k := Vector2(get_viewport().get_visible_rect().size)
	var q := [self]
	while q.size():
		var c: Node = q.pop_back()
		q.append_array(c.get_children())
		if not c is BaseButton or not c.is_visible_in_tree() or c.disabled:
			continue
		var r: Rect2 = c.get_global_rect()
		var t: String = c.text if c is Button else ""
		if t == "":
			t = str(c.get_meta("k", ""))
		btns.append([t, r.get_center().x / k.x, r.get_center().y / k.y, r.size.x, k.x, c.get_meta("v", 0)])
	var blobs := []
	if stage.sim:
		for b in stage.sim.blobs:
			blobs.append([b.pos.x, b.pos.y, b.m, b.charge])
	var now := {
		screen = screen,
		mode = mode,
		buttons = btns,
		blobs = blobs,
		on = ctl.enabled,
		paused = paused,
		state = stage.state,
		at = [at.x, at.y],
		lang = Lang.code(),
		port = port(),
		hand = _spot(),
		aim = [stage.sim.blobs[0].aim.x, stage.sim.blobs[0].aim.y] if stage.sim else [],
		spot = [ctl.home(0).x / k.x, ctl.home(0).y / k.y],
		base = [ctl.stick(0).start.x / k.x, ctl.stick(0).start.y / k.y] if ctl.stick(0) else [],
		view = k.x,
		tuck = [ctl.tuck_spot().x / k.x, ctl.tuck_spot().y / k.y] if ctl.stick(1) and not ctl.duo else [],
		coin = Save.d.coin,
		loose = Save.loose,
		cloud = Save.cloud,
		hush = Snd.hush,
		net = [net.state, net.code, net.seat, net.rtt, net.ready, room.why, room.typing, net.pick.duo, net.away],
		beat = stage.pair.beat if stage.pair else -1,
		sum = stage.pair._sums if stage.pair else {},
		round = round_no,
		wins = wins,
		tally = tally,
		w = last_result.get("w", -1),
		hint = hud.hint if hud.hint_t > 0 else "",
		dial = dial.text if dial.visible else "",
		land = stage.sim.size.x > stage.sim.size.y if stage.sim else false,
		trace = Save.d.get("daily", {}).get("run", {}).get("trace", ""),
	}
	JavaScriptBridge.eval("window.__st=%s" % JSON.stringify(now))
	# window.__bot = 1 就让电脑替这边打，联机的一局才打得完
	stage.bot = bool(JavaScriptBridge.eval("!!window.__bot"))
	# window.__earn = 100 就是挣一百个铜板并存下，查存档用
	var pay := int(JavaScriptBridge.eval("(()=>{const n=window.__earn||0;window.__earn=0;return n})()"))
	if pay:
		Save.earn(pay)
		Save.put()


""",
)
# 网址 # 后面可以带几个开关：old 装作玩过、all 全通关、swap 左右手对调
before(
    "	get_window().size_changed.connect(_resize)",
    """	var _h := str(JavaScriptBridge.eval("location.hash"))
	if "old" in _h:
		Save.d.seen["learn"] = true
		Save.d.seen["open"] = true
	if "swap" in _h:
		Save.d.swap = true
		ctl.swap = true
	if "all" in _h:
		for i in 40:
			Save.d.map["%d-%d" % [i / 5, i % 5]] = 1
""",
)
open(p, "w", encoding="utf8").write(s)

p = sys.argv[1] + "/scripts/stage/stage.gd"
s = open(p, encoding="utf8").read()
before("var pair: Pair", "var bot := false\nvar brain: Brain\n")
a = "pair.feed(ctl.read(me, sim, world.transform))"
before(
    a,
    "if bot and (brain == null or brain.me != me):\n\t\t\tbrain = Brain.new(me, 0.95 if me == 0 else 0.15)\n"
    "\t\tpair.feed(brain.act(sim, Pair.BEAT) if bot else ctl.read(me, sim, world.transform))\n\t\tcontinue\n\t\t",
)
open(p, "w", encoding="utf8").write(s)
