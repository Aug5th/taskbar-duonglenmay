extends RefCounted
## The treasures and the Stele, the immortal-world tablet the Gleaners raised to rank them.
## The player's progress (whether the Stele has descended, how much is known about each item) is in state.gd,
## the art in relic_art.gd, the Stele descent scene in battle_sim.gd and battle_view.gd.

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")

## The Stele descends when the player reaches this scene (3-1) or any scene after it on the main road.
const FALL_NIGHT := 2 * Data.SCENES_PER_CHAPTER + 1
## How much the player knows about an item: only a faint shadow, has a clue, has held it.
enum Level { VEILED, CLUE, FOUND }

## Ordered by rank, rank 1 first. The index in the table is rank - 1; the save file records by id, so changing ranks is safe.
## sealed: sealed away, not yet appeared in the lower world. blank: letter count of each word of the unreadable name.
## name, say: text in [square brackets] stays worn until that item is found; text in |vertical bars| is worn only
## while there is no clue.
## omen: the line that can always be read.
## night: the scene whose boss holds it. clue_night: reaching this scene makes the Stele show the clue.
## clue: the riddle. story: its origin.
## use: what it does when carried into battle, v: its numbers; how it runs is in battle_sim.gd (search by id).
## active: the player must press it in the corner of the battle view, only once per scene (stage 1 to the boss).
## Without it the treasure is passive and works by itself throughout the battle.
const RELICS: Array[Dictionary] = [
	{"id": "vodanh", "sealed": true, "blank": [2, 4, 4, 3], "omen": "RELIC_01_OMEN"},
	{"id": "thonthien", "sealed": true, "blank": [4, 5, 4], "omen": "RELIC_02_OMEN"},
	{"id": "luanhoi", "sealed": true, "blank": [4, 3, 3], "omen": "RELIC_03_OMEN"},
	{
		"id": "nghichlan", "name": "RELIC_04_NAME", "omen": "RELIC_04_OMEN", "say": "RELIC_04_SAY",
		"night": 57, "clue_night": 54, "clue": "RELIC_04_CLUE", "story": "RELIC_04_STORY",
		"use": "RELIC_04_USE", "active": true, "v": {"dmg": 50.0, "time": 10.0},
	},
	{
		"id": "thanhmoc", "name": "RELIC_05_NAME", "omen": "RELIC_05_OMEN", "say": "RELIC_05_SAY",
		"night": 50, "clue_night": 47, "clue": "RELIC_05_CLUE", "story": "RELIC_05_STORY",
		"use": "RELIC_05_USE", "v": {"gain": 0.5, "cap": 3.0},
	},
	{
		"id": "bachhoa", "name": "RELIC_06_NAME", "omen": "RELIC_06_OMEN", "say": "RELIC_06_SAY",
		"night": 43, "clue_night": 41, "clue": "RELIC_06_CLUE", "story": "RELIC_06_STORY",
		"use": "RELIC_06_USE", "v": {"every": 10.0},
	},
	{
		"id": "quykhu", "name": "RELIC_07_NAME", "omen": "RELIC_07_OMEN", "say": "RELIC_07_SAY",
		"night": 40, "clue_night": 39, "clue": "RELIC_07_CLUE", "story": "RELIC_07_STORY",
		"use": "RELIC_07_USE", "active": true, "v": {"shield": 45.0, "time": 8.0},
	},
	{
		"id": "thinhtrieu", "name": "RELIC_08_NAME", "omen": "RELIC_08_OMEN", "say": "RELIC_08_SAY",
		"night": 38, "clue_night": 36, "clue": "RELIC_08_CLUE", "story": "RELIC_08_STORY",
		"use": "RELIC_08_USE", "v": {"cap": 20.0},
	},
	{
		"id": "caunguyet", "name": "RELIC_09_NAME", "omen": "RELIC_09_OMEN", "say": "RELIC_09_SAY",
		"night": 35, "clue_night": 32, "clue": "RELIC_09_CLUE", "story": "RELIC_09_STORY",
		"use": "RELIC_09_USE", "v": {"stun": 1.0},
	},
	{
		"id": "tramsa", "name": "RELIC_10_NAME", "omen": "RELIC_10_OMEN", "say": "RELIC_10_SAY",
		"night": 30, "clue_night": 28, "clue": "RELIC_10_CLUE", "story": "RELIC_10_STORY",
		"use": "RELIC_10_USE", "active": true, "v": {"stun": 5.0, "delay": 8.0},
	},
	{
		"id": "hatvi", "name": "RELIC_11_NAME", "omen": "RELIC_11_OMEN", "say": "RELIC_11_SAY",
		"night": 26, "clue_night": 25, "clue": "RELIC_11_CLUE", "story": "RELIC_11_STORY",
		"use": "RELIC_11_USE", "v": {"poison": 12.0, "time": 4.0},
	},
	{
		"id": "salau", "name": "RELIC_12_NAME", "omen": "RELIC_12_OMEN", "say": "RELIC_12_SAY",
		"night": 25, "clue_night": 23, "clue": "RELIC_12_CLUE", "story": "RELIC_12_STORY",
		"use": "RELIC_12_USE", "active": true, "v": {},
	},
]


static var _places: Dictionary = {}


## Index of the treasure with this id, -1 if none. The battle asks constantly, so the result is cached.
static func find(id: String) -> int:
	if _places.is_empty():
		for index in RELICS.size():
			_places[RELICS[index].id] = index
	return _places.get(id, -1)


static func is_sealed(index: int) -> bool:
	return RELICS[index].get("sealed", false)


static func is_active(index: int) -> bool:
	return RELICS[index].get("active", false)


## Full name, with no worn letters left.
static func title(index: int) -> String:
	return Loc.t(RELICS[index].name).replace("[", "").replace("]", "").replace("|", "")


## One number from the effect of the item with this id.
static func value(id: String, key: String) -> float:
	return float(RELICS[find(id)].v[key])


## The effect, with the numbers filled in.
static func describe(index: int) -> String:
	var texts := {}
	for key: String in RELICS[index].v:
		texts[key] = ("%.1f" % RELICS[index].v[key]).trim_suffix(".0")
	return Loc.t(RELICS[index].use).format(texts)


## Cuts a line carved on the Stele into words: {text, worn (worn away), glued (attached to the previous word, like a period)}.
static func carve(text: String, level: int) -> Array[Dictionary]:
	var words: Array[Dictionary] = []
	var part := ""
	var worn := false
	var glued := false
	for symbol in text + " ":
		if not symbol in ["[", "]", "|", " "]:
			part += symbol
			continue
		if part != "":
			words.append({"text": part, "worn": worn, "glued": glued})
			part = ""
			glued = true
		match symbol:
			"[":
				worn = level < Level.FOUND
			"]":
				worn = false
			"|":
				worn = not worn and level < Level.CLUE
			" ":
				glued = false
	return words


## With only a clue, just the first half of the line is readable; the second half is still worn.
static func half_worn(text: String) -> Array[Dictionary]:
	var words := carve(text, Level.FOUND)
	for i in range(ceili(words.size() / 2.0), words.size()):
		words[i].worn = true
	return words


## A fully worn line: each number is the length of one word.
static func blank(lengths: Array) -> Array[Dictionary]:
	var words: Array[Dictionary] = []
	for length: int in lengths:
		words.append({"text": "n".repeat(length), "worn": true, "glued": false})
	return words
