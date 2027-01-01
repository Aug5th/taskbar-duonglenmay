extends RefCounted
## Numbers for the secret realms, herbs and pills.
## Secret realm i, demon core i and pill i are all for the breakthrough from realm i to i + 1.
## Herbs are numbered by pill: pill i needs herbs 2i (primary ingredient) and 2i + 1 (secondary ingredient).

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const Companions := preload("res://scripts/companions.gd")
## Colors of Spirit Sand and boss essence.
const DUST := Color("ffd98a")
const ESSENCE := Color("ff7a9a")
const SCENES := 5
const STAGES := 3
## Extra difficulty after each scene within the same secret realm.
const SCENE_STEP := 4
const PLOTS := 6
## Each real minute, a herb gains this many years of age in a level 1 Spirit Field, even while the game is closed.
const YEARS_PER_MINUTE := 6.0
const MAX_YEARS := 9999
## Spirit Field: each level after level 1 makes plants grow faster by this fraction of the level 1 rate.
const FIELD_MAX := 9
const FIELD_STEP := 0.2
## Upgrading to level i + 1 costs this many tier i demon cores, and the spirit stones of this many enemies in the
## tier i secret realm.
const FIELD_CORES := 5
const FIELD_WORTH := 200.0
## This many seeds or demon cores of the same kind merge into 1 of the next tier.
const MERGE_COUNT := 3
## This many seeds can be swapped for 1 of the other seed of the same tier.
const SWAP_COUNT := 2
## If this many bosses fall without a recipe showing up, the next boss is guaranteed to drop it.
const RECIPE_PITY := 6

## depth: difficulty of the first stage. tint: color laid over the enemies and the scenery.
## bosses: the boss of each scene, [sprite, name].
## land: drawn with the scenery of a land on the main road; without it, a bamboo forest.
const SECRETS: Array[Dictionary] = [
	{
		"name": "SECRET_1_NAME", "depth": 14, "level": 16, "day": true, "tint": "8fe0c0",
		"scenes": ["SECRET_1_SCENE_1", "SECRET_1_SCENE_2", "SECRET_1_SCENE_3", "SECRET_1_SCENE_4", "SECRET_1_SCENE_5"],
		"pool": ["slime", "doi", "ran"],
		"bosses": [["nhayvuong", "SECRET_1_BOSS_1"], ["docvuong", "SECRET_1_BOSS_2"], ["xavuong", "SECRET_1_BOSS_3"], ["truvuong", "SECRET_1_BOSS_4"], ["langvuong", "SECRET_1_BOSS_5"]],
	},
	{
		"name": "SECRET_2_NAME", "depth": 44, "level": 48, "day": true, "tint": "ff9a6a",
		"scenes": ["SECRET_2_SCENE_1", "SECRET_2_SCENE_2", "SECRET_2_SCENE_3", "SECRET_2_SCENE_4", "SECRET_2_SCENE_5"],
		"pool": ["soi", "heo", "doi"],
		"bosses": [["langvuong", "SECRET_2_BOSS_1"], ["truvuong", "SECRET_2_BOSS_2"], ["docvuong", "SECRET_2_BOSS_3"], ["thituong", "SECRET_2_BOSS_4"], ["truvuong", "SECRET_2_BOSS_5"]],
	},
	{
		"name": "SECRET_3_NAME", "depth": 74, "level": 78, "day": false, "tint": "9ad0ff",
		"scenes": ["SECRET_3_SCENE_1", "SECRET_3_SCENE_2", "SECRET_3_SCENE_3", "SECRET_3_SCENE_4", "SECRET_3_SCENE_5"],
		"pool": ["thi", "oan", "soi"],
		"bosses": [["thituong", "SECRET_3_BOSS_1"], ["oannuong", "SECRET_3_BOSS_2"], ["langvuong", "SECRET_3_BOSS_3"], ["truonglao", "SECRET_3_BOSS_4"], ["oannuong", "SECRET_3_BOSS_5"]],
	},
	{
		"name": "SECRET_4_NAME", "depth": 104, "level": 108, "day": true, "tint": "ffd884",
		"scenes": ["SECRET_4_SCENE_1", "SECRET_4_SCENE_2", "SECRET_4_SCENE_3", "SECRET_4_SCENE_4", "SECRET_4_SCENE_5"],
		"pool": ["ran", "heo", "thi"],
		"bosses": [["xavuong", "SECRET_4_BOSS_1"], ["truonglao", "SECRET_4_BOSS_2"], ["thituong", "SECRET_4_BOSS_3"], ["docvuong", "SECRET_4_BOSS_4"], ["xavuong", "SECRET_4_BOSS_5"]],
	},
	{
		"name": "SECRET_5_NAME", "depth": 134, "level": 138, "day": false, "tint": "c8a0ff",
		"scenes": ["SECRET_5_SCENE_1", "SECRET_5_SCENE_2", "SECRET_5_SCENE_3", "SECRET_5_SCENE_4", "SECRET_5_SCENE_5"],
		"pool": ["matu", "oan", "ran"],
		"bosses": [["oannuong", "SECRET_5_BOSS_1"], ["truonglao", "SECRET_5_BOSS_2"], ["xavuong", "SECRET_5_BOSS_3"], ["thituong", "SECRET_5_BOSS_4"], ["truonglao", "SECRET_5_BOSS_5"]],
	},
	{
		"name": "SECRET_6_NAME", "depth": 164, "level": 168, "day": true, "tint": "a08cff", "land": Data.Land.DESERT,
		"scenes": ["SECRET_6_SCENE_1", "SECRET_6_SCENE_2", "SECRET_6_SCENE_3", "SECRET_6_SCENE_4", "SECRET_6_SCENE_5"],
		"pool": ["bocap", "giap", "kenken"],
		"bosses": [["hatvuong", "SECRET_6_BOSS_1"], ["thulao", "SECRET_6_BOSS_2"], ["ungvuong", "SECRET_6_BOSS_3"], ["giapvuong", "SECRET_6_BOSS_4"], ["trungmau", "SECRET_6_BOSS_5"]],
	},
	{
		"name": "SECRET_7_NAME", "depth": 194, "level": 198, "day": true, "tint": "ff84c4", "land": Data.Land.OCEAN,
		"scenes": ["SECRET_7_SCENE_1", "SECRET_7_SCENE_2", "SECRET_7_SCENE_3", "SECRET_7_SCENE_4", "SECRET_7_SCENE_5"],
		"pool": ["canoc", "cua", "sua"],
		"bosses": [["donvuong", "SECRET_7_BOSS_1"], ["giaivuong", "SECRET_7_BOSS_2"], ["suahau", "SECRET_7_BOSS_3"], ["muclao", "SECRET_7_BOSS_4"], ["cauvuong", "SECRET_7_BOSS_5"]],
	},
	{
		"name": "SECRET_8_NAME", "depth": 224, "level": 228, "day": true, "tint": "d0ff60", "land": Data.Land.FOREST,
		"scenes": ["SECRET_8_SCENE_1", "SECRET_8_SCENE_2", "SECRET_8_SCENE_3", "SECRET_8_SCENE_4", "SECRET_8_SCENE_5"],
		"pool": ["mocdong", "mocve", "xathu"],
		"bosses": [["mocvuong", "SECRET_8_BOSS_1"], ["covuong", "SECRET_8_BOSS_2"], ["hoahau", "SECRET_8_BOSS_3"], ["tienvuong", "SECRET_8_BOSS_4"], ["daivu", "SECRET_8_BOSS_5"]],
	},
]

## need: minimum age in years of the primary and secondary ingredients. chance: base success rate (%).
const PILLS: Array[Dictionary] = [
	{"name": "PILL_1", "color": "7fe0a0", "need": [60, 30], "cores": 2, "chance": 70},
	{"name": "PILL_2", "color": "ffd75e", "need": [100, 60], "cores": 3, "chance": 65},
	{"name": "PILL_3", "color": "9ad0ff", "need": [200, 100], "cores": 3, "chance": 60},
	{"name": "PILL_4", "color": "ff9a6a", "need": [360, 180], "cores": 4, "chance": 55},
	{"name": "PILL_5", "color": "c8a0ff", "need": [600, 300], "cores": 4, "chance": 50},
	{"name": "PILL_6", "color": "ff8ac8", "need": [900, 450], "cores": 4, "chance": 48},
	{"name": "PILL_7", "color": "5ee8e0", "need": [1200, 600], "cores": 5, "chance": 46},
	{"name": "PILL_8", "color": "fff0a0", "need": [1600, 800], "cores": 5, "chance": 44},
]
const CORE_NAMES: Array[String] = ["CORE_1", "CORE_2", "CORE_3", "CORE_4", "CORE_5", "CORE_6", "CORE_7", "CORE_8"]
const HERBS: Array[Dictionary] = [
	{"name": "HERB_01", "icon": "grass", "color": "6fd88a"},
	{"name": "HERB_02", "icon": "flower", "color": "a8e8e0"},
	{"name": "HERB_03", "icon": "mushroom", "color": "ffc84a"},
	{"name": "HERB_04", "icon": "fruit", "color": "ff6a4a"},
	{"name": "HERB_05", "icon": "grass", "color": "7ab8ff"},
	{"name": "HERB_06", "icon": "lotus", "color": "b87af0"},
	{"name": "HERB_07", "icon": "root", "color": "f0c08a"},
	{"name": "HERB_08", "icon": "flower", "color": "ff8ab0"},
	{"name": "HERB_09", "icon": "fruit", "color": "8a7aff"},
	{"name": "HERB_10", "icon": "lotus", "color": "fff0c8"},
	{"name": "HERB_11", "icon": "grass", "color": "9a8cff"},
	{"name": "HERB_12", "icon": "flower", "color": "d8c8ff"},
	{"name": "HERB_13", "icon": "lotus", "color": "ff8ab8"},
	{"name": "HERB_14", "icon": "root", "color": "5ee0e8"},
	{"name": "HERB_15", "icon": "fruit", "color": "e8ff5a"},
	{"name": "HERB_16", "icon": "mushroom", "color": "8fe8ff"},
]
## Herbs older than required raise the success rate, by at most this much at twice the age.
const AGE_BONUS := 20.0
## Added to the next attempt at the same pill after each failure.
const FAIL_BONUS := 10
## Sell price, expressed as the spirit stones of this many normal enemies halfway through the secret realm of the same tier.
## Herbs: this is the price for a plant just old enough for a primary ingredient; older or younger ones go up or
## down with their years.
const HERB_WORTH := 20.0
const PILL_WORTH := 100.0


static func herb_pill(herb: int) -> int:
	@warning_ignore("integer_division")
	return herb / 2


## Minimum age in years for a kind of herb to be used in alchemy.
static func herb_need(herb: int) -> int:
	return PILLS[herb_pill(herb)].need[herb % 2]


## Sell price of a herb based on its age, or of a pill. 0 means it cannot be sold.
static func sell_price(loot: Dictionary) -> int:
	var id := int(loot.id)
	match str(loot.kind):
		"herb":
			var tier := herb_pill(id)
			return maxi(1, roundi(_tier_gold(tier) * HERB_WORTH * int(loot.years) / float(PILLS[tier].need[0])))
		"pill":
			return roundi(_tier_gold(id) * PILL_WORTH)
	return 0


## Years of age per real minute with the Spirit Field at this level.
static func field_speed(level: int) -> float:
	return YEARS_PER_MINUTE * (1.0 + FIELD_STEP * (level - 1))


## Cost to upgrade the Spirit Field from this level to the next: {core, cores, gold}. {} means it is maxed.
static func field_cost(level: int) -> Dictionary:
	if level >= FIELD_MAX:
		return {}
	return {"core": level - 1, "cores": FIELD_CORES, "gold": roundf(_tier_gold(level - 1) * FIELD_WORTH)}


## What you get when merging this item into the next tier, {} if it cannot be merged.
## A primary ingredient merges into a primary ingredient, a secondary one into a secondary one.
static func merge_result(loot: Dictionary) -> Dictionary:
	var id := int(loot.id)
	match str(loot.kind):
		"seed":
			if herb_pill(id) + 1 < PILLS.size():
				return {"kind": "seed", "id": id + 2, "tier": herb_pill(id) + 1}
		"core":
			if id + 1 < PILLS.size():
				return {"kind": "core", "id": id + 1, "tier": id + 1}
	return {}


## The other seed of the same pill.
static func other_herb(herb: int) -> int:
	return herb ^ 1


static func _tier_gold(tier: int) -> float:
	@warning_ignore("integer_division")
	return Data.enemy_gold(scene_depth(tier, (SCENES + 1) / 2, 1))


## Percent chance for each box to drop each thing in this scene (1 to 5). Later scenes drop more; the rest is spirit stones.
static func rates(scene: int) -> Dictionary:
	return {"recipe": 6 + scene * 2, "core": 30 + scene * 3, "seed": 32 + scene * 3}


static func scene_depth(secret: int, scene: int, stage: int) -> int:
	return int(SECRETS[secret].depth) + (scene - 1) * SCENE_STEP + stage - 1


## How much of the secret realm has been covered: 0 at the first stage, 1 at the boss stage of the last scene.
static func journey(scene: int, stage: int) -> float:
	return float((scene - 1) * STAGES + stage - 1) / (SCENES * STAGES - 1)


## Enemies of one wave in a secret realm, in the same form as Data.wave_enemies.
static func wave_enemies(secret: int, scene: int, stage: int, wave: int, waves: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var info := SECRETS[secret]
	var pool: Array = info.pool
	var result: Array[Dictionary] = []
	if wave == waves and stage == STAGES:
		var king: Array = info.bosses[scene - 1]
		result.append({"kind": king[0], "rank": 2, "title": king[1]})
		result.append({"kind": pool[rng.randi() % pool.size()], "rank": 0})
		return result
	var count := 2 + rng.randi_range(0, 1) + (1 if scene >= 3 else 0)
	if wave == waves:
		count -= 1
		result.append({"kind": pool[rng.randi() % pool.size()], "rank": 1})
	for i in count:
		result.append({"kind": pool[rng.randi() % pool.size()], "rank": 0})
	return result


## Name, description, color and icon of a reward in a box or an item in the bag.
static func describe(loot: Dictionary) -> Dictionary:
	var id := int(loot.get("id", 0))
	match str(loot.kind):
		"recipe":
			return {"name": Loc.t("LOOT_RECIPE") % Loc.t(PILLS[id].name), "foot": Loc.t("LOOT_RECIPE_FOOT"), "color": Color("ffb0e0"), "icon": "scroll", "tint": PILLS[id].color}
		"core":
			return {"name": Loc.t(CORE_NAMES[id]), "foot": _amount(loot, "UI_POCKET_GOODS"), "color": Color(SECRETS[id].tint), "icon": "core", "tint": SECRETS[id].tint}
		"seed":
			return {"name": Loc.t("LOOT_SEED") % Loc.t(HERBS[id].name), "foot": Loc.t("STEP_HERB"), "color": Color(HERBS[id].color), "icon": "seed", "tint": HERBS[id].color}
		"scroll":
			return {"name": Loc.t("LOOT_SCROLL"), "foot": _amount(loot, "LOOT_SCROLL_FOOT"), "color": Color("ffd98a"), "icon": "page", "tint": "ffd98a"}
		"marrow":
			return {"name": Loc.t("UI_PEN_MARROW"), "foot": _amount(loot, "UI_PEN"), "color": Color("5fc8f0"), "icon": "marrow", "tint": "5fc8f0"}
		"dust":
			return {"name": Loc.t("LOOT_DUST"), "foot": _amount(loot, "LOOT_DUST_FOOT"), "color": DUST, "icon": "dust", "tint": DUST.to_html(false)}
		"herb":
			return {"name": Loc.t(HERBS[id].name), "foot": Loc.t("UI_YEARS") % int(loot.years), "color": Color(HERBS[id].color), "icon": HERBS[id].icon, "tint": HERBS[id].color}
		"egg":
			var pet := Companions.SPECIES[id]
			return {"name": Loc.t("LOOT_EGG") % Loc.t(pet.name), "foot": Loc.t("UI_PEN"), "color": Color(pet.color), "icon": "egg_" + pet.id, "tint": pet.color}
		"pill":
			return {"name": Loc.t(PILLS[id].name), "foot": Loc.t("UI_POCKET_PILLS"), "color": Color(PILLS[id].color), "icon": "pill", "tint": PILLS[id].color}
		"essence":
			return {"name": Loc.t("LOOT_ESSENCE"), "foot": _amount(loot, "LOOT_ESSENCE_FOOT"), "color": ESSENCE, "icon": "essence", "tint": ESSENCE.to_html(false)}
	return {"name": Loc.t("UI_STAT_GOLD"), "foot": "", "color": Color("6fe0e0"), "icon": "coin", "tint": "6fe0e0"}


## How many there are if a reward comes in a pile, otherwise where it belongs.
static func _amount(loot: Dictionary, place: String) -> String:
	return "+%d" % int(loot.count) if loot.has("count") else Loc.t(place)
