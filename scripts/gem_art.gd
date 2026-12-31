extends RefCounted
## Pictures of gems, 14x14: a round stone in the color of its set, the sign of the set in the middle, and a gold stud
## on the rim pointing where the slot sits in the ring of six.

const Gems := preload("res://scripts/gems.gd")

const SIDE := 14
## 7x7 signs. # = bright, + = softer. "" is the gem without a set.
const SIGNS: Dictionary = {
	"cong": ["...#...", "...#...", "...#...", "...#...", ".#####.", "...+...", "...+..."],
	"phong": [".####..", "#....#.", "..##.#.", ".#..##.", ".#.....", "..####.", "......."],
	"huyet": ["...#...", "..##...", "..###..", ".#####.", ".##+##.", ".#####.", "..###.."],
	"hoan": [".......", ".##.##.", "#..#..#", "#..#..#", "#..#..#", ".##.##.", "......."],
	"son": [".......", "..#....", ".###.#.", ".######", "#######", "###+###", "......."],
	"sat": ["...#...", ".#.#.#.", "..###..", "###+###", "..###..", ".#.#.#.", "...#..."],
	"ho": ["#######", "#++#++#", "#++#++#", "#######", ".#+#+#.", "..###..", "...#..."],
	"the": ["...#...", "..###..", ".##.##.", "##.#.##", "..###..", ".##.##.", "##...##"],
	"": ["..###..", ".#...#.", ".....#.", "...##..", "...#...", ".......", "...#..."],
}
const PLAIN := Color("b9a46a")
const STUD := Color("ffd75e")

static var _cache: Dictionary = {}


static func color(kind: String) -> Color:
	return Color(Gems.SETS[kind].color) if Gems.SETS.has(kind) else PLAIN


## slot 0 draws the sign of the set without a stud.
static func icon(kind: String, slot := 0) -> Texture2D:
	var key := "%s/%d" % [kind, slot]
	if not _cache.has(key):
		_cache[key] = _paint(kind, slot)
	return _cache[key]


static func _paint(kind: String, slot: int) -> Texture2D:
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var base := color(kind)
	var middle := Vector2(SIDE - 1, SIDE - 1) * 0.5
	for y in SIDE:
		for x in SIDE:
			var away := Vector2(x, y).distance_to(middle)
			if away > 7.0:
				continue
			# Dark rim, a band lit from the top left, and a dark bowl for the sign.
			var shade := 0.3 if away > 6.0 else 0.5
			if away > 4.9 and away <= 6.0:
				shade = 1.45 if x + y < 11 else 0.72 if x + y > 15 else 1.05
			image.set_pixel(x, y, _lit(base, shade))
	if slot > 0:
		var angle := (slot - 1) * PI / 3.0
		var at := Vector2i(roundi(6.0 + 5.4 * sin(angle)), roundi(6.0 - 5.4 * cos(angle)))
		for y in range(-1, 3):
			for x in range(-1, 3):
				var spot := at + Vector2i(x, y)
				if Rect2i(0, 0, SIDE, SIDE).has_point(spot):
					var inside := x in [0, 1] and y in [0, 1]
					image.set_pixelv(spot, STUD.lightened(0.6) if x == 0 and y == 0 else STUD if inside else Color("3a2408"))
	var rows: Array = SIGNS[kind]
	for y in rows.size():
		for x in str(rows[y]).length():
			if rows[y][x] != ".":
				image.set_pixel(x + 3, y + 3, _lit(base, 1.85 if rows[y][x] == "#" else 1.35))
	return ImageTexture.create_from_image(image)


static func _lit(base: Color, shade: float) -> Color:
	return Color(base * shade, 1.0) if shade <= 1.0 else base.lerp(Color.WHITE, shade - 1.0)
