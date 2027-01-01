extends RefCounted
## Rules of the boss items. Every boss of the main road always drops the same one, which carries that boss's own
## trick. There is only one of each: whoever wears it, nobody else has it. Repeats raise its rarity.
## What the player owns is in state.gd, how the items act in battle is in battle_sim.gd ("Boss items"), the pictures
## are in trophy_art.gd. An item is named after its boss (Data.ENEMIES).

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")

const SLOTS: Array[String] = ["weapon", "armor", "charm"]
const SLOT_NAMES: Dictionary = {"weapon": "UI_SLOT_WEAPON", "armor": "UI_SLOT_ARMOR", "charm": "UI_SLOT_CHARM"}
const TOP_RARITY := 4
## Copies found in all for each rarity, and the chapter the player must have reached for it.
const NEED: Array[int] = [1, 3, 8, 18, 40]
const OPENS: Array[int] = [1, 1, 2, 4, 6]
## % of boxes that count as LUCKY_COPIES copies. Never the first one of an item.
const LUCKY := 10.0
const LUCKY_COPIES := 3

## Attack and health come from the levels of the three slots, shared by the whole team, not from the items: so no item
## goes stale, and swapping items or heroes costs nothing. In % per level: {stat: gain}.
const RANK_GAIN: Dictionary = {
	"weapon": {"atk_pct": 2.7}, "armor": {"hp_pct": 1.7}, "charm": {"atk_pct": 0.7, "hp_pct": 0.4},
}
## Spirit Sand in a Treasure Box, times the chapter, and the price of a level: the first one, and how much each next adds.
const BOX_DUST := 12
const RANK_PRICE := 6
const RANK_STEP := 2

## Copies given for every scene already cleared when a save from before the boss items is loaded.
const OLD_SAVE_COPIES := 4

## Fixed parts of the effects, also filled into their texts. Times in seconds, the rest in % unless said otherwise.
const RULES: Dictionary = {
	# A new slime comes this long after the last one broke; how far in front of the team it stands.
	"slime_heal": 5.0, "slime_again": 20.0, "slime_gap": 30.0,
	"claw_below": 50.0,
	"cocoon_below": 35.0, "cocoon_shield": 15.0, "cocoon_time": 5.0,
	# The boar sets off when the first enemy is this close to the left edge.
	"boar_at": 540.0, "boar_push": 36.0,
	"ghost_time": 8.0, "ghost_most": 3.0, "ghost_boss": 10.0,
	"flag_hp": 25.0,
	"ward_hit": 10.0,
	"curse_every": 10.0, "curse_time": 5.0, "lament": 4.0,
	"venom_most": 10.0,
	"plate_haste": 25.0, "plate_time": 6.0, "plate_again": 15.0,
	"flowers": 3.0,
	"dive_every": 5.0,
	"egg_hit": 10.0,
	"bone_below": 40.0,
	"swell_at": 60.0, "swell_time": 5.0,
	"pinch_time": 4.0,
	"bolt_hits": 30.0,
	"lamp_every": 12.0, "lamp_dark": 4.0,
	"debt_time": 8.0,
	"spore_time": 5.0,
	"season": 7.0, "bloom": 0.3,
	"arrow_every": 10.0, "arrow_chain": 5.0,
	"totem": 5.0,
	"fox_tails": 2.0,
	"heat_time": 10.0, "heat_most": 4.0,
	"omen_every": 20.0, "omen_boss": 20.0, "omen_skill": 1.0,
	"lair_step": 5.0,
}

## At the highest rarity every item awakens: it gains one strong power more, told in the color of that rarity below its
## usual text ("peak" in ITEMS). Until then nothing in the game may hint that there is one: an item that looks poor can
## turn out to be the best, and the first one to awaken should make the player want to see them all. Times in seconds,
## the rest in %. A boss loses only BOSS_SHARE of a share of full health.
const AWAKE: Dictionary = {
	"boss_share": 20.0,
	"slime_half": 80.0, "slime_twice": 2.0, "slime_acid": 6.0,
	"claw": 100.0,
	"drink_times": 2.0, "cocoon_gift": 40.0, "cocoon_again": 8.0,
	"skin": 100.0, "molts": 2.0,
	"boar_every": 6.0, "boar_share": 35.0,
	"ghost_hit": 600.0, "ghost_range": 90.0,
	"flag_times": 3.0,
	"ward_every": 3.0, "ward_burn": 5.0,
	"grief_every": 0.5, "curse_least": 2.5, "grief_times": 3.0,
	"shade_times": 4.0, "reap": 0.5,
	"venom_each": 2.0, "venom_most": 30.0, "near": 170.0,
	"plate_times": 2.0, "plate_again": 5.0, "scales": 10.0,
	"flower_times": 3.0, "flower_again": 8.0,
	"dive_every": 2.0, "gust": 100.0, "gust_range": 120.0,
	"egg_wait": 8.0, "egg_cap": 25.0,
	"bone_times": 1.5, "deathless": 3.0,
	"swell_at": 25.0, "spines": 8.0,
	"pinch_times": 7.0, "snap": 4.0, "snap_every": 4.0,
	"fork_times": 2.0,
	"lamp_dark": 8.0, "dark_crit": 50.0, "flash": 1.2,
	"grove": 2.5,
	"spore_times": 2.0,
	"bloom": 1.5, "season_times": 1.5,
	"rain_times": 4.0,
	"totem_times": 3.0,
	"tail_hp": 50.0, "tail_again": 20.0,
	"heat_most": 10.0,
	"bark_times": 2.0,
	"sky_every": 10.0,
	"qilin_times": 4.0, "qilin": 12.0, "qilin_push": 36.0,
	"crust": 6.0, "crust_wear": 120.0, "stones": 8.0, "stones_every": 2.0,
	"dragon_every": 15.0, "dragon": 10.0,
}

## v: the strength of the effect at each rarity. All were measured in real fights: at the highest rarity one item makes
## the whole team 2 to 5% stronger. suits: how much, by hero in the order of Data.HEROES; only used to choose for
## the player. wake: how much more the power of the awakened item gives, whoever wears it; measured the same way.
const ITEMS: Dictionary = {
	"nhayvuong": {"slot": "charm", "name": "TROPHY_NHAYVUONG_NAME", "text": "TROPHY_NHAYVUONG_TEXT", "peak": "TROPHY_NHAYVUONG_PEAK", "short": "TROPHY_NHAYVUONG_SHORT",
		"v": [7.0, 10.0, 14.0, 17.0, 20.0], "suits": [4.0, 2.8, 3.0, 3.1, 5.1, 3.3], "wake": 12.0},
	"langvuong": {"slot": "weapon", "name": "TROPHY_LANGVUONG_NAME", "text": "TROPHY_LANGVUONG_TEXT", "peak": "TROPHY_LANGVUONG_PEAK", "short": "TROPHY_LANGVUONG_SHORT",
		"v": [13.0, 20.0, 27.0, 33.0, 40.0], "suits": [3.7, 4.2, 5.3, 3.0, 3.0, 4.0], "wake": 10.0},
	"docvuong": {"slot": "armor", "name": "TROPHY_DOCVUONG_NAME", "text": "TROPHY_DOCVUONG_TEXT", "peak": "TROPHY_DOCVUONG_PEAK", "short": "TROPHY_DOCVUONG_SHORT",
		"v": [0.8, 1.2, 1.6, 2.0, 2.5], "suits": [5.0, 4.0, 2.5, 3.5, 4.0, 6.0], "wake": 13.0},
	"xavuong": {"slot": "armor", "name": "TROPHY_XAVUONG_NAME", "text": "TROPHY_XAVUONG_TEXT", "peak": "TROPHY_XAVUONG_PEAK", "short": "TROPHY_XAVUONG_SHORT",
		"v": [12.0, 16.0, 20.0, 25.0, 30.0], "suits": [5.1, 3.3, 4.5, 4.7, 4.3, 5.1], "wake": 6.0},
	"truvuong": {"slot": "weapon", "name": "TROPHY_TRUVUONG_NAME", "text": "TROPHY_TRUVUONG_TEXT", "peak": "TROPHY_TRUVUONG_PEAK", "short": "TROPHY_TRUVUONG_SHORT",
		"v": [3.5, 5.0, 6.5, 8.0, 10.0], "suits": [2.3, 3.4, 2.5, 3.1, 4.0, 3.8], "wake": 8.0},
	"sonquan": {"slot": "charm", "name": "TROPHY_SONQUAN_NAME", "text": "TROPHY_SONQUAN_TEXT", "peak": "TROPHY_SONQUAN_PEAK", "short": "TROPHY_SONQUAN_SHORT",
		"v": [9.0, 13.0, 17.0, 22.0, 26.0], "suits": [1.6, 5.7, 4.2, 5.1, 4.3, 5.7], "wake": 9.0},
	"thituong": {"slot": "weapon", "name": "TROPHY_THITUONG_NAME", "text": "TROPHY_THITUONG_TEXT", "peak": "TROPHY_THITUONG_PEAK", "short": "TROPHY_THITUONG_SHORT",
		"v": [4.5, 6.5, 8.5, 10.5, 12.5], "suits": [4.0, 4.6, 3.0, 5.1, 3.3, 4.7], "wake": 11.0},
	"truonglao": {"slot": "charm", "name": "TROPHY_TRUONGLAO_NAME", "text": "TROPHY_TRUONGLAO_TEXT", "peak": "TROPHY_TRUONGLAO_PEAK", "short": "TROPHY_TRUONGLAO_SHORT",
		"v": [3.0, 4.0, 5.5, 7.0, 8.0], "suits": [7.3, 3.2, 4.0, 4.2, 2.0, 3.8], "wake": 13.0},
	"oannuong": {"slot": "weapon", "name": "TROPHY_OANNUONG_NAME", "text": "TROPHY_OANNUONG_TEXT", "peak": "TROPHY_OANNUONG_PEAK", "short": "TROPHY_OANNUONG_SHORT",
		"v": [25.0, 36.0, 48.0, 59.0, 70.0], "suits": [3.7, 8.0, 1.5, 2.8, 6.0, 4.5], "wake": 6.0},
	"quyvuong": {"slot": "armor", "name": "TROPHY_QUYVUONG_NAME", "text": "TROPHY_QUYVUONG_TEXT", "peak": "TROPHY_QUYVUONG_PEAK", "short": "TROPHY_QUYVUONG_SHORT",
		"v": [22.0, 31.0, 41.0, 50.0, 60.0], "suits": [2.5, 3.3, 2.5, 1.8, 4.9, 2.9], "wake": 9.0},
	"hatvuong": {"slot": "weapon", "name": "TROPHY_HATVUONG_NAME", "text": "TROPHY_HATVUONG_TEXT", "peak": "TROPHY_HATVUONG_PEAK", "short": "TROPHY_HATVUONG_SHORT",
		"v": [2.0, 3.0, 4.0, 5.0, 6.0], "suits": [2.5, 3.7, 2.6, 2.6, 2.7, 4.2], "wake": 9.0},
	"giapvuong": {"slot": "armor", "name": "TROPHY_GIAPVUONG_NAME", "text": "TROPHY_GIAPVUONG_TEXT", "peak": "TROPHY_GIAPVUONG_PEAK", "short": "TROPHY_GIAPVUONG_SHORT",
		"v": [6.0, 9.0, 12.0, 15.0, 18.0], "suits": [3.6, 3.0, 2.1, 2.8, 4.5, 4.6], "wake": 5.0},
	"thulao": {"slot": "charm", "name": "TROPHY_THULAO_NAME", "text": "TROPHY_THULAO_TEXT", "peak": "TROPHY_THULAO_PEAK", "short": "TROPHY_THULAO_SHORT",
		"v": [2.5, 3.5, 5.0, 6.0, 7.0], "suits": [4.0, 3.1, 3.5, 3.9, 3.1, 3.3], "wake": 12.0},
	"ungvuong": {"slot": "weapon", "name": "TROPHY_UNGVUONG_NAME", "text": "TROPHY_UNGVUONG_TEXT", "peak": "TROPHY_UNGVUONG_PEAK", "short": "TROPHY_UNGVUONG_SHORT",
		"v": [50.0, 75.0, 95.0, 120.0, 140.0], "suits": [2.4, 4.2, 2.5, 2.3, 2.5, 4.3], "wake": 10.0},
	"trungmau": {"slot": "charm", "name": "TROPHY_TRUNGMAU_NAME", "text": "TROPHY_TRUNGMAU_TEXT", "peak": "TROPHY_TRUNGMAU_PEAK", "short": "TROPHY_TRUNGMAU_SHORT",
		"v": [40.0, 34.0, 29.0, 24.0, 20.0], "suits": [3.6, 2.8, 3.1, 2.6, 2.1, 2.6], "wake": 7.0},
	"longvuong": {"slot": "armor", "name": "TROPHY_LONGVUONG_NAME", "text": "TROPHY_LONGVUONG_TEXT", "peak": "TROPHY_LONGVUONG_PEAK", "short": "TROPHY_LONGVUONG_SHORT",
		"v": [18.0, 26.0, 34.0, 42.0, 50.0], "suits": [6.3, 3.7, 1.7, 4.4, 3.3, 5.3], "wake": 22.0},
	"donvuong": {"slot": "armor", "name": "TROPHY_DONVUONG_NAME", "text": "TROPHY_DONVUONG_TEXT", "peak": "TROPHY_DONVUONG_PEAK", "short": "TROPHY_DONVUONG_SHORT",
		"v": [3.0, 4.0, 5.5, 6.5, 8.0], "suits": [7.0, 3.3, 3.9, 3.8, 3.1, 4.2], "wake": 6.0},
	"giaivuong": {"slot": "weapon", "name": "TROPHY_GIAIVUONG_NAME", "text": "TROPHY_GIAIVUONG_TEXT", "peak": "TROPHY_GIAIVUONG_PEAK", "short": "TROPHY_GIAIVUONG_SHORT",
		"v": [1.5, 2.5, 3.0, 4.0, 4.5], "suits": [3.0, 3.0, 2.4, 3.7, 2.5, 2.9], "wake": 15.0},
	"suahau": {"slot": "charm", "name": "TROPHY_SUAHAU_NAME", "text": "TROPHY_SUAHAU_TEXT", "peak": "TROPHY_SUAHAU_PEAK", "short": "TROPHY_SUAHAU_SHORT",
		"v": [3.5, 5.0, 7.0, 8.5, 10.0], "suits": [3.0, 4.5, 2.8, 3.8, 4.2, 3.6], "wake": 12.0},
	"muclao": {"slot": "weapon", "name": "TROPHY_MUCLAO_NAME", "text": "TROPHY_MUCLAO_TEXT", "peak": "TROPHY_MUCLAO_PEAK", "short": "TROPHY_MUCLAO_SHORT",
		"v": [20.0, 30.0, 40.0, 50.0, 60.0], "suits": [2.1, 2.5, 6.0, 3.4, 3.0, 4.0], "wake": 6.0},
	"cauvuong": {"slot": "charm", "name": "TROPHY_CAUVUONG_NAME", "text": "TROPHY_CAUVUONG_TEXT", "peak": "TROPHY_CAUVUONG_PEAK", "short": "TROPHY_CAUVUONG_SHORT",
		"v": [13.0, 19.0, 24.0, 30.0, 36.0], "suits": [2.5, 2.6, 2.4, 2.6, 3.4, 3.4], "wake": 11.0},
	"huyenquy": {"slot": "armor", "name": "TROPHY_HUYENQUY_NAME", "text": "TROPHY_HUYENQUY_TEXT", "peak": "TROPHY_HUYENQUY_PEAK", "short": "TROPHY_HUYENQUY_SHORT",
		"v": [15.0, 22.0, 28.0, 35.0, 42.0], "suits": [1.8, 2.6, 5.5, 4.2, 3.0, 4.8], "wake": 7.0},
	"mocvuong": {"slot": "charm", "name": "TROPHY_MOCVUONG_NAME", "text": "TROPHY_MOCVUONG_TEXT", "peak": "TROPHY_MOCVUONG_PEAK", "short": "TROPHY_MOCVUONG_SHORT",
		"v": [0.2, 0.3, 0.4, 0.5, 0.6], "suits": [4.9, 2.7, 2.8, 2.4, 2.9, 1.7], "wake": 24.0},
	"covuong": {"slot": "armor", "name": "TROPHY_COVUONG_NAME", "text": "TROPHY_COVUONG_TEXT", "peak": "TROPHY_COVUONG_PEAK", "short": "TROPHY_COVUONG_SHORT",
		"v": [7.0, 10.0, 14.0, 17.0, 20.0], "suits": [4.1, 2.6, 2.6, 2.5, 3.4, 2.2], "wake": 11.0},
	"hoahau": {"slot": "charm", "name": "TROPHY_HOAHAU_NAME", "text": "TROPHY_HOAHAU_TEXT", "peak": "TROPHY_HOAHAU_PEAK", "short": "TROPHY_HOAHAU_SHORT",
		"v": [6.0, 8.0, 11.0, 13.0, 16.0], "suits": [2.9, 2.0, 1.7, 3.0, 3.7, 2.4], "wake": 8.0},
	"tienvuong": {"slot": "weapon", "name": "TROPHY_TIENVUONG_NAME", "text": "TROPHY_TIENVUONG_TEXT", "peak": "TROPHY_TIENVUONG_PEAK", "short": "TROPHY_TIENVUONG_SHORT",
		"v": [8.0, 12.0, 16.0, 19.0, 23.0], "suits": [3.4, 4.2, 2.0, 3.5, 3.1, 4.6], "wake": 12.0},
	"daivu": {"slot": "weapon", "name": "TROPHY_DAIVU_NAME", "text": "TROPHY_DAIVU_TEXT", "peak": "TROPHY_DAIVU_PEAK", "short": "TROPHY_DAIVU_SHORT",
		"v": [4.0, 6.0, 7.5, 9.0, 11.0], "suits": [2.9, 2.8, 2.2, 3.4, 3.5, 4.0], "wake": 8.0},
	"kienmoc": {"slot": "armor", "name": "TROPHY_KIENMOC_NAME", "text": "TROPHY_KIENMOC_TEXT", "peak": "TROPHY_KIENMOC_PEAK", "short": "TROPHY_KIENMOC_SHORT",
		"v": [0.7, 1.0, 1.4, 1.7, 2.0], "suits": [7.5, 2.0, 1.1, 2.4, 2.0, 4.0], "wake": 10.0},
	"viemho": {"slot": "charm", "name": "TROPHY_VIEMHO_NAME", "text": "TROPHY_VIEMHO_TEXT", "peak": "TROPHY_VIEMHO_PEAK", "short": "TROPHY_VIEMHO_SHORT",
		"v": [5.0, 7.0, 10.0, 12.0, 14.0], "suits": [3.7, 3.1, 3.4, 2.5, 3.6, 3.0], "wake": 8.0},
	"luyenkhi": {"slot": "weapon", "name": "TROPHY_LUYENKHI_NAME", "text": "TROPHY_LUYENKHI_TEXT", "peak": "TROPHY_LUYENKHI_PEAK", "short": "TROPHY_LUYENKHI_SHORT",
		"v": [4.0, 6.0, 8.0, 10.0, 12.0], "suits": [2.4, 4.1, 3.8, 2.6, 2.5, 4.9], "wake": 8.0},
	"tatphuong": {"slot": "charm", "name": "TROPHY_TATPHUONG_NAME", "text": "TROPHY_TATPHUONG_TEXT", "peak": "TROPHY_TATPHUONG_PEAK", "short": "TROPHY_TATPHUONG_SHORT",
		"v": [4.5, 6.5, 9.0, 11.0, 13.0], "suits": [2.2, 1.7, 1.3, 1.0, 2.1, 1.2], "wake": 14.0},
	"hoakylan": {"slot": "armor", "name": "TROPHY_HOAKYLAN_NAME", "text": "TROPHY_HOAKYLAN_TEXT", "peak": "TROPHY_HOAKYLAN_PEAK", "short": "TROPHY_HOAKYLAN_SHORT",
		"v": [1.2, 1.8, 2.4, 3.0, 3.5], "suits": [4.9, 3.2, 3.1, 4.0, 4.1, 3.5], "wake": 8.0},
	"nhamtam": {"slot": "armor", "name": "TROPHY_NHAMTAM_NAME", "text": "TROPHY_NHAMTAM_TEXT", "peak": "TROPHY_NHAMTAM_PEAK", "short": "TROPHY_NHAMTAM_SHORT",
		"v": [66.0, 56.0, 47.0, 40.0, 33.0], "suits": [1.3, 1.7, 4.9, 3.8, 1.6, 0.9], "wake": 24.0},
	"hoalong": {"slot": "weapon", "name": "TROPHY_HOALONG_NAME", "text": "TROPHY_HOALONG_TEXT", "peak": "TROPHY_HOALONG_PEAK", "short": "TROPHY_HOALONG_SHORT",
		"v": [1.2, 1.8, 2.4, 3.0, 3.5], "suits": [2.3, 3.2, 2.4, 2.5, 2.8, 3.2], "wake": 11.0},
}


## Every item, in the order their bosses are met.
static func all() -> Array:
	return ITEMS.keys()


static func slot_of(id: String) -> String:
	return ITEMS[id].slot


static func value(id: String, rarity: int) -> float:
	return ITEMS[id].v[clampi(rarity, 0, TOP_RARITY)]


## With its unit, for lists: "27%". The sandworm egg is the only one counted in seconds.
static func amount(id: String, rarity: int) -> String:
	return number(value(id, rarity)) + ("s" if id == "trungmau" else "%")


static func title(id: String) -> String:
	return Loc.t(ITEMS[id].name)


## What it does at this rarity, in words.
static func text(id: String, rarity: int) -> String:
	return _fill(ITEMS[id].text, id, rarity)


## The same in two or three words, for the hero card.
static func short(id: String, rarity: int) -> String:
	return _fill(ITEMS[id].short, id, rarity)


## The power an item has only at the highest rarity. Show it only to who has the item at that rarity.
static func awakening(id: String) -> String:
	var words := {"v": number(value(id, TOP_RARITY))}
	for rule: String in AWAKE:
		words[rule] = number(AWAKE[rule])
	return Loc.t(ITEMS[id].peak).format(words)


static func _fill(text_id: String, id: String, rarity: int) -> String:
	var words := {"v": number(value(id, rarity))}
	for rule: String in RULES:
		words[rule] = number(RULES[rule])
	return Loc.t(text_id).format(words)


## 2.5, 40, 0.25: no needless decimals.
static func number(amount: float) -> String:
	return String.num(amount, 2).trim_suffix(".0")


static func rarity_name(rarity: int) -> String:
	return Loc.t(Data.RARITY_NAMES[clampi(rarity, 0, TOP_RARITY)])


static func rarity_color(rarity: int) -> Color:
	return Data.RARITY_COLORS[clampi(rarity, 0, TOP_RARITY)]


## The rarity this many copies make for a player who has reached this chapter, -1 without a copy.
static func rarity(copies: int, chapter: int) -> int:
	var result := -1
	for i in NEED.size():
		if copies >= NEED[i] and chapter >= OPENS[i]:
			result = i
	return result


## The most copies that count for now: enough for the first rarity still closed, which then opens at once.
static func room(chapter: int) -> int:
	for i in OPENS.size():
		if OPENS[i] > chapter:
			return NEED[i]
	return NEED[TOP_RARITY]


## The scenes whose boss drops this item.
static func nights(id: String) -> Array[int]:
	var result: Array[int] = []
	for night in range(1, Data.LAST_NIGHT + 1):
		if Data.boss_kind(night) == id:
			result.append(night)
	return result


static func chapter_of(id: String) -> int:
	return Data.chapter(nights(id)[0])


## The price of raising a slot to this level.
static func rank_price(level: int) -> int:
	return RANK_PRICE + RANK_STEP * (level - 1)


## What a slot at this level gives, e.g. "ATK +27%, HP +4%".
static func rank_text(slot: String, level: int) -> String:
	var parts: Array[String] = []
	for stat: String in RANK_GAIN[slot]:
		parts.append(Loc.t("UI_RANK_ATK" if stat == "atk_pct" else "UI_RANK_HP") % number(snappedf(RANK_GAIN[slot][stat] * level, 0.1)))
	return ", ".join(parts)
