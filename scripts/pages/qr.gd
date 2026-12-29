class_name Qr
# 画二维码：给一串网址，还一张 29×29 的格子。只会一种规格（版本 3，纠错 M，最多 42 个字节），联机的链接正好放得下。
# 作者页那张是固定的，早就算好了写在 about.gd 里。

const N := 29
const DATA := 44
const FIX := 26  # 纠错码几个


static func make(s: String) -> Array:
	var b := s.to_utf8_buffer()
	if b.size() > DATA - 2:
		return []
	# 四位“这是字节”，八位长度，内容，收尾，不够的拿两个固定的数轮着填
	var bits := ""
	bits += "0100" + _bin(b.size(), 8)
	for x in b:
		bits += _bin(x, 8)
	bits += "0000".left(DATA * 8 - bits.length())
	while bits.length() % 8:
		bits += "0"
	var words := []
	for i in bits.length() / 8:
		words.append(bits.substr(i * 8, 8).bin_to_int())
	var pad := 0
	while words.size() < DATA:
		words.append([0xec, 0x11][pad % 2])
		pad += 1
	words.append_array(_fix(words))
	return _lay(words)


static func _bin(x: int, n: int) -> String:
	var s := ""
	for i in n:
		s += str(x >> (n - 1 - i) & 1)
	return s


# 纠错码：在 256 个数的有限域里做除法
static func _fix(words: Array) -> Array:
	var up := []  # 2 的多少次方
	var x := 1
	for i in 255:
		up.append(x)
		x = x << 1 ^ (0x11d if x & 128 else 0)
	var mul := func(a: int, b: int) -> int:
		return 0 if a == 0 or b == 0 else up[(up.find(a) + up.find(b)) % 255]
	var gen := [1]
	for i in FIX:
		var next := gen + [0]
		for k in gen.size():
			next[k + 1] ^= mul.call(gen[k], up[i])
		gen = next
	var rest := words.duplicate()
	for i in FIX:
		rest.append(0)
	for i in words.size():
		var k: int = rest[i]
		if k:
			for q in gen.size():
				rest[i + q] ^= mul.call(gen[q], k)
	return rest.slice(words.size())


static func _lay(words: Array) -> Array:
	var on := []  # 每格是不是黑的
	var used := []  # 定位用的格子，不放内容
	for y in N:
		on.append([])
		used.append([])
		for x in N:
			on[y].append(false)
			used[y].append(false)
	var set_at := func(x: int, y: int, v: bool) -> void:
		if x >= 0 and y >= 0 and x < N and y < N:
			on[y][x] = v
			used[y][x] = true
	for i in N:  # 两条虚线
		set_at.call(i, 6, i % 2 == 0)
		set_at.call(6, i, i % 2 == 0)
	for c in [[3, 3], [N - 4, 3], [3, N - 4]]:  # 三个角
		for y in range(-4, 5):
			for x in range(-4, 5):
				var d := maxi(absi(x), absi(y))
				set_at.call(c[0] + x, c[1] + y, d != 2 and d != 4)
	for y in range(-2, 3):  # 右下那个小的
		for x in range(-2, 3):
			set_at.call(22 + x, 22 + y, maxi(absi(x), absi(y)) != 1)
	for i in 9:  # 写规格的地方先占着
		for q in [[8, i], [i, 8], [N - 1 - i, 8], [8, N - 1 - i]]:
			if i < 8 or q[0] < 9 and q[1] < 9:
				used[q[1]][q[0]] = true
	set_at.call(8, N - 8, true)
	# 内容从右下角起，两列两列地蛇形往上往下填，隔一种花纹翻一下黑白
	var i := 0
	var x := N - 1
	while x > 0:
		if x == 6:
			x -= 1
		for k in N:
			var y: int = N - 1 - k if (x + 1) & 2 == 0 else k
			if x < 6:
				y = N - 1 - k if x & 2 == 0 else k
			for c in [x, x - 1]:
				if not used[y][c]:
					var v := false
					if i < words.size() * 8:
						v = words[i >> 3] >> (7 - (i & 7)) & 1 == 1
					on[y][c] = v != ((c + y) % 2 == 0)
					i += 1
		x -= 2
	# 规格：纠错 M、花纹 0，算好的十五位
	var form := 0b101010000010010
	for n in 15:
		var v := form >> n & 1 == 1
		if n < 6:
			on[n][8] = v
		elif n < 8:
			on[n + 1][8] = v
		elif n == 8:
			on[8][7] = v
		else:
			on[8][14 - n] = v
		if n < 8:
			on[8][N - 1 - n] = v
		else:
			on[N - 15 + n][8] = v
	return on
