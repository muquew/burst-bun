class_name Pair
# 联机的一局：两台设备各算各的，但每一拍用的操作一模一样，算出来就一模一样，所以只要互相递操作，不递画面。
# 自己的操作晚几拍（lag）才生效，留出路上的工夫；对面的还没到，就停在这一拍等。
# 包会丢，所以没被对面确认的操作每包都带着，丢一两个不要紧。不碰网络，收发交给 net.gd，测试里拿假的网来试。

const BEAT := 1.0 / 60  # 一拍多长，正好是规则走两步
const MOST := 60  # 一包最多带几拍
const EACH := 5  # 一拍几个字节
const HEAD := 18
const CHECK := 30  # 每隔这么多拍对一回账

var me := 0
var lag := 3
var beat := 0  # 接下来要算哪一拍
var now := [Pair.read(0, 0, 0, 0), Pair.read(0, 0, 0, 0)]  # 这一拍两个人的操作
var torn := false  # 两边算岔了
var wait := 0.0  # 等对面等了多久
var over := false  # 这局自己这边算完了
var pace := 1.0  # 走得比对面快，就慢下来一点等他

var _mine := PackedByteArray()  # 我每一拍的操作，从第 0 拍起
var _theirs := PackedByteArray()
var _seen := 0  # 对面收到我几拍了
var _sums := {}  # 对账用：第几拍 -> 局面算出来的数
var _owed := {}  # 对面先报来的
var _ahead := 0.0
var _asked := false  # 对面还在补发，说明没收到我的确认


func _init(seat: int, late: int) -> void:
	me = seat
	lag = late
	_mine.resize(late * EACH)


# ---- 一拍的操作压成五个字节。自己用的也是压过再解开的，两边才一样 ----
static func press(o: Dictionary) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(EACH)
	var v: Vector2 = o.move.limit_length(1)
	var a: Vector2 = o.aim
	b[0] = int(o.hold) | int(o.get("tuck", false)) << 1 | int(a != Vector2.ZERO) << 2
	b[1] = roundi(v.x * 100) + 100
	b[2] = roundi(v.y * 100) + 100
	b.encode_u16(3, roundi(fposmod(a.angle(), TAU) / TAU * 65536) & 0xffff)
	return b


static func read(flags: int, x: int, y: int, a: int) -> Dictionary:
	return {
		move = Vector2((x - 100) / 100.0, (y - 100) / 100.0) if x + y else Vector2.ZERO,
		aim = Vector2.from_angle(a / 65536.0 * TAU) if flags & 4 else Vector2.ZERO,
		hold = flags & 1 == 1,
		tuck = flags & 2 == 2,
	}


static func _at(b: PackedByteArray, i: int) -> Dictionary:
	i *= EACH
	return read(b[i], b[i + 1], b[i + 2], b.decode_u16(i + 3))


# ---- 走 ----
# 要不要读一下手上的操作。每一拍只读一回，等着的时候不重复读
func hungry() -> bool:
	return _mine.size() / EACH <= beat + lag


func feed(o: Dictionary) -> void:
	_mine.append_array(press(o))


# 这一拍两边的操作都到了没有。到了就放进 now
func step() -> bool:
	if _theirs.size() / EACH <= beat or _mine.size() / EACH <= beat:
		return false
	now[me] = _at(_mine, beat)
	now[1 - me] = _at(_theirs, beat)
	beat += 1
	wait = 0
	return true


# 每走完一拍报一下局面，隔一阵和对面对一回账
func check(s: Sim) -> void:
	if beat % CHECK == 0:
		_sums[beat] = digest(s)
		_match(beat)


func _match(n: int) -> void:
	if _sums.has(n) and _owed.has(n):
		torn = torn or _sums[n] != _owed[n]


static func digest(s: Sim) -> int:
	var l := [s.t, s.rng.state, s.score]
	for b in s.blobs:
		l.append_array([b.pos, b.vel, b.m, b.heat, b.charge, b.dead])
	for d in s.doughs:
		l.append_array([d.pos, d.vel, d.m])
	for q in s.mobs:
		l.append_array([q.pos, q.fat])
	return hash(l) & 0xffffffff


# ---- 收发 ----
# 对面还缺我的操作，就还得接着发，哪怕我这边已经打完了
func owes() -> bool:
	return _asked or _seen < _mine.size() / EACH


func pack() -> PackedByteArray:
	_asked = false
	var from := _seen
	var n := mini(_mine.size() / EACH - from, MOST)
	var b := PackedByteArray()
	b.resize(HEAD)
	b.encode_u32(0, from)
	b[4] = n
	b.encode_u32(5, _theirs.size() / EACH)  # 收到你几拍了
	b.encode_u32(9, beat)
	var last := beat / CHECK * CHECK
	b[13] = int(_sums.has(last))
	b.encode_u32(14, _sums.get(last, 0))
	b.append_array(_mine.slice(from * EACH, (from + n) * EACH))
	return b


# trip 是单程要几拍
func unpack(b: PackedByteArray, trip := 0.0) -> void:
	if b.size() < HEAD or b.size() != HEAD + b[4] * EACH:
		return
	_asked = _asked or b[4] > 0
	var from := b.decode_u32(0)
	var have := _theirs.size() / EACH
	if from <= have and from + b[4] > have:
		_theirs.append_array(b.slice(HEAD + (have - from) * EACH))
	_seen = clampi(b.decode_u32(5), _seen, _mine.size() / EACH)
	var at := b.decode_u32(9)
	if b[13]:
		var n := at / CHECK * CHECK
		_owed[n] = b.decode_u32(14)
		_match(n)
	# 他这会儿大概走到哪了。我走在前面就慢一点，两边都不用老停下来等
	_ahead = lerpf(_ahead, beat - (at + trip), 0.1)
	pace = 1.0 - clampf((_ahead - 0.5) * 0.02, 0, 0.12)
