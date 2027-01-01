extends RefCounted
## The player's progress: gold, heroes, boss items, settings, saving and loading.

signal changed
signal notice(text: String)
## A hero has just broken through: index in heroes, and the HP and ATK gained.
signal broke(index: int, gain: Dictionary)

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const Skills := preload("res://scripts/skills.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Relics := preload("res://scripts/relics.gd")
const Companions := preload("res://scripts/companions.gd")
const Tower := preload("res://scripts/tower.gd")
const Trophies := preload("res://scripts/trophies.gd")
## Versions 1 and 2 had gear, 3 and 4 gems, version 5 boss items.
const SAVE_VERSION := 5
## Speeds the player can pick in Settings.
const SPEEDS: Array[int] = [1, 2, 4]
## Save version 1 used 10 stages per night.
const V1_STAGES_PER_NIGHT := 10
## place_key() of tower floors counts down from here, below every other place.
const TOWER_KEY := -200000

## Save file; "" is a view-only state (main menu), save() writes nothing.
var save_path := "user://save.json"
## Spirit stones, always between 0 and purse(); the excess is discarded.
var gold := 0.0:
	set(value):
		gold = clampf(value, 0.0, purse())
## All heroes, in the order of Data.HEROES.
var heroes: Array[Dictionary] = []
## The heroes currently fielded (indices into heroes), from 1 to Data.TEAM_MAX of them.
var team: Array[int] = []
## Boss items: {id: copies found}, not in here if never found. See trophies.gd.
var trophies: Dictionary = {}
## Levels of the three item slots, shared by the whole team: {slot: level}.
var ranks: Dictionary = {}
## The scene being played, counted continuously from 1 (see Data.scene_label).
var night := 1
var stage := 1
## Farthest stage unlocked, measured by Data.depth().
var best_depth := 0
var kills := 0
## Seconds played in this slot: counted only while in battle, by the real clock so x2 does not make it run faster.
var played := 0.0
## The secret realm the player is in (index into Alchemy.SECRETS), -1 means on the main road.
## Scenes and stages inside a secret realm count from 1, separate from the main road's night and stage.
var secret := -1
var secret_scene := 1
var secret_stage := 1
## Farthest scene unlocked in each secret realm.
var secret_open: Array[int] = []
## The floor of the Heavenreach Tower being fought, 0 outside it, and the highest floor ever cleared.
var tower := 0
var tower_best := 0
## Whether the player has opened the tower's page since it opened.
var tower_seen := false
## Bosses killed in each secret realm since the search for its recipe began.
var recipe_wait: Array[int] = []
## Ingredients and pills, numbered as in Alchemy.
var seeds: Array[int] = []
var cores: Array[int] = []
var pills: Array[int] = []
var recipes: Array[bool] = []
## Consecutive failed alchemy attempts for each kind of pill.
var fails: Array[int] = []
## Harvested herbs: {id, years}.
var herbs: Array[Dictionary] = []
## The plots in the Herb Garden: {} is empty, {id, at} is growing since time at (unix time).
## years: the plant's age before time at, present only when the Spirit Field was upgraded while it was growing.
var garden: Array[Dictionary] = []
## Spirit Field level, from 1 to Alchemy.FIELD_MAX. The higher the level, the faster plants grow.
var field_level := 1
## The hero alone in the Grounds of Inheritance (index into heroes), -1 means nobody.
## Not saved: on reopening the game the whole team is outside, the unfinished trial stays in heroes[i].trial.
var trial_hero := -1
## Spirit Sand held, used to raise the item slots.
var dust := 0
## Boss essence held: each one counts as one more copy of an item of the player's choice.
var essence := 0
## Number of torn scrolls, used to open an Inheritance and raise an Ultimate's layer.
var scrolls := 0
## Number of boxes in a row without a torn scroll.
var scroll_wait := 0
## Whether the Stele has descended yet.
var stele := false
## Treasures known to some degree: {id: {level (Relics.Level), by (id of the finder, "" if none yet)}}.
var relics: Dictionary = {}
## Changes on the Stele the player has not opened it to see: {id: previous level}. "" is the Stele itself just having appeared.
var stele_news: Dictionary = {}
## Eggs waiting for the nest, next one first, as indices into Companions.SPECIES. Promised eggs may exceed EGG_SLOTS.
var eggs: Array[int] = []
## The egg in the nest: {} is empty, {kind, at (unix time it was laid down), time (seconds to hatch), warmth (herbs added)}.
var nest: Dictionary = {}
## Eggs that have finished in the nest and wait for the player to welcome them, oldest first: {kind, warmth}.
var ready_eggs: Array[Dictionary] = []
## Spirit pets, see Companions.newborn.
var companions: Array[Dictionary] = []
## The pet picked to go with the team (index in companions, -1 is none) and the hero it follows (index in heroes).
## Its bites and skill use that hero's attack.
var mate_pick := -1
var mate_owner := -1
## The pet fighting right now: {} or {pet, owner, talent}. Set by field_mate at the start of a scene, not saved.
var fielded: Dictionary = {}
## Used to re-roll aptitudes.
var marrow := 0
## Scene bosses and great bosses in a row without an egg, and eggs hatched so far.
var egg_wait: Array[int] = []
var hatched := 0
## Promised eggs already received: "first", and the number of each chapter whose great boss gave its egg.
var egg_gifts: Array[String] = []
## Whether the breakthrough guide has been seen.
var guide_seen := false
## Tests can replace this function to fast-forward time.
var clock: Callable = Time.get_unix_time_from_system
var settings: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	reset()


func reset() -> void:
	gold = 0.0
	heroes.clear()
	for i in Data.HEROES.size():
		heroes.append({
			# worn: the boss item in each slot, "" is none, each one is worn by only one hero. relic: the treasure carried ("" is none), each one is carried by only one hero.
			"level": 1, "realm": 0, "xp": 0.0, "train": 0, "worn": _bare(), "relic": "",
			# skills: points put into each slot. loadout: active skills brought along, "" is an empty slot.
			"skills": {}, "loadout": default_loadout(i),
		})
		heroes[-1].merge(_no_legacy())
	team = Data.DEFAULT_TEAM.duplicate()
	trophies = {}
	ranks = _no_ranks()
	essence = 0
	night = 1
	stage = 1
	best_depth = 0
	kills = 0
	played = 0.0
	secret = -1
	secret_scene = 1
	secret_stage = 1
	secret_open = _numbers(null, Alchemy.SECRETS.size(), 1)
	tower = 0
	tower_best = 0
	tower_seen = false
	recipe_wait = _numbers(null, Alchemy.SECRETS.size())
	seeds = _numbers(null, Alchemy.HERBS.size())
	cores = _numbers(null, Alchemy.PILLS.size())
	pills = _numbers(null, Alchemy.PILLS.size())
	fails = _numbers(null, Alchemy.PILLS.size())
	recipes.assign(Alchemy.PILLS.map(func(_pill: Dictionary) -> bool: return false))
	herbs.clear()
	garden.assign(range(Alchemy.PLOTS).map(func(_plot: int) -> Dictionary: return {}))
	field_level = 1
	trial_hero = -1
	dust = 0
	_worn_before = []
	scrolls = 0
	scroll_wait = 0
	stele = false
	relics = {}
	stele_news = {}
	eggs.clear()
	nest = {}
	ready_eggs.clear()
	companions.clear()
	mate_pick = -1
	mate_owner = -1
	fielded = {}
	marrow = 0
	egg_wait = _numbers(null, Companions.EGG_RATES.size())
	hatched = 0
	egg_gifts.clear()
	guide_seen = false
	if settings.is_empty():
		settings = default_settings()
	changed.emit()


static func default_settings() -> Dictionary:
	return {
		# auto_advance: move on to the next scene when a scene ends; off replays that scene.
		"auto_advance": true, "auto_equip": true, "auto_raise": false, "auto_train": false, "backdrop": true,
		"collapsed": false, "scale": 1.0, "speed": 1,
		# Language column code in localization/localization.xlsx.
		"lang": Loc.DEFAULT,
		# Volume of the main menu music, battle music and combat sounds, 0 is off.
		"music": 0.5, "battle_music": 0.5, "sfx": 0.5,
		# docked: sits on the taskbar at pos (0..1). Otherwise at screen coordinates x, y.
		"docked": true, "screen": -1, "pos": 0.5, "x": 0, "y": 0,
	}


# --- Stats ------------------------------------------------------------------

func hero_stats(index: int) -> Dictionary:
	var base: Dictionary = Data.HEROES[index]
	var hero: Dictionary = heroes[index]
	var growth: float = Data.growth(int(hero.realm), int(hero.level)) * (1.0 + Data.TRAIN_GAIN * int(hero.train))
	var bonus := {"atk_pct": 0.0, "hp_pct": 0.0, "crit": float(base.crit), "haste": 0.0, "gold": 0.0, "leech": 0.0, "crit_dmg": 0.0}
	var mods := hero_mods(index)
	var extra := rank_bonus()
	for stat: String in bonus:
		bonus[stat] += float(mods.get(stat, 0.0)) + float(extra.get(stat, 0.0))
	var hp: float = float(base.hp) * growth * (1.0 + bonus.hp_pct / 100.0)
	var atk: float = float(base.atk) * growth * (1.0 + bonus.atk_pct / 100.0)
	return {
		"hp": hp * (1.0 + mate_aura("gau")),
		"atk": (atk + hp * float(mods.get("hp_atk", 0.0)) / 100.0) * (1.0 + mate_aura("rong")),
		"crit": minf(bonus.crit / 100.0 + mate_aura("meo"), 0.75),
		"crit_dmg": bonus.crit_dmg / 100.0,
		"interval": float(base.interval) / (1.0 + bonus.haste / 100.0),
		"leech": bonus.leech / 100.0,
		"gold": bonus.gold / 100.0,
		"guard": float(mods.get("guard", 0.0)) / 100.0,
	}


func hero_power(index: int) -> float:
	return power_of(hero_stats(index))


static func power_of(s: Dictionary) -> float:
	return s.atk / s.interval * (1.0 + s.crit * (1.0 + s.crit_dmg)) * (1.0 + s.leech * 3.0) * 4.0 + s.hp * 0.5 / (1.0 - s.guard)


func gold_bonus() -> float:
	var total := 0.0
	for i in team:
		total += float(hero_stats(i).gold)
	return total


## How much the spirit stone purse holds now, based on the hero with the highest training rank (resting ones included).
func purse() -> float:
	var top := 0
	for hero in heroes:
		top = maxi(top, int(hero.train))
	return Data.purse(top)


## The last chapter's great boss has been killed.
func has_finished() -> bool:
	return best_depth > Data.depth(Data.LAST_NIGHT, Data.STAGES_PER_NIGHT)


## Returns the spirit stones actually received, after dropping what the purse cannot hold.
func add_gold(amount: float) -> float:
	var room := purse() - gold
	var gained := amount * (Data.stone_flow(top_chapter()) + gold_bonus() + mate_aura("ca"))
	if gained < room:
		gold += gained
		return gained
	gold = purse()
	if room > 0.0:
		# Notify only once, at the moment the purse becomes full.
		notice.emit(Loc.t("NOTICE_PURSE_FULL") % Data.fmt(gold))
	return room


## Returns true if the hero levels up. At a bottleneck no XP is gained.
func add_xp(index: int, amount: float) -> bool:
	var hero: Dictionary = heroes[index]
	var leveled := false
	hero.xp += amount * (1.0 + mate_aura("moclinh"))
	while not at_cap(index) and hero.xp >= Data.xp_need(int(hero.level)):
		hero.xp -= Data.xp_need(int(hero.level))
		hero.level += 1
		leveled = true
	if at_cap(index):
		hero.xp = 0.0
	if leveled:
		changed.emit()
	return leveled


func train(index: int) -> bool:
	if int(heroes[index].train) >= Data.MAX_TRAIN:
		return false
	var cost := Data.train_cost(int(heroes[index].train))
	if gold < cost:
		return false
	gold -= cost
	heroes[index].train += 1
	changed.emit()
	return true


## With auto-train on, spends spirit stones on the fielded team, always training the hero with the lowest rank
## (who is also the cheapest).
func auto_train() -> void:
	while settings.auto_train:
		var low: int = team[0]
		for i in team:
			if int(heroes[i].train) < int(heroes[low].train):
				low = i
		if not train(low):
			return


# --- Realms -----------------------------------------------------------------

## At Peak: stays at this level until breaking through.
func at_cap(index: int) -> bool:
	return int(heroes[index].level) >= Data.level_cap(int(heroes[index].realm))


## Stuck at a bottleneck with a higher realm left to break through to.
func at_bottleneck(index: int) -> bool:
	return at_cap(index) and int(heroes[index].realm) < Data.REALMS.size() - 1


func realm_text(index: int) -> String:
	return Data.realm_name(int(heroes[index].realm), int(heroes[index].level))


## The team member who needs to break through, preferring the lowest realm. -1 if none.
func next_breaker() -> int:
	var best := -1
	for i in team:
		if at_bottleneck(i) and (best < 0 or int(heroes[i].realm) < int(heroes[best].realm)):
			best = i
	return best


## The hero's stats if the breakthrough succeeded right now.
func stats_after_break(index: int) -> Dictionary:
	heroes[index].realm += 1
	var stats := hero_stats(index)
	heroes[index].realm -= 1
	return stats


func can_break(index: int) -> bool:
	return at_bottleneck(index) and pills[int(heroes[index].realm)] > 0


## Uses one pill to break through. The level stays the same, and XP can be gained again from here.
func break_through(index: int) -> bool:
	if not can_break(index):
		return false
	var before := hero_stats(index)
	var hero := heroes[index]
	pills[int(hero.realm)] -= 1
	hero.realm += 1
	hero.xp = 0.0
	var after := hero_stats(index)
	changed.emit()
	broke.emit(index, {"hp": after.hp - before.hp, "atk": after.atk - before.atk})
	notice.emit(Loc.t("NOTICE_REVEAL" if int(hero.realm) == Legacy.REALM else "NOTICE_ASCEND") % [Loc.t(Data.HEROES[index].name), Loc.t(Data.REALMS[int(hero.realm)])])
	return true


## Steps to obtain pill number `pill`: {id, text, note, done}. Once the pill is owned, all earlier steps are done.
func pill_steps(pill: int) -> Array[Dictionary]:
	var info := Alchemy.PILLS[pill]
	var place: String = Loc.t(Alchemy.SECRETS[pill].name)
	var have := pills[pill] > 0
	var known := recipes[pill] or have
	var planted := 0
	var ripe := 0
	for part in 2:
		var herb := pill * 2 + part
		ripe += int(best_years(herb) >= Alchemy.herb_need(herb))
		planted += int(seeds[herb] > 0 or best_years(herb) >= Alchemy.herb_need(herb) or garden.any(func(plot: Dictionary) -> bool: return plot.get("id", -1) == herb))
	var names := "%s, %s" % [Loc.t(Alchemy.HERBS[pill * 2].name), Loc.t(Alchemy.HERBS[pill * 2 + 1].name)]
	return [
		{"id": "recipe", "done": known, "text": Loc.t("STEP_RECIPE"), "note": Loc.t("STEP_RECIPE_NOTE") % place},
		{"id": "core", "done": have or (known and cores[pill] >= int(info.cores)), "text": Loc.t("STEP_CORE"), "note": Loc.t("STEP_CORE_NOTE") % [cores[pill], info.cores, Loc.t(Alchemy.CORE_NAMES[pill]), place] if known else Loc.t("STEP_CORE_UNKNOWN")},
		{"id": "seed", "done": have or planted == 2, "text": Loc.t("STEP_SEED"), "note": Loc.t("STEP_SEED_NOTE") % [planted, names]},
		{"id": "herb", "done": have or ripe == 2, "text": Loc.t("STEP_HERB"), "note": Loc.t("STEP_HERB_NOTE") % [ripe, info.need[0], info.need[1]] if known else Loc.t("STEP_HERB_EARLY")},
		{"id": "brew", "done": have, "text": Loc.t("STEP_BREW") % Loc.t(info.name), "note": Loc.t("STEP_BREW_NOTE")},
	]


# --- Heavenreach Tower ------------------------------------------------------

## The tower opens for good once the last great boss has fallen.
func tower_open() -> bool:
	return has_finished()


## Neither in a secret realm, the tower nor the Grounds of Inheritance.
func on_road() -> bool:
	return secret < 0 and tower == 0 and trial_hero < 0


## The highest floor the tower can be entered from.
func tower_door() -> int:
	return Tower.flight_start(tower_best + 1)


func can_enter_tower(level: int) -> bool:
	return tower_open() and level >= 1 and level <= tower_door() and level == Tower.flight_start(level)


func enter_tower(level: int) -> bool:
	if not can_enter_tower(level):
		return false
	trial_hero = -1
	secret = -1
	tower = level
	changed.emit()
	return true


## Return to the main road, resuming the unfinished scene from stage 1.
func leave_tower() -> void:
	if tower == 0:
		return
	tower = 0
	stage = 1
	changed.emit()


## What the box of this floor holds. Empty for a floor without a boss.
func tower_goods(level: int) -> Array[Dictionary]:
	if level % Tower.FLIGHT != 0:
		return []
	if Tower.is_giant(level):
		return [{"kind": "essence", "count": Tower.GIANT_ESSENCE}, {"kind": "scroll", "count": Tower.GIANT_SCROLLS}, {"kind": "egg", "id": Tower.law_index(level)}]
	return [
		{"kind": "dust", "count": Tower.BOSS_DUST},
		{"kind": "core", "id": cores.size() - 1, "count": Tower.BOSS_CORES},
		{"kind": "marrow", "count": Tower.BOSS_MARROW},
	]


## The Treasure Box of the boss just killed. Empty if this floor's box was already opened.
func roll_tower_box(level: int) -> Array[Dictionary]:
	if level <= tower_best:
		return []
	return tower_goods(level)


## A floor has just been cleared, even if the player left while its box was opening.
func record_floor(level: int) -> void:
	tower_best = maxi(tower_best, level)


# --- Secret realms ----------------------------------------------------------

## Team members whose realm is not high enough to enter this secret realm.
func too_low(index: int) -> Array[int]:
	return team.filter(func(i: int) -> bool: return int(heroes[i].realm) < index)


func can_enter(index: int, scene: int) -> bool:
	return too_low(index).is_empty() and scene >= 1 and scene <= secret_open[index]


func enter_secret(index: int, scene: int) -> bool:
	if not can_enter(index, scene):
		return false
	trial_hero = -1
	tower = 0
	secret = index
	secret_scene = scene
	secret_stage = 1
	changed.emit()
	return true


## Return to the main road, resuming the unfinished scene from stage 1.
func leave_secret() -> void:
	if secret < 0:
		return
	secret = -1
	stage = 1
	changed.emit()


## The team just changed members: if someone's realm is not high enough, the whole team must leave.
func _check_secret() -> void:
	if secret >= 0 and not too_low(secret).is_empty():
		notice.emit(Loc.t("NOTICE_SECRET_LOW") % Loc.t(Data.HEROES[too_low(secret)[0]].name))
		secret = -1
		stage = 1


## Rewards in the Treasure Box of a secret realm boss. Each opening gives at most one recipe.
func roll_secret_box(index: int, scene: int) -> Array[Dictionary]:
	var rates := Alchemy.rates(scene)
	var result: Array[Dictionary] = []
	var wanted := not recipes[index]
	for i in Data.BOX_ITEMS:
		var roll := rng.randf() * 100.0
		if wanted and (roll < rates.recipe or (i == Data.BOX_ITEMS - 1 and recipe_wait[index] + 1 >= Alchemy.RECIPE_PITY)):
			result.append({"kind": "recipe", "id": index})
			wanted = false
			continue
		roll -= rates.recipe
		if roll < rates.core:
			result.append({"kind": "core", "id": index})
		elif roll < rates.core + rates.seed:
			result.append({"kind": "seed", "id": index * 2 + rng.randi() % 2})
		else:
			result.append({"kind": "gold", "count": roundi(Data.enemy_gold(Alchemy.scene_depth(index, scene, Alchemy.STAGES)) * 6.0)})
	# The torn scroll is an extra item, it does not take the place of the other three.
	if Legacy.scroll_rate(index, scene) > 0:
		scroll_wait += 1
		if rng.randf() * 100.0 < Legacy.scroll_rate(index, scene) or scroll_wait >= Legacy.SCROLL_PITY:
			scroll_wait = 0
			result.append({"kind": "scroll", "id": 0})
	return result


func gain_loot(loot: Dictionary) -> void:
	var id := int(loot.get("id", 0))
	match str(loot.kind):
		"recipe":
			recipes[id] = true
			notice.emit(Loc.t("NOTICE_RECIPE") % Loc.t(Alchemy.PILLS[id].name))
		"core":
			cores[id] += int(loot.get("count", 1))
		"seed":
			seeds[id] += 1
		"scroll":
			scrolls += int(loot.get("count", 1))
		"marrow":
			marrow += int(loot.count)
		"dust":
			dust += int(loot.count)
			_auto_rank()
		"essence":
			essence += int(loot.count)
		"trophy":
			gain_trophy(str(loot.trophy), int(loot.count))
		"gold":
			add_gold(float(loot.count))
		"relic":
			find_relic(str(loot.relic))
		"egg":
			_gain_egg(id, str(loot.get("gift", "")))
	changed.emit()


# --- The Stele and treasures ------------------------------------------------

func relic_level(id: String) -> int:
	return int(relics.get(id, {}).get("level", Relics.Level.VEILED))


## How much is known of every treasure, in rank order.
func relic_levels() -> Array[int]:
	var result: Array[int] = []
	for relic in Relics.RELICS:
		result.append(relic_level(relic.id))
	return result


## Time for the Stele to descend: on the desert or farther along the main road and never seen it.
func stele_due() -> bool:
	return not stele and on_road() and night >= Relics.FALL_NIGHT


## The Stele has just descended. Players who are already farther on see at once the clues they should have had.
func raise_stele() -> void:
	if stele:
		return
	stele = true
	stele_news[""] = Relics.Level.VEILED
	notice.emit(Loc.t("NOTICE_STELE"))
	_reveal_clues()
	changed.emit()


## The Stele shows the clues of treasures whose scene the player has reached.
func _reveal_clues() -> void:
	if not stele:
		return
	for index in Relics.RELICS.size():
		var relic := Relics.RELICS[index]
		if relic.has("clue_night") and relic_level(relic.id) == Relics.Level.VEILED and best_depth >= Data.depth(int(relic.clue_night), 1):
			_learn_relic(relic.id, Relics.Level.CLUE, "")
			notice.emit(Loc.t("NOTICE_RELIC_CLUE") % (index + 1))


func _learn_relic(id: String, level: int, by: String) -> void:
	if not stele_news.has(id):
		stele_news[id] = relic_level(id)
	relics[id] = {"level": level, "by": by}


## The treasure held by the boss just killed, to add to the Treasure Box. Guaranteed on the first kill after the Stele descends.
func relic_loot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if stele and on_road():
		for relic in Relics.RELICS:
			if int(relic.get("night", 0)) == night and relic_level(relic.id) < Relics.Level.FOUND:
				result.append({"kind": "relic", "relic": relic.id})
	return result


## Find a treasure. The strongest team member gets their name carved on the Stele.
func find_relic(id: String) -> void:
	var index := Relics.find(id)
	if index < 0 or Relics.is_sealed(index) or relic_level(id) == Relics.Level.FOUND:
		return
	var best := team[0]
	for i in team:
		if hero_power(i) > hero_power(best):
			best = i
	_learn_relic(id, Relics.Level.FOUND, Data.HEROES[best].id)
	if settings.auto_equip:
		# Anyone in the team with empty hands carries it right away, the finder first.
		for i: int in [best] + team:
			if heroes[i].relic == "" and relic_holder(id) < 0:
				heroes[i].relic = id
	notice.emit(Loc.t("NOTICE_RELIC_FOUND") % Relics.title(index))


## The hero carrying this treasure, -1 if nobody.
func relic_holder(id: String) -> int:
	return heroes.find_custom(func(hero: Dictionary) -> bool: return hero.relic == id) if id != "" else -1


## Give a hero a found treasure to carry, "" takes it off. If someone else is carrying it, the two swap.
func carry_relic(index: int, id: String) -> bool:
	if id != "" and relic_level(id) < Relics.Level.FOUND:
		return false
	var holder := relic_holder(id)
	if holder >= 0:
		heroes[holder].relic = heroes[index].relic
	heroes[index].relic = id
	changed.emit()
	return true


## The player opened the Stele: return what is new and mark it as read.
func read_stele_news() -> Dictionary:
	var news := stele_news
	stele_news = {}
	return news


func _load_relics(data: Dictionary) -> void:
	stele = data.get("stele", false) == true
	relics = {}
	stele_news = {}
	if not stele:
		return
	var saved: Variant = data.get("relics")
	if saved is Dictionary:
		for id: Variant in saved:
			var index := Relics.find(str(id))
			var entry: Variant = saved[id]
			if index < 0 or Relics.is_sealed(index) or not entry is Dictionary or not entry.get("level") is float:
				continue
			var level := clampi(int(entry.level), Relics.Level.VEILED, Relics.Level.FOUND)
			var by := str(entry.get("by", ""))
			if not Data.HEROES.any(func(hero: Dictionary) -> bool: return hero.id == by):
				by = ""
			if level > Relics.Level.VEILED:
				relics[str(id)] = {"level": level, "by": by if level == Relics.Level.FOUND else ""}
	var news: Variant = data.get("stele_news")
	if news is Dictionary:
		for id: Variant in news:
			if (str(id) == "" or relics.has(str(id))) and news[id] is float:
				stele_news[str(id)] = clampi(int(news[id]), Relics.Level.VEILED, Relics.Level.FOUND)
	# A treasure whose way of being found was added after this save shows its clue right away.
	_reveal_clues()
	var saved_heroes: Array = data.heroes
	for i in mini(heroes.size(), saved_heroes.size()):
		var id := str(saved_heroes[i].get("relic", ""))
		if relic_level(id) == Relics.Level.FOUND and relic_holder(id) < 0:
			heroes[i].relic = id


# --- Herb Garden and alchemy ------------------------------------------------

func plant(plot: int, herb: int) -> bool:
	if plot < 0 or plot >= garden.size() or not garden[plot].is_empty() or seeds[herb] <= 0:
		return false
	seeds[herb] -= 1
	garden[plot] = {"id": herb, "at": int(clock.call())}
	changed.emit()
	return true


func empty_plot() -> int:
	for i in garden.size():
		if garden[i].is_empty():
			return i
	return -1


## Current age of the plant in the plot, in years.
func plot_years(plot: int) -> int:
	if garden[plot].is_empty():
		return 0
	return mini(floori(_growth(plot, float(clock.call()))), Alchemy.MAX_YEARS)


## Years of the plant in the plot at time `now`, fraction included.
func _growth(plot: int, now: float) -> float:
	var minutes := maxf(0.0, now - float(garden[plot].at)) / 60.0
	return float(garden[plot].get("years", 0.0)) + minutes * Alchemy.field_speed(field_level)


## Current cost of upgrading the Spirit Field: {core, cores, gold}, {} means maxed out.
## The spirit stone part never exceeds what the purse holds: those who train little can still upgrade, paying one full purse.
func field_cost() -> Dictionary:
	var cost := Alchemy.field_cost(field_level)
	if not cost.is_empty():
		cost.gold = minf(float(cost.gold), purse())
	return cost


func can_upgrade_field() -> bool:
	var cost := field_cost()
	return not cost.is_empty() and cores[cost.core] >= int(cost.cores) and gold >= float(cost.gold)


## Upgrade the Spirit Field by one level. Growing plants keep the age they have, and from now grow at the new rate.
func upgrade_field() -> bool:
	if not can_upgrade_field():
		return false
	var cost := field_cost()
	cores[cost.core] -= int(cost.cores)
	gold -= float(cost.gold)
	var now := int(clock.call())
	for plot in garden.size():
		if not garden[plot].is_empty():
			garden[plot].years = _growth(plot, now)
			garden[plot].at = now
	field_level += 1
	notice.emit(Loc.t("NOTICE_FIELD") % field_level)
	changed.emit()
	return true


## The storage of one kind of mergeable ingredient.
func _stock(kind: String) -> Array[int]:
	return seeds if kind == "seed" else cores


## The most times it can be merged. You need the recipe for the higher tier before merging up to it.
func merge_times(loot: Dictionary) -> int:
	var result := Alchemy.merge_result(loot)
	if result.is_empty() or not recipes[result.tier]:
		return 0
	@warning_ignore("integer_division")
	return _stock(loot.kind)[loot.id] / Alchemy.MERGE_COUNT


## Merge seeds or demon cores into the tier above `times` times.
func merge_goods(loot: Dictionary, times := 1) -> bool:
	if times < 1 or times > merge_times(loot):
		return false
	var result := Alchemy.merge_result(loot)
	var stock := _stock(loot.kind)
	stock[loot.id] -= times * Alchemy.MERGE_COUNT
	stock[result.id] += times
	notice.emit(Loc.t("NOTICE_GOODS_MERGED") % [Alchemy.describe(result).name, times])
	changed.emit()
	return true


## Swap a main-ingredient seed for a secondary-ingredient seed of the same tier, or the reverse.
func swap_seed(herb: int) -> bool:
	if seeds[herb] < Alchemy.SWAP_COUNT:
		return false
	var other := Alchemy.other_herb(herb)
	seeds[herb] -= Alchemy.SWAP_COUNT
	seeds[other] += 1
	notice.emit(Loc.t("NOTICE_SWAPPED") % Alchemy.describe({"kind": "seed", "id": other}).name)
	changed.emit()
	return true


## Harvest any time from 1 year up.
func harvest(plot: int) -> bool:
	var years := plot_years(plot)
	if years < 1:
		return false
	var herb := int(garden[plot].id)
	garden[plot] = {}
	herbs.append({"id": herb, "years": years})
	notice.emit(Loc.t("NOTICE_HARVEST") % [Loc.t(Alchemy.HERBS[herb].name), years])
	changed.emit()
	return true


## Age of the oldest plant of this kind in the bag, 0 if there is none.
func best_years(herb: int) -> int:
	var best := 0
	for entry in herbs:
		if int(entry.id) == herb:
			best = maxi(best, int(entry.years))
	return best


## Sell one item from the ingredient or pill compartment: {kind, id}, plus years for herbs.
func sell_goods(loot: Dictionary) -> bool:
	var id := int(loot.id)
	match str(loot.kind):
		"herb":
			var at := herbs.find_custom(func(herb: Dictionary) -> bool: return int(herb.id) == id and int(herb.years) == int(loot.years))
			if at < 0:
				return false
			herbs.remove_at(at)
		"pill":
			if pills[id] <= 0:
				return false
			pills[id] -= 1
		_:
			return false
	var price := Alchemy.sell_price(loot)
	gold += price
	notice.emit(Loc.t("NOTICE_SOLD") % [Alchemy.describe(loot).name, Data.fmt(price)])
	changed.emit()
	return true


## What all the herbs of one kind in the bag are worth: {count, total}.
func herb_worth(id: int) -> Dictionary:
	var result := {"count": 0, "total": 0}
	for herb in herbs:
		if int(herb.id) == id:
			result.count += 1
			result.total += Alchemy.sell_price({"kind": "herb", "id": id, "years": herb.years})
	return result


## Sell all herbs of one kind, of every age.
func sell_herbs(id: int) -> bool:
	var worth := herb_worth(id)
	if worth.count == 0:
		return false
	herbs.assign(herbs.filter(func(herb: Dictionary) -> bool: return int(herb.id) != id))
	gold += worth.total
	notice.emit(Loc.t("NOTICE_SOLD_HERBS") % [worth.count, Loc.t(Alchemy.HERBS[id].name), Data.fmt(worth.total)])
	changed.emit()
	return true


## Alchemy success chance (%): {base, age, luck, total}.
func brew_chance(pill: int) -> Dictionary:
	var age := 0.0
	for part in 2:
		var herb := pill * 2 + part
		age += clampf(float(best_years(herb)) / Alchemy.herb_need(herb) - 1.0, 0.0, 1.0) * Alchemy.AGE_BONUS / 2.0
	var base := int(Alchemy.PILLS[pill].chance)
	var luck := fails[pill] * Alchemy.FAIL_BONUS
	return {"base": base, "age": roundi(age), "luck": luck, "total": mini(100, base + roundi(age) + luck)}


func can_brew(pill: int) -> bool:
	return recipes[pill] and cores[pill] >= int(Alchemy.PILLS[pill].cores) \
		and best_years(pill * 2) >= Alchemy.herb_need(pill * 2) and best_years(pill * 2 + 1) >= Alchemy.herb_need(pill * 2 + 1)


## Brew one pill. Success or failure, the ingredients are used up. Uses the oldest plant of each kind.
func brew(pill: int) -> bool:
	if not can_brew(pill):
		return false
	var chance := int(brew_chance(pill).total)
	for part in 2:
		var herb := pill * 2 + part
		var years := best_years(herb)
		for i in herbs.size():
			if int(herbs[i].id) == herb and int(herbs[i].years) == years:
				herbs.remove_at(i)
				break
	cores[pill] -= int(Alchemy.PILLS[pill].cores)
	var ok := rng.randf() * 100.0 < chance
	if ok:
		pills[pill] += 1
		fails[pill] = 0
	else:
		fails[pill] += 1
	notice.emit(Loc.t("NOTICE_BREW_OK") % Loc.t(Alchemy.PILLS[pill].name) if ok else Loc.t("NOTICE_BREW_FAIL") % Alchemy.FAIL_BONUS)
	changed.emit()
	return ok


# --- Skill tree -------------------------------------------------------------

static func default_loadout(index: int) -> Array[String]:
	# The body cultivator's root move triggers on its own, it goes into no slot.
	var root: String = Data.HEROES[index].id
	return [root if Skills.is_active(root) else "", ""]


## Current rank of a slot. The root move starts with 1 rank.
func skill_rank(index: int, id: String) -> int:
	return int(heroes[index].skills.get(id, 0)) + (1 if id == Data.HEROES[index].id else 0)


func skill_points(index: int) -> int:
	return Skills.points(int(heroes[index].level))


func free_points(index: int) -> int:
	var spent := 0
	for id: String in heroes[index].skills:
		spent += int(heroes[index].skills[id])
	return skill_points(index) - spent


## Points already put into tiers lower than tier within one branch.
func branch_points(index: int, branch: int, tier: int) -> int:
	var total := 0
	for id: String in heroes[index].skills:
		var node := Skills.node(id)
		if node.branch == branch and node.tier < tier:
			total += int(heroes[index].skills[id])
	return total


func skill_open(index: int, id: String) -> bool:
	var node := Skills.node(id)
	return node.tier < 0 or branch_points(index, node.branch, node.tier) >= Skills.TIER_NEED[node.tier]


func can_learn(index: int, id: String) -> bool:
	return free_points(index) > 0 and skill_rank(index, id) < int(Skills.node(id).max) and skill_open(index, id)


## Add at most this many points to a slot. A newly learned active move goes into an empty slot on its own if there is one.
func learn(index: int, id: String, count := 1) -> bool:
	var hero := heroes[index]
	var learned := false
	while count > 0 and can_learn(index, id):
		hero.skills[id] = int(hero.skills.get(id, 0)) + 1
		count -= 1
		learned = true
	if not learned:
		return false
	if Skills.is_active(id) and not id in hero.loadout and "" in hero.loadout:
		hero.loadout[hero.loadout.find("")] = id
	changed.emit()
	return true


## 1 point can be withdrawn if the slots in later tiers still meet their unlock requirement.
func can_forget(index: int, id: String) -> bool:
	var ranks: Dictionary = heroes[index].skills
	if int(ranks.get(id, 0)) <= 0:
		return false
	ranks[id] -= 1
	var ok := _tree_valid(index)
	ranks[id] += 1
	return ok


func forget(index: int, id: String) -> bool:
	if not can_forget(index, id):
		return false
	var hero := heroes[index]
	hero.skills[id] -= 1
	if hero.skills[id] == 0:
		hero.skills.erase(id)
	if skill_rank(index, id) == 0 and id in hero.loadout:
		hero.loadout[hero.loadout.find(id)] = ""
	changed.emit()
	return true


## Wipe all points, free. Only the root move remains.
func reset_skills(index: int) -> void:
	heroes[index].skills = {}
	heroes[index].loadout = default_loadout(index)
	changed.emit()


## Put a learned active skill into a slot; if it is in the other slot, the two slots swap. "" empties the slot.
func set_loadout(index: int, slot: int, id: String) -> bool:
	var loadout: Array[String] = heroes[index].loadout
	if id != "":
		if not Skills.is_active(id) or skill_rank(index, id) == 0:
			return false
		var other := loadout.find(id)
		if other >= 0:
			loadout[other] = loadout[slot]
	loadout[slot] = id
	changed.emit()
	return true


func _tree_valid(index: int) -> bool:
	for id: String in heroes[index].skills:
		if int(heroes[index].skills[id]) > 0 and not skill_open(index, id):
			return false
	return free_points(index) >= 0


## Sum of the passive stats from the skill tree.
func hero_mods(index: int) -> Dictionary:
	var mods := {}
	var root: String = Data.HEROES[index].id
	if not Skills.is_active(root):
		# The root move always has one rank, even with no points put in.
		for stat: String in Skills.node(root).v:
			mods[stat] = Skills.value(root, stat, skill_rank(index, root))
	for id: String in heroes[index].skills:
		if id == root or Skills.is_active(id):
			continue
		var rank := int(heroes[index].skills[id])
		for stat: String in Skills.node(id).v:
			mods[stat] = float(mods.get(stat, 0.0)) + Skills.value(id, stat, rank)
	return mods


## Read the skill tree from the save file. If the tree is no longer valid (rules have changed), refund all points.
func _load_skills(index: int, saved: Dictionary) -> void:
	var hero := heroes[index]
	var kind: String = Data.HEROES[index].id
	var ranks: Variant = saved.get("skills")
	if ranks is Dictionary:
		for id: Variant in ranks:
			var node: Dictionary = Skills.nodes(kind).get(str(id), {})
			if node.is_empty() or not (ranks[id] is float or ranks[id] is int):
				continue
			var rank := clampi(int(ranks[id]), 0, int(node.max) - (1 if id == kind else 0))
			if rank > 0:
				hero.skills[str(id)] = rank
		if not _tree_valid(index):
			# Refund all points and equip the root move, so nobody goes into battle empty-handed.
			hero.skills = {}
			return
	var loadout: Variant = saved.get("loadout")
	if loadout is Array and loadout.size() == Skills.SLOTS:
		for slot in Skills.SLOTS:
			var id := str(loadout[slot])
			var known: bool = Skills.nodes(kind).has(id) and Skills.is_active(id) and skill_rank(index, id) > 0
			hero.loadout[slot] = id if known else ""
		if hero.loadout[0] == hero.loadout[1]:
			hero.loadout[1] = ""


# --- Ultimates and the Grounds of Inheritance -------------------------------

## The Ultimate part of a new hero.
## ults: {id: layer} learned. ult: the Ultimate carried, "" is none.
## trial: the unfinished trial {id, step (1 to 3), wit, boon, tries}. insight: enlightenment in progress {id, until (unix time)}.
static func _no_legacy() -> Dictionary:
	return {"ults": {}, "ult": "", "trial": {}, "insight": {}}


## Those who are fighting: the whole team, or just one hero while in the Grounds of Inheritance.
func fighters() -> Array[int]:
	if trial_hero < 0:
		return team
	var alone: Array[int] = [trial_hero]
	return alone


## Whether the realm is high enough to read the Ultimate.
func legacy_revealed(index: int) -> bool:
	return int(heroes[index].realm) >= Legacy.REALM


func ult_rank(index: int, id: String) -> int:
	return int(heroes[index].ults.get(id, 0))


## Number of torn scrolls needed to open this hero's next Inheritance.
func trial_cost(index: int) -> int:
	return Legacy.FIRST_COST if heroes[index].ults.is_empty() else Legacy.NEXT_COST


## The conditions for opening an Inheritance: {text, done}. No skill branch is required.
func trial_needs(index: int) -> Array[Dictionary]:
	var cost := trial_cost(index)
	return [
		{"text": Loc.t("UI_ULT_NEED_REALM") % Loc.t(Data.REALMS[Legacy.REALM]), "done": legacy_revealed(index)},
		{"text": Loc.t("UI_ULT_NEED_SCROLL") % [scrolls, cost], "done": scrolls >= cost},
	]


## Entering anew requires meeting the conditions; an unfinished trial can be re-entered any time at no extra cost.
func can_enter_trial(index: int, id: String) -> bool:
	var hero := heroes[index]
	if not Legacy.is_known(id) or Legacy.info(id).kind != Data.HEROES[index].id or hero.ults.has(id) or not hero.insight.is_empty():
		return false
	if not hero.trial.is_empty():
		return hero.trial.id == id
	return trial_needs(index).all(func(need: Dictionary) -> bool: return need.done)


func enter_trial(index: int, id: String) -> bool:
	if not can_enter_trial(index, id):
		return false
	var hero := heroes[index]
	if hero.trial.is_empty():
		scrolls -= trial_cost(index)
		hero.trial = {"id": id, "step": 1, "wit": 0, "boon": "", "tries": 0}
	secret = -1
	tower = 0
	stage = 1
	trial_hero = index
	changed.emit()
	return true


## Leave the Grounds of Inheritance, keeping the unfinished trial as is.
func leave_trial() -> void:
	if trial_hero < 0:
		return
	trial_hero = -1
	stage = 1
	changed.emit()


## Passed one trial, move to the next.
func pass_trial(wit: int, boon: String) -> void:
	var trial: Dictionary = heroes[trial_hero].trial
	trial.step = int(trial.step) + 1
	trial.wit = wit
	trial.boon = boon
	changed.emit()


## Defeated the founding master's remnant soul: leave the place and begin enlightenment.
func finish_trial() -> void:
	var hero := heroes[trial_hero]
	var minutes := Legacy.insight_minutes(int(hero.trial.wit))
	hero.insight = {"id": hero.trial.id, "until": int(clock.call()) + minutes * 60}
	hero.trial = {}
	notice.emit(Loc.t("NOTICE_TRIAL_DONE") % [Loc.t(Data.HEROES[trial_hero].name), minutes])
	leave_trial()


## Seconds of enlightenment left.
func insight_left(index: int) -> int:
	var insight: Dictionary = heroes[index].insight
	return 0 if insight.is_empty() else maxi(0, int(insight.until) - int(clock.call()))


## Whoever has finished enlightenment learns the Ultimate. If carrying no Ultimate, carries it right away.
## Returns the heroes who just learned one.
func settle_insights() -> Array[int]:
	var done: Array[int] = []
	for i in heroes.size():
		var hero := heroes[i]
		if hero.insight.is_empty() or insight_left(i) > 0:
			continue
		var id: String = hero.insight.id
		hero.insight = {}
		hero.ults[id] = 1
		if hero.ult == "":
			hero.ult = id
		notice.emit(Loc.t("NOTICE_ULT_LEARNED") % [Loc.t(Data.HEROES[i].name), Loc.t(Legacy.info(id).name)])
		done.append(i)
	if not done.is_empty():
		changed.emit()
	return done


## Choose the Ultimate to carry, "" removes it. A battle in progress changes only from the next stage (battle_sim.gd).
func set_ult(index: int, id: String) -> bool:
	if id != "" and ult_rank(index, id) == 0:
		return false
	heroes[index].ult = id
	changed.emit()
	return true


## What is needed to reach the next layer: {cost, realm}. {} is maxed out or not learned.
func ult_upgrade(index: int, id: String) -> Dictionary:
	var rank := ult_rank(index, id)
	if rank == 0 or rank >= Legacy.MAX_RANK:
		return {}
	return {"cost": Legacy.RANK_COSTS[rank - 1], "realm": Legacy.REALM + rank}


func can_upgrade_ult(index: int, id: String) -> bool:
	var need := ult_upgrade(index, id)
	return not need.is_empty() and scrolls >= int(need.cost) and int(heroes[index].realm) >= int(need.realm)


func upgrade_ult(index: int, id: String) -> bool:
	if not can_upgrade_ult(index, id):
		return false
	scrolls -= int(ult_upgrade(index, id).cost)
	heroes[index].ults[id] = ult_rank(index, id) + 1
	changed.emit()
	return true


## This hero has something to do with Ultimates right now: enter an Inheritance or raise a layer.
func legacy_waiting(index: int) -> bool:
	return Legacy.ULTIMATES[Data.HEROES[index].id].any(func(ult: Dictionary) -> bool: return can_enter_trial(index, ult.id) or can_upgrade_ult(index, ult.id))


func _load_legacy(index: int, saved: Dictionary) -> void:
	var hero := heroes[index]
	var kind: String = Data.HEROES[index].id
	var mine := func(id: Variant) -> bool: return id is String and Legacy.is_known(id) and Legacy.info(id).kind == kind
	var ranks: Variant = saved.get("ults")
	if ranks is Dictionary:
		for id: Variant in ranks:
			if mine.call(id) and ranks[id] is float and ranks[id] >= 1.0:
				hero.ults[id] = clampi(int(ranks[id]), 1, Legacy.MAX_RANK)
	var held: Variant = saved.get("ult")
	if held is String and hero.ults.has(held):
		hero.ult = held
	var insight: Variant = saved.get("insight")
	if insight is Dictionary and mine.call(insight.get("id")) and not hero.ults.has(insight.id) and insight.get("until") is float:
		# Even if the computer clock is set back, the wait is never longer than one enlightenment.
		hero.insight = {"id": insight.id, "until": mini(int(insight.until), int(clock.call()) + Legacy.INSIGHT_MINUTES * 60)}
	var trial: Variant = saved.get("trial")
	if hero.insight.is_empty() and trial is Dictionary and mine.call(trial.get("id")) and not hero.ults.has(trial.id):
		var numbers := _numbers([trial.get("step"), trial.get("wit"), trial.get("tries")], 3)
		var boon := str(trial.get("boon", ""))
		hero.trial = {"id": trial.id, "step": clampi(numbers[0], 1, 3), "wit": mini(numbers[1], 9), "boon": boon if Legacy.BOONS.has(boon) else "", "tries": numbers[2]}


# --- Team lineup ------------------------------------------------------------

## The heroes who are resting.
func bench() -> Array[int]:
	var result: Array[int] = []
	for i in heroes.size():
		if not i in team:
			result.append(i)
	return result


## Put a resting hero into this slot: replaces the hero standing there, or fills an empty slot.
func put_in_team(slot: int, index: int) -> bool:
	if slot < 0 or slot >= Data.TEAM_MAX or not index in bench():
		return false
	if slot < team.size():
		if settings.auto_equip:
			_hand_over(team[slot], index)
		team[slot] = index
	else:
		team.append(index)
	_keep_owner()
	_check_secret()
	changed.emit()
	return true


## Whoever leaves the team gives their items to the newcomer, for the slots the newcomer has empty.
func _hand_over(from: int, to: int) -> void:
	for slot in Trophies.SLOTS:
		if heroes[to].worn[slot] == "":
			heroes[to].worn[slot] = heroes[from].worn[slot]
			heroes[from].worn[slot] = ""
	_worn_before = []


## Rest a hero. The team always keeps at least one.
func drop_from_team(slot: int) -> bool:
	if slot < 0 or slot >= team.size() or team.size() <= 1:
		return false
	team.remove_at(slot)
	_keep_owner()
	changed.emit()
	return true


# --- Spirit pets ------------------------------------------------------------

## The egg held by the boss just killed, to add to the Treasure Box.
func egg_loot() -> Array[Dictionary]:
	if not on_road():
		return []
	if not "first" in egg_gifts:
		if night == Companions.FIRST_NIGHT:
			return [{"kind": "egg", "id": Companions.FIRST_KIND, "gift": "first"}]
		return []
	var chapter := Data.chapter(night)
	if chapter > Companions.SPECIES.size():
		return []
	var great := int(night % Data.SCENES_PER_CHAPTER == 0)
	if great == 1 and not str(chapter) in egg_gifts:
		return [{"kind": "egg", "id": chapter - 1, "gift": str(chapter)}]
	if eggs.size() + ready_eggs.size() >= Companions.EGG_SLOTS:
		return []
	egg_wait[great] += 1
	if rng.randf() * 100.0 >= Companions.EGG_RATES[great] and egg_wait[great] < Companions.EGG_PITIES[great]:
		return []
	egg_wait[great] = 0
	return [{"kind": "egg", "id": chapter - 1}]


func _gain_egg(kind: int, gift := "") -> void:
	if gift != "":
		if gift in egg_gifts:
			return
		egg_gifts.append(gift)
	eggs.append(kind)
	tend_nest()
	notice.emit(Loc.t("NOTICE_EGG") % Loc.t(Companions.SPECIES[kind].name))


## Unlocked chapters whose great boss still holds its promised egg.
func egg_chapters() -> Array[int]:
	var result: Array[int] = []
	if "first" in egg_gifts:
		for chapter in range(1, Companions.SPECIES.size() + 1):
			if is_open(chapter * Data.SCENES_PER_CHAPTER) and not str(chapter) in egg_gifts:
				result.append(chapter)
	return result


## Moves finished eggs out of the nest and lays the next ones, also for the time the game was closed.
func tend_nest() -> void:
	var from := float(clock.call())
	var moved := false
	while true:
		if nest.is_empty():
			if eggs.is_empty():
				break
			var first := hatched == 0 and ready_eggs.is_empty()
			nest = {"kind": eggs.pop_front(), "at": int(from), "warmth": 0, "time": Companions.FIRST_HATCH_TIME if first else Companions.HATCH_TIME}
			moved = true
		if hatch_left() > 0.0:
			break
		from = float(nest.at) + float(nest.time)
		ready_eggs.append({"kind": nest.kind, "warmth": nest.warmth})
		nest = {}
		moved = true
	if moved:
		changed.emit()


## Choose which waiting egg goes into the nest next.
func hurry_egg(slot: int) -> bool:
	if slot <= 0 or slot >= eggs.size():
		return false
	eggs.push_front(eggs.pop_at(slot))
	changed.emit()
	return true


## The egg the player is looking at: one waiting to be welcomed, else the one in the nest, {} if there is none.
func shown_egg() -> Dictionary:
	return nest if ready_eggs.is_empty() else ready_eggs[0]


## Seconds until the egg in the nest hatches.
func hatch_left() -> float:
	if nest.is_empty():
		return 0.0
	return clampf(float(nest.time) - (float(clock.call()) - float(nest.at)), 0.0, float(nest.time))


func can_hatch() -> bool:
	return not ready_eggs.is_empty() and companions.size() < Companions.PEN_SIZE


## Whether the pen has something to do right now: a pet wants to come out, or every pet is resting.
func pen_waiting() -> bool:
	return can_hatch() or (mate_pick < 0 and not companions.is_empty())


## Herbs in the bag mature enough for alchemy, as indices into herbs, the cheapest first.
func ripe_herbs() -> Array[int]:
	var ripe: Array[int] = []
	for i in herbs.size():
		if int(herbs[i].years) >= Alchemy.herb_need(int(herbs[i].id)):
			ripe.append(i)
	var price := func(i: int) -> int: return Alchemy.sell_price({"kind": "herb", "id": herbs[i].id, "years": herbs[i].years})
	ripe.sort_custom(func(a: int, b: int) -> bool: return price.call(a) < price.call(b))
	return ripe


## The herbs a pet or an egg would use up: the cheapest mature ones, [] if there are not enough.
func spare_herbs(count: int) -> Array[int]:
	var ripe := ripe_herbs()
	if ripe.size() < count:
		ripe.clear()
	return ripe.slice(0, count)


func _use_herbs(picks: Array[int]) -> void:
	picks.sort()
	picks.reverse()
	for i in picks:
		herbs.remove_at(i)


func can_warm() -> bool:
	var egg := shown_egg()
	return not egg.is_empty() and int(egg.warmth) < Companions.WARM_MAX and not spare_herbs(1).is_empty()


## Add a mature herb to the shown egg for better aptitudes, any time before the pet comes out.
func warm_egg() -> bool:
	if not can_warm():
		return false
	_use_herbs(spare_herbs(1))
	shown_egg().warmth += 1
	changed.emit()
	return true


## Welcome the pet out of the oldest finished egg. Returns its index in companions, -1 if there is none or no room.
func hatch() -> int:
	if not can_hatch():
		return -1
	var egg: Dictionary = ready_eggs.pop_front()
	var apt: Array[int] = []
	for line in Companions.LINES.size():
		apt.append(Companions.roll_grade(rng, int(egg.warmth)))
	companions.append(Companions.newborn(int(egg.kind), apt, Companions.roll_blood(rng)))
	hatched += 1
	if mate_pick < 0 and settings.auto_equip:
		# Like a found treasure, the first pet goes along right away.
		mate_pick = companions.size() - 1
		mate_owner = _best_owner()
	var blood: Companions.Blood = companions[-1].blood
	var title := Loc.t(Companions.SPECIES[companions[-1].kind].name)
	notice.emit(Loc.t("NOTICE_HATCH") % title if blood == Companions.Blood.NONE else Loc.t("NOTICE_HATCH_BLOOD") % [title, Loc.t(Companions.BLOODS[blood])])
	changed.emit()
	return companions.size() - 1


## Tier of the demon core a pet eats next: always the lowest one owned, -1 if there is none.
func food_core() -> int:
	return cores.find_custom(func(count: int) -> bool: return count > 0)


func at_form_cap(index: int) -> bool:
	return int(companions[index].level) >= Companions.CAPS[companions[index].form]


## Whether a pet has the experience for its next level and there is a demon core to feed it.
func can_feed(index: int) -> bool:
	return food_core() >= 0 and Companions.levels_ready(companions[index]) > 0


## Feed one demon core to a pet with a full bar of experience: one level.
func feed(index: int) -> bool:
	if not can_feed(index):
		return false
	companions[index].kills = maxf(0.0, companions[index].kills - Companions.kills_need(companions[index].level))
	_eat(companions[index])
	companions[index].level += 1
	changed.emit()
	return true


## Spends one demon core of the lowest tier on a pet and remembers it for the refund.
func _eat(pet: Dictionary) -> void:
	var core := food_core()
	cores[core] -= 1
	if pet.eaten.size() < cores.size():
		pet.eaten.resize(cores.size())
	pet.eaten[core] += 1


## Enemies defeated count as experience for the pet in battle; those at home learn nothing. It never levels up by itself.
func add_pet_kills(count: float) -> void:
	if fielded.is_empty():
		return
	var pet: Dictionary = fielded.pet
	var before := Companions.levels_ready(pet)
	pet.kills = maxf(pet.kills, minf(pet.kills + count * (1.0 + mate_aura("moclinh")), Companions.kills_room(pet)))
	if Companions.levels_ready(pet) != before:
		changed.emit()


func core_count() -> int:
	return cores.reduce(func(sum: int, count: int) -> int: return sum + count, 0)


## Whether the road has gone far enough for this pet's next form.
func form_open(index: int) -> bool:
	var next := int(companions[index].form) + 1
	return next < Companions.FORMS.size() and best_depth >= Data.depth(Companions.form_night(next), 1)


func can_evolve(index: int) -> bool:
	return at_form_cap(index) and form_open(index) and core_count() >= Companions.EVOLVE_CORES and not spare_herbs(Companions.EVOLVE_HERBS).is_empty()


## Take the next form. It never fails.
func evolve(index: int) -> bool:
	if not can_evolve(index):
		return false
	_use_herbs(spare_herbs(Companions.EVOLVE_HERBS))
	var pet := companions[index]
	for i in Companions.EVOLVE_CORES:
		_eat(pet)
	pet.form += 1
	pet.level += 1
	notice.emit(Loc.t("NOTICE_EVOLVE") % [Loc.t(Companions.SPECIES[pet.kind].name), Loc.t(Companions.FORMS[pet.form])])
	changed.emit()
	return true


## Pick one of the two talents of the last form; a Rare pet has both. The first choice works at once, a change from the next scene.
func set_talent(index: int, which: int) -> bool:
	var pet := companions[index]
	if int(pet.form) < Companions.FORMS.size() - 1 or which < 0 or which > 1 or Companions.is_rare(pet):
		return false
	pet.talent = which
	if not fielded.is_empty() and is_same(fielded.pet, pet) and fielded.talent < 0:
		fielded.talent = which
	changed.emit()
	return true


func can_wash(index: int, line: int) -> bool:
	return marrow >= Companions.WASH_COST and int(companions[index].apt[line]) < Companions.GRADES.size() - 1


## Re-roll one aptitude. Only a better grade replaces the old one, so a wash never makes a pet worse.
## Returns the grade rolled, -1 if it cannot be washed.
func wash(index: int, line: int) -> int:
	if not can_wash(index, line):
		return -1
	marrow -= Companions.WASH_COST
	var pet := companions[index]
	var old := int(pet.apt[line])
	var grade := Companions.roll_grade(rng)
	pet.miss[line] += 1
	if grade <= old and int(pet.miss[line]) >= Companions.WASH_PITY:
		grade = old + 1
	if grade > old:
		pet.apt[line] = grade
		pet.miss[line] = 0
	changed.emit()
	return grade


## Send a pet along with a hero of the team, from the next scene. The team brings only one pet.
func set_mate(index: int, owner: int) -> bool:
	if index < 0 or index >= companions.size() or not owner in team:
		return false
	mate_pick = index
	mate_owner = owner
	changed.emit()
	return true


## Leave every pet at home, from the next scene.
func rest_mate() -> void:
	mate_pick = -1
	mate_owner = -1
	changed.emit()


## The strongest member of the team. Passing Leaf is wasted on Tie Gu, who has no cooldowns, so Mulin avoids them.
func _best_owner() -> int:
	var mulin: bool = Companions.SPECIES[companions[mate_pick].kind].id == "moclinh"
	var able := team.filter(func(i: int) -> bool: return not mulin or Data.HEROES[i].id != "quyen")
	var best: int = team[0] if able.is_empty() else able[0]
	for i in able:
		if hero_stats(i).atk > hero_stats(best).atk:
			best = i
	return best


## The owner left the team: the pet follows someone who is still there, right away.
func _keep_owner() -> void:
	if mate_pick >= 0 and not mate_owner in team:
		mate_owner = _best_owner()
	if not fielded.is_empty() and not fielded.owner in team:
		fielded.owner = mate_owner if mate_pick >= 0 else team[0]


## Put the picked pet in battle. Nobody else may enter the Grounds of Inheritance, pets included.
func field_mate() -> void:
	fielded = {}
	_keep_owner()
	if mate_pick >= 0 and trial_hero < 0:
		fielded = {"pet": companions[mate_pick], "owner": mate_owner, "talent": companions[mate_pick].talent}


## Passive of the pet in battle as a fraction, 0 if it is not of this species.
func mate_aura(species: String) -> float:
	if fielded.is_empty() or Companions.SPECIES[fielded.pet.kind].id != species:
		return 0.0
	return Companions.aura(fielded.pet) / 100.0


## Demon cores a pet leaves behind when set free, by tier. What is kept back is taken from the lowest tiers.
func refund(index: int) -> Array[int]:
	var back: Array[int] = companions[index].eaten.duplicate()
	var total: int = back.reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	var lost := total - int(total * Companions.CORE_REFUND)
	for i in back.size():
		var part := mini(lost, back[i])
		back[i] -= part
		lost -= part
	return back


## Return a pet to the wild for good. Returns the marrow it leaves behind. The pet going with the team cannot leave.
func release(index: int) -> int:
	if index < 0 or index >= companions.size() or index == mate_pick:
		return 0
	var pet := companions[index]
	var gain := Companions.worth(pet)
	var back := refund(index)
	for i in back.size():
		cores[i] += back[i]
	companions.remove_at(index)
	if mate_pick > index:
		mate_pick -= 1
	marrow += gain
	notice.emit(Loc.t("NOTICE_RELEASE") % [Loc.t(Companions.SPECIES[pet.kind].name), gain, back.reduce(func(sum: int, count: int) -> int: return sum + count, 0)])
	changed.emit()
	return gain


func _load_companions(data: Dictionary) -> void:
	eggs.clear()
	nest = {}
	ready_eggs.clear()
	companions.clear()
	mate_pick = -1
	mate_owner = -1
	fielded = {}
	egg_gifts.clear()
	marrow = _numbers([data.get("marrow")], 1)[0]
	egg_wait = _numbers(data.get("egg_wait"), Companions.EGG_RATES.size())
	hatched = _numbers([data.get("hatched")], 1)[0]
	if not data.has("egg_gifts"):
		# A save from before pets: hand over the eggs promised along the road already travelled.
		if best_depth >= Data.depth(Companions.FIRST_NIGHT + 1, 1):
			egg_gifts.append("first")
			eggs.append(Companions.FIRST_KIND)
			for chapter in range(1, Companions.SPECIES.size() + 1):
				if best_depth >= Data.depth(chapter * Data.SCENES_PER_CHAPTER + 1, 1):
					egg_gifts.append(str(chapter))
					eggs.append(chapter - 1)
		tend_nest()
		return
	for raw: Variant in _list(data.egg_gifts):
		if not str(raw) in egg_gifts:
			egg_gifts.append(str(raw))
	for raw: Variant in _list(data.get("eggs")):
		if Companions.find(str(raw)) >= 0:
			eggs.append(Companions.find(str(raw)))
	var saved_nest: Variant = data.get("nest")
	if saved_nest is Dictionary and Companions.find(str(saved_nest.get("kind", ""))) >= 0:
		nest = {
			"kind": Companions.find(str(saved_nest.kind)), "at": int(saved_nest.get("at", 0)),
			"warmth": clampi(int(saved_nest.get("warmth", 0)), 0, Companions.WARM_MAX),
			"time": clampi(int(saved_nest.get("time", 0)), 0, Companions.HATCH_TIME),
		}
	for raw: Variant in _list(data.get("ready_eggs")):
		if raw is Dictionary and Companions.find(str(raw.get("kind", ""))) >= 0:
			ready_eggs.append({"kind": Companions.find(str(raw.kind)), "warmth": clampi(int(raw.get("warmth", 0)), 0, Companions.WARM_MAX)})
	for raw: Variant in _list(data.get("companions")):
		if not raw is Dictionary or Companions.find(str(raw.get("kind", ""))) < 0 or companions.size() >= Companions.PEN_SIZE:
			continue
		var pet := Companions.newborn(Companions.find(str(raw.kind)), _numbers(raw.get("apt"), Companions.LINES.size()))
		for line in pet.apt.size():
			pet.apt[line] = mini(pet.apt[line], Companions.GRADES.size() - 1)
		pet.miss = _numbers(raw.get("miss"), Companions.LINES.size())
		pet.form = clampi(int(raw.get("form", 0)), 0, Companions.FORMS.size() - 1)
		pet.level = clampi(int(raw.get("level", 1)), 1 if pet.form == 0 else Companions.CAPS[pet.form - 1] + 1, Companions.CAPS[pet.form])
		pet.talent = clampi(int(raw.get("talent", -1)), -1, 1) if pet.form == Companions.FORMS.size() - 1 else -1
		pet.kills = clampf(float(raw.get("kills", 0.0)), 0.0, Companions.kills_room(pet))
		# Pets hatched before bloodlines and refunds existed: roll theirs now, and work out what they ate.
		pet.blood = clampi(int(raw.blood), 0, Companions.BLOODS.size() - 1) if raw.has("blood") else Companions.roll_blood(rng)
		pet.eaten = _numbers(raw.get("eaten"), cores.size())
		if not raw.has("eaten"):
			pet.eaten[0] = pet.level - 1 + pet.form * (Companions.EVOLVE_CORES - 1)
		companions.append(pet)
	var saved_mate: Variant = data.get("mate")
	if saved_mate is Dictionary:
		mate_pick = clampi(int(saved_mate.get("pet", -1)), -1, companions.size() - 1)
		mate_owner = Data.HEROES.find_custom(func(hero: Dictionary) -> bool: return hero.id == str(saved_mate.get("owner", "")))
	# The time away earns the passive too.
	field_mate()
	tend_nest()


static func _list(saved: Variant) -> Array:
	return saved if saved is Array else []


## Species are saved by name, so the list in Companions can change order.
func _companion_dict() -> Dictionary:
	var name_of := func(kind: int) -> String: return Companions.SPECIES[kind].id
	return {
		"eggs": eggs.map(name_of), "marrow": marrow, "egg_wait": egg_wait, "hatched": hatched, "egg_gifts": egg_gifts,
		"nest": {} if nest.is_empty() else nest.merged({"kind": name_of.call(nest.kind)}, true),
		"ready_eggs": ready_eggs.map(func(egg: Dictionary) -> Dictionary: return egg.merged({"kind": name_of.call(egg.kind)}, true)),
		"mate": {"pet": mate_pick, "owner": Data.HEROES[mate_owner].id if mate_owner >= 0 else ""},
		"companions": companions.map(func(pet: Dictionary) -> Dictionary: return pet.merged({"kind": name_of.call(pet.kind)}, true)),
	}


# --- Boss items ---------------------------------------------------------------

## Farthest scene unlocked on the main road.
func top_night() -> int:
	@warning_ignore("integer_division")
	return mini(best_depth / Data.STAGES_PER_NIGHT + 1, Data.LAST_NIGHT)


func top_chapter() -> int:
	return Data.chapter(top_night())


## Scenes of the main road whose boss has been beaten.
func scenes_cleared() -> int:
	@warning_ignore("integer_division")
	return mini(best_depth / Data.STAGES_PER_NIGHT, Data.LAST_NIGHT)


static func _bare() -> Dictionary:
	return {"weapon": "", "armor": "", "charm": ""}


static func _no_ranks() -> Dictionary:
	return {"weapon": 0, "armor": 0, "charm": 0}


## What everyone wore before items were last handed out automatically, [] when there is nothing to undo.
var _worn_before: Array = []


## The Treasure Box of this scene: its boss's item and Spirit Sand.
func roll_box(at: int) -> Array[Dictionary]:
	var id := Data.boss_kind(at)
	var lucky := trophies.has(id) and rng.randf() * 100.0 < Trophies.LUCKY
	return [
		{"kind": "trophy", "trophy": id, "count": Trophies.LUCKY_COPIES if lucky else 1},
		{"kind": "dust", "count": Trophies.BOX_DUST * Data.chapter(at)},
	]


## The rarity an item has now, -1 if it was never found.
func trophy_rarity(id: String) -> int:
	return Trophies.rarity(int(trophies.get(id, 0)), top_chapter())


## The next rarity of an item: {rarity, need (copies in all), chapter (that opens it, 0 if open already)}. {} at the top.
func next_rarity(id: String) -> Dictionary:
	var next := trophy_rarity(id) + 1
	if next > Trophies.TOP_RARITY:
		return {}
	return {"rarity": next, "need": Trophies.NEED[next], "chapter": 0 if Trophies.OPENS[next] <= top_chapter() else Trophies.OPENS[next]}


## Whether another copy of this item would still count.
func trophy_room(id: String) -> bool:
	return int(trophies.get(id, 0)) < Trophies.room(top_chapter())


func gain_trophy(id: String, count := 1) -> void:
	if not Trophies.ITEMS.has(id):
		return
	var before := trophy_rarity(id)
	trophies[id] = maxi(int(trophies.get(id, 0)), mini(int(trophies.get(id, 0)) + count, Trophies.room(top_chapter())))
	var now := trophy_rarity(id)
	if before < 0:
		notice.emit(Loc.t("NOTICE_TROPHY_NEW") % Trophies.title(id))
		if settings.auto_equip:
			_offer_trophy(id)
	elif now > before:
		if now == Trophies.TOP_RARITY:
			notice.emit(Loc.t("NOTICE_TROPHY_AWAKE") % Trophies.title(id))
		else:
			notice.emit(Loc.t("NOTICE_TROPHY_UP") % [Trophies.title(id), Trophies.rarity_name(now)])
	changed.emit()


## An item just found goes to whoever in the team has that slot empty and gains most from it. Nobody loses anything.
func _offer_trophy(id: String) -> void:
	var slot := Trophies.slot_of(id)
	var best := -1
	for i in team:
		if heroes[i].worn[slot] == "" and (best < 0 or _suits(id, i) > _suits(id, best)):
			best = i
	if best >= 0:
		heroes[best].worn[slot] = id


## How much this item, as rare as it is now, helps this hero. Only for comparing.
func _suits(id: String, index: int) -> float:
	var rarity := trophy_rarity(id)
	var awake: float = Trophies.ITEMS[id].wake if rarity == Trophies.TOP_RARITY else 0.0
	return (float(Trophies.ITEMS[id].suits[index]) + awake) * (rarity + 2)


## Counts one boss essence as a copy of this item.
func use_essence(id: String) -> bool:
	if essence <= 0 or not trophies.has(id) or not trophy_room(id):
		return false
	essence -= 1
	gain_trophy(id)
	return true


## The hero wearing this item, -1 if nobody.
func trophy_holder(id: String) -> int:
	return heroes.find_custom(func(hero: Dictionary) -> bool: return hero.worn[Trophies.slot_of(id)] == id)


## Give an item to a hero. If someone else wears it, the two swap what they have in that slot, so doing it again with
## the old one puts everything back.
func wear_trophy(index: int, id: String) -> bool:
	if trophy_rarity(id) < 0 or trophy_holder(id) == index:
		return false
	var slot := Trophies.slot_of(id)
	var holder := trophy_holder(id)
	if holder >= 0:
		heroes[holder].worn[slot] = heroes[index].worn[slot]
	heroes[index].worn[slot] = id
	_worn_before = []
	changed.emit()
	return true


func take_off(index: int, slot: String) -> void:
	heroes[index].worn[slot] = ""
	_worn_before = []
	changed.emit()


## Items worn by this hero with their strength: {id: value}.
func hero_kit(index: int) -> Dictionary:
	var kit := {}
	for slot in Trophies.SLOTS:
		var id: String = heroes[index].worn[slot]
		if id != "":
			kit[id] = Trophies.value(id, trophy_rarity(id))
	return kit


## Items worn by this hero that have reached the highest rarity and awakened (Trophies.AWAKE).
func hero_peaks(index: int) -> Array[String]:
	var result: Array[String] = []
	for slot in Trophies.SLOTS:
		var id: String = heroes[index].worn[slot]
		if id != "" and trophy_rarity(id) == Trophies.TOP_RARITY:
			result.append(id)
	return result


## Hands out everything found to the team, each item to whoever gains most. Returns whether anything changed.
func dress_team() -> bool:
	var before := heroes.map(func(hero: Dictionary) -> Dictionary: return hero.worn.duplicate())
	_dress(team)
	if heroes.map(func(hero: Dictionary) -> Dictionary: return hero.worn) == before:
		return false
	_worn_before = before
	changed.emit()
	return true


func _dress(who: Array) -> void:
	for hero in heroes:
		hero.worn = _bare()
	for slot in Trophies.SLOTS:
		var free := trophies.keys().filter(func(id: String) -> bool: return Trophies.slot_of(id) == slot)
		var waiting := who.duplicate()
		while not free.is_empty() and not waiting.is_empty():
			var best_id: String = free[0]
			var best: int = waiting[0]
			for id: String in free:
				for i: int in waiting:
					if _suits(id, i) > _suits(best_id, best):
						best_id = id
						best = i
			heroes[best].worn[slot] = best_id
			free.erase(best_id)
			waiting.erase(best)


func can_undo() -> bool:
	return not _worn_before.is_empty()


func undo_dress() -> void:
	for i in _worn_before.size():
		heroes[i].worn = _worn_before[i]
	_worn_before = []
	changed.emit()


# --- Item slots -------------------------------------------------------------

## What the levels of the three slots give every hero, in %.
func rank_bonus() -> Dictionary:
	var result := {}
	for slot in Trophies.SLOTS:
		for stat: String in Trophies.RANK_GAIN[slot]:
			result[stat] = float(result.get(stat, 0.0)) + Trophies.RANK_GAIN[slot][stat] * int(ranks[slot])
	return result


## A slot goes no higher than the number of scenes cleared.
func rank_cost(slot: String) -> int:
	return Trophies.rank_price(int(ranks[slot]) + 1)


func at_rank_cap(slot: String) -> bool:
	return int(ranks[slot]) >= scenes_cleared()


func can_rank(slot: String) -> bool:
	return not at_rank_cap(slot) and dust >= rank_cost(slot)


func rank_up(slot: String) -> bool:
	if not can_rank(slot):
		return false
	dust -= rank_cost(slot)
	ranks[slot] = int(ranks[slot]) + 1
	changed.emit()
	return true


func set_auto_rank(on: bool) -> void:
	settings.auto_raise = on
	_auto_rank()
	changed.emit()


## Spends Spirit Sand by itself, always on the lowest slot.
func _auto_rank() -> void:
	while settings.auto_raise:
		var low := Trophies.SLOTS[0]
		for slot in Trophies.SLOTS:
			if int(ranks[slot]) < int(ranks[low]):
				low = slot
		if not can_rank(low):
			return
		dust -= rank_cost(low)
		ranks[low] = int(ranks[low]) + 1


# --- Stages -----------------------------------------------------------------

func current_depth() -> int:
	return Data.depth(night, stage)


## Unique code of the stage being fought, different between the main road and the secret realms.
func place_key() -> int:
	if trial_hero >= 0:
		return -100000 - trial_hero
	if tower > 0:
		return TOWER_KEY - tower
	return current_depth() if secret < 0 else -1 - (secret * 100 + secret_scene * 10 + secret_stage)


## Difficulty of the stage being fought, outside the tower.
func fight_depth() -> int:
	return current_depth() if secret < 0 else Alchemy.scene_depth(secret, secret_scene, secret_stage)


## Base HP and ATK of the enemies being fought.
func foe_hp() -> float:
	return Tower.foe_hp(tower) if tower > 0 else Data.enemy_hp(fight_depth())


func foe_atk() -> float:
	return Tower.foe_atk(tower) if tower > 0 else Data.enemy_atk(fight_depth())


## The main road scene and stage being drawn and fought: a tower floor borrows those of another place.
func scene_night() -> int:
	return Tower.scene(tower) if tower > 0 else night


func scene_stage() -> int:
	return Tower.stage(tower) if tower > 0 else stage


func is_first_stage() -> bool:
	if trial_hero >= 0:
		return true
	return (scene_stage() if secret < 0 else secret_stage) == 1


func is_boss_stage() -> bool:
	if trial_hero >= 0:
		return false
	return scene_stage() == Data.STAGES_PER_NIGHT if secret < 0 else secret_stage == Alchemy.STAGES


## The stage right after this one is the boss stage.
func is_boss_next() -> bool:
	if trial_hero >= 0:
		return false
	return scene_stage() == Data.STAGES_PER_NIGHT - 1 if secret < 0 else secret_stage == Alchemy.STAGES - 1


func wave_enemies(wave: int) -> Array[Dictionary]:
	if secret < 0:
		return Data.wave_enemies(scene_night(), scene_stage(), wave, rng)
	return Alchemy.wave_enemies(secret, secret_scene, secret_stage, wave, Data.WAVES_PER_STAGE, rng)


func is_open(target: int) -> bool:
	return target >= 1 and target <= Data.LAST_NIGHT and Data.depth(target, 1) <= best_depth


## Travel to an unlocked scene. Always enter from stage 1, so the boss cannot be farmed for loot over and over.
func go_to(target: int) -> bool:
	if not is_open(target):
		return false
	if target > night:
		# Choosing a higher scene by hand means wanting to move on, no more repeating.
		settings.auto_advance = true
	night = target
	stage = 1
	secret = -1
	tower = 0
	trial_hero = -1
	changed.emit()
	return true


func _shift_stage(step: int) -> void:
	var target := maxi(0, current_depth() + step)
	@warning_ignore("integer_division")
	night = target / Data.STAGES_PER_NIGHT + 1
	stage = target % Data.STAGES_PER_NIGHT + 1


func on_stage_cleared() -> void:
	if tower > 0:
		record_floor(tower)
		tower += 1
		changed.emit()
		return
	if secret >= 0:
		# A secret realm always repeats the scene being fought; killing the boss unlocks the next scene.
		if secret_stage < Alchemy.STAGES:
			secret_stage += 1
		else:
			_open_secret_scene(secret, secret_scene)
			secret_stage = 1
		changed.emit()
		return
	var finished := has_finished()
	best_depth = maxi(best_depth, current_depth() + 1)
	_reveal_clues()
	_auto_rank()
	if has_finished() and not finished:
		notice.emit(Loc.t("NOTICE_FINISHED"))
	# After the last chapter there is no scene left to go up to: replay the last scene.
	if stage < Data.STAGES_PER_NIGHT or (settings.auto_advance and night < Data.LAST_NIGHT):
		_shift_stage(1)
	else:
		stage = 1
	changed.emit()


## Just killed the boss of this scene of a secret realm.
func _open_secret_scene(index: int, scene: int) -> void:
	if not recipes[index]:
		recipe_wait[index] += 1
	if scene == secret_open[index] and scene < Alchemy.SCENES:
		secret_open[index] += 1
		notice.emit(Loc.t("NOTICE_SECRET_OPEN") % [Loc.t(Alchemy.SECRETS[index].name), scene + 1])


## The whole team is down: fall back to the previous scene and repeat it, until the player goes up again.
func on_party_wiped() -> void:
	if trial_hero >= 0:
		# Losing in the Grounds of Inheritance costs nothing: next time you re-enter at this same trial.
		var trial: Dictionary = heroes[trial_hero].trial
		if int(trial.step) == 3:
			trial.tries = int(trial.tries) + 1
		notice.emit(Loc.t("NOTICE_TRIAL_FAIL") % int(trial.step))
		leave_trial()
		return
	if tower > 0:
		notice.emit(Loc.t("NOTICE_TOWER_FALL") % [tower, Tower.flight_start(tower)])
		leave_tower()
		return
	if secret >= 0:
		# In a secret realm, fall back one scene; losing at the first scene returns to the main road.
		if secret_scene > 1:
			secret_scene -= 1
			secret_stage = 1
		else:
			secret = -1
			stage = 1
		changed.emit()
		return
	night = maxi(1, night - 1)
	stage = 1
	settings.auto_advance = false
	changed.emit()


func can_climb() -> bool:
	return is_open(night + 1)


## The player feels strong enough: go up to the next scene.
func climb() -> bool:
	return go_to(night + 1)


# --- Save / load ------------------------------------------------------------

func to_dict() -> Dictionary:
	var result := {
		"version": SAVE_VERSION, "gold": gold, "heroes": heroes, "trophies": trophies, "ranks": ranks, "essence": essence,
		"team": team.map(func(i: int) -> String: return Data.HEROES[i].id),
		"night": night, "stage": stage, "best_depth": best_depth, "kills": kills, "played": played,
		"secret": secret, "secret_scene": secret_scene, "secret_stage": secret_stage, "secret_open": secret_open,
		"tower": tower, "tower_best": tower_best, "tower_seen": tower_seen,
		"recipe_wait": recipe_wait, "seeds": seeds, "cores": cores, "pills": pills, "recipes": recipes, "fails": fails,
		"herbs": herbs, "garden": garden, "field_level": field_level, "dust": dust, "scrolls": scrolls, "scroll_wait": scroll_wait, "guide_seen": guide_seen,
		"stele": stele, "relics": relics, "stele_news": stele_news,
		"settings": settings, "time": Time.get_unix_time_from_system(),
	}
	result.merge(_companion_dict())
	return result


func save() -> void:
	if save_path == "":
		return
	if _old_version > 0:
		DirAccess.copy_absolute(save_path, "%s.v%d" % [save_path, _old_version])
		_old_version = 0
	# Write to a temporary file first so a power cut midway does not corrupt the old file.
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("Không ghi được file lưu: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	var err := DirAccess.rename_absolute(temp, save_path)
	if err != OK:
		push_warning("Không thay được file lưu: %s" % error_string(err))


## Load the save file. Returns the reward for time away: {hours, gold, xp}, or empty.
func load_game() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary or not parsed.get("heroes") is Array:
		push_warning("File lưu hỏng, đã giữ lại bản sao .bad và bắt đầu mới.")
		DirAccess.rename_absolute(save_path, save_path + ".bad")
		return {}
	var data: Dictionary = parsed
	kills = int(data.get("kills", 0))
	played = maxf(0.0, float(data.get("played", 0.0)))
	best_depth = clampi(int(data.get("best_depth", 0)), 0, Data.depth(Data.LAST_NIGHT + 1, 1))
	night = maxi(1, int(data.get("night", 1)))
	stage = int(data.get("stage", 1))
	if int(data.get("version", 1)) < 2:
		# Keep the difficulty being played, only change how nights are divided.
		var old_depth := (night - 1) * V1_STAGES_PER_NIGHT + stage - 1
		night = 1
		stage = 1
		_shift_stage(old_depth)
	stage = clampi(stage, 1, Data.STAGES_PER_NIGHT)
	if night > Data.LAST_NIGHT:
		night = Data.LAST_NIGHT
		stage = 1
	var saved_heroes: Array = data.heroes
	for i in mini(heroes.size(), saved_heroes.size()):
		var saved: Dictionary = saved_heroes[i]
		heroes[i] = {
			"level": maxi(1, int(saved.get("level", 1))), "realm": 0, "xp": float(saved.get("xp", 0.0)),
			"train": clampi(int(saved.get("train", 0)), 0, Data.MAX_TRAIN), "worn": _bare(), "relic": "",
			"skills": {}, "loadout": default_loadout(i),
		}
		heroes[i].merge(_no_legacy())
		# A save from before breakthroughs: treat it as having broken through enough to keep its levels.
		@warning_ignore("integer_division")
		var least := (int(heroes[i].level) - 1) / Data.LEVELS_PER_REALM
		heroes[i].realm = clampi(int(saved.get("realm", least)), mini(least, Data.REALMS.size() - 1), Data.REALMS.size() - 1)
		_load_skills(i, saved)
		_load_legacy(i, saved)
	# A hero added to the game after this save: give them the level and training rank of the lowest one so they can fight right away.
	if not saved_heroes.is_empty():
		var lowest := int(heroes[0].level)
		var lowest_train := int(heroes[0].train)
		for i in mini(heroes.size(), saved_heroes.size()):
			lowest = mini(lowest, int(heroes[i].level))
			lowest_train = mini(lowest_train, int(heroes[i].train))
		for i in range(saved_heroes.size(), heroes.size()):
			heroes[i].level = lowest
			heroes[i].realm = heroes.slice(0, saved_heroes.size()).map(func(h: Dictionary) -> int: return int(h.realm)).min()
			heroes[i].train = lowest_train
	_load_team(data.get("team"))
	_load_alchemy(data)
	_load_relics(data)
	_load_companions(data)
	# How much the purse holds depends on training rank, so load spirit stones after everyone exists.
	gold = float(data.get("gold", 0.0))
	dust = _numbers([data.get("dust")], 1)[0]
	var saved_settings: Dictionary = data.get("settings", {})
	for key: String in settings:
		if saved_settings.has(key):
			settings[key] = saved_settings[key]
	_load_trophies(data, saved_heroes)
	settings.lang = str(settings.lang)
	settings.screen = int(settings.screen)
	if not int(settings.speed) in SPEEDS:
		settings.speed = 1
	settings.speed = int(settings.speed)
	settings.scale = clampf(float(settings.scale), Data.SCALE_MIN, Data.SCALE_MAX)
	changed.emit()
	return _offline_reward(float(data.get("time", 0.0)))


## An array of non-negative integers with exactly `size` elements, filling `fill` where missing or broken.
static func _numbers(saved: Variant, size: int, fill := 0) -> Array[int]:
	var result: Array[int] = []
	for i in size:
		var raw: Variant = saved[i] if saved is Array and i < saved.size() else null
		result.append(maxi(fill, int(raw)) if raw is float or raw is int else fill)
	return result


func _load_alchemy(data: Dictionary) -> void:
	secret_open = _numbers(data.get("secret_open"), Alchemy.SECRETS.size(), 1)
	for i in secret_open.size():
		secret_open[i] = mini(secret_open[i], Alchemy.SCENES)
	recipe_wait = _numbers(data.get("recipe_wait"), Alchemy.SECRETS.size())
	seeds = _numbers(data.get("seeds"), Alchemy.HERBS.size())
	cores = _numbers(data.get("cores"), Alchemy.PILLS.size())
	pills = _numbers(data.get("pills"), Alchemy.PILLS.size())
	fails = _numbers(data.get("fails"), Alchemy.PILLS.size())
	var known: Variant = data.get("recipes")
	for i in recipes.size():
		recipes[i] = known is Array and i < known.size() and known[i] is bool and known[i]
	herbs.clear()
	var saved_herbs: Variant = data.get("herbs")
	for raw: Variant in saved_herbs if saved_herbs is Array else []:
		if raw is Dictionary and _is_herb(raw.get("id")) and int(raw.get("years", 0)) > 0:
			herbs.append({"id": int(raw.id), "years": mini(int(raw.years), Alchemy.MAX_YEARS)})
	var saved_garden: Variant = data.get("garden")
	for i in garden.size():
		var raw: Variant = saved_garden[i] if saved_garden is Array and i < saved_garden.size() else null
		garden[i] = {"id": int(raw.id), "at": int(raw.get("at", 0))} if raw is Dictionary and _is_herb(raw.get("id")) else {}
		var grown: Variant = raw.get("years") if raw is Dictionary else null
		if not garden[i].is_empty() and grown is float and grown > 0.0:
			garden[i].years = minf(grown, Alchemy.MAX_YEARS)
	field_level = clampi(_numbers([data.get("field_level")], 1, 1)[0], 1, Alchemy.FIELD_MAX)
	scrolls = _numbers([data.get("scrolls")], 1)[0]
	scroll_wait = _numbers([data.get("scroll_wait")], 1)[0]
	guide_seen = data.get("guide_seen", false) == true
	secret = clampi(int(data.get("secret", -1)), -1, Alchemy.SECRETS.size() - 1)
	secret_scene = clampi(int(data.get("secret_scene", 1)), 1, Alchemy.SCENES)
	secret_stage = clampi(int(data.get("secret_stage", 1)), 1, Alchemy.STAGES)
	if secret >= 0 and not can_enter(secret, secret_scene):
		secret = -1
	tower_best = _numbers([data.get("tower_best")], 1)[0]
	tower_seen = data.get("tower_seen", false) == true
	tower = mini(_numbers([data.get("tower")], 1)[0], tower_best + 1) if tower_open() and secret < 0 else 0


static func _is_herb(id: Variant) -> bool:
	return (id is float or id is int) and int(id) >= 0 and int(id) < Alchemy.HERBS.size()


func _load_team(saved: Variant) -> void:
	var loaded: Array[int] = []
	if saved is Array:
		for id: Variant in saved:
			for i in Data.HEROES.size():
				if str(id) == Data.HEROES[i].id and not i in loaded and loaded.size() < Data.TEAM_MAX:
					loaded.append(i)
	team = loaded if not loaded.is_empty() else Data.DEFAULT_TEAM.duplicate()


## The version of the loaded file if it is from before boss items: save() keeps a copy of it beside the new one before
## replacing it. 0 otherwise.
var _old_version := 0


## Runs after the settings are in, because converting an old save dresses the team.
func _load_trophies(data: Dictionary, saved_heroes: Array) -> void:
	trophies = {}
	ranks = _no_ranks()
	essence = _numbers([data.get("essence")], 1)[0]
	_old_version = 0
	if int(data.get("version", 1)) < 5:
		_old_version = maxi(1, int(data.get("version", 1)))
		_trade_in(data)
		return
	var found: Variant = data.get("trophies")
	if found is Dictionary:
		for id: String in Trophies.ITEMS:
			var copies := mini(_numbers([found.get(id)], 1)[0], Trophies.NEED[-1])
			if copies > 0:
				trophies[id] = copies
	var levels: Variant = data.get("ranks")
	for slot in Trophies.SLOTS:
		ranks[slot] = mini(_numbers([levels.get(slot) if levels is Dictionary else null], 1)[0], Data.LAST_NIGHT)
	for i in mini(heroes.size(), saved_heroes.size()):
		var worn: Variant = saved_heroes[i].get("worn")
		for slot in Trophies.SLOTS if worn is Dictionary else []:
			var id := str(worn.get(slot, ""))
			if trophies.has(id) and Trophies.slot_of(id) == slot and trophy_holder(id) < 0:
				heroes[i].worn[slot] = id


## A save with gear or gems: they are gone, and in their place the player gets what someone this far along would have
## found on the way: the items of every boss already beaten, and the slot levels to go with them.
func _trade_in(data: Dictionary) -> void:
	for at in range(1, scenes_cleared() + 1):
		var id := Data.boss_kind(at)
		trophies[id] = mini(int(trophies.get(id, 0)) + Trophies.OLD_SAVE_COPIES, Trophies.room(top_chapter()))
	for slot in Trophies.SLOTS:
		ranks[slot] = scenes_cleared()
	# Dust used to be spent by the thousands. Keep enough for the next few levels, not for whole chapters.
	dust = mini(dust, 3 * Trophies.SLOTS.size() * Trophies.rank_price(scenes_cleared() + 1))
	# Boxes of the tower open only once, so what the great bosses there now hold is made up for.
	@warning_ignore("integer_division")
	essence = tower_best / Tower.LAND_FLOORS * Tower.GIANT_ESSENCE
	# Gem-Seeking Pills go back to what they were brewed from: three demon cores and two ripe herbs.
	var pills_left := _numbers(data.get("seekers"), Alchemy.PILLS.size())
	for tier in pills_left.size():
		cores[tier] += pills_left[tier] * 3
		for i in pills_left[tier] * 2:
			herbs.append({"id": tier * 2 + i % 2, "years": Alchemy.herb_need(tier * 2 + i % 2)})
	_dress(team)
	if not trophies.is_empty():
		notice.emit(Loc.t("NOTICE_TRADED_IN"))


func _offline_reward(last_time: float) -> Dictionary:
	var hours := (Time.get_unix_time_from_system() - last_time) / 3600.0
	if last_time <= 0.0 or hours < 0.05:
		return {}
	hours = minf(hours, Data.OFFLINE_CAP_HOURS)
	# About 6 enemies per minute, much slower than while the game is open.
	var count := hours * 360.0
	var d := current_depth()
	var reward := {"hours": hours, "gold": add_gold(count * Data.enemy_gold(d)), "xp": count * Data.enemy_xp(d) / 3.0}
	for i in heroes.size():
		add_xp(i, reward.xp * (1.0 if i in team else Data.BENCH_XP))
	add_pet_kills(count / 3.0)
	return reward
