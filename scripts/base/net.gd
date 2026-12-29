class_name Net
extends RefCounted
# 联机：两台设备直连以后，谁在、用谁、打什么、操作怎么送过去。怎么碰头、怎么直连在网页那头（server/page/link.js），
# 这里只从 wire 收一行一行的字、发一行一行的字。对局怎么走成一样在 pair.gd。
# wire 收到的每行头一个字母说是什么：r 房号  o 连上了（后面是第几个座位）  t 要紧的话（JSON，不会丢）  p 操作（会丢）
#   b 进房的没连上就走了（后面是原因）  x 断了（后面是原因）

signal changed  # 房间里有变化，页面该重摆了
signal begin(go: Dictionary)  # 开一局
signal gone(why: String)  # 断了

enum { OFF, OPENING, WAITING, JOINING, LINKED }

const QUIET := 2.5  # 这么久没听见对面，就说一声
const DEAD := 20.0  # 这么久还没有，就当他走了
const IDLE := 60.0  # 没在打的时候可以多等等
const GONE := 300.0  # 对面说了是切出去的，房间里等久一点：多半在转链接
const SEND := 1.0 / 65  # 一秒最多发几回

static var sham := false  # 测试和截图用：装作能联机

var wire: Object
var state := OFF
var code := ""
var seat := 0
var me := {}  # {v 版本, who 用谁, wear 花色, hat 行头}
var them := {}
var pick := {duo = 0, arena = -1}  # 打什么、在哪打，开房的说了算
var ready := [false, false]
var rtt := 0.0  # 来回几秒
var rough := 0.0  # 忽快忽慢多少
var heard := 0.0  # 多久没听见对面了
var part := -1  # 对面还在下载台面，下到百分之几；-1 是没在下
var mine := -1  # 我自己的，上回告诉他的是几
var miss := ""  # 刚才有人进来过，没连上，是为什么
var away := false  # 对面切到别的应用去了，网页那头替他说的
var game := 0  # 第几场
var pairs := {}  # 这一场第几局 -> Pair

var _clock := 0.0
var _send := 0.0
var _ping := 0.0
var _trips: Array = []


# 浏览器里才有直连；CrazyGames 要用它自己的一套邀请，先不放
static func can(host: String) -> bool:
	if sham:
		return host != "crazy"
	if not OS.has_feature("web") or host == "crazy":
		return false
	return bool(JavaScriptBridge.eval("!!(window.burstNet&&window.RTCPeerConnection)"))


# back 是接着等刚才那间：手机把网页收走，又重开了
func open(back := false) -> void:
	_fresh(OPENING)
	wire.host(back)


func join(room: String) -> void:
	_fresh(JOINING)
	code = room.to_upper()
	wire.join(code)


func leave() -> void:
	if state != OFF:
		state = OFF
		wire.leave()


func _fresh(s: int) -> void:
	if wire == null:
		wire = JavaScriptBridge.get_interface("burstNet")
	wire.leave()
	state = s
	code = ""
	them = {}
	ready = [false, false]
	rtt = 0.0
	rough = 0.0
	heard = 0.0
	miss = ""
	away = false
	part = -1
	mine = -1
	game = 0
	pairs = {}
	_trips = []


# ---- 要紧的话 ----
func say(what: Dictionary) -> void:
	if state == LINKED:
		wire.say(JSON.stringify(what))


# 我换了人、换了行头，或者（开房的）换了玩法
func tell() -> void:
	say({me = me, pick = pick} if seat == 0 else {me = me})


# 按“开打”。两边都按了，开房的那边喊开始
func agree(on: bool) -> void:
	ready[seat] = on
	say({ready = on})
	_go()
	changed.emit()


func _go() -> void:
	if seat != 0 or not ready[0] or not ready[1]:
		return
	game += 1
	var go := {
		game = game,
		seed = randi_range(1, 0x7fffffff),
		duo = pick.duo,
		arena = pick.arena if pick.arena >= 0 else randi() % 8,
		who = [me, them],
	}
	say({go = go})
	_start(go)


func _start(go: Dictionary) -> void:
	ready = [false, false]
	game = go.game
	pairs = {}
	begin.emit(go)


# 对面没动静，最多等他多久
func patience() -> float:
	if pairs.values().any(func(p: Pair) -> bool: return not p.over):
		return IDLE if away else DEAD
	return GONE if away else IDLE


# 操作晚几拍生效：够走完单程，再留一点给忽快忽慢
func late() -> int:
	return clampi(ceili((rtt * 0.5 + rough * 1.5 + 0.006) / Pair.BEAT) + 1, 3, 14)


# 第 n 局的那一份。对面可能先开打，包先到，所以谁先要谁先建
func pair(n: int) -> Pair:
	if not pairs.has(n):
		pairs[n] = Pair.new(seat, late())  # 每一局都照这会儿的延迟重新定
	return pairs[n]


# ---- 每帧 ----
func tick(dt: float) -> void:
	if state == OFF or wire == null:
		return
	_clock += dt
	var got: Variant = wire.take()
	if got is String:
		for l in got.split("\n", false):
			_hear(l.substr(0, 1), l.substr(1))
			if state == OFF:
				return
	if state != LINKED:
		return
	# 自己切走了一阵刚回来：先听一会儿再说对面在不在
	heard = heard + dt if dt < 1 else minf(heard, QUIET)
	if heard > patience():
		_lost("left")
		return
	_ping -= dt
	if _ping <= 0:
		_ping = 0.25
		wire.put(_line([2, _ms()]))
	_send -= dt
	if _send > 0:
		return
	_send = maxf(_send + SEND, 0)
	for n in pairs:  # 上一局可能还欠着对面最后几拍
		var p: Pair = pairs[n]
		if p.owes() or not p.over:
			var b := PackedByteArray([1, game & 255, n])
			b.append_array(p.pack())
			wire.put(Marshalls.raw_to_base64(b))


func _ms() -> int:
	return int(_clock * 1000) & 0x7fffffff


func _line(l: Array) -> String:
	var b := PackedByteArray([l[0], 0, 0, 0, 0])
	b.encode_u32(1, l[1])
	return Marshalls.raw_to_base64(b)


func _hear(kind: String, s: String) -> void:
	match kind:
		"r":
			code = s
			state = WAITING
			changed.emit()
		"b":
			miss = s if s == "path" else ""
			changed.emit()
		"o":
			state = LINKED
			seat = int(s)
			heard = 0
			tell()
			changed.emit()
		"t":
			var d: Variant = JSON.parse_string(s)
			if d is Dictionary:
				_told(d)
		"p":
			_took(Marshalls.base64_to_raw(s))
		"x":
			_lost(s)


func _lost(why: String) -> void:
	state = OFF
	wire.leave()
	gone.emit(why)


func _told(d: Dictionary) -> void:
	heard = 0
	if d.get("me") is Dictionary:
		var o: Dictionary = d.me
		them = {
			v = str(o.get("v", "")),
			who = _num(o.get("who"), 0, 7),
			wear = _num(o.get("wear"), 0, 4),
			hat = _hat(str(o.get("hat", ""))),
		}
		if them.v != me.v:
			_lost("version")
			return
	if d.get("pick") is Dictionary and seat == 1:
		pick = {
			duo = _num(d.pick.get("duo"), 0, 6),
			arena = _num(d.pick.get("arena"), -1, 7),
		}
	if d.has("part"):
		part = _num(d.part, -1, 100)
		return
	if d.has("away"):
		away = d.away == true
	if d.has("ready"):
		ready[1 - seat] = d.ready == true
		_go()
	if d.get("go") is Dictionary and seat == 1:
		var g: Dictionary = d.go
		_start(
			{
				game = _num(g.get("game"), 1, 0xffff),
				seed = _num(g.get("seed"), 1, 0x7fffffff),
				duo = _num(g.get("duo"), 0, 6),
				arena = _num(g.get("arena"), 0, 7),
				who = [them, me],
			}
		)
		return
	changed.emit()


# 对面报来的不一定是数，也不一定在范围里
func _num(v: Variant, least: int, most: int) -> int:
	return clampi(int(v), least, most) if v is float or v is int else least


# 对面报来的行头不一定认得，不认得就不戴
func _hat(id: String) -> String:
	return id if Data.feats.any(func(f: Dictionary): return f.get("hat", "") == id) else ""


func _took(b: PackedByteArray) -> void:
	if b.size() < 5:
		return
	heard = 0
	match b[0]:
		1:
			if b[1] == game & 255 and b[2] < 12:
				pair(b[2]).unpack(b.slice(3), rtt * 0.5 / Pair.BEAT)
		2:
			wire.put(_line([3, b.decode_u32(1)]))
		3:
			_trips.append(clampf((_ms() - b.decode_u32(1)) / 1000.0, 0, 9))
			if _trips.size() > 24:
				_trips.pop_front()
			var l := _trips.duplicate()
			l.sort()
			rtt = l[l.size() / 2]
			rough = l[int(l.size() * 0.9)] - rtt
