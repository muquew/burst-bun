extends SceneTree
# 走完整套真实流程：godot --headless --fixed-fps 60 --path . -s tools/soak.gd -- <ladder|run|combo|learn|nav|abuse> [参数]
var m: Node
var S: Node
func _initialize() -> void: go.call_deferred()
func until(f: Callable, cap := 60 * 400) -> bool:
	for i in cap:
		if f.call(): return true
		await process_frame
	return false
func go() -> void:
	var a := OS.get_cmdline_user_args(); S = root.get_node("/root/Save"); S.disk = false; S.d = S.fresh(); S.d.seen["learn"] = true
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	match a[0]:
		"ladder": # 用不同水平的“玩家”打一段关，看要重打几次。最后一个参数写 hot 就是加辣
			var sk := float(a[1]); m.ladder(); m.pick = int(a[2]); S.d.spicy = a.size() > 4; m._go_solo(); var tries := 0; var line := ""; var t0 := 0.0
			while true:
				if not await until(func(): return m.stage.state == "fight" or m.screen == "result"): print("卡住：开局"); break
				if m.screen == "result":
					tries += 1; t0 += m.log.t
					if m.last_result.w == 0:
						line += "第%d关 %d次 %d星  " % [m.pick + 1, tries, m.last_result.stars]; tries = 0
						if m.pick == int(a[3]): break
						m.pick += 1
					elif tries >= 12: line += "第%d关 12 次没过" % (m.pick + 1); break
					m._go_solo(); m.skip = true; await process_frame; continue
				if m.stage.brains[0] == null: m.stage.brains[0] = Brain.new(0, sk)
				await process_frame
			print("玩家水平 %.2f：%s 净打 %.0f 秒" % [sk, line, t0])
		"run": # 流水席一直吃到散席
			var sk := float(a[1]); var out := []; var secs := 0.0; var tables := 0
			for k in int(a[2]):
				m.pages.day = ""; S.d.run = Feast.open(k % 8, 100 + k + int(a[3]) * 50); m.pages.pick(); var r: Dictionary = S.d.run
				while true:
					var of := Feast.offers(r); if of.size(): Feast.take(r, of[k % of.size()].id)
					var over := false
					while true:
						m.pages.fight(); m.skip = true
						if not await until(func(): return m.stage.state == "fight"): print("卡住"); quit(1); return
						m.stage.brains[0] = Brain.new(0, sk)
						if not await until(func(): return m.screen == "result"): print("打不完"); quit(1); return
						secs += m.log.t; tables += 1
						if m.last_result.w == 0: break
						if m.last_result.eaten == "": over = true; break
					if over or r.n > 40: break
				out.append(r.n)
			print("水平 %.2f 吃到第几桌散席：%s  每桌 %.0f 秒" % [sk, out, secs / tables])
		"combo": # 每个角色对每个角色，场地轮着来，双人模式，顺便带上各种配料
			var n := 0
			for i in [int(a[1])]:
				for j in 8:
					m.mode = "duo"; m._match([i, j], (i * 3 + j) % 8, { ai = -1.0, adds = [{ Data.ADDS[i * 2].id: 1, Data.ADDS[j].id: 1 }, { Data.ADDS[8 + j].id: 1 }] }); m.skip = true
					while m.screen != "result":
						if m.stage.state == "fight" and m.stage.brains[0] == null: m.stage.brains = [Brain.new(0, .6), Brain.new(1, .6)]
						n += 1; await process_frame
						if n > 60 * 60 * 90: print("超时"); quit(1); return
			print("组合 %s 跑完，%.0f 分钟游戏时间" % [a[1], n / 3600.0])
		"learn": # 机器人照着提示把教学走完
			S.d.seen.clear(); m._first(m.ladder); var seen := []; var bot := Brain.new(0, .9); var ok := await until(func():
				if m.study == null: return true
				var L = m.study; var s: Sim = m.stage.sim; var b := s.blobs[0]; var f := s.blobs[1]
				if not L.step in seen: seen.append(L.step)
				if m.stage.state != "fight": return false
				var o := { move = Vector2.ZERO, aim = f.pos - b.pos, hold = false }
				match L.step:
					0: if m.stage.marks.size(): o.move = (m.stage.marks[0] - b.pos).normalized()
					1, 5: o.hold = b.charge < .8
					2: for d in s.doughs: if not d.hot: o.move = (d.pos - b.pos).normalized()
					3:
						var d := Brain._incoming(s, b); o.hold = b.charge >= 0 and b.charge < .95 or d != null and Brain._eta(b, d) < .1
					4: o.hold = b.charge < .3
				m.ctl.enabled = false; m.stage.brains[0] = Puppet.new(o); return false, 60 * 120)
			await create_timer(.3).timeout; print("教学走完 " if ok else "教学卡住 ", seen, " 到了 ", m.screen, " 行头 ", S.d.hats)
		"nav": # 只用方向键和回车走遍菜单
			var key := func(k: int) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; root.push_input(e); await process_frame; await process_frame
			S.d.stars = [1, 1, 1, 1, 1, 1, 1, 1]; m.title(); var ok := []
			await key.call(KEY_RIGHT); await key.call(KEY_ENTER); ok.append(["回车进闯关", m.screen]); await key.call(KEY_RIGHT); var p0: int = S.d.who; for i in 6: await key.call(KEY_DOWN)
			for i in 6: await key.call(KEY_LEFT)
			await key.call(KEY_ENTER); ok.append(["选到换角色的箭头", "%d→%d" % [p0, S.d.who]]); await key.call(KEY_ESCAPE); ok.append(["返回", m.screen])
			await key.call(KEY_RIGHT); await key.call(KEY_ENTER); ok.append(["右边一格", m.screen]); await key.call(KEY_ESCAPE); await key.call(KEY_UP); await key.call(KEY_UP); await key.call(KEY_ENTER); ok.append(["往上选到图标", m.screen]); await key.call(KEY_ESCAPE)
			for x in ok: print(x[0], "：", x[1])
		"abuse": # 各种不按套路：倒计时里转屏、退出、暂停、连点
			var ok := []
			m._go_solo(); await create_timer(.3).timeout; m._resize(); ok.append(["亮相时转屏仍会开打", await until(func(): return m.stage.state == "fight", 400)])
			m._pause(); await create_timer(.5).timeout; m._resize(); m._resume(); ok.append(["暂停中转屏再继续", not paused and m.stage.state == "fight"])
			m._pause(); m._resume(); m.stage.state = "off"; m.ladder(); await create_timer(3.5).timeout; ok.append(["退出后回到菜单，不会偷偷开打", m.screen == "ladder" and not m.ctl.enabled])
			m._go_solo(); await create_timer(.2).timeout; m.ladder(); await create_timer(3.5).timeout; ok.append(["亮相时退出", m.screen == "ladder" and not m.ctl.enabled])
			m._go_solo(); await create_timer(.5).timeout; m._pause(); await create_timer(3.0).timeout; ok.append(["亮相时暂停会停住", m.stage.state == "intro" and paused]); m._resume(); ok.append(["继续后照样开打", await until(func(): return m.stage.state == "fight", 400)])
			for i in 12: m._go_solo()
			await create_timer(3.4).timeout; ok.append(["连点开打只开一局", m.stage.state == "fight" and m.round_no == 1])
			m.stage.sim.blobs[0].m = 400.0; await until(func(): return m.stage.state == "ko", 300); m._resize(); ok.append(["爆的瞬间转屏", await until(func(): return m.round_no == 2 and m.stage.state == "fight", 900)])
			m.stage.sim.blobs[0].m = 22.0; m.stage.sim.doughs.clear(); m.stage.sim.blobs[1].m = 22.0; ok.append(["两边都没肉也能打完", await until(func(): return m.screen == "result" or m.round_no == 3, 60 * 260)])
			m.lesson(); await create_timer(.5).timeout; m._resize(); m.stage.sim.blobs[0].m = 900.0; await until(func(): return m.stage.state == "ko", 400); ok.append(["教学里自己爆了会重来", await until(func(): return m.stage.state == "fight", 900) and m.study != null]); m.stage.state = "off"; m.title(); await process_frame; ok.append(["退出教学", m.study == null and m.hud.task.is_empty()])
			S.d.daily = { day = "2000-01-01", best = 9, run = { a = 1 } }; m.pages.feast(); ok.append(["过了一天，今日席换新的", S.d.daily.best == 0 and S.d.daily.run.is_empty()])
			S.d.run = {}; m.pages._sit(false); var before: Array = Feast.offers(S.d.run).map(func(x): return x.id); m.pages.feast(); m.pages._sit(false); ok.append(["退出再进，三样配料不变", before == Feast.offers(S.d.run).map(func(x): return x.id)])
			ok.append(["同一天的今日席人人一样", str(Feast.table(Feast.daily("2026-12-26"))) == str(Feast.table(Feast.daily("2026-12-26"))) and Feast.daily("2026-12-26").seed != Feast.daily("2026-12-27").seed])
			for x in ok: print("过  " if x[1] else "没过 ", x[0])
	quit()

class Puppet extends Brain:
	var o: Dictionary
	func _init(x: Dictionary) -> void: super(0, 0.0); o = x
	func act(_s: Sim, _dt: float) -> Dictionary: return o
