extends RefCounted
## Numbers for the Heavenreach Tower, the endless climb that opens once the last great boss has fallen.
## A floor is fought like one stage of the main road. Every FLIGHT floors end with a boss, every LAND_FLOORS floors
## with a great boss, and then the next land begins with its own law. The player's progress is in state.gd.

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")

const FLIGHT := 5
const LAND_FLOORS := 10
## The main road stage whose enemies are as strong as those of floor 1, and how many times stronger each floor is
## than the one before. Far gentler than the main road: levels, training and items are all near their caps by now.
const START_DEPTH := 282
const HP_STEP := 1.026
const ATK_STEP := 1.016
## A wave that drags on longer than this many seconds angers the tower: enemies hit this % harder every second.
## Without it two sides that heal faster than they hurt would fight forever.
const FURY_AFTER := 120.0
const FURY_STEP := 3.0

## One law per land, in the order of Data.Land. It binds the whole tower: most laws help and hinder at once, so each
## one favors a different team.
const LAWS: Array[Dictionary] = [
	{"id": "gale", "name": "UI_TOWER_LAW_1", "text": "UI_TOWER_LAW_1_TEXT", "color": "a8f0c0"},
	{"id": "gloom", "name": "UI_TOWER_LAW_2", "text": "UI_TOWER_LAW_2_TEXT", "color": "b0a0ff"},
	{"id": "blaze", "name": "UI_TOWER_LAW_3", "text": "UI_TOWER_LAW_3_TEXT", "color": "ffd070"},
	{"id": "brine", "name": "UI_TOWER_LAW_4", "text": "UI_TOWER_LAW_4_TEXT", "color": "7fd8f0"},
	{"id": "bloom", "name": "UI_TOWER_LAW_5", "text": "UI_TOWER_LAW_5_TEXT", "color": "a8e070"},
	{"id": "ember", "name": "UI_TOWER_LAW_6", "text": "UI_TOWER_LAW_6_TEXT", "color": "ff9060"},
]
## Everyone attacks this % faster.
const GALE_HASTE := 25.0
## Healing on the team is this % weaker, its critical hits deal this many more points of damage.
const GLOOM_CHOKE := 40.0
const GLOOM_CRIT := 50.0
## Skills of the team recharge this % faster, enemies hit this % harder.
const BLAZE_FLOW := 30.0
const BLAZE_HIT := 15.0
## Ranged members of the team deal this % less damage, melee ones this % more.
const BRINE_RANGED := 20.0
const BRINE_MELEE := 20.0
## HP regained every second, in %.
const BLOOM_TEAM := 1.5
const BLOOM_FOES := 0.5
## HP everyone loses every second, in %. It never kills.
const EMBER_BURN := 1.0

## What the box of a boss and of a great boss holds. Each box opens only once, so the tower cannot be farmed.
const BOSS_DUST := 120
const BOSS_CORES := 3
const BOSS_MARROW := 10
const GIANT_SCROLLS := 5
const GIANT_ESSENCE := 8


## Which land a floor is in, counted from 0 without end.
static func _span(level: int) -> int:
	@warning_ignore("integer_division")
	return (level - 1) / LAND_FLOORS


## Which of the six lands a floor is in, as in Data.Land.
static func law_index(level: int) -> int:
	return _span(level) % LAWS.size()


static func law(level: int) -> Dictionary:
	return LAWS[law_index(level)]


## The main road scene whose enemies, boss and scenery this floor borrows. The boss halfway through a land is a
## different one each time that land comes around.
static func scene(level: int) -> int:
	var land := law_index(level)
	@warning_ignore("integer_division")
	var turn := _span(level) / LAWS.size()
	var last := (level - 1) % LAND_FLOORS >= FLIGHT
	return land * Data.SCENES_PER_CHAPTER + (Data.SCENES_PER_CHAPTER if last else FLIGHT + turn % FLIGHT)


static func stage(level: int) -> int:
	return (level - 1) % FLIGHT + 1


## First floor of the flight this floor belongs to, the only floors the tower can be entered from.
static func flight_start(level: int) -> int:
	return level - (level - 1) % FLIGHT


## The next floor with a boss, this one included.
static func boss_floor(level: int) -> int:
	return flight_start(level) + FLIGHT - 1


static func is_giant(level: int) -> bool:
	return level % LAND_FLOORS == 0


static func foe_hp(level: int) -> float:
	return Data.enemy_hp(START_DEPTH) * pow(HP_STEP, level - 1)


static func foe_atk(level: int) -> float:
	return Data.enemy_atk(START_DEPTH) * pow(ATK_STEP, level - 1)


## Name and effect of the law, for tooltips and titles.
static func law_text(level: int) -> String:
	var rule := law(level)
	var numbers: Array = {
		"gale": [GALE_HASTE],
		"gloom": [GLOOM_CHOKE, GLOOM_CRIT],
		"blaze": [BLAZE_FLOW, BLAZE_HIT],
		"brine": [BRINE_MELEE, BRINE_RANGED],
		"bloom": [BLOOM_TEAM, BLOOM_FOES],
		"ember": [EMBER_BURN],
	}[rule.id]
	return Loc.t(rule.text) % numbers.map(func(value: float) -> String: return str(snappedf(value, 0.1)).trim_suffix(".0"))
