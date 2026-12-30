extends RefCounted
## Spirit pets: species, growth, eggs and aptitudes. The player's own pets are in state.gd.
## Not to be confused with Qing Luan's summoned beasts (Data.PETS).
## Strengths were measured in full battles before being set here; changing one means measuring again.

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")

## Aptitude lines: bite damage, skill and passive power, attack and recharge speed.
enum Line { MIGHT, SPIRIT, SPEED }
const LINES: Array[String] = ["MATE_LINE_1", "MATE_LINE_2", "MATE_LINE_3"]
## Multiplier of each aptitude grade; the grades are Data.RARITY_NAMES.
const GRADES: Array[float] = [1.0, 1.1, 1.2, 1.35, 1.5]

const FORMS: Array[String] = ["MATE_FORM_1", "MATE_FORM_2", "MATE_FORM_3"]
## Highest level of each form, and the chapter that must be reached before a pet can take that form.
const CAPS: Array[int] = [20, 40, 60]
const FORM_CHAPTERS: Array[int] = [1, 3, 5]
## How much of its passive each form gives, and how much stronger the skill is.
const AURA_GROWTH: Array[float] = [0.4, 0.7, 1.0]
const SKILL_GROWTH: Array[float] = [1.0, 1.0, 1.6]
## In the last form the skill and the passive also grow with every level, by this share at the last level.
const LATE_GROWTH := 0.5
## Bite damage at level 1 and at the last level, in % of the owner's attack.
const BITE: Array[float] = [70.0, 180.0]
## Seconds between bites at the lowest aptitude.
const BITE_TIME := 1.4
## Drawing scale of each form in battle.
const SIZES: Array[float] = [2.0, 1.8, 1.6]
## The most Sand Toss can weaken an enemy, in %.
const SAND_CAP := 80.0

## A pet's experience is simply how many enemies it helped to defeat, whatever their strength: this many for level 1,
## rising evenly to this many for the last level.
const KILLS: Array[float] = [20.0, 150.0]
## Experience for at most this many levels can wait to be fed, so nobody can idle for days and feed it all at once.
const LEVEL_STORE := 5

## Evolving costs this many demon cores and mature herbs. A level costs one demon core, once there is enough experience.
const EVOLVE_CORES := 8
const EVOLVE_HERBS := 2

## The boss of this scene always holds the first egg; before that no egg drops.
const FIRST_NIGHT := 15
const FIRST_KIND := 1
## How often (%) bosses drop an egg, and after how many without one it is certain: [scene bosses, great bosses].
const EGG_RATES: Array[float] = [5.0, 8.0]
const EGG_PITIES: Array[int] = [20, 16]
## Bosses stop dropping random eggs when this many are waiting to be laid or welcomed. Promised eggs are always given.
const EGG_SLOTS := 3
const PEN_SIZE := 12
## Seconds to hatch, also while the game is closed. The very first egg is quick.
const HATCH_TIME := 3600
const FIRST_HATCH_TIME := 600
## Chance (%) of each aptitude grade on hatching. Each herb in the nest moves WARM_SHIFT from the lowest grade
## to the three highest, split by WARM_SPLIT.
const ODDS: Array[float] = [45.0, 30.0, 16.0, 7.0, 2.0]
const WARM_MAX := 3
const WARM_SHIFT := 5.0
const WARM_SPLIT: Array[float] = [0.0, 0.0, 0.5, 0.3, 0.2]

## Bloodline, rolled on hatching and never changed again. TWIN: bites may land twice. RARE: own colors, both talents
## of the last form, and stronger bites and skill. The better the bloodline, the stronger the passive (AURA_BONUS, in %).
enum Blood { NONE, TWIN, RARE }
const BLOODS: Array[String] = ["MATE_BLOOD_0", "MATE_BLOOD_1", "MATE_BLOOD_2"]
const BLOOD_TEXTS: Array[String] = ["MATE_BLOOD_0_TEXT", "MATE_BLOOD_1_TEXT", "MATE_BLOOD_2_TEXT"]
const BLOOD_COLORS: Array[String] = ["9aa79f", "8fd8ff", "ff9ae0"]
const BLOOD_ODDS: Array[float] = [75.0, 20.0, 5.0]
const TWIN_BITE := 50.0
const RARE_POWER := 1.4
const AURA_BONUS: Array[float] = [0.0, 15.0, 25.0]

## Share of the demon cores eaten that a pet leaves behind when set free.
const CORE_REFUND := 0.8

## Re-rolling one aptitude costs this much marrow; this many tries without a better grade guarantee one.
const WASH_COST := 3
const WASH_PITY := 10

## In chapter order: the bosses of chapter i + 1 drop the eggs of species i.
## v: numbers in the texts; those in grow are multiplied by the pet's skill power. fly: hovers this high.
## A RARE Youming keeps fewer souls (keep_rare): with both talents, 3 would let it pounce forever.
## aura: passive for the whole team, in %, at the last form with the lowest aptitude.
const SPECIES: Array[Dictionary] = [
	{
		"id": "gau", "name": "MATE_GAU_NAME", "skill": "MATE_GAU_SKILL", "text": "MATE_GAU_TEXT", "color": "8fdc6a",
		"talents": [["MATE_GAU_TALENT_1", "MATE_GAU_TALENT_1_TEXT"], ["MATE_GAU_TALENT_2", "MATE_GAU_TALENT_2_TEXT"]],
		"v": {"stun": 2.0, "dmg": 200.0, "side": 40.0, "vuln": 20.0}, "grow": ["stun", "dmg"],
		"aura": 3.0, "aura_text": "MATE_GAU_AURA",
	},
	{
		"id": "meo", "name": "MATE_MEO_NAME", "skill": "MATE_MEO_SKILL", "text": "MATE_MEO_TEXT", "color": "b79aff",
		"talents": [["MATE_MEO_TALENT_1", "MATE_MEO_TALENT_1_TEXT"], ["MATE_MEO_TALENT_2", "MATE_MEO_TALENT_2_TEXT"]],
		"v": {"souls": 5.0, "loss": 8.0, "dmg": 2200.0, "fast": 3.0, "light": 80.0, "keep": 3.0, "keep_rare": 2.0}, "grow": ["dmg"],
		"aura": 8.0, "aura_text": "MATE_MEO_AURA",
	},
	{
		"id": "cao", "name": "MATE_CAO_NAME", "skill": "MATE_CAO_SKILL", "text": "MATE_CAO_TEXT", "color": "ecc07a",
		"talents": [["MATE_CAO_TALENT_1", "MATE_CAO_TALENT_1_TEXT"], ["MATE_CAO_TALENT_2", "MATE_CAO_TALENT_2_TEXT"]],
		"v": {"every": 9.0, "count": 2.0, "weak": 22.0, "time": 5.0, "slow": 25.0}, "grow": ["weak"],
		"aura": 30.0, "aura_text": "MATE_CAO_AURA",
	},
	{
		"id": "ca", "name": "MATE_CA_NAME", "skill": "MATE_CA_SKILL", "text": "MATE_CA_TEXT", "color": "7fd0f0",
		"talents": [["MATE_CA_TALENT_1", "MATE_CA_TALENT_1_TEXT"], ["MATE_CA_TALENT_2", "MATE_CA_TALENT_2_TEXT"]],
		"v": {"every": 8.0, "heal": 5.0, "safe": 4.0}, "grow": ["heal"], "fly": 14.0,
		"aura": 20.0, "aura_text": "MATE_CA_AURA",
	},
	{
		"id": "moclinh", "name": "MATE_MOCLINH_NAME", "skill": "MATE_MOCLINH_SKILL", "text": "MATE_MOCLINH_TEXT", "color": "b4ec80",
		"talents": [["MATE_MOCLINH_TALENT_1", "MATE_MOCLINH_TALENT_1_TEXT"], ["MATE_MOCLINH_TALENT_2", "MATE_MOCLINH_TALENT_2_TEXT"]],
		"v": {"back": 0.8, "both": 70.0, "deep": 3.0}, "grow": ["back"],
		"aura": 15.0, "aura_text": "MATE_MOCLINH_AURA",
	},
	{
		"id": "rong", "name": "MATE_RONG_NAME", "skill": "MATE_RONG_SKILL", "text": "MATE_RONG_TEXT", "color": "ff8460",
		"talents": [["MATE_RONG_TALENT_1", "MATE_RONG_TALENT_1_TEXT"], ["MATE_RONG_TALENT_2", "MATE_RONG_TALENT_2_TEXT"]],
		"v": {"dmg": 3000.0, "wave": 800.0, "burn": 60.0, "time": 6.0}, "grow": ["dmg", "wave"],
		"aura": 6.0, "aura_text": "MATE_RONG_AURA",
	},
]


static func find(id: String) -> int:
	return SPECIES.find_custom(func(info: Dictionary) -> bool: return info.id == id)


## A pet fresh out of its egg. apt: grade of each line. miss: re-rolls of each line since it last improved.
## talent: 0 or 1, -1 while none is chosen. eaten: demon cores spent on it, by tier.
static func newborn(kind: int, apt: Array[int], blood := Blood.NONE) -> Dictionary:
	return {"kind": kind, "level": 1, "form": 0, "apt": apt, "miss": [0, 0, 0] as Array[int], "talent": -1, "kills": 0.0, "blood": blood, "eaten": [] as Array[int]}


static func odds(warmth: int) -> Array[float]:
	var result: Array[float] = []
	for i in ODDS.size():
		result.append(ODDS[i] + warmth * WARM_SHIFT * (WARM_SPLIT[i] - (1.0 if i == 0 else 0.0)))
	return result


## Chance (%) that one line hatches at one of the two highest grades.
static func top_odds(warmth: int) -> float:
	var chances := odds(warmth)
	return chances[-1] + chances[-2]


static func roll_grade(rng: RandomNumberGenerator, warmth := 0) -> int:
	var roll := rng.randf() * 100.0
	var chances := odds(warmth)
	for grade in chances.size():
		roll -= chances[grade]
		if roll < 0.0:
			return grade
	return 0


static func roll_blood(rng: RandomNumberGenerator) -> Blood:
	var roll := rng.randf() * 100.0
	if roll < BLOOD_ODDS[Blood.RARE]:
		return Blood.RARE
	return Blood.TWIN if roll < BLOOD_ODDS[Blood.RARE] + BLOOD_ODDS[Blood.TWIN] else Blood.NONE


static func is_rare(pet: Dictionary) -> bool:
	return pet.blood == Blood.RARE


static func _blood_power(pet: Dictionary) -> float:
	return RARE_POWER if is_rare(pet) else 1.0


## Enemies to defeat before leaving this level.
static func kills_need(level: int) -> int:
	return roundi(remap(level, 1, CAPS[-1] - 1, KILLS[0], KILLS[1]))


## Experience a pet can hold: enough for its next LEVEL_STORE levels of this form. At the top level it learns nothing
## until it evolves.
static func kills_room(pet: Dictionary) -> float:
	var total := 0.0
	for level in range(int(pet.level), mini(int(pet.level) + LEVEL_STORE, CAPS[pet.form])):
		total += kills_need(level)
	return total


## How many levels the experience held is enough for.
static func levels_ready(pet: Dictionary) -> int:
	var left := float(pet.kills)
	var level := int(pet.level)
	# The tiny allowance absorbs rounding, or a store filled to the brim would count one level short.
	while level < CAPS[pet.form] and left >= kills_need(level) * 0.999999:
		left -= kills_need(level)
		level += 1
	return level - int(pet.level)


## The scene that must be unlocked before a pet can take this form.
static func form_night(form: int) -> int:
	return (FORM_CHAPTERS[form] - 1) * Data.SCENES_PER_CHAPTER + 1


## Name of the pet's sprite.
static func art(pet: Dictionary) -> String:
	return "pet_%s_%d%s" % [SPECIES[pet.kind].id, pet.form, "@rare" if is_rare(pet) else ""]


## % of the owner's attack dealt by each bite.
static func bite(pet: Dictionary) -> float:
	return lerpf(BITE[0], BITE[1], (int(pet.level) - 1) / float(CAPS[-1] - 1)) * GRADES[pet.apt[Line.MIGHT]] * _blood_power(pet)


## Multiplier of skill and passive from the levels gained in the last form.
static func late_growth(pet: Dictionary) -> float:
	if int(pet.form) < FORMS.size() - 1:
		return 1.0
	return 1.0 + LATE_GROWTH * clampf(inverse_lerp(CAPS[-2] + 1, CAPS[-1], int(pet.level)), 0.0, 1.0)


static func skill_power(pet: Dictionary) -> float:
	return SKILL_GROWTH[pet.form] * late_growth(pet) * GRADES[pet.apt[Line.SPIRIT]] * _blood_power(pet)


## Strength of the passive, in whole %. Each bloodline adds at least one point, or rounding would hide it on small passives.
static func aura(pet: Dictionary) -> float:
	var base := float(SPECIES[pet.kind].aura) * AURA_GROWTH[pet.form] * late_growth(pet) * GRADES[pet.apt[Line.SPIRIT]]
	var result := roundf(base)
	for blood in range(1, int(pet.blood) + 1):
		result = maxf(result + 1.0, roundf(base * (1.0 + AURA_BONUS[blood] / 100.0)))
	return result


## Marrow left behind by a pet that returns to the wild.
static func worth(pet: Dictionary) -> int:
	return 2 + int(pet.apt[0]) + int(pet.apt[1]) + int(pet.apt[2]) + int(pet.form) * 4


static func aura_text(pet: Dictionary) -> String:
	return Loc.t(SPECIES[pet.kind].aura_text).format({"n": _short(aura(pet))})


static func skill_text(pet: Dictionary) -> String:
	return _fill(pet, SPECIES[pet.kind].text)


static func talent_text(pet: Dictionary, which: int) -> String:
	return _fill(pet, SPECIES[pet.kind].talents[which][1])


static func _fill(pet: Dictionary, id: String) -> String:
	var info: Dictionary = SPECIES[pet.kind]
	var texts := {}
	for key: String in info.v:
		var value := float(info.v[key]) * (skill_power(pet) if key in info.grow else 1.0)
		texts[key] = _short(minf(SAND_CAP, value) if key == "weak" else value)
	if is_rare(pet) and texts.has("keep_rare"):
		texts.keep = texts.keep_rare
	return Loc.t(id).format(texts)


static func blood_text(blood: Blood) -> String:
	return Loc.t(BLOOD_TEXTS[blood]).format({"twin": _short(TWIN_BITE), "power": _short(RARE_POWER), "aura": _short(AURA_BONUS[blood])})


## One decimal below 100, none above.
static func _short(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0") if value < 100.0 else str(roundi(value))
