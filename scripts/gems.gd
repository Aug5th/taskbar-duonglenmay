extends RefCounted
## Rules of the gem formation: what a gem is worth, the eight sets, where each gem drops.
## What the player owns is in state.gd, how the special sets act in battle is in battle_sim.gd (search echo, ward,
## press), the pictures are in gem_art.gd.
##
## A gem: {suit (which set), slot (1 to 6), star (1 to 6), rarity (index in Data.RARITY_NAMES), plus, main (stat), subs: [{stat, value, ups}]}.
## ups: how many times enhancing has raised that sub-stat since the gem got it.
## A suit of "" is a gem whose set the player has yet to choose.

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")

const SLOTS := 6
## One star per chapter.
const STARS := Data.LAST_CHAPTER
const MAX_PLUS := 12
## Every this many levels a gem gets one more sub-stat, or a raise of one it has once it holds MAX_SUBS.
const SUB_EVERY := 3
const MAX_SUBS := 4
## The most often one sub-stat can be raised: every time, on a gem born with all four.
const UPS := 4
const BAG_SIZE := 120
const MERGE_COUNT := 3

## The highest rarity. A gem is born with as many sub-stats as its rarity: none for the lowest, four for this one.
const TOP_RARITY := 4
const CHANCES: Array[float] = [45.0, 32.0, 15.0, 6.5, 1.5]
## Gem dust from breaking up a gem, times its stars.
const SCRAP: Array[int] = [1, 2, 4, 7, 12]
## Gem dust for one level, times the stars, by group of SUB_EVERY levels.
const COST: Array[int] = [2, 5, 10, 20]
## Share of the dust spent on a gem that comes back when it is broken up or merged.
const REFUND := 0.8

## What the Treasure Box of a scene boss holds. Dust is times the chapter number.
const BOX_GEMS := 2
const BOX_DUST := 6

## Main stat at MAX_PLUS and six stars, and the range of one sub-stat roll at six stars, in %.
const STATS: Dictionary = {
	"atk_pct": {"name": "GEM_STAT_ATK", "main": 36.0, "sub": [4.0, 6.0]},
	"hp_pct": {"name": "GEM_STAT_HP", "main": 36.0, "sub": [4.0, 6.0]},
	"crit": {"name": "GEM_STAT_CRIT", "main": 24.0, "sub": [2.0, 3.0]},
	"crit_dmg": {"name": "GEM_STAT_CRIT_DMG", "main": 40.0, "sub": [4.0, 6.0]},
	"haste": {"name": "GEM_STAT_HASTE", "main": 20.0, "sub": [2.0, 3.0]},
	"leech": {"name": "GEM_STAT_LEECH", "main": 4.0, "sub": [0.4, 0.6]},
	"guard": {"name": "GEM_STAT_GUARD", "main": 12.0, "sub": [1.0, 1.5]},
}
## Main stats a gem can have in each slot.
const MAINS: Array[Array] = [
	["atk_pct"], ["atk_pct", "hp_pct", "haste"], ["hp_pct"],
	["atk_pct", "hp_pct", "crit", "crit_dmg"], ["guard"], ["atk_pct", "hp_pct", "leech"],
]

## need: gems that complete the set. v: what a complete set gives, added to the stats of the same name. Three are
## no stats but acts in battle: echo (% chance that a skill is ready again at once), ward (shield in % of max HP at
## the start of a wave), press (the most extra damage in % from hitting one target again and again).
const SETS: Dictionary = {
	"cong": {"name": "GEM_SET_CONG", "text": "GEM_SET_CONG_TEXT", "need": 4, "color": "f0682e", "v": {"atk_pct": 40.0}},
	"phong": {"name": "GEM_SET_PHONG", "text": "GEM_SET_PHONG_TEXT", "need": 4, "color": "3fbf8c", "v": {"haste": 30.0}},
	"huyet": {"name": "GEM_SET_HUYET", "text": "GEM_SET_HUYET_TEXT", "need": 4, "color": "cf2f55", "v": {"leech": 8.0}},
	"hoan": {"name": "GEM_SET_HOAN", "text": "GEM_SET_HOAN_TEXT", "need": 4, "color": "9360e6", "v": {"echo": 50.0}},
	"son": {"name": "GEM_SET_SON", "text": "GEM_SET_SON_TEXT", "need": 2, "color": "a8804c", "v": {"hp_pct": 15.0}},
	"sat": {"name": "GEM_SET_SAT", "text": "GEM_SET_SAT_TEXT", "need": 2, "color": "d9a81e", "v": {"crit": 10.0}},
	"ho": {"name": "GEM_SET_HO", "text": "GEM_SET_HO_TEXT", "need": 2, "color": "3f86dc", "v": {"ward": 20.0}},
	"the": {"name": "GEM_SET_THE", "text": "GEM_SET_THE_TEXT", "need": 2, "color": "8fa0b8", "v": {"press": 12.0}},
}
## Extra damage per hit on the same target, up to the set's press.
const PRESS_STEP := 2.0
## The body cultivator's moves have no cooldown to skip: this share of echo is the chance that a move goes off twice.
const ECHO_TWICE := 0.5
## What the acts in battle count for when comparing strength: damage per point of echo and press, survival per
## point of ward. From measured battles.
const ECHO_WORTH := 0.0028
const PRESS_WORTH := 0.0067
const WARD_WORTH := 0.004

## Scenes of a chapter drop in a pattern of five. Chapter 1 only knows the two-gem sets.
const FIRST_SETS: Array[String] = ["son", "sat", "ho", "the"]
const DROP_SETS: Array[Array] = [["cong", "hoan", "son", "the"], ["phong", "huyet", "sat", "ho"]]
const DROP_CYCLE := 5

## The gems, slot by slot, that suit each hero. Used when an old save's gear turns into gems.
const KITS: Dictionary = {
	"thuan": ["son", "son", "ho", "ho", "the", "the"],
	"kiem": ["cong", "cong", "cong", "cong", "sat", "sat"],
	"phap": ["hoan", "hoan", "hoan", "hoan", "son", "son"],
	"anh": ["cong", "cong", "cong", "cong", "sat", "sat"],
	"trieu": ["cong", "cong", "cong", "cong", "son", "son"],
	"quyen": ["huyet", "huyet", "huyet", "huyet", "son", "son"],
}
## Main stats that go with those, for heroes who hit and for heroes who stand in front.
const KIT_MAINS: Array[Array] = [
	["atk_pct", "haste", "hp_pct", "crit", "guard", "atk_pct"], ["atk_pct", "hp_pct", "hp_pct", "hp_pct", "guard", "hp_pct"],
]


# --- One gem ------------------------------------------------------------------

## How strong a gem of this many stars is compared with a six-star one.
static func star_scale(star: int) -> float:
	return 0.3 + 0.14 * (star - 1)


static func main_value(gem: Dictionary, plus := -1) -> float:
	var level := int(gem.plus) if plus < 0 else plus
	return float(STATS[gem.main].main) * star_scale(int(gem.star)) * (0.4 + 0.05 * level)


static func make(rng: RandomNumberGenerator, kind: String, slot: int, star: int, rarity: int, plus := 0, main := "") -> Dictionary:
	var mains: Array = MAINS[slot - 1]
	var gem := {
		"suit": kind, "slot": slot, "star": star, "rarity": rarity, "plus": 0,
		"main": main if main in mains else str(mains[rng.randi() % mains.size()]), "subs": [] as Array[Dictionary],
	}
	for i in rarity:
		add_sub(rng, gem)
	while int(gem.plus) < plus:
		level_up(rng, gem)
	return gem


## One more sub-stat, or a raise of one of them when the gem holds all it can. Returns which one changed.
static func add_sub(rng: RandomNumberGenerator, gem: Dictionary) -> int:
	var subs: Array = gem.subs
	if subs.size() < MAX_SUBS:
		var free: Array = STATS.keys().filter(func(stat: String) -> bool:
			return stat != gem.main and not subs.any(func(sub: Dictionary) -> bool: return sub.stat == stat))
		var stat: String = free[rng.randi() % free.size()]
		subs.append({"stat": stat, "value": _roll(rng, stat, int(gem.star)), "ups": 0})
		return subs.size() - 1
	var at := rng.randi() % subs.size()
	subs[at].value = snappedf(float(subs[at].value) + _roll(rng, subs[at].stat, int(gem.star)), 0.01)
	subs[at].ups = int(subs[at].get("ups", 0)) + 1
	return at


static func _roll(rng: RandomNumberGenerator, stat: String, star: int) -> float:
	var span: Array = STATS[stat].sub
	return snappedf(rng.randf_range(span[0], span[1]) * star_scale(star), 0.01)


## Raises a gem by one level. Returns the sub-stat that changed, -1 if this level brings none.
static func level_up(rng: RandomNumberGenerator, gem: Dictionary) -> int:
	gem.plus = int(gem.plus) + 1
	return add_sub(rng, gem) if int(gem.plus) % SUB_EVERY == 0 else -1


## Dust to go from one level to another.
static func raise_cost(gem: Dictionary, to: int, from := -1) -> int:
	var total := 0
	for level in range(int(gem.plus) if from < 0 else from, mini(to, MAX_PLUS)):
		@warning_ignore("integer_division")
		total += COST[level / SUB_EVERY] * int(gem.star)
	return total


## The level at which the next sub-stat comes.
static func next_stop(gem: Dictionary) -> int:
	@warning_ignore("integer_division")
	return mini(MAX_PLUS, (int(gem.plus) / SUB_EVERY + 1) * SUB_EVERY)


static func refund(gem: Dictionary) -> int:
	return roundi(raise_cost(gem, int(gem.plus), 0) * REFUND)


static func scrap_value(gem: Dictionary) -> int:
	return int(gem.star) * SCRAP[int(gem.rarity)] + refund(gem)


static func is_wild(gem: Dictionary) -> bool:
	return gem.suit == ""


## Order in the bag and what to give up first when it overflows: stars, then rarity, then level.
static func rank(gem: Dictionary) -> int:
	return (10000 if is_wild(gem) else 0) + int(gem.star) * 1000 + int(gem.rarity) * 100 + int(gem.plus)


static func title(gem: Dictionary) -> String:
	return Loc.t("GEM_NAME") % suit_name(gem.suit)


static func suit_name(kind: String) -> String:
	return Loc.t(SETS[kind].name) if SETS.has(kind) else Loc.t("GEM_SET_NONE")


static func rarity_name(rarity: int) -> String:
	return Loc.t(Data.RARITY_NAMES[rarity])


static func rarity_color(rarity: int) -> Color:
	return Data.RARITY_COLORS[rarity]


## A gem read from a save file, {} if it makes no sense. four: the save knew only four rarities, without the one
## below the highest.
static func clean(raw: Variant, four := false) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var slot := int(raw.get("slot", 0)) if raw.get("slot") is float or raw.get("slot") is int else 0
	var kind := str(raw.get("suit", "?"))
	if slot < 1 or slot > SLOTS or not (SETS.has(kind) or kind == "") or not raw.get("main") in MAINS[slot - 1]:
		return {}
	var rarity := int(raw.get("rarity", 0))
	if four and rarity == TOP_RARITY - 1:
		rarity = TOP_RARITY
	var subs: Array[Dictionary] = []
	for sub: Variant in raw.get("subs") if raw.get("subs") is Array else []:
		if sub is Dictionary and STATS.has(sub.get("stat")) and subs.size() < MAX_SUBS:
			subs.append({"stat": sub.stat, "value": maxf(0.0, float(sub.get("value", 0.0))), "ups": clampi(int(sub.get("ups", -1)), -1, UPS)})
	var gem := {
		"suit": kind, "slot": slot, "star": clampi(int(raw.get("star", 1)), 1, STARS),
		"rarity": clampi(rarity, 0, TOP_RARITY),
		"plus": clampi(int(raw.get("plus", 0)), 0, MAX_PLUS), "main": raw.main, "subs": subs,
	}
	if subs.any(func(sub: Dictionary) -> bool: return sub.ups < 0):
		# Four-rarity gems below the highest were born with one sub-stat more than their rarity says now.
		_guess_ups(gem, rarity + int(four and rarity < TOP_RARITY))
	return gem


## Works out how often each sub-stat was raised, for gems saved before that was counted. How many raises there were in
## all is known, and each value only fits a few counts, so this is seldom wrong.
## born: sub-stats the gem started with.
static func _guess_ups(gem: Dictionary, born: int) -> void:
	@warning_ignore("integer_division")
	var left := maxi(0, born + int(gem.plus) / SUB_EVERY - MAX_SUBS)
	var most: Array[int] = []
	var size: Array[float] = []
	for sub: Dictionary in gem.subs:
		var span: Array = STATS[sub.stat].sub
		var scale := star_scale(int(gem.star))
		# Every roll was rounded to 0.01.
		sub.ups = clampi(ceili(sub.value / (span[1] * scale + 0.005) - 0.001) - 1, 0, UPS)
		most.append(clampi(floori(sub.value / (span[0] * scale - 0.005) + 0.001) - 1, 0, UPS))
		size.append(sub.value / ((span[0] + span[1]) * 0.5 * scale))
		left -= sub.ups
	while left > 0:
		var best := -1
		for i in size.size():
			if gem.subs[i].ups < most[i] and (best < 0 or size[i] - gem.subs[i].ups > size[best] - gem.subs[best].ups):
				best = i
		if best < 0:
			return
		gem.subs[best].ups += 1
		left -= 1


# --- A formation of six ---------------------------------------------------------

static func empty() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in SLOTS:
		result.append({})
	return result


## Sets present among these gems, complete ones first: [{suit, count, times (complete sets)}].
static func sets_of(gems: Array) -> Array[Dictionary]:
	var count := {}
	for gem: Dictionary in gems:
		if not gem.is_empty() and not is_wild(gem):
			count[gem.suit] = int(count.get(gem.suit, 0)) + 1
	var result: Array[Dictionary] = []
	for kind: String in count:
		@warning_ignore("integer_division")
		result.append({"suit": kind, "count": count[kind], "times": int(count[kind]) / int(SETS[kind].need)})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.times * 10 + a.count > b.times * 10 + b.count if a.times * 10 + a.count != b.times * 10 + b.count else a.suit < b.suit)
	return result


## Everything these gems give, by stat, with complete sets included.
static func bonus(gems: Array) -> Dictionary:
	var result := {"atk_pct": 0.0, "hp_pct": 0.0, "crit": 0.0, "crit_dmg": 0.0, "haste": 0.0, "leech": 0.0, "guard": 0.0, "echo": 0.0, "ward": 0.0, "press": 0.0}
	var count := {}
	for gem: Dictionary in gems:
		if gem.is_empty():
			continue
		result[gem.main] += main_value(gem)
		for sub: Dictionary in gem.subs:
			result[sub.stat] += float(sub.value)
		count[gem.suit] = int(count.get(gem.suit, 0)) + 1
	for kind: String in count:
		if SETS.has(kind):
			@warning_ignore("integer_division")
			var times := int(count[kind]) / int(SETS[kind].need)
			for stat: String in SETS[kind].v:
				result[stat] += float(SETS[kind].v[stat]) * times
	return result


## Whether the gem in each slot is part of a complete set. Gems beyond the last complete set are not.
static func working(gems: Array) -> Array[bool]:
	var left := {}
	for entry in sets_of(gems):
		left[entry.suit] = int(entry.times) * int(SETS[entry.suit].need)
	var result: Array[bool] = []
	for gem: Dictionary in gems:
		var on := not gem.is_empty() and int(left.get(gem.suit, 0)) > 0
		if on:
			left[gem.suit] -= 1
		result.append(on)
	return result


## What a complete set does, in words.
## times: how many complete sets of it are worn; their effects add up.
static func suit_text(kind: String, times := 1) -> String:
	var value: float = SETS[kind].v.values()[0]
	return Loc.t(SETS[kind].text).format({"v": int(value * times), "step": int(PRESS_STEP), "twice": int(value * times * ECHO_TWICE)})


# --- Where gems drop ------------------------------------------------------------

## What the boss of this scene of a chapter drops: {sets, slots, stars: [[star, %]]}.
static func drops(chapter: int, scene: int) -> Dictionary:
	var at := scene % DROP_CYCLE
	var sets: Array = FIRST_SETS if chapter == 1 else SETS.keys() if at == 0 else DROP_SETS[(at - 1) % 2]
	var stars := [[mini(chapter, STARS), 100]]
	if chapter > 1 and scene <= DROP_CYCLE:
		stars = [[mini(chapter, STARS), 50], [mini(chapter, STARS) - 1, 50]]
	return {"sets": sets, "slots": [1, 2, 3, 4, 5, 6] if at == 0 else [1, 2, 3] if at <= 2 else [4, 5, 6], "stars": stars}


## Whether a scene drops this set ("" is any) in this slot (0 is any).
static func gives(chapter: int, scene: int, kind: String, slot: int) -> bool:
	var info := drops(chapter, scene)
	return (kind == "" or kind in info.sets) and (slot == 0 or slot in info.slots)


## Scenes of a chapter that drop this set in this slot.
static func scenes(chapter: int, kind: String, slot: int) -> Array[int]:
	var result: Array[int] = []
	for scene in range(1, Data.SCENES_PER_CHAPTER + 1):
		if gives(chapter, scene, kind, slot):
			result.append(scene)
	return result


## Boxes of this scene it takes on average to find one gem of this set and slot.
static func boxes_for(chapter: int, scene: int, kind: String, slot: int) -> float:
	var info := drops(chapter, scene)
	return float(info.sets.size() if kind != "" else 1) * (info.slots.size() if slot > 0 else 1) / BOX_GEMS


static func roll_rarity(rng: RandomNumberGenerator, least := 0) -> int:
	var roll := rng.randf() * 100.0
	for rarity in CHANCES.size():
		roll -= CHANCES[rarity]
		if roll < 0.0:
			return maxi(rarity, least)
	return maxi(0, least)


## A gem from the boss of this scene.
static func roll_drop(rng: RandomNumberGenerator, night: int, least := 0) -> Dictionary:
	var info := drops(Data.chapter(night), Data.scene_of(night))
	var star: int = info.stars[0][0]
	if info.stars.size() > 1 and rng.randf() * 100.0 < info.stars[1][1]:
		star = info.stars[1][0]
	return make(rng, info.sets[rng.randi() % info.sets.size()], info.slots[rng.randi() % info.slots.size()], star, roll_rarity(rng, least))


# --- Merging --------------------------------------------------------------------

static func can_merge(gems: Array) -> bool:
	return gems.size() == MERGE_COUNT and gems.all(func(gem: Dictionary) -> bool:
		# The same gem picked twice is still one gem.
		return fits_merge(gem, gems[0]) and gems.filter(func(other: Dictionary) -> bool: return is_same(other, gem)).size() == 1)


static func fits_merge(gem: Dictionary, first: Dictionary) -> bool:
	return not is_wild(gem) and int(gem.rarity) < TOP_RARITY and int(gem.star) == int(first.star) and int(gem.rarity) == int(first.rarity)


## Whether all of them share this property (suit, slot, main), which the merged gem then keeps.
static func shared(gems: Array, key: String) -> bool:
	return gems.all(func(gem: Dictionary) -> bool: return gem[key] == gems[0][key])


## The gem that comes out. Slot and main stat come from the same one of the three, so they always go together.
static func merged(rng: RandomNumberGenerator, gems: Array) -> Dictionary:
	var source: Dictionary = gems[rng.randi() % gems.size()]
	return make(rng, gems[rng.randi() % gems.size()].suit, int(source.slot), int(source.star), int(source.rarity) + 1, 0, source.main)


# --- Old saves ------------------------------------------------------------------

## Gear of saves before version 3: three pieces in 12 tiers of 5 scenes, power 11% per level, 25 levels per tier.
const OLD_SLOTS: Dictionary = {"weapon": [1, 4], "armor": [3, 5], "charm": [2, 6]}
const OLD_TIER_LEVELS := 25
const OLD_PLUS_LEVELS := 5
## Every gem made from worn gear starts at this level, plus the refine level the gear had.
const OLD_HEAD_START := 6


static func _old_tier(item: Dictionary) -> int:
	@warning_ignore("integer_division")
	return int(item.get("tier", int(item.get("ilvl", 0)) / OLD_TIER_LEVELS))


static func old_star(tier: int) -> int:
	@warning_ignore("integer_division")
	return clampi(tier / 2 + 1, 1, STARS)


## The two gems a worn piece of gear turns into.
static func from_gear(rng: RandomNumberGenerator, hero: String, slot: String, item: Dictionary) -> Array[Dictionary]:
	var tier := _old_tier(item)
	@warning_ignore("integer_division")
	var plus := clampi((int(item.get("ilvl", 0)) + 1 - tier * OLD_TIER_LEVELS) / OLD_PLUS_LEVELS, 0, MAX_PLUS)
	var rarity := clampi(int(item.get("rarity", 0)), 0, TOP_RARITY)
	var mains: Array = KIT_MAINS[1 if hero in ["thuan", "quyen"] else 0]
	var result: Array[Dictionary] = []
	for i in 2:
		var at: int = OLD_SLOTS[slot][i]
		result.append(make(rng, KITS[hero][at - 1], at, old_star(tier), maxi(0, rarity - i), mini(MAX_PLUS, OLD_HEAD_START + plus), mains[at - 1]))
	return result


## Dust for a piece of gear that was lying in the bag.
static func gear_dust(item: Dictionary) -> int:
	return old_star(_old_tier(item)) * SCRAP[clampi(int(item.get("rarity", 0)), 0, TOP_RARITY)]
