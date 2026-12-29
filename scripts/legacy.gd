extends RefCounted
## Each hero's Ultimates and the Grounds of Inheritance, where a hero goes alone to learn an Ultimate.
## How Ultimates and the three trials work is in battle_sim.gd; learning conditions, layers and saving are in state.gd.

const Loc := preload("res://scripts/loc.gd")

## Ultimates can be read only from this realm (Void Refining). Each realm after it unlocks one more layer.
const REALM := 5
const MAX_RANK := 4
## Torn scrolls needed to open an Inheritance: the Ultimate learned first is cheaper than the one learned later.
const FIRST_COST := 3
const NEXT_COST := 5
## Torn scrolls needed to reach layers 2, 3, 4.
const RANK_COSTS: Array[int] = [5, 8, 12]
## Torn scrolls drop from bosses of this secret realm (Void Rift Gorge) and above.
const SCROLL_SECRET := 5
## If this many boxes in a row open without one, this box is guaranteed to have it.
const SCROLL_PITY := 4

## Trial 1, Trial of the Body, has this many forks. Trial 2 is Trial of the Heart, trial 3 Trial of the Sage.
const ROOMS := 3
const TRIALS: Array[String] = ["UI_TRIAL_1", "UI_TRIAL_2", "UI_TRIAL_3"]
## Enlightenment time after passing all three trials (real minutes, counted even while the game is closed).
const INSIGHT_MINUTES := 30
## Each point of insight speeds enlightenment by this many minutes and gives this much % more strength in trial 3.
const WIT_MINUTES := 2
const WIT_POWER := 4.0
## After each loss to the remnant soul, the next attempt is this % stronger: part of its sword path has been read.
const TRY_POWER := 10.0

## The doors in trial 1. wit: insight gained. hurt, heal: % of max health lost or restored.
const DOORS: Dictionary = {
	"foe": {"name": "UI_DOOR_FOE", "note": "UI_DOOR_FOE_NOTE", "color": "ff7a6a", "wit": 2},
	"trap": {"name": "UI_DOOR_TRAP", "note": "UI_DOOR_TRAP_NOTE", "color": "c08af0", "wit": 3, "hurt": 35},
	"luck": {"name": "UI_DOOR_LUCK", "note": "UI_DOOR_LUCK_NOTE", "color": "8fe388", "wit": 1, "heal": 40},
}
## Blessings of trial 2, turned into effects that last through trial 3: [effect name in battle_sim, % amount].
const BOONS: Dictionary = {
	"guard": {"name": "UI_BOON_GUARD", "color": "7fc8ff", "buff": "guard", "value": 25.0},
	"edge": {"name": "UI_BOON_EDGE", "color": "ff9a6a", "buff": "atk", "value": 25.0},
	"flow": {"name": "UI_BOON_FLOW", "color": "b6f0a0", "buff": "haste", "value": 25.0},
}

## Each hero has two Ultimates, number i matching the style of skill tree branch i, but either one can be learned
## and carried whichever branch has the points, so players can mix their own.
## hint: the mysterious line shown before Void Refining. wide: hits a whole pack, so it is cast on meeting a large
## pack instead of waiting for the last wave.
## v: as in skills.gd, [value at layer 1, added per layer].
const ULTIMATES: Dictionary = {
	"thuan": [
		{
			"id": "thuan_tuong", "hint": "SKILL_THUAN_ULT_1_HINT", "icon": "titan", "color": "e8b84a",
			"name": "SKILL_THUAN_ULT_1_NAME", "desc": "SKILL_THUAN_ULT_1_DESC", "v": {"time": [8, 0], "guard": [60, 0], "dmg": [1600, 320], "back": [300, 60]},
		},
		{
			"id": "thuan_nhac", "hint": "SKILL_THUAN_ULT_2_HINT", "icon": "cleave", "color": "ff9a5a", "wide": true,
			"name": "SKILL_THUAN_ULT_2_NAME", "desc": "SKILL_THUAN_ULT_2_DESC", "v": {"dmg": [1000, 200], "life": [55, 11]},
		},
	],
	"kiem": [
		{
			"id": "kiem_vuc", "hint": "SKILL_KIEM_ULT_1_HINT", "icon": "domain", "color": "8fe0ff", "wide": true,
			"name": "SKILL_KIEM_ULT_1_NAME", "desc": "SKILL_KIEM_ULT_1_DESC", "v": {"time": [8, 0], "dmg": [90, 18]},
		},
		{
			"id": "kiem_tram", "hint": "SKILL_KIEM_ULT_2_HINT", "icon": "sever", "color": "ffd75e",
			"name": "SKILL_KIEM_ULT_2_NAME", "desc": "SKILL_KIEM_ULT_2_DESC", "v": {"dmg": [1400, 280], "refund": [30, 0]},
		},
	],
	"phap": [
		{
			"id": "phap_hoi", "hint": "SKILL_PHAP_ULT_1_HINT", "icon": "rebirth", "color": "8ff5d8",
			"name": "SKILL_PHAP_ULT_1_NAME", "desc": "SKILL_PHAP_ULT_1_DESC", "v": {"time": [3, 0.5], "atk": [20, 5]},
		},
		{
			"id": "phap_phung", "hint": "SKILL_PHAP_ULT_2_HINT", "icon": "firebird", "color": "ff8a4a", "wide": true,
			"name": "SKILL_PHAP_ULT_2_NAME", "desc": "SKILL_PHAP_ULT_2_DESC", "v": {"dmg": [600, 120], "burn": [100, 20], "heal": [8, 2]},
		},
	],
	"anh": [
		{
			"id": "anh_quy", "hint": "SKILL_ANH_ULT_1_HINT", "icon": "shades", "color": "ff5a6e",
			"name": "SKILL_ANH_ULT_1_NAME", "desc": "SKILL_ANH_ULT_1_DESC", "v": {"dmg": [65, 13], "final": [450, 90]},
		},
		{
			"id": "anh_lienhoa", "hint": "SKILL_ANH_ULT_2_HINT", "icon": "blacklotus", "color": "9fd84a", "wide": true,
			"name": "SKILL_ANH_ULT_2_NAME", "desc": "SKILL_ANH_ULT_2_DESC", "v": {"time": [8, 0], "venom": [18, 3.6]},
		},
	],
	"quyen": [
		{"id": "quyen_the", "hint": "SKILL_QUYEN_ULT_1_HINT", "icon": "colossus", "color": "ffb04a", "wide": true, "name": "SKILL_QUYEN_ULT_1_NAME", "desc": "SKILL_QUYEN_ULT_1_DESC", "v": {"time": [8, 0], "dmg": [180, 36]}},
		{"id": "quyen_hu", "hint": "SKILL_QUYEN_ULT_2_HINT", "icon": "crush", "color": "ff5a6e", "name": "SKILL_QUYEN_ULT_2_NAME", "desc": "SKILL_QUYEN_ULT_2_DESC", "v": {"dmg": [1100, 220], "miss": [10, 2]}},
	],
	"trieu": [
		{
			"id": "trieu_hop", "hint": "SKILL_TRIEU_ULT_1_HINT", "icon": "beast", "color": "ffc46a",
			"name": "SKILL_TRIEU_ULT_1_NAME", "desc": "SKILL_TRIEU_ULT_1_DESC", "v": {"time": [10, 0], "power": [135, 20]},
		},
		{
			"id": "trieu_mong", "hint": "SKILL_TRIEU_ULT_2_HINT", "icon": "dream", "color": "d69aff", "wide": true,
			"name": "SKILL_TRIEU_ULT_2_NAME", "desc": "SKILL_TRIEU_ULT_2_DESC", "v": {"time": [5, 0.5], "dmg": [500, 100], "echo": [60, 12]},
		},
	],
}

const PLAIN_MIGHT: Array[float] = [0.5, 0.75, 1.0]
## Splitting points evenly between two branches is weaker than focusing one: the founding master goes easier by this much.
const SPLIT_EASE := 0.24

## The founding masters' remnant souls guarding trial 3 (Data.ENEMIES), and their questions in trial 2.
## skills: which of the master's moves (Data.BOSS_SKILLS) each learnable Ultimate corresponds to.
## might: difficulty suited to points spent in branch 1 and branch 2, [master health, master attack, trial 1 enemy
## attack]: each branch fights differently, so going by basic attacks alone would not be fair. With points in both
## branches, take the value in between and reduce it by SPLIT_EASE; with no points spent, take PLAIN_MIGHT
## (_might in battle_sim.gd).
## strain: this move of the master is harder to withstand than the other, so attack is further multiplied by this.
## answers are in the order of BOONS. There is no wrong answer.
const MASTERS: Dictionary = {
	"thuan": {
		"kind": "thachto", "title": "BATTLE_MASTER_THUAN",
		"skills": {"thuan_tuong": "tuongson", "thuan_nhac": "doannhac"},
		"might": [[0.6, 1.85, 1.0], [1.15, 1.55, 1.0]], "strain": {"thuan_tuong": 0.75},
		"asks": [
			{"ask": "UI_ASK_THUAN_1", "answers": ["UI_ASK_THUAN_1_A", "UI_ASK_THUAN_1_B", "UI_ASK_THUAN_1_C"]},
			{"ask": "UI_ASK_THUAN_2", "answers": ["UI_ASK_THUAN_2_A", "UI_ASK_THUAN_2_B", "UI_ASK_THUAN_2_C"]},
			{"ask": "UI_ASK_THUAN_3", "answers": ["UI_ASK_THUAN_3_A", "UI_ASK_THUAN_3_B", "UI_ASK_THUAN_3_C"]},
		],
	},
	"kiem": {
		"kind": "kiemto", "title": "BATTLE_MASTER_KIEM",
		"skills": {"kiem_vuc": "kiemvuc", "kiem_tram": "tramthien"},
		"might": [[1.0, 1.05, 1.0], [1.0, 1.05, 1.0]], "strain": {"kiem_vuc": 0.9},
		"asks": [
			{"ask": "UI_ASK_KIEM_1", "answers": ["UI_ASK_KIEM_1_A", "UI_ASK_KIEM_1_B", "UI_ASK_KIEM_1_C"]},
			{"ask": "UI_ASK_KIEM_2", "answers": ["UI_ASK_KIEM_2_A", "UI_ASK_KIEM_2_B", "UI_ASK_KIEM_2_C"]},
			{"ask": "UI_ASK_KIEM_3", "answers": ["UI_ASK_KIEM_3_A", "UI_ASK_KIEM_3_B", "UI_ASK_KIEM_3_C"]},
		],
	},
	"phap": {
		"kind": "duocto", "title": "BATTLE_MASTER_PHAP",
		"skills": {"phap_hoi": "hoisinh", "phap_phung": "hoaphung"},
		"might": [[0.36, 5.6, 1.0], [1.1, 4.4, 1.0]], "strain": {"phap_phung": 0.68},
		"asks": [
			{"ask": "UI_ASK_PHAP_1", "answers": ["UI_ASK_PHAP_1_A", "UI_ASK_PHAP_1_B", "UI_ASK_PHAP_1_C"]},
			{"ask": "UI_ASK_PHAP_2", "answers": ["UI_ASK_PHAP_2_A", "UI_ASK_PHAP_2_B", "UI_ASK_PHAP_2_C"]},
			{"ask": "UI_ASK_PHAP_3", "answers": ["UI_ASK_PHAP_3_A", "UI_ASK_PHAP_3_B", "UI_ASK_PHAP_3_C"]},
		],
	},
	"anh": {
		"kind": "anhto", "title": "BATTLE_MASTER_ANH",
		"skills": {"anh_quy": "anhquy", "anh_lienhoa": "doclien"},
		"might": [[0.95, 0.9, 1.0], [1.2, 4.7, 1.0]], "strain": {"anh_quy": 0.93},
		"asks": [
			{"ask": "UI_ASK_ANH_1", "answers": ["UI_ASK_ANH_1_A", "UI_ASK_ANH_1_B", "UI_ASK_ANH_1_C"]},
			{"ask": "UI_ASK_ANH_2", "answers": ["UI_ASK_ANH_2_A", "UI_ASK_ANH_2_B", "UI_ASK_ANH_2_C"]},
			{"ask": "UI_ASK_ANH_3", "answers": ["UI_ASK_ANH_3_A", "UI_ASK_ANH_3_B", "UI_ASK_ANH_3_C"]},
		],
	},
	"quyen": {
		"kind": "quyento", "title": "BATTLE_MASTER_QUYEN",
		"skills": {"quyen_the": "chienthe", "quyen_hu": "toaihu"},
		"might": [[0.82, 3.15, 1.0], [1.95, 2.85, 1.0]], "strain": {},
		"asks": [
			{"ask": "UI_ASK_QUYEN_1", "answers": ["UI_ASK_QUYEN_1_A", "UI_ASK_QUYEN_1_B", "UI_ASK_QUYEN_1_C"]},
			{"ask": "UI_ASK_QUYEN_2", "answers": ["UI_ASK_QUYEN_2_A", "UI_ASK_QUYEN_2_B", "UI_ASK_QUYEN_2_C"]},
			{"ask": "UI_ASK_QUYEN_3", "answers": ["UI_ASK_QUYEN_3_A", "UI_ASK_QUYEN_3_B", "UI_ASK_QUYEN_3_C"]},
		],
	},
	"trieu": {
		"kind": "thuto", "title": "BATTLE_MASTER_TRIEU",
		"skills": {"trieu_hop": "hopthe", "trieu_mong": "mongdiep"},
		"might": [[1.6, 1.0, 1.0], [1.1, 1.6, 1.0]], "strain": {"trieu_mong": 0.7},
		"asks": [
			{"ask": "UI_ASK_TRIEU_1", "answers": ["UI_ASK_TRIEU_1_A", "UI_ASK_TRIEU_1_B", "UI_ASK_TRIEU_1_C"]},
			{"ask": "UI_ASK_TRIEU_2", "answers": ["UI_ASK_TRIEU_2_A", "UI_ASK_TRIEU_2_B", "UI_ASK_TRIEU_2_C"]},
			{"ask": "UI_ASK_TRIEU_3", "answers": ["UI_ASK_TRIEU_3_A", "UI_ASK_TRIEU_3_B", "UI_ASK_TRIEU_3_C"]},
		],
	},
}

static var _ults: Dictionary = {}


## The Ultimate with this id, plus "kind" (hero id) and "branch". {} if there is none.
static func info(id: String) -> Dictionary:
	if _ults.is_empty():
		for kind: String in ULTIMATES:
			for branch in ULTIMATES[kind].size():
				var ult: Dictionary = ULTIMATES[kind][branch].duplicate()
				ult.merge({"kind": kind, "branch": branch})
				_ults[ult.id] = ult
	return _ults.get(id, {})


## Whether any Ultimate has this id.
static func is_known(id: String) -> bool:
	return not info(id).is_empty()


static func value(id: String, key: String, rank: int) -> float:
	var pair: Array = info(id).v[key]
	return float(pair[0]) + float(pair[1]) * (rank - 1)


## Description at this layer. With next = true, the stats that will rise are written like "90→108".
static func describe(id: String, rank: int, next := false) -> String:
	var texts := {}
	for key: String in info(id).v:
		var now := ("%.1f" % value(id, key, rank)).trim_suffix(".0")
		var then := ("%.1f" % value(id, key, rank + 1)).trim_suffix(".0")
		texts[key] = "%s→%s" % [now, then] if next and now != then else now
	return Loc.t(info(id).desc).format(texts)


## Percent chance for each box of a secret realm boss to also hold a torn scroll.
static func scroll_rate(secret: int, scene: int) -> int:
	return 20 + scene * 6 if secret >= SCROLL_SECRET else 0


## Minutes of enlightenment with this much insight.
static func insight_minutes(wit: int) -> int:
	return maxi(5, INSIGHT_MINUTES - wit * WIT_MINUTES)
