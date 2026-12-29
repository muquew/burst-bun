extends SceneTree
# godot --headless --path . -s tests/balance.gd -- <模式> <局数>
var hab := ""


func play(a: int, c: Array, sk: Array, sd: int, port := false, adds := [{}, {}]) -> Dictionary:
	var s := Sim.new()
	s.setup(a, c, port, sd, adds)
	var br := [Brain.new(0, sk[0], sd * 7 + 1), Brain.new(1, sk[1], sd * 13 + 5)]
	br[0].habit = hab
	var tucks := [0, 0]
	var tucked := 0
	var ults := [0, 0]
	var was := [0.0, 0.0]
	var lead := 0
	var flips := 0
	var hits := 0
	var saves := 0
	var shots := 0
	var nan := false
	var catches := 0
	while not s.over and s.t < 240:
		s.step(1.0 / 60, [br[0].act(s, 1.0 / 60), br[1].act(s, 1.0 / 60)])
		for e in s.events:
			if e.k == "hit":
				hits += 1
			elif e.k == "saved":
				saves += 1
			elif e.k == "shoot":
				shots += 1
			elif e.k == "catch":
				catches += 1
				tucked += int(e.tuck)
			elif e.k == "tuck":
				tucks[e.b] += 1
		s.events.clear()
		var d := s.blobs[0].fat - s.blobs[1].fat
		if absf(d) > 0.25 and signi(int(signf(d))) != lead:
			if lead != 0:
				flips += 1
			lead = int(signf(d))
		if not s.blobs[0].pos.is_finite() or s.blobs[0].m < 0:
			nan = true
		for i in 2:
			if s.blobs[i].ult_t > was[i]:
				ults[i] += 1
		was = [s.blobs[0].ult_t, s.blobs[1].ult_t]
	return {
		ults = ults,
		w = s.winner,
		t = s.t,
		flips = flips,
		hits = hits,
		saves = saves,
		shots = shots,
		nan = nan,
		catches = catches,
		tucks = tucks[0] + tucks[1],
		tucked = tucked,
		n = s.doughs.size(),
	}


func street(st: int, k: int, sk: float, count: int, hot: bool, only := -1) -> Dictionary:
	var level: Dictionary = Data.hot(st, k) if hot else Data.street[st].nodes[k]
	var w := 0
	var ts := []
	var goals := [0, 0]
	var bad := 0
	var ults := 0
	var foe_ult := 0
	for i in count:
		var s := Sim.new()
		var who: int = level.get("who", 0)
		var me := only if only >= 0 else i % (st + 1) if st else 0
		var solo: bool = level.t in ["wave", "serve"]
		var o: Dictionary = level.duplicate(true)
		o.mode = "duel" if level.t == "boss" else level.t
		o.boss = level.t == "boss"
		o.erase("goals")
		if level.t == "ball":
			o.goals = 3
		s.setup(
			Data.street[st].arena,
			[me] if solo else [me, me if who < 0 else who],
			i % 2 == 1,
			i * 17 + 3,
			[{}, level.get("adds", {})],
			o
		)
		var br := [Brain.new(0, sk, i * 7 + 1), Brain.new(1, level.get("skill", 0.0), i * 13 + 5)]
		br[0].habit = hab
		var g := {
			ult = 0,
			catch = 0,
			saves = 0,
			lost = 0,
			overs = 0,
			combo = 0,
			miss = 0,
			against = 0,
			t = 0.0,
			max = 100.0,
		}
		while not s.over and s.t < 240:
			var inp := [br[0].act(s, 1.0 / 60)]
			if not solo:
				inp.append(br[1].act(s, 1.0 / 60))
			s.step(1.0 / 60, inp)
			g.max = maxf(g.max, s.blobs[0].m)
			for e in s.events:
				if e.k == "ult":
					g.ult += int(e.b == 0)
					foe_ult += int(e.b == 1)
				elif e.k == "catch" and e.b == 0:
					g.catch += 1
				elif e.k == "saved" and e.b == 0:
					g.saves += 1
				elif e.k == "angry":
					g.miss += 1
				elif e.k in ["goal", "point"] and e.by == 1:
					g.against += 1
			s.events.clear()
			if not s.blobs[0].pos.is_finite():
				bad += 1
				break
		g.t = s.t
		g.combo = s.top
		g.overs = s.blobs[0].overs
		ults += g.ult
		ts.append(s.t)
		if s.t >= 240:
			bad += 1
		if s.winner == 0:
			w += 1
			for j in 2:
				goals[j] += int(Data.met(level.goals[j], g))
	ts.sort()
	if only >= 0:
		return {t = level.t, w = 100.0 * w / count, ts = ts[count / 2]}
	print(
		(
			"%d-%d %s%s\t过关 %3.0f%%  %3.0f/%3.0f/%3.0f 秒  目标 %s %.0f%% / %s %.0f%%  绝活 %.1f:%.1f%s"
			% [
				st + 1,
				k + 1,
				Data.node_name(level),
				"辣" if hot else "",
				100.0 * w / count,
				ts[count / 10],
				ts[count / 2],
				ts[count * 9 / 10],
				level.goals[0],
				100.0 * goals[0] / maxi(1, w),
				level.goals[1],
				100.0 * goals[1] / maxi(1, w),
				float(ults) / count,
				float(foe_ult) / count,
				"  异常 %d" % bad if bad else "",
			]
		)
	)
	return {}


# 同一个角色把整条街打一遍，按玩法分开看好不好用：过关率和用时
func roster(who: int, sk: float, count: int) -> void:
	var sum := {}
	var just := OS.get_environment("ONLY")
	for st in 8:
		for k in 4:
			if just != "" and Data.street[st].nodes[k].t != just:
				continue
			var r := street(st, k, sk, count, false, who)
			for key in [r.t, "all"]:
				if not sum.has(key):
					sum[key] = [0.0, 0.0, 0]
				sum[key][0] += r.w
				sum[key][1] += r.ts
				sum[key][2] += 1
	var row := ""
	for key in ["duel", "boss", "wave", "serve", "ball", "scale", "bomb", "ring", "all"]:
		if not sum.has(key):
			continue
		var q: Array = sum[key]
		row += "  %s %3.0f%%/%2.0fs" % [key, q[0] / q[2], q[1] / q[2]]
	print("%s\t%s" % [Data.chars[who].name, row])


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() else "len"
	var count := int(a[1]) if a.size() > 1 else 60
	match mode:
		"street":  # 某一关、某个水平的玩家过关率：street 局数 摊 关 水平 [hot]。HABIT=notuck 是不会收炮的玩家
			hab = OS.get_environment("HABIT")
			for k in [int(a[3])] if int(a[3]) >= 0 else [0, 1, 2, 3]:
				street(int(a[2]), k, float(a[4]), count, a.size() > 5)
		"roster":  # 哪个角色在哪种玩法里太强太弱：roster 局数 角色 水平
			hab = OS.get_environment("HABIT")
			roster(int(a[2]), float(a[3]), count)
		"horde":  # 一起扛能撑到第几波
			var out := []
			for i in count:
				var s := Sim.new()
				s.setup(
					i % 8,
					[i % 8, (i * 3 + 1) % 8],
					false,
					i + 1,
					[{}, {}],
					{mode = "wave", coop = true, endless = true, dishes = true}
				)
				var br := [Brain.new(0, float(a[2]), i + 5), Brain.new(1, float(a[2]), i + 9)]
				while not s.over and s.t < 900:
					s.step(1.0 / 60, [br[0].act(s, 1.0 / 60), br[1].act(s, 1.0 / 60)])
					s.events.clear()
				out.append("%d波/%d秒" % [s.wave, s.t])
			print("一起扛 水平 %s：" % a[2], out)
		"len":
			for sk in [float(a[2])] if a.size() > 2 else [0.2, 0.5, 0.9]:
				var ts := []
				var f := 0
				var sv := 0
				var h := 0
				var sh := 0
				var to := 0
				var bad := 0
				var w := 0
				var ca := 0
				var tu := [0.0, 0.0]
				var uu := 0.0
				for i in count:
					var r := play(0, [0, 0], [sk, sk], i + 1)
					ts.append(r.t)
					f += r.flips
					sv += r.saves
					h += r.hits
					sh += r.shots
					to += int(r.w < 0)
					bad += int(r.nan)
					w += int(r.w == 0)
					ca += r.catches
					tu[0] += float(r.tucks) / count
					tu[1] += float(r.tucked) / count
					uu += float(r.ults[0] + r.ults[1]) / count / 2
				ts.sort()
				print(
					(
						(
							"绝活/局 %.1f  skill %.1f  时长 p10/50/90 %.0f/%.0f/%.0f  翻盘/局 %.1f  "
							+ "憋回/局 %.1f  命中率 %.0f%%  接住/局 %.1f  收炮/局 %.1f 接住 %.1f  超时 %d  先手胜 %.0f%%  异常 %d"
						)
						% [
							uu,
							sk,
							ts[count / 10],
							ts[count / 2],
							ts[count * 9 / 10],
							float(f) / count,
							float(sv) / count,
							100.0 * h / sh,
							float(ca) / count,
							tu[0],
							tu[1],
							to,
							100.0 * w / count,
							bad,
						]
					)
				)
		"skill":
			for p in [[[0.3, 0.1], [0.5, 0.3], [0.7, 0.5], [0.9, 0.7]][int(a[2])]]:
				var w := 0
				for i in count:
					w += int(play(0, [0, 0], p, i + 1).w == 0)
				print("水平 %.1f 对 %.1f  胜率 %.0f%%" % [p[0], p[1], 100.0 * w / count])
		"chars":
			var tot := []
			tot.resize(8)
			tot.fill(0.0)
			# 一次只测一名角色（第三个参数 0~7），好几个进程并行
			for i in [int(a[2])]:
				var w := 0
				var n := 0
				var row := ""
				for j in 8:
					if i == j:
						row += "   -"
						continue
					var x := 0
					for k in count:
						var side := k % 2
						var r := play(
							k % 8, [i, j] if side == 0 else [j, i], [0.7, 0.7], k * 31 + j + 1
						)
						x += int(r.w == side)
					w += x
					n += count
					row += "%4.0f" % (100.0 * x / count)
				print("%s\t%s   总 %.0f%%" % [Data.chars[i].name, row, 100.0 * w / n])
		"cheese":  # 死板打法对上正常电脑
			var w := 0
			var ts := 0.0
			var sk := float(a[3]) if a.size() > 3 else 0.6
			for i in count:
				hab = a[2]
				var r := play(i % 8, [0, 0], [sk, sk], i + 1)
				w += int(r.w == 0)
				ts += r.t
			print("%s  水平 %.1f  胜率 %.0f%%  平均 %.0f 秒" % [a[2], sk, 100.0 * w / count, ts / count])
		"adds":  # 只有一边带这样配料时的胜率，第三个参数是第几样
			for q in a.slice(2):
				var id: String = Data.adds[int(q)].id
				var w := 0
				for i in count:
					var side := i % 2
					var ad := [{}, {}]
					ad[side] = {id: 1}
					w += int(play(i % 8, [i % 5, i % 5], [0.6, 0.6], i + 1, false, ad).w == side)
				print("%s 胜率 %.0f%%" % [Data.adds[int(q)].name, 100.0 * w / count])
		"arenas":
			for ar in range(int(a[2]) * 2, int(a[2]) * 2 + 2):
				var ts := []
				var to := 0
				var w := 0
				var bad := 0
				for i in count:
					var r := play(ar, [0, 0], [0.6, 0.6], i + 1, i % 2 == 1)
					ts.append(r.t)
					to += int(r.w < 0)
					w += int(r.w == 0)
					bad += int(r.nan)
				ts.sort()
				print(
					(
						"%s\t中位 %.0f 秒  p90 %.0f  超时 %d  0号胜 %.0f%%  异常 %d"
						% [
							Data.arenas[ar].name,
							ts[count / 2],
							ts[count * 9 / 10],
							to,
							100.0 * w / count,
							bad,
						]
					)
				)
	quit()
