class_name Brain
extends RefCounted
# 电脑玩家。skill 0~1：反应、准头、会不会躲、懂不懂该胖还是该瘦。

var skill := .5
var me := 0
var want_c := .4
var strafe := 1.0
var flip := 0.0
var err := 0.0
var think := 0.0
var move := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var wait := 0.0
var habit := ""   # 只给测试用：强迫电脑用某种死板打法

func _init(id: int, s: float, seed_v := 0) -> void:
	me = id; skill = s
	if seed_v: rng.seed = seed_v
	else: rng.randomize()

func act(s: Sim, dt: float) -> Dictionary:
	var b := s.blobs[me]; var f := s.foe(b); var to := f.pos - b.pos; var dist := to.length()
	flip -= dt; think -= dt; wait -= dt
	if flip <= 0: flip = rng.randf_range(.5, 1.5); strafe = -strafe if rng.randf() < .6 else strafe
	if think <= 0:
		think = lerpf(.3, .05, skill); err = rng.randfn(0, lerpf(.3, .035, skill)); move = _steer(s, b, f, to, dist)
	var lead := f.pos + f.vel * (dist / (Sim.SHOT_V * (1.12 - .36 * maxf(b.charge, 0)))) * lerpf(0, .95, skill)
	var aim := (lead - b.pos).normalized().rotated(err)
	var hold := b.charge >= 0
	var urgent := b.over > 0
	if not hold and b.cool <= 0 and wait <= 0:
		if b.m > Sim.MINM + 6:
			hold = true
			# 胖就憋大炮，瘦就省着打
			want_c = clampf(rng.randf_range(.05, .5) + b.fat * .5 + (.25 if f.fat > .6 else 0.0), .03, 1.0)
	elif hold:
		var clear := _clear(s, b.pos, lead)
		if urgent: want_c = minf(want_c, .75 if b.over < .7 else 0.0)
		if b.charge >= want_c and (clear or urgent or b.charge >= 1.0 and rng.randf() < dt * 3):
			hold = false; wait = lerpf(.9, .04, skill) * rng.randf_range(.5, 1.3) * (.3 if urgent else 1.0)
	match habit:
		"spam": hold = b.charge < 0 and b.cool <= 0
		"full": hold = b.charge < 1.0
		"mid": hold = b.charge < .5
		"hide": hold = false; move = (Vector2(90, 90) - b.pos).limit_length(1.0)
		"noeat": pass
	return { move = move, aim = aim, hold = hold }

func _clear(s: Sim, a: Vector2, b: Vector2) -> bool:
	for p in s.posts:
		if Geometry2D.get_closest_point_to_segment(p.pos, a, b).distance_to(p.pos) < p.r + 14: return false
	return true

func _steer(s: Sim, b: Sim.Blob, f: Sim.Blob, to: Vector2, dist: float) -> Vector2:
	var n := to / maxf(dist, 1); var v := Vector2(-n.y, n.x) * strafe * .75
	var like := lerpf(420.0, 520.0, skill) + b.fat * 160.0 - f.fat * 130.0 * skill
	v += n * clampf((dist - like) / 180.0, -1, 1)
	var thin := b.m < 55.0
	for d in s.doughs:
		var q := d.pos - b.pos; var l := maxf(q.length() - b.r(), 1.0)
		if d.hot and d.own != me:
			var sp := d.vel.length(); var dir := d.vel / maxf(sp, 1); var along := -q.dot(dir)
			if along > 0 and along < 700:
				var miss := q + dir * along; var need := b.r() + d.r() + 26
				if miss.length() < need and rng.randf() < .15 + skill * .85:
					var side := -miss.normalized() if miss.length() > 4 else Vector2(-dir.y, dir.x) * strafe
					v += side * 3.2 * skill
		elif not d.hot:
			if d.z > 0:
				if d.z < 420 and l < 90: v -= q.normalized() * 1.6 * skill
			elif thin and l < 480: v += q.normalized() * (1.5 if l < 240 else .8)
			elif b.fat > .3 and l < 90: v -= q.normalized() * (1.0 - l / 90.0) * 2.0 * skill * b.fat
	for p in s.posts:
		var q: Vector2 = b.pos - p.pos; var l: float = q.length() - p.r - b.r()
		if l < 60: v += q.normalized() * 1.2
	for p in s.vents:
		var q: Vector2 = b.pos - p.pos
		if p.t < 1.0 and q.length() < 190: v += q.normalized() * 2.0 * skill
	var c := s.size * .5; var e := b.r() + 110
	v += Vector2(clampf((e - b.pos.x) / 110, 0, 1) - clampf((b.pos.x - s.size.x + e) / 110, 0, 1), clampf((e - b.pos.y) / 110, 0, 1) - clampf((b.pos.y - s.size.y + e) / 110, 0, 1)) * 1.7
	return v.limit_length(1.0)
