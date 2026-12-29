extends RefCounted
## Art for the Stele and the 12 treasures carved on it. The same stele is used on the Stele page in the Map (at
## 2x) and in the stele descent scene (at actual size), so all measurements here are in stele pixels.

const Relics := preload("res://scripts/relics.gd")

const SIDE := 16
const STONE := Vector2i(118, 116)
## Engraving cell of each treasure, a 1-pixel border around a 16x16 picture.
const CELL := 18
## Which rank sits in which row, from the top of the stele down.
const LAYOUT: Array[Array] = [[1], [2, 3], [4, 5, 6], [7, 8, 9], [10, 11, 12]]
## The faint shadow flickers through this many beats and repeats, this many beats per second.
const BEATS := 8
const BEAT_SPEED := 4.0
## An item becomes clear over this many steps.
const STEPS := 12
const RUNE := Color("9fe4dc")

const ART: Dictionary = {
	"vodanh": {
		"pal": {"x": "9fb0c2"},
		"rows": [
			".......xx.......", "......xxxx......", "......xxxx......", "......xxxx......",
			"......xxxx......", "......xxxx......", "......xxxx......", "......xxxx......",
			"......xxxx......", "......xxxx......", "...xxxxxxxxxx...", "....xxxxxxxx....",
			".......xx.......", ".......xx.......", "......xxxx......", ".......xx.......",
		],
	},
	"thonthien": {
		"pal": {"x": "9fb0c2"},
		"rows": [
			"................", ".......xx.......", "......xxxx......", "....xxxxxxxx....",
			".xx.xxxxxxxx.xx.", ".x..xxxxxxxx..x.", ".xxxxxxxxxxxxxx.", "..xxxxxxxxxxxx..",
			"..xxxxxxxxxxxx..", "..xxxxxxxxxxxx..", "...xxxxxxxxxx...", "....xxxxxxxx....",
			"....xx.xx.xx....", "....xx....xx....", "...xx......xx...", "................",
		],
	},
	"luanhoi": {
		"pal": {"x": "9fb0c2"},
		"rows": [
			"................", ".....xxxxxx.....", "...xx..xx..xx...", "..x....xx....x..",
			"..xx...xx...xx..", ".x..x.xxxx.x..x.", ".x...xx..xx...x.", ".xxxxx.xx.xxxxx.",
			".xxxxx.xx.xxxxx.", ".x...xx..xx...x.", ".x..x.xxxx.x..x.", "..xx...xx...xx..",
			"..x....xx....x..", "...xx..xx..xx...", ".....xxxxxx.....", "................",
		],
	},
	"nghichlan": {
		"pal": {"r": "ff8a4a", "R": "a83a30", "o": "e0523a", "w": "ffe8d0", "y": "ffb870", "g": "ffd75e", "G": "a8742a"},
		"rows": [
			"................", "......rrrr......", "....rrooooRR....", "...roowwooooR...",
			"..roowwwooooyR..", "..rowwwoooyyoR..", "..rowwoooyyooR..", "..roooooyyoooR..",
			"...roooyyoooR...", "....roooooRR....", ".....rrRRRR.....", ".......gG.......",
			".......gG.......", ".......gG.......", "......gGGG......", "................",
		],
	},
	"thanhmoc": {
		"pal": {"g": "a8f07a", "G": "4f9c4a", "n": "5a3a22", "m": "b8763a", "M": "7a4a24", "l": "e8b070", "y": "d6ff8a"},
		"rows": [
			"................", ".........gg.....", "........gGg.....", ".......gGg......",
			"..nnn..gg.nnn...", ".nmmmnn.nnmmmn..", ".nmlmmmnmmmmMn..", ".nmlmmymymmMMn..",
			".nmmmyyyyymMMn..", "..nmmmyyymmMn...", "...nmmmymmMn....", "....nmmmMMn.....",
			".....nmmMn......", "......nMn.......", ".......n........", "................",
		],
	},
	"bachhoa": {
		"pal": {"p": "ff9ac0", "P": "c8558a", "w": "fff0f4", "y": "ffd75e", "n": "8a6a4a", "g": "ffd75e"},
		"rows": [
			"................", ".......gg.......", ".....pppppp.....", "...ppPppppPpp...",
			"..ppPppwwppPpp..", ".ppPppwyywppPpp.", ".pPpppwyywpppPp.", "pppppppwwppppppp",
			"Pp.Ppp.Pp.Ppp.Pp", ".......nn.......", ".......nn.......", ".......nn.......",
			".......nn.......", ".......nn.n.....", "........nn......", "................",
		],
	},
	"quykhu": {
		"pal": {"t": "5fb08a", "T": "2c6a58", "r": "ff7a5a", "w": "f0f4e8"},
		"rows": [
			"................", "................", ".....tttttt.....", "...ttTTttTTtt...",
			"..tTTttttttTTt..", "..tTtttrrtttTt..", ".tTTttrrrrttTTt.", ".ttTtttrrtttTtt.",
			".ttTtttwwtttTtt.", ".tTTttwwwwttTTt.", "..tTtttwwtttTt..", "..tTTttttttTTt..",
			"...ttTTttTTtt...", ".....tttttt.....", "................", "................",
		],
	},
	"caunguyet": {
		"pal": {"n": "8a6a4a", "g": "5fb8d9", "y": "bff4ff", "w": "ffffff", "c": "ff9ac0"},
		"rows": [
			"................", "...nnnnnn.......", "..nn....nn......", "..n......n......",
			"..n......n......", "..n.....ggg.....", "..n....gyyyg....", "..n...gyywyyg...",
			"..n...gywwwyg...", "..n...gyywyyg...", "..n....gyyyg....", "..n.....ggg.....",
			"..n......c......", ".nnn....c.c.....", "................", "................",
		],
	},
	"thinhtrieu": {
		"pal": {"w": "fff0e4", "p": "ffb8a8", "P": "d47a86", "c": "7a3a5a", "C": "4a2040"},
		"rows": [
			"................", "...........ww...", "..........wpw...", "........wwppw...",
			"......wwpppPw...", ".....wppPPpPw...", "....wppPwwpPw...", "...wppPwccwPw...",
			"...wpPwccccPw...", "..wppPwcCCcPw...", "..wppPwcCCPw....", "..wpppPwcPw.....",
			"...wpppPPw......", "....wwpPw.......", "......ww........", "................",
		],
	},
	"tramsa": {
		"pal": {"b": "c89a52", "B": "7a5628", "l": "f4dc9a", "v": "5fb89a", "y": "ffe6a0"},
		"rows": [
			"................", "......bbbb......", "......b..B......", ".....bbbbbB.....",
			"....blbbbbBB....", "....blbbbbBB....", "....blbvbbBB....", "...bblbvvbBBB...",
			"...blbbbvbbBB...", "...blbbbbbbBB...", "...vvvvvvvvvv...", "..blbbbbbbbBBB..",
			"..bbbbbbbbbbBB..", "..BBBBBBBBBBBB..", ".......yy.......", "................",
		],
	},
	"hatvi": {
		"pal": {"r": "f07a5a", "R": "a83a30", "y": "ffd75e", "Y": "a8742a", "p": "d6ff8a"},
		"rows": [
			"......rrrr......", "....rrrRRrrr....", "...rrR....Rrr...", "..rrR......rrr..",
			"..rr........Rr..", ".rrr........rrR.", ".yy.........rrR.", "pp.........rrR..",
			"p.........yyR...", ".........yyY....", "........yyY.....", ".......yyY......",
			"......yyY.......", ".....yyY........", "....yyY.........", "....yY..........",
		],
	},
	"salau": {
		"pal": {"g": "ffd75e", "G": "a8742a", "w": "d8f0ff", "W": "8fb8d0", "s": "f0c070", "S": "c08a40"},
		"rows": [
			"................", "..gggggggggggg..", "..GGGGGGGGGGGG..", "...GwwwwwwwwG...",
			"...GwssssssWG...", "...GwssssssWG...", "...G.wssssW.G...", "...G..wssW..G...",
			"...G..wssW..G...", "...G.w..s.W.G...", "...Gw..s...WG...", "...GwssssssWG...",
			"...GSSSSSSSSG...", "..gggggggggggg..", "..GGGGGGGGGGGG..", "................",
		],
	},
}

static var _cache: Dictionary = {}


## Top-left corner of the cell of rank index + 1 on the stele face.
static func cell_at(index: int) -> Vector2:
	for row in LAYOUT.size():
		var column := LAYOUT[row].find(index + 1)
		if column >= 0:
			return Vector2(50 + roundi((column - (LAYOUT[row].size() - 1) / 2.0) * 29.0), 7 + row * 20)
	return Vector2.ZERO


## A treasure's picture at the level the player currently knows. The faint shadow changes with time (seconds),
## the other two levels stay still.
static func picture(index: int, level: int, time := 0.0) -> Texture2D:
	var beat := int(time * BEAT_SPEED) % BEATS if level == Relics.Level.VEILED else 0
	var key := "%d/%d/%d" % [index, level, beat]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_image(index, level, beat))
	return _cache[key]


## An item becoming clear from level from up to level to. ratio: 0 is still fully the old level, 1 is fully clear.
static func blend(index: int, from: int, to: int, ratio: float, time := 0.0) -> Texture2D:
	var step := int(ratio * STEPS)
	if step >= STEPS or from == to:
		return picture(index, to, time)
	if step <= 0:
		return picture(index, from, time)
	var key := "%d/%d>%d/%d" % [index, from, to, step]
	if not _cache.has(key):
		var old := _image(index, from, 0)
		var image := _image(index, to, 0)
		for y in SIDE:
			for x in SIDE:
				if _noise(x, y, 7) > float(step) / STEPS:
					image.set_pixel(x, y, old.get_pixel(x, y))
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


## Draws the whole stele, top-left corner at at, scaled zoom times.
## levels: how well each treasure is known. lit: number of engraving rows already lit, counted from the bottom,
## used for the descent scene.
## fresh, ratio: which indices just changed and from what level, and how far they have become clear.
static func draw(canvas: CanvasItem, at: Vector2, zoom: float, levels: Array[int], time: float, alpha := 1.0, lit := 5.0, fresh := {}, ratio := 1.0) -> void:
	canvas.draw_texture_rect(_stone(), Rect2(at, Vector2(STONE) * zoom), false, Color(1, 1, 1, alpha))
	for index in Relics.RELICS.size():
		var row := LAYOUT.find_custom(func(ranks: Array) -> bool: return index + 1 in ranks)
		var show := clampf(lit - (LAYOUT.size() - 1 - row), 0.0, 1.0) * alpha
		if show <= 0.0:
			continue
		var level := levels[index]
		var spot := Rect2(at + cell_at(index) * zoom, Vector2(CELL, CELL) * zoom)
		var edge := Color("28323a")
		if level == Relics.Level.FOUND:
			edge = Color("8a6d3a")
		elif level == Relics.Level.CLUE:
			edge = Color("3f7f86")
		canvas.draw_rect(spot, Color(edge, show))
		canvas.draw_rect(spot.grow(-zoom), Color(Color("1f1a14") if level == Relics.Level.FOUND else Color("171e25"), show))
		var image := blend(index, fresh.get(index, level), level, ratio if fresh.has(index) else 1.0, time)
		canvas.draw_texture_rect(image, spot.grow(-zoom), false, Color(1, 1, 1, show))
		if Relics.is_sealed(index):
			# Seal chains crossing the cell.
			for i in SIDE:
				var tone := Color(Color("c86a5a") if i % 3 == 0 else Color("8a3a3a"), show)
				canvas.draw_rect(Rect2(spot.position + Vector2(1 + i, 1 + i) * zoom, Vector2(zoom, zoom)), tone)
				canvas.draw_rect(Rect2(spot.position + Vector2(SIDE - i, 1 + i) * zoom, Vector2(zoom, zoom)), tone)


## Worn-away engraving: a streak of stone in place of the text.
static func draw_worn(canvas: CanvasItem, spot: Rect2) -> void:
	const TONES: Array[Color] = [Color("6f8488"), Color("4c5d63"), Color("5f7378"), Color("3f4d53")]
	var x := 0.0
	while x < spot.size.x:
		var wide := minf(2.0, spot.size.x - x)
		var tone := TONES[int(_noise(int(spot.position.x + x), int(spot.position.y), 5) * TONES.size())]
		canvas.draw_rect(Rect2(spot.position + Vector2(x, 0), Vector2(wide, spot.size.y)), Color(tone, 0.6))
		x += wide


static func _image(index: int, level: int, beat: int) -> Image:
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var color := _pixel(index, level, x, y, beat)
			if color.a > 0.0:
				image.set_pixel(x, y, color)
	return image


static func _pixel(index: int, level: int, x: int, y: int, beat: int) -> Color:
	var art: Dictionary = ART[Relics.RELICS[index].id]
	var symbol: String = art.rows[y][x]
	if level == Relics.Level.FOUND:
		return Color(art.pal[symbol]) if symbol != "." else Color.TRANSPARENT
	if level == Relics.Level.CLUE:
		# Strokes are clear, with a hint of jade green and a few chips left.
		if symbol == "." or _noise(x, y, index) < 0.14:
			return Color.TRANSPARENT
		var light := Color(art.pal[symbol]).get_luminance()
		return Color("a8e8de") if light > 0.68 else Color("5fa8a8") if light > 0.38 else Color("356a72")
	# Faint shadow: merge 2x2 pixels into one block, edges fading and flickering.
	@warning_ignore("integer_division")
	var block := Vector2i(x / 2, y / 2)
	var full := 0
	for i in 4:
		@warning_ignore("integer_division")
		full += int(art.rows[block.y * 2 + i / 2][block.x * 2 + i % 2] != ".")
	@warning_ignore("integer_division")
	var turn := (beat + block.x * 3 + block.y * 5) % BEATS / 4
	var pulse := _noise(block.x, block.y, index * 10 + turn)
	if full * 0.25 < 0.3 + pulse * 0.45:
		return Color.TRANSPARENT
	if Relics.is_sealed(index):
		return Color("4a4250") if pulse > 0.5 else Color("3b3540")
	return Color("52696f") if pulse > 0.5 else Color("3f555b")


## The blank stele body: domed top, blue-grey stone, cracks and a plinth.
static func _stone() -> Texture2D:
	if _cache.has("stone"):
		return _cache.stone
	var image := Image.create_empty(STONE.x, STONE.y, false, Image.FORMAT_RGBA8)
	for y in range(1, 108):
		var arc := 48.0 * (1.0 - sqrt(1.0 - pow((34.0 - y) / 34.0, 2.0))) * 0.62 if y < 34 else 0.0
		var left := roundi(10.0 + arc)
		var right := roundi(108.0 - arc)
		for x in range(left, right):
			@warning_ignore("integer_division")
			var grain := _noise(x / 2, y / 2, 3)
			var color := Color("46555b") if grain > 0.93 else Color("2c373e") if grain < 0.08 else Color("364249")
			if x - left < 2 or y < 3:
				color = Color("5c6c72")
			elif right - x < 3:
				color = Color("232c33")
			image.set_pixel(x, y, color)
	for crack: Vector2i in [Vector2i(92, 14), Vector2i(91, 15), Vector2i(91, 16), Vector2i(90, 17), Vector2i(91, 18), Vector2i(92, 19), Vector2i(92, 20), Vector2i(93, 21), Vector2i(16, 62), Vector2i(17, 63), Vector2i(17, 64), Vector2i(16, 65), Vector2i(15, 66), Vector2i(15, 67)]:
		image.set_pixelv(crack, Color("1e272d"))
	image.fill_rect(Rect2i(3, 108, 112, 2), Color("4c5a60"))
	image.fill_rect(Rect2i(3, 110, 112, 5), Color("303b42"))
	image.fill_rect(Rect2i(3, 115, 112, 1), Color("1e272d"))
	for x in range(8, 112, 8):
		image.fill_rect(Rect2i(x, 112, 4, 1), Color("43525a"))
	_cache.stone = ImageTexture.create_from_image(image)
	return _cache.stone


## A fixed random number for a pixel, from 0 to 1.
static func _noise(x: int, y: int, salt: int) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7 + salt * 74.7) * 43758.5453, 1.0)
