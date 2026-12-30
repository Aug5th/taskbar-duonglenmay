extends RefCounted
## All of the game's balance numbers live here.

const Loc := preload("res://scripts/loc.gd")

const MAP_NAME := "MAP_VALLEY"
const DESERT_MAP := "MAP_DESERT"
const OCEAN_MAP := "MAP_OCEAN"
const FOREST_MAP := "MAP_FOREST"
const VOLCANO_MAP := "MAP_VOLCANO"
## Game window size: smallest, largest and each notch of the slider. With 5% notches the window sides are
## always a whole number of pixels.
const SCALE_MIN := 0.75
const SCALE_MAX := 2.0
const SCALE_STEP := 0.05
## The game is split into chapters of 10 scenes each, 5 stages per scene. In code, `night` is the scene's
## number counted continuously from 1 (11 = scene 2-1), because the save file still records it that way.
const SCENES_PER_CHAPTER := 10
const STAGES_PER_NIGHT := 5
## For now the game stops at this chapter: killing its great boss beats the game, and the main road opens no
## further. To open more chapters, raise this number and add one more entry to HP_STEP and ATK_STEP.
const LAST_CHAPTER := 6
const LAST_NIGHT := LAST_CHAPTER * SCENES_PER_CHAPTER
const WAVES_PER_STAGE := 3
## How many times faster than their base speed enemies move, to cut the waiting between waves.
const ENEMY_PACE := 1.8
## Each enemy stops a random distance beyond its base range so they don't stack on each other.
const ENEMY_REACH_SPREAD := 16.0
## Number of rewards in the Treasure Box from a scene's last boss. On the main road BOX_GEAR of them are gear,
## the rest Refined Iron.
const BOX_ITEMS := 3
const BOX_GEAR := 2
const BOX_LUCK := 1.45
## Six themes rotating by chapter: day with wild beasts, night with evil creatures, desert with sand beasts,
## ocean with sea beasts, old forest with the forest peoples, volcano with fire beasts.
enum Land { DAY, NIGHT, DESERT, OCEAN, FOREST, VOLCANO }
const DAY_NAMES: Array[String] = [
	"SCENE_DAY_01", "SCENE_DAY_02", "SCENE_DAY_03", "SCENE_DAY_04", "SCENE_DAY_05",
	"SCENE_DAY_06", "SCENE_DAY_07", "SCENE_DAY_08", "SCENE_DAY_09", "SCENE_DAY_10",
]
const NIGHT_NAMES: Array[String] = [
	"SCENE_NIGHT_01", "SCENE_NIGHT_02", "SCENE_NIGHT_03", "SCENE_NIGHT_04", "SCENE_NIGHT_05",
	"SCENE_NIGHT_06", "SCENE_NIGHT_07", "SCENE_NIGHT_08", "SCENE_NIGHT_09", "SCENE_NIGHT_10",
]
const DESERT_NAMES: Array[String] = [
	"SCENE_DESERT_01", "SCENE_DESERT_02", "SCENE_DESERT_03", "SCENE_DESERT_04", "SCENE_DESERT_05",
	"SCENE_DESERT_06", "SCENE_DESERT_07", "SCENE_DESERT_08", "SCENE_DESERT_09", "SCENE_DESERT_10",
]
const OCEAN_NAMES: Array[String] = [
	"SCENE_OCEAN_01", "SCENE_OCEAN_02", "SCENE_OCEAN_03", "SCENE_OCEAN_04", "SCENE_OCEAN_05",
	"SCENE_OCEAN_06", "SCENE_OCEAN_07", "SCENE_OCEAN_08", "SCENE_OCEAN_09", "SCENE_OCEAN_10",
]
const FOREST_NAMES: Array[String] = [
	"SCENE_FOREST_01", "SCENE_FOREST_02", "SCENE_FOREST_03", "SCENE_FOREST_04", "SCENE_FOREST_05",
	"SCENE_FOREST_06", "SCENE_FOREST_07", "SCENE_FOREST_08", "SCENE_FOREST_09", "SCENE_FOREST_10",
]
const VOLCANO_NAMES: Array[String] = [
	"SCENE_VOLCANO_01", "SCENE_VOLCANO_02", "SCENE_VOLCANO_03", "SCENE_VOLCANO_04", "SCENE_VOLCANO_05",
	"SCENE_VOLCANO_06", "SCENE_VOLCANO_07", "SCENE_VOLCANO_08", "SCENE_VOLCANO_09", "SCENE_VOLCANO_10",
]
## Bosses of the normal scenes, in turn and then repeating. Scene 10 is the great boss.
const DAY_BOSSES: Array[String] = ["nhayvuong", "langvuong", "docvuong", "xavuong", "truvuong"]
const NIGHT_BOSSES: Array[String] = ["thituong", "truonglao", "oannuong"]
const DESERT_BOSSES: Array[String] = ["hatvuong", "giapvuong", "thulao", "ungvuong", "trungmau"]
const OCEAN_BOSSES: Array[String] = ["donvuong", "giaivuong", "suahau", "muclao", "cauvuong"]
const FOREST_BOSSES: Array[String] = ["mocvuong", "covuong", "hoahau", "tienvuong", "daivu"]
const VOLCANO_BOSSES: Array[String] = ["viemho", "luyenkhi", "tatphuong", "hoakylan", "nhamtam"]
const DAY_GIANT := "sonquan"
const NIGHT_GIANT := "quyvuong"
const DESERT_GIANT := "longvuong"
const OCEAN_GIANT := "huyenquy"
const FOREST_GIANT := "kienmoc"
const VOLCANO_GIANT := "hoalong"
## Desert enemies beyond the first three: each scene of chapter 3 adds one more. Later desert chapters have
## them all from the start.
const DESERT_BASIC: Array[String] = ["bocap", "giap", "bohung"]
const DESERT_LATER: Array[String] = ["kenken", "xuongrong", "satrung", "saho"]
## Sea beasts beyond the first three: each scene of chapter 4 adds one more. Later ocean chapters have them all from the start.
const OCEAN_BASIC: Array[String] = ["canoc", "cua", "nhangu"]
const OCEAN_LATER: Array[String] = ["sua", "muc", "cauhon", "haima"]
## Forest peoples beyond the first three: each scene of chapter 5 adds one more. Later old forest chapters
## have them all from the start.
const FOREST_BASIC: Array[String] = ["mocdong", "mocve", "conam"]
const FOREST_LATER: Array[String] = ["hoatien", "xathu", "thaokhoi", "vuchuc"]
## Fire beasts beyond the first three: each scene of chapter 6 adds one more. Later volcano chapters have them all from the start.
const VOLCANO_BASIC: Array[String] = ["hoatich", "nhamnhan", "hoalinh"]
const VOLCANO_LATER: Array[String] = ["viemnguu", "hoanha", "phunham", "cotru"]
## Qi Refining, Foundation, Golden Core, Nascent Soul, Soul Formation, Void Refining, Body Integration, Mahayana, Tribulation.
## When adding a realm at the end, also add its secret realm, pill, demon core and two kinds of herb in alchemy.gd.
const REALMS: Array[String] = ["REALM_1", "REALM_2", "REALM_3", "REALM_4", "REALM_5", "REALM_6", "REALM_7", "REALM_8", "REALM_9"]
## Each realm is 30 levels long. A hero with enough levels who has not broken through stays at Peak and gains no XP.
const LEVELS_PER_REALM := 30
## Qi Refining has 10 layers of 3 levels each. Later realms are split into early, middle and late phases of 10 levels each.
const LEVELS_PER_LAYER := 3
const PHASES: Array[String] = ["REALM_PHASE_1", "REALM_PHASE_2", "REALM_PHASE_3"]
## How much base ATK and HP are multiplied at each normal level, at a level that passes a layer (or phase), and on breakthrough.
const LAYER_GAIN: Array[float] = [1.068, 1.118]
const PHASE_GAIN: Array[float] = [1.0787, 1.14]
const BREAK_GAIN := 2.0
const BAG_SIZE := 40
const MERGE_COUNT := 3
const OFFLINE_CAP_HOURS := 8.0
## Units for showing large numbers. Past the end of this list, two letters are used: aa, ab... (see fmt).
const UNITS: Array[String] = ["K", "M", "B", "T"]
## Highest training rank, and the share of base ATK and HP that each rank adds.
## Each rank costs TRAIN_STEP times the previous one; spirit stones dropped by enemies grow 1.15 times per
## stage, so a steady player reaches the last rank right when farming gear in scene 6-9 to fight the final
## great boss (see tests/campaign.gd).
const MAX_TRAIN := 250
const TRAIN_GAIN := 0.075
const TRAIN_PRICE := 25.0
const TRAIN_STEP := 1.2
## The spirit stone purse holds this many trainings of the hero with the highest training rank, so nobody can
## idle, hoard money and then train it all at once. A new player counts as already having rank PURSE_FLOOR.
const PURSE_TRAINS := 5.0
const PURSE_FLOOR := 20
## How many times enemy HP and ATK grow per stage, per chapter. Gear refined to keep pace with each scene
## grows 11% stronger per stage; enemies growing slightly faster means each chapter demands a higher gear
## rarity than the one before (see tests/campaign.gd).
## Pacing measured with 5 kinds of team at x1 speed: chapter 1 about 3 hours, chapters 2 to 4 about 8 hours
## each, chapter 5 from 6 to 14 hours, chapter 6 from 8 to 30 hours including farming the full last-tier
## Heaven set at 6-9 (usually 65 to 80 boxes, over 90 with bad luck). Carrying every treasure does not change
## this pacing. From chapter 2 on, each normal scene needs 4 to 12 boxes of re-farming the previous scene to
## get through. To make it slower still, raise that chapter's HP_STEP and ATK_STEP by the same amount.
## Chapter 6 alone must keep ATK_STEP low: by 6-8 levels and training ranks have hit their caps, and if
## enemies hit any harder, a team with no one to take the hits gets completely stuck at 6-8 and 6-9 even
## when fully dressed in Heaven gear from the previous scene.
const HP_START := 30.0
const ATK_START := 6.0
const HP_STEP: Array[float] = [1.165, 1.115, 1.117, 1.118, 1.117, 1.126]
const ATK_STEP: Array[float] = [1.143, 1.114, 1.118, 1.1205, 1.1175, 1.074]
## From this level on, each level needs less extra XP.
const SOFT_LEVEL := 60
const SOFT_XP := 1.16

## taken: multiplier on damage received (lower = tougher).
## crit: base critical hit chance (%).
## line: standing order in the team, smaller stands in front. Positions while travelling come from FORMATION.
## front: the farthest position the hero may advance to while fighting.
## melee: when shot by a ranged enemy, may go past front to close in on it.
## Each hero's skills are in skills.gd.
## Enemies stop in front of the first hero, so front + range of those behind must reach where the
## farthest-hitting enemy stops, for every team order (tests/sim_test.gd checks this).
## Only add heroes at the end of the list: the save file records levels in exactly this order.
const HEROES: Array[Dictionary] = [
	{
		"id": "thuan", "name": "HERO_THUAN_NAME", "role": "HERO_THUAN_ROLE",
		"hp": 135.0, "atk": 9.0, "interval": 1.1, "range": 72.0, "taken": 0.6, "crit": 5.0,
		"line": 0, "front": 320.0, "speed": 95.0, "melee": true,
	},
	{
		"id": "kiem", "name": "HERO_KIEM_NAME", "role": "HERO_KIEM_ROLE",
		"hp": 78.0, "atk": 7.0, "interval": 0.62, "range": 230.0, "taken": 1.0, "crit": 5.0,
		"line": 4, "front": 258.0, "speed": 80.0, "melee": false,
	},
	{
		"id": "phap", "name": "HERO_PHAP_NAME", "role": "HERO_PHAP_ROLE",
		"hp": 68.0, "atk": 13.0, "interval": 1.5, "range": 272.0, "taken": 1.0, "crit": 5.0,
		"line": 5, "front": 202.0, "speed": 80.0, "melee": false,
	},
	{
		"id": "anh", "name": "HERO_ANH_NAME", "role": "HERO_ANH_ROLE",
		"hp": 88.0, "atk": 9.0, "interval": 0.75, "range": 110.0, "taken": 0.9, "crit": 20.0,
		"line": 2, "front": 290.0, "speed": 180.0, "melee": true,
	},
	{
		"id": "trieu", "name": "HERO_TRIEU_NAME", "role": "HERO_TRIEU_ROLE",
		"hp": 72.0, "atk": 9.0, "interval": 1.2, "range": 240.0, "taken": 1.0, "crit": 5.0,
		"line": 3, "front": 240.0, "speed": 80.0, "melee": false,
	},
	{
		"id": "quyen", "name": "HERO_QUYEN_NAME", "role": "HERO_QUYEN_ROLE",
		"hp": 128.0, "atk": 11.0, "interval": 0.85, "range": 88.0, "taken": 0.75, "crit": 5.0,
		"line": 1, "front": 305.0, "speed": 145.0, "melee": true,
	},
]
## The body cultivator's Blood Fury, 0 to 100. Losing 1% HP gives BLOOD_HURT points, each normal hit that lands
## gives BLOOD_HIT points. When full, all damage +BLOOD_POWER %. After BLOOD_REST seconds out of combat it
## drops BLOOD_FADE points per second. Being healed does not remove it.
## The body cultivator's moves have no cooldown and trigger on their own: every HEAVY_EVERY normal hits is a
## Mountain Crusher, HP below IRON_BELOW turns on Vajra Body (once per wave), full Blood Fury sets off Hundred
## Fists. The last two moves burn all the Blood Fury: every learned move runs at once, so they must compete for
## one resource to keep the late game from being too strong.
## These numbers and the skill set were measured with all 20 team orders:
## as strong as the middle group of teams.
const BLOOD_HURT := 1.0
const BLOOD_HIT := 3.0
const BLOOD_POWER := 60.0
const BLOOD_REST := 3.0
const BLOOD_FADE := 5.0
const HEAVY_EVERY := 5
const IRON_BELOW := 0.3
const FLURRY_COUNT := 10
## The tattoo changes color from these levels (Sprites.TATTOO).
const BLOOD_STEPS: Array[float] = [20.0, 55.0, 90.0]
## Mountain Crusher pushes normal enemies back this far.
const FIST_PUSH := 45.0
const TEAM_MAX := 3
const DEFAULT_TEAM: Array[int] = [0, 1, 2]
## Positions while travelling, from the first in line to the last.
const FORMATION: Array[float] = [250.0, 188.0, 132.0]
## Resting heroes still learn this share of the XP.
const BENCH_XP := 0.5

## Qing Luan's spirit beasts, summoned in exactly this order. hp / atk multiply the owner's stats.
## stand: closes in on the enemy to this distance before stopping.
const PETS: Dictionary = {
	"linhtru": {"name": "PET_LINHTRU", "hp": 1.0, "atk": 0.3, "interval": 1.6, "range": 76.0, "stand": 44.0, "taken": 0.7, "home": 356.0, "front": 384.0, "speed": 110.0, "scale": 2.1, "fly": 0.0},
	"linhlang": {"name": "PET_LINHLANG", "hp": 0.65, "atk": 0.33, "interval": 1.0, "range": 100.0, "stand": 90.0, "taken": 1.0, "home": 306.0, "front": 338.0, "speed": 140.0, "scale": 1.9, "fly": 0.0},
	"linhbuc": {"name": "PET_LINHBUC", "hp": 0.45, "atk": 0.26, "interval": 0.8, "range": 88.0, "stand": 62.0, "taken": 1.0, "home": 330.0, "front": 360.0, "speed": 150.0, "scale": 2.0, "fly": 60.0},
}

## Boss skills. minion: what it calls in to help, count: how many at a time. How they fight is in battle_sim.gd, _cast_boss.
const BOSS_SKILLS: Dictionary = {
	"taisinh": {"name": "BOSS_SKILL_TAISINH", "text": "BOSS_SKILL_TAISINH_TEXT"},
	"goibay": {"name": "BOSS_SKILL_GOIBAY", "text": "BOSS_SKILL_GOIBAY_TEXT", "minion": "soi", "count": 2},
	"hutmau": {"name": "BOSS_SKILL_HUTMAU", "text": "BOSS_SKILL_HUTMAU_TEXT"},
	"muadoc": {"name": "BOSS_SKILL_MUADOC", "text": "BOSS_SKILL_MUADOC_TEXT"},
	"diachan": {"name": "BOSS_SKILL_DIACHAN", "text": "BOSS_SKILL_DIACHAN_TEXT"},
	"goithi": {"name": "BOSS_SKILL_GOITHI", "text": "BOSS_SKILL_GOITHI_TEXT", "minion": "thi", "count": 1},
	"khoalinh": {"name": "BOSS_SKILL_KHOALINH", "text": "BOSS_SKILL_KHOALINH_TEXT"},
	"oankhoc": {"name": "BOSS_SKILL_OANKHOC", "text": "BOSS_SKILL_OANKHOC_TEXT"},
	"docham": {"name": "BOSS_SKILL_DOCHAM", "text": "BOSS_SKILL_DOCHAM_TEXT"},
	"lannghien": {"name": "BOSS_SKILL_LANNGHIEN", "text": "BOSS_SKILL_LANNGHIEN_TEXT"},
	"vanthu": {"name": "BOSS_SKILL_VANTHU", "text": "BOSS_SKILL_VANTHU_TEXT"},
	"cuongsa": {"name": "BOSS_SKILL_CUONGSA", "text": "BOSS_SKILL_CUONGSA_TEXT"},
	"trungtrieu": {"name": "BOSS_SKILL_TRUNGTRIEU", "text": "BOSS_SKILL_TRUNGTRIEU_TEXT", "minion": "bohung", "count": 3},
	"khihai": {"name": "BOSS_SKILL_KHIHAI", "text": "BOSS_SKILL_KHIHAI_TEXT"},
	"kiemtoa": {"name": "BOSS_SKILL_KIEMTOA", "text": "BOSS_SKILL_KIEMTOA_TEXT"},
	"loiphat": {"name": "BOSS_SKILL_LOIPHAT", "text": "BOSS_SKILL_LOIPHAT_TEXT"},
	"machai": {"name": "BOSS_SKILL_MACHAI", "text": "BOSS_SKILL_MACHAI_TEXT"},
	"dungu": {"name": "BOSS_SKILL_DUNGU", "text": "BOSS_SKILL_DUNGU_TEXT", "minion": "nhangu", "count": 3},
	"sinhsinh": {"name": "BOSS_SKILL_SINHSINH", "text": "BOSS_SKILL_SINHSINH_TEXT"},
	"mehon": {"name": "BOSS_SKILL_MEHON", "text": "BOSS_SKILL_MEHON_TEXT"},
	"mihoac": {"name": "BOSS_SKILL_MIHOAC", "text": "BOSS_SKILL_MIHOAC_TEXT"},
	"truyhon": {"name": "BOSS_SKILL_TRUYHON", "text": "BOSS_SKILL_TRUYHON_TEXT"},
	"gieomam": {"name": "BOSS_SKILL_GIEOMAM", "text": "BOSS_SKILL_GIEOMAM_TEXT", "minion": "mocdong", "count": 2},
	"cuuvi": {"name": "BOSS_SKILL_CUUVI", "text": "BOSS_SKILL_CUUVI_TEXT"},
	"lietdia": {"name": "BOSS_SKILL_LIETDIA", "text": "BOSS_SKILL_LIETDIA_TEXT"},
	"phanvu": {"name": "BOSS_SKILL_PHANVU", "text": "BOSS_SKILL_PHANVU_TEXT"},
	"daphoa": {"name": "BOSS_SKILL_DAPHOA", "text": "BOSS_SKILL_DAPHOA_TEXT"},
	"phuntrao": {"name": "BOSS_SKILL_PHUNTRAO", "text": "BOSS_SKILL_PHUNTRAO_TEXT"},
	# The Sand Sea Dragon King's own move, cast once at half HP.
	"saobao": {"name": "BOSS_SKILL_SAOBAO"},
	# The Sea-Warding Black Tortoise's own move, cast once at half HP.
	"haikhieu": {"name": "BOSS_SKILL_HAIKHIEU"},
	# The Heaven-Piercing World Tree's own move, cast once at half HP.
	"ketqua": {"name": "BOSS_SKILL_KETQUA"},
	# The Infernal Fire Dragon's own move, cast once at half HP.
	"longviem": {"name": "BOSS_SKILL_LONGVIEM"},
	# The moves of the founding masters in the Grounds of Inheritance: exactly the Ultimate that the hero entering comes to learn.
	"kiemvuc": {"name": "SKILL_KIEM_ULT_1_NAME"},
	"tramthien": {"name": "SKILL_KIEM_ULT_2_NAME"},
	"tuongson": {"name": "SKILL_THUAN_ULT_1_NAME"},
	"doannhac": {"name": "SKILL_THUAN_ULT_2_NAME"},
	"hoisinh": {"name": "SKILL_PHAP_ULT_1_NAME"},
	"hoaphung": {"name": "SKILL_PHAP_ULT_2_NAME"},
	"anhquy": {"name": "SKILL_ANH_ULT_1_NAME"},
	"doclien": {"name": "SKILL_ANH_ULT_2_NAME"},
	"chienthe": {"name": "SKILL_QUYEN_ULT_1_NAME"},
	"toaihu": {"name": "SKILL_QUYEN_ULT_2_NAME"},
	"hopthe": {"name": "SKILL_TRIEU_ULT_1_NAME"},
	"mongdiep": {"name": "SKILL_TRIEU_ULT_2_NAME"},
}
## A great boss uses every skill it knows in turn, so its rest between casts is shorter than a normal boss's.
const BOSS_SKILL_CD := 9.0
const GIANT_SKILL_CD := 5.0

## What a boss of the main road does when its health falls to a mark (see BOSS_STAGES). text: how it plays out,
## shown on the Map. How they fight is in battle_sim.gd, _begin_act.
const BOSS_ACTS: Dictionary = {
	"phanthan": {"name": "BOSS_ACT_PHANTHAN", "text": "BOSS_ACT_PHANTHAN_TEXT"},
	"huyetnguyet": {"name": "BOSS_ACT_HUYETNGUYET", "text": "BOSS_ACT_HUYETNGUYET_TEXT"},
	"huyetken": {"name": "BOSS_ACT_HUYETKEN", "text": "BOSS_ACT_HUYETKEN_TEXT"},
	"lotxac": {"name": "BOSS_ACT_LOTXAC", "text": "BOSS_ACT_LOTXAC_TEXT"},
	"xungtran": {"name": "BOSS_ACT_XUNGTRAN", "text": "BOSS_ACT_XUNGTRAN_TEXT"},
	"matranh": {"name": "BOSS_ACT_MATRANH", "text": "BOSS_ACT_MATRANH_TEXT"},
	"hienhinh": {"name": "BOSS_ACT_HIENHINH", "text": "BOSS_ACT_HIENHINH_TEXT"},
	"chienky": {"name": "BOSS_ACT_CHIENKY", "text": "BOSS_ACT_CHIENKY_TEXT"},
	"tamphu": {"name": "BOSS_ACT_TAMPHU", "text": "BOSS_ACT_TAMPHU_TEXT"},
	"oanniem": {"name": "BOSS_ACT_OANNIEM", "text": "BOSS_ACT_OANNIEM_TEXT"},
	"quymon": {"name": "BOSS_ACT_QUYMON", "text": "BOSS_ACT_QUYMON_TEXT"},
	"quyanh": {"name": "BOSS_ACT_QUYANH", "text": "BOSS_ACT_QUYANH_TEXT"},
	"docbao": {"name": "BOSS_ACT_DOCBAO", "text": "BOSS_ACT_DOCBAO_TEXT"},
	"vogiap": {"name": "BOSS_ACT_VOGIAP", "text": "BOSS_ACT_VOGIAP_TEXT"},
	"khaihoa": {"name": "BOSS_ACT_KHAIHOA", "text": "BOSS_ACT_KHAIHOA_TEXT"},
	"bonhao": {"name": "BOSS_ACT_BONHAO", "text": "BOSS_ACT_BONHAO_TEXT"},
	"nuot": {"name": "BOSS_ACT_NUOT", "text": "BOSS_ACT_NUOT_TEXT"},
	"satlong": {"name": "BOSS_ACT_SATLONG", "text": "BOSS_ACT_SATLONG_TEXT"},
	"longcot": {"name": "BOSS_ACT_LONGCOT", "text": "BOSS_ACT_LONGCOT_TEXT"},
	"lienhoan": {"name": "BOSS_ACT_LIENHOAN", "text": "BOSS_ACT_LIENHOAN_TEXT"},
	"songkiem": {"name": "BOSS_ACT_SONGKIEM", "text": "BOSS_ACT_SONGKIEM_TEXT"},
	"tichloi": {"name": "BOSS_ACT_TICHLOI", "text": "BOSS_ACT_TICHLOI_TEXT"},
	"battrao": {"name": "BOSS_ACT_BATTRAO", "text": "BOSS_ACT_BATTRAO_TEXT"},
	"tatden": {"name": "BOSS_ACT_TATDEN", "text": "BOSS_ACT_TATDEN_TEXT"},
	"songthan": {"name": "BOSS_ACT_SONGTHAN", "text": "BOSS_ACT_SONGTHAN_TEXT"},
	"phanthe": {"name": "BOSS_ACT_PHANTHE", "text": "BOSS_ACT_PHANTHE_TEXT"},
	"camre": {"name": "BOSS_ACT_CAMRE", "text": "BOSS_ACT_CAMRE_TEXT"},
	"nammoc": {"name": "BOSS_ACT_NAMMOC", "text": "BOSS_ACT_NAMMOC_TEXT"},
	"khovinh": {"name": "BOSS_ACT_KHOVINH", "text": "BOSS_ACT_KHOVINH_TEXT"},
	"liepan": {"name": "BOSS_ACT_LIEPAN", "text": "BOSS_ACT_LIEPAN_TEXT"},
	"songtru": {"name": "BOSS_ACT_SONGTRU", "text": "BOSS_ACT_SONGTRU_TEXT"},
	"ketqua": {"name": "BOSS_ACT_KETQUA", "text": "BOSS_ACT_KETQUA_TEXT"},
	"khomoc": {"name": "BOSS_ACT_KHOMOC", "text": "BOSS_ACT_KHOMOC_TEXT"},
	"doanvi": {"name": "BOSS_ACT_DOANVI", "text": "BOSS_ACT_DOANVI_TEXT"},
	"toibinh": {"name": "BOSS_ACT_TOIBINH", "text": "BOSS_ACT_TOIBINH_TEXT"},
	"hoadiem": {"name": "BOSS_ACT_HOADIEM", "text": "BOSS_ACT_HOADIEM_TEXT"},
	"phanno": {"name": "BOSS_ACT_PHANNO", "text": "BOSS_ACT_PHANNO_TEXT"},
	"lolo": {"name": "BOSS_ACT_LOLO", "text": "BOSS_ACT_LOLO_TEXT"},
	"longphi": {"name": "BOSS_ACT_LONGPHI", "text": "BOSS_ACT_LONGPHI_TEXT"},
	"nghichlan": {"name": "BOSS_ACT_NGHICHLAN", "text": "BOSS_ACT_NGHICHLAN_TEXT"},
	"longhon": {"name": "BOSS_ACT_LONGHON", "text": "BOSS_ACT_LONGHON_TEXT"},
	"cuongno": {"name": "BOSS_ACT_CUONGNO", "text": "BOSS_ACT_CUONGNO_TEXT"},
}
## Bosses that fight in stages, on the main road and in the tower: in secret realms the same kinds fight plainly.
## hp, atk: multipliers on the numbers in ENEMIES. acts: [% HP left, id], from the top down; 0 = when it should have
## died. Damage past a mark is lost, so even a very strong team sees every stage.
const BOSS_STAGES: Dictionary = {
	"nhayvuong": {"hp": 1.45, "atk": 1.0, "acts": [[50.0, "phanthan"]]},
	"langvuong": {"hp": 1.45, "atk": 1.0, "acts": [[40.0, "huyetnguyet"]]},
	"docvuong": {"hp": 1.5, "atk": 1.0, "acts": [[35.0, "huyetken"]]},
	"xavuong": {"hp": 1.15, "atk": 1.0, "acts": [[0.0, "lotxac"]]},
	"truvuong": {"hp": 1.1, "atk": 1.0, "acts": [[60.0, "xungtran"], [30.0, "xungtran"]]},
	"sonquan": {"hp": 0.9, "atk": 1.0, "acts": [[60.0, "matranh"], [25.0, "hienhinh"]]},
	"thituong": {"hp": 1.0, "atk": 1.0, "acts": [[0.0, "chienky"]]},
	"truonglao": {"hp": 1.05, "atk": 0.95, "acts": [[50.0, "tamphu"]]},
	"oannuong": {"hp": 1.1, "atk": 0.95, "acts": [[50.0, "oanniem"]]},
	"quyvuong": {"hp": 0.8, "atk": 0.95, "acts": [[55.0, "quymon"], [0.0, "quyanh"]]},
	"hatvuong": {"hp": 1.25, "atk": 1.0, "acts": [[50.0, "docbao"]]},
	"giapvuong": {"hp": 1.0, "atk": 1.0, "acts": [[50.0, "vogiap"]]},
	"thulao": {"hp": 1.0, "atk": 0.95, "acts": [[55.0, "khaihoa"]]},
	"ungvuong": {"hp": 1.0, "atk": 1.0, "acts": [[60.0, "bonhao"], [25.0, "bonhao"]]},
	"trungmau": {"hp": 0.95, "atk": 0.95, "acts": [[50.0, "nuot"]]},
	"longvuong": {"hp": 0.85, "atk": 0.95, "acts": [[50.0, "satlong"], [0.0, "longcot"]]},
	"donvuong": {"hp": 1.2, "atk": 1.0, "acts": [[50.0, "lienhoan"]]},
	"giaivuong": {"hp": 0.8, "atk": 0.75, "acts": [[50.0, "songkiem"]]},
	"suahau": {"hp": 1.6, "atk": 0.95, "acts": [[55.0, "tichloi"]]},
	"muclao": {"hp": 1.4, "atk": 1.0, "acts": [[50.0, "battrao"]]},
	"cauvuong": {"hp": 1.35, "atk": 0.95, "acts": [[50.0, "tatden"]]},
	"huyenquy": {"hp": 0.85, "atk": 0.9, "acts": [[70.0, "songthan"], [40.0, "phanthe"]]},
	"mocvuong": {"hp": 1.6, "atk": 1.15, "acts": [[50.0, "camre"], [25.0, "camre"]]},
	"covuong": {"hp": 1.2, "atk": 1.1, "acts": [[0.0, "nammoc"]]},
	"hoahau": {"hp": 1.55, "atk": 1.05, "acts": [[60.0, "khovinh"]]},
	"tienvuong": {"hp": 1.5, "atk": 1.05, "acts": [[55.0, "liepan"]]},
	"daivu": {"hp": 1.3, "atk": 1.1, "acts": [[60.0, "songtru"], [25.0, "songtru"]]},
	"kienmoc": {"hp": 0.8, "atk": 0.92, "acts": [[50.0, "ketqua"], [0.0, "khomoc"]]},
	"viemho": {"hp": 0.85, "atk": 0.95, "acts": [[0.0, "doanvi"], [0.0, "doanvi"]]},
	"luyenkhi": {"hp": 1.2, "atk": 1.1, "acts": [[60.0, "toibinh"], [30.0, "toibinh"]]},
	"tatphuong": {"hp": 1.45, "atk": 1.1, "acts": [[50.0, "hoadiem"]]},
	"hoakylan": {"hp": 1.2, "atk": 1.1, "acts": [[60.0, "phanno"]]},
	"nhamtam": {"hp": 1.15, "atk": 1.1, "acts": [[40.0, "lolo"]]},
	"hoalong": {"hp": 0.6, "atk": 0.95, "acts": [[70.0, "longphi"], [40.0, "nghichlan"], [0.0, "longhon"]]},
}
## A scene boss met again later in its chapter also goes berserk at this % HP: attack speed and damage, in %.
const FURY_AT := 20.0
## Met a third time, it goes berserk at this % HP instead, and its other marks come this many points of % HP sooner.
const FURY_AT_THIRD := 35.0
const THIRD_SOONER := 15.0
const FURY_HASTE := 25.0
const FURY_POWER := 15.0
## A boss changing stage stands still this many seconds and cannot be hurt.
const TURN_TIME := 1.0
## Scene bosses that fight in stages cast sooner: seconds before the first skill, then between skills.
const STAGED_FIRST_CD := 3.5
const STAGED_SKILL_CD := 7.0
## Splitting Body: small slimes, % of the boss's max HP each carries away, seconds before the survivors crawl back,
## and their attack compared to the boss's.
const SPLIT_COUNT := 2
const SPLIT_SHARE := 12.0
const SPLIT_TIME := 8.0
const SPLIT_ATK := 0.3
## Blood Moon: attack speed, and damage for each living wolf up to this many, in %.
const MOON_HASTE := 30.0
const MOON_POWER := 10.0
const MOON_WOLVES := 3
## Blood Cocoon: seconds, shell in % of max HP, stun when broken in time, otherwise % HP healed.
const COCOON_TIME := 5.0
const COCOON_SHELL := 10.0
const COCOON_DAZE := 3.0
const COCOON_HEAL := 20.0
## Shedding: % HP it crawls out with, and attack speed gained.
const SHED_HP := 25.0
const SHED_HASTE := 25.0
## Frenzied Charge: pawing the ground, % of ATK, knockback, stun, then out of breath for this long, taking this %
## more damage.
const RUSH_PAW := 1.5
const RUSH_HIT := 90.0
const RUSH_PUSH := 30.0
const RUSH_STUN := 0.8
const RUSH_PANT := 3.0
const RUSH_WEAK := 30.0
## Tiger's Thralls: ghosts, HP in % of the boss's, attack compared to the boss's, longest time the tiger stays in the
## mist, then the pounce: % of ATK and stun.
const THRALL_COUNT := 3
const THRALL_HP := 4.0
const THRALL_ATK := 0.25
const MIST_TIME := 8.0
const POUNCE_HIT := 150.0
const POUNCE_STUN := 1.0
## The Mountain Lord Rises: attack speed and damage, in %.
const RISE_HASTE := 30.0
const RISE_POWER := 20.0
## Deathless Banner: its HP in % of the boss's, seconds the general kneels, % HP he stands up with.
const BANNER_HP := 8.0
const KNEEL_TIME := 5.0
const KNEEL_HP := 35.0
## Three Wards: how many, % damage each takes off, and the stun when the last one falls.
const WARD_COUNT := 3
const WARD_GUARD := 20.0
const WARD_DAZE := 3.0
## Grudge: seconds between marks, seconds until it bursts, the health below which it does, % max HP lost and healed.
const GRUDGE_EVERY := 10.0
const GRUDGE_TIME := 5.0
const GRUDGE_BELOW := 60.0
const GRUDGE_HIT := 25.0
const GRUDGE_HEAL := 5.0
## Ghost Gate: its HP in % of the boss's, seconds between ghosts, most enemies on the field for one more to come out.
const GATE_HP := 8.0
const GATE_EVERY := 4.0
const GATE_CROWD := 6
## Demon Shade: % HP it rises with, attack speed, and the share of a blow that also lands on a second target, in %.
const SHADE_HP := 30.0
const SHADE_HASTE := 15.0
const SHADE_SECOND := 70.0
## Venom Burst: seconds between bursts and % of ATK for each layer of poison.
const VENOM_BURST_EVERY := 9.0
const VENOM_BURST_HIT := 25.0
## Broken Armor: while whole it takes this % less damage; when it bursts every hero is hit for this % of ATK; bare, it
## takes this % more damage, attacks this % faster and rests this many seconds between rolls.
const PLATE_GUARD := 30.0
const PLATE_SHARDS := 60.0
const PLATE_WEAK := 25.0
const PLATE_HASTE := 50.0
const PLATE_SKILL_CD := 4.5
## Desert Bloom: flowers, % HP each heals per second, and direct hits to knock one off.
const BLOOM_COUNT := 3
const BLOOM_HEAL := 1.0
const BLOOM_HITS := 8
## Skyfall: seconds up in the air, % HP of damage from afar that brings it down, stun then; otherwise the dive: % of
## ATK and stun.
const SOAR_TIME := 3.0
const SOAR_DROP := 4.0
const SOAR_DAZE := 3.0
const SOAR_HIT := 160.0
const SOAR_STUN := 0.8
## Swallow: seconds between meals, longest time inside, % max HP lost per second, % HP of damage that sets them free.
const SWALLOW_EVERY := 14.0
const SWALLOW_TIME := 4.0
const SWALLOW_DRAIN := 6.0
const SWALLOW_FREE := 5.0
## The dragon of the sand sea dives during its storm: seconds under the sand, then % of ATK and stun as it comes up.
const DIVE_TIME := 1.6
const DIVE_HIT := 120.0
const DIVE_STUN := 0.8
## Dragon Bones: % HP they rise with, damage gained, and % HP they lose by themselves every second.
const BONES_HP := 30.0
const BONES_POWER := 35.0
const BONES_DECAY := 2.0
## Chained Blasts: how many swells in a row at most, how much stronger each is than the last, stun when one is broken.
const CHAIN_MAX := 3
const CHAIN_GROWTH := 40.0
const CHAIN_DAZE := 3.0
## Twin Claws: heroes held, longest time, % HP of damage that opens the claws, and how long the shell stays off then.
const CLAMP_COUNT := 2
const CLAMP_TIME := 4.0
const CLAMP_FREE := 4.0
const CLAMP_BARE := 4.0
## Gathering Thunder: direct hits to charge it fully, % of ATK on the first hero and % kept at each leap, then how long
## it is drained and how much more damage it takes.
const THUNDER_HITS := 15
const THUNDER_HIT := 80.0
const THUNDER_KEEP := 75.0
const THUNDER_REST := 4.0
const THUNDER_WEAK := 30.0
## Eight Arms: each arm's HP in % of the boss's, longest time it holds on, and % of ATK it squeezes for per second.
const ARM_HP := 3.0
const ARM_TIME := 6.0
const ARM_CRUSH := 15.0
## Lights Out: seconds between lures, longest walk, walking pace, bite in % of ATK, % HP of damage that breaks the lamp
## and the stun then.
const LURE_EVERY := 12.0
const LURE_TIME := 6.0
const LURE_PACE := 62.0
const LURE_BITE := 180.0
const LURE_BREAK := 4.0
const LURE_DAZE := 1.5
## Turtle and Snake Part: the snake's HP and attack compared to the turtle's, and % damage the turtle's shell stops
## for as long as the snake lives.
const SNAKE_HP := 15.0
const SNAKE_ATK := 0.45
const SHELL_COVER := 50.0
## Taking Root: seconds, % HP healed per second, % HP of damage that tears it out, and the stun then.
const ROOT_TIME := 6.0
const ROOT_HEAL := 2.0
const ROOT_BREAK := 7.0
const ROOT_DAZE := 3.0
## Mother Mushroom: small mushrooms, HP of each in % of the boss's, their attack, seconds they have, and % HP the
## boss comes back with for each one left.
const SPORE_COUNT := 4
const SPORE_HP := 4.0
const SPORE_ATK := 0.2
const SPORE_TIME := 7.0
const SPORE_BACK := 12.0
## Bloom and Wither: seconds each season lasts, % HP healed per second in bloom, % more damage dealt when withered.
const SEASON_TIME := 7.0
const SEASON_HEAL := 1.0
const SEASON_POWER := 40.0
## Hunter's Mark: seconds between marks, seconds to the arrow, % of ATK; the hero in front takes it instead, at this %,
## while above this % HP.
const HUNT_EVERY := 11.0
const HUNT_TIME := 4.0
const HUNT_HIT := 220.0
const HUNT_BLOCK := 50.0
const HUNT_BLOCK_ABOVE := 50.0
## Ancestor Totems: HP of each in % of the boss's, % HP one heals per second, % damage the other adds, and % damage
## stopped while any stands.
const TOTEM_HP := 5.0
const TOTEM_HEAL := 1.5
const TOTEM_POWER := 30.0
const TOTEM_COVER := 25.0
## Spring From Dead Wood: the heart's HP in % of the tree's, seconds it lies bare, % HP the tree comes back with, and
## % of ATK its roots lash everyone for.
const HEART_HP := 8.0
const HEART_TIME := 6.0
const HEART_BACK := 30.0
const HEART_LASH := 80.0
## Severed Tails: % HP the fox comes back with, tails burned each time, and how much heavier all its fireballs
## together get each time, in %.
const TAILS_HP := 20.0
const TAILS_LOST := 3
const TAILS_FORCE := 15.0
## Tempering: longest time at the anvil, seconds for each heat, % damage gained for each, % HP of damage that stops it.
const FORGE_TIME := 5.0
const FORGE_EVERY := 1.6
const FORGE_POWER := 12.0
const FORGE_STOP := 5.0
## Fire Omen: seconds until the sky falls, % of ATK, and seconds it is put off for every this many % HP lost.
const OMEN_TIME := 12.0
const OMEN_HIT := 130.0
const OMEN_DELAY := 4.0
const OMEN_STEP := 5.0
## Wrath of the Qilin: seconds for each flame, % attack speed for each, at most this many, and flames lost to a stun.
const WRATH_EVERY := 4.0
const WRATH_HASTE := 10.0
const WRATH_MAX := 5
const WRATH_LOST := 2
## Bare Core: % more damage taken; % max HP the heat drains from everyone per second, and how much more every this
## many seconds.
const CORE_WEAK := 35.0
const CORE_DRAIN := 1.0
const CORE_RISE := 0.5
const CORE_EVERY := 5.0
## Dragon Flight: passes over the field, seconds for each, % of ATK, then the fire strip left behind: % of ATK, time.
const FLIGHT_PASSES := 3
const FLIGHT_TIME := 1.5
const FLIGHT_HIT := 35.0
const FLIGHT_BURN := 10.0
const FLIGHT_BURN_TIME := 3.0
## At 6-10 the flight sets the dragon's lair on fire: everyone loses this % of max HP every second until the battle is
## over, and LAIR_RISE more every LAIR_EVERY seconds. Gear does not help against it, only healing does: a team that
## cannot heal is not meant to pass, and one that heals still has to be strong enough to finish in time.
const LAIR_BURN := 4.0
const LAIR_RISE := 0.6
const LAIR_EVERY := 10.0
## Reverse Scale: % HP of damage while it inhales that chokes the breath, down to this %.
const SCALE_BREAK := 6.0
const SCALE_LEFT := 50.0
## Dragon Soul: % HP it rises with. Over and over it draws breath, breathes blue fire (pulses, seconds between them, % of
## ATK each), rests, dives through the whole team and back (seconds, % of ATK) and rests again; and all of it gets this %
## stronger every this many seconds.
const SOUL_HP := 20.0
const SOUL_DRAW := 0.7
const SOUL_PUFFS := 6
const SOUL_TICK := 0.4
const SOUL_HIT := 10.0
const SOUL_REST := 0.6
const SOUL_DIVE := 1.6
const SOUL_DIVE_HIT := 34.0
const SOUL_RISE := 10.0
const SOUL_EVERY := 5.0
## HP and attack of ordinary enemies on the main road, chapter by chapter: where bosses got harder the way there got
## easier, so that a chapter still takes as long.
const ROAD_EASE: Array[float] = [1.0, 1.0, 1.0, 0.94, 0.91, 0.94]

## skill: a normal boss has one skill of its own; a great boss (giant) reuses the skills of the bosses before it.
## shot: the style of the boss's normal attack.
## Every scene's boss has its own sprite and an attack pose (boss_art.gd for chapters 1 to 5, volcano_art.gd for chapter 6).
const ENEMIES: Dictionary = {
	"slime": {"name": "ENEMY_SLIME", "hp": 1.0, "atk": 1.0, "interval": 1.4, "range": 28.0, "speed": 46.0, "scale": 3.0, "fly": 0.0, "backline": false},
	"soi": {"name": "ENEMY_SOI", "hp": 0.85, "atk": 1.05, "interval": 1.2, "range": 30.0, "speed": 58.0, "scale": 2.3, "fly": 0.0, "backline": false},
	"doi": {"name": "ENEMY_DOI", "hp": 0.55, "atk": 0.8, "interval": 1.0, "range": 26.0, "speed": 78.0, "scale": 2.6, "fly": 26.0, "backline": true},
	"ran": {"name": "ENEMY_RAN", "hp": 0.8, "atk": 1.1, "interval": 2.0, "range": 130.0, "speed": 38.0, "scale": 2.8, "fly": 0.0, "backline": false},
	"heo": {"name": "ENEMY_HEO", "hp": 1.9, "atk": 0.9, "interval": 1.8, "range": 30.0, "speed": 32.0, "scale": 2.8, "fly": 0.0, "backline": false},
	"nhayvuong": {"name": "ENEMY_NHAYVUONG", "hp": 12.0, "atk": 2.2, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.3, "fly": 0.0, "backline": false, "skill": "taisinh", "shot": "claw", "beat": 2.5, "idle": true},
	"langvuong": {"name": "ENEMY_LANGVUONG", "hp": 13.0, "atk": 2.3, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.2, "fly": 0.0, "backline": false, "skill": "goibay", "shot": "claw"},
	"docvuong": {"name": "ENEMY_DOCVUONG", "hp": 11.5, "atk": 2.2, "interval": 1.7, "range": 70.0, "speed": 34.0, "scale": 2.0, "fly": 24.0, "backline": false, "skill": "hutmau", "shot": "claw", "beat": 4.0},
	"xavuong": {"name": "ENEMY_XAVUONG", "hp": 12.5, "atk": 2.3, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.2, "fly": 0.0, "backline": false, "skill": "muadoc", "shot": "venom", "beat": 2.0, "idle": true, "muzzle": [-26.0, 62.0]},
	"truvuong": {"name": "ENEMY_TRUVUONG", "hp": 14.0, "atk": 2.3, "interval": 2.0, "range": 70.0, "speed": 28.0, "scale": 2.3, "fly": 0.0, "backline": false, "skill": "diachan", "shot": "claw"},
	# Remnant souls of founding masters, met only in the Grounds of Inheritance. mirror: the sprite faces right like the cultivators.
	"kiemto": {"name": "ENEMY_KIEMTO", "hp": 1.0, "atk": 1.0, "interval": 1.3, "range": 190.0, "speed": 34.0, "scale": 4.0, "fly": 8.0, "beat": 1.0, "backline": false, "shot": "sword", "mirror": true},
	"thachto": {"name": "ENEMY_THACHTO", "hp": 1.0, "atk": 1.0, "interval": 1.6, "range": 60.0, "speed": 40.0, "scale": 4.0, "fly": 0.0, "backline": false, "shot": "claw", "mirror": true},
	"duocto": {"name": "ENEMY_DUOCTO", "hp": 1.0, "atk": 1.0, "interval": 1.5, "range": 190.0, "speed": 34.0, "scale": 4.0, "fly": 8.0, "beat": 2.0, "backline": false, "shot": "spell", "mirror": true},
	"anhto": {"name": "ENEMY_ANHTO", "hp": 1.0, "atk": 1.0, "interval": 1.0, "range": 60.0, "speed": 60.0, "scale": 4.0, "fly": 0.0, "backline": false, "shot": "cut", "mirror": true},
	"thuto": {"name": "ENEMY_THUTO", "hp": 1.0, "atk": 1.0, "interval": 1.4, "range": 170.0, "speed": 34.0, "scale": 4.0, "fly": 0.0, "backline": false, "shot": "spirit", "mirror": true},
	"quyento": {"name": "ENEMY_QUYENTO", "hp": 1.0, "atk": 1.0, "interval": 1.1, "range": 60.0, "speed": 52.0, "scale": 4.0, "fly": 0.0, "backline": false, "shot": "fist", "mirror": true},
	# The Beastcaller Sage's giant beast, same sprite as Qing Luan's fused spirit beast.
	"cuthu": {"name": "SKILL_TRIEU_ULT_1_NAME", "hp": 1.0, "atk": 1.0, "interval": 1.4, "range": 50.0, "speed": 90.0, "scale": 2.4, "fly": 0.0, "backline": false},
	# Called up only by the stages of a boss; their HP and attack come from the boss.
	"nhaycon": {"name": "ENEMY_NHAYCON", "hp": 1.0, "atk": 1.0, "interval": 1.4, "range": 28.0, "speed": 52.0, "scale": 2.3, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true},
	"matranh": {"name": "ENEMY_MATRANH", "hp": 1.0, "atk": 1.0, "interval": 1.5, "range": 30.0, "speed": 46.0, "scale": 2.3, "fly": 8.0, "backline": false, "beat": 3.0, "idle": true},
	# still: never moves nor attacks. gate: ghosts come out of it.
	"chienky": {"name": "ENEMY_CHIENKY", "hp": 1.0, "atk": 0.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "scale": 2.3, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true, "still": true},
	"quymon": {"name": "ENEMY_QUYMON", "hp": 1.0, "atk": 0.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "scale": 1.6, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true, "still": true, "gate": true},
	# coil: holds one hero. totem: helps the boss that planted it.
	"xuctu": {"name": "ENEMY_XUCTU", "hp": 1.0, "atk": 0.0, "scale": 2.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true, "still": true, "coil": true},
	"trusinh": {"name": "ENEMY_TRUSINH", "hp": 1.0, "atk": 0.0, "scale": 2.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true, "still": true},
	"truchien": {"name": "ENEMY_TRUCHIEN", "hp": 1.0, "atk": 0.0, "scale": 2.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true, "still": true},
	"moctam": {"name": "ENEMY_MOCTAM", "hp": 1.0, "atk": 0.0, "scale": 2.3, "interval": 9.0, "range": 0.0, "speed": 0.0, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true, "still": true},
	"huyenxa": {"name": "ENEMY_HUYENXA", "hp": 1.0, "atk": 1.0, "interval": 1.5, "range": 46.0, "speed": 44.0, "scale": 2.1, "fly": 0.0, "backline": false, "beat": 3.0, "idle": true},
	"namcon": {"name": "ENEMY_NAMCON", "hp": 1.0, "atk": 1.0, "interval": 1.4, "range": 26.0, "speed": 40.0, "scale": 2.0, "fly": 0.0, "backline": false, "beat": 4.0, "idle": true},
	"sonquan": {"name": "ENEMY_SONQUAN", "hp": 26.0, "atk": 2.9, "interval": 1.8, "range": 70.0, "speed": 30.0, "scale": 2.3, "fly": 0.0, "backline": false, "giant": true, "shot": "claw", "beat": 2.0, "idle": true},
	"thi": {"name": "ENEMY_THI", "hp": 1.9, "atk": 1.0, "interval": 1.7, "range": 30.0, "speed": 32.0, "scale": 3.0, "fly": 0.0, "backline": false},
	"matu": {"name": "ENEMY_MATU", "hp": 0.9, "atk": 1.2, "interval": 2.0, "range": 130.0, "speed": 38.0, "scale": 3.0, "fly": 0.0, "backline": false},
	"oan": {"name": "ENEMY_OAN", "hp": 0.6, "atk": 0.85, "interval": 1.0, "range": 26.0, "speed": 74.0, "scale": 2.8, "fly": 22.0, "backline": true},
	"thituong": {"name": "ENEMY_THITUONG", "hp": 14.0, "atk": 2.4, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.1, "fly": 0.0, "backline": false, "skill": "goithi", "shot": "claw", "beat": 1.5, "idle": true},
	"truonglao": {"name": "ENEMY_TRUONGLAO", "hp": 12.5, "atk": 2.4, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.1, "fly": 0.0, "backline": false, "skill": "khoalinh", "shot": "hex", "beat": 1.5, "idle": true, "muzzle": [-34.0, 62.0]},
	"oannuong": {"name": "ENEMY_OANNUONG", "hp": 12.0, "atk": 2.3, "interval": 1.7, "range": 70.0, "speed": 34.0, "scale": 2.0, "fly": 18.0, "backline": false, "skill": "oankhoc", "shot": "claw", "beat": 2.5},
	"quyvuong": {"name": "ENEMY_QUYVUONG", "hp": 27.0, "atk": 3.0, "interval": 1.8, "range": 70.0, "speed": 30.0, "scale": 2.3, "fly": 0.0, "backline": false, "giant": true, "shot": "claw", "beat": 2.0, "idle": true},
	# --- Desert chapter: each kind has its own role ---
	# venom: each hit adds a poison layer, each layer drains this % of its ATK per second.
	# curl: below half HP, curls up once and takes this % less damage.
	# roll: rolls into battle curled up, gets ahead of the whole pack, then uncurls to attack.
	# pack: travels in a pack of this many. solo: only one per wave.
	# finish: deals this % extra to a hero below 40% HP.
	# spikes: reflects this % of melee damage. bolt: projectile style of ranged normal enemies.
	# burrow: dives under the sand to the last hero in line, bites this many times, then dives again.
	# mend: every few seconds heals the most badly hurt enemy by this % HP.
	"bocap": {"name": "ENEMY_BOCAP", "hp": 0.8, "atk": 0.7, "interval": 1.3, "range": 30.0, "speed": 52.0, "scale": 2.4, "fly": 0.0, "backline": false, "venom": 15.0},
	"giap": {"name": "ENEMY_GIAP", "hp": 1.7, "atk": 0.7, "interval": 1.8, "range": 30.0, "speed": 30.0, "scale": 2.5, "fly": 0.0, "backline": false, "curl": 60.0, "roll": true},
	"bohung": {"name": "ENEMY_BOHUNG", "hp": 0.3, "atk": 0.25, "interval": 1.0, "range": 24.0, "speed": 70.0, "scale": 2.0, "fly": 0.0, "backline": false, "pack": 3},
	"kenken": {"name": "ENEMY_KENKEN", "hp": 0.55, "atk": 0.7, "interval": 1.0, "range": 26.0, "speed": 76.0, "scale": 2.4, "fly": 30.0, "backline": true, "finish": 50.0},
	"xuongrong": {"name": "ENEMY_XUONGRONG", "hp": 0.9, "atk": 1.0, "interval": 2.0, "range": 130.0, "speed": 34.0, "scale": 2.6, "fly": 0.0, "backline": false, "spikes": 15.0, "bolt": "thorn"},
	"satrung": {"name": "ENEMY_SATRUNG", "hp": 0.7, "atk": 1.0, "interval": 1.3, "range": 28.0, "speed": 60.0, "scale": 2.6, "fly": 0.0, "backline": false, "burrow": 3},
	"saho": {"name": "ENEMY_SAHO", "hp": 0.7, "atk": 0.5, "interval": 2.0, "range": 130.0, "speed": 40.0, "scale": 2.4, "fly": 0.0, "backline": false, "mend": 12.0, "bolt": "ember", "solo": true},
	"hatvuong": {"name": "ENEMY_HATVUONG", "hp": 12.0, "atk": 2.4, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.2, "fly": 0.0, "backline": false, "skill": "docham", "shot": "claw", "venom": 8.0, "beat": 3.0, "idle": true},
	"giapvuong": {"name": "ENEMY_GIAPVUONG", "hp": 14.0, "atk": 2.2, "interval": 2.0, "range": 70.0, "speed": 28.0, "scale": 2.2, "fly": 0.0, "backline": false, "skill": "lannghien", "shot": "claw", "roll": true, "beat": 2.0, "idle": true},
	"thulao": {"name": "ENEMY_THULAO", "hp": 12.5, "atk": 2.3, "interval": 1.9, "range": 130.0, "speed": 30.0, "scale": 2.1, "fly": 0.0, "backline": false, "skill": "vanthu", "shot": "thorn", "beat": 1.5, "idle": true, "muzzle": [-20.0, 52.0]},
	"ungvuong": {"name": "ENEMY_UNGVUONG", "hp": 11.5, "atk": 2.3, "interval": 1.7, "range": 70.0, "speed": 34.0, "scale": 2.0, "fly": 26.0, "backline": false, "skill": "cuongsa", "shot": "claw", "beat": 4.0},
	"trungmau": {"name": "ENEMY_TRUNGMAU", "hp": 13.0, "atk": 2.3, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.1, "fly": 0.0, "backline": false, "skill": "trungtrieu", "shot": "claw", "beat": 2.0, "idle": true},
	# rage: own move, cast once at half HP.
	"longvuong": {"name": "ENEMY_LONGVUONG", "hp": 27.0, "atk": 3.0, "interval": 1.8, "range": 70.0, "speed": 30.0, "scale": 2.3, "fly": 0.0, "backline": false, "giant": true, "shot": "claw", "rage": "saobao", "beat": 2.0, "idle": true},
	# --- Ocean chapter: each kind has its own role ---
	# blast: explodes on death, dealing this % of its ATK to heroes standing nearby.
	# shell: hard shell blocks this % of ranged attack damage.
	# avenge: when one of the school dies, the rest attack this % faster.
	# numb: its hits numb, the hero hit attacks this % slower.
	# ink: its hits leave ink, the hero hit deals this % less damage.
	# hook: every this many seconds, drags the last hero in line in front of it.
	# beat: swim animation frames per second, used only for drawing.
	# bubble: every few seconds covers the front enemy with a bubble worth this % of that enemy's HP.
	"canoc": {"name": "ENEMY_CANOC", "hp": 0.8, "atk": 0.75, "interval": 1.3, "range": 28.0, "speed": 50.0, "scale": 2.6, "fly": 10.0, "backline": false, "blast": 150.0, "beat": 4.0},
	"cua": {"name": "ENEMY_CUA", "hp": 1.4, "atk": 0.8, "interval": 1.7, "range": 30.0, "speed": 30.0, "scale": 2.6, "fly": 0.0, "backline": false, "shell": 40.0},
	"nhangu": {"name": "ENEMY_NHANGU", "hp": 0.35, "atk": 0.3, "interval": 0.9, "range": 24.0, "speed": 74.0, "scale": 2.2, "fly": 12.0, "backline": false, "pack": 3, "avenge": 40.0, "beat": 6.0},
	"sua": {"name": "ENEMY_SUA", "hp": 0.55, "atk": 0.65, "interval": 1.2, "range": 26.0, "speed": 60.0, "scale": 2.4, "fly": 30.0, "backline": true, "numb": 25.0, "beat": 2.5},
	"muc": {"name": "ENEMY_MUC", "hp": 0.85, "atk": 0.9, "interval": 2.0, "range": 130.0, "speed": 36.0, "scale": 2.5, "fly": 10.0, "backline": false, "ink": 20.0, "bolt": "ink", "beat": 3.0},
	"cauhon": {"name": "ENEMY_CAUHON", "hp": 0.9, "atk": 0.9, "interval": 1.5, "range": 30.0, "speed": 44.0, "scale": 2.4, "fly": 8.0, "backline": false, "hook": 7.0, "solo": true, "beat": 4.0},
	"haima": {"name": "ENEMY_HAIMA", "hp": 0.7, "atk": 0.5, "interval": 2.0, "range": 130.0, "speed": 40.0, "scale": 2.3, "fly": 10.0, "backline": false, "bubble": 25.0, "bolt": "bubble", "solo": true, "beat": 4.0},
	"donvuong": {"name": "ENEMY_DONVUONG", "hp": 12.0, "atk": 2.3, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.0, "fly": 10.0, "backline": false, "skill": "khihai", "shot": "claw", "beat": 3.0},
	"giaivuong": {"name": "ENEMY_GIAIVUONG", "hp": 14.0, "atk": 2.2, "interval": 2.0, "range": 70.0, "speed": 28.0, "scale": 2.2, "fly": 0.0, "backline": false, "skill": "kiemtoa", "shot": "claw", "shell": 25.0, "beat": 2.5, "idle": true},
	"suahau": {"name": "ENEMY_SUAHAU", "hp": 11.5, "atk": 2.3, "interval": 1.7, "range": 70.0, "speed": 34.0, "scale": 1.9, "fly": 24.0, "backline": false, "skill": "loiphat", "shot": "spark", "numb": 15.0, "beat": 2.5, "muzzle": [-34.0, 34.0]},
	"muclao": {"name": "ENEMY_MUCLAO", "hp": 12.0, "atk": 2.3, "interval": 1.9, "range": 130.0, "speed": 30.0, "scale": 2.1, "fly": 8.0, "backline": false, "skill": "machai", "shot": "ink", "ink": 12.0, "beat": 2.5, "muzzle": [-38.0, 48.0]},
	"cauvuong": {"name": "ENEMY_CAUVUONG", "hp": 12.0, "atk": 2.3, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.1, "fly": 8.0, "backline": false, "skill": "dungu", "shot": "claw", "hook": 9.0, "beat": 3.0},
	"huyenquy": {"name": "ENEMY_HUYENQUY", "hp": 27.0, "atk": 3.0, "interval": 1.8, "range": 70.0, "speed": 30.0, "scale": 2.3, "fly": 0.0, "backline": false, "giant": true, "shot": "claw", "rage": "haikhieu", "beat": 2.0, "idle": true},
	# --- Old forest chapter: the forest peoples (wood, fungus, flower, wood elf, shaman), each kind with a role ---
	# grow: every few seconds grows bigger, ATK up by this % of the starting value (stacks up to GROW_MAX times).
	# bark: bark subtracts from every direct hit a flat amount equal to this % of the HP of a normal one of its kind.
	# split: on death splits into this many small Sporefolk.
	# sap: each hit slows the cooldown of the hit hero's skills by this many extra seconds.
	# camo: after shooting, slips into the foliage for this many seconds; while hidden, the team targets it only
	# when no other enemy is left.
	# taunt: every this many seconds forces the whole team to turn and attack it for a while.
	# seed: every few seconds plants a seed on the front enemy; when that one dies it rises once with this % HP.
	# ripen: the spirit fruit ripens after this many seconds if not destroyed; fruit: when ripe, the mother tree gains this % ATK.
	"mocdong": {"name": "ENEMY_MOCDONG", "hp": 0.9, "atk": 0.8, "interval": 1.3, "range": 28.0, "speed": 50.0, "scale": 2.3, "fly": 0.0, "backline": false, "grow": 12.0},
	"mocve": {"name": "ENEMY_MOCVE", "hp": 1.3, "atk": 0.8, "interval": 1.8, "range": 30.0, "speed": 30.0, "scale": 2.5, "fly": 0.0, "backline": false, "bark": 0.8},
	"conam": {"name": "ENEMY_CONAM", "hp": 0.7, "atk": 0.7, "interval": 1.2, "range": 26.0, "speed": 56.0, "scale": 2.3, "fly": 0.0, "backline": false, "split": 2},
	"hoatien": {"name": "ENEMY_HOATIEN", "hp": 0.5, "atk": 0.6, "interval": 1.1, "range": 26.0, "speed": 70.0, "scale": 2.3, "fly": 30.0, "backline": true, "sap": 1.0, "beat": 6.0},
	"xathu": {"name": "ENEMY_XATHU", "hp": 0.75, "atk": 1.0, "interval": 2.4, "range": 130.0, "speed": 40.0, "scale": 2.4, "fly": 0.0, "backline": false, "camo": 1.6, "bolt": "arrow"},
	"thaokhoi": {"name": "ENEMY_THAOKHOI", "hp": 1.5, "atk": 0.4, "interval": 1.8, "range": 30.0, "speed": 36.0, "scale": 2.4, "fly": 0.0, "backline": false, "taunt": 8.0, "solo": true, "beat": 5.0},
	"vuchuc": {"name": "ENEMY_VUCHUC", "hp": 0.7, "atk": 0.5, "interval": 2.0, "range": 130.0, "speed": 40.0, "scale": 2.4, "fly": 0.0, "backline": false, "seed": 30.0, "bolt": "leaf", "solo": true},
	"mocvuong": {"name": "ENEMY_MOCVUONG", "hp": 12.0, "atk": 2.2, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.1, "fly": 0.0, "backline": false, "skill": "sinhsinh", "shot": "claw", "beat": 1.5, "idle": true},
	"covuong": {"name": "ENEMY_COVUONG", "hp": 13.0, "atk": 2.3, "interval": 1.9, "range": 70.0, "speed": 30.0, "scale": 2.0, "fly": 0.0, "backline": false, "skill": "mehon", "shot": "claw", "split": 2, "beat": 1.5, "idle": true},
	"hoahau": {"name": "ENEMY_HOAHAU", "hp": 11.5, "atk": 2.3, "interval": 1.7, "range": 70.0, "speed": 34.0, "scale": 1.9, "fly": 22.0, "backline": false, "skill": "mihoac", "shot": "claw", "sap": 0.5, "beat": 5.0},
	"tienvuong": {"name": "ENEMY_TIENVUONG", "hp": 12.0, "atk": 2.4, "interval": 1.9, "range": 130.0, "speed": 30.0, "scale": 2.0, "fly": 0.0, "backline": false, "skill": "truyhon", "shot": "arrow", "muzzle": [-46.0, 66.0]},
	"daivu": {"name": "ENEMY_DAIVU", "hp": 11.0, "atk": 2.3, "interval": 1.9, "range": 130.0, "speed": 30.0, "scale": 1.9, "fly": 0.0, "backline": false, "skill": "gieomam", "shot": "leaf", "beat": 1.5, "idle": true, "muzzle": [-36.0, 66.0]},
	"kienmoc": {"name": "ENEMY_KIENMOC", "hp": 27.0, "atk": 3.0, "interval": 1.8, "range": 70.0, "speed": 30.0, "scale": 2.3, "fly": 0.0, "backline": false, "giant": true, "shot": "claw", "rage": "ketqua", "beat": 1.5, "idle": true},
	# The World Tree's spirit fruit: does not attack or walk, just hangs there waiting to ripen.
	"linhqua": {"name": "ENEMY_LINHQUA", "hp": 0.6, "atk": 0.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "scale": 2.4, "fly": 30.0, "backline": false, "ripen": 8.0, "fruit": 15.0},
	# --- Volcano chapter: fire beasts, each kind has its own role. Sprites are in volcano_art.gd ---
	# scorch: its hits set on fire, draining this % of its ATK per second; while burning, healing is weaker (SCORCH_CHOKE).
	# crust: lava body, one direct hit cannot take more than this % of its max HP.
	# puddle: leaves a fire puddle on death, anyone standing in it takes this % of ATK per second.
	# charge: rushes in from afar, the first ram deals this % of ATK, knocks back and stuns.
	# ashes: turns into a pile of ashes on death; if not put out in time it revives once with this % HP.
	# hatch: the ash pile reignites after this many seconds.
	# splash: lava shots splash this % of the damage onto heroes standing nearby.
	# drum: beats its drum every few seconds, the others attack this % faster.
	# idle: animates even while standing still. muzzle: where shots come out, measured from its feet. These two
	# columns are used only for drawing.
	"hoatich": {"name": "ENEMY_HOATICH", "hp": 0.85, "atk": 0.7, "interval": 1.3, "range": 28.0, "speed": 52.0, "scale": 2.3, "fly": 0.0, "backline": false, "scorch": 20.0},
	"nhamnhan": {"name": "ENEMY_NHAMNHAN", "hp": 1.4, "atk": 0.9, "interval": 1.8, "range": 30.0, "speed": 30.0, "scale": 2.4, "fly": 0.0, "backline": false, "crust": 12.0},
	"hoalinh": {"name": "ENEMY_HOALINH", "hp": 0.3, "atk": 0.25, "interval": 1.0, "range": 24.0, "speed": 72.0, "scale": 2.2, "fly": 8.0, "backline": false, "pack": 3, "puddle": 80.0, "beat": 6.0},
	"viemnguu": {"name": "ENEMY_VIEMNGUU", "hp": 1.1, "atk": 0.85, "interval": 1.5, "range": 30.0, "speed": 46.0, "scale": 2.4, "fly": 0.0, "backline": false, "charge": 120.0},
	"hoanha": {"name": "ENEMY_HOANHA", "hp": 0.45, "atk": 0.7, "interval": 1.0, "range": 26.0, "speed": 74.0, "scale": 2.3, "fly": 30.0, "backline": true, "ashes": 50.0, "beat": 6.0},
	"phunham": {"name": "ENEMY_PHUNHAM", "hp": 0.9, "atk": 0.9, "interval": 2.2, "range": 130.0, "speed": 34.0, "scale": 2.3, "fly": 0.0, "backline": false, "splash": 50.0, "bolt": "magma"},
	"cotru": {"name": "ENEMY_COTRU", "hp": 0.75, "atk": 0.5, "interval": 2.0, "range": 130.0, "speed": 40.0, "scale": 2.3, "fly": 0.0, "backline": false, "drum": 30.0, "bolt": "ember", "solo": true, "idle": true, "beat": 3.0},
	# The Three-Legged Fire Crow's ash pile: does not attack or walk, waits to reignite.
	"trotan": {"name": "ENEMY_TROTAN", "hp": 0.22, "atk": 0.0, "interval": 9.0, "range": 0.0, "speed": 0.0, "scale": 2.3, "fly": 0.0, "backline": false, "hatch": 3.5, "idle": true, "beat": 6.0},
	"viemho": {"name": "ENEMY_VIEMHO", "hp": 12.0, "atk": 2.3, "interval": 1.8, "range": 130.0, "speed": 30.0, "scale": 2.6, "fly": 0.0, "backline": false, "skill": "cuuvi", "shot": "flame", "scorch": 8.0, "idle": true, "beat": 2.5, "muzzle": [-46.0, 58.0]},
	"luyenkhi": {"name": "ENEMY_LUYENKHI", "hp": 14.0, "atk": 2.2, "interval": 2.0, "range": 70.0, "speed": 28.0, "scale": 2.4, "fly": 0.0, "backline": false, "skill": "lietdia", "shot": "smash", "idle": true, "beat": 1.5},
	"tatphuong": {"name": "ENEMY_TATPHUONG", "hp": 11.5, "atk": 2.3, "interval": 1.7, "range": 130.0, "speed": 34.0, "scale": 2.3, "fly": 10.0, "backline": false, "skill": "phanvu", "shot": "flame", "scorch": 8.0, "beat": 4.0, "muzzle": [-44.0, 82.0]},
	"hoakylan": {"name": "ENEMY_HOAKYLAN", "hp": 12.5, "atk": 2.3, "interval": 1.8, "range": 70.0, "speed": 32.0, "scale": 2.4, "fly": 0.0, "backline": false, "skill": "daphoa", "shot": "claw"},
	"nhamtam": {"name": "ENEMY_NHAMTAM", "hp": 13.5, "atk": 2.3, "interval": 2.0, "range": 70.0, "speed": 26.0, "scale": 2.4, "fly": 0.0, "backline": false, "skill": "phuntrao", "shot": "smash", "idle": true, "beat": 2.0},
	"hoalong": {"name": "ENEMY_HOALONG", "hp": 34.0, "atk": 2.0, "interval": 1.8, "range": 70.0, "speed": 30.0, "scale": 2.4, "fly": 0.0, "backline": false, "giant": true, "shot": "flame", "scorch": 6.0, "rage": "longviem", "idle": true, "beat": 5.0, "muzzle": [-44.0, 70.0]},
}
## Enemy poison layers: last this many seconds, stack at most this many layers.
const VENOM_TIME := 3.0
const VENOM_STACKS := 3
## Curling up and other defensive moves last this many seconds.
const CURL_TIME := 2.5
## The armored beast rolls into battle at this many pixels per second; while rolling, its shell blocks this % of damage.
const ROLL_SPEED := 300.0
const ROLL_GUARD := 50.0
## Spikes reflect no more than this many times the enemy's ATK per hit.
const SPIKES_CAP := 0.3
## Support enemies heal every this many seconds, each time no more than this many times their own HP.
const MEND_EVERY := 4.0
const MEND_CAP := 0.6
## The sandworm stays under the sand this many seconds between surfacings.
const BURROW_TIME := 2.0
## Pack enemies called in by a boss are weaker than enemies called in singly by this factor.
const PACK_MINION := 0.4
## Each living bug makes the boss that called it regenerate this % HP per second.
const BROOD_REGEN := 0.5
## The desert great boss's sandstorm: duration, % max HP lost per second, % ranged damage reduced.
const STORM_TIME := 6.0
const STORM_DRAIN := 3.0
const STORM_BLIND := 30.0
## The pufferfish explosion hits heroes standing within this range.
const BLAST_RADIUS := 70.0
## The school's frenzy, numbed heroes and inked heroes last this many seconds.
const AVENGE_TIME := 4.0
const NUMB_TIME := 2.5
const INK_TIME := 3.0
## The soulhook fish only drags a hero standing farther from it than this; it drags them to a short distance
## away, stuns, and the yank deals this % of ATK.
const HOOK_MIN := 60.0
const HOOK_GAP := 26.0
const HOOK_STUN := 0.8
const HOOK_HIT := 60.0
## The seahorse blows a bubble every this many seconds; the bubble lasts this many seconds and is no thicker
## than this many times the seahorse's own HP.
const BUBBLE_EVERY := 6.0
const BUBBLE_TIME := 4.0
const BUBBLE_CAP := 1.0
## Swell Burst: a shield worth this % of the boss's max HP; if not broken after this many seconds it explodes
## for this % of ATK on the whole team; if broken in time, the boss is stunned for this many seconds.
const SWELL_SHIELD := 5.0
const SWELL_TIME := 5.0
const SWELL_BLAST := 150.0
const SWELL_DAZE := 2.0
## Vise Grip: clamps for this many seconds, crushing for this % of ATK per second.
const GRIP_TIME := 2.0
const GRIP_CRUSH := 50.0
## Thunder Verdict stuns the hero with the highest ATK for this many seconds.
const SMITE_STUN := 2.5
## Sky-Veiling Ink: the whole team deals this % less damage for this many seconds.
const MURK_WEAK := 30.0
const MURK_TIME := 5.0
## The ocean great boss's tsunami: % of ATK, knockback distance, stun time; then the water rises for this
## many seconds and every source of team healing is reduced by this %.
const WAVE_HIT := 90.0
const WAVE_PUSH := 60.0
const WAVE_STUN := 1.2
const FLOOD_TIME := 6.0
const FLOOD_CHOKE := 50.0
## The Sproutling grows every this many seconds, at most this many times; its body grows by this share of the ATK increase.
const GROW_EVERY := 3.0
const GROW_MAX := 5
const GROW_SIZE := 0.4
## Ceaseless Growth: each use gives the boss this % more ATK, at most this many times.
const GROW_KING := 12.0
const GROW_KING_MAX := 5
## Bark never subtracts more than this share of a hit.
const BARK_CAP := 0.5
## Small Sporefolk: HP, ATK and size compared to a normal Sporefolk; its reward is only this share.
const BUD_HP := 0.4
const BUD_ATK := 0.6
const BUD_SCALE := 0.62
const BUD_WORTH := 0.25
## The Straw Effigy forces the whole team to attack it for this many seconds.
const TAUNT_TIME := 3.0
## The Wood Shaman plants a rebirth seed every this many seconds. Sproutlings called by the Shaman boss carry
## a weaker seed (% HP).
const SEED_EVERY := 8.0
const SEED_MINION := 20.0
## Sproutlings called by the Shaman boss are still young: HP and ATK are only this share of a normally called enemy's.
const SEEDLING := 0.6
## Slumber Spores puts the whole team to sleep for this many seconds; anyone who gets hit wakes up.
const SLEEP_TIME := 3.0
## Heart-Bewitching Bloom: the charmed hero attacks teammates for this many seconds, each hit for this % of ATK.
const CHARM_TIME := 3.0
const CHARM_HIT := 50.0
## Three Soul-Chasing Arrows: each arrow deals this % of ATK, plus this % if the target is below 40% HP;
## after shooting, the boss hides for this many seconds.
const ARROW_HIT := 60.0
const ARROW_FINISH := 50.0
const BOSS_CAMO := 2.0
## Number of spirit fruits the World Tree bears at half HP.
const FRUIT_COUNT := 3
## Scorched: burns for this many seconds, and while burning every source of healing on that hero is reduced by this %.
const SCORCH_TIME := 3.0
const SCORCH_CHOKE := 35.0
## Fire puddle left by the Ember Sprite: radius, duration. Where puddles overlap, only the hottest counts.
const PUDDLE_RADIUS := 34.0
const PUDDLE_TIME := 4.0
## The Blazing Bull charges in at this many pixels per second; the ram knocks back this far and stuns for this many seconds.
const CHARGE_SPEED := 260.0
const CHARGE_PUSH := 30.0
const CHARGE_STUN := 0.8
## Lava splashes onto heroes standing within this range.
const SPLASH_RADIUS := 70.0
## The Fire Drummer Imp beats its drum every this many seconds, the effect lasts this many seconds.
const DRUM_EVERY := 7.0
const DRUM_TIME := 4.0
## Nine-Tail Foxfire: number of fireballs, each dealing this % of ATK.
const FOXFIRE_COUNT := 9
const FOXFIRE_HIT := 24.0
## Earth-Forging Hammer: a slam on the first hero in line (% of ATK, stun seconds), then the ground under each
## hero cracks open with fire: % of ATK per second, radius, duration.
const ANVIL_HIT := 90.0
const ANVIL_STUN := 1.0
const CRACK_BURN := 18.0
const CRACK_RADIUS := 34.0
const CRACK_TIME := 5.0
## Searing Red Plumes: each hero is hit by one fire feather (% of ATK), then burns for this % of ATK per second
## for this many seconds.
const FEATHER_HIT := 45.0
const FEATHER_BURN := 14.0
const FEATHER_TIME := 6.0
## Qilin's Blazing Gallop: charges through the whole team (% of ATK, knockback distance), leaving a trail of
## fire: % of ATK per second, duration.
const GALLOP_HIT := 65.0
const GALLOP_PUSH := 24.0
const TRAIL_BURN := 14.0
const TRAIL_TIME := 4.0
## Molten Core Eruption: a column of lava erupts under each hero, one after another from the first in line:
## wait this many seconds before the first column, this many seconds between columns, % of ATK and stun seconds.
const GEYSER_WAIT := 1.0
const GEYSER_GAP := 0.45
const GEYSER_HIT := 75.0
const GEYSER_STUN := 0.6
## World-Ending Dragonfire: the dragon inhales for this many seconds (exposing its reverse scale, taking this %
## more damage), then breathes fire: the stream takes this long to reach the team, and hits all of it in this many
## pulses, each for this % of ATK;
## afterwards the ground keeps burning: % of ATK per second, duration.
const INHALE_TIME := 2.0
const INHALE_WEAK := 25.0
const BREATH_REACH := 0.35
const BREATH_COUNT := 6
const BREATH_TICK := 0.4
const BREATH_HIT := 18.0
const EMBER_BURN := 14.0
const EMBER_TIME := 6.0

const SLOTS: Array[String] = ["weapon", "armor", "charm"]
const SLOT_NAMES: Dictionary = {"weapon": "SLOT_WEAPON", "armor": "SLOT_ARMOR", "charm": "SLOT_CHARM"}
const RARITY_NAMES: Array[String] = ["RARITY_1", "RARITY_2", "RARITY_3", "RARITY_4", "RARITY_5"]
const RARITY_COLORS: Array[Color] = [
	Color("9aa79f"), Color("7fc46b"), Color("5fb8d9"), Color("f0a63c"), Color("e06a9c"),
]
const RARITY_POWER: Array[float] = [1.0, 1.4, 1.95, 2.7, 3.8]

const AFFIXES: Dictionary = {
	"atk_pct": {"name": "AFFIX_ATK_PCT", "min": 4.0, "max": 10.0},
	"hp_pct": {"name": "AFFIX_HP_PCT", "min": 4.0, "max": 10.0},
	"crit": {"name": "AFFIX_CRIT", "min": 2.0, "max": 6.0},
	"haste": {"name": "AFFIX_HASTE", "min": 3.0, "max": 7.0},
	"gold": {"name": "AFFIX_GOLD", "min": 5.0, "max": 12.0},
	"leech": {"name": "AFFIX_LEECH", "min": 1.0, "max": 3.0},
}

## Gear is split into tiers, each tier used for this many scenes, with its own name and look. Dropped gear is
## always +0; one refine level makes it as much stronger as going one more scene. +0 of the next tier equals
## exactly the MAX_PLUS level of the previous tier (same rarity).
## An item records `tier` (counted from 0) and `ilvl` (power, 11% per level); the refine level is derived from
## those two (plus_of).
const SCENES_PER_TIER := 5
const TIER_LEVELS := SCENES_PER_TIER * STAGES_PER_NIGHT
const TIERS := (LAST_NIGHT + SCENES_PER_TIER - 1) / SCENES_PER_TIER
const MAX_PLUS := 5
## Gear of an old tier can be refined this many levels further, to hold out while waiting for a new piece.
const OVER_PLUS := 2
## Refined Iron needed for the next level, counting from +0; and the amount of Refined Iron in the Treasure Box
## at each scene of a tier.
const REFINE_COST: Array[int] = [2, 3, 4, 5, 6, 7, 8]
const BOX_IRON: Array[int] = [4, 4, 5, 6, 6]
## Names per milestone, in the same order as ItemArt.LOOKS.
const ITEM_NAMES: Dictionary = {
	"weapon": [
		"ITEM_WEAPON_01", "ITEM_WEAPON_02", "ITEM_WEAPON_03", "ITEM_WEAPON_04", "ITEM_WEAPON_05",
		"ITEM_WEAPON_06", "ITEM_WEAPON_07", "ITEM_WEAPON_08", "ITEM_WEAPON_09", "ITEM_WEAPON_10",
	],
	"armor": [
		"ITEM_ARMOR_01", "ITEM_ARMOR_02", "ITEM_ARMOR_03", "ITEM_ARMOR_04", "ITEM_ARMOR_05",
		"ITEM_ARMOR_06", "ITEM_ARMOR_07", "ITEM_ARMOR_08", "ITEM_ARMOR_09", "ITEM_ARMOR_10",
	],
	"charm": [
		"ITEM_CHARM_01", "ITEM_CHARM_02", "ITEM_CHARM_03", "ITEM_CHARM_04", "ITEM_CHARM_05",
		"ITEM_CHARM_06", "ITEM_CHARM_07", "ITEM_CHARM_08", "ITEM_CHARM_09", "ITEM_CHARM_10",
	],
}


## Absolute difficulty of a stage: scene 1-1 stage 1 = 0.
static func depth(night: int, stage: int) -> int:
	return (night - 1) * STAGES_PER_NIGHT + stage - 1


static func chapter(night: int) -> int:
	@warning_ignore("integer_division")
	return (night - 1) / SCENES_PER_CHAPTER + 1


## Position of the scene within its chapter, 1 to 10.
static func scene_of(night: int) -> int:
	return (night - 1) % SCENES_PER_CHAPTER + 1


## Short name of a scene, e.g. scene number 12 = "2-2".
static func scene_label(night: int) -> String:
	return "%d-%d" % [chapter(night), scene_of(night)]


static func theme(night: int) -> int:
	return (chapter(night) - 1) % Land.size()


## Daylight: every theme except night.
static func is_day(night: int) -> bool:
	return theme(night) != Land.NIGHT


static func is_desert(night: int) -> bool:
	return theme(night) == Land.DESERT


static func is_ocean(night: int) -> bool:
	return theme(night) == Land.OCEAN


static func is_forest(night: int) -> bool:
	return theme(night) == Land.FOREST


static func is_volcano(night: int) -> bool:
	return theme(night) == Land.VOLCANO


## Distance travelled in the chapter up to this stage: 0 at the start of scene 1, 1 at scene 10's boss stage.
static func journey(night: int, stage: int) -> float:
	var at := float(scene_of(night) - 1) + float(stage - 1) / STAGES_PER_NIGHT
	return at / (float(SCENES_PER_CHAPTER - 1) + float(STAGES_PER_NIGHT - 1) / STAGES_PER_NIGHT)


## Depth of an ocean stage: 0 in the shallows (start of scene 1), 1 at the bottom of the abyss (scene 10's boss stage).
static func sea_depth(night: int, stage: int) -> float:
	return journey(night, stage)


## How deep in the woods an old forest stage is: 0 at the forest edge (start of scene 1), 1 at the foot of the
## World Tree (scene 10's boss stage).
static func wood_depth(night: int, stage: int) -> float:
	return journey(night, stage)


## Height on the volcano of a stage: 0 at the foot (start of scene 1), 1 at the dragon's lair inside the crater
## (scene 10's boss stage).
static func climb(night: int, stage: int) -> float:
	return journey(night, stage)


## Time of day of a desert stage: 0 at sunrise (start of scene 1), 0.5 at noon (middle of scene 5), 1 at
## sunset (scene 10's boss stage).
static func sun_time(night: int, stage: int) -> float:
	var at := float(scene_of(night) - 1) + float(stage - 1) / STAGES_PER_NIGHT
	var noon := 4.0 + float(STAGES_PER_NIGHT / 2) / STAGES_PER_NIGHT
	var dusk := float(SCENES_PER_CHAPTER - 1) + float(STAGES_PER_NIGHT - 1) / STAGES_PER_NIGHT
	return at / noon * 0.5 if at <= noon else 0.5 + (at - noon) / (dusk - noon) * 0.5


## Name of this scene's land.
static func map_name(night: int) -> String:
	return Loc.t([MAP_NAME, MAP_NAME, DESERT_MAP, OCEAN_MAP, FOREST_MAP, VOLCANO_MAP][theme(night)])


## Short name of the theme, shown on the map.
static func theme_name(night: int) -> String:
	return [Loc.t("UI_THEME_DAY"), Loc.t("UI_THEME_NIGHT"), Loc.t("UI_THEME_DESERT"), Loc.t("UI_THEME_OCEAN"), Loc.t("UI_THEME_FOREST"), Loc.t("UI_THEME_VOLCANO")][theme(night)]


static func night_name(night: int) -> String:
	return Loc.t([DAY_NAMES, NIGHT_NAMES, DESERT_NAMES, OCEAN_NAMES, FOREST_NAMES, VOLCANO_NAMES][theme(night)][scene_of(night) - 1])


## The last scene of a chapter, where the great boss waits.
static func is_finale(night: int) -> bool:
	return scene_of(night) == SCENES_PER_CHAPTER


static func boss_kind(night: int) -> String:
	if is_finale(night):
		return [DAY_GIANT, NIGHT_GIANT, DESERT_GIANT, OCEAN_GIANT, FOREST_GIANT, VOLCANO_GIANT][theme(night)]
	var kings: Array[String] = [DAY_BOSSES, NIGHT_BOSSES, DESERT_BOSSES, OCEAN_BOSSES, FOREST_BOSSES, VOLCANO_BOSSES][theme(night)]
	return kings[(scene_of(night) - 1) % kings.size()]


## Skills of this scene's boss. A great boss knows the skills of every boss met since scene 1-1; but great
## bosses from the desert on (desert, ocean, old forest, volcano) use only the skills of the bosses in their
## own chapter, plus one move of their own (rage).
static func boss_skills(night: int) -> Array[String]:
	var result: Array[String] = []
	var first := night
	if is_finale(night):
		first = night - SCENES_PER_CHAPTER + 1 if theme(night) >= Land.DESERT else 1
	for at in range(first, night + 1):
		if is_finale(at):
			continue
		var skill: String = ENEMIES[boss_kind(at)].skill
		if not skill in result:
			result.append(skill)
	return result


## Which meeting with this scene's boss this is, counted from 1: scene bosses come around more than once in a chapter.
static func boss_meeting(night: int) -> int:
	if is_finale(night):
		return 1
	var before := 0
	for scene in range(night - scene_of(night) + 1, night + 1):
		before += int(boss_kind(scene) == boss_kind(night))
	return before


## Stages of this scene's boss, first one first: {at (% HP left), id}. Empty for a boss that fights plainly.
static func boss_acts(night: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var info: Dictionary = BOSS_STAGES.get(boss_kind(night), {})
	for act: Array in info.get("acts", []):
		result.append({"at": act[0], "id": act[1]})
	var meeting := boss_meeting(night)
	if meeting > 2:
		for act in result:
			act.at += THIRD_SOONER if act.at > 0.0 else 0.0
	if not result.is_empty() and meeting > 1:
		result.append({"at": FURY_AT if meeting == 2 else FURY_AT_THIRD, "id": "cuongno"})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return result


## A realm's highest level, which is also when the hero is at Peak.
static func level_cap(realm: int) -> int:
	return (realm + 1) * LEVELS_PER_REALM


## Full realm name, e.g. "Qi Refining layer 4", "Foundation middle phase", "Golden Core Peak".
static func realm_name(realm: int, level: int) -> String:
	if level >= level_cap(realm):
		return Loc.t("REALM_PEAK") % Loc.t(REALMS[realm])
	@warning_ignore("integer_division")
	if realm == 0:
		return Loc.t("REALM_LAYER") % [Loc.t(REALMS[0]), (level - 1) / LEVELS_PER_LAYER + 1]
	@warning_ignore("integer_division")
	return "%s %s" % [Loc.t(REALMS[realm]), Loc.t(PHASES[clampi((level - realm * LEVELS_PER_REALM) / 10, 0, 2)])]


## A level that passes a layer or phase, or has just reached Peak, gains more than a normal level.
static func is_milestone(level: int) -> bool:
	if level >= LEVELS_PER_REALM:
		return level % 10 == 0
	return level > 1 and (level - 1) % LEVELS_PER_LAYER == 0


## How many times base ATK and HP have been multiplied compared to level 1.
static func growth(realm: int, level: int) -> float:
	var early := mini(level, LEVELS_PER_REALM)
	var late := maxi(0, level - LEVELS_PER_REALM)
	@warning_ignore("integer_division")
	var layers := (early - 1) / LEVELS_PER_LAYER + (1 if level >= LEVELS_PER_REALM else 0)
	@warning_ignore("integer_division")
	var phases := late / 10
	return pow(LAYER_GAIN[0], early - 1 - layers) * pow(LAYER_GAIN[1], layers) \
		* pow(PHASE_GAIN[0], late - phases) * pow(PHASE_GAIN[1], phases) * pow(BREAK_GAIN, realm)


static func enemy_hp(d: int) -> float:
	return HP_START * _climb_steps(d, HP_STEP)


static func enemy_atk(d: int) -> float:
	return ATK_START * _climb_steps(d, ATK_STEP)


## Compounds each chapter's growth up to stage d. Past the last chapter, keeps the last chapter's rate.
static func _climb_steps(d: int, steps: Array[float]) -> float:
	var result := 1.0
	var span := SCENES_PER_CHAPTER * STAGES_PER_NIGHT
	for i in steps.size():
		var past := d - i * span
		if past <= 0:
			break
		result *= pow(steps[i], past if i == steps.size() - 1 else mini(past, span))
	return result


static func enemy_gold(d: int) -> float:
	return 7.0 * pow(1.15, d)


static func enemy_xp(d: int) -> float:
	return 8.5 * pow(1.15, d)


static func xp_need(level: int) -> float:
	return 45.0 * pow(1.24, mini(level, SOFT_LEVEL) - 1) * pow(SOFT_XP, maxi(level - SOFT_LEVEL, 0))


## Cost of training from rank `rank` to the next one.
static func train_cost(rank: int) -> float:
	return floorf(TRAIN_PRICE * pow(TRAIN_STEP, mini(rank, MAX_TRAIN - 1)))


## Spirit stone purse of a team whose highest training rank is `rank`.
static func purse(rank: int) -> float:
	return PURSE_TRAINS * train_cost(maxi(rank, PURSE_FLOOR))


## The largest possible purse, once someone has trained to the last rank.
static func max_gold() -> float:
	return purse(MAX_TRAIN)


## Tier of the gear dropped in this scene.
static func tier_at(night: int) -> int:
	@warning_ignore("integer_division")
	return (night - 1) / SCENES_PER_TIER


## Power of an item at this tier and refine level.
static func tier_level(tier: int, plus := 0) -> int:
	return maxi(0, tier * TIER_LEVELS - 1 + plus * STAGES_PER_NIGHT)


static func tier_of(item: Dictionary) -> int:
	@warning_ignore("integer_division")
	return int(item.get("tier", int(item.get("ilvl", 0)) / TIER_LEVELS))


static func plus_of(item: Dictionary) -> int:
	@warning_ignore("integer_division")
	return clampi((int(item.get("ilvl", 0)) + 1 - tier_of(item) * TIER_LEVELS) / STAGES_PER_NIGHT, 0, MAX_PLUS + OVER_PLUS)


## One name per tier. When the set of names runs out, it starts over and appends the round number.
static func item_name(slot: String, tier: int) -> String:
	var names: Array = ITEM_NAMES[slot]
	@warning_ignore("integer_division")
	var cycle := tier / names.size()
	return Loc.t(names[tier % names.size()]) + (" %s" % _roman(cycle + 1) if cycle > 0 else "")


static func _roman(value: int) -> String:
	var result := ""
	for step: Array in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while value >= int(step[0]):
			value -= int(step[0])
			result += step[1]
	return result


static func item_main(slot: String, rarity: int, ilvl: int) -> float:
	var power: float = RARITY_POWER[rarity] * pow(1.11, ilvl)
	match slot:
		"weapon":
			return 3.0 * power
		"armor":
			return 24.0 * power
		_:
			return 1.3 * power


static func sell_price(item: Dictionary) -> float:
	# Even very high level gear cannot sell for more spirit stones than can be held.
	return minf(ceilf(6.0 * RARITY_POWER[int(item.rarity)] * pow(1.13, int(item.ilvl))), max_gold())


## The list of enemies of one wave.
static func wave_enemies(night: int, stage: int, wave: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var last := wave == WAVES_PER_STAGE
	var kind_of := theme(night)
	if last and stage == STAGES_PER_NIGHT:
		result.append({"kind": boss_kind(night), "rank": 3 if is_finale(night) else 2})
		result.append({"kind": ["ran", "matu", "xuongrong", "muc", "xathu", "phunham"][kind_of], "rank": 0})
		return result
	var pool: Array[String] = ["slime", "soi"]
	if kind_of == Land.NIGHT:
		pool = ["thi", "matu", "oan"]
	elif kind_of == Land.DESERT:
		pool = desert_pool(night)
	elif kind_of == Land.OCEAN:
		pool = ocean_pool(night)
	elif kind_of == Land.FOREST:
		pool = forest_pool(night)
	elif kind_of == Land.VOLCANO:
		pool = volcano_pool(night)
	else:
		if night > 1 or stage >= 2:
			pool.append("doi")
		if night > 1 or stage >= 3:
			pool.append("ran")
		if night > 1 or stage >= 4:
			pool.append("heo")
	var count := 2 + rng.randi_range(0, 1) + (1 if stage >= 3 else 0) + (1 if night > 1 and stage >= 4 else 0)
	var once := {}
	if last:
		count -= 1
		var elite := pool[rng.randi() % pool.size()]
		# The leader is not a pack-type enemy.
		if ENEMIES[elite].has("pack"):
			elite = pool[0]
		once[elite] = true
		result.append({"kind": elite, "rank": 1})
	for i in count:
		var kind := pool[rng.randi() % pool.size()]
		var info: Dictionary = ENEMIES[kind]
		# Each wave has only one pack and one support enemy; a duplicate is swapped for the first kind in the list.
		if (info.has("pack") or info.has("solo")) and once.has(kind):
			kind = pool[0]
			info = ENEMIES[kind]
		once[kind] = true
		for member in int(info.get("pack", 1)):
			result.append({"kind": kind, "rank": 0})
	return result


## The normal enemy kinds of a desert scene.
static func desert_pool(night: int) -> Array[String]:
	var pool := DESERT_BASIC.duplicate()
	var seen := scene_of(night) - 1 if chapter(night) == Land.DESERT + 1 else DESERT_LATER.size()
	pool.append_array(DESERT_LATER.slice(0, seen))
	return pool


## The normal enemy kinds of an ocean scene.
static func ocean_pool(night: int) -> Array[String]:
	var pool := OCEAN_BASIC.duplicate()
	var seen := scene_of(night) - 1 if chapter(night) == Land.OCEAN + 1 else OCEAN_LATER.size()
	pool.append_array(OCEAN_LATER.slice(0, seen))
	return pool


## The normal enemy kinds of an old forest scene.
static func forest_pool(night: int) -> Array[String]:
	var pool := FOREST_BASIC.duplicate()
	var seen := scene_of(night) - 1 if chapter(night) == Land.FOREST + 1 else FOREST_LATER.size()
	pool.append_array(FOREST_LATER.slice(0, seen))
	return pool


## The normal enemy kinds of a volcano scene.
static func volcano_pool(night: int) -> Array[String]:
	var pool := VOLCANO_BASIC.duplicate()
	var seen := scene_of(night) - 1 if chapter(night) == Land.VOLCANO + 1 else VOLCANO_LATER.size()
	pool.append_array(VOLCANO_LATER.slice(0, seen))
	return pool


## A gain amount: below 10 keeps one decimal, so low levels don't show "+0".
static func fmt_gain(value: float) -> String:
	return "+%.1f" % value if value < 9.95 else "+" + fmt(value)


## Compact number: 950, 1.2K, 3.4M, 5.6B, 7.8T, then 1.2aa, 3.4ab... az, ba, bb...
static func fmt(value: float) -> String:
	if value < 1000.0:
		return str(int(value))
	var index := -1
	while value >= 1000.0 and index < UNITS.size() + 26 * 26 - 1:
		value /= 1000.0
		index += 1
	return ("%.1f" % value) + _unit(index)


## The unit at `index`, each unit being 1000 times the previous one.
static func _unit(index: int) -> String:
	if index < UNITS.size():
		return UNITS[index]
	index -= UNITS.size()
	@warning_ignore("integer_division")
	return String.chr(97 + index / 26) + String.chr(97 + index % 26)
