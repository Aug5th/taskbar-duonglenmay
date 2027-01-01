extends RefCounted
## Simulates the battle without drawing anything. battle_view.gd reads the state to draw it,
## and tests/sim_test.gd runs it very fast to check the balance.

## kind: hit, heal, skill, death, coin, level, clear, wipe, stage_start,
## breakthrough, boss_intro, box_open, summon, blink, dodge, bolt, river, shield, echo (a skill is ready again at once), burst,
## curl, unroll, burrow, emerge, mend, storm, blast, deflate, frenzy, hook, bubble, grip,
## grow, split, camo, taunt, seed, regrow, fruit, ripen, spores, charm,
## charge, sever, choice, chosen, inherit, learned, quake, cleave, rebirth, shade, reap, fuse, dream, awake,
## ram, drum, ashes, rekindle, smash, gallop, inhale, breath, stele,
## shoot (unit just fired a projectile of kind style),
## impact (a body cultivator's heavy punch hit unit), pact (the body cultivator takes part of a hit meant for
## from), laststand, standup (the body cultivator has fallen but keeps fighting, then manages to stand up),
## relic (unit's passive treasure just took effect), invoke (the player just activated unit's treasure), lure,
## turn (the boss's health fell to a mark: it is about to begin act id), merge (what is left of a small slime went
## back into unit), shell (the blood cocoon: broken or not), pounce (the tiger leaps out of the mist at target),
## pant (the boar is out of breath after its charge), kneel, stand (the general falls to his knee, gets up again),
## ward (one of the elder's wards fell, left still hang), mark, curse (a grudge fastened on unit, then came due: it
## landed or not), venomburst (the poison on unit exploded), shards (the armor burst), petal (a flower was knocked
## off), soar, drop, swoop (the eagle rises, is brought down, dives at target), swallow, spit (the worm and target),
## crumble (the dragon's bones fall apart), unclamp (the crab's claws open), discharge (the jellyfish lets its thunder
## go), coil, uncoil (an ink arm grabs or drops target), surface (the octopus is back), lamp (the lamp broke), chomp
## (the lured target walked into the jaws), part (the snake leaves the turtle), root, uproot, season (id), hunt (an
## arrow is on its way to unit), whip (roots lash everyone), tails (the fox burned some, left are left), heat, quench
## (the hammer glows brighter, goes cold), omen (fire falls from the sky), calm (the qilin lost some of its flames),
## fly, pass (the dragon takes wing, sweeps over toward dir), choke (its breath failed), soulfire (the dragon soul
## breathes), souldive, soulhit (it dives through the team, and through unit), ascend (the dragon soul fades into the sky),
## bite (the team's spirit pet bites target), mate (the spirit pet of species id casts its skill on targets),
## trophy (the boss item id has just done something for unit), boar (the phantom boar of an item sets off), skyfire
## (fire called by an item), arrow (an item's arrow hits unit, shot by from)
signal event(kind: String, info: Dictionary)

const Data := preload("res://scripts/data.gd")
const State := preload("res://scripts/state.gd")
const Skills := preload("res://scripts/skills.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Relics := preload("res://scripts/relics.gd")
const Companions := preload("res://scripts/companions.gd")
const Tower := preload("res://scripts/tower.gd")
const Trophies := preload("res://scripts/trophies.gd")

const WIDTH := 720.0
const WALK_SPEED := 70.0
const REVIVE_TIME := 9.0

const WALK_TIME := 1.2
const NIGHT_TITLE_TIME := 3.6
const INTRO_TIME := 3.8
const BOX_TIME := 6.2
## The scene of the Stele descending, and the moment it hits the ground.
const STELE_TIME := 11.5
const STELE_LAND := 2.8
## Moon Angler's Lantern pulls enemies with at least this attack range to this distance from the hero at the front of the team.
const LURE_REACH := 100.0
const LURE_GAP := 46.0
## A qi shield made from overflow healing lasts this long after the last overflow.
const TIDE_TIME := 4.0
## The box falls, shakes, then opens at this moment.
const BOX_OPEN_AT := 1.7
## A boar backing off, charging, and trotting back to its place, in pixels per second. It never goes past this point.
const RUSH_BACK := 260.0
const RUSH_SPEED := 620.0
const RUSH_HOME := 170.0
const RUSH_END := 70.0
## Effects that a snake leaves behind with its old skin.
const STAINS: Array[String] = ["slow", "weak", "vuln", "sand"]
## Pause between two skills of the same hero, so the two moves do not overlap.
const CAST_GAP := 0.7
## Bosses are stunned for only this fraction of the duration.
const BOSS_STUN := 0.43
const DOT_TICK := 0.5
const POISON_STACKS := 3

## True Essence: when full, the Ultimate is unleashed. Basic attacks at base speed take this many seconds to
## fill it; losing a whole health bar gives this much.
const CHI_MAX := 100.0
const CHI_TIME := 48.0
const CHI_HURT := 40.0
const ULT_RANGE := 340.0
const LULL_RANGE := 245.0
## Boundless Sword Domain drops a sword on its own at this interval. Heaven Severing Slash charges this long before striking.
const DOMAIN_TICK := 0.4
const CHARGE_TIME := 3.0
## Peak Splitting Slash winds up this long before striking.
const WINDUP_TIME := 0.8
## The Fist Sage stays giant this long.
const MASTER_BODY := 4.0
## Two Ultimates of the team are at least this far apart, so each one can be seen.
const ULT_GAP := 2.5
## Myriad Shadows Return: the shadows slash for this long, one beat apart, then merge back.
const SHADE_TIME := 2.0
const SHADE_TICK := 0.2
## Netherworld Venom Lotus: each tick adds a stack of poison; the poison lasts this long after the last stack.
const LOTUS_TICK := 0.5
const LOTUS_LAST := 4.0
const PHOENIX_SPEED := 640.0
const PHOENIX_BURN := 6.0

## Grounds of Inheritance. Enemies here scale with whoever enters, so going alone is fair for anyone:
## health is measured in seconds of basic attacks, attack in % of that hero's health.
const TRIAL_POOL: Array[String] = ["thi", "oan", "matu"]
const TRIAL_FOE_HP := 3.4
const TRIAL_FOE_ATK := 1.5
## Skills also drain life, so the real amount drained is this many times what basic attacks alone would give.
const TRIAL_DRAIN := 1.5
const MASTER_HP := 88.0
const MASTER_ATK := 2.3
## If a duel runs too long the remnant soul slowly fades: each second past this point it hits harder and takes
## more damage by this %, so that two good healers do not fight forever.
const FADE_AFTER := 40.0
const FADE_RATE := 5.0
## If nothing is picked in time it picks on its own, so the game keeps running when nobody is watching.
const DOOR_TIME := 15.0
const ASK_TIME := 25.0

## Where the team's spirit pet stands: behind everyone, clear of the treasure slots at the left edge.
const MATE_HOME := 72.0
## Seconds before its first timed skill of a scene.
const MATE_FIRST_WAIT := 3.0
## Flying Bamboo waits until the first enemy is this close to the left edge.
const BAMBOO_REACH := 540.0
## Sand Toss: enemies with at least this range count as ranged.
const SAND_RANGED := 130.0
## Clear Spring heals someone who is not afflicted only below this share of health.
const WASH_BELOW := 0.8
## Dragon Breath's damage is split over this many puffs.
const BREATH_PUFFS := 5

enum Phase { WALK, FIGHT, WIPED, INTRO, BOX, CHOICE, STELE }
## State of a hero's treasure right now: not carried, passive, can be pressed now, waiting for enemies, carrier
## has fallen, already used.
enum RelicUse { NONE, PASSIVE, READY, WAIT, DOWN, SPENT }


class Unit:
	var hero := -1
	## Owner of the spirit pet, null if not a spirit pet.
	var owner: Unit
	var kind := ""
	var rank := 0
	## Own name and tint of enemies in secret realms.
	var title := ""
	var tint := Color.WHITE
	var x := 0.0
	var home := 0.0
	var front := 0.0
	var fly := 0.0
	var size := 3.0
	var hp := 1.0
	var max_hp := 1.0
	var atk := 1.0
	var crit := 0.0
	var leech := 0.0
	var taken := 1.0
	var interval := 1.0
	var reach := 30.0
	## Advance until this far from the target; 0 = stop as soon as it is within attack range.
	var stand := 0.0
	var speed := 50.0
	var backline := false
	var melee := false
	## Carried skills ("" is an empty slot), and the rank, range and cooldown of each slot.
	var loadout: Array[String] = ["", ""]
	var ranks: Dictionary = {}
	var waits: Array[float] = [0.0, 0.0]
	var cast_gap := 0.0
	## Passive stats from the skill tree (State.hero_mods).
	var mods: Dictionary = {}
	## Temporary effects: {name: [value, time left]}.
	var buffs: Dictionary = {}
	## Poison and fire: {id, source, dps, left, tick}.
	var dots: Array[Dictionary] = []
	var shield := 0.0
	var shield_left := 0.0
	## Currently forced to attack this unit.
	var taunter: Unit
	var taunted := 0.0
	## Undying Vajra has been used in this wave.
	var saved := false
	## A melee hero is chasing someone who shot at the team from out of reach. Lasts until the wave ends.
	var chasing := false
	## Stealth: enemies do not target this unit while the team has others.
	var hidden := 0.0
	## Just dashed deep into the enemy line; returns to its place when stealth ends.
	var returning := false
	var cooldown := 0.0
	## Cooldown of the first skill slot; bosses only use this slot.
	var skill_left: float:
		get:
			return waits[0]
		set(value):
			waits[0] = value
	## Skills the boss knows, used in turn.
	var skills: Array[String] = []
	var next_skill := 0
	## Stats specific to the enemy type (Data.ENEMIES); empty for cultivators and spirit pets.
	var info: Dictionary = {}
	## The boss that summoned this enemy.
	var master: Unit
	## An armored beast is curled up and rolling into battle, not yet unrolled to attack.
	var rolling := false
	## Has already curled up once; a great boss has already used its own move.
	var curled := false
	var raged := false
	## Stages of a main road boss still to come: {at (% HP left), id}. staged: it had some to begin with.
	var acts: Array[Dictionary] = []
	var staged := false
	## Time left changing stage (cannot be hurt), and the act that begins after it. begun: acts so far, in order.
	var turning := 0.0
	var turn := ""
	var begun: Array[String] = []
	## What it is in the middle of: "split", "cocoon", "gone" (in the mist), "back", "paw", "rush", "pant", "home" or "".
	var stance := ""
	var clock := 0.0
	var clock_full := 1.0
	## Units already hit in this charge.
	var swept: Array[Unit] = []
	## Health lost since the current act began, seconds until an act that repeats comes again, and until its next tick.
	var effort := 0.0
	var again := 0.0
	var pulse := 0.0
	## Wards hanging around the elder, flowers on the cactus and hits taken since the last one fell, whole armor.
	var wards := 0
	var blooms := 0
	var pecks := 0
	var plated := false
	## Who the boss has cursed or swallowed, and how long it still lasts.
	var victim: Unit
	var victim_left := 0.0
	## Heroes in the crab's claws, and how long it still holds them.
	var held: Array[Unit] = []
	var held_left := 0.0
	## Swells in a row so far, hits gathered as thunder, and the season the flower queen is in ("bloom", "wither").
	var chain := 0
	## Heats of the hammer, or flames on the qilin's back; time the current act has lasted; whether it was stunned a
	## moment ago; whether the dragon's breath was choked.
	var heat := 0
	var lasted := 0.0
	## How long the dragon's lair has been on fire.
	var burning := 0.0
	var dazed := false
	var choked := false
	var charge := 0
	var season := ""
	## % of damage stopped by something that still stands, set anew every tick.
	var cover := 0.0
	## What must be destroyed while the boss is down on its knee, or it comes back.
	var pledge := ""
	## Height it hovers at when not soaring.
	var perch := 0.0
	## Sand worm: lying under the sand (cannot be hit), number of bites done, time left lying still.
	var buried := false
	var bites := 0
	var dive := 0.0
	## Cooldown until the next heal of support enemies and of the boss that feeds on its beetles.
	var aid := 0.0
	## Swell Burst: time left before a swelling boss explodes.
	var fuse := 0.0
	## A fire bull is charging into battle and has not rammed anyone yet.
	var charging := false
	## A dragon inhaling or breathing fire: time left, and number of breath ticks done.
	var breath := 0.0
	var puffs := 0
	## The fire has left its mouth; the dragon soul has set off on its dive.
	var blown := false
	var dived := false
	## Ash pile: the crow will revive from this {rank, max_hp, atk, size, reach, speed}.
	var embers: Dictionary = {}
	## Rewards are multiplied by this (ash piles and revived crows give nothing extra).
	var spoils := 1.0
	## How many % attack has gone up from the start through growth (Sproutling, Evergrowth King, World Tree).
	var gain := 0.0
	## Damage the bark takes off each direct hit.
	var bark := 0.0
	## A young Sporefolk, split off from a dead one; does not split again.
	var bud := false
	## Rebirth seed: on death, stands back up once with this % health. 0 means no seed.
	var seed := 0.0
	## Once reborn it takes no more seeds, so the battle cannot go on forever.
	var regrown := false
	## Put to sleep by spores: stunned until hit.
	var asleep := false
	## Time left charmed: stands still and attacks teammates.
	var charm := 0.0
	## Fused giant beast: the spirit pets that merged into it, time left, and strength compared to the whole pack added together.
	var fused: Array[String] = []
	var fuse_left := 0.0
	var fuse_power := 1.0
	## Butterfly Dream: time left dreaming, damage stored up, and who lulled it: {source, power, echo}.
	var dream := 0.0
	var dreamt := 0.0
	var dreamer: Dictionary = {}
	## Carried Ultimate ("" means none), its layer, current True Essence, and time left charging Heaven Severing Slash.
	var ult := ""
	var ult_rank := 0
	var chi := 0.0
	var channel := 0.0
	## Time left winding up Peak Splitting Slash.
	var windup := 0.0
	## Carried treasure ("" means none), cooldown of Hundred Flower Parasol, and how long the hero has stood still.
	var relic := ""
	## Boss items worn: {id: value}, see trophies.gd. Everything down to `ghosted` is what those items keep track of.
	var kit: Dictionary = {}
	## Bloodwing Cloak: whether the cocoon was used in this wave. Shed Snakeskin: whether it was used in this stage.
	var cocooned := false
	var cocoon_wait := 0.0
	var molted := 0
	## Triple Talisman: how many hang around the wearer.
	var charms := 0
	## Weeping Silk: seconds until the next mark, who is marked, seconds until it bursts, damage gathered so far.
	var curse := 0.0
	var cursed: Unit
	var cursed_left := 0.0
	var stored := 0.0
	## Iron Boar Tusk: the boar of this wave has not set off yet.
	var boar := false
	## Scorpion Hook: layers of venom on this enemy.
	var venom := 0
	## Steelscale Mail: what the scales still soak, and seconds until broken ones grow back.
	var plate := 0.0
	var plate_wait := 0.0
	## Tortoise-Snake Shell: damage held back, as [{left, dps}].
	var debts: Array[Dictionary] = []
	## Eaglewing Blade: basic attacks so far, and whether this one swoops.
	var dives := 0
	var diving := false
	## Spinefish Robe: % HP lost since it last swelled.
	var bruise := 0.0
	## Ink Elder's Brush: strength of the skill being cast, below 1 while it is being redrawn.
	var redraw := 1.0
	## Evergreen Vine: waves cleared in this scene.
	var vines := 0
	## Earthforge Hammer: seconds left of each heat.
	var heats: Array[float] = []
	## Ancestral Totem Staff: seconds the totem still stands.
	var totem := 0.0
	## Forest Star Bow: seconds until the next arrow, and damage dealt since the last.
	var arrow := 0.0
	var arrow_sum := 0.0
	## Slime Heart: seconds until a new slime once the old one broke.
	var slime_wait := 0.0
	## Tiger Ghost Pendant: ghosts this boss has already given for its lost health.
	var ghosted := 0
	## Items at their highest rarity, which have awakened (Trophies.AWAKE), and what their powers keep track of.
	var peaks: Array[String] = []
	## Slimes: how many times the first one has split to make this one.
	var splits := 0
	var boar_wait := 0.0
	var ward_wait := 0.0
	var deathless := false
	var snap_wait := 0.0
	var stone_wait := 0.0
	var veil := 0.0
	var rooted := 0.0
	## The body cultivator's Blood Fury, time since last attacking or being hit, consecutive basic attacks, time left
	## standing after falling (Fight Past Death) and time left as a giant (Eight Wastes War Body).
	var blood := 0.0
	var calm := 0.0
	var combo := 0
	var last := 0.0
	var body := 0.0
	## Whether Vajra Body has already triggered in this wave.
	var ironed := false
	## This ranged enemy has already been pulled by Moon Angler's Lantern.
	var lured := false
	var stun := 0.0
	var moving := false
	var dead := false
	var revive := 0.0
	# Only used for drawing.
	var flash := 0.0
	var lunge := 0.0
	var age := 0.0
	## 1 = facing right, -1 = facing left.
	var facing := 1.0
	## Distance to the target of the last strike.
	var strike := 0.0

	## Scene boss or the great boss at the end of a chapter.
	func is_boss() -> bool:
		return rank >= 2

	func is_giant() -> bool:
		return rank == 3

	func is_hero() -> bool:
		return hero >= 0

	## Nothing can hurt it now: changing stage, or not really there.
	func is_untouchable() -> bool:
		return turning > 0.0 or is_absent()

	## Not a target for anyone: in the mist, on its knee behind the banner, under the sand, or a hero inside the worm.
	func is_absent() -> bool:
		return stance in ["gone", "kneel", "dive", "eaten", "ink", "flight"]

	func set_stance(id: String, time := 0.0) -> void:
		stance = id
		clock = time
		clock_full = maxf(time, 0.01)

	func item(id: String) -> float:
		return float(kit.get(id, 0.0))

	func peak(id: String) -> bool:
		return id in peaks

	func mod(stat: String) -> float:
		return float(mods.get(stat, 0.0))

	func buff(stat: String) -> float:
		return float(buffs[stat][0]) if buffs.has(stat) else 0.0

	## Effects with the same name do not stack: keep the stronger value and the longer duration.
	func add_buff(stat: String, value: float, time: float) -> void:
		var old: Array = buffs.get(stat, [0.0, 0.0])
		buffs[stat] = [maxf(value, old[0]), maxf(time, old[1])]

	func dotted(id: String) -> bool:
		# The poison of Netherworld Venom Lotus counts as poison too.
		return dots.any(func(dot: Dictionary) -> bool: return dot.id == id or (id == "poison" and dot.id == "lotus"))

	## Cultivator or spirit pet, as opposed to an enemy.
	func is_ally() -> bool:
		return hero >= 0 or owner != null


class Shot:
	var x := 0.0
	var y := 0.0
	var from_x := 0.0
	var from_y := 0.0
	var target: Unit
	var source: Unit
	var damage := 0.0
	var crit := false
	var splash := 0.0
	var style := ""
	var t := 0.0
	var duration := 0.3
	## Basic attack, triggers the skill tree's "basic attack" effects.
	var swoop := false
	var basic := false
	## A main attack, drawn bigger.
	var big := false
	## On hit adds one stack of poison, each stack draining this % of attack per second.
	var venom := 0.0
	## On hit the target is numbed (attacks slower) or inked (attacks weaker) by this %.
	var numb := 0.0
	var ink := 0.0
	## On hit that hero's skills recharge this many seconds later.
	var sap := 0.0
	## On hit the target catches fire: % of attack per second, and it burns for this many seconds.
	var scorch := 0.0
	var scorch_time := Data.SCORCH_TIME
	## On hit stuns for this many seconds (lava pillar).
	var stun := 0.0


## A spell area that stays on the field: sword array, poison mist, sea of fire, spirit qi rain. foe: enemy fire
## that burns our side.
class Zone:
	var style := ""
	var source: Unit
	var x := 0.0
	var radius := 80.0
	var power := 0.0
	var slow := 0.0
	var heal := 0.0
	var left := 5.0
	var tick := 0.0
	var age := 0.0
	var foe := false
	## Laid by a great dragon: its flames stand tall.
	var blaze := false
	## Still being laid: which way its maker flies (0 once done), and how far it has come. Only what is behind it burns.
	var way := 0.0
	var edge := 0.0

	func covers(at: float) -> bool:
		return absf(at - x) <= radius and (way == 0.0 or (at - edge) * way <= 0.0)


var state: State
## The heroes in battle, front one first.
var heroes: Array[Unit] = []
## Spirit pets currently summoned.
var pets: Array[Unit] = []
## Slimes and flags set up by boss items: enemies can hit them, nothing heals them.
var props: Array[Unit] = []
## Ghosts of slain enemies: {source, left}.
var ghosts: Array[Dictionary] = []
## What boss items keep track of for the whole team. Thorn Blossom: flowers left in this wave.
var flowers := 0
## Sandworm Egg: seconds until it is hungry again.
var egg := 0.0
## Violet Thunder Pearl: charges, and the damage of the hits that made them.
var bolt_hits := 0
var bolt_sum := 0.0
## Abyssal Lantern and Fan of Bloom and Wither: where they are in their cycles.
var lamp := 0.0
var tide := 0.0
## Bifang Plume: seconds until fire rains down.
var omen := 0.0
## Flame Fox Tail: tails left in this scene.
var tails := int(Trophies.RULES.fox_tails)
## Qilin Robe: someone fell in this wave. Flame Dragon Halberd: how long the wave has lasted.
var angry := false
var wave_time := 0.0
## Powers of awakened items waiting for the blow that set them off to be over.
var _later: Array[Callable] = []
## Heat gathered in earlier waves of this stage (Flame Dragon Halberd), seconds until the next flower and the next tail.
var old_heat := 0.0
var flower_wait := 0.0
var tail_wait := 0.0
## The team's spirit pet, null if there is none. Kept out of friends(), so enemies never target it.
var mate: Unit
## Souls held by Youming, and the time until each remaining puff of Chiyan's breath.
var mate_souls := 0
var mate_breath: Array[float] = []
var _mate_wait := 0.0
## This wave: whether Flying Bamboo is still unused, breaths taken, and souls already given by the boss's lost health.
var _mate_ready := false
var _mate_fired := 0
var _mate_lost := 0
var enemies: Array[Unit] = []
var shots: Array[Shot] = []
var zones: Array[Zone] = []
var phase := Phase.WALK
var wave := 1
var scroll := 0.0
var timer := 1.2
## Items in the Treasure Box being opened; they go to the bag only when opening finishes. Each is
## {kind, ...}, see State.gain_loot.
var box_items: Array[Dictionary] = []
## Walking the first part of a scene, while the scene name is shown.
var night_title := false
## Time left of the sandstorm summoned by the desert great boss.
var storm := 0.0
var _storm_tick := 0.0
var _storm_source: Unit
## Time the water stays high after the ocean great boss's tsunami.
var flood := 0.0
## The open sword domain: {source, left, tick, power}. {} means none. It carries over to the next wave.
var domain: Dictionary = {}
## The avatar shielding the whole side: {source, left, stored (damage absorbed), guard, power, back}.
var titan: Dictionary = {}
## The fire phoenix flying across the field: {source, x, dir, done (units already swept), power, burn, heal}.
var phoenix: Dictionary = {}
## The shadows of Myriad Shadows Return: {source, left, tick, power, final}.
var shades: Dictionary = {}
## The blooming venom lotus: {source, left, tick, venom}.
var lotus: Dictionary = {}
var _ult_wait := 0.0
var _duel := 0.0
## Choices waiting in the Grounds of Inheritance. Trial 1: {door}. Trial 2: {boon, text}.
var choices: Array[Dictionary] = []
## The remnant soul's question in trial 2.
var question := ""
## The fork being approached in trial 1 (counted from 0) and the insight gained so far.
var room := 0
var wit := 0
var _stage_key := -1
## Law of the tower floor being fought ("" outside the tower), and how long the current wave has lasted.
var law := ""
var siege := 0.0
## Active treasures already used in this scene.
var _spent_relics: Array[String] = []
## How much longer Reverse Scale Mirror keeps revealing enemy weak points.
var mirror := 0.0
## Every hero, including resting ones, so health and cooldowns are not lost when the team changes.
var _roster: Array[Unit] = []
var _team: Array[int] = []


func _init(game_state: State) -> void:
	state = game_state
	for i in Data.HEROES.size():
		var unit := Unit.new()
		var base: Dictionary = Data.HEROES[i]
		unit.hero = i
		unit.kind = base.id
		unit.front = base.front
		unit.reach = base.range
		unit.speed = base.speed
		unit.taken = base.taken
		unit.melee = base.melee
		_roster.append(unit)
	state.broke.connect(_on_broke)
	refresh_stats()
	restart_stage()


func _on_broke(index: int, gain: Dictionary) -> void:
	event.emit("breakthrough", {"unit": _roster[index], "hp": gain.hp, "atk": gain.atk})


## Rearranges the line to the formation the player picked. Newcomers run in from the left edge.
func _sync_team() -> void:
	var before := heroes
	_team = state.fighters().duplicate()
	heroes = []
	for index in _team:
		heroes.append(_roster[index])
	heroes.sort_custom(func(a: Unit, b: Unit) -> bool: return Data.HEROES[a.hero].line < Data.HEROES[b.hero].line)
	for i in heroes.size():
		var unit := heroes[i]
		unit.home = Data.FORMATION[i]
		unit.front = maxf(unit.home, Data.HEROES[unit.hero].front)
		if not unit in before:
			unit.x = -30.0
			_settle(unit)
	pets = pets.filter(func(pet: Unit) -> bool: return pet.owner in heroes)
	_dress_mate()


## Clears all temporary battle states.
func _settle(unit: Unit) -> void:
	if unit.channel > 0.0 or unit.windup > 0.0:
		# If enemies run out in the middle of charging, keep the True Essence for the next wave.
		unit.channel = 0.0
		unit.windup = 0.0
		unit.chi = CHI_MAX
	unit.stun = 0.0
	unit.asleep = false
	unit.dream = 0.0
	unit.charm = 0.0
	unit.chasing = false
	unit.hidden = 0.0
	unit.returning = false
	unit.stance = ""
	unit.lunge = 0.0
	unit.facing = 1.0
	unit.body = 0.0
	if unit.last > 0.0:
		_stand_up(unit)


## The whole team and the spirit pets.
func friends() -> Array[Unit]:
	var result := heroes.duplicate()
	result.append_array(pets)
	return result


## Everyone and everything an enemy can hit: friends() and what boss items have set up.
func marks() -> Array[Unit]:
	var result := friends()
	result.append_array(props)
	return result


# --- Boss items -----------------------------------------------------------------

func _wearer(id: String) -> Unit:
	for unit in heroes:
		if unit.kit.has(id):
			return unit
	return null


## The hero wearing this item if it has awakened and they are still standing. Null if nobody.
func _peak(id: String) -> Unit:
	var unit := _wearer(id)
	return unit if unit != null and not unit.dead and unit.peak(id) else null


## The power of an awakened item at work at this unit. look: how the drawing side shows it.
func _show_peak(unit: Unit, id: String, look: String) -> void:
	event.emit("peak", {"unit": unit, "id": id, "look": look})


## An enemy loses this % of its full health, a boss less.
func _scorch(foe: Unit, share: float) -> void:
	_smite(foe, foe.max_hp * share / 100.0 * (Trophies.AWAKE.boss_share / 100.0 if foe.is_boss() else 1.0))


func _scorch_near(center: Unit, share: float, reach: float) -> void:
	for foe in _on_screen(enemies):
		if absf(foe.x - center.x) <= reach:
			_scorch(foe, share)


## Gives a hero back % of their health.
func _gift(ally: Unit, percent: float) -> void:
	if ally.dead:
		return
	var amount := ally.max_hp * percent / 100.0 * _heal_rate(ally)
	_restore(ally, amount)
	event.emit("heal", {"unit": ally, "amount": amount})


func _nearest_prey(unit: Unit, reach: float) -> Unit:
	return _nearest(unit, _within(unit, enemies, reach).filter(func(foe: Unit) -> bool: return not foe.is_untouchable()))


## How long the lantern stays out.
func _dark_time() -> float:
	return Trophies.AWAKE.lamp_dark if _peak("cauvuong") != null else Trophies.RULES.lamp_dark


## The powers that run on time. before: where the lantern and the wave stood a moment ago.
func _peaks_step(dt: float, before: Dictionary) -> void:
	var due := _later
	_later = []
	for act in due:
		act.call()
	var near := _on_screen(enemies)
	var keeper := _peak("cauvuong")
	if keeper != null and before.lamp < _dark_time() and lamp >= _dark_time() and not near.is_empty():
		# The light comes back all at once.
		_show_peak(keeper, "cauvuong", "flash")
		for foe in near:
			_stun(foe, Trophies.AWAKE.flash)
	keeper = _peak("hoalong")
	if keeper != null and floorf(wave_time / Trophies.AWAKE.dragon_every) > floorf(before.wave / Trophies.AWAKE.dragon_every) and not near.is_empty():
		_show_peak(keeper, "hoalong", "dragon")
		for foe in near:
			_scorch(foe, Trophies.AWAKE.dragon)
	keeper = _peak("covuong")
	if keeper != null:
		for foe in near:
			if foe.buff("spore") <= 0.0:
				_show_peak(foe, "covuong", "spores")
			foe.add_buff("spore", keeper.item("covuong") * Trophies.AWAKE.spore_times, Trophies.RULES.spore_time)
	if _peak("thulao") != null and flowers < int(Trophies.RULES.flowers):
		flower_wait -= dt
		if flower_wait <= 0.0:
			flower_wait = Trophies.AWAKE.flower_again
			flowers += 1
	if _peak("viemho") != null and tails < int(Trophies.RULES.fox_tails):
		tail_wait -= dt
		if tail_wait <= 0.0:
			tail_wait = Trophies.AWAKE.tail_again
			tails += 1
	for unit in heroes:
		unit.snap_wait = maxf(0.0, unit.snap_wait - dt)
		unit.stone_wait = maxf(0.0, unit.stone_wait - dt)
		if unit.cocoon_wait > 0.0:
			unit.cocoon_wait -= dt
			if unit.cocoon_wait <= 0.0:
				unit.cocooned = false
		if unit.dead:
			continue
		if unit.peak("truvuong") and not unit.boar:
			unit.boar_wait -= dt
			if unit.boar_wait <= 0.0 and not near.is_empty():
				unit.boar_wait = Trophies.AWAKE.boar_every
				event.emit("boar", {"unit": unit, "back": true})
				_show_peak(near[0], "truvuong", "smash")
				for foe in near:
					_smite(foe, foe.max_hp * unit.item("truvuong") / 100.0 * Trophies.AWAKE.boar_share / 100.0)
		if unit.peak("truonglao") and unit.charms < 3:
			unit.ward_wait -= dt
			if unit.ward_wait <= 0.0:
				unit.ward_wait = Trophies.AWAKE.ward_every
				unit.charms += 1


## The qilin runs down everyone who had a hand in a hero's fall.
func _charge_qilin() -> void:
	var keeper := _peak("hoakylan")
	if keeper == null:
		return
	_show_peak(keeper, "hoakylan", "qilin")
	for foe in _on_screen(enemies):
		_scorch(foe, Trophies.AWAKE.qilin)
		if not foe.is_boss() and not foe.dead and not foe.info.has("still"):
			foe.x = minf(foe.x + Trophies.AWAKE.qilin_push, WIDTH - 20.0)


## A ghost that leaves throws itself at the nearest enemy and bursts.
func _fling_ghost(master: Unit) -> void:
	if not master.peak("sonquan") or master.dead:
		return
	_later.append(func() -> void:
		var prey := _nearest_prey(master, WIDTH)
		if prey == null:
			return
		_show_peak(prey, "sonquan", "ghost")
		var struck := _around(prey, Trophies.AWAKE.ghost_range)
		struck.append(prey)
		for foe in struck:
			_hit(master, foe, master.atk * Trophies.AWAKE.ghost_hit / 100.0, false, "item"))


## An enemy that falls passes its venom on to those around it.
func _peak_death(foe: Unit) -> void:
	if foe.venom <= 0 or _peak("hatvuong") == null:
		return
	var others := _around(foe, Trophies.AWAKE.near)
	if not others.is_empty():
		_show_peak(foe, "hatvuong", "venom")
	for other in others:
		other.venom = mini(int(Trophies.AWAKE.venom_most), other.venom + foe.venom)


## How much whole scales soak.
func full_plate(unit: Unit) -> float:
	return unit.max_hp * unit.item("giapvuong") * (Trophies.AWAKE.plate_times if unit.peak("giapvuong") else 1.0) / 100.0


## Strength of bare dragon bones, in %.
func _bones(unit: Unit) -> float:
	return unit.item("longvuong") * (Trophies.AWAKE.bone_times if unit.peak("longvuong") else 1.0)


## Whether the dragon bones of this hero show. Awakened, they always do.
func is_bare(unit: Unit) -> bool:
	return unit.item("longvuong") > 0.0 and (unit.hp < unit.max_hp * Trophies.RULES.bone_below / 100.0 or unit.peak("longvuong"))


## Strength of a shade in % of its living self.
func _shade_power() -> float:
	var unit := _wearer("quyvuong")
	return unit.item("quyvuong") * (Trophies.AWAKE.shade_times if unit.peak("quyvuong") else 1.0)


## Whether this fallen hero fights on as a shade.
func is_shade(unit: Unit) -> bool:
	return phase == Phase.FIGHT and unit.dead and unit.revive > 0.0 and _wearer("quyvuong") != null


## The abyssal lantern is out.
func is_dark() -> bool:
	return phase == Phase.FIGHT and lamp < _dark_time() and _live("cauvuong") > 0.0


## Tells the drawing side that this item has just done something for this unit.
func _show_trophy(unit: Unit, id: String) -> void:
	event.emit("trophy", {"unit": unit, "id": id})


func _add_prop(owner: Unit, kind: String, x: float, share: float) -> void:
	var prop := Unit.new()
	prop.owner = owner
	prop.kind = kind
	# Smaller than the bosses' own.
	prop.size = 1.3 if kind == "chienky" else 2.0
	prop.x = x
	prop.home = x
	prop.max_hp = owner.max_hp * share / 100.0
	prop.hp = prop.max_hp
	props.append(prop)


## The value of an item worn by someone still standing, 0 if nobody.
func _live(id: String) -> float:
	var unit := _wearer(id)
	return unit.item(id) if unit != null and not unit.dead else 0.0


## Straight damage from an item, already worked out: nothing raises or lowers it.
func _smite(foe: Unit, amount: float) -> void:
	if foe.dead or foe.is_untouchable() or foe.buried:
		return
	var real := minf(foe.hp, amount)
	event.emit("hit", {"unit": foe, "source": heroes[0], "amount": real, "crit": false, "tag": "item"})
	foe.hp -= real
	foe.flash = 1.0
	if not foe.acts.is_empty() and foe.hp <= foe.max_hp * float(foe.acts[0].at) / 100.0:
		foe.hp = maxf(1.0, foe.max_hp * float(foe.acts[0].at) / 100.0)
		_turn(foe)
	_bleed_ghost(foe)
	if foe.hp <= 0.0:
		_kill(foe)
		_raise_ghost()


## Held back damage comes due. It ignores armor, but the usual last chances still count.
func _pay(unit: Unit, amount: float) -> void:
	var blocked := minf(unit.shield, amount)
	unit.shield -= blocked
	unit.hp -= amount - blocked
	if unit.hp <= 0.0:
		unit.hp = 0.5
		if not enemies.is_empty():
			_hit(enemies[0], unit, 1.0 + unit.max_hp * 0.01, false, "debt")


func _items_team_step(dt: float) -> void:
	var before := {"lamp": lamp, "wave": wave_time}
	wave_time += dt
	egg = maxf(0.0, egg - dt)
	lamp = fmod(lamp + dt, Trophies.RULES.lamp_every)
	tide = fmod(tide + dt, Trophies.RULES.season * 2.0)
	_peaks_step(dt, before)
	# Awakened, both seasons are there at once.
	if _live("hoahau") > 0.0 and (tide >= Trophies.RULES.season or _peak("hoahau") != null):
		for ally in _alive(heroes):
			_restore(ally, ally.max_hp * (Trophies.AWAKE.bloom if _peak("hoahau") != null else Trophies.RULES.bloom) / 100.0 * dt * _heal_rate(ally))
	if _live("tatphuong") > 0.0:
		omen -= dt
		var near := _on_screen(enemies)
		if omen <= 0.0 and not near.is_empty():
			omen = Trophies.RULES.omen_every if _peak("tatphuong") == null else Trophies.AWAKE.sky_every
			event.emit("skyfire", {})
			var spared: float = Trophies.RULES.omen_boss if _peak("tatphuong") == null else 100.0
			if _peak("tatphuong") != null:
				_show_peak(_peak("tatphuong"), "tatphuong", "dragon")
			for foe in near:
				_smite(foe, foe.max_hp * _live("tatphuong") / 100.0 * (spared / 100.0 if foe.is_boss() else 1.0))
	for unit in heroes:
		unit.totem = maxf(0.0, unit.totem - dt)
		if unit.item("giapvuong") > 0.0 and unit.plate <= 0.0 and not unit.dead:
			unit.plate_wait -= dt
			if unit.plate_wait <= 0.0:
				unit.plate = full_plate(unit)
		for i in range(unit.heats.size() - 1, -1, -1) if not unit.peak("luyenkhi") else []:
			unit.heats[i] -= dt
			if unit.heats[i] <= 0.0:
				unit.heats.remove_at(i)
		if not unit.debts.is_empty() and not unit.dead:
			var due := 0.0
			for debt in unit.debts:
				due += debt.dps * minf(dt, debt.left)
				debt.left -= dt
			unit.debts = unit.debts.filter(func(debt: Dictionary) -> bool: return debt.left > 0.0)
			_pay(unit, due)
		if unit.item("nhayvuong") > 0.0 and not unit.dead and not props.any(func(prop: Unit) -> bool: return prop.owner == unit and prop.kind == "nhaycon"):
			unit.slime_wait -= dt
			if unit.slime_wait <= 0.0:
				unit.slime_wait = Trophies.RULES.slime_again
				_add_prop(unit, "nhaycon", heroes[0].home + Trophies.RULES.slime_gap, unit.item("nhayvuong"))
				_show_trophy(unit, "nhayvuong")
		if unit.item("tienvuong") > 0.0 and not unit.dead:
			unit.arrow -= dt
			if unit.arrow <= 0.0:
				var power := unit.arrow_sum * unit.item("tienvuong") / 100.0
				unit.arrow = Trophies.RULES.arrow_every
				unit.arrow_sum = 0.0
				if unit.peak("tienvuong"):
					if power > 0.0 and not _on_screen(enemies).is_empty():
						_show_peak(unit, "tienvuong", "rise")
					for foe in _on_screen(enemies):
						event.emit("arrow", {"unit": foe, "from": unit})
						_smite(foe, power * Trophies.AWAKE.rain_times)
					continue
				for i in int(Trophies.RULES.arrow_chain):
					var prey: Unit = null
					for foe in _on_screen(enemies):
						if not foe.is_untouchable() and (prey == null or foe.hp < prey.hp):
							prey = foe
					if prey == null or power <= 0.0:
						break
					event.emit("arrow", {"unit": prey, "from": unit})
					_smite(prey, power)
					if not prey.dead:
						break


## A hero has just used a skill.
func _items_cast(unit: Unit) -> void:
	if unit.item("daivu") > 0.0:
		if unit.totem <= 0.0:
			_show_trophy(unit, "daivu")
			if unit.peak("daivu"):
				_show_peak(unit, "daivu", "rise")
		unit.totem = Trophies.RULES.totem if not unit.peak("daivu") else INF
	if unit.item("luyenkhi") > 0.0:
		unit.heats.append(Trophies.RULES.heat_time)
		if unit.peak("luyenkhi") and unit.heats.size() == int(Trophies.AWAKE.heat_most):
			_show_peak(unit, "luyenkhi", "smash")
		if unit.heats.size() > int(Trophies.AWAKE.heat_most if unit.peak("luyenkhi") else Trophies.RULES.heat_most):
			unit.heats.pop_front()
	omen -= Trophies.RULES.omen_skill


## The fox burns a tail to put a fallen teammate back on their feet.
func _burn_tail(unit: Unit) -> bool:
	var keeper := _wearer("viemho")
	if keeper == null or keeper == unit or keeper.dead or tails <= 0 or not unit.is_hero():
		return false
	if tails == int(Trophies.RULES.fox_tails):
		tail_wait = Trophies.AWAKE.tail_again
	tails -= 1
	_show_trophy(unit, "viemho")
	if keeper.peak("viemho"):
		_show_peak(unit, "viemho", "bloom")
	unit.last = 0.0
	unit.stun = 0.0
	unit.charm = 0.0
	unit.dots.clear()
	unit.debts.clear()
	unit.hp = unit.max_hp * (Trophies.AWAKE.tail_hp if keeper.peak("viemho") else keeper.item("viemho")) / 100.0
	return true


## New items, like a new Ultimate, count from the next stage. The Grounds of Inheritance test the one who enters, so
## there they stay dormant like treasures.
func _items_stage() -> void:
	for unit in _roster:
		unit.kit = state.hero_kit(unit.hero) if state.trial_hero < 0 else {}
		unit.peaks.assign(state.hero_peaks(unit.hero) if state.trial_hero < 0 else [])
		unit.deathless = false
		unit.totem = 0.0
		unit.heats.clear()
		unit.molted = 0
		unit.vines = ((state.scene_stage() if state.secret < 0 else state.secret_stage) - 1) * Data.WAVES_PER_STAGE
	old_heat = 0.0
	if state.is_first_stage():
		tails = int(Trophies.RULES.fox_tails)
	refresh_stats()


func _items_wave() -> void:
	props.clear()
	flowers = int(Trophies.RULES.flowers) if _wearer("thulao") != null else 0
	angry = false
	old_heat += wave_time
	wave_time = 0.0
	_later.clear()
	flower_wait = Trophies.AWAKE.flower_again
	for unit in heroes:
		unit.debts.clear()
		unit.boar_wait = Trophies.AWAKE.boar_every
		unit.ward_wait = Trophies.AWAKE.ward_every
		unit.slime_wait = Trophies.RULES.slime_again
		unit.plate = full_plate(unit)
	for unit in heroes:
		unit.cocooned = false
		unit.boar = unit.item("truvuong") > 0.0
		unit.charms = 3 if unit.item("truonglao") > 0.0 else 0
		if unit.dead:
			continue
		if unit.item("nhayvuong") > 0.0:
			_add_prop(unit, "nhaycon", heroes[0].home + Trophies.RULES.slime_gap, unit.item("nhayvuong"))
		if unit.item("thituong") > 0.0:
			_add_prop(unit, "chienky", heroes[0].home - 30.0, Trophies.RULES.flag_hp)


func _items_wave_end() -> void:
	for unit in heroes:
		unit.debts.clear()
		if unit.item("mocvuong") > 0.0:
			unit.vines += 1
			if unit.peak("mocvuong") and not unit.dead:
				_show_peak(unit, "mocvuong", "bloom")
			refresh_stats()
	for prop in props:
		if prop.kind == "nhaycon" and prop.splits == 0 and not prop.dead and not prop.owner.dead:
			_restore(prop.owner, prop.owner.max_hp * Trophies.RULES.slime_heal / 100.0 * _heal_rate(prop.owner))
	props.clear()
	for unit in heroes:
		unit.cursed = null


func _items_step(dt: float) -> void:
	_items_team_step(dt)
	for prop in props:
		if prop.kind == "nhaycon" and not prop.dead and prop.stance == "":
			var lead: float = prop.x
			for ally in heroes:
				if not ally.dead:
					lead = maxf(lead, ally.x + Trophies.RULES.slime_gap)
			prop.x = move_toward(prop.x, minf(lead, WIDTH - 60.0), 140.0 * dt)
	for prop: Unit in props.duplicate():
		if not prop.dead:
			continue
		if prop.kind != "nhaycon" or not prop.owner.peak("nhayvuong"):
			continue
		_show_peak(prop, "nhayvuong", "split")
		_scorch_near(prop, Trophies.AWAKE.slime_acid, Trophies.AWAKE.near)
		for side: float in [-14.0, 14.0] if prop.splits < int(Trophies.AWAKE.slime_twice) else []:
			_add_prop(prop.owner, "nhaycon", prop.x + side, prop.owner.item("nhayvuong") * pow(Trophies.AWAKE.slime_half / 100.0, prop.splits + 1))
			props[-1].splits = prop.splits + 1
			props[-1].size = 2.0 - 0.4 * (prop.splits + 1)
	props = props.filter(func(u: Unit) -> bool: return not u.dead)
	for unit in heroes:
		if unit.boar and not unit.dead:
			var near := _on_screen(enemies)
			if not near.is_empty() and near.any(func(foe: Unit) -> bool: return foe.x <= Trophies.RULES.boar_at):
				unit.boar = false
				event.emit("boar", {"unit": unit})
				for foe in near:
					_smite(foe, foe.max_hp * unit.item("truvuong") / 100.0)
					if not foe.is_boss() and not foe.dead and not foe.info.has("still"):
						foe.x = minf(foe.x + Trophies.RULES.boar_push, WIDTH - 20.0)
		if unit.item("oannuong") > 0.0:
			unit.curse -= dt
			if unit.cursed != null:
				unit.cursed_left -= dt
				if unit.cursed.dead:
					var heir := _nearest_prey(unit.cursed, 360.0) if unit.peak("oannuong") and unit.stored > 0.0 and not unit.dead else null
					unit.cursed = heir
					if heir != null:
						# The grief passes on with all it has gathered.
						unit.cursed_left = maxf(unit.cursed_left, Trophies.AWAKE.curse_least)
						_show_peak(heir, "oannuong", "curse")
				elif unit.cursed_left <= 0.0:
					var prey := unit.cursed
					unit.cursed = null
					var full := prey.hp
					event.emit("burst", {"unit": prey})
					_hit(unit, prey, unit.stored * unit.item("oannuong") * (Trophies.AWAKE.grief_times if unit.peak("oannuong") else 1.0) / 100.0, false, "curse")
					var gift: float = maxf(0.0, full - maxf(0.0, prey.hp)) * Trophies.RULES.lament / 100.0
					for ally in _alive(heroes):
							_restore(ally, gift * _heal_rate(ally))
			elif unit.curse <= 0.0 and not unit.dead:
				var best: Unit = null
				for foe in _within(unit, enemies, 360.0):
					if best == null or foe.hp > best.hp:
						best = foe
				if best != null:
					unit.cursed = best
					unit.cursed_left = Trophies.RULES.curse_time
					event.emit("trophy", {"unit": best, "id": "oannuong"})
					unit.curse = Trophies.RULES.curse_every if not unit.peak("oannuong") else Trophies.RULES.curse_time + Trophies.AWAKE.grief_every
					unit.stored = 0.0
	for ghost in ghosts:
		ghost.left -= dt
		if ghost.left <= 0.0:
			_fling_ghost(ghost.source)
	ghosts = ghosts.filter(func(ghost: Dictionary) -> bool: return ghost.left > 0.0)


## What items do when a hero has lost health. health: the share it had before.
func _suffer(source: Unit, unit: Unit, lost: float, health: float, tag: String) -> void:
	if unit.item("covuong") > 0.0 and tag == "" and not source.dead:
		source.add_buff("spore", unit.item("covuong"), Trophies.RULES.spore_time)
	if unit.hp <= 0.0:
		return
	if unit.item("donvuong") > 0.0:
		unit.bruise += lost / unit.max_hp * 100.0
		var full: float = Trophies.AWAKE.swell_at if unit.peak("donvuong") else Trophies.RULES.swell_at
		if unit.bruise >= full:
			unit.bruise -= full
			_show_trophy(unit, "donvuong")
			for ally in _alive(heroes):
				var amount := ally.max_hp * unit.item("donvuong") / 100.0
				if amount > ally.shield:
					ally.shield = amount
					ally.shield_left = Trophies.RULES.swell_time
			if unit.peak("donvuong"):
				_later.append(func() -> void:
					_show_peak(unit, "donvuong", "spines")
					_scorch_near(unit, Trophies.AWAKE.spines, Trophies.AWAKE.near))
	if flowers > 0 and health >= 0.5 and unit.hp < unit.max_hp * 0.5:
		flowers -= 1
		_show_trophy(unit, "thulao")
		if _wearer("thulao").peak("thulao"):
			_show_peak(unit, "thulao", "bloom")
			for ally in _alive(heroes):
				_gift(ally, _wearer("thulao").item("thulao") * Trophies.AWAKE.flower_times)
		else:
			_restore(unit, unit.max_hp * _wearer("thulao").item("thulao") / 100.0 * _heal_rate(unit))


## A boss gives a ghost for every tenth of its health lost.
func _bleed_ghost(foe: Unit) -> void:
	if not foe.is_boss() or foe.dead:
		return
	# A blow far past the last of its health still counts as all of its health and no more.
	var lost := int((1.0 - maxf(0.0, foe.hp / foe.max_hp)) * 100.0 / Trophies.RULES.ghost_boss)
	while foe.ghosted < lost:
		foe.ghosted += 1
		_raise_ghost()


## Someone has fallen on the other side: a ghost joins the wearer of the tiger pendant.
func _raise_ghost() -> void:
	var master := _wearer("sonquan")
	if master == null or master.dead:
		return
	if ghosts.size() >= int(Trophies.RULES.ghost_most):
		_fling_ghost(ghosts.pop_front().source)
	ghosts.append({"source": master, "left": Trophies.RULES.ghost_time})


## Shed skin: up again at once. Returns whether it saved the hero.
func _molt(unit: Unit) -> bool:
	if unit.item("xavuong") <= 0.0 or unit.molted >= (int(Trophies.AWAKE.molts) if unit.peak("xavuong") else 1):
		return false
	unit.molted += 1
	_show_trophy(unit, "xavuong")
	unit.last = 0.0
	unit.stun = 0.0
	unit.asleep = false
	unit.charm = 0.0
	unit.dots.clear()
	unit.buffs.erase("slow")
	unit.buffs.erase("weak")
	unit.buffs.erase("vuln")
	unit.buffs.erase("sand")
	unit.hp = unit.max_hp * unit.item("xavuong") / 100.0
	if unit.peak("xavuong"):
		# As good as new, and the old skin stays up and is taken for the real one.
		unit.hp = unit.max_hp
		_add_prop(unit, "xavuong", minf(unit.x + 26.0, WIDTH - 40.0), Trophies.AWAKE.skin)
		props[-1].size = 1.2
		props[-1].tint = Color(0.85, 0.95, 0.9)
		_show_peak(unit, "xavuong", "shed")
	return true


## Updates stats after a level up or gear change, keeping the health ratio.
func refresh_stats() -> void:
	for unit in _roster:
		var stats := state.hero_stats(unit.hero)
		var ratio := unit.hp / unit.max_hp
		unit.max_hp = stats.hp
		unit.hp = unit.max_hp * ratio
		unit.atk = stats.atk
		unit.crit = stats.crit
		unit.leech = stats.leech
		unit.interval = stats.interval
		unit.mods = state.hero_mods(unit.hero)
		var gardener := _wearer("mocvuong")
		if unit.item("mocvuong") > 0.0 or (gardener != null and gardener.peak("mocvuong") and unit in heroes):
			# Awakened, the vine grows through the whole team.
			var grown: float = 1.0 + (Trophies.AWAKE.grove if gardener.peak("mocvuong") else unit.item("mocvuong")) * gardener.vines / 100.0
			unit.max_hp *= grown
			unit.hp *= grown
			unit.atk *= grown
		unit.taken = float(Data.HEROES[unit.hero].taken) * (1.0 - unit.mod("guard") / 100.0)
		_sync_loadout(unit)
	for pet in pets:
		_refresh_pet(pet)
	_dress_mate()


## Skills that stay equipped keep their cooldown; newly equipped skills must wait half a cooldown.
func _sync_loadout(unit: Unit) -> void:
	var before := unit.loadout
	var waits := unit.waits
	unit.loadout = state.heroes[unit.hero].loadout.duplicate()
	unit.waits = [0.0, 0.0]
	unit.ranks.clear()
	for slot in unit.loadout.size():
		var id := unit.loadout[slot]
		if id == "":
			continue
		unit.ranks[id] = state.skill_rank(unit.hero, id)
		var old := before.find(id)
		unit.waits[slot] = minf(waits[old], skill_cd(unit, slot)) if old >= 0 else skill_cd(unit, slot) * 0.5


## Cooldown of the skill in a slot, with cooldown reduction applied.
func skill_cd(unit: Unit, slot: int) -> float:
	var id := unit.loadout[slot]
	return Skills.cooldown(id, unit.ranks[id]) * (1.0 - unit.mod("cdr") / 100.0)


func _refresh_pet(pet: Unit) -> void:
	if not pet.fused.is_empty():
		_refresh_beast(pet)
		return
	var info: Dictionary = Data.PETS[pet.kind]
	var ratio := pet.hp / pet.max_hp
	pet.max_hp = pet.owner.max_hp * float(info.hp) * (1.0 + pet.owner.mod("pet_hp") / 100.0)
	pet.hp = pet.max_hp * ratio
	pet.atk = pet.owner.atk * float(info.atk) * (1.0 + pet.owner.mod("pet_atk") / 100.0)
	pet.crit = pet.owner.crit


func restart_stage() -> void:
	storm = 0.0
	flood = 0.0
	_end_ults()
	choices.clear()
	enemies.clear()
	shots.clear()
	zones.clear()
	box_items.clear()
	pets.clear()
	_sync_team()
	for unit in _roster:
		_revive(unit, 1.0)
	for unit in heroes:
		unit.x = unit.home
	_begin_stage()


func _begin_stage() -> void:
	if state.is_first_stage() or _stage_key == -1:
		_sync_relics()
		_sync_mate()
	_stage_key = state.place_key()
	law = str(Tower.law(state.tower).id) if state.tower > 0 else ""
	_sync_ults()
	if state.trial_hero >= 0:
		_begin_trial()
		return
	wave = 1
	props.clear()
	ghosts.clear()
	_items_stage()
	phase = Phase.WALK
	night_title = state.is_first_stage()
	timer = NIGHT_TITLE_TIME if night_title else WALK_TIME
	event.emit("stage_start", {"night": state.night, "stage": state.stage})


## These scenes always run at normal speed, even with x2 on.
func is_cinematic() -> bool:
	return phase in [Phase.INTRO, Phase.BOX, Phase.CHOICE, Phase.STELE] or (phase == Phase.WALK and night_title)


## Time elapsed in the boss intro, box opening or Stele descent scene.
func scene_time() -> float:
	match phase:
		Phase.INTRO:
			return INTRO_TIME - timer
		Phase.STELE:
			return STELE_TIME - timer
	return BOX_TIME - timer


func boss() -> Unit:
	for unit in enemies:
		if unit.is_boss():
			return unit
	return null


func _revive(unit: Unit, ratio: float) -> void:
	unit.dead = false
	unit.hp = unit.max_hp * ratio
	unit.revive = 0.0
	unit.buffs.clear()
	unit.dots.clear()
	unit.shield = 0.0
	unit.saved = false
	unit.ironed = false
	_settle(unit)


func step(dt: float) -> void:
	if state.place_key() != _stage_key and phase != Phase.WIPED:
		claim_box()
		restart_stage()
	if state.fighters() != _team:
		_sync_team()
	for index in state.settle_insights():
		event.emit("learned", {"unit": _roster[index]})
	for unit in _roster:
		_tick_visual(unit, dt)
		unit.hidden = maxf(0.0, unit.hidden - dt)
		unit.charm = maxf(0.0, unit.charm - dt)
		unit.cast_gap = maxf(0.0, unit.cast_gap - dt)
		_tick_status(unit, dt)
		if phase == Phase.WIPED:
			continue
		if unit.dead:
			var help := _aura("aura_revive") if unit in heroes else 0.0
			unit.revive -= dt * (1.0 + help / 100.0)
			if unit.revive <= 0.0:
				_revive(unit, 0.5 + help / 300.0)
				unit.x = unit.home
		elif not unit in heroes:
			unit.hp = minf(unit.max_hp, unit.hp + unit.max_hp * 0.06 * dt)
	for prop in props:
		_tick_status(prop, dt)
	for pet in pets:
		_tick_visual(pet, dt)
		_tick_status(pet, dt)
	for unit in enemies:
		_tick_visual(unit, dt)
	if mate != null:
		_tick_visual(mate, dt)
	match phase:
		Phase.WALK:
			_step_walk(dt)
		Phase.FIGHT:
			_step_fight(dt)
		Phase.INTRO:
			_step_intro(dt)
		Phase.BOX:
			_step_box(dt)
		Phase.CHOICE:
			_step_choice(dt)
		Phase.STELE:
			_step_stele(dt)
		Phase.WIPED:
			timer -= dt
			if timer <= 0.0:
				state.on_party_wiped()
				restart_stage()


func _tick_visual(unit: Unit, dt: float) -> void:
	unit.age += dt
	unit.flash = maxf(0.0, unit.flash - dt * 6.0)
	unit.lunge = maxf(0.0, unit.lunge - dt * 5.0)


func _tick_status(unit: Unit, dt: float) -> void:
	unit.veil = maxf(0.0, unit.veil - dt)
	if unit.relic == "bachhoa" and (unit.stun > 0.0 or unit.charm > 0.0) and not unit.dead and _raise_parasol(unit):
		unit.stun = 0.0
		unit.asleep = false
		unit.charm = 0.0
	for stat: String in unit.buffs.keys():
		unit.buffs[stat][1] -= dt
		if unit.buffs[stat][1] <= 0.0:
			unit.buffs.erase(stat)
	unit.taunted = maxf(0.0, unit.taunted - dt)
	if unit.dream > 0.0:
		unit.dream -= dt
		if unit.dream <= 0.0:
			_wake(unit)
	unit.shield_left -= dt
	if unit.shield_left <= 0.0:
		unit.shield = 0.0
	for dot in unit.dots:
		dot.left -= dt
		dot.tick -= dt
		if dot.tick <= 0.0 and not unit.dead:
			dot.tick += DOT_TICK
			_hit(dot.source, unit, dot.dps * DOT_TICK, false, dot.id)
	unit.dots = unit.dots.filter(func(dot: Dictionary) -> bool: return dot.left > 0.0)


## Total of one aura stat over the team members still standing.
func _aura(stat: String) -> float:
	var total := 0.0
	for ally in heroes:
		if not ally.dead:
			total += ally.mod(stat)
	return total


func _step_walk(dt: float) -> void:
	# Sha'er's passive makes the whole walk run faster, so the healing along the way adds up to the same.
	dt *= 1.0 + state.mate_aura("cao")
	scroll += WALK_SPEED * dt
	for unit in friends():
		unit.moving = true
		unit.facing = 1.0
		# Add the ground scroll speed, so whoever chased an enemy gets back in line before the next wave.
		unit.x = move_toward(unit.x, unit.home, (unit.speed + WALK_SPEED) * dt)
		if not unit.dead and state.trial_hero < 0:
			unit.hp = minf(unit.max_hp, unit.hp + unit.max_hp * 0.06 * dt)
	timer -= dt
	if timer <= 0.0:
		night_title = false
		if state.trial_hero >= 0:
			_arrive()
			return
		if wave == 1 and state.stele_due():
			phase = Phase.STELE
			timer = STELE_TIME
			event.emit("stele", {})
			return
		_spawn_wave()
		phase = Phase.FIGHT
		if boss() != null:
			phase = Phase.INTRO
			timer = INTRO_TIME
			event.emit("boss_intro", {"unit": boss()})


func _step_intro(dt: float) -> void:
	for unit in friends():
		unit.moving = false
	var big := boss()
	var before := big.x
	big.x = move_toward(big.x, WIDTH - (160.0 if big.is_giant() else 110.0), 85.0 * dt)
	big.moving = big.x != before
	timer -= dt
	if timer <= 0.0:
		phase = Phase.FIGHT


## The whole team stops to watch the Stele fall through the sandstorm. Only after it fades do they walk on into
## the first wave. Quitting the game partway replays it from the start next time.
func _step_stele(dt: float) -> void:
	for unit in friends():
		unit.moving = false
	timer -= dt
	if timer <= 0.0:
		state.raise_stele()
		phase = Phase.WALK
		timer = WALK_TIME


func _step_box(dt: float) -> void:
	var before := scene_time()
	for unit in friends():
		var from := unit.x
		unit.x = move_toward(unit.x, unit.home, unit.speed * dt)
		unit.moving = unit.x != from
		unit.hp = minf(unit.max_hp, unit.hp + unit.max_hp * 0.1 * dt)
	timer -= dt
	if before < BOX_OPEN_AT and scene_time() >= BOX_OPEN_AT:
		event.emit("box_open", {"items": box_items})
	if timer <= 0.0:
		claim_box()
		_begin_stage()


## Takes the box's items and clears the stage. Also called when the player quits while the box is opening.
func claim_box() -> void:
	if box_items.is_empty():
		return
	var items := box_items.duplicate()
	box_items.clear()
	for item: Dictionary in items:
		state.gain_loot(item)
	if state.place_key() == _stage_key:
		state.on_stage_cleared()
	elif _stage_key <= State.TOWER_KEY:
		state.record_floor(State.TOWER_KEY - _stage_key)
	elif _stage_key >= 0:
		state.best_depth = maxi(state.best_depth, _stage_key + 1)
	else:
		@warning_ignore("integer_division")
		state._open_secret_scene((-1 - _stage_key) / 100, (-1 - _stage_key) / 10 % 10)


func _spawn_wave() -> void:
	if mate == null and state.trial_hero < 0 and state.mate_pick >= 0:
		# The first pet ever picked does not have to wait for the next scene.
		_sync_mate()
	_reset_mate_wave()
	siege = 0.0
	_items_wave()
	for unit in heroes:
		# Ignite Blood: enters every wave with blood already hot.
		unit.blood = maxf(unit.blood, unit.mod("ember"))
	var offset := 0.0
	# Armored beasts and fire bulls go to the front of the line so they can roll and charge ahead of the pack.
	var entries := state.wave_enemies(wave)
	var order: Array[Dictionary] = []
	for lead: bool in [true, false]:
		for entry in entries:
			if (Data.ENEMIES[entry.kind].has("roll") or Data.ENEMIES[entry.kind].has("charge")) == lead:
				order.append(entry)
	for entry in order:
		var unit := _enemy(entry)
		unit.x = WIDTH + 30.0 + offset
		offset += state.rng.randf_range(34.0, 60.0)
		enemies.append(unit)


## A new enemy from {kind, rank, title}, as strong as the place being fought in.
func _enemy(entry: Dictionary) -> Unit:
	var info: Dictionary = Data.ENEMIES[entry.kind]
	var unit := Unit.new()
	unit.kind = entry.kind
	unit.info = info
	unit.rank = entry.rank
	unit.buried = info.has("burrow")
	unit.rolling = info.has("roll")
	unit.charging = info.has("charge")
	unit.aid = _first_aid(info)
	unit.title = entry.get("title", "")
	unit.tint = _enemy_tint()
	var tough := 3.2 if unit.rank == 1 else 1.0
	unit.max_hp = state.foe_hp() * float(info.hp) * tough
	# Bark is equally thick on a normal enemy and on a pack leader.
	unit.bark = state.foe_hp() * float(info.hp) * float(info.get("bark", 0.0)) / 100.0
	unit.hp = unit.max_hp
	unit.atk = state.foe_atk() * float(info.atk) * (1.35 if unit.rank == 1 else 1.0)
	unit.interval = info.interval
	unit.reach = float(info.range) + state.rng.randf_range(0.0, 0.0 if unit.is_boss() else Data.ENEMY_REACH_SPREAD)
	if unit.rank < 2 and state.on_road():
		var ease := Data.ROAD_EASE[mini(Data.chapter(state.night), Data.ROAD_EASE.size()) - 1]
		unit.max_hp *= ease
		unit.hp = unit.max_hp
		unit.atk *= ease
	unit.speed = float(info.speed) * Data.ENEMY_PACE * state.rng.randf_range(0.9, 1.1)
	unit.size = float(info.scale) * (1.35 if unit.rank == 1 else 1.0)
	unit.fly = info.fly
	unit.backline = info.backline
	unit.cooldown = state.rng.randf_range(0.2, 0.8)
	if unit.is_boss():
		if not info.has("skill") and not info.has("giant"):
			# Founding master's remnant soul: its moves are set by _spawn_master.
			pass
		elif state.secret < 0:
			unit.skills = Data.boss_skills(state.scene_night())
		else:
			unit.skills.assign([info.skill])
		unit.skill_left = 4.0 if unit.is_giant() else 6.0
		if state.secret < 0 and state.trial_hero < 0 and Data.BOSS_STAGES.has(unit.kind) and unit.kind == Data.boss_kind(state.scene_night()):
			var plan: Dictionary = Data.BOSS_STAGES[unit.kind]
			unit.staged = true
			unit.acts = Data.boss_acts(state.scene_night())
			unit.max_hp *= float(plan.hp)
			unit.hp = unit.max_hp
			unit.atk *= float(plan.atk)
			unit.perch = unit.info.fly
			unit.plated = unit.acts.any(func(act: Dictionary) -> bool: return act.id == "vogiap")
			if not unit.is_giant():
				unit.skill_left = Data.STAGED_FIRST_CD
	unit.age = state.rng.randf() * 5.0
	unit.facing = -1.0
	return unit


## Enemies in a secret realm are tinted with the color of that place.
func _enemy_tint() -> Color:
	if state.trial_hero >= 0:
		return Color.WHITE.lerp(Color(Legacy.info(_trial().id).color).lightened(0.3), 0.7)
	return Color.WHITE if state.secret < 0 else Color.WHITE.lerp(Color(Alchemy.SECRETS[state.secret].tint), 0.75)


## The hero currently taking hits for the team through Blood Pact, or null.
func _bearer() -> Unit:
	for unit in heroes:
		if unit.mod("share") > 0.0 and not unit.dead and unit.last <= 0.0:
			return unit
	return null


## A hero's current Blood Fury, for the hero card to draw.
func blood_of(index: int) -> float:
	return _roster[index].blood


## No enemies left, or personally killed one while fighting past death: stand up with part of the health.
func _stand_up(unit: Unit) -> void:
	unit.last = 0.0
	unit.hp = unit.max_hp * 0.25
	event.emit("standup", {"unit": unit})


func _gain_blood(unit: Unit, amount: float) -> void:
	if unit.kind == "quyen":
		unit.blood = minf(100.0, unit.blood + amount)
		unit.calm = 0.0


func _step_blood(unit: Unit, dt: float) -> void:
	unit.calm += dt
	if unit.calm > Data.BLOOD_REST:
		unit.blood = maxf(0.0, unit.blood - Data.BLOOD_FADE * dt)
	if unit.body > 0.0:
		unit.body -= dt
		unit.blood = 100.0 if unit.body > 0.0 else 0.0
	if unit.mod("iron") > 0.0 and not unit.ironed and unit.last <= 0.0 and unit.hp < unit.max_hp * Data.IRON_BELOW:
		# Vajra Body triggers by itself in danger.
		unit.ironed = true
		unit.add_buff("guard", unit.mod("plate"), unit.mod("iron"))
		unit.add_buff("steady", 1.0, unit.mod("iron"))
		unit.blood = 0.0
		_burst_skill(unit, "quyen_kim")
	if unit.mod("flurry") > 0.0 and unit.blood >= 100.0 and unit.body <= 0.0 and unit.stun <= 0.0:
		_flurry(unit)
	if unit.buff("steady") > 0.0:
		unit.stun = 0.0
		unit.asleep = false
		unit.charm = 0.0
	if unit.last > 0.0:
		unit.last -= dt
		if unit.last <= 0.0:
			unit.last = 0.0
			_kill(unit)
	elif unit.mod("regrow") > 0.0 and unit.hp < unit.max_hp * 0.5:
		_restore(unit, unit.max_hp * unit.mod("regrow") / 100.0 * dt * _heal_rate(unit))


## A body cultivator move that has just triggered by itself.
func _burst_skill(unit: Unit, id: String) -> void:
	_unseal()
	event.emit("skill", {"unit": unit, "name": Skills.node(id).name, "id": id})
	_recharm(unit)
	_slake(unit)


## Hundred Fists: when Blood Fury is full it bursts into ten punches, burning all of it.
func _flurry(unit: Unit) -> void:
	var near := _within(unit, enemies, 110.0)
	if near.is_empty():
		return
	var target := _nearest(unit, near)
	unit.strike = absf(target.x - unit.x)
	var fire := 1.0 + Data.BLOOD_POWER / 100.0
	for i in Data.FLURRY_COUNT:
		_shoot(unit, target, unit.mod("flurry") / 100.0 * fire * (1.0 + unit.item("muclao") / 100.0), "fist", 0.1, 0.0).t = -i * 0.9
	unit.blood = 0.0
	_burst_skill(unit, "quyen_liet")


## Mountain Crusher: every fifth basic attack.
func _crush(unit: Unit, target: Unit) -> void:
	event.emit("impact", {"unit": target, "from": unit, "big": false})
	_burst_skill(unit, "quyen")
	_hit(unit, target, unit.atk * unit.mod("heavy") / 100.0 * (1.0 + unit.item("muclao") / 100.0) * (1.0 + 0.6 * unit.blood / 100.0) * _spread(), _roll_crit(unit))
	if unit.peak("muclao") and not target.dead:
		_show_peak(target, "muclao", "ink")
		_hit(unit, target, unit.atk * unit.mod("heavy") / 100.0 * _spread(), false, "item")
	if not target.is_boss() and not target.dead:
		target.x = minf(target.x + Data.FIST_PUSH, WIDTH - 20.0)


func _recharm(unit: Unit) -> void:
	_items_cast(unit)
	if unit.item("truonglao") > 0.0:
		unit.charms = mini(3, unit.charms + 1)


## Thirst for Battle: each skill cast restores part of the missing health.
func _slake(unit: Unit) -> void:
	if unit.mod("thirst") > 0.0 and unit.last <= 0.0:
		_restore(unit, (unit.max_hp - unit.hp) * unit.mod("thirst") / 100.0 * _heal_rate(unit))


func _step_fight(dt: float) -> void:
	for unit in heroes:
		if unit.kind == "quyen" and not unit.dead:
			_step_blood(unit, dt)
	var regen := _aura("aura_regen") / 100.0
	if regen > 0.0:
		for unit in _alive(heroes):
			_restore(unit, unit.max_hp * regen * dt * _heal_rate(unit))
	for unit: Unit in enemies.duplicate():
		_tick_status(unit, dt)
		unit.hidden = maxf(0.0, unit.hidden - dt)
	_lure()
	for unit in heroes:
		if not unit.dead:
			_act(unit, enemies, 1.0, dt)
			_take_root(unit, dt)
		elif is_shade(unit):
			# A shade only makes basic attacks: it gathers no True Essence and its skills do not recharge.
			var kept := [unit.chi, unit.waits.duplicate()]
			_act(unit, enemies, 1.0, dt)
			unit.chi = kept[0]
			unit.waits.assign(kept[1])
	for pet in pets:
		if not pet.dead:
			_act(pet, enemies, 1.0, dt)
	var targets := marks()
	for unit: Unit in enemies.duplicate():
		if not unit.dead:
			_act(unit, targets, -1.0, dt)
	_step_mate(dt)
	_items_step(dt)
	_step_shots(dt)
	_step_zones(dt)
	_step_ults(dt)
	_step_duel(dt)
	_step_storm(dt)
	_step_law(dt)
	flood = maxf(0.0, flood - dt)
	mirror = maxf(0.0, mirror - dt)
	pets = pets.filter(func(u: Unit) -> bool: return not u.dead)
	enemies = enemies.filter(func(u: Unit) -> bool: return not u.dead)
	if _alive(heroes).is_empty():
		_wiped()
	elif enemies.is_empty():
		_wave_cleared()


## Laws of the tower that work over time, and its patience with long waves.
func _step_law(dt: float) -> void:
	if law == "":
		return
	var before := siege
	siege += dt
	if before < Tower.FURY_AFTER and siege >= Tower.FURY_AFTER:
		event.emit("fury", {})
	match law:
		"bloom":
			for unit in _alive(friends()):
				_restore(unit, unit.max_hp * Tower.BLOOM_TEAM / 100.0 * dt * _heal_rate(unit))
			for unit in _alive(enemies):
				unit.hp = minf(unit.max_hp, unit.hp + unit.max_hp * Tower.BLOOM_FOES / 100.0 * dt)
		"ember":
			for unit: Unit in _alive(friends()) + _alive(enemies):
				unit.hp = maxf(minf(unit.hp, 1.0), unit.hp - unit.max_hp * Tower.EMBER_BURN / 100.0 * dt)


## How the tower changes the damage of one hit.
func _law_damage(source: Unit) -> float:
	if not source.is_ally():
		var rage := 1.0 + maxf(0.0, siege - Tower.FURY_AFTER) * Tower.FURY_STEP / 100.0
		return rage * (1.0 + Tower.BLAZE_HIT / 100.0) if law == "blaze" else rage
	if law == "brine":
		# The spirit pet of the team counts as its owner; summoned beasts all fight up close.
		var fighter := source.owner if source == mate else source
		return 1.0 + Tower.BRINE_MELEE / 100.0 if fighter.melee else 1.0 - Tower.BRINE_RANGED / 100.0
	return 1.0


func _wiped() -> void:
	phase = Phase.WIPED
	timer = 2.2
	shots.clear()
	zones.clear()
	_end_ults()
	event.emit("wipe", {"night": state.night, "secret": state.secret, "scene": state.secret_scene, "trial": state.trial_hero, "tower": state.tower})


func _wave_cleared() -> void:
	_items_wave_end()
	storm = 0.0
	flood = 0.0
	shots.clear()
	zones.clear()
	phoenix = {}
	shades = {}
	for unit in friends():
		unit.saved = false
		unit.ironed = false
		_settle(unit)
	if state.trial_hero >= 0:
		_trial_cleared()
		return
	phase = Phase.WALK
	timer = WALK_TIME
	if wave < Data.WAVES_PER_STAGE:
		wave += 1
		return
	event.emit("clear", {"night": state.night, "stage": state.stage})
	for unit in heroes:
		if unit.dead:
			_revive(unit, 0.6)
			unit.x = unit.home
	if state.is_boss_stage():
		phase = Phase.BOX
		timer = BOX_TIME
		if state.tower > 0:
			box_items = state.roll_tower_box(state.tower)
		else:
			box_items = state.roll_box(state.night) if state.secret < 0 else state.roll_secret_box(state.secret, state.secret_scene)
		box_items.append_array(state.relic_loot())
		box_items.append_array(state.egg_loot())
		if not box_items.is_empty():
			return
		# A tower box that was opened before: climb straight on.
	state.on_stage_cleared()
	_begin_stage()


func _act(unit: Unit, foes: Array[Unit], direction: float, dt: float) -> void:
	unit.moving = false
	if unit.stance == "eaten":
		return
	if unit.stance == "lured":
		# Walks into the light, seeing nothing else.
		unit.facing = 1.0
		unit.moving = true
		unit.x += Data.LURE_PACE * dt
		return
	if unit.info.has("still"):
		if unit.info.has("gate"):
			_step_gate(unit, dt)
		if unit.info.has("coil"):
			_step_coil(unit, dt)
		return
	if unit.staged and _step_acts(unit, foes, dt):
		return
	var slow := minf(unit.buff("slow"), 80.0) / 100.0
	var quick := 1.0 + (state.mate_aura("cao") if unit.is_hero() else 0.0)
	var speed := quick * (Data.ROLL_SPEED if unit.rolling else Data.CHARGE_SPEED if unit.charging else unit.speed) * (1.0 - slow)
	if not unit.is_ally() and unit.x > Data.RUN_IN_TO and unit.speed > 0.0:
		speed = maxf(speed, (Data.RUN_IN_BOSS if unit.is_boss() else Data.RUN_IN) * (1.0 - slow))
	var frenzy := 0.0
	if unit.item("langvuong") > 0.0:
		var weak := _pick_target(unit, foes)
		if weak != null and (unit.peak("langvuong") or weak.hp < weak.max_hp * Trophies.RULES.claw_below / 100.0):
			frenzy = unit.item("langvuong")
	if unit.is_hero():
		var shaman := _wearer("daivu")
		if shaman != null and (shaman != unit or shaman.peak("daivu")) and shaman.totem > 0.0:
			frenzy += shaman.item("daivu") * (Trophies.AWAKE.totem_times if shaman.peak("daivu") else 1.0)
	var frenzy_flow := 1.0 + frenzy / 100.0
	unit.cooldown -= dt * (1.0 + (unit.buff("haste") + frenzy + unit.mod("zeal") * unit.blood / 100.0) / 100.0) * (1.0 - slow)
	if unit.stun > 0.0:
		unit.stun -= dt
		return
	unit.asleep = false
	if not unit.is_ally():
		unit.body = maxf(0.0, unit.body - dt)
	if unit.charm > 0.0:
		_bewitched(unit, dt)
		return
	if unit.info.has("ripen"):
		_ripen(unit, dt)
		return
	if unit.info.has("hatch"):
		_smolder(unit, dt)
		return
	if unit.breath > 0.0:
		_breathe(unit, foes, dt)
		return
	if not shades.is_empty() and shades.source == unit:
		# Currently split into shadows, not merged back yet.
		return
	if unit.stance != "" and _step_stance(unit, foes, dt):
		return
	if "longhon" in unit.begun:
		_step_soul(unit, foes, dt)
		return
	if unit.windup > 0.0:
		unit.windup -= dt
		if unit.windup <= 0.0:
			_cleave(unit)
		return
	if unit.channel > 0.0:
		# Stands still while charging Heaven Severing Slash.
		unit.channel -= dt
		if unit.channel <= 0.0:
			_sever(unit)
		return
	if unit.fuse > 0.0:
		# Stands still while swelling before exploding.
		_swell(unit, foes, dt)
		return
	if unit.buried:
		_tunnel(unit, foes, dt)
		return
	if unit.info.has("curl") and unit.buff("guard") > 0.0 and not unit.rolling:
		# While curled up it lies still and takes hits.
		return
	if unit.info.has("mend"):
		_mend(unit, dt)
	if unit.info.has("bubble"):
		_bubble(unit, dt)
	if unit.info.has("seed"):
		_bless(unit, dt)
	if unit.info.has("grow"):
		_sprout(unit, dt)
	if unit.info.has("drum"):
		_beat_drum(unit, dt)
	var target := _pick_target(unit, foes)
	if target == null:
		return
	var distance := absf(target.x - unit.x)
	var limit := _advance_limit(unit, target)
	# The lamp does the pulling while someone is walking toward it.
	if unit.info.has("hook") and unit.victim == null:
		_hook(unit, foes, distance, dt)
	if unit.info.has("taunt"):
		_provoke(unit, foes, distance, dt)
	if unit.chasing and distance > unit.reach:
		var shooter := _nearest_shooter(unit, foes)
		if shooter != null:
			target = shooter
			distance = absf(target.x - unit.x)
			limit = WIDTH
	if distance > 6.0:
		unit.facing = signf(target.x - unit.x)
	# Enemies still off screen are not shot at yet.
	var visible_target := target.x < WIDTH - 12.0
	var before := unit.x
	if unit.is_hero() and unit.x < unit.home:
		# A newly swapped-in hero runs out to its place first.
		unit.x = move_toward(unit.x, unit.home, speed * 2.0 * dt)
		unit.moving = true
	elif unit.returning and unit.hidden <= 0.0:
		unit.x = move_toward(unit.x, minf(unit.x, limit), speed * dt)
		unit.moving = unit.x != before
		unit.returning = unit.moving
	elif distance > (unit.stand if unit.stand > 0.0 else unit.reach) or not visible_target:
		var goal := target.x - direction * (unit.stand if unit.stand > 0.0 else unit.reach) * 0.92
		if unit.is_ally():
			goal = clampf(goal, minf(unit.home, limit), limit)
		unit.x = move_toward(unit.x, goal, speed * dt)
		unit.moving = absf(unit.x - before) > 0.01
	elif not unit.is_ally() and not unit.is_boss() and unit.x > Data.SHOOT_TO and unit.stun <= 0.0:
		# Shooters keep walking in while they shoot, so the team does not have to go to the far edge for them.
		unit.x = move_toward(unit.x, minf(unit.x, maxf(Data.SHOOT_TO, target.x + 40.0)), speed * dt)
		unit.moving = absf(unit.x - before) > 0.01
	if unit.rolling:
		# Unrolls only after rolling right up to the target; while rolling it does not attack or use skills.
		if visible_target and absf(target.x - unit.x) <= unit.reach:
			unit.rolling = false
			unit.cooldown = maxf(unit.cooldown, 0.4)
			event.emit("unroll", {"unit": unit})
		return
	if unit.charging:
		# Charges up to the target and rams very hard once, then attacks as usual.
		if visible_target and absf(target.x - unit.x) <= unit.reach:
			_ram(unit, target)
		return
	if unit.is_boss() and visible_target:
		_tend_brood(unit, dt)
		if unit.info.has("rage") and not unit.raged and not unit.staged and unit.hp <= unit.max_hp * 0.5:
			unit.raged = true
			_rage(unit)
			return
		unit.skill_left = maxf(0.0, unit.skill_left - dt)
		if unit.skill_left <= 0.0:
			_cast(unit, foes)
			return
	elif unit.is_hero() and visible_target:
		for slot in unit.waits.size():
			unit.waits[slot] = maxf(0.0, unit.waits[slot] - dt * frenzy_flow * (1.0 + Tower.BLAZE_FLOW / 100.0 if law == "blaze" else 1.0))
		if not unit.dead and unit.cast_gap <= 0.0 and _ult_wanted(unit, foes):
			_unleash(unit)
			return
		# Recharged but the conditions are not met (nobody in range...): hold it and use it once it can be used.
		for slot in unit.waits.size():
			if not unit.dead and unit.waits[slot] <= 0.0 and unit.cast_gap <= 0.0 and _can_cast(unit, unit.loadout[slot], foes):
				_cast(unit, foes, slot)
				return
	if distance <= unit.reach and visible_target and unit.cooldown <= 0.0:
		unit.cooldown = unit.interval / (1.0 + Tower.GALE_HASTE / 100.0) if law == "gale" else unit.interval
		unit.lunge = 1.0
		unit.strike = distance
		_attack(unit, target)
		if unit.is_hero():
			_gain_chi(unit, CHI_MAX * float(Data.HEROES[unit.hero].interval) / CHI_TIME)
			if not domain.is_empty() and domain.source.is_ally():
				_domain_sword(target)


# --- Treasures ----------------------------------------------------------------

## The standing team member carrying this treasure, or null.
func _carrier(id: String) -> Unit:
	for unit in heroes:
		if unit.relic == id and not unit.dead:
			return unit
	return null


## Changing treasures, like changing Ultimates, does not apply mid-battle: it waits for the start of the next
## scene, or re-entering the scene from stage 1. Opening the game mid-scene takes whatever is carried right away.
func _sync_relics() -> void:
	_spent_relics.clear()
	mirror = 0.0
	for unit in _roster:
		# The Grounds of Inheritance test the one who enters, so treasures stay dormant.
		unit.relic = state.heroes[unit.hero].relic if state.trial_hero < 0 else ""
		unit.veil = 0.0
		unit.rooted = 0.0


## A hero's treasure that is currently in effect; may differ from the one the player just picked for the next scene.
func relic_of(who: int) -> String:
	return _roster[who].relic


func _show_relic(unit: Unit) -> void:
	event.emit("relic", {"unit": unit, "index": Relics.find(unit.relic)})


## Scorpion Tail Hairpin: a critical hit adds a stack of poison, stacking together with Ye Ying's poison. If the
## stacks are full and every one is stronger, only extend the one about to expire instead of replacing it with a weaker one.
func _sting(source: Unit, target: Unit) -> void:
	var power := Relics.value("hatvi", "poison")
	var time := Relics.value("hatvi", "time")
	var layers := target.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "poison")
	if lotus.is_empty() and layers.size() >= POISON_STACKS:
		layers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.left < b.left)
		if layers[0].dps > source.atk * power / 100.0:
			layers[0].left = maxf(layers[0].left, time)
			return
	_add_dot(source, target, "poison", power, time, POISON_STACKS if lotus.is_empty() else 99)


## The state of this hero's treasure, so the UI knows which slot can be pressed.
func relic_use(who: int) -> RelicUse:
	var unit := _roster[who]
	if unit.relic == "" or not unit in heroes:
		return RelicUse.NONE
	if not Relics.is_active(Relics.find(unit.relic)):
		return RelicUse.PASSIVE
	if unit.relic in _spent_relics:
		return RelicUse.SPENT
	if unit.dead:
		return RelicUse.DOWN
	return RelicUse.READY if phase == Phase.FIGHT and not _on_screen(enemies).is_empty() else RelicUse.WAIT


## The player activates a hero's treasure. Each item once per scene. Returns false if it cannot be used yet.
func use_relic(who: int) -> bool:
	if relic_use(who) != RelicUse.READY:
		return false
	var unit := _roster[who]
	_spent_relics.append(unit.relic)
	event.emit("invoke", {"unit": unit, "index": Relics.find(unit.relic)})
	match unit.relic:
		"salau":
			# Flip the hourglass: all skills of the whole team finish recharging.
			for ally in _alive(heroes):
				ally.waits.fill(0.0)
		"tramsa":
			# Ring the bell: the whole pack is stunned; bosses for less time, but their next move is slowed a lot.
			for foe in _on_screen(enemies):
				_stun(foe, Relics.value("tramsa", "stun"))
				if foe.is_boss():
					foe.skill_left += Relics.value("tramsa", "delay")
		"quykhu":
			for ally in _alive(friends()):
				_give_shield(unit, ally, Relics.value("quykhu", "shield"), Relics.value("quykhu", "time"))
		"nghichlan":
			mirror = Relics.value("nghichlan", "time")
	return true


## Hundred Flower Parasol: blocks one crowd control, then has to wait. Returns false if not recharged yet.
func _raise_parasol(unit: Unit) -> bool:
	if unit.veil > 0.0:
		return false
	unit.veil = Relics.value("bachhoa", "every")
	_show_relic(unit)
	return true


## Moon Angler's Lantern: a ranged enemy that has just stopped to shoot is pulled in front of the team.
func _lure() -> void:
	var keeper := _carrier("caunguyet")
	if keeper == null:
		return
	var lead: float = _alive(heroes).map(func(ally: Unit) -> float: return ally.x).max()
	for foe in _on_screen(enemies):
		if foe.lured or foe.is_boss() or foe.buried or foe.reach < LURE_REACH or foe.x - lead > foe.reach or foe.x - lead <= LURE_GAP:
			continue
		foe.lured = true
		var from := foe.x
		foe.x = lead + LURE_GAP
		_stun(foe, Relics.value("caunguyet", "stun"))
		event.emit("lure", {"unit": foe, "from": from})


## Heart of the Green Wood: the longer the hero stands still the faster it heals; any movement restarts the count.
func _take_root(unit: Unit, dt: float) -> void:
	if unit.relic != "thanhmoc" or unit.moving:
		unit.rooted = 0.0
		return
	unit.rooted += dt
	var pace := minf(unit.rooted * Relics.value("thanhmoc", "gain"), Relics.value("thanhmoc", "cap"))
	_restore(unit, unit.max_hp * pace / 100.0 * dt * _heal_rate(unit))


## The farthest position a hero may advance to.
func _advance_limit(unit: Unit, target: Unit) -> float:
	if unit.melee and not target.moving and target.stance == "" and target.turning <= 0.0 and target.x < WIDTH - 12.0:
		# It is not coming any closer, so go and get it.
		return maxf(unit.front, target.x)
	if unit.chasing:
		# No shooter left in range: stay and wait rather than fall back and run up again.
		return maxf(unit.front, unit.x)
	# The whole line may advance along with whoever is chasing an enemy, to stay within reach of enemies.
	var lead := 0.0
	for ally in heroes:
		if ally.melee and not ally.dead:
			lead = maxf(lead, ally.x - ally.front)
	# If an enemy is attacking a spirit pet or Ye Ying up ahead, advance just enough to help.
	for ally in friends():
		if ally != unit and not ally.dead and absf(target.x - ally.x) <= target.reach:
			lead = maxf(lead, minf(ally.x - Data.HEROES[0].front, target.x - unit.reach * 0.92 - unit.front))
	return unit.front + lead


## The nearest ranged enemy that can reach someone in the team, or null.
func _nearest_shooter(unit: Unit, foes: Array[Unit]) -> Unit:
	var best: Unit = null
	for foe in _on_screen(foes):
		var distance := absf(foe.x - unit.x)
		if foe.reach > unit.reach and _can_shoot(foe) and (best == null or distance < absf(best.x - unit.x)):
			best = foe
	return best


func _can_shoot(foe: Unit) -> bool:
	return marks().any(func(ally: Unit) -> bool: return not ally.dead and absf(foe.x - ally.x) <= foe.reach)


func _within(unit: Unit, foes: Array[Unit], distance: float) -> Array[Unit]:
	return _on_screen(foes).filter(func(foe: Unit) -> bool: return absf(foe.x - unit.x) <= distance)


func _can_cast(unit: Unit, id: String, foes: Array[Unit]) -> bool:
	if id == "":
		return false
	var node := Skills.node(id)
	var near := _within(unit, foes, node.range)
	if near.is_empty():
		return false
	match str(node.get("need", "")):
		"hurt":
			return _alive(friends()).any(func(ally: Unit) -> bool: return ally.hp < ally.max_hp * 0.85)
		"poisoned":
			return near.any(func(foe: Unit) -> bool: return foe.dotted("poison"))
	return true


func _pick_target(unit: Unit, foes: Array[Unit]) -> Unit:
	if unit.taunted > 0.0 and not unit.taunter.dead and unit.taunter in foes:
		return unit.taunter
	var seen := foes.filter(func(foe: Unit) -> bool: return not foe.dead and not foe.buried and foe.hidden <= 0.0 and not foe.is_absent() and _can_reach(unit, foe))
	if seen.is_empty():
		seen = foes.filter(func(foe: Unit) -> bool: return not foe.dead and not foe.buried and not foe.is_absent() and _can_reach(unit, foe))
	if unit.info.has("mirror"):
		# The founding master only wants to test the disciple, and does not hit spirit pets standing in front.
		seen = seen.filter(func(foe: Unit) -> bool: return foe.is_hero())
	var best: Unit = null
	var best_score := INF
	for foe: Unit in seen:
		var score := absf(foe.x - unit.x)
		if unit.backline:
			score = foe.hp
		if score < best_score:
			best_score = score
			best = foe
	return best


## Melee fighters cannot touch an eagle high in the air.
func _can_reach(unit: Unit, foe: Unit) -> bool:
	return foe.stance != "soar" or not unit.melee


func _attack(unit: Unit, target: Unit) -> void:
	if unit.item("ungvuong") > 0.0:
		unit.dives += 1
		unit.diving = unit.dives % int(Trophies.AWAKE.dive_every if unit.peak("ungvuong") else Trophies.RULES.dive_every) == 0
	match unit.kind:
		"kiem":
			_shoot(unit, target, 1.0, "sword", 0.24, 0.0).basic = true
			_double_shot(unit, target, "sword", 0.24)
		"phap":
			_shoot(unit, target, 1.0, "spell", 0.42, 46.0).basic = true
		"trieu":
			_shoot(unit, target, 1.0, "spirit", 0.36, 0.0).basic = true
			_double_shot(unit, target, "spirit", 0.36)
		"ran":
			_shoot(unit, target, 1.0, "venom", 0.6, 0.0)
		"matu":
			_shoot(unit, target, 1.0, "hex", 0.6, 0.0)
		_ when unit.is_boss():
			var style: String = Data.ENEMIES[unit.kind].shot
			var shot := _shoot(unit, target, 1.0, style, 0.18 if style == "claw" else 0.4, 0.0)
			shot.venom = float(unit.info.get("venom", 0.0))
			_arm(shot, unit)
			if "quyanh" in unit.begun:
				# The shade's claws are wide enough for two.
				var beside := _nearest(target, _alive(marks()).filter(func(ally: Unit) -> bool: return ally != target and not ally.is_absent()))
				if beside != null:
					_shoot(unit, beside, Data.SHADE_SECOND / 100.0, style, 0.18, 0.0)
		_ when unit.info.has("bolt"):
			_arm(_shoot(unit, target, 1.0, str(unit.info.bolt), 0.6, 0.0), unit)
			if unit.info.has("camo"):
				# After shooting it slips into the foliage.
				unit.hidden = float(unit.info.camo)
				event.emit("camo", {"unit": unit})
		_:
			var damage := unit.atk * _spread() * (1.0 + unit.item("ungvuong") / 100.0 if unit.diving else 1.0)
			if unit.info.has("finish") and target.hp < target.max_hp * 0.4:
				damage *= 1.0 + float(unit.info.finish) / 100.0
			var swoop := unit.diving
			_hit(unit, target, damage, _roll_crit(unit))
			if swoop:
				_gust(unit, target, damage)
			if not unit.fused.is_empty():
				# The giant beast's pounce hits the whole group.
				for foe in _around(target, 80.0):
					_hit(unit, foe, damage * 0.5, _roll_crit(unit))
			if unit.info.has("venom") and not target.dead:
				_add_dot(unit, target, "poison", float(unit.info.venom), Data.VENOM_TIME, Data.VENOM_STACKS)
			_daze(target, float(unit.info.get("numb", 0.0)), float(unit.info.get("ink", 0.0)))
			_sap(target, float(unit.info.get("sap", 0.0)))
			_ignite(unit, target, float(unit.info.get("scorch", 0.0)), Data.SCORCH_TIME)
			if unit.info.has("burrow"):
				unit.bites += 1
				if unit.bites >= int(unit.info.burrow):
					unit.buried = true
					unit.dive = Data.BURROW_TIME
					event.emit("burrow", {"unit": unit})
			if unit.kind == "quyen":
				_punch(unit, target)
			if unit.is_hero():
				_on_basic(unit, target, damage)


## The wind of a swoop beats everyone beside the target.
func _gust(unit: Unit, target: Unit, damage: float) -> void:
	if not unit.peak("ungvuong"):
		return
	_show_peak(target, "ungvuong", "wind")
	for foe in _around(target, Trophies.AWAKE.gust_range):
		_hit(unit, foe, damage * Trophies.AWAKE.gust / 100.0, false, "item")


## An enemy's ranged attack carries its own special function.
func _arm(shot: Shot, unit: Unit) -> void:
	shot.numb = float(unit.info.get("numb", 0.0))
	shot.ink = float(unit.info.get("ink", 0.0))
	shot.sap = float(unit.info.get("sap", 0.0))
	shot.scorch = float(unit.info.get("scorch", 0.0))
	if unit.info.has("splash"):
		shot.splash = Data.SPLASH_RADIUS


## Set on fire: burns for a while and heals less. Fire does not stack; only the hotter and longer one is kept.
func _ignite(source: Unit, target: Unit, power: float, time: float) -> void:
	if power <= 0.0 or target.dead or not target.is_ally():
		return
	var heat := source.atk * power / 100.0
	for dot in target.dots:
		if dot.id == "burn":
			if heat >= float(dot.dps):
				dot.source = source
				dot.dps = heat
			dot.left = maxf(dot.left, time)
			return
	_add_dot(source, target, "burn", power, time, 1)


## Flower fairies drain spirit qi: the skills of the hero hit recharge a while later.
func _sap(target: Unit, seconds: float) -> void:
	if seconds <= 0.0 or target.dead or not target.is_hero():
		return
	for slot in target.waits.size():
		if target.loadout[slot] != "":
			target.waits[slot] = minf(target.waits[slot] + seconds, skill_cd(target, slot))


## Jellyfish numb the hands, squid blur the eyes: the hero hit attacks slower or weaker for a while.
func _daze(target: Unit, numb: float, ink: float) -> void:
	if target.dead:
		return
	if numb > 0.0:
		target.add_buff("slow", numb, Data.NUMB_TIME)
	if ink > 0.0:
		target.add_buff("weak", ink, Data.INK_TIME)


func _roll_crit(unit: Unit) -> bool:
	if unit.diving:
		unit.diving = false
		return true
	var dark := _live("cauvuong") / 100.0 if unit.is_ally() and lamp < _dark_time() else 0.0
	return state.rng.randf() < unit.crit + unit.buff("crit") / 100.0 + dark


## Split Light, Paired Butterflies: now and then fire one more shot at another enemy.
func _double_shot(unit: Unit, target: Unit, style: String, duration: float) -> void:
	var chance := unit.mod("multi")
	if chance <= 0.0 or state.rng.randf() * 100.0 >= chance:
		return
	var others := _within(unit, enemies, unit.reach + 40.0).filter(func(foe: Unit) -> bool: return foe != target)
	_shoot(unit, others[state.rng.randi() % others.size()] if not others.is_empty() else target, 1.0, style, duration * 1.4, 0.0)


## Passive effects that come with a basic attack that just hit.
func _on_basic(unit: Unit, target: Unit, damage: float) -> void:
	if unit.item("hatvuong") > 0.0:
		target.venom = mini(target.venom + (int(Trophies.AWAKE.venom_each) if unit.peak("hatvuong") else 1), int(Trophies.AWAKE.venom_most if unit.peak("hatvuong") else Trophies.RULES.venom_most))
		if target.venom == int(Trophies.AWAKE.venom_most):
			_show_peak(target, "hatvuong", "venom")
	if unit.peak("langvuong") and not target.dead:
		_show_peak(target, "langvuong", "claw")
		_hit(unit, target, damage * Trophies.AWAKE.claw / 100.0, false, "item")
	for slot in unit.waits.size():
		unit.waits[slot] = maxf(0.0, unit.waits[slot] - unit.mod("flow"))
	if unit.mod("cleave") > 0.0:
		for foe in _around(target, 62.0):
			_hit(unit, foe, damage * unit.mod("cleave") / 100.0, false)
	if target.dead:
		return
	if unit.mod("sunder") > 0.0:
		target.add_buff("vuln", unit.mod("sunder"), 4.0)
	if unit.mod("daze") > 0.0:
		target.add_buff("slow", unit.mod("daze"), 2.0)
	if unit.mod("burn") > 0.0:
		_add_dot(unit, target, "burn", unit.mod("burn"), 3.0, 1)
	_poison(unit, target)


## A body cultivator's punch lands: gain Blood Fury, the third hit is stronger, and while a giant it spreads to the whole group.
func _punch(unit: Unit, target: Unit) -> void:
	_gain_blood(unit, Data.BLOOD_HIT)
	unit.combo += 1
	if unit.combo >= Data.HEAVY_EVERY and unit.mod("heavy") > 0.0:
		# If the basic attack just killed the target, punch the nearest one; with nobody in range, save the punch for the next hit.
		var near := _within(unit, enemies, 110.0)
		if not target.dead or not near.is_empty():
			unit.combo = 0
			_crush(unit, target if not target.dead else _nearest(unit, near))
	if unit.body > 0.0:
		var power := Legacy.value("quyen_the", "dmg", unit.ult_rank) / 100.0 * (1.0 + unit.mod("skill_dmg") / 100.0)
		var near := _around(target, 90.0)
		if not target.dead:
			near.append(target)
		for foe in near:
			_hit(unit, foe, unit.atk * power * _spread(), _roll_crit(unit))


func _poison(unit: Unit, target: Unit) -> void:
	if unit.mod("poison") > 0.0 and not target.dead:
		_add_dot(unit, target, "poison", unit.mod("poison"), 4.0, POISON_STACKS if lotus.is_empty() else 99)


## power: percent of attack per second. At the stack limit, replaces the stack about to expire.
func _add_dot(source: Unit, target: Unit, id: String, power: float, time: float, stacks: int) -> void:
	var oldest := {}
	var count := 0
	for dot in target.dots:
		if dot.id == id:
			count += 1
			if oldest.is_empty() or dot.left < oldest.left:
				oldest = dot
	if count < stacks:
		oldest = {"id": id, "tick": DOT_TICK}
		target.dots.append(oldest)
	oldest.source = source
	oldest.dps = source.atk * power / 100.0
	oldest.left = time


## Living enemies around one enemy, not counting itself.
func _around(center: Unit, distance: float) -> Array[Unit]:
	return _alive(enemies).filter(func(foe: Unit) -> bool: return foe != center and absf(foe.x - center.x) <= distance)


func _cast(unit: Unit, foes: Array[Unit], slot := 0) -> void:
	unit.lunge = 1.0
	if unit.is_boss():
		_cast_boss(unit, foes)
		return
	var id := unit.loadout[slot]
	unit.waits[slot] = skill_cd(unit, slot)
	unit.cast_gap = CAST_GAP
	_pass_leaf(unit)
	_unseal()
	event.emit("skill", {"unit": unit, "name": Skills.node(id).name, "id": id})
	_cast_hero(unit, id, _within(unit, foes, Skills.node(id).range))
	if unit.item("muclao") > 0.0:
		var again := _within(unit, foes, Skills.node(id).range)
		if not again.is_empty():
			unit.redraw = unit.item("muclao") / 100.0 if not unit.peak("muclao") else 1.0
			_show_trophy(unit, "muclao")
			_cast_hero(unit, id, again)
			if unit.peak("muclao"):
				again = _within(unit, foes, Skills.node(id).range)
				if not again.is_empty():
					_show_peak(unit, "muclao", "ink")
					_cast_hero(unit, id, again)
			unit.redraw = 1.0
	_recharm(unit)
	_slake(unit)


## near: enemies within skill range, always at least one.
func _cast_hero(unit: Unit, id: String, near: Array[Unit]) -> void:
	var v := {}
	for key: String in Skills.node(id).v:
		v[key] = Skills.value(id, key, unit.ranks[id]) * (unit.redraw if key in ["dmg", "heal", "life", "shield"] else 1.0)
	var boost := 1.0 + unit.mod("skill_dmg") / 100.0
	var power: float = v.get("dmg", 0.0) / 100.0 * boost
	if id in ["trieu_hong", "trieu_giang"] and _alive(pets).is_empty():
		_call_pet(unit, 0.0)
	match id:
		"thuan":
			for foe in near:
				_stun(foe, v.stun)
				_hit(unit, foe, unit.atk * power * _spread(), false)
		"thuan_vung":
			_give_shield(unit, unit, v.shield, v.time + 1.0)
			for foe in near:
				foe.taunter = unit
				foe.taunted = v.time
		"thuan_ho":
			for ally in _alive(friends()):
				_give_shield(unit, ally, v.shield, 6.0)
		"thuan_khai":
			var target := _nearest(unit, near)
			unit.strike = absf(target.x - unit.x)
			for foe in _around(target, 62.0):
				_hit(unit, foe, unit.atk * power * 0.5 * _spread(), false)
			_hit(unit, target, unit.atk * power * _spread(), _roll_crit(unit))
		"thuan_cuong":
			unit.add_buff("haste", v.haste, 6.0)
			unit.add_buff("leech", v.leech, 6.0)
		"kiem":
			for i in int(v.count):
				_rain(unit, near[state.rng.randi() % near.size()], i, power, int(v.count))
		"kiem_tran":
			_add_zone(unit, "sword", _crowd(near, 85.0), 85.0, 5.0, power, v.slow)
		"kiem_ha":
			event.emit("river", {"unit": unit})
			for foe in near:
				_hit(unit, foe, unit.atk * power * _spread(), _roll_crit(unit))
		"kiem_nhat":
			var target := near[0]
			for foe in near:
				if foe.hp > target.hp:
					target = foe
			var shot := _shoot(unit, target, power, "sword", 0.3, 0.0)
			shot.crit = true
			shot.big = true
		"kiem_tam":
			unit.add_buff("crit", v.crit, 6.0)
			unit.add_buff("atk", v.atk, 6.0)
		"phap":
			for ally in _alive(friends()):
				_heal(ally, unit.atk * v.heal / 100.0 + ally.max_hp * v.life / 100.0, unit)
			for foe in near:
				_hit(unit, foe, unit.atk * power * _spread(), _roll_crit(unit))
		"phap_lien":
			var ally := _weakest(friends())
			ally.stun = 0.0
			_give_shield(unit, ally, v.shield, 6.0)
		"phap_vu":
			_add_zone(unit, "heal", unit.x, 0.0, 6.0, 0.0, 0.0).heal = v.heal
		"phap_loi":
			near.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp > b.hp)
			for i in mini(int(v.count), near.size()):
				event.emit("bolt", {"unit": near[i]})
				_stun(near[i], 0.6)
				_hit(unit, near[i], unit.atk * power * _spread(), _roll_crit(unit))
		"phap_hai":
			_add_zone(unit, "fire", _crowd(near, 90.0), 90.0, 6.0, power, 0.0)
		"anh":
			_blink(unit, near, power)
		"anh_lien":
			var target := _nearest(unit, near)
			unit.strike = absf(target.x - unit.x)
			for i in 5:
				_shoot(unit, target, power, "cut", 0.14, 0.0).t = -float(i)
		"anh_vu_dieu":
			near.sort_custom(func(a: Unit, b: Unit) -> bool: return a.x < b.x)
			for foe in near:
				_leap(unit, foe, 1.4)
				_hit(unit, foe, unit.atk * power * _spread(), _roll_crit(unit))
		"anh_vu":
			_add_zone(unit, "poison", _crowd(near, 85.0), 85.0, 6.0, power, v.slow)
		"anh_boc":
			for foe in near:
				var rest := 0.0
				for dot in foe.dots:
					if dot.id == "poison":
						rest += dot.dps * dot.left
				if rest > 0.0:
					foe.dots = foe.dots.filter(func(dot: Dictionary) -> bool: return dot.id != "poison")
					event.emit("burst", {"unit": foe})
					_hit(unit, foe, unit.atk * power * _spread() + rest * v.burst / 100.0 * boost, _roll_crit(unit))
		"trieu":
			_call_pet(unit, v.heal)
		"trieu_hong":
			for pet in _alive(pets):
				pet.add_buff("haste", v.haste, 6.0)
				_heal(pet, pet.max_hp * v.heal / 100.0, unit)
		"trieu_giang":
			for pet in _alive(pets):
				var target := _nearest(pet, near)
				if target == null:
					break
				pet.lunge = 1.0
				pet.strike = absf(target.x - pet.x)
				event.emit("burst", {"unit": target})
				var victims := _around(target, 70.0)
				victims.append(target)
				for foe in victims:
					_stun(foe, 0.8)
					_hit(pet, foe, unit.atk * power * _spread(), _roll_crit(pet))
		"trieu_loan":
			for i in int(v.count):
				_shoot(unit, near[state.rng.randi() % near.size()], power, "spirit", 0.4, 0.0).t = -i * 0.3
		"trieu_mien":
			for foe in near:
				_hit(unit, foe, unit.atk * power * _spread(), _roll_crit(unit))
				_stun(foe, v.stun)


func _stun(foe: Unit, time: float) -> void:
	if foe.is_untouchable():
		return
	foe.stun = maxf(foe.stun, time * (BOSS_STUN if foe.is_boss() else 1.0))


## percent: percent of the shielded ally's max health. A new shield replaces the old one only if thicker.
func _give_shield(source: Unit, ally: Unit, percent: float, time: float) -> void:
	var amount := ally.max_hp * percent / 100.0 * (1.0 + source.mod("heal_pct") / 100.0)
	if amount >= ally.shield:
		ally.shield = amount
		ally.shield_left = time
	event.emit("shield", {"unit": ally})


func _nearest(unit: Unit, foes: Array[Unit]) -> Unit:
	var best: Unit = null
	for foe in _alive(foes):
		if best == null or absf(foe.x - unit.x) < absf(best.x - unit.x):
			best = foe
	return best


func _weakest(units: Array[Unit]) -> Unit:
	var best: Unit = null
	for unit in _alive(units):
		if best == null or unit.hp / unit.max_hp < best.hp / best.max_hp:
			best = unit
	return best


## Position of the enemy with the most others around it.
func _crowd(foes: Array[Unit], radius: float) -> float:
	var best := foes[0]
	for foe in foes:
		if _around(foe, radius).size() > _around(best, radius).size():
			best = foe
	return best.x


func _add_zone(unit: Unit, style: String, x: float, radius: float, time: float, power: float, slow: float) -> Zone:
	var zone := Zone.new()
	zone.source = unit
	zone.style = style
	zone.x = x
	zone.radius = radius
	zone.left = time
	zone.power = power
	zone.slow = slow
	zones.append(zone)
	return zone


## An enemy's pool of fire. It does not burn right as it lands, so there is time to see it.
func _scald(unit: Unit, x: float, radius: float, time: float, percent: float) -> Zone:
	for zone in zones:
		if zone.foe and zone.source == unit and absf(zone.x - x) < radius * 0.5:
			zone.left = maxf(zone.left, time)
			return zone
	var zone := _add_zone(unit, "lava", x, radius, time, percent / 100.0, 0.0)
	zone.foe = true
	zone.tick = 0.6
	return zone


## When fire pools overlap, each hero is burned only by the hottest one.
func _hottest(ally: Unit) -> Zone:
	var best: Zone = null
	for zone in zones:
		if zone.foe and zone.covers(ally.x) and (best == null or zone.source.atk * zone.power > best.source.atk * best.power):
			best = zone
	return best


func _step_zones(dt: float) -> void:
	for zone in zones:
		zone.age += dt
		zone.left -= dt
		zone.tick -= dt
		if zone.tick > 0.0:
			continue
		zone.tick += 1.0
		if zone.foe:
			for ally in _alive(friends()):
				if _hottest(ally) == zone:
					_hit(zone.source, ally, zone.source.atk * zone.power * _spread(), false, "lava")
			continue
		if zone.heal > 0.0:
			for ally in _alive(friends()):
				_heal(ally, ally.max_hp * zone.heal / 100.0, zone.source)
			continue
		for foe in _alive(enemies):
			if absf(foe.x - zone.x) > zone.radius:
				continue
			if zone.slow > 0.0:
				foe.add_buff("slow", zone.slow, 1.2)
			_hit(zone.source, foe, zone.source.atk * zone.power * _spread(), _roll_crit(zone.source))
			if zone.style == "poison":
				_poison(zone.source, foe)
	# A zone expiring right on its last tick does not strike one extra time.
	zones = zones.filter(func(zone: Zone) -> bool: return zone.left > 0.05)


# --- Ultimates ----------------------------------------------------------------

## Changing Ultimate only applies from the start of a stage, and the new one must build True Essence from zero.
func _sync_ults() -> void:
	for unit in _roster:
		var id: String = state.heroes[unit.hero].ult
		if id != unit.ult:
			unit.ult = id
			unit.chi = 0.0
		unit.ult_rank = state.ult_rank(unit.hero, id)


func _gain_chi(unit: Unit, amount: float) -> void:
	if unit.ult != "" and unit.channel <= 0.0 and unit.windup <= 0.0:
		unit.chi = minf(CHI_MAX, unit.chi + amount)


## True Essence full and the right moment: with a boss present, unleash it at once; if the boss stage is coming,
## save it; otherwise wait for the last wave of the stage;
## the sword domain opens earlier against a large pack.
func _ult_wanted(unit: Unit, foes: Array[Unit]) -> bool:
	if unit.ult == "" or unit.chi < CHI_MAX:
		return false
	if unit.ult == "phap_hoi":
		# A life-saving move is not saved for anything, only for a moment of danger.
		var line := 0.65 if boss() != null else 0.4
		return heroes.any(func(ally: Unit) -> bool: return ally.dead or ally.hp < ally.max_hp * line)
	if _ult_wait > 0.0:
		return false
	# Butterfly Dream waits for enemies to close in before lulling, so the team can hit them while they sleep.
	var near := _within(unit, foes, LULL_RANGE if unit.ult == "trieu_mong" else ULT_RANGE)
	if near.is_empty() or (unit.ult == "thuan_nhac" and unit.hp < unit.max_hp * 0.5):
		return false
	if unit.ult == "quyen_hu" and unit.hp > unit.max_hp * 0.7 and boss() != null and boss().hp > boss().max_hp * 0.5:
		# The lower the health the harder the punch, so no hurry while still healthy.
		return false
	if boss() != null:
		# Not wasted on a boss that nothing can hurt right now.
		return not boss().is_untouchable()
	if state.is_boss_stage() or state.is_boss_next():
		return false
	return wave >= Data.WAVES_PER_STAGE or (Legacy.info(unit.ult).has("wide") and near.size() >= 3)


func _unleash(unit: Unit) -> void:
	unit.chi = 0.0
	unit.lunge = 1.0
	unit.cast_gap = CAST_GAP
	_ult_wait = ULT_GAP
	_unseal()
	event.emit("skill", {"unit": unit, "name": Legacy.info(unit.ult).name, "id": unit.ult})
	var v := {}
	for key: String in Legacy.info(unit.ult).v:
		v[key] = Legacy.value(unit.ult, key, unit.ult_rank)
	var boost := 1.0 + unit.mod("skill_dmg") / 100.0
	var power: float = v.get("dmg", 0.0) / 100.0 * boost
	match unit.ult:
		"kiem_vuc":
			domain = {"source": unit, "left": v.time, "tick": 0.0, "power": power}
		"kiem_tram":
			_charge(unit)
		"thuan_tuong":
			titan = {"source": unit, "left": v.time, "stored": 0.0, "guard": v.guard, "power": power, "back": v.back / 100.0}
			for foe in _on_screen(enemies):
				foe.taunter = unit
				foe.taunted = v.time
		"thuan_nhac":
			unit.windup = WINDUP_TIME
		"phap_hoi":
			for ally in heroes:
				if ally.dead:
					_revive(ally, 1.0)
					ally.x = ally.home
				event.emit("rebirth", {"unit": ally})
			for ally in _alive(friends()):
				_heal(ally, ally.max_hp, unit)
				ally.add_buff("immortal", 1.0, v.time)
				ally.add_buff("atk", v.atk, 8.0)
		"phap_phung":
			_fly(unit, power, v.burn * boost, v.heal / 100.0)
		"anh_quy":
			_scatter(unit, power, v.final / 100.0 * boost)
		"anh_lienhoa":
			lotus = {"source": unit, "left": v.time, "tick": 0.0, "venom": v.venom * boost}
		"quyen_the":
			unit.body = v.time
			unit.blood = 100.0
			unit.add_buff("guard", 50.0, v.time)
		"quyen_hu":
			var target := _mark(unit)
			var lost := 100.0 * (1.0 - unit.hp / unit.max_hp)
			unit.strike = absf(target.x - unit.x)
			event.emit("impact", {"unit": target, "from": unit, "big": true})
			_hit(unit, target, unit.atk * (v.dmg + v.miss * lost) / 100.0 * boost * _spread(), _roll_crit(unit))
			if target.dead and unit.last <= 0.0:
				_restore(unit, (unit.max_hp - unit.hp) * 0.5)
		"trieu_hop":
			_fuse(unit, v.time, v.power / 100.0)
		"trieu_mong":
			for foe in _on_screen(enemies):
				_lull(unit, foe, v.time, power, v.echo / 100.0)


func _end_ults() -> void:
	domain = {}
	titan = {}
	phoenix = {}
	shades = {}
	lotus = {}


## All of this hero's enemies currently on the field.
func _prey(unit: Unit) -> Array[Unit]:
	return _on_screen(enemies) if unit.is_ally() else _alive(marks())


func _step_ults(dt: float) -> void:
	_ult_wait = maxf(0.0, _ult_wait - dt)
	_step_domain(dt)
	_step_titan(dt)
	_step_phoenix(dt)
	_step_shades(dt)
	_step_lotus(dt)
	for pet: Unit in pets.duplicate():
		if not pet.fused.is_empty() and not pet.dead:
			pet.fuse_left -= dt
			if pet.fuse_left <= 0.0:
				_split_beast(pet)


## The avatar explodes when it fades, giving back the damage it absorbed. It also fades if its caster falls.
func _step_titan(dt: float) -> void:
	if titan.is_empty():
		return
	titan.left -= dt
	var unit: Unit = titan.source
	if unit.dead:
		titan = {}
	elif titan.left <= 0.0:
		var blow: float = unit.atk * titan.power + titan.stored * titan.back
		titan = {}
		event.emit("quake", {"unit": unit})
		for foe in _prey(unit):
			_hit(unit, foe, blow * _spread(), unit.is_ally() and _roll_crit(unit))


func _fly(unit: Unit, power: float, burn: float, heal: float) -> void:
	var dir := 1.0 if unit.is_ally() else -1.0
	phoenix = {"source": unit, "x": -70.0 if dir > 0.0 else WIDTH + 70.0, "dir": dir, "done": [], "power": power, "burn": burn, "heal": heal}


## The fire phoenix burns every unit it sweeps past. The damage turns into health for its side.
func _step_phoenix(dt: float) -> void:
	if phoenix.is_empty():
		return
	phoenix.x += phoenix.dir * PHOENIX_SPEED * dt
	var unit: Unit = phoenix.source
	for foe in _prey(unit):
		if foe in phoenix.done or (phoenix.x - foe.x) * phoenix.dir < 0.0:
			continue
		phoenix.done.append(foe)
		var damage: float = unit.atk * phoenix.power * _spread()
		_hit(unit, foe, damage, unit.is_ally() and _roll_crit(unit))
		_warm(unit, damage * phoenix.heal)
		if not foe.dead:
			_add_dot(unit, foe, "phoenix", phoenix.burn, PHOENIX_BURN, 1)
			for dot in foe.dots:
				if dot.id == "phoenix":
					dot.heal = phoenix.heal
	if phoenix.x < -80.0 or phoenix.x > WIDTH + 80.0:
		phoenix = {}


## The phoenix fire warms the whole side, healing quietly so the screen is not flooded with numbers.
func _warm(unit: Unit, amount: float) -> void:
	for ally in _alive(friends()) if unit.is_ally() else [unit]:
		_restore(ally, amount * _heal_rate(ally))


func _scatter(unit: Unit, power: float, final: float) -> void:
	shades = {"source": unit, "left": SHADE_TIME, "tick": 0.0, "power": power, "final": final}
	unit.hidden = maxf(unit.hidden, SHADE_TIME + 0.3)


## Five shadows take turns slashing, then merge into one strike on the enemy with the most health.
func _step_shades(dt: float) -> void:
	if shades.is_empty():
		return
	var unit: Unit = shades.source
	if unit.dead:
		shades = {}
		return
	shades.left -= dt
	shades.tick -= dt
	var prey := _prey(unit)
	if shades.left <= 0.0:
		var final: float = shades.final
		shades = {}
		var target := _mark(unit)
		if target == null:
			return
		if unit.is_ally():
			_leap(unit, target, 1.0)
		event.emit("reap", {"unit": target})
		_hit(unit, target, unit.atk * final * _spread(), unit.is_ally())
	elif shades.tick <= 0.0 and not prey.is_empty():
		shades.tick += SHADE_TICK
		var target := prey[state.rng.randi() % prey.size()]
		event.emit("shade", {"unit": target, "from": unit})
		_hit(unit, target, unit.atk * shades.power * _spread(), unit.is_ally())


func _step_lotus(dt: float) -> void:
	if lotus.is_empty():
		return
	lotus.left -= dt
	lotus.tick -= dt
	if lotus.left <= 0.0 or lotus.source.dead:
		lotus = {}
	elif lotus.tick <= 0.0:
		lotus.tick += LOTUS_TICK
		for foe in _prey(lotus.source):
			_soak(lotus.source, foe, lotus.source.atk * lotus.venom / 100.0)


## Venom from the venom lotus merges into one ever-stronger stack, with no limit.
func _soak(source: Unit, foe: Unit, dps: float) -> void:
	for dot in foe.dots:
		if dot.id == "lotus":
			dot.dps += dps
			dot.left = LOTUS_LAST
			return
	foe.dots.append({"id": "lotus", "tick": DOT_TICK, "source": source, "dps": dps, "left": LOTUS_LAST})


## When an enemy dies while the venom lotus is still blooming, its poison spreads to the two nearest ones.
func _spread_venom(unit: Unit) -> void:
	if lotus.is_empty():
		return
	for dot in unit.dots:
		if dot.id != "lotus":
			continue
		var near := _on_screen(enemies)
		near.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.x - unit.x) < absf(b.x - unit.x))
		for foe: Unit in near.slice(0, 2):
			_soak(dot.source, foe, dot.dps)
		return


## The whole pack of spirit pets (missing ones are called back) merges into one giant beast.
func _fuse(unit: Unit, time: float, power: float) -> void:
	var beast := Unit.new()
	beast.owner = unit
	beast.kind = "cuthu"
	beast.fused = _pack(unit)
	beast.fuse_left = time
	beast.fuse_power = power
	beast.home = 350.0
	beast.front = 466.0
	beast.size = 2.4
	beast.taken = 0.75
	beast.interval = 1.1
	beast.reach = 84.0
	beast.stand = 62.0
	beast.speed = 150.0
	beast.melee = true
	beast.x = unit.x + 60.0
	for pet in pets:
		beast.x = maxf(beast.x, pet.x)
	event.emit("fuse", {"unit": beast, "from": pets.map(func(pet: Unit) -> float: return pet.x)})
	pets.clear()
	_refresh_pet(beast)
	beast.hp = beast.max_hp
	pets.append(beast)


## The giant beast's stats are the whole pack added together, counting each one's different attack speed.
func _refresh_beast(beast: Unit) -> void:
	var ratio := beast.hp / beast.max_hp
	var hp := 0.0
	var dps := 0.0
	for kind in beast.fused:
		var info: Dictionary = Data.PETS[kind]
		hp += float(info.hp)
		dps += float(info.atk) / float(info.interval)
	beast.max_hp = beast.owner.max_hp * hp * (1.0 + beast.owner.mod("pet_hp") / 100.0)
	beast.hp = beast.max_hp * ratio
	beast.atk = beast.owner.atk * dps * beast.interval * beast.fuse_power * (1.0 + beast.owner.mod("pet_atk") / 100.0)
	beast.crit = beast.owner.crit


## When time runs out the giant beast splits back into the pack, each keeping its share of the remaining health.
func _split_beast(beast: Unit) -> void:
	var ratio := maxf(0.3, beast.hp / beast.max_hp)
	pets.erase(beast)
	for i in beast.fused.size():
		var pet := _add_pet(beast.owner, beast.fused[i], beast.fused.slice(0, i).count(beast.fused[i]))
		pet.hp = pet.max_hp * ratio
		pet.x = beast.x - 26.0 * i


## Lulls an enemy into a dream: it lies still, and all damage taken while dreaming builds up and bursts when it wakes.
func _lull(unit: Unit, foe: Unit, time: float, power: float, echo: float) -> void:
	_stun(foe, time)
	foe.dream = time
	foe.dreamt = 0.0
	foe.dreamer = {"source": unit, "power": power, "echo": echo}
	event.emit("dream", {"unit": foe})


func _wake(foe: Unit) -> void:
	foe.dream = 0.0
	if foe.dead:
		return
	var unit: Unit = foe.dreamer.source
	event.emit("awake", {"unit": foe})
	_hit(unit, foe, unit.atk * foe.dreamer.power * _spread() + foe.dreamt * foe.dreamer.echo, false, "dream")


## The sword domain's time only runs during fighting, so the walk between waves does not waste it.
func _step_domain(dt: float) -> void:
	if domain.is_empty():
		return
	domain.left -= dt
	domain.tick -= dt
	if domain.left <= 0.0 or domain.source.dead:
		domain = {}
	elif domain.tick <= 0.0:
		domain.tick += DOMAIN_TICK
		_domain_sword()


## One of the sword domain's flying swords drops on this enemy, or on a random one.
func _domain_sword(prey: Unit = null) -> void:
	var foes := _prey(domain.source)
	if foes.is_empty():
		return
	if prey == null or prey.dead:
		prey = foes[state.rng.randi() % foes.size()]
	_rain(domain.source, prey, 0, domain.power, 1)


## Wind-up done: burn your own blood, then slash across the whole field.
func _cleave(unit: Unit) -> void:
	unit.windup = 0.0
	unit.lunge = 1.0
	unit.hp = maxf(1.0, unit.hp - unit.max_hp * (0.3 if unit.is_ally() else 0.05))
	event.emit("cleave", {"unit": unit})
	var blow := unit.atk * 5.5
	if unit.is_ally():
		blow = unit.atk * Legacy.value("thuan_nhac", "dmg", unit.ult_rank) / 100.0 * (1.0 + unit.mod("skill_dmg") / 100.0)
		blow += unit.max_hp * Legacy.value("thuan_nhac", "life", unit.ult_rank) / 100.0
	for foe in _prey(unit):
		_hit(unit, foe, blow * _spread(), unit.is_ally() and _roll_crit(unit))


func _charge(unit: Unit) -> void:
	unit.channel = CHARGE_TIME
	event.emit("charge", {"unit": unit, "target": _mark(unit)})


## The enemy with the most health, the prey of Heaven Severing Slash.
func _mark(unit: Unit) -> Unit:
	var best: Unit = null
	for foe in _prey(unit):
		if best == null or foe.hp > best.hp:
			best = foe
	return best


## Charge done: one sword strike down on the enemy with the most health.
func _sever(unit: Unit) -> void:
	unit.channel = 0.0
	var target := _mark(unit)
	if target == null:
		unit.chi = CHI_MAX
		return
	unit.lunge = 1.0
	event.emit("sever", {"unit": target, "from": unit})
	if not unit.is_ally():
		_hit(unit, target, unit.atk * 7.0 * _spread(), false)
		return
	var power := Legacy.value("kiem_tram", "dmg", unit.ult_rank) / 100.0 * (1.0 + unit.mod("skill_dmg") / 100.0)
	_hit(unit, target, unit.atk * power * _spread(), true)
	if target.dead:
		unit.chi = Legacy.value("kiem_tram", "refund", unit.ult_rank)


# --- Grounds of Inheritance ---------------------------------------------------

## Entering a trial: full health, the trial name appears, then a short walk to the place.
func _begin_trial() -> void:
	var trial := _trial()
	wave = int(trial.step)
	room = 0
	wit = int(trial.wit)
	choices.clear()
	_revive(heroes[0], 1.0)
	phase = Phase.WALK
	night_title = true
	timer = NIGHT_TITLE_TIME
	event.emit("stage_start", {"night": state.night, "stage": state.stage})


func _trial() -> Dictionary:
	return state.heroes[state.trial_hero].trial


func _master() -> Dictionary:
	return Legacy.MASTERS[Legacy.info(_trial().id).kind]


## End of the walk: reach a fork, meet the remnant soul for the heart test, or step into the final fight.
func _arrive() -> void:
	match wave:
		1:
			var doors: Array = ["foe", ["trap", "luck"][state.rng.randi() % 2]]
			if state.rng.randf() < 0.45:
				doors = Legacy.DOORS.keys()
			var offer: Array[Dictionary] = []
			for door: String in doors:
				offer.append({"door": door})
			# Shuffle the door order so every run is different.
			for i in range(offer.size() - 1, 0, -1):
				var j := state.rng.randi() % (i + 1)
				var held := offer[i]
				offer[i] = offer[j]
				offer[j] = held
			_offer(offer, DOOR_TIME)
		2:
			var asks: Array = _master().asks
			var ask: Dictionary = asks[state.rng.randi() % asks.size()]
			question = ask.ask
			var offer: Array[Dictionary] = []
			for i in ask.answers.size():
				offer.append({"boon": Legacy.BOONS.keys()[i], "text": ask.answers[i]})
			_offer(offer, ASK_TIME)
		_:
			_spawn_master()


func _offer(offer: Array[Dictionary], time: float) -> void:
	choices = offer
	phase = Phase.CHOICE
	timer = time
	for unit in heroes:
		unit.moving = false
	event.emit("choice", {})


## Position of door i at the fork.
func choice_x(index: int) -> float:
	return 496.0 + (index - (choices.size() - 1) * 0.5) * 150.0


func _step_choice(dt: float) -> void:
	timer -= dt
	if timer <= 0.0:
		choose(_own_choice())


## If the player does not pick, the hero picks: seek fortune when low on health, fight when healthy.
func _own_choice() -> int:
	var hero := heroes[0]
	var wish: Array = ["edge"]
	if wave == 1:
		wish = ["luck", "foe", "trap"] if hero.hp < hero.max_hp * 0.5 else ["foe", "luck", "trap"]
	for want: String in wish:
		for i in choices.size():
			if choices[i].get("door", choices[i].get("boon")) == want:
				return i
	return 0


func choose(index: int) -> void:
	if phase != Phase.CHOICE or index < 0 or index >= choices.size():
		return
	var pick := choices[index]
	choices.clear()
	var hero := heroes[0]
	event.emit("chosen", {"unit": hero, "pick": pick})
	if pick.has("boon"):
		state.pass_trial(wit, pick.boon)
		_begin_trial()
		return
	var door: Dictionary = Legacy.DOORS[pick.door]
	if pick.door == "foe":
		_spawn_guards()
		phase = Phase.FIGHT
		return
	wit += int(door.wit)
	if door.has("heal"):
		_heal(hero, hero.max_hp * float(door.heal) / 100.0)
	hero.hp -= hero.max_hp * float(door.get("hurt", 0.0)) / 100.0
	if hero.hp <= 0.0:
		_kill(hero)
		_wiped()
		return
	_next_room()


func _next_room() -> void:
	room += 1
	if room >= Legacy.ROOMS:
		state.pass_trial(wit, "")
		_begin_trial()
		return
	phase = Phase.WALK
	timer = WALK_TIME + 0.5


## Strength of the hero taking the trials: dps is basic attack damage per second, life is effective health
## (damage reduction included), drain is health drained back per second.
func _measure() -> Dictionary:
	var hero := heroes[0]
	var dps := hero.atk / hero.interval * (1.0 + hero.crit * (1.0 + hero.mod("crit_dmg") / 100.0))
	return {"dps": dps, "life": hero.max_hp / hero.taken, "drain": dps * hero.leech * TRIAL_DRAIN / hero.taken}


## Difficulty matched to how the hero taking the trials spent their points (Legacy.MASTERS).
func _might() -> Array[float]:
	var first := float(state.branch_points(state.trial_hero, 0, 99))
	var second := float(state.branch_points(state.trial_hero, 1, 99))
	var total := first + second
	var by_branch: Array = _master().might
	var lean := second / maxf(1.0, total)
	# 0 when everything is in one branch, 1 when split evenly between the two.
	var split := 4.0 * lean * (1.0 - lean)
	var result: Array[float] = []
	for i in 3:
		# Interpolate by ratio: the two branches can differ many times over.
		var fit := pow(by_branch[0][i], 1.0 - lean) * pow(by_branch[1][i], lean)
		if i < 2:
			fit *= 1.0 - Legacy.SPLIT_EASE * split
		result.append(lerpf(Legacy.PLAIN_MIGHT[i], fit, clampf(total / 25.0, 0.0, 1.0)))
	result[1] *= float(_master().strain.get(_trial().id, 1.0))
	return result


func _spawn_guards() -> void:
	var size := _measure()
	var count := 2 if room == 0 else 3
	for i in count:
		var lead := room == Legacy.ROOMS - 1 and i == 0
		var unit := _enemy({"kind": TRIAL_POOL[state.rng.randi() % TRIAL_POOL.size()], "rank": 1 if lead else 0})
		unit.max_hp = size.dps * TRIAL_FOE_HP * float(unit.info.hp) * (1.5 if lead else 1.0)
		unit.hp = unit.max_hp
		unit.atk = size.life * TRIAL_FOE_ATK * _might()[2] / 100.0 * float(unit.info.atk) * float(unit.info.interval)
		unit.x = WIDTH + 30.0 + i * 46.0
		enemies.append(unit)


func _spawn_master() -> void:
	var size := _measure()
	var trial := _trial()
	var info := _master()
	var unit := _enemy({"kind": info.kind, "rank": 2})
	var might := _might()
	unit.max_hp = size.dps * MASTER_HP * float(might[0])
	unit.hp = unit.max_hp
	# Make up for the health drained back, so life drain gear helps without making one immortal.
	unit.atk = (size.life * MASTER_ATK / 100.0 * float(might[1]) + size.drain) * unit.interval
	unit.skills.assign([info.skills[trial.id]])
	unit.skill_left = 5.0
	unit.tint = Color("e2f0ff")
	unit.x = WIDTH + 30.0
	enemies.append(unit)
	var hero := heroes[0]
	var boon: Dictionary = Legacy.BOONS.get(trial.boon, {})
	if not boon.is_empty():
		hero.add_buff(boon.buff, boon.value, INF)
	var edge := wit * Legacy.WIT_POWER + int(trial.tries) * Legacy.TRY_POWER
	if edge > 0.0:
		hero.buffs.atk = [hero.buff("atk") + edge, INF]
	_duel = 0.0
	phase = Phase.INTRO
	timer = INTRO_TIME
	event.emit("boss_intro", {"unit": unit})


func _step_duel(dt: float) -> void:
	var master := boss()
	if state.trial_hero < 0 or master == null:
		return
	var before := maxf(0.0, _duel - FADE_AFTER)
	_duel += dt
	var after := maxf(0.0, _duel - FADE_AFTER)
	if after > 0.0:
		master.buffs.vuln = [after * FADE_RATE, 1.0]
		master.atk *= (100.0 + after * FADE_RATE) / (100.0 + before * FADE_RATE)


func _trial_cleared() -> void:
	_end_ults()
	if wave == 1:
		wit += int(Legacy.DOORS.foe.wit)
		_next_room()
		return
	event.emit("inherit", {"unit": heroes[0], "id": _trial().id})
	phase = Phase.WALK
	timer = WALK_TIME
	state.finish_trial()


## The boss uses the next skill in its list; with enough enemies already, it skips the summoning move.
func _cast_boss(unit: Unit, foes: Array[Unit]) -> void:
	unit.skill_left = Data.GIANT_SKILL_CD if unit.is_giant() else Data.STAGED_SKILL_CD if unit.staged else Data.BOSS_SKILL_CD
	if "vogiap" in unit.begun:
		unit.skill_left = Data.PLATE_SKILL_CD
	var id := ""
	for i in unit.skills.size():
		var pick := unit.skills[unit.next_skill % unit.skills.size()]
		unit.next_skill += 1
		if not Data.BOSS_SKILLS[pick].has("minion") or enemies.size() < 5:
			id = pick
			break
	if id == "":
		return
	event.emit("skill", {"unit": unit, "name": Data.BOSS_SKILLS[id].name, "id": id})
	var prey := _alive(foes)
	match id:
		"taisinh":
			_heal(unit, unit.max_hp * 0.08)
		"goibay", "goithi", "trungtrieu", "dungu":
			_summon(unit, Data.BOSS_SKILLS[id].minion, Data.BOSS_SKILLS[id].count)
		"kiemvuc":
			domain = {"source": unit, "left": 5.0, "tick": 0.0, "power": 0.55}
		"tramthien":
			_charge(unit)
		"tuongson":
			titan = {"source": unit, "left": 4.0, "stored": 0.0, "guard": 55.0, "power": 6.0, "back": 0.0}
		"doannhac":
			unit.windup = WINDUP_TIME
		"hoisinh":
			_heal(unit, unit.max_hp * 0.05)
			unit.add_buff("immortal", 1.0, 2.0)
			unit.add_buff("haste", 45.0, 6.0)
			event.emit("rebirth", {"unit": unit})
		"hoaphung":
			_fly(unit, 2.6, 65.0, 0.0)
			_heal(unit, unit.max_hp * 0.03)
		"anhquy":
			_scatter(unit, 0.45, 2.4)
		"doclien":
			lotus = {"source": unit, "left": 5.0, "tick": 0.0, "venom": 10.0}
		"hopthe":
			if enemies.size() < 2:
				var beast := _enemy({"kind": "cuthu", "rank": 0})
				beast.max_hp = unit.max_hp * 0.14
				beast.hp = beast.max_hp
				beast.atk = unit.atk * 0.8
				beast.tint = unit.tint
				beast.x = unit.x - 40.0
				enemies.append(beast)
				event.emit("fuse", {"unit": beast, "from": [unit.x]})
		"chienthe":
			# The founding master grows giant: takes less damage and punches harder; the rest is in _shoot.
			unit.body = MASTER_BODY
			unit.add_buff("guard", 40.0, MASTER_BODY)
		"toaihu":
			# Gathers strength for a beat then punches; the more health lost, the heavier.
			var front := _nearest(unit, prey)
			var blow := _shoot(unit, front, 2.2 + 1.8 * (1.0 - unit.hp / unit.max_hp), "fist", 0.2, 0.0)
			blow.big = true
			blow.t = -4.0
		"mongdiep":
			for foe in prey:
				_lull(unit, foe, 2.5, 4.5, 0.4)
		"docham":
			# Stings the nearest hero three times in a row, each sting one beat after the previous.
			var front := _nearest(unit, prey)
			for i in 3:
				var sting := _shoot(unit, front, 0.5, "claw", 0.18, 0.0)
				sting.venom = float(Data.ENEMIES.hatvuong.venom)
				sting.t = -i * 1.4
		"lannghien":
			# Curls up and rolls through the whole team; meanwhile the shell blocks nearly all damage.
			unit.add_buff("guard", 50.0, Data.CURL_TIME)
			for foe in prey:
				foe.stun = 1.0
				_hit(unit, foe, unit.atk * 0.7 * _spread(), false)
		"vanthu":
			unit.add_buff("spikes", 25.0, 4.0)
			for foe in prey:
				_shoot(unit, foe, 0.7, "thorn", 0.5, 0.0)
		"cuongsa":
			# The sandstorm blows the whole team back and slows their hands.
			for foe in prey:
				foe.add_buff("slow", 30.0, 4.0)
				foe.x = maxf(foe.x - 36.0, 16.0)
				_hit(unit, foe, unit.atk * 0.5 * _spread(), false)
		"hutmau":
			# Bites the hero with the least health, then heals itself.
			prey.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp / a.max_hp < b.hp / b.max_hp)
			_shoot(unit, prey[0], 1.1, "claw", 0.18, 0.0)
			_heal(unit, unit.max_hp * 0.05)
		"muadoc":
			for foe in prey:
				_shoot(unit, foe, 0.7, "venom", 0.7, 0.0)
		"diachan":
			for foe in prey:
				if absf(foe.x - unit.x) <= 170.0:
					foe.stun = 1.0
					_hit(unit, foe, unit.atk * 0.9 * _spread(), false)
		"khoalinh":
			# The whole team's skills are pushed back a few seconds.
			for foe in prey:
				if foe.is_hero():
					for slot in foe.waits.size():
						if foe.loadout[slot] != "":
							foe.waits[slot] = minf(foe.waits[slot] + 3.0, skill_cd(foe, slot))
				_shoot(unit, foe, 0.45, "hex", 0.6, 0.0)
		"oankhoc":
			for foe in prey:
				foe.stun = 0.8
				_hit(unit, foe, unit.atk * 0.4 * _spread(), false)
		"khihai":
			# Swells behind a layer of shield; the rest is in _swell.
			unit.chain = 0
			_swell_up(unit)
		"kiemtoa" when "songkiem" in unit.begun:
			_clamp_two(unit, prey)
		"kiemtoa":
			# Clamps the nearest hero and grinds down.
			var front := _nearest(unit, prey)
			front.stun = maxf(front.stun, Data.GRIP_TIME)
			_hit(unit, front, unit.atk * 0.6 * _spread(), false)
			if not front.dead:
				_add_dot(unit, front, "crush", Data.GRIP_CRUSH, Data.GRIP_TIME, 1)
			event.emit("grip", {"unit": front})
		"loiphat":
			# Lightning strikes the hero with the highest attack, then jumps to the one standing nearest.
			var mark: Unit = prey[0]
			for foe in prey:
				if foe.is_hero() and (not mark.is_hero() or foe.atk > mark.atk):
					mark = foe
			var next: Unit = null
			for foe in prey:
				if foe != mark and (next == null or absf(foe.x - mark.x) < absf(next.x - mark.x)):
					next = foe
			event.emit("bolt", {"unit": mark})
			mark.stun = maxf(mark.stun, Data.SMITE_STUN)
			_hit(unit, mark, unit.atk * 1.2 * _spread(), false)
			if next != null:
				event.emit("bolt", {"unit": next})
				next.stun = maxf(next.stun, 0.6)
				_hit(unit, next, unit.atk * 0.6 * _spread(), false)
		"machai":
			# Ink covers where the team stands; everyone attacks weaker.
			for foe in prey:
				foe.add_buff("weak", Data.MURK_WEAK, Data.MURK_TIME)
				_shoot(unit, foe, 0.5, "ink", 0.6, 0.0)
		"sinhsinh":
			# Grows more after each use: the longer the battle, the heavier the hits.
			if unit.gain < Data.GROW_KING * Data.GROW_KING_MAX - 0.01:
				_thrive(unit, Data.GROW_KING)
		"mehon":
			# Spores put the whole team to sleep; whoever gets hit wakes up.
			for foe in prey:
				foe.asleep = true
				foe.stun = maxf(foe.stun, Data.SLEEP_TIME)
			event.emit("spores", {"unit": unit})
		"mihoac":
			# Charms the hero with the highest attack into attacking teammates.
			var puppet: Unit = null
			for foe in prey:
				if foe.is_hero() and (puppet == null or foe.atk > puppet.atk):
					puppet = foe
			if puppet != null:
				puppet.charm = Data.CHARM_TIME
				puppet.cooldown = minf(puppet.cooldown, 0.4)
				event.emit("charm", {"unit": puppet})
		"truyhon":
			# Three arrows at the hero with the least health, then slips into the foliage.
			prey.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp / a.max_hp < b.hp / b.max_hp)
			var weak := prey[0]
			var power := Data.ARROW_HIT / 100.0 * (1.0 + Data.ARROW_FINISH / 100.0 if weak.hp < weak.max_hp * 0.4 else 1.0)
			for i in 3:
				_shoot(unit, weak, power, "arrow", 0.3, 0.0).t = -i * 0.8
			unit.hidden = Data.BOSS_CAMO
			event.emit("camo", {"unit": unit})
		"gieomam":
			# Summons Sproutlings, each already carrying a rebirth seed.
			var before := enemies.size()
			_summon(unit, Data.BOSS_SKILLS[id].minion, Data.BOSS_SKILLS[id].count, Data.SEEDLING)
			for i in range(before, enemies.size()):
				enemies[i].seed = Data.SEED_MINION
		"cuuvi":
			# Nine fireballs from nine tail tips, each flying at a random hero.
			# Fewer tails, fewer but heavier balls.
			var tails := _tails(unit)
			var force := Data.FOXFIRE_HIT / 100.0 * Data.FOXFIRE_COUNT / tails * (1.0 + Data.TAILS_FORCE / 100.0 * unit.begun.count("doanvi"))
			for i in tails:
				var ball := _shoot(unit, prey[state.rng.randi() % prey.size()], force, "flame", 0.45, 0.0)
				ball.from_x = unit.x + 14.0 + sin((i - 4) * 0.34) * 44.0
				ball.from_y = 30.0 + cos((i - 4) * 0.34) * 44.0
				ball.t = -i * 0.36
				ball.scorch = float(Data.ENEMIES.viemho.scorch)
		"lietdia":
			# A great hammer comes down on the front hero, and the ground under each hero cracks open with fire.
			var front := _nearest(unit, prey)
			front.stun = maxf(front.stun, Data.ANVIL_STUN)
			_hit(unit, front, unit.atk * Data.ANVIL_HIT / 100.0 * _spread(), false)
			for foe in prey:
				if foe.is_hero():
					_scald(unit, foe.x, Data.CRACK_RADIUS, Data.CRACK_TIME, Data.CRACK_BURN)
			event.emit("smash", {"unit": front, "big": true})
		"phanvu":
			for foe in prey:
				var plume := _shoot(unit, foe, Data.FEATHER_HIT / 100.0, "plume", 0.55, 0.0)
				plume.scorch = Data.FEATHER_BURN
				plume.scorch_time = Data.FEATHER_TIME
		"daphoa":
			# Flies through the whole team and back, leaving a long trail of fire.
			var middle := 0.0
			for foe in prey:
				foe.x = maxf(foe.x - Data.GALLOP_PUSH, 16.0)
				middle += foe.x / prey.size()
				_hit(unit, foe, unit.atk * Data.GALLOP_HIT / 100.0 * _spread(), false)
			_scald(unit, middle, 120.0, Data.TRAIL_TIME, Data.TRAIL_BURN)
			event.emit("gallop", {"unit": unit, "to": middle})
		"phuntrao":
			# The ground shakes, then lava pillars erupt one by one, starting from the front hero.
			prey.sort_custom(func(a: Unit, b: Unit) -> bool: return a.x > b.x)
			for i in prey.size():
				var geyser := _shoot(unit, prey[i], Data.GEYSER_HIT / 100.0, "geyser", 0.35, 0.0)
				geyser.t = -(Data.GEYSER_WAIT + i * Data.GEYSER_GAP) / 0.35
				geyser.stun = Data.GEYSER_STUN


## Ye Ying appears behind the prey: ranged enemies first, then the weakest one.
func _blink(unit: Unit, foes: Array[Unit], power: float) -> void:
	var prey: Unit = null
	for foe in foes:
		if prey == null or (foe.reach > 100.0 and prey.reach <= 100.0) or ((foe.reach > 100.0) == (prey.reach > 100.0) and foe.hp < prey.hp):
			prey = foe
	_leap(unit, prey, 1.6)
	_hit(unit, prey, unit.atk * power * _spread(), true)


## Dashes behind an enemy, then stays stealthed for a while.
func _leap(unit: Unit, prey: Unit, hide: float) -> void:
	var from := unit.x
	unit.x = minf(prey.x + 30.0, WIDTH - 24.0)
	unit.facing = -1.0
	unit.strike = 30.0
	unit.hidden = hide
	unit.returning = true
	unit.cooldown = unit.interval
	event.emit("blink", {"unit": unit, "from": from})


## Qing Luan calls the missing spirit pet; with the pack complete, heals the whole pack.
func _call_pet(unit: Unit, heal: float) -> void:
	for pet in _alive(pets):
		if not pet.fused.is_empty():
			# While the pack is fused, tend to the giant beast.
			_heal(pet, pet.max_hp * heal / 200.0, unit)
			return
	var pack := _pack(unit)
	for i in pack.size():
		var kind: String = pack[i]
		var twin: int = pack.slice(0, i).count(kind)
		if pets.filter(func(p: Unit) -> bool: return p.kind == kind and not p.dead).size() > twin:
			continue
		_add_pet(unit, kind, twin)
		return
	for pet in _alive(pets):
		_heal(pet, pet.max_hp * heal / 100.0, unit)


## The full pack. Twin Spirits allows calling one more Spirit Wolf, and then one more Spirit Boar.
func _pack(unit: Unit) -> Array[String]:
	var pack: Array[String] = []
	pack.assign(Data.PETS.keys() + ["linhlang", "linhtru"].slice(0, int(unit.mod("twin"))))
	return pack


## twin: how many of the same kind there already are.
func _add_pet(unit: Unit, kind: String, twin: int) -> Unit:
	var info: Dictionary = Data.PETS[kind]
	var pet := Unit.new()
	pet.owner = unit
	pet.kind = kind
	pet.home = info.home - 22.0 * twin
	pet.front = info.front - 22.0 * twin
	pet.fly = info.fly
	pet.size = info.scale
	pet.taken = info.taken
	pet.interval = info.interval
	pet.reach = info.range
	pet.stand = info.stand
	pet.speed = info.speed
	pet.melee = true
	pet.x = unit.x + 34.0
	_refresh_pet(pet)
	pet.hp = pet.max_hp
	pets.append(pet)
	event.emit("summon", {"unit": pet})
	return pet


## weak: fraction of a normally summoned enemy's strength that these summoned enemies have.
func _summon(boss_unit: Unit, kind: String, count: int, weak := 1.0) -> void:
	for i in count:
		var minion := Unit.new()
		minion.kind = kind
		minion.master = boss_unit
		minion.tint = boss_unit.tint
		var info: Dictionary = Data.ENEMIES[minion.kind]
		minion.info = info
		minion.size = float(info.scale) * 0.75
		var small := (Data.PACK_MINION if info.has("pack") else 1.0) * weak
		minion.max_hp = state.foe_hp() * 0.5 * small
		minion.hp = minion.max_hp
		minion.atk = state.foe_atk() * 0.6 * small
		minion.interval = info.interval
		minion.reach = float(info.range) + 8.0 * i
		minion.speed = info.speed
		minion.fly = info.fly
		minion.aid = _first_aid(info)
		minion.facing = -1.0
		minion.x = boss_unit.x - 20.0 - 24.0 * i
		enemies.append(minion)


## The sand worm crawls under the sand next to the hero at the back, lies there long enough, then surfaces.
func _tunnel(unit: Unit, foes: Array[Unit], dt: float) -> void:
	unit.dive -= dt
	var prey: Unit = null
	for foe in _alive(foes):
		if foe.is_hero() and (prey == null or foe.x < prey.x):
			prey = foe
	if prey == null:
		return
	var goal := prey.x + unit.reach * 0.8
	unit.x = move_toward(unit.x, goal, unit.speed * 2.0 * dt)
	unit.moving = true
	if unit.dive <= 0.0 and absf(unit.x - goal) < 2.0:
		unit.buried = false
		unit.bites = 0
		unit.cooldown = 0.4
		unit.facing = -1.0
		event.emit("emerge", {"unit": unit})


## A support enemy heals the most badly hurt one, itself included.
func _mend(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or unit.x >= WIDTH - 12.0:
		return
	var hurt := _weakest(enemies.filter(func(foe: Unit) -> bool: return not foe.buried and foe.hp < foe.max_hp * 0.95))
	if hurt == null:
		return
	unit.aid = Data.MEND_EVERY
	_heal(hurt, minf(hurt.max_hp * float(unit.info.mend) / 100.0, unit.max_hp * Data.MEND_CAP))
	event.emit("mend", {"unit": unit, "target": hurt})


## Beetle Tide: for each summoned beetle still alive, the boss recovers a little health every second.
func _tend_brood(unit: Unit, dt: float) -> void:
	if not "trungtrieu" in unit.skills:
		return
	unit.aid -= dt
	if unit.aid > 0.0:
		return
	unit.aid += 1.0
	var brood := enemies.filter(func(foe: Unit) -> bool: return foe.master == unit and not foe.dead).size()
	if brood > 0 and unit.hp < unit.max_hp:
		_heal(unit, unit.max_hp * Data.BROOD_REGEN / 100.0 * mini(brood, 3))


## The boss's health fell to a mark: it stops to change, and nothing can hurt it meanwhile.
func _turn(unit: Unit) -> void:
	var act: Dictionary = unit.acts.pop_front()
	unit.turn = act.id
	unit.turning = Data.TURN_TIME
	unit.stun = 0.0
	unit.asleep = false
	unit.lunge = 0.0
	if not unit.stance in ["", "split"]:
		unit.stance = ""
	_spit(unit)
	_unclamp(unit)
	unit.breath = 0.0
	if unit.fuse > 0.0:
		unit.fuse = 0.0
		unit.shield = 0.0
	event.emit("turn", {"unit": unit, "id": act.id, "name": Data.BOSS_ACTS[act.id].name})


## Keeps the stages of a boss going. True while it is changing and can do nothing else.
func _step_acts(unit: Unit, foes: Array[Unit], dt: float) -> bool:
	if "huyetnguyet" in unit.begun:
		var wolves := enemies.filter(func(foe: Unit) -> bool: return foe.master == unit and foe.kind == "soi" and not foe.dead).size()
		var fury := Data.FURY_POWER if "cuongno" in unit.begun else 0.0
		unit.buffs.power = [fury + Data.MOON_POWER * mini(wolves, Data.MOON_WOLVES), INF]
	if unit.stance == "split":
		_step_split(unit, dt)
	if not unit.stance in ["soar", "flight"]:
		unit.fly = move_toward(unit.fly, unit.perch, 200.0 * dt)
	if unit.turning <= 0.0:
		_step_habits(unit, _alive(foes), dt)
		if unit.dead:
			return true
	if unit.turning <= 0.0 and not unit.acts.is_empty() and unit.hp <= unit.max_hp * float(unit.acts[0].at) / 100.0:
		_turn(unit)
	if unit.turning <= 0.0:
		return false
	unit.turning -= dt
	if unit.turning <= 0.0:
		unit.turning = 0.0
		_begin_act(unit, unit.turn, _alive(foes))
	return true


func _begin_act(unit: Unit, id: String, prey: Array[Unit]) -> void:
	unit.begun.append(id)
	unit.effort = 0.0
	_poise(unit)
	match id:
		"chienky":
			_spawn(unit, "chienky", unit.x - 34.0, unit.max_hp * Data.BANNER_HP / 100.0, 0.0)
			_go_down(unit, "chienky", Data.KNEEL_TIME)
		"nammoc":
			for i in Data.SPORE_COUNT:
				event.emit("split", {"unit": _spawn(unit, "namcon", unit.x - 40.0 + 30.0 * i, unit.max_hp * Data.SPORE_HP / 100.0, unit.atk * Data.SPORE_ATK)})
			_go_down(unit, "namcon", Data.SPORE_TIME)
		"khomoc":
			_spawn(unit, "moctam", unit.x - 36.0, unit.max_hp * Data.HEART_HP / 100.0, 0.0)
			_go_down(unit, "moctam", Data.HEART_TIME)
		"lienhoan":
			unit.chain = 0
			_swell_up(unit)
			event.emit("skill", {"unit": unit, "name": Data.BOSS_SKILLS.khihai.name, "id": "khihai"})
		"songkiem":
			_clamp_two(unit, prey)
		"tichloi":
			unit.charge = 0
		"battrao":
			# Whoever stands in front stays free, or nobody could cut the arms.
			var grabbed := prey.filter(func(foe: Unit) -> bool: return foe.is_hero())
			grabbed.sort_custom(func(a: Unit, b: Unit) -> bool: return a.x < b.x)
			for foe: Unit in grabbed.slice(0, -1):
				var arm := _spawn(unit, "xuctu", foe.x + 16.0, unit.max_hp * Data.ARM_HP / 100.0, unit.atk)
				arm.victim = foe
				arm.aid = Data.ARM_TIME
				event.emit("coil", {"unit": arm, "target": foe})
			unit.set_stance("ink", Data.ARM_TIME + 0.5)
		"tatden", "liepan":
			unit.again = 0.0
		"songthan", "ketqua", "nghichlan":
			unit.raged = true
			unit.choked = false
			_rage(unit)
		"doanvi":
			_rise_again(unit, Data.TAILS_HP)
			unit.skill_left = minf(unit.skill_left, 1.5)
			event.emit("tails", {"unit": unit, "left": _tails(unit)})
		"toibinh":
			unit.lasted = 0.0
			unit.set_stance("forge", Data.FORGE_TIME)
		"hoadiem":
			unit.again = Data.OMEN_TIME
		"phanno":
			unit.again = Data.WRATH_EVERY
		"lolo":
			unit.lasted = 0.0
			unit.add_buff("vuln", Data.CORE_WEAK, INF)
		"longphi":
			unit.lasted = 0.0
			unit.swept.clear()
			unit.set_stance("flight", Data.FLIGHT_TIME * Data.FLIGHT_PASSES)
			event.emit("fly", {"unit": unit})
		"longhon":
			_rise_again(unit, Data.SOUL_HP)
			unit.lasted = 0.0
			_soul_again(unit, 0.0)
			# Coiled in the air it is far taller than it was on the ground.
			unit.size *= 0.86
		"phanthe":
			var snake := _spawn(unit, "huyenxa", unit.x - 40.0, unit.max_hp * Data.SNAKE_HP / 100.0, unit.atk * Data.SNAKE_ATK)
			event.emit("part", {"unit": snake})
		"camre":
			unit.pulse = 1.0
			unit.set_stance("root", Data.ROOT_TIME)
			event.emit("root", {"unit": unit})
		"khovinh":
			unit.season = ""
			unit.again = 0.0
			unit.pulse = 1.0
		"songtru":
			unit.pulse = 1.0
			for i in 2:
				var kind: String = ["truchien", "trusinh"][i]
				for old in enemies:
					if old.master == unit and old.kind == kind:
						old.dead = true
				_spawn(unit, kind, unit.x - 26.0 - 32.0 * i, unit.max_hp * Data.TOTEM_HP / 100.0, 0.0)
		"tamphu":
			unit.wards = Data.WARD_COUNT
		"oanniem", "docbao", "nuot":
			# These come again and again; the first time right away.
			unit.again = 0.0
		"quymon":
			_spawn(unit, "quymon", unit.x - 44.0, unit.max_hp * Data.GATE_HP / 100.0, 0.0).aid = 1.0
		"quyanh":
			_rise_again(unit, Data.SHADE_HP)
			unit.perch = 10.0
			unit.add_buff("haste", Data.SHADE_HASTE, INF)
		"vogiap":
			unit.plated = false
			unit.add_buff("vuln", Data.PLATE_WEAK, INF)
			unit.add_buff("haste", Data.PLATE_HASTE, INF)
			event.emit("shards", {"unit": unit})
			for foe in prey:
				_hit(unit, foe, unit.atk * Data.PLATE_SHARDS / 100.0 * _spread(), false)
		"khaihoa":
			unit.blooms = Data.BLOOM_COUNT
			unit.pecks = 0
			unit.pulse = 1.0
		"bonhao":
			unit.set_stance("soar", Data.SOAR_TIME)
			event.emit("soar", {"unit": unit})
		"satlong":
			unit.raged = true
			_rage(unit)
			event.emit("burrow", {"unit": unit})
			unit.set_stance("dive", Data.DIVE_TIME)
		"longcot":
			_rise_again(unit, Data.BONES_HP)
			unit.add_buff("power", Data.BONES_POWER, INF)
		"phanthan":
			# The small slimes carry part of its health away.
			var part := unit.max_hp * Data.SPLIT_SHARE / 100.0
			for i in Data.SPLIT_COUNT:
				var child := _spawn(unit, "nhaycon", unit.x - 34.0 - 30.0 * i, part, unit.atk * Data.SPLIT_ATK)
				event.emit("split", {"unit": child})
			unit.hp = maxf(1.0, unit.hp - part * Data.SPLIT_COUNT)
			unit.size *= 0.8
			unit.set_stance("split", Data.SPLIT_TIME)
		"huyetnguyet":
			unit.add_buff("haste", Data.MOON_HASTE, INF)
			if enemies.size() < 5:
				_summon(unit, "soi", Data.BOSS_SKILLS.goibay.count)
		"huyetken":
			unit.shield = unit.max_hp * Data.COCOON_SHELL / 100.0
			unit.shield_left = INF
			unit.set_stance("cocoon", Data.COCOON_TIME)
		"lotxac":
			_rise_again(unit, Data.SHED_HP)
			unit.add_buff("haste", Data.SHED_HASTE, INF)
		"xungtran":
			unit.swept.clear()
			unit.set_stance("back")
		"matranh":
			for i in Data.THRALL_COUNT:
				_spawn(unit, "matranh", unit.x - 50.0 + 34.0 * i, unit.max_hp * Data.THRALL_HP / 100.0, unit.atk * Data.THRALL_ATK)
			unit.set_stance("gone", Data.MIST_TIME)
		"hienhinh":
			unit.skills = unit.skills.filter(func(skill: String) -> bool: return not Data.BOSS_SKILLS[skill].has("minion"))
			unit.add_buff("haste", Data.RISE_HASTE, INF)
			unit.add_buff("power", Data.RISE_POWER, INF)
			unit.skill_left = minf(unit.skill_left, 1.5)
		"cuongno":
			unit.add_buff("haste", Data.FURY_HASTE, INF)
			unit.add_buff("power", Data.FURY_POWER, INF)
	_find_place(unit, prey)


## A boss that changed while in the middle of the team walks back out in front of it first.
func _find_place(unit: Unit, prey: Array[Unit]) -> void:
	if prey.is_empty():
		return
	unit.facing = -1.0
	if unit.stance == "" and prey.any(func(foe: Unit) -> bool: return foe.is_hero() and foe.x > unit.x):
		unit.set_stance("home")


## Down, and not a target, until its pledge is destroyed or time is up.
func _go_down(unit: Unit, pledge: String, time: float) -> void:
	unit.pledge = pledge
	unit.dots.clear()
	unit.set_stance("kneel", time)
	event.emit("kneel", {"unit": unit})


## Time is up and something of its pledge is left: the boss comes back.
func _get_up(unit: Unit, left: Array[Unit], prey: Array[Unit]) -> void:
	for thing in left:
		thing.dead = true
	unit.stance = ""
	match unit.pledge:
		"chienky":
			_rise_again(unit, Data.KNEEL_HP)
		"namcon":
			_rise_again(unit, Data.SPORE_BACK * left.size())
		"moctam":
			_rise_again(unit, Data.HEART_BACK)
			event.emit("whip", {"unit": unit})
			for foe in prey:
				_hit(unit, foe, unit.atk * Data.HEART_LASH / 100.0 * _spread(), false)
	event.emit("stand", {"unit": unit})
	_find_place(unit, prey)


## A swell behind a shield; in a chain each one is thicker with rage than the last.
func _swell_up(unit: Unit) -> void:
	unit.shield = unit.max_hp * Data.SWELL_SHIELD / 100.0
	unit.shield_left = Data.SWELL_TIME * 4.0
	unit.fuse = Data.SWELL_TIME


## Twin Claws: the two nearest heroes, until the crab is hurt enough.
func _clamp_two(unit: Unit, foes: Array[Unit]) -> void:
	_unclamp(unit)
	var prey := foes.filter(func(foe: Unit) -> bool: return foe.is_hero() and not foe.is_absent())
	prey.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.x - unit.x) < absf(b.x - unit.x))
	unit.held.assign(prey.slice(0, Data.CLAMP_COUNT))
	unit.held_left = Data.CLAMP_TIME
	unit.effort = 0.0
	for foe in unit.held:
		foe.stun = maxf(foe.stun, 0.3)
		_hit(unit, foe, unit.atk * 0.6 * _spread(), false)
		if not foe.dead:
			_add_dot(unit, foe, "crush", Data.GRIP_CRUSH, Data.CLAMP_TIME, 1)
		event.emit("grip", {"unit": foe})


func _unclamp(unit: Unit) -> void:
	if unit.held.is_empty():
		return
	for foe in unit.held:
		foe.stun = 0.0
		foe.dots = foe.dots.filter(func(dot: Dictionary) -> bool: return dot.id != "crush")
	unit.held.clear()
	event.emit("unclamp", {"unit": unit})


## Gathering Thunder: leaps from the hero in front to the back, weaker each time, and leaves the queen drained.
func _discharge(unit: Unit, foes: Array[Unit]) -> void:
	unit.charge = 0
	unit.lunge = 1.0
	unit.add_buff("drained", 1.0, Data.THUNDER_REST)
	unit.add_buff("vuln", Data.THUNDER_WEAK, Data.THUNDER_REST)
	event.emit("discharge", {"unit": unit})
	var line := foes.duplicate()
	line.sort_custom(func(a: Unit, b: Unit) -> bool: return a.x > b.x)
	var power := unit.atk * Data.THUNDER_HIT / 100.0
	for foe: Unit in line:
		event.emit("bolt", {"unit": foe})
		_hit(unit, foe, power * _spread(), false)
		power *= Data.THUNDER_KEEP / 100.0


## An ink arm squeezes the hero it holds, until it is cut or tires.
func _step_coil(arm: Unit, dt: float) -> void:
	var prey := arm.victim
	arm.aid -= dt
	if arm.aid <= 0.0 or arm.master.dead or prey == null or prey.dead or not prey in heroes:
		arm.dead = true
		event.emit("uncoil", {"unit": arm, "target": prey})
		return
	prey.stun = maxf(prey.stun, 0.12)
	arm.pulse -= dt
	if arm.pulse <= 0.0:
		arm.pulse += 1.0
		_hit(arm, prey, arm.atk * Data.ARM_CRUSH / 100.0, false, "crush")


## What the boss planted or sent out that still stands.
func _helpers(unit: Unit, kind: String) -> bool:
	return enemies.any(func(foe: Unit) -> bool: return foe.master == unit and foe.kind == kind and not foe.dead)


## Bloom and Wither: one season after the other.
func _step_season(unit: Unit, dt: float) -> void:
	unit.again -= dt
	if unit.again <= 0.0:
		unit.again = Data.SEASON_TIME
		unit.season = "wither" if unit.season != "wither" else "bloom"
		unit.pulse = 1.0
		event.emit("season", {"unit": unit, "id": unit.season})
	if unit.season == "wither":
		unit.buffs.war = [Data.SEASON_POWER, 0.2]
		return
	unit.pulse -= dt
	if unit.pulse <= 0.0:
		unit.pulse += 1.0
		_heal(unit, unit.max_hp * Data.SEASON_HEAL / 100.0)


## Back on its feet with this % HP, clean of everything bad.
func _rise_again(unit: Unit, percent: float) -> void:
	unit.hp = unit.max_hp * percent / 100.0
	unit.dots.clear()
	for stain in STAINS:
		unit.buffs.erase(stain)


## A freshly changed boss waits a beat before its next attack.
func _poise(unit: Unit) -> void:
	unit.cooldown = maxf(unit.cooldown, 0.3)
	unit.skill_left = maxf(unit.skill_left, 1.0)


## An enemy that comes out of a boss, with the health and attack given to it. It is worth nothing on its own.
func _spawn(from: Unit, kind: String, x: float, health: float, attack: float) -> Unit:
	var info: Dictionary = Data.ENEMIES[kind]
	var unit := Unit.new()
	unit.kind = kind
	unit.info = info
	unit.master = from
	unit.tint = from.tint
	unit.size = info.scale
	unit.max_hp = health
	unit.hp = health
	unit.atk = attack
	unit.interval = info.interval
	unit.reach = info.range
	unit.speed = info.speed
	unit.fly = info.fly
	unit.facing = -1.0
	unit.cooldown = 0.6
	unit.spoils = 0.0
	unit.age = state.rng.randf() * 5.0
	unit.x = clampf(x, 30.0, WIDTH - 24.0)
	enemies.append(unit)
	return unit


## Ghosts keep coming out of the gate as long as it stands and the field is not too crowded.
func _step_gate(gate: Unit, dt: float) -> void:
	gate.aid -= dt
	if gate.aid > 0.0 or gate.master.dead:
		return
	gate.aid = Data.GATE_EVERY
	if _alive(enemies).size() >= Data.GATE_CROWD:
		return
	_summon(gate, "oan", 1)
	# The gate never closes by itself, so its ghosts are worth nothing.
	enemies[-1].spoils = 0.0
	event.emit("summon", {"unit": enemies[-1]})


## Three Wards: each skill the team uses tears one down; without any left the elder is dazed.
func _unseal() -> void:
	for foe in enemies:
		if foe.wards <= 0 or foe.dead or foe.turning > 0.0:
			continue
		foe.wards -= 1
		event.emit("ward", {"unit": foe, "left": foe.wards})
		if foe.wards == 0:
			foe.stun = maxf(foe.stun, Data.WARD_DAZE)


## Desert Bloom: enough direct hits knock a flower off.
func _peck(unit: Unit) -> void:
	unit.pecks += 1
	if unit.pecks < Data.BLOOM_HITS:
		return
	unit.pecks = 0
	unit.blooms -= 1
	event.emit("petal", {"unit": unit, "left": unit.blooms})


## Tails the fox still has.
func _tails(unit: Unit) -> int:
	return Data.FOXFIRE_COUNT - Data.TAILS_LOST * unit.begun.count("doanvi")


## Wrath of the Qilin: flames pile up on their own, and a stun knocks some off.
func _step_wrath(unit: Unit, dt: float) -> void:
	if unit.stun > 0.0 and not unit.dazed and unit.heat > 0:
		unit.heat = maxi(0, unit.heat - Data.WRATH_LOST)
		event.emit("calm", {"unit": unit})
	unit.dazed = unit.stun > 0.0
	unit.again -= dt
	if unit.again <= 0.0:
		unit.again = Data.WRATH_EVERY
		if unit.heat < Data.WRATH_MAX:
			unit.heat += 1
			event.emit("heat", {"unit": unit, "count": unit.heat})
	var fury := Data.FURY_HASTE if "cuongno" in unit.begun else 0.0
	unit.buffs.haste = [fury + Data.WRATH_HASTE * unit.heat, INF]


## Fire Omen: losing health puts it off; when time is up, the sky falls and it starts over.
func _step_omen(unit: Unit, foes: Array[Unit], dt: float) -> void:
	unit.again -= dt
	var step := unit.max_hp * Data.OMEN_STEP / 100.0
	while unit.effort >= step:
		unit.effort -= step
		unit.again = minf(Data.OMEN_TIME, unit.again + Data.OMEN_DELAY)
	if unit.again > 0.0:
		return
	unit.again = Data.OMEN_TIME
	unit.lunge = 1.0
	event.emit("omen", {"unit": unit})
	for foe in foes:
		_hit(unit, foe, unit.atk * Data.OMEN_HIT / 100.0 * _spread(), false)
		_ignite(unit, foe, float(unit.info.get("scorch", 0.0)), Data.SCORCH_TIME)


## Bare Core: the longer it lies open, the hotter the air.
func _step_core(unit: Unit, foes: Array[Unit], dt: float) -> void:
	unit.lasted += dt
	_scorch_air(foes, Data.CORE_DRAIN + Data.CORE_RISE * floorf(unit.lasted / Data.CORE_EVERY), dt)


## Air too hot to bear: % of max HP every second. It never kills by itself.
func _scorch_air(foes: Array[Unit], percent: float, dt: float) -> void:
	var drain := percent / 100.0
	for foe in foes:
		if not foe.is_absent() and foe.buff("immortal") <= 0.0:
			foe.hp = maxf(minf(foe.hp, 1.0), foe.hp - foe.max_hp * drain * dt)


## % of max HP the burning lair takes from everyone each second.
static func lair_heat(unit: Unit) -> float:
	return Data.LAIR_BURN + Data.LAIR_RISE * floorf(unit.burning / Data.LAIR_EVERY)


## What a boss keeps doing once its act has begun, even while stunned.
func _step_habits(unit: Unit, foes: Array[Unit], dt: float) -> void:
	if unit.blooms > 0:
		unit.pulse -= dt
		if unit.pulse <= 0.0:
			unit.pulse += 1.0
			_heal(unit, unit.max_hp * Data.BLOOM_HEAL * unit.blooms / 100.0)
	if "longcot" in unit.begun:
		unit.hp -= unit.max_hp * Data.BONES_DECAY / 100.0 * dt
		if unit.hp <= 0.0:
			event.emit("crumble", {"unit": unit})
			_kill(unit)
			return
	if "khovinh" in unit.begun:
		_step_season(unit, dt)
		return
	if "phanno" in unit.begun:
		_step_wrath(unit, dt)
		return
	if "hoadiem" in unit.begun:
		_step_omen(unit, foes, dt)
		return
	if "longphi" in unit.begun and state.on_road():
		unit.burning += dt
		_scorch_air(foes, lair_heat(unit), dt)
	if "lolo" in unit.begun:
		_step_core(unit, foes, dt)
	if "toibinh" in unit.begun:
		unit.buffs.war = [Data.FORGE_POWER * unit.heat, 0.2]
	if "phanthe" in unit.begun:
		var snake := _helpers(unit, "huyenxa")
		if unit.cover > 0.0 and not snake:
			# The snake is gone: the turtle calls the sea once more.
			_rage(unit)
		unit.cover = Data.SHELL_COVER if snake else 0.0
	if "songtru" in unit.begun:
		var healer := _helpers(unit, "trusinh")
		var warrior := _helpers(unit, "truchien")
		unit.cover = Data.TOTEM_COVER if healer or warrior else 0.0
		if warrior:
			unit.buffs.war = [Data.TOTEM_POWER, 0.2]
		unit.pulse -= dt
		if unit.pulse <= 0.0:
			unit.pulse += 1.0
			if healer:
				_heal(unit, unit.max_hp * Data.TOTEM_HEAL / 100.0)
	if unit.charge >= Data.THUNDER_HITS and unit.stun <= 0.0:
		_discharge(unit, foes)
	if not unit.held.is_empty():
		unit.held_left -= dt
		if unit.effort >= unit.max_hp * Data.CLAMP_FREE / 100.0:
			_unclamp(unit)
			unit.add_buff("bare", 1.0, Data.CLAMP_BARE)
		elif unit.held_left <= 0.0:
			_unclamp(unit)
		for foe in unit.held:
			foe.stun = maxf(foe.stun, 0.12)
	unit.again -= dt
	if unit.victim != null:
		_step_victim(unit, dt)
		return
	var prey := foes.filter(func(foe: Unit) -> bool: return foe.is_hero())
	if unit.again > 0.0 or unit.stun > 0.0 or prey.is_empty():
		return
	if "oanniem" in unit.begun:
		unit.again = Data.GRUDGE_EVERY
		unit.victim = _weakest(prey)
		unit.victim_left = Data.GRUDGE_TIME
		event.emit("mark", {"unit": unit.victim})
	elif "liepan" in unit.begun:
		unit.again = Data.HUNT_EVERY
		unit.victim = _weakest(prey)
		unit.victim_left = Data.HUNT_TIME
		event.emit("mark", {"unit": unit.victim})
	elif "tatden" in unit.begun:
		unit.again = Data.LURE_EVERY
		unit.effort = 0.0
		# Whoever stands last has the longest way to walk.
		unit.victim = _rearmost(prey)
		unit.victim_left = Data.LURE_TIME
		_settle(unit.victim)
		unit.victim.stance = "lured"
		event.emit("charm", {"unit": unit.victim})
	elif "docbao" in unit.begun:
		unit.again = Data.VENOM_BURST_EVERY
		unit.lunge = 1.0
		_burst_venom(unit, foes)
	elif "nuot" in unit.begun and prey.size() > 1:
		unit.again = Data.SWALLOW_EVERY
		unit.lunge = 1.0
		unit.effort = 0.0
		unit.victim = _weakest(prey)
		unit.victim_left = Data.SWALLOW_TIME
		_settle(unit.victim)
		unit.victim.stance = "eaten"
		event.emit("swallow", {"unit": unit, "target": unit.victim})


## Venom Burst: every layer of poison on the team explodes; those without any get one for the next time.
func _burst_venom(unit: Unit, foes: Array[Unit]) -> void:
	for foe in foes:
		var layers := foe.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "poison").size()
		if layers > 0:
			foe.dots = foe.dots.filter(func(dot: Dictionary) -> bool: return dot.id != "poison")
			event.emit("venomburst", {"unit": foe, "layers": layers})
			_hit(unit, foe, unit.atk * Data.VENOM_BURST_HIT * layers / 100.0 * _spread(), false, "blast")
		elif foe.is_hero():
			_add_dot(unit, foe, "poison", float(unit.info.get("venom", 8.0)), Data.VENOM_TIME, Data.VENOM_STACKS)


## The hero under a grudge, or inside the worm.
func _step_victim(unit: Unit, dt: float) -> void:
	var prey := unit.victim
	unit.victim_left -= dt
	if prey.stance == "eaten":
		prey.hp = maxf(1.0, prey.hp - prey.max_hp * Data.SWALLOW_DRAIN / 100.0 * dt)
		if unit.victim_left <= 0.0 or unit.effort >= unit.max_hp * Data.SWALLOW_FREE / 100.0 or not prey in heroes:
			_spit(unit)
		return
	if prey.dead or not prey in heroes:
		unit.victim = null
		return
	if prey.stance == "lured":
		if unit.effort >= unit.max_hp * Data.LURE_BREAK / 100.0:
			_spit(unit)
			unit.stun = maxf(unit.stun, Data.LURE_DAZE)
			event.emit("lamp", {"unit": unit})
		elif unit.x - prey.x < 40.0:
			_spit(unit)
			unit.lunge = 1.0
			event.emit("chomp", {"unit": unit, "target": prey})
			_hit(unit, prey, unit.atk * Data.LURE_BITE / 100.0 * _spread(), false)
			prey.x = maxf(prey.x - 50.0, 16.0)
		elif unit.victim_left <= 0.0:
			_spit(unit)
		return
	if unit.victim_left > 0.0:
		return
	unit.victim = null
	if "liepan" in unit.begun:
		_loose(unit, prey)
		return
	var landed := prey.hp < prey.max_hp * Data.GRUDGE_BELOW / 100.0
	event.emit("curse", {"unit": prey, "landed": landed})
	if landed:
		_heal(unit, unit.max_hp * Data.GRUDGE_HEAL / 100.0)
		_hit(unit, prey, prey.max_hp * Data.GRUDGE_HIT / 100.0, false, "curse")


## Lets go of whoever the boss was holding: out of the worm's belly, or free of the grudge.
func _spit(unit: Unit) -> void:
	var prey := unit.victim
	unit.victim = null
	if prey == null or not prey.stance in ["eaten", "lured"]:
		return
	var inside := prey.stance == "eaten"
	prey.stance = ""
	if not inside:
		return
	prey.x = clampf(unit.x - 46.0, 16.0, WIDTH - 24.0)
	prey.stun = 0.4
	event.emit("spit", {"unit": unit, "target": prey})


## Hunter's Mark: one great arrow. Whoever stands in front steps in while healthy enough.
func _loose(unit: Unit, prey: Unit) -> void:
	var front: Unit = null
	for ally in _alive(heroes):
		if not ally.is_absent() and (front == null or ally.x > front.x):
			front = ally
	var blocked := front != null and front != prey and front.hp > front.max_hp * Data.HUNT_BLOCK_ABOVE / 100.0
	var target := front if blocked else prey
	unit.lunge = 1.0
	event.emit("hunt", {"unit": target, "blocked": blocked})
	_shoot(unit, target, Data.HUNT_HIT / 100.0 * (Data.HUNT_BLOCK / 100.0 if blocked else 1.0), "arrow", 0.22, 0.0).big = true


## Dragon Flight: across the field and back, burning everyone it passes over.
func _step_flight(unit: Unit, prey: Array[Unit], dt: float) -> void:
	var pass_before := floori(unit.lasted / Data.FLIGHT_TIME)
	unit.lasted += dt
	var turn := floori(unit.lasted / Data.FLIGHT_TIME)
	if turn != pass_before:
		for zone in zones:
			if zone.source == unit:
				zone.way = 0.0
	if turn >= Data.FLIGHT_PASSES:
		unit.x = WIDTH - 30.0
		unit.facing = -1.0
		unit.fly = unit.perch
		unit.set_stance("home")
		return
	var way := -1.0 if turn % 2 == 0 else 1.0
	if turn != pass_before or unit.lasted <= dt:
		unit.swept.clear()
		event.emit("pass", {"unit": unit, "dir": way})
		var strip := _scald(unit, 200.0, 170.0, Data.FLIGHT_BURN_TIME, Data.FLIGHT_BURN)
		strip.blaze = true
		if strip.age <= 0.0:
			# Fresh ground catches fire only where the dragon has flown over it.
			strip.way = way
			strip.edge = WIDTH + 90.0 if way < 0.0 else -90.0
	var part := unit.lasted / Data.FLIGHT_TIME - turn
	unit.facing = way
	unit.fly = 46.0
	unit.x = lerpf(WIDTH + 90.0, -90.0, part) if way < 0.0 else lerpf(-90.0, WIDTH + 90.0, part)
	for zone in zones:
		if zone.source == unit and zone.way != 0.0:
			zone.edge = unit.x
	for foe in prey:
		if foe in unit.swept or (foe.x - unit.x) * way > 0.0:
			continue
		unit.swept.append(foe)
		_hit(unit, foe, unit.atk * Data.FLIGHT_HIT / 100.0 * _spread(), false, "breath")


## Seconds into its round when the dragon soul has breathed out, when it dives, and when the round is over.
const SOUL_BLOWN := Data.SOUL_DRAW + Data.BREATH_REACH + Data.SOUL_PUFFS * Data.SOUL_TICK
const SOUL_DIVES := SOUL_BLOWN + Data.SOUL_REST
const SOUL_ROUND := SOUL_DIVES + Data.SOUL_DIVE + Data.SOUL_REST


## Dragon Soul: blue fire over the whole team, then a dive through it, hotter and hotter.
func _step_soul(unit: Unit, foes: Array[Unit], dt: float) -> void:
	unit.lasted += dt
	unit.pulse += dt
	var power := unit.atk / 100.0 * (1.0 + Data.SOUL_RISE / 100.0 * floorf(unit.lasted / Data.SOUL_EVERY))
	var blow := unit.pulse - Data.SOUL_DRAW
	if blow >= 0.0 and not unit.blown:
		unit.blown = true
		event.emit("soulfire", {"unit": unit})
	while unit.puffs < Data.SOUL_PUFFS and blow >= Data.BREATH_REACH + (unit.puffs + 0.5) * Data.SOUL_TICK:
		unit.puffs += 1
		for foe in _alive(foes):
			_hit(unit, foe, power * Data.SOUL_HIT * _spread(), false, "breath")
			_ignite(unit, foe, float(unit.info.scorch), Data.SCORCH_TIME)
	var dive := soul_dive(unit)
	if dive >= 0.0:
		if not unit.dived:
			unit.dived = true
			event.emit("souldive", {"unit": unit})
		for foe in _alive(foes):
			if foe in unit.swept or (dive < 0.5 and foe.x < soul_x(unit, dive)):
				continue
			unit.swept.append(foe)
			event.emit("soulhit", {"unit": foe})
			_hit(unit, foe, power * Data.SOUL_DIVE_HIT * _spread(), false, "breath")
			_ignite(unit, foe, float(unit.info.scorch), Data.SCORCH_TIME)
	if unit.pulse >= SOUL_ROUND:
		_soul_again(unit, unit.pulse - SOUL_ROUND)


func _soul_again(unit: Unit, late: float) -> void:
	unit.pulse = late
	unit.puffs = 0
	unit.blown = false
	unit.dived = false
	unit.swept.clear()


## How far (0 to 1) the dragon soul is on its dive, -1 while it is not diving.
static func soul_dive(unit: Unit) -> float:
	if not "longhon" in unit.begun or unit.pulse < SOUL_DIVES or unit.pulse >= SOUL_DIVES + Data.SOUL_DIVE:
		return -1.0
	return (unit.pulse - SOUL_DIVES) / Data.SOUL_DIVE


## Where the diving soul is: out past the left edge in the first half, home again in the second. To everyone else it
## still stands where it was, so nobody runs after it.
static func soul_x(unit: Unit, dive: float) -> float:
	return lerpf(unit.x, -150.0, smoothstep(0.0, 1.0, 1.0 - absf(dive * 2.0 - 1.0)))


## Splitting Body: when time is up the small slimes still alive crawl back in with the health they have left.
func _step_split(unit: Unit, dt: float) -> void:
	var parts := enemies.filter(func(foe: Unit) -> bool: return foe.master == unit and foe.kind == "nhaycon" and not foe.dead)
	unit.clock -= dt
	if not parts.is_empty() and unit.clock > 0.0:
		return
	unit.stance = ""
	for part: Unit in parts:
		part.dead = true
		unit.hp = minf(unit.max_hp, unit.hp + part.hp)
		unit.size += float(unit.info.scale) * 0.2 / Data.SPLIT_COUNT
		event.emit("merge", {"unit": unit, "from": part.x, "amount": part.hp})


## A boss in the middle of one of its acts. True while it does nothing else.
func _step_stance(unit: Unit, foes: Array[Unit], dt: float) -> bool:
	var prey := _alive(foes)
	if unit.stance == "split" or prey.is_empty():
		return false
	var before := unit.x
	unit.clock -= dt
	match unit.stance:
		"cocoon":
			var broken := unit.shield <= 0.0
			if not broken and unit.clock > 0.0:
				return true
			unit.shield = 0.0
			unit.stance = ""
			event.emit("shell", {"unit": unit, "broken": broken})
			if broken:
				unit.stun = Data.COCOON_DAZE
			else:
				_heal(unit, unit.max_hp * Data.COCOON_HEAL / 100.0)
		"gone":
			var thralls := enemies.any(func(foe: Unit) -> bool: return foe.master == unit and foe.kind == "matranh" and not foe.dead)
			if thralls and unit.clock > 0.0:
				return true
			var target := _weakest(prey.filter(func(foe: Unit) -> bool: return foe.is_hero()))
			unit.set_stance("home")
			if target != null:
				unit.x = minf(target.x + 40.0, WIDTH - 24.0)
				unit.facing = -1.0
				unit.lunge = 1.0
				event.emit("pounce", {"unit": unit, "target": target, "from": before})
				target.stun = maxf(target.stun, Data.POUNCE_STUN)
				_hit(unit, target, unit.atk * Data.POUNCE_HIT / 100.0 * _spread(), false)
				unit.clock = 0.7
		"kneel":
			var left: Array[Unit] = enemies.filter(func(foe: Unit) -> bool: return foe.master == unit and foe.kind == unit.pledge and not foe.dead)
			if left.is_empty():
				unit.stance = ""
				_kill(unit)
			elif unit.clock <= 0.0:
				_get_up(unit, left, prey)
		"ink":
			if unit.clock <= 0.0 or not _helpers(unit, "xuctu"):
				unit.stance = ""
				event.emit("surface", {"unit": unit})
		"forge":
			unit.lasted += dt
			if unit.lasted >= Data.FORGE_EVERY:
				unit.lasted -= Data.FORGE_EVERY
				unit.heat += 1
				unit.lunge = 1.0
				event.emit("heat", {"unit": unit, "count": unit.heat})
			if unit.effort >= unit.max_hp * Data.FORGE_STOP / 100.0:
				unit.stance = ""
				event.emit("quench", {"unit": unit})
			elif unit.clock <= 0.0:
				unit.stance = ""
		"flight":
			_step_flight(unit, prey, dt)
		"root":
			var front := _nearest(unit, prey)
			front.stun = maxf(front.stun, 0.12)
			unit.pulse -= dt
			if unit.pulse <= 0.0:
				unit.pulse += 1.0
				_heal(unit, unit.max_hp * Data.ROOT_HEAL / 100.0)
			if unit.effort >= unit.max_hp * Data.ROOT_BREAK / 100.0:
				unit.stance = ""
				unit.stun = Data.ROOT_DAZE
				if unit.gain >= Data.GROW_KING:
					_thrive(unit, -Data.GROW_KING)
				event.emit("uproot", {"unit": unit})
			elif unit.clock <= 0.0:
				unit.stance = ""
		"soar":
			unit.fly = move_toward(unit.fly, unit.perch + 24.0, 90.0 * dt)
			if unit.effort >= unit.max_hp * Data.SOAR_DROP / 100.0:
				unit.stance = ""
				unit.stun = Data.SOAR_DAZE
				event.emit("drop", {"unit": unit})
			elif unit.clock <= 0.0:
				_plunge(unit, prey, Data.SOAR_HIT, Data.SOAR_STUN)
		"dive":
			var tail := _rearmost(prey)
			unit.x = move_toward(unit.x, tail.x + 30.0, 420.0 * dt)
			if unit.clock <= 0.0:
				_plunge(unit, prey, Data.DIVE_HIT, Data.DIVE_STUN)
				event.emit("emerge", {"unit": unit})
		"back":
			unit.x = move_toward(unit.x, WIDTH - 80.0, RUSH_BACK * dt)
			unit.moving = true
			if unit.x == before:
				unit.set_stance("paw", Data.RUSH_PAW)
		"paw":
			if unit.clock <= 0.0:
				unit.set_stance("rush")
		"rush":
			unit.facing = -1.0
			unit.moving = true
			unit.x = maxf(unit.x - RUSH_SPEED * dt, RUSH_END)
			for foe in prey:
				if foe in unit.swept or foe.x < unit.x - 24.0:
					continue
				unit.swept.append(foe)
				foe.x = maxf(foe.x - Data.RUSH_PUSH, 16.0)
				foe.stun = maxf(foe.stun, Data.RUSH_STUN)
				event.emit("ram", {"unit": unit, "target": foe})
				_hit(unit, foe, unit.atk * Data.RUSH_HIT / 100.0 * _spread(), false)
			if unit.x <= RUSH_END or prey.all(func(foe: Unit) -> bool: return foe in unit.swept):
				unit.add_buff("vuln", Data.RUSH_WEAK, Data.RUSH_PANT)
				unit.set_stance("pant", Data.RUSH_PANT)
				event.emit("pant", {"unit": unit})
		"pant":
			if unit.clock <= 0.0:
				unit.set_stance("home")
		"home":
			# Back out in front of the team, where it fights as usual.
			if unit.clock > 0.0:
				return true
			var lead := 0.0
			for foe in prey:
				lead = maxf(lead, foe.x)
			unit.facing = -1.0 if unit.is_giant() else 1.0
			unit.x = move_toward(unit.x, minf(lead + unit.reach * 0.92, WIDTH - 24.0), RUSH_HOME * dt)
			unit.moving = true
			if unit.x == before:
				unit.stance = ""
				unit.facing = -1.0
	return true


func _rearmost(prey: Array[Unit]) -> Unit:
	var last: Unit = null
	for foe in prey:
		if not foe.is_absent() and (last == null or (foe.is_hero() and not last.is_hero()) or (foe.is_hero() == last.is_hero() and foe.x < last.x)):
			last = foe
	return last if last != null else prey[0]


## Comes down (or up) on whoever stands last, then goes back in front of the team.
func _plunge(unit: Unit, prey: Array[Unit], power: float, stun: float) -> void:
	var target := _rearmost(prey)
	var from := unit.x
	unit.set_stance("home")
	unit.clock = 0.6
	unit.fly = unit.perch
	unit.x = minf(target.x + 36.0, WIDTH - 24.0)
	unit.facing = -1.0
	unit.lunge = 1.0
	event.emit("swoop", {"unit": unit, "target": target, "from": from})
	target.stun = maxf(target.stun, stun)
	_hit(unit, target, unit.atk * power / 100.0 * _spread(), false)


## The great boss's own move, used once at half health.
func _rage(unit: Unit) -> void:
	unit.lunge = 1.0
	var id: String = unit.info.rage
	event.emit("skill", {"unit": unit, "name": Data.BOSS_SKILLS[id].name, "id": id})
	match id:
		"saobao":
			# The sandstorm covers the field, drains the whole team's health and blinds ranged fighters.
			storm = Data.STORM_TIME
			_storm_tick = 1.0
			_storm_source = unit
			_summon(unit, "bohung", 2)
		"haikhieu":
			# The tsunami sweeps the whole team, then the rising water weakens all healing.
			flood = Data.FLOOD_TIME
			for ally in _alive(friends()):
				ally.stun = maxf(ally.stun, Data.WAVE_STUN)
				ally.x = maxf(ally.x - Data.WAVE_PUSH, 16.0)
				_hit(unit, ally, unit.atk * Data.WAVE_HIT / 100.0 * _spread(), false)
			_summon(unit, "nhangu", 3)
		"ketqua":
			# Spirit fruits grow right in front of the team. Any not killed in time ripens and empowers the tree.
			_fruit(unit, Data.FRUIT_COUNT)
		"longviem":
			# Takes a long breath, exposing its reverse scale; the fire breathing is in _breathe.
			unit.breath = Data.INHALE_TIME + Data.BREATH_REACH + Data.BREATH_COUNT * Data.BREATH_TICK
			unit.puffs = 0
			unit.blown = false
			unit.add_buff("vuln", Data.INHALE_WEAK, Data.INHALE_TIME)
			event.emit("inhale", {"unit": unit})
	unit.skill_left = maxf(unit.skill_left, 2.0)


## Initial cooldown of an enemy's timed function.
static func _first_aid(info: Dictionary) -> float:
	if info.has("hook"):
		return float(info.hook) * 0.5
	if info.has("bubble"):
		return Data.BUBBLE_EVERY * 0.5
	if info.has("grow"):
		return Data.GROW_EVERY
	if info.has("taunt"):
		return float(info.taunt) * 0.25
	if info.has("seed"):
		return Data.SEED_EVERY * 0.4
	if info.has("ripen"):
		return float(info.ripen)
	if info.has("drum"):
		return Data.DRUM_EVERY * 0.35
	if info.has("hatch"):
		return float(info.hatch)
	return Data.MEND_EVERY * 0.5


## A fire bull's ram: knocks back and stuns the hero hit, once on entering battle.
func _ram(unit: Unit, target: Unit) -> void:
	unit.charging = false
	unit.cooldown = unit.interval
	unit.lunge = 1.0
	unit.strike = absf(target.x - unit.x)
	target.x = maxf(target.x - Data.CHARGE_PUSH, 16.0)
	target.stun = maxf(target.stun, Data.CHARGE_STUN)
	event.emit("ram", {"unit": unit, "target": target})
	_hit(unit, target, unit.atk * float(unit.info.charge) / 100.0 * _spread(), _roll_crit(unit))


## Fire Drummer Imp beats its drum: the others attack faster for a while. Alone, it does not drum.
func _beat_drum(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or unit.x >= WIDTH - 12.0:
		return
	var mates := _on_screen(enemies).filter(func(foe: Unit) -> bool: return foe != unit and not foe.info.has("hatch"))
	if mates.is_empty():
		return
	unit.aid = Data.DRUM_EVERY
	for mate: Unit in mates:
		mate.add_buff("haste", float(unit.info.drum), Data.DRUM_TIME)
	event.emit("drum", {"unit": unit})


## A dead Three-Legged Fire Crow leaves a smoldering pile of ash.
func _ashes(bird: Unit) -> void:
	var info: Dictionary = Data.ENEMIES.trotan
	var pile := Unit.new()
	pile.kind = "trotan"
	pile.info = info
	pile.tint = bird.tint
	pile.size = float(info.scale)
	pile.max_hp = bird.max_hp * float(info.hp) / float(bird.info.hp)
	pile.hp = pile.max_hp
	pile.atk = 0.0
	pile.interval = info.interval
	pile.reach = 0.0
	pile.speed = 0.0
	pile.facing = -1.0
	pile.aid = _first_aid(info)
	pile.x = clampf(bird.x, 24.0, WIDTH - 24.0)
	pile.spoils = 0.0
	pile.embers = {"kind": bird.kind, "rank": bird.rank, "max_hp": bird.max_hp, "atk": bird.atk, "size": bird.size, "reach": bird.reach, "speed": bird.speed}
	enemies.append(pile)
	event.emit("ashes", {"unit": pile})


## If the ash pile is not put out in time, the crow takes wing again.
func _smolder(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0:
		return
	unit.dead = true
	var old := unit.embers
	var info: Dictionary = Data.ENEMIES[old.kind]
	var bird := Unit.new()
	bird.kind = old.kind
	bird.info = info
	bird.rank = old.rank
	bird.tint = unit.tint
	bird.size = old.size
	bird.max_hp = old.max_hp
	bird.hp = bird.max_hp * float(info.ashes) / 100.0
	bird.atk = old.atk
	bird.interval = info.interval
	bird.reach = old.reach
	bird.speed = old.speed
	bird.fly = info.fly
	bird.backline = info.backline
	bird.facing = -1.0
	bird.cooldown = 0.6
	bird.regrown = true
	bird.spoils = 0.0
	bird.x = unit.x
	enemies.append(bird)
	event.emit("rekindle", {"unit": bird})


## World-Ending Dragonfire: inhale (takes extra damage), then breathe fire on the whole team tick by tick, and
## finally the ground keeps burning.
func _breathe(unit: Unit, foes: Array[Unit], dt: float) -> void:
	unit.breath -= dt
	var blow := Data.BREATH_REACH + Data.BREATH_COUNT * Data.BREATH_TICK - maxf(unit.breath, 0.0)
	if blow >= 0.0 and not unit.blown:
		unit.blown = true
		if unit.staged and unit.effort >= unit.max_hp * Data.SCALE_BREAK / 100.0:
			unit.choked = true
			event.emit("choke", {"unit": unit})
		event.emit("breath", {"unit": unit})
	while unit.puffs < Data.BREATH_COUNT and blow >= Data.BREATH_REACH + (unit.puffs + 0.5) * Data.BREATH_TICK:
		unit.puffs += 1
		for ally in _alive(foes):
			_hit(unit, ally, unit.atk * Data.BREATH_HIT / 100.0 * (Data.SCALE_LEFT / 100.0 if unit.choked else 1.0) * _spread(), false, "breath")
			_ignite(unit, ally, float(unit.info.scorch), Data.SCORCH_TIME)
	if unit.breath > 0.0:
		return
	unit.breath = 0.0
	unit.cooldown = maxf(unit.cooldown, 0.8)
	_scald(unit, 200.0, 200.0, Data.EMBER_TIME, Data.EMBER_BURN).blaze = true
	_summon(unit, "hoalinh", 2)


## Attack rises by percent % of the starting value (additive, not compounding), and the body grows with it.
func _thrive(unit: Unit, percent: float) -> void:
	unit.atk *= (100.0 + unit.gain + percent) / (100.0 + unit.gain)
	unit.size *= (100.0 + (unit.gain + percent) * Data.GROW_SIZE) / (100.0 + unit.gain * Data.GROW_SIZE)
	unit.gain += percent
	event.emit("grow", {"unit": unit})


## The Sproutling grows over time: every few seconds its attack rises, up to a set number of times.
func _sprout(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or unit.x >= WIDTH - 12.0 or unit.gain >= float(unit.info.grow) * Data.GROW_MAX - 0.01:
		return
	unit.aid = Data.GROW_EVERY
	_thrive(unit, float(unit.info.grow))


## Straw Effigy taunt: once it has closed in, every few seconds it forces the whole team and the spirit pets to
## attack it for a while.
func _provoke(unit: Unit, foes: Array[Unit], distance: float, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or distance > unit.reach + 40.0:
		return
	unit.aid = float(unit.info.taunt)
	for foe in _alive(foes):
		foe.taunter = unit
		foe.taunted = Data.TAUNT_TIME
	event.emit("taunt", {"unit": unit})


## Wood Shaman sows a rebirth seed on the enemy nearest the team that has no seed and has never been reborn
## (not on bosses, spirit fruits or young Sporefolk).
func _bless(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or unit.x >= WIDTH - 12.0:
		return
	var front: Unit = null
	for foe in _on_screen(enemies):
		if foe != unit and foe.seed <= 0.0 and not foe.regrown and not foe.is_boss() and not foe.bud and not foe.info.has("ripen") and not foe.info.has("hatch") and (front == null or foe.x < front.x):
			front = foe
	if front == null:
		return
	unit.aid = Data.SEED_EVERY
	front.seed = float(unit.info.seed)
	event.emit("seed", {"unit": unit, "target": front})


## A spirit fruit hangs in front of the team: if not killed in time it ripens and the mother tree grows stronger.
func _ripen(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0:
		return
	unit.dead = true
	if unit.master != null and not unit.master.dead:
		_thrive(unit.master, float(unit.info.fruit))
	event.emit("ripen", {"unit": unit, "tree": unit.master})


## World Tree bears fruit: the fruits grow right in front of the team's front hero, so everyone can reach them.
func _fruit(tree: Unit, count: int) -> void:
	var info: Dictionary = Data.ENEMIES.linhqua
	var lead := 0.0
	for ally in _alive(heroes):
		lead = maxf(lead, ally.x)
	for i in count:
		var pod := Unit.new()
		pod.kind = "linhqua"
		pod.info = info
		pod.master = tree
		pod.tint = tree.tint
		pod.size = info.scale
		pod.max_hp = state.foe_hp() * float(info.hp)
		pod.hp = pod.max_hp
		pod.atk = 0.0
		pod.interval = info.interval
		pod.reach = 0.0
		pod.speed = 0.0
		pod.fly = float(info.fly) + 12.0 * (i % 2)
		pod.facing = -1.0
		pod.aid = _first_aid(info)
		pod.x = minf(lead + 24.0 + 22.0 * i, WIDTH - 40.0)
		enemies.append(pod)
		event.emit("fruit", {"unit": pod})


## Young Sporefolk crawl out of the body of a Sporefolk (or mushroom boss) that just died.
func _bud(parent: Unit, order: int) -> void:
	var info: Dictionary = Data.ENEMIES.conam
	var bud := Unit.new()
	bud.kind = "conam"
	bud.info = info
	bud.bud = true
	bud.tint = parent.tint
	bud.size = float(info.scale) * Data.BUD_SCALE
	bud.max_hp = state.foe_hp() * float(info.hp) * Data.BUD_HP
	bud.hp = bud.max_hp
	bud.atk = state.foe_atk() * float(info.atk) * Data.BUD_ATK
	bud.interval = info.interval
	bud.reach = float(info.range) + 6.0 * order
	bud.speed = float(info.speed) * Data.ENEMY_PACE
	bud.facing = -1.0
	bud.cooldown = 0.5
	bud.x = parent.x - 8.0 + 16.0 * order
	enemies.append(bud)


## A charmed hero stands still and hits the nearest teammate in range with weakened basic attacks.
func _bewitched(unit: Unit, _dt: float) -> void:
	var mate: Unit = null
	for ally in _alive(friends()):
		if ally != unit and absf(ally.x - unit.x) <= unit.reach and (mate == null or absf(ally.x - unit.x) < absf(mate.x - unit.x)):
			mate = ally
	if mate == null or unit.cooldown > 0.0:
		return
	unit.cooldown = unit.interval
	unit.lunge = 1.0
	unit.strike = absf(mate.x - unit.x)
	if unit.strike > 6.0:
		unit.facing = signf(mate.x - unit.x)
	_hit(unit, mate, unit.atk * Data.CHARM_HIT / 100.0 * _spread(), false, "charm")


## While the water is high or while burning, all of the team's healing is only partly effective.
func _heal_rate(unit: Unit) -> float:
	if not unit.is_ally():
		return 1.0
	var rate := 1.0 - Data.FLOOD_CHOKE / 100.0 if flood > 0.0 else 1.0
	if law == "gloom":
		rate *= 1.0 - Tower.GLOOM_CHOKE / 100.0
	return rate * (1.0 - Data.SCORCH_CHOKE / 100.0) if unit.dotted("burn") else rate


## Soulhook Angler: once it has closed in on the team, every few seconds it yanks the rearmost hero in front of it.
## The yanked hero is stunned for a while, then walks back to the line.
func _hook(unit: Unit, foes: Array[Unit], distance: float, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or distance > unit.reach + 20.0:
		return
	var prey: Unit = null
	for foe in _alive(foes):
		if foe.is_hero() and foe.hidden <= 0.0 and (prey == null or foe.x < prey.x):
			prey = foe
	if prey == null or unit.x - prey.x < Data.HOOK_MIN:
		return
	unit.aid = float(unit.info.hook)
	if prey.relic == "bachhoa" and _raise_parasol(prey):
		return
	var from := prey.x
	prey.x = unit.x - Data.HOOK_GAP
	prey.stun = maxf(prey.stun, Data.HOOK_STUN)
	prey.returning = true
	prey.chasing = false
	event.emit("hook", {"unit": unit, "target": prey, "from": from})
	_hit(unit, prey, unit.atk * Data.HOOK_HIT / 100.0 * _spread(), false)


## The seahorse blows a bubble to protect the enemy nearest the team that has none.
func _bubble(unit: Unit, dt: float) -> void:
	unit.aid -= dt
	if unit.aid > 0.0 or unit.x >= WIDTH - 12.0:
		return
	var front: Unit = null
	for foe in _on_screen(enemies):
		if foe.shield <= 0.0 and (front == null or foe.x < front.x):
			front = foe
	if front == null:
		return
	unit.aid = Data.BUBBLE_EVERY
	front.shield = minf(front.max_hp * float(unit.info.bubble) / 100.0, unit.max_hp * Data.BUBBLE_CAP)
	front.shield_left = Data.BUBBLE_TIME
	event.emit("bubble", {"unit": unit, "target": front})


## Swell Burst: the boss swells behind a layer of shield. Break the shield in time and it deflates and is stunned;
## otherwise it explodes.
func _swell(unit: Unit, foes: Array[Unit], dt: float) -> void:
	if unit.shield <= 0.0:
		unit.fuse = 0.0
		unit.stun = Data.CHAIN_DAZE if "lienhoan" in unit.begun else Data.SWELL_DAZE
		event.emit("deflate", {"unit": unit})
		return
	unit.fuse -= dt
	if unit.fuse > 0.0:
		return
	unit.fuse = 0.0
	unit.shield = 0.0
	unit.lunge = 1.0
	event.emit("blast", {"unit": unit, "big": true})
	for foe in _alive(foes):
		_hit(unit, foe, unit.atk * Data.SWELL_BLAST / 100.0 * pow(1.0 + Data.CHAIN_GROWTH / 100.0, unit.chain) * _spread(), false)
	if "lienhoan" in unit.begun and unit.chain < Data.CHAIN_MAX - 1:
		unit.chain += 1
		_swell_up(unit)


## What an enemy leaves behind when it dies: a pufferfish explodes, the rest of a fish school goes into a frenzy,
## Sporefolk split off young, an Ember Sprite leaves a fire pool, a fire crow leaves a pile of ash.
func _last_breath(unit: Unit) -> void:
	if unit.info.has("split") and not unit.bud and not unit.staged:
		event.emit("split", {"unit": unit})
		for i in int(unit.info.split):
			_bud(unit, i)
	if unit.info.has("puddle"):
		_scald(unit, unit.x - 10.0, Data.PUDDLE_RADIUS, Data.PUDDLE_TIME, float(unit.info.puddle))
	if unit.info.has("ashes") and not unit.regrown:
		_ashes(unit)
	if unit.info.has("blast"):
		event.emit("blast", {"unit": unit, "big": false})
		for ally in _alive(friends()):
			if absf(ally.x - unit.x) <= Data.BLAST_RADIUS:
				_hit(unit, ally, unit.atk * float(unit.info.blast) / 100.0 * _spread(), false, "blast")
	if unit.info.has("avenge"):
		for mate in _alive(enemies):
			if mate != unit and mate.info.has("avenge"):
				mate.add_buff("haste", float(unit.info.avenge), Data.AVENGE_TIME)
				event.emit("frenzy", {"unit": mate})


func _step_storm(dt: float) -> void:
	if storm <= 0.0:
		return
	storm -= dt
	_storm_tick -= dt
	if _storm_tick > 0.0:
		return
	_storm_tick += 1.0
	for ally in _alive(friends()):
		# Divide by taken so everyone loses exactly that fraction of max health.
		_hit(_storm_source, ally, ally.max_hp * Data.STORM_DRAIN / 100.0 / ally.taken, false, "storm")


func _alive(units: Array[Unit]) -> Array[Unit]:
	return units.filter(func(u: Unit) -> bool: return not u.dead)


func _on_screen(units: Array[Unit]) -> Array[Unit]:
	return units.filter(func(u: Unit) -> bool: return not u.dead and not u.buried and not u.is_absent() and u.x < WIDTH - 12.0)


func _spread() -> float:
	return state.rng.randf_range(0.9, 1.1)


func _shoot(unit: Unit, target: Unit, power: float, style: String, duration: float, splash: float) -> Shot:
	var shot := Shot.new()
	shot.source = unit
	shot.target = target
	shot.damage = unit.atk * power * _spread() * (1.5 if unit.body > 0.0 and not unit.is_ally() else 1.0)
	if unit.diving:
		shot.damage *= 1.0 + unit.item("ungvuong") / 100.0
		shot.swoop = true
	shot.crit = _roll_crit(unit)
	shot.style = style
	shot.duration = duration
	shot.splash = splash
	shot.from_x = unit.x + 14.0 * unit.facing
	shot.from_y = 24.0 + unit.fly
	if unit.info.has("muzzle"):
		shot.from_x = unit.x - float(unit.info.muzzle[0]) * unit.facing
		shot.from_y = float(unit.info.muzzle[1]) + unit.fly
	shot.x = shot.from_x
	shot.y = shot.from_y
	shots.append(shot)
	event.emit("shoot", {"unit": unit, "style": style})
	return shot


## A flying sword falls from the sky, each one a beat after the previous.
func _rain(unit: Unit, target: Unit, order: int, power: float, count: int) -> void:
	var shot := _shoot(unit, target, power, "sword", 0.3, 0.0)
	shot.from_x = target.x - 70.0 + state.rng.randf_range(-24.0, 24.0)
	shot.from_y = 126.0
	shot.x = shot.from_x
	shot.y = shot.from_y
	# More swords fall more densely, so the whole rain still lasts the same time.
	shot.t = -order * 0.3 * 6.0 / count


func _step_shots(dt: float) -> void:
	for shot in shots:
		shot.t += dt / shot.duration
		var k := clampf(shot.t, 0.0, 1.0)
		var arc := 26.0 if shot.style in ["spell", "venom", "hex", "spirit", "ember", "magma"] else 0.0
		shot.x = lerpf(shot.from_x, shot.target.x, k)
		shot.y = lerpf(shot.from_y, 20.0 + shot.target.fly, k) + sin(k * PI) * arc
		if k < 1.0:
			continue
		if not shot.target.dead:
			_hit(shot.source, shot.target, shot.damage, shot.crit)
			if shot.swoop:
				_gust(shot.source, shot.target, shot.damage)
			if shot.basic:
				_on_basic(shot.source, shot.target, shot.damage)
			if shot.venom > 0.0 and not shot.target.dead:
				_add_dot(shot.source, shot.target, "poison", shot.venom, Data.VENOM_TIME, Data.VENOM_STACKS)
			_daze(shot.target, shot.numb, shot.ink)
			_sap(shot.target, shot.sap)
			_ignite(shot.source, shot.target, shot.scorch, shot.scorch_time)
			if shot.stun > 0.0 and not shot.target.dead:
				shot.target.stun = maxf(shot.target.stun, shot.stun)
			if shot.big and shot.style == "fist":
				event.emit("impact", {"unit": shot.target, "from": shot.source, "big": true})
			if shot.style in ["smash", "geyser"]:
				event.emit("smash", {"unit": shot.target, "big": false})
		if shot.splash > 0.0:
			var near: Array[Unit] = _around(shot.target, shot.splash)
			if not shot.source.is_ally():
				# Enemy lava splashes onto those standing nearby.
				near = _alive(marks()).filter(func(ally: Unit) -> bool: return ally != shot.target and absf(ally.x - shot.target.x) <= shot.splash)
			for foe in near:
				_hit(shot.source, foe, shot.damage * 0.5 * (1.0 + shot.source.mod("splash") / 100.0), false)
	shots = shots.filter(func(s: Shot) -> bool: return s.t < 1.0)


## tag: "" is a direct hit; "poison", "burn", "crush" are damage over time; "thorns" is reflected damage;
## "storm" is the sandstorm; "blast" is a pufferfish explosion; "charm" is a hit by a charmed hero;
## "lava" is burning ground, "breath" is dragon's fire breath.
func _hit(source: Unit, target: Unit, damage: float, crit: bool, tag := "") -> void:
	if target.dead or (target.buried and tag == "") or target.is_untouchable():
		return
	if target.kind == "chienky" and target.owner != null and target.owner.peak("thituong"):
		# The undying banner.
		return
	if tag == "" and source.is_ally() and not _can_reach(source, target):
		return
	if not titan.is_empty() and titan.source != target and not titan.source.dead and titan.source.is_ally() == target.is_ally() and source.is_ally() != target.is_ally():
		# The avatar takes the hit for the whole side.
		target = titan.source
	if target.buff("immortal") > 0.0 or target.last > 0.0:
		return
	var bearer := _bearer() if target.is_hero() and not source.is_ally() and not tag in ["storm", "pact"] and titan.is_empty() else null
	if bearer != null and target != bearer:
		# Blood Pact: part of this hit goes to the body cultivator. With an avatar up, the avatar already covers the team.
		var part := bearer.mod("share") / 100.0
		event.emit("pact", {"unit": bearer, "from": target})
		_hit(source, bearer, damage * part, false, "pact")
		damage *= 1.0 - part
	if tag == "" and target.mod("dodge") > 0.0 and state.rng.randf() * 100.0 < target.mod("dodge"):
		event.emit("dodge", {"unit": target})
		return
	if crit:
		if source.is_ally() and _peak("cauvuong") != null and is_dark():
			damage *= 1.0 + Trophies.AWAKE.dark_crit / 100.0
		damage *= 2.0 + source.mod("crit_dmg") / 100.0 + (Tower.GLOOM_CRIT / 100.0 if law == "gloom" and source.is_ally() else 0.0)
	if law != "":
		damage *= _law_damage(source)
	var dealer := source.owner if source.owner != null else source
	var haunt := 0.0
	if not ghosts.is_empty() and source.is_ally() and not target.is_ally() and ghosts[0].source == dealer:
		# Every ghost repeats part of what its master deals.
		haunt = dealer.item("sonquan") / 100.0 * ghosts.size()
		damage *= 1.0 + haunt
	if dealer.cursed == target and tag != "curse":
		dealer.stored += damage
	damage *= 1.0 - source.buff("sand") / 100.0
	if target.buff("clean") > 0.0 and tag in ["poison", "burn", "lava", "scorch"]:
		return
	if target.plated:
		damage *= 1.0 - Data.PLATE_GUARD / 100.0
	damage *= (1.0 - Data.WARD_GUARD * target.wards / 100.0) * (1.0 - target.cover / 100.0)
	damage *= (1.0 + source.buff("power") / 100.0) * (1.0 + source.buff("war") / 100.0)
	if source.is_ally() and not target.is_ally():
		damage *= _bonus(source, target)
		# In a sandstorm, ranged fighters have a hard time hitting.
		if storm > 0.0 and tag == "" and source.owner == null and not source.melee:
			damage *= 1.0 - Data.STORM_BLIND / 100.0
		# A crab shell blocks part of ranged attacks; melee fighters and spirit pets hit as usual.
		if tag == "" and source.owner == null and not source.melee and target.info.has("shell") and target.buff("bare") <= 0.0:
			damage *= 1.0 - float(target.info.shell) / 100.0
	# Bark takes a flat amount off each direct hit, but no more than a share of the hit:
	# many small hits suffer the most, heavy hits and damage over time are barely affected.
	if tag == "" and target.bark > 0.0:
		damage -= minf(damage * Data.BARK_CAP, target.bark)
	# A rock body cracks layer by layer: one direct hit, however heavy, only takes part of its health.
	if tag == "" and target.info.has("crust"):
		damage = minf(damage, target.max_hp * float(target.info.crust) / 100.0)
	var raw := damage
	var guard := maxf(target.buff("guard"), Data.ROLL_GUARD if target.rolling else 0.0)
	if not titan.is_empty() and titan.source == target:
		guard = maxf(guard, titan.guard)
		titan.stored += damage * target.taken
	if target.dream > 0.0:
		target.dreamt += damage * target.taken
	if target.blood > 0.0:
		damage *= 1.0 - target.mod("hide") / 100.0 * target.blood / 100.0
	if target.is_ally():
		damage *= 1.0 - source.buff("pinch") / 100.0
		damage *= 1.0 - _live("hoakylan") * (2.0 if angry else 1.0) * (Trophies.AWAKE.qilin_times if _peak("hoakylan") != null else 1.0) / 100.0
		if target.item("longvuong") > 0.0 and is_bare(target):
			damage *= 1.0 - _bones(target) / 200.0
	var warden := _peak("truonglao") if target.is_hero() else null
	if warden == null:
		warden = target
	if warden.charms > 0:
		# Awakened, the talismans of one cover everyone.
		damage *= 1.0 - warden.item("truonglao") * warden.charms / 100.0
	damage = maxf(1.0, damage * target.taken * (1.0 - guard / 100.0))
	if target.is_hero() and tag != "debt":
		if tag == "" and target.item("kienmoc") > 0.0:
			var bark := minf(damage * 0.5, target.max_hp * target.item("kienmoc") * (Trophies.AWAKE.bark_times if target.peak("kienmoc") else 1.0) / 100.0)
			damage -= bark
			if target.peak("kienmoc"):
				# The bark drinks what it stops.
				_later.append(func() -> void:
					if not target.dead:
						_show_peak(target, "kienmoc", "bloom")
						_restore(target, bark * _heal_rate(target)))
		if target.item("nhamtam") > 0.0:
			# The stone wears thin in a wave that drags on, 1% more a second. Otherwise the wearer could hold out forever
			# against anything, high up in the tower.
			var worn := maxf(0.0, wave_time - Trophies.AWAKE.crust_wear)
			var most := target.max_hp * ((Trophies.AWAKE.crust if target.peak("nhamtam") else target.item("nhamtam")) + worn) / 100.0
			if damage > most:
				damage = most
				if target.peak("nhamtam") and target.stone_wait <= 0.0 and not source.is_ally():
					target.stone_wait = Trophies.AWAKE.stones_every
					_later.append(func() -> void:
						_show_peak(source, "nhamtam", "shards")
						_scorch(source, Trophies.AWAKE.stones))
		if damage > target.max_hp * Trophies.RULES.egg_hit / 100.0 and egg <= 0.0 and _live("trungmau") > 0.0:
			egg = _live("trungmau") if _peak("trungmau") == null else Trophies.AWAKE.egg_wait
			_show_trophy(target, "trungmau")
			if _peak("trungmau") != null:
				var meal := minf(Trophies.AWAKE.egg_cap, damage / target.max_hp * 100.0)
				_later.append(func() -> void:
					_show_peak(target, "trungmau", "bloom")
					_gift(target, meal))
			return
		if target.item("huyenquy") > 0.0:
			var part := damage * target.item("huyenquy") / 100.0
			damage -= part
			if target.peak("huyenquy"):
				_show_peak(target, "huyenquy", "shed")
			else:
				target.debts.append({"left": Trophies.RULES.debt_time, "dps": part / Trophies.RULES.debt_time})
		if target.plate > 0.0:
			var scale := minf(target.plate, damage)
			target.plate -= scale
			damage -= scale
			if target.plate <= 0.0:
				target.add_buff("haste", Trophies.RULES.plate_haste, Trophies.RULES.plate_time)
				target.plate_wait = Trophies.RULES.plate_again if not target.peak("giapvuong") else Trophies.AWAKE.plate_again
				_show_trophy(target, "giapvuong")
				if target.peak("giapvuong"):
					_later.append(func() -> void:
						_show_peak(target, "giapvuong", "shards")
						_scorch_near(target, Trophies.AWAKE.scales, Trophies.AWAKE.near))
	if target.charms > 0 and damage > target.max_hp * Trophies.RULES.ward_hit / 100.0:
		target.charms -= 1
		if target.peak("truonglao") and not source.is_ally():
			# The torn talisman burns everyone.
			_later.append(func() -> void:
				_show_peak(source, "truonglao", "talisman")
				_scorch_near(target, Trophies.AWAKE.ward_burn, WIDTH))
	target.flash = 1.0 if tag == "" else maxf(target.flash, 0.4)
	if not source.is_ally() and tag == "":
		_call_chasers(source)
	event.emit("hit", {"unit": target, "source": source, "amount": damage, "crit": crit, "tag": tag})
	var blocked := minf(target.shield, damage)
	if source.is_ally() and not target.is_ally():
		var real := clampf(target.hp, 0.0, damage)
		dealer.arrow_sum += real
		if source.dead and source.is_hero() and tag == "" and _wearer("quyvuong") != null and _wearer("quyvuong").peak("quyvuong"):
			# Every blow of a shade brings its owner back sooner.
			_show_peak(source, "quyvuong", "ghost")
			source.revive = maxf(0.05, source.revive - Trophies.AWAKE.reap)
		if tag == "":
			if dealer.item("giaivuong") > 0.0:
				target.add_buff("pinch", dealer.item("giaivuong") * (Trophies.AWAKE.pinch_times if dealer.peak("giaivuong") else 1.0), Trophies.RULES.pinch_time)
				if dealer.peak("giaivuong") and dealer.snap_wait <= 0.0:
					dealer.snap_wait = Trophies.AWAKE.snap_every
					_later.append(func() -> void:
						_show_peak(target, "giaivuong", "snap")
						_scorch(target, Trophies.AWAKE.snap))
			if _live("suahau") > 0.0:
				bolt_hits += 1
				bolt_sum += real
	var health := target.hp / target.max_hp
	target.shield -= blocked
	target.hp -= damage - blocked
	target.effort += damage
	if not target.is_ally():
		_bleed_ghost(target)
	if target.blooms > 0 and tag == "":
		_peck(target)
	if tag == "" and "tichloi" in target.begun and target.buff("drained") <= 0.0:
		target.charge += 1
	if not target.acts.is_empty() and target.hp <= target.max_hp * float(target.acts[0].at) / 100.0:
		# A stage begins: whatever goes past the mark is lost.
		target.hp = maxf(1.0, target.max_hp * float(target.acts[0].at) / 100.0)
		_turn(target)
	if target.is_hero():
		_gain_chi(target, CHI_HURT * damage / target.max_hp)
		_gain_blood(target, Data.BLOOD_HURT * 100.0 * (damage - blocked * 0.5) / target.max_hp)
	if target.asleep:
		# Being hit wakes it up.
		target.asleep = false
		target.stun = 0.0
	_after_hit(source, target, damage, tag)
	if target.is_hero():
		_suffer(source, target, damage - blocked, health, tag)
	elif bolt_hits >= int(Trophies.RULES.bolt_hits):
		var sum := bolt_sum
		bolt_hits = 0
		bolt_sum = 0.0
		var prey: Unit = null
		for foe in _on_screen(enemies):
			if not foe.is_untouchable() and (prey == null or foe.x < prey.x):
				prey = foe
		if prey != null:
			event.emit("bolt", {"unit": prey})
			if _peak("suahau") != null:
				_later.append(_fork.bind(prey, sum * _live("suahau") / 100.0))
		if prey != null and prey != target:
			_smite(prey, sum * _live("suahau") / 100.0)
		elif prey != null and target.hp > 0.0:
			_smite(prey, sum * _live("suahau") / 100.0)
			if target.dead:
				return
	if target.item("docvuong") > 0.0 and not target.cocooned and target.hp > 0.0 and target.hp < target.max_hp * Trophies.RULES.cocoon_below / 100.0:
		target.cocooned = true
		_show_trophy(target, "docvuong")
		target.shield += target.max_hp * Trophies.RULES.cocoon_shield / 100.0
		target.shield_left = maxf(target.shield_left, Trophies.RULES.cocoon_time + 0.1)
		if target.peak("docvuong"):
			target.cocoon_wait = Trophies.AWAKE.cocoon_again
			_show_peak(target, "docvuong", "bats")
			for ally in _alive(heroes):
				_gift(ally, Trophies.AWAKE.cocoon_gift)
	if target.hp <= 0.0 and target.peak("longvuong") and not target.deathless:
		# Dragon bones do not know how to die, for a moment.
		target.deathless = true
		target.hp = 1.0
		target.add_buff("immortal", 1.0, Trophies.AWAKE.deathless)
		_show_peak(target, "longvuong", "bones")
	if target.hp <= 0.0 and target.mod("undying") > 0.0 and not target.saved:
		target.saved = true
		target.hp = 1.0
		_give_shield(target, target, target.mod("undying"), 5.0)
	if target.hp <= 0.0 and target.mod("last") > 0.0 and not target.saved:
		target.saved = true
		target.hp = 1.0
		target.last = target.mod("last")
		event.emit("laststand", {"unit": target})
	if target.hp <= 0.0 and target.seed > 0.0:
		# Rebirth seed: stands back up once with part of its health.
		target.hp = target.max_hp * target.seed / 100.0
		target.seed = 0.0
		target.regrown = true
		event.emit("regrow", {"unit": target})
	if target.hp <= 0.0:
		_kill(target)
		if target.dead and not target.is_ally():
			_raise_ghost()
		if source.last > 0.0 and not target.is_ally():
			_stand_up(source)
		if source.mod("reap") > 0.0 and not target.is_ally():
			for slot in source.waits.size():
				source.waits[slot] = maxf(0.0, source.waits[slot] - source.mod("reap"))
	if crit and tag == "" and source.relic == "hatvi" and not target.dead:
		_sting(source, target)
	if tag == "" and target.mod("thorns") > 0.0 and not source.is_ally():
		_hit(target, source, raw * target.mod("thorns") / 100.0, false, "thorns")
	if target.info.has("curl") and not target.curled and not target.dead and target.hp < target.max_hp * 0.5:
		target.curled = true
		target.add_buff("guard", float(target.info.curl), Data.CURL_TIME)
		event.emit("curl", {"unit": target})
	# Enemy thorns strike back at melee attackers, each hit no more than a share of the thorn owner's attack.
	var spikes := float(target.info.get("spikes", 0.0)) + target.buff("spikes")
	if tag == "" and spikes > 0.0 and source.is_ally() and source.melee and not source.dead:
		_hit(target, source, minf(damage * spikes / 100.0, target.atk * Data.SPIKES_CAP), false, "thorns")


## The lightning leaps on to everyone else, or strikes the same one again if it is alone.
func _fork(from: Unit, amount: float) -> void:
	var others := _on_screen(enemies).filter(func(foe: Unit) -> bool: return foe != from and not foe.is_untouchable())
	if others.is_empty() and not from.dead:
		others.append(from)
	if not others.is_empty():
		_show_peak(others[0], "suahau", "flash")
	for foe: Unit in others:
		event.emit("bolt", {"unit": foe})
		_smite(foe, amount * Trophies.AWAKE.fork_times)


## The part of that multiplier that comes from items.
func _item_factor(source: Unit, target: Unit) -> float:
	var master := source.owner if source.owner != null else source
	var result := 1.0
	result *= 1.0 + master.item("hatvuong") * target.venom / 100.0
	if master.item("longvuong") > 0.0 and is_bare(master):
		result *= 1.0 + _bones(master) / 100.0
	result *= 1.0 + target.buff("spore") / 100.0
	if tide < Trophies.RULES.season or _peak("hoahau") != null:
		result *= 1.0 + _live("hoahau") * (Trophies.AWAKE.season_times if _peak("hoahau") != null else 1.0) / 100.0
	result *= 1.0 + master.item("luyenkhi") * master.heats.size() / 100.0
	result *= 1.0 + _live("hoalong") * floorf((wave_time + (old_heat if _peak("hoalong") != null else 0.0)) / Trophies.RULES.lair_step) / 100.0
	return result


## The team's damage multiplier against an enemy, from the skill tree and temporary effects.
func _bonus(source: Unit, target: Unit) -> float:
	var ratio := target.hp / target.max_hp
	var result := 1.0 + _aura("aura_dmg") / 100.0
	for prop in props:
		if prop.kind == "chienky" and not prop.dead:
			result *= 1.0 + prop.owner.item("thituong") * (Trophies.AWAKE.flag_times if prop.owner.peak("thituong") else 1.0) / 100.0
	if source.dead and source.is_hero() and _wearer("quyvuong") != null:
		result *= _shade_power() / 100.0
	result *= _item_factor(source, target)
	result *= (1.0 + source.buff("atk") / 100.0) * (1.0 - source.buff("weak") / 100.0)
	result *= 1.0 + target.buff("vuln") / 100.0
	if source.kind == "quyen":
		result *= 1.0 + Data.BLOOD_POWER / 100.0 * source.blood / 100.0
		result *= 1.0 + source.mod("fury") * (1.0 - source.hp / source.max_hp)
	if target.dotted("poison"):
		result *= 1.0 + _aura("rot") / 100.0
	if ratio < 0.4:
		result *= 1.0 + source.mod("finish") / 100.0
	if ratio > 0.7:
		result *= 1.0 + source.mod("opener") / 100.0
	if target.is_boss():
		result *= 1.0 + source.mod("boss_dmg") / 100.0
	var master := source.owner if source.owner != null else source
	if mirror > 0.0:
		result *= 1.0 + Relics.value("nghichlan", "dmg") / 100.0
	if master.mod("pack") > 0.0 and source != mate:
		# The giant beast counts as the whole pack.
		var count := 0
		for pet in _alive(pets):
			count += maxi(1, pet.fused.size())
		result *= 1.0 + master.mod("pack") / 100.0 * count
	return result


## What the attacker gets back, and finishing off enemies near death.
func _after_hit(source: Unit, target: Unit, damage: float, tag: String) -> void:
	var leech := source.leech + source.buff("leech") / 100.0
	if tag in ["poison", "lotus"]:
		leech += source.mod("drain") / 100.0
	if tag == "phoenix":
		for dot in target.dots:
			if dot.id == tag:
				_warm(source, damage * float(dot.heal))
	var biter := source.owner if source.owner != null else source
	if biter.item("docvuong") > 0.0 and not biter.dead and not target.is_ally():
		# The bat's cloak drinks from everything its wearer deals, spirit pets included.
		var drunk: float = damage * biter.item("docvuong") * (Trophies.AWAKE.drink_times if biter.peak("docvuong") else 1.0) / 100.0
		_restore(biter, drunk * _heal_rate(biter))
	if leech > 0.0 and not source.dead:
		_restore(source, damage * leech * _heal_rate(source))
	if source.mod("mercy") > 0.0:
		var ally := _weakest(friends())
		if ally != null:
			_restore(ally, damage * source.mod("mercy") / 100.0 * _heal_rate(ally))
	if source.mod("execute") > 0.0 and not target.is_boss() and not target.is_ally() and target.hp < target.max_hp * source.mod("execute") / 100.0:
		target.hp = 0.0


## When a ranged enemy hits someone in the team, the melee fighters go after it.
func _call_chasers(shooter: Unit) -> void:
	for ally in friends():
		if ally.melee and not ally.dead and shooter.reach > ally.reach and absf(shooter.x - ally.x) > ally.reach:
			ally.chasing = true


func _heal(unit: Unit, amount: float, source: Unit = null) -> void:
	if source != null:
		amount *= 1.0 + source.mod("heal_pct") / 100.0
		if source.dead and source.is_hero() and _wearer("quyvuong") != null:
			amount *= _shade_power() / 100.0
	amount *= _heal_rate(unit)
	if "longcot" in unit.begun:
		# Nothing heals bare bones.
		return
	_restore(unit, amount)
	event.emit("heal", {"unit": unit, "amount": amount})


## Adds health during battle. For the carrier of Whispering Tide Conch, the excess becomes a qi shield.
func _restore(unit: Unit, amount: float) -> void:
	if unit.last > 0.0 or "longcot" in unit.begun:
		return
	var extra := unit.hp + amount - unit.max_hp
	unit.hp = minf(unit.max_hp, unit.hp + amount)
	if extra > 0.0 and unit.relic == "thinhtrieu":
		var brim := unit.max_hp * Relics.value("thinhtrieu", "cap") / 100.0
		if unit.shield <= brim:
			unit.shield = minf(brim, unit.shield + extra)
			unit.shield_left = maxf(unit.shield_left, TIDE_TIME)


func _kill(unit: Unit) -> void:
	if "longhon" in unit.begun:
		event.emit("ascend", {"unit": unit})
	_spit(unit)
	_unclamp(unit)
	if unit.stance in ["eaten", "lured"]:
		unit.stance = ""
	if _molt(unit) or _burn_tail(unit):
		return
	if unit.is_hero():
		if not angry and _peak("hoakylan") != null and _peak("hoakylan") != unit:
			_later.append(_charge_qilin)
		angry = true
		unit.debts.clear()
	unit.dead = true
	unit.hp = 0.0
	if not unit.is_ally():
		_peak_death(unit)
	unit.last = 0.0
	unit.body = 0.0
	unit.blood *= 0.5
	event.emit("death", {"unit": unit})
	if mate != null and not unit.is_ally():
		_gain_souls(1)
	if unit.is_hero():
		unit.revive = REVIVE_TIME
		unit.channel = 0.0
		unit.windup = 0.0
		return
	if unit.owner != null:
		return
	if state.trial_hero >= 0 and unit.is_boss():
		# When the founding master concedes, their giant beast vanishes too.
		for foe in _alive(enemies):
			foe.dead = true
			event.emit("death", {"unit": foe})
	_last_breath(unit)
	_spread_venom(unit)
	if unit.spoils <= 0.0:
		return
	state.kills += 1
	if not state.on_road():
		# Secret realms, the tower and the Grounds of Inheritance give no experience or spirit stones; rewards are in the boss's box.
		return
	var d := state.current_depth()
	var worth: float = [1.0, 3.5, 12.0, 24.0][unit.rank] * (Data.BUD_WORTH if unit.bud else 1.0)
	var gained := state.add_gold(Data.enemy_gold(d) * worth)
	event.emit("coin", {"unit": unit, "amount": gained})
	for ally in heroes:
		# A fallen hero still learns half, so as not to fall behind.
		var before := state.hero_stats(ally.hero)
		if state.add_xp(ally.hero, Data.enemy_xp(d) * worth * (0.5 if ally.dead else 1.0)):
			var after := state.hero_stats(ally.hero)
			event.emit("level", {"unit": ally, "hp": after.hp - before.hp, "atk": after.atk - before.atk})
	for index in state.bench():
		state.add_xp(index, Data.enemy_xp(d) * worth * Data.BENCH_XP)
	state.add_pet_kills(1.0)


# --- Spirit pet of the team ---------------------------------------------------

## The pet the player picked joins at the start of a scene, like a change of treasure.
func _sync_mate() -> void:
	var before := state.fielded
	state.field_mate()
	mate = null
	mate_souls = 0
	mate_breath.clear()
	if not state.fielded.is_empty():
		mate = Unit.new()
		mate.owner = _roster[state.fielded.owner]
		mate.x = MATE_HOME
		mate.home = MATE_HOME
		_mate_wait = MATE_FIRST_WAIT
		_dress_mate()
	if before != state.fielded:
		refresh_stats()


## Look and owner of the pet, which may change in the middle of a scene.
func _dress_mate() -> void:
	if mate == null or state.fielded.is_empty():
		# Starting over empties the pen in the middle of a scene.
		mate = null
		return
	mate.owner = _roster[state.fielded.owner]
	mate.kind = Companions.art(state.fielded.pet)
	mate.size = Companions.SIZES[state.fielded.pet.form]
	mate.fly = Companions.SPECIES[state.fielded.pet.kind].get("fly", 0.0)


func _reset_mate_wave() -> void:
	_mate_ready = true
	_mate_fired = 0
	_mate_lost = 0
	mate_breath.clear()


func _mate_grade(line: Companions.Line) -> float:
	return Companions.GRADES[state.fielded.pet.apt[line]]


## A number of the pet's species, multiplied by its skill power if it grows.
func _mate_value(key: String) -> float:
	var info: Dictionary = Companions.SPECIES[state.fielded.pet.kind]
	return float(info.v[key]) * (Companions.skill_power(state.fielded.pet) if key in info.grow else 1.0)


func _mate_talent(which: int) -> bool:
	return state.fielded.pet.form == Companions.FORMS.size() - 1 and (state.fielded.talent == which or Companions.is_rare(state.fielded.pet))


## power: % of the owner's attack.
func _mate_hit(foe: Unit, power: float) -> void:
	_hit(mate, foe, mate.owner.atk * power / 100.0 * _spread(), state.rng.randf() < mate.owner.crit)


## Bites, and casts the skill when its moment comes. Rests while its owner is down.
func _step_mate(dt: float) -> void:
	if mate == null or mate.owner.dead or state.fielded.is_empty():
		return
	var pet: Dictionary = state.fielded.pet
	var near := _on_screen(enemies)
	mate.cooldown -= dt * _mate_grade(Companions.Line.SPEED)
	if mate.cooldown <= 0.0 and not near.is_empty():
		mate.cooldown = Companions.BITE_TIME
		var prey := _nearest(heroes[0], near)
		event.emit("bite", {"unit": mate, "target": prey})
		_mate_hit(prey, Companions.bite(pet))
		if pet.blood == Companions.Blood.TWIN and state.rng.randf() * 100.0 < Companions.TWIN_BITE and not prey.dead:
			_mate_hit(prey, Companions.bite(pet))
		near = _alive(near)
	if pet.form == 0:
		return
	_mate_wait -= dt * _mate_grade(Companions.Line.SPEED)
	match str(Companions.SPECIES[pet.kind].id):
		"gau":
			_throw_bamboo(near)
		"meo":
			_pounce(near)
		"cao":
			_toss_sand(near)
		"ca":
			_wash()
		"rong":
			_breathe_out(near, dt)


func _mate_skill(targets: Array) -> void:
	event.emit("mate", {"unit": mate, "id": Companions.SPECIES[state.fielded.pet.kind].id, "targets": targets})


## Yunzhu: once per wave, stuns the first enemy to come close.
func _throw_bamboo(near: Array[Unit]) -> void:
	if not _mate_ready or near.is_empty():
		return
	var first := _nearest(heroes[0], near)
	if first.x > BAMBOO_REACH:
		return
	_mate_ready = false
	var targets: Array[Unit] = [first]
	if _mate_talent(0):
		near.erase(first)
		near.sort_custom(func(a: Unit, b: Unit) -> bool: return a.x < b.x)
		targets.append_array(near.slice(0, 2))
	_mate_skill(targets)
	for foe: Unit in targets:
		var part := 1.0 if foe == first else _mate_value("side") / 100.0
		_stun(foe, _mate_value("stun") * part)
		if _mate_talent(1):
			foe.add_buff("vuln", _mate_value("vuln"), foe.stun)
		_mate_hit(foe, _mate_value("dmg") * part)


## Youming: gathers souls, then pounces on the enemy with the most health left.
func _pounce(near: Array[Unit]) -> void:
	var chief := boss()
	if chief != null:
		var lost := int((1.0 - chief.hp / chief.max_hp) * 100.0 / _mate_value("loss"))
		if lost > _mate_lost:
			_gain_souls(lost - _mate_lost)
			_mate_lost = lost
	if mate_souls < int(_mate_value("fast" if _mate_talent(0) else "souls")) or near.is_empty():
		return
	mate_souls = 0
	var prey := near[0]
	for foe in near:
		if foe.hp > prey.hp:
			prey = foe
	_mate_skill([prey])
	_mate_hit(prey, _mate_value("dmg") * (_mate_value("light") / 100.0 if _mate_talent(0) else 1.0))
	if prey.dead and _mate_talent(1):
		mate_souls = int(_mate_value("keep_rare" if Companions.is_rare(state.fielded.pet) else "keep"))


func _gain_souls(count: int) -> void:
	mate_souls = mini(int(Companions.SPECIES[1].v.souls), mate_souls + count)


## Sha'er: sand in the eyes of ranged enemies, or of the first enemy at half effect when there are none.
func _toss_sand(near: Array[Unit]) -> void:
	var targets := near.filter(func(foe: Unit) -> bool: return float(foe.info.get("range", 0.0)) >= SAND_RANGED and foe.buff("sand") <= 0.0)
	var part := 1.0
	if targets.is_empty() and not near.is_empty():
		targets = [_nearest(heroes[0], near)]
		part = 0.5
	if _mate_wait > 0.0 or targets.is_empty():
		return
	_mate_wait = _mate_value("every")
	if not _mate_talent(0):
		targets = targets.slice(0, int(_mate_value("count")))
	_mate_skill(targets)
	for foe: Unit in targets:
		foe.add_buff("sand", minf(Companions.SAND_CAP, _mate_value("weak") * part * (0.5 if foe.is_boss() else 1.0)), _mate_value("time"))
		if _mate_talent(1):
			foe.add_buff("slow", _mate_value("slow"), _mate_value("time"))


## Canghai: washes the hero suffering the most, or heals the weakest one if everybody is clean.
func _wash() -> void:
	if _mate_wait > 0.0:
		return
	var targets := _alive(heroes).filter(func(ally: Unit) -> bool: return _filth(ally) > 0.0)
	if targets.is_empty():
		targets = _alive(heroes).filter(func(ally: Unit) -> bool: return ally.hp < ally.max_hp * WASH_BELOW)
		targets.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp / a.max_hp < b.hp / b.max_hp)
		if targets.is_empty():
			return
	else:
		targets.sort_custom(func(a: Unit, b: Unit) -> bool: return _filth(a) > _filth(b))
	_mate_wait = _mate_value("every")
	targets = targets.slice(0, 2 if _mate_talent(0) else 1)
	_mate_skill(targets)
	for ally: Unit in targets:
		ally.dots.clear()
		ally.buffs.erase("weak")
		ally.buffs.erase("slow")
		if _mate_talent(1):
			ally.add_buff("clean", 1.0, _mate_value("safe"))
		_heal(ally, ally.max_hp * _mate_value("heal") / 100.0)


## How much a hero suffers from poison, fire, ink and numbness, in share of max health per second.
func _filth(ally: Unit) -> float:
	var total := ally.buff("weak") / 400.0 + ally.buff("slow") / 400.0
	for dot in ally.dots:
		total += dot.dps / ally.max_hp
	return total


## Mulin: when the owner casts a skill, a teammate's skills recharge sooner.
func _pass_leaf(unit: Unit) -> void:
	if mate == null or unit != mate.owner or state.fielded.is_empty() or state.fielded.pet.form == 0 or Companions.SPECIES[state.fielded.pet.kind].id != "moclinh":
		return
	var others := _alive(heroes).filter(func(ally: Unit) -> bool: return ally != unit and ally.waits.max() > 0.0 and ally.loadout.any(func(id: String) -> bool: return id != ""))
	if others.is_empty():
		return
	others.sort_custom(func(a: Unit, b: Unit) -> bool: return a.waits.max() > b.waits.max())
	var back := _mate_value("back")
	if _mate_talent(0):
		back *= _mate_value("both") / 100.0
	else:
		others = others.slice(0, 1)
	_mate_skill(others)
	for ally: Unit in others:
		if _mate_talent(1):
			var slot := ally.waits.find(ally.waits.max())
			ally.waits[slot] = maxf(0.0, ally.waits[slot] - back * _mate_value("deep"))
		else:
			for slot in ally.waits.size():
				ally.waits[slot] = maxf(0.0, ally.waits[slot] - back)


## Chiyan: one great breath when a boss is at half health; in normal waves a small one, when the toughest enemy is.
func _breathe_out(near: Array[Unit], dt: float) -> void:
	var chief := boss()
	if chief != null:
		var due := 0.5 if _mate_fired == 0 else 0.25
		if _mate_fired < (2 if _mate_talent(0) else 1) and chief.hp <= chief.max_hp * due and mate_breath.is_empty():
			_start_breath(near)
	elif _mate_fired == 0 and not near.is_empty():
		var tough := near[0]
		for foe in near:
			if foe.max_hp > tough.max_hp:
				tough = foe
		if tough.hp <= tough.max_hp * 0.5:
			_start_breath(near)
	for i in range(mate_breath.size() - 1, -1, -1):
		mate_breath[i] -= dt
		if mate_breath[i] > 0.0:
			continue
		mate_breath.remove_at(i)
		for foe in near:
			_mate_hit(foe, _mate_value("dmg" if chief != null else "wave") / BREATH_PUFFS)
			if foe.is_boss() and _mate_talent(1) and mate_breath.is_empty():
				_add_dot(mate.owner, foe, "burn", _mate_value("burn"), _mate_value("time"), 1)


func _start_breath(near: Array[Unit]) -> void:
	_mate_fired += 1
	_mate_skill(near)
	for i in BREATH_PUFFS:
		mate_breath.append(0.25 * (i + 1))
