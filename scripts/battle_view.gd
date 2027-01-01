extends Node2D
## Draws the battle. The node's origin is at ground level; negative y is up.

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Skills := preload("res://scripts/skills.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Tower := preload("res://scripts/tower.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Relics := preload("res://scripts/relics.gd")
const Trophies := preload("res://scripts/trophies.gd")
const TrophyArt := preload("res://scripts/trophy_art.gd")
const RelicArt := preload("res://scripts/relic_art.gd")
const Companions := preload("res://scripts/companions.gd")

const HEIGHT := 128.0
const TEXT_DARK := Color("141824")
const NIGHT_INK := Color("10172a")
const DAY_INK := Color("1f5a72")
const DESERT_INK := Color("7a3a1c")
const OCEAN_INK := Color("0c3a52")
const FOREST_INK := Color("123a22")
const VOLCANO_INK := Color("3a0f14")
const INK := Color("1a1f2b")
const SAND := Color("e8c878")
const WATER := Color("bff4ff")
const BLOOD := Color("ff4a3a")
## How long Blood Pact's thread of blood stays visible after each hit taken on someone's behalf.
const BOND_TIME := 0.55
const LEAF := Color("8fd85a")
const GOLD := Color("ffe9a0")
const FIRE := Color("ff8a2a")
const BOX_X := 420.0
## Where the Mystic Heaven Stele falls.
const STELE_X := 575.0
const STREAK_TIME := 0.45
const BOLT_TIME := 0.35
const RIVER_TIME := 0.7
const PILLAR_TIME := 2.6
## Boss items: the picture floating up, the phantom boar crossing the field, an arrow in flight.
const TROPHY := Color("ffc46a")
const TROPHY_TIME := 1.1
## The power of an awakened item: a golden glow, so that it stands out from what the item always does.
const PEAK := Color("ffe27a")
const PEAK_TIME := 1.4
const BOAR_TIME := 0.7
const ARROW_TIME := 0.35
const NOTE_TIME := 2.4
const SEVER_TIME := 0.7
const CLEAVE_TIME := 1.3
const NOTE_GAP := 10.0
## The tidal wave sweeps the whole field in this many seconds.
const WAVE_TIME := 1.1
## The qilin gallops across the whole team and returns to its place in this many seconds.
const GALLOP_TIME := 1.0

## The team's pet sets off this many seconds before its bite lands; what it throws flies this long.
const MATE_LEAD := 0.28
const MATE_TOSS := 0.32

## Desert light by time of day (Data.sun_time). top, low: sky color overhead and at the horizon.
## ground: sunlight color multiplied onto mountains, sand and scenery; heroes and enemies keep their own colors
## so they stay easy to see.
const SUN_KEYS: Array[Dictionary] = [
	{"at": 0.0, "top": Color("4a3f78"), "low": Color("e8909c"), "ground": Color(0.60, 0.47, 0.62)},
	{"at": 0.16, "top": Color("b0708c"), "low": Color("ffbc98"), "ground": Color(0.82, 0.70, 0.72)},
	{"at": 0.30, "top": Color("e0a878"), "low": Color("ffdcac"), "ground": Color(0.95, 0.90, 0.86)},
	{"at": 0.50, "top": Color("ffd890"), "low": Color("fff0cc"), "ground": Color(1.12, 1.05, 1.02)},
	{"at": 0.68, "top": Color("f4b458"), "low": Color("ffdc94"), "ground": Color(1.00, 0.93, 0.80)},
	{"at": 0.80, "top": Color("e07c38"), "low": Color("ffb868"), "ground": Color(0.92, 0.77, 0.62)},
	{"at": 0.90, "top": Color("a84038"), "low": Color("f8844c"), "ground": Color(0.78, 0.58, 0.50)},
	{"at": 1.0, "top": Color("4c2048"), "low": Color("d8502f"), "ground": Color(0.58, 0.38, 0.40)},
]

## Sea water by depth (Data.sea_depth). top, low: water color at the top and near the bottom.
## ground: light color multiplied onto reefs, coral and scenery. glow: brightness of the bioluminescence in the abyss.
const SEA_KEYS: Array[Dictionary] = [
	{"at": 0.0, "top": Color("6fd8e8"), "low": Color("d0fff0"), "ground": Color(1.04, 1.06, 1.00), "glow": 0.0},
	{"at": 0.25, "top": Color("3fb0d8"), "low": Color("98ecec"), "ground": Color(0.90, 1.00, 1.04), "glow": 0.1},
	{"at": 0.5, "top": Color("1f78b0"), "low": Color("58c0d0"), "ground": Color(0.70, 0.88, 1.00), "glow": 0.35},
	{"at": 0.75, "top": Color("123a78"), "low": Color("2a7a9c"), "ground": Color(0.50, 0.64, 0.86), "glow": 0.7},
	{"at": 1.0, "top": Color("080c2c"), "low": Color("16285a"), "ground": Color(0.34, 0.40, 0.66), "glow": 1.0},
]

## Old forest light by depth into the forest (Data.wood_depth): the edge is bright, the deep forest darkens and
## mushrooms glow, and the World Tree sanctum at the end is bathed in gold. Columns as in SEA_KEYS.
const FOREST_KEYS: Array[Dictionary] = [
	{"at": 0.0, "top": Color("a8dc8c"), "low": Color("e4f8c8"), "ground": Color(1.04, 1.06, 0.96), "glow": 0.0},
	{"at": 0.3, "top": Color("4f9a5a"), "low": Color("a8d890"), "ground": Color(0.84, 0.98, 0.84), "glow": 0.1},
	{"at": 0.6, "top": Color("1f5a44"), "low": Color("4a9a78"), "ground": Color(0.62, 0.84, 0.76), "glow": 0.55},
	{"at": 0.85, "top": Color("12303c"), "low": Color("2a6a6a"), "ground": Color(0.46, 0.62, 0.68), "glow": 1.0},
	{"at": 1.0, "top": Color("4a4420"), "low": Color("d8c060"), "ground": Color(0.94, 0.88, 0.60), "glow": 0.9},
]

## Volcano light by altitude (Data.climb): ash grey at the foot, orange-red on the slopes, near black at the
## crater rim, blazing in the dragon's lair inside the crater. Columns as in SEA_KEYS.
const VOLCANO_KEYS: Array[Dictionary] = [
	{"at": 0.0, "top": Color("6a5a68"), "low": Color("e4c0a4"), "ground": Color(0.98, 0.92, 0.94), "glow": 0.1},
	{"at": 0.3, "top": Color("6a3040"), "low": Color("f08a50"), "ground": Color(0.90, 0.72, 0.68), "glow": 0.35},
	{"at": 0.6, "top": Color("42141e"), "low": Color("c83a1c"), "ground": Color(0.72, 0.50, 0.50), "glow": 0.7},
	{"at": 0.87, "top": Color("140812"), "low": Color("641820"), "ground": Color(0.50, 0.36, 0.44), "glow": 1.0},
	{"at": 1.0, "top": Color("6a1408"), "low": Color("ffa838"), "ground": Color(0.84, 0.50, 0.38), "glow": 1.0},
]

var sim: Sim
var backdrop := false
var _popups: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _corpses: Array[Dictionary] = []
## Rings of light on the ground: quakes, magic circles.
var _rings: Array[Dictionary] = []
## Afterimages Ye Ying leaves behind when dashing.
var _streaks: Array[Dictionary] = []
## Lightning bolts and sword streams: {kind, x, to, t, life, seed}.
var _flares: Array[Dictionary] = []
## Small layer-up panels, one per hero: {title, hp, atk, color, pos, t}.
var _notes: Dictionary = {}
const TITLE_SCENE := 3.4
## A skin shed by the snake king lies there this long.
const HUSK_TIME := 7.0
## How long the name of a boss's new stage shows.
const ALERT_TIME := 2.6
## How long the dragon soul takes to fade into the dawn: the end of the last battle.
const ASCEND_TIME := 5.0
const ACT_COLORS := {
	"phanthan": "ffc85a", "huyetnguyet": "ff4a4a", "huyetken": "ff5a72", "lotxac": "7fe8c8", "xungtran": "d8b07a", "matranh": "cfe6f4", "hienhinh": "ffd75e",
	"chienky": "ff6a5a", "tamphu": "ffd75e", "oanniem": "d08af0", "quymon": "5ff0c8", "quyanh": "8f6ad8", "docbao": "8affc0", "vogiap": "ffc85a",
	"lienhoan": "ffd070", "songkiem": "ff8a5a", "tichloi": "d08af0", "battrao": "8aa0f0", "tatden": "8affe0", "songthan": "8fe0ff", "phanthe": "b48aea",
	"camre": "b8f07a", "nammoc": "ff7a6a", "khovinh": "ff9ac8", "liepan": "ff6a5a", "songtru": "ffc85a", "ketqua": "ffe27a", "khomoc": "9affc0",
	"doanvi": "ff8a2a", "toibinh": "ffb03a", "hoadiem": "ff5a3a", "phanno": "ff7a2a", "lolo": "ffd95a", "longphi": "ff8a3a", "nghichlan": "ffd75e", "longhon": "8fdcff",
	"khaihoa": "ff9a6a", "bonhao": "ffe6b0", "nuot": "ff7a6a", "satlong": "ffd070", "longcot": "7ff0e0",
}
## Acts that give the boss another body, drawn with the "_2" pictures.
const NEW_FORMS: Array[String] = ["hienhinh", "quyanh", "vogiap", "longcot", "khomoc", "phanthe", "lolo", "longhon"]
const TITLE_STAGE := 1.9

var _banner := ""
var _banner_time := 0.0
## The scene name being shown: {scene, big, small, foot} and how long it has been shown.
var _title: Dictionary = {}
var _title_time := 0.0
## 1 = day, 0 = night; fades gradually when the chapter changes.
var _light := 1.0
## Strength of the secret realm's color tint, 0 on the main road.
var _mood := 0.0
var _mood_color := Color.WHITE
## How desert-like the scenery is, 0 in the bamboo forest and 1 in Shifting Sands; fades gradually when the chapter changes.
var _dry := 0.0
## Time of day in the desert, 0 = dawn, 0.5 = noon, 1 = dusk; drifts along with the scenes.
var _sun_time := 0.0
## Color of the light currently on the scenery (desert sun, sea water), recomputed every frame.
var _sunlight := Color.WHITE
## How ocean-like the scenery is, 0 on land and 1 in the Azure Tide Sea; fades gradually when the chapter changes.
var _wet := 0.0
## Depth being shown, 0 = shallows, 1 = bottom of the abyss; drifts along with the scenes.
var _depth := 0.0
## Brightness of the bioluminescence at this depth, recomputed every frame.
var _glow := 0.0
## Water risen after the great boss's tidal wave, and how far the wave has swept (1 = across the whole field).
var _flood := 0.0
var _wave := 1.0
## The boss's ink covering where the team stands, fading to 0.
var _murk := 0.0
## How old-forest-like the scenery is, 0 elsewhere and 1 in Elderwood Forest; fades gradually when the chapter changes.
var _wood := 0.0
## Depth into the forest being shown, 0 = forest edge, 1 = foot of the World Tree; drifts along with the scenes.
var _grove := 0.0
## The mushroom boss's sleep spores covering where the team stands, fading to 0.
var _spore := 0.0
## How volcano-like the scenery is, 0 elsewhere and 1 in the Crimson Flame Volcano; fades gradually when the chapter changes.
var _fire := 0.0
## Altitude on the mountain being shown, 0 = foot, 1 = dragon's lair; drifts along with the scenes.
var _climb := 0.0
## A stream of dragon fire: {unit, t, cut (when the mouth closed, -1 before that)}, and the tint it gives the screen.
var _jet: Dictionary = {}
var _breath := 0.0
## How much of the dragon's lair is on fire (0 to 1), how far from the left edge the fire has come, how high it
## burns, and the time until the next number showing what it costs.
var _lair := 0.0
var _lair_edge := 0.0
var _lair_heat := 0.0
var _lair_tick := 0.0
## Time left holding the boss's attack pose after it casts: {Unit: seconds}.
var _poses: Dictionary = {}
## Thickness of the blowing sand: the great boss's sandstorm, or a gust from the vulture boss.
var _storm := 0.0
var _gust := 0.0
## Bosses that fight in stages: how red the sky is under the Blood Moon, how thick the tiger's mist is, and the empty
## skins left behind: {kind, x, size, flip, t}.
var _moon := 0.0
var _mist := 0.0
## How dark it is around the Demon King's shade.
var _gloom := 0.0
## How dark the abyss is while the angler lures someone.
var _dark := 0.0
## How red the sky is before the heavenly fire, how blue around the dragon soul, and the soul fading away: {x, t}.
var _omen := 0.0
## How dark the abyssal lantern has made the field.
var _lamp := 0.0
var _soul := 0.0
var _ascend: Dictionary = {}
var _husks: Array[Dictionary] = []
## The name of the stage a boss has just begun: {name, color, x, t}.
var _alert: Dictionary = {}
var _shake := 0.0
## Whether the descending Stele has hit the ground.
var _stele_down := false
## Visibility of the sword domain (0 to 1), and whether that domain belongs to the team or the remnant soul.
var _domain := 0.0
var _domain_color := Color("8fe0ff")
## Visibility of the avatar, the venom lotus and the dreamscape.
var _titan := 0.0
var _titan_x := 0.0
var _titan_kind := "thuan"
## Those who just had a hit taken for them, and how much longer their blood thread shows.
var _bonds: Dictionary = {}
## The team's pet: seconds since its last bite, where that took it, time left holding its attack pose, and how far
## Chiyan has risen to breathe fire (0 to 1).
var _mate_since := 9.0
var _mate_goal := 0.0
var _mate_pose := 0.0
var _mate_rise := 0.0
var _bloom := 0.0
var _bloom_x := 440.0
var _dusk := 0.0
var _time := 0.0
var _font: Font


func setup(new_sim: Sim) -> void:
	sim = new_sim
	sim.event.connect(_on_event)
	_font = ThemeDB.fallback_font
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_light = 1.0 if _is_day() else 0.0
	_dry = 1.0 if _is_desert() else 0.0
	_sun_time = _sun_goal()
	_wet = 1.0 if _is_ocean() else 0.0
	_depth = _depth_goal()
	_wood = 1.0 if _is_forest() else 0.0
	_grove = _grove_goal()
	_fire = 1.0 if _is_volcano() else 0.0
	_climb = _climb_goal()
	_show_title(sim.state.night, sim.state.stage)


## Inside the Grounds of Inheritance.
func _in_trial() -> bool:
	return sim.state.trial_hero >= 0


## Color of the Ultimate being learned, washed over the inheritance grounds.
func _trial_tint() -> Color:
	return Color(Legacy.info(_trial().get("id", "kiem_vuc")).color)


func _trial() -> Dictionary:
	return sim.state.heroes[sim.state.trial_hero].trial


func _is_day() -> bool:
	if _in_trial():
		return false
	return Data.is_day(sim.state.scene_night()) if sim.state.secret < 0 else bool(Alchemy.SECRETS[sim.state.secret].day)


## The land being drawn. A secret realm may borrow the scenery of a land on the main road.
func _land() -> Data.Land:
	if _in_trial():
		return Data.Land.NIGHT
	if sim.state.secret < 0:
		return Data.theme(sim.state.scene_night())
	return Alchemy.SECRETS[sim.state.secret].get("land", Data.Land.DAY if _is_day() else Data.Land.NIGHT)


## How far into the secret realm we are, used instead of the main road's depth and time of day.
func _secret_journey() -> float:
	return Alchemy.journey(sim.state.secret_scene, sim.state.secret_stage)


func _is_desert() -> bool:
	return _land() == Data.Land.DESERT


func _sun_goal() -> float:
	if not _is_desert():
		return _sun_time
	return Data.sun_time(sim.state.scene_night(), sim.state.scene_stage()) if sim.state.secret < 0 else _secret_journey()


func _is_ocean() -> bool:
	return _land() == Data.Land.OCEAN


func _depth_goal() -> float:
	if not _is_ocean():
		return _depth
	return Data.sea_depth(sim.state.scene_night(), sim.state.scene_stage()) if sim.state.secret < 0 else _secret_journey()


func _is_forest() -> bool:
	return _land() == Data.Land.FOREST


func _grove_goal() -> float:
	if not _is_forest():
		return _grove
	return Data.wood_depth(sim.state.scene_night(), sim.state.scene_stage()) if sim.state.secret < 0 else _secret_journey()


func _is_volcano() -> bool:
	return _land() == Data.Land.VOLCANO


func _climb_goal() -> float:
	if not _is_volcano():
		return _climb
	return Data.climb(sim.state.scene_night(), sim.state.scene_stage()) if sim.state.secret < 0 else _secret_journey()


## Remove the scene name being shown; used when the battle is only the main menu's backdrop.
func hide_title() -> void:
	_title = {}


func banner(text: String) -> void:
	_banner = text
	_banner_time = 2.4


func _show_title(night: int, stage: int) -> void:
	_title_time = 0.0
	if _in_trial():
		var step := int(_trial().step)
		_title = {
			"scene": true, "big": Loc.t("UI_TRIAL_PLACE").to_upper(), "small": Loc.t("UI_TRIAL_TITLE") % [step, Loc.t(Legacy.TRIALS[step - 1])],
			"foot": Loc.t("BATTLE_TRIAL_FOOT") % Loc.t(Data.HEROES[sim.state.trial_hero].name),
		}
		return
	if sim.state.tower > 0:
		_show_tower_title(sim.state.tower)
		return
	if sim.state.secret >= 0:
		_show_secret_title(sim.state.secret, sim.state.secret_scene, sim.state.secret_stage)
		return
	var place := Loc.t("UI_CHAPTER_THEME") % [Data.chapter(night), Data.map_name(night)]
	if stage == 1 and Data.scene_of(night) == 1:
		_title = {"scene": true, "big": Loc.t("BATTLE_CHAPTER") % Data.chapter(night), "small": Loc.t("BATTLE_SCENE_NAME") % [Data.scene_label(night), Data.night_name(night)], "foot": Data.map_name(night)}
	elif stage == 1:
		_title = {"scene": true, "big": Loc.t("BATTLE_SCENE") % Data.scene_label(night), "small": Data.night_name(night), "foot": place}
	else:
		var last := stage == Data.STAGES_PER_NIGHT
		var warning := Loc.t("BATTLE_GIANT_WAITS") if Data.is_finale(night) else Loc.t("BATTLE_BOSS_WAITS")
		_title = {
			"scene": false, "big": Loc.t("BATTLE_STAGE") % [stage, Data.STAGES_PER_NIGHT],
			"small": warning if last else "", "foot": "",
		}


## The first floor of every flight reminds the player of the law in force.
func _show_tower_title(level: int) -> void:
	var name := Loc.t("UI_TOWER_FLOOR") % level
	if level == Tower.flight_start(level):
		_title = {
			"scene": true, "big": name.to_upper(), "small": Loc.t("UI_TOWER_LAW") % Loc.t(Tower.law(level).name),
			"foot": Tower.law_text(level),
		}
		return
	var warning := Loc.t("BATTLE_GIANT_WAITS") if Tower.is_giant(level) else Loc.t("BATTLE_BOSS_WAITS")
	_title = {"scene": false, "big": name, "small": warning if level == Tower.boss_floor(level) else "", "foot": ""}


func _show_secret_title(index: int, scene: int, stage: int) -> void:
	var info := Alchemy.SECRETS[index]
	if stage == 1:
		_title = {
			"scene": true, "big": Loc.t(info.name).to_upper(), "small": Loc.t("UI_SCENE_NAME") % [scene, Loc.t(info.scenes[scene - 1])],
			"foot": Loc.t("BATTLE_SECRET_FOOT") % Loc.t(Data.REALMS[index]),
		}
	else:
		_title = {
			"scene": false, "big": Loc.t("BATTLE_STAGE") % [stage, Alchemy.STAGES],
			"small": Loc.t("BATTLE_BOSS_WAITS") if stage == Alchemy.STAGES else "", "foot": "",
		}


## dt is already multiplied by the chosen speed; real_dt is real time, used for text that must stay readable.
func advance(dt: float, real_dt: float) -> void:
	_time += dt
	for ally: Sim.Unit in _bonds.keys():
		_bonds[ally] -= dt
		if _bonds[ally] <= 0.0:
			_bonds.erase(ally)
	_banner_time = maxf(0.0, _banner_time - real_dt)
	_title_time += real_dt
	_light = move_toward(_light, 1.0 if _is_day() else 0.0, real_dt / 1.5)
	# On first entering the desert the sun is at that scene's position; after that it drifts slowly stage by stage.
	# When teleporting to a far scene it moves fast so the light catches up with that scene's time.
	var sun_goal := _sun_goal()
	_sun_time = sun_goal if _dry <= 0.0 else move_toward(_sun_time, sun_goal, real_dt * maxf(0.08, absf(sun_goal - _sun_time) * 2.0))
	_dry = move_toward(_dry, 1.0 if _is_desert() else 0.0, real_dt / 1.5)
	# Same for depth: on first going under the sea it is at that scene's depth, then sinks gradually stage by stage.
	var depth_goal := _depth_goal()
	_depth = depth_goal if _wet <= 0.0 else move_toward(_depth, depth_goal, real_dt * maxf(0.08, absf(depth_goal - _depth) * 2.0))
	_wet = move_toward(_wet, 1.0 if _is_ocean() else 0.0, real_dt / 1.5)
	_flood = move_toward(_flood, 1.0 if sim.flood > 0.0 else 0.0, real_dt * 1.6)
	_wave = minf(1.0, _wave + dt / WAVE_TIME)
	_murk = maxf(0.0, _murk - dt / Data.MURK_TIME)
	# The old forest also goes deeper gradually, like diving into the sea.
	var grove_goal := _grove_goal()
	_grove = grove_goal if _wood <= 0.0 else move_toward(_grove, grove_goal, real_dt * maxf(0.08, absf(grove_goal - _grove) * 2.0))
	_wood = move_toward(_wood, 1.0 if _is_forest() else 0.0, real_dt / 1.5)
	_spore = maxf(0.0, _spore - dt / Data.SLEEP_TIME)
	# On the volcano we climb gradually.
	var climb_goal := _climb_goal()
	_climb = climb_goal if _fire <= 0.0 else move_toward(_climb, climb_goal, real_dt * maxf(0.08, absf(climb_goal - _climb) * 2.0))
	_fire = move_toward(_fire, 1.0 if _is_volcano() else 0.0, real_dt / 1.5)
	var dragon := sim.boss()
	for unit: Sim.Unit in _poses.keys():
		_poses[unit] -= dt
		if _poses[unit] <= 0.0:
			_poses.erase(unit)
	_step_jet(dt)
	_step_lair(dragon, dt)
	_storm = move_toward(_storm, 1.0 if sim.storm > 0.0 else 0.0, real_dt * 1.6)
	_gust = maxf(0.0, _gust - dt / 4.0)
	if sim.state.secret >= 0:
		_mood_color = Color(Alchemy.SECRETS[sim.state.secret].tint)
	elif _in_trial():
		_mood_color = _trial_tint()
	_mood = move_toward(_mood, 1.0 if sim.state.secret >= 0 or _in_trial() else 0.0, real_dt / 1.5)
	if not sim.domain.is_empty():
		_domain_color = Color("8fe0ff") if sim.domain.source.is_ally() else Color("ff8a9a")
	_domain = move_toward(_domain, 0.0 if sim.domain.is_empty() else 1.0, real_dt * 2.5)
	if not sim.titan.is_empty():
		# Stand behind the whole team, well away from where the boss stands so it is not hidden.
		# Not based on facing, because the caller may turn around to hit an enemy behind.
		var behind: float = sim.titan.source.x + (-120.0 if sim.titan.source.is_ally() else 120.0)
		_titan_x = behind if _titan <= 0.0 else move_toward(_titan_x, behind, real_dt * 50.0)
		_titan_kind = sim.titan.source.kind
	_titan = move_toward(_titan, 0.0 if sim.titan.is_empty() else 1.0, real_dt * 2.5)
	if not sim.lotus.is_empty():
		_bloom_x = _bloom_goal() if _bloom <= 0.0 else move_toward(_bloom_x, _bloom_goal(), real_dt * 60.0)
	_bloom = move_toward(_bloom, 0.0 if sim.lotus.is_empty() else 1.0, real_dt * 1.8)
	_dusk = move_toward(_dusk, 1.0 if (sim.enemies + sim.friends()).any(func(unit: Sim.Unit) -> bool: return unit.dream > 0.0) else 0.0, real_dt * 2.0)
	_moon = move_toward(_moon, 1.0 if sim.enemies.any(func(foe: Sim.Unit) -> bool: return foe.turn == "huyetnguyet" or "huyetnguyet" in foe.begun) else 0.0, real_dt * 1.2)
	_mist = move_toward(_mist, 1.0 if sim.enemies.any(func(foe: Sim.Unit) -> bool: return foe.stance == "gone" or (foe.turning > 0.0 and foe.turn == "matranh")) else 0.0, real_dt * 1.6)
	_gloom = move_toward(_gloom, 1.0 if sim.enemies.any(func(foe: Sim.Unit) -> bool: return foe.turn == "quyanh") else 0.0, real_dt * 1.2)
	_dark = move_toward(_dark, 1.0 if sim.enemies.any(func(foe: Sim.Unit) -> bool: return (foe.victim != null and foe.victim.stance == "lured") or (foe.turning > 0.0 and foe.turn == "tatden")) else 0.0, real_dt * 2.0)
	var red := 0.0
	for foe in sim.enemies:
		if "hoadiem" in foe.begun:
			red = 0.2 + 0.8 * (1.0 - clampf(foe.again / Data.OMEN_TIME, 0.0, 1.0))
		elif "lolo" in foe.begun:
			red = minf(0.8, 0.25 + foe.lasted * 0.02)
		elif "longphi" in foe.begun and sim.state.on_road():
			# The lair is burning.
			red = 0.45
	_omen = move_toward(_omen, red, real_dt * 0.8)
	_lamp = move_toward(_lamp, 1.0 if sim.is_dark() else 0.0, real_dt * 2.5)
	_soul = move_toward(_soul, 1.0 if sim.enemies.any(func(foe: Sim.Unit) -> bool: return foe.turn == "longhon") else 0.0, real_dt * 1.2)
	if not _ascend.is_empty():
		_ascend.t += real_dt
		if _ascend.t >= ASCEND_TIME:
			_ascend = {}
	if not _alert.is_empty():
		_alert.t += real_dt
		if _alert.t >= ALERT_TIME:
			_alert = {}
	for husk in _husks:
		husk.t += dt
	_husks = _husks.filter(func(husk: Dictionary) -> bool: return husk.t < HUSK_TIME)
	_shake = maxf(0.0, _shake - real_dt * 2.5)
	_watch_stele()
	for popup in _popups:
		popup.t += dt
		popup.pos.y -= 26.0 * dt
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p.t < p.life)
	# Counted in real time so it stays readable at any speed; the boss intro hides it, so that time is not counted.
	if not sim.phase in [Sim.Phase.INTRO, Sim.Phase.STELE]:
		for hero: int in _notes.keys():
			_notes[hero].t += real_dt
			if _notes[hero].t >= NOTE_TIME:
				_notes.erase(hero)
	for spark in _sparks:
		spark.t += dt
		spark.vel.y += spark.gravity * dt
		spark.pos += spark.vel * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.t < s.life)
	for corpse in _corpses:
		corpse.t += dt
	_corpses = _corpses.filter(func(c: Dictionary) -> bool: return c.t < 0.45)
	for ring in _rings:
		ring.t += dt
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < r.life)
	for streak in _streaks:
		streak.t += dt
	_streaks = _streaks.filter(func(s: Dictionary) -> bool: return s.t < STREAK_TIME)
	for flare in _flares:
		flare.t += dt
	_flares = _flares.filter(func(f: Dictionary) -> bool: return f.t < f.life)
	_step_mate(dt)
	_spray(dt)
	queue_redraw()


## Colored specks rising from a poisoned or burning enemy, or from a buffed hero.
func _spray(dt: float) -> void:
	for unit in sim.enemies + sim.friends():
		if unit.dead or randf() > dt * 9.0:
			continue
		if unit.buried or unit.rolling:
			# Sand kicked up along the path of a burrowing sandworm below, and behind a rolling armored beast.
			_sparks.append({"pos": Vector2(unit.x + randf_range(-10, 10) + (16.0 if unit.rolling else 0.0), -4), "vel": Vector2(randf_range(-30, 30) + (90.0 if unit.rolling else 0.0), -70), "color": SAND, "t": 0.0, "life": 0.4, "gravity": 300.0})
			continue
		if unit.is_absent():
			if unit.stance == "dive":
				_sparks.append({"pos": Vector2(unit.x + randf_range(-26, 26), -4), "vel": Vector2(randf_range(-60, 60), -140), "color": SAND, "t": 0.0, "life": 0.5, "gravity": 320.0})
			continue
		if unit.stance in ["paw", "rush"]:
			# The boar tears up the ground.
			for i in 3 if unit.stance == "rush" else 1:
				_sparks.append({"pos": Vector2(unit.x + randf_range(-10, 46), -4), "vel": Vector2(randf_range(60, 170), -randf_range(50, 110)), "color": [Color("c9a25a"), Color("8a6a40")][randi() % 2], "t": 0.0, "life": 0.45, "gravity": 320.0})
			continue
		if unit.charging and unit.moving:
			# The fire buffalo's hooves leave a trail of fire.
			for i in 2:
				_sparks.append({"pos": Vector2(unit.x + randf_range(4, 34), -randf_range(2, 26)), "vel": Vector2(randf_range(40, 110), -30), "color": [Color("ff5a2a"), FIRE, Color("ffe27a")][randi() % 3], "t": 0.0, "life": 0.4, "gravity": -40.0})
			continue
		var color := Color.TRANSPARENT
		if unit.dotted("burn") or unit.dotted("phoenix"):
			color = Color("ff8a3a")
		if unit.dotted("poison"):
			color = Color("9fd84a")
		if unit.is_ally() and (unit.buffs.has("haste") or unit.buffs.has("atk")):
			color = Color("ffc46a")
		if unit.is_ally() and unit.buffs.has("slow"):
			# Numbed by a jellyfish.
			color = Color("ffe27a")
		if unit.is_ally() and unit.buffs.has("weak"):
			# Inked.
			color = Color("4a3a70")
		if not unit.is_ally() and unit.buffs.has("haste"):
			# The fish school has gone into a frenzy.
			color = Color("ff5a4a")
		if unit.buffs.has("spore"):
			color = Color("d8a0c0")
		elif unit.venom > 0:
			color = Color("b07af0")
		if unit.buffs.has("sand"):
			color = Color("ffe2a0")
		if unit.buffs.has("clean"):
			color = WATER
		if unit.is_ally() and unit.charm > 0.0:
			# Currently charmed.
			color = Color("ff9ac8")
		if color.a > 0.0:
			_sparks.append({
				"pos": Vector2(unit.x + randf_range(-14, 14), -unit.fly - randf_range(6, 34)), "vel": Vector2(randf_range(-8, 8), -34),
				"color": color, "t": 0.0, "life": 0.6, "gravity": 0.0,
			})


func _ring(x: float, color: Color, radius: float, life: float) -> void:
	_rings.append({"x": x, "color": color, "radius": radius, "life": life, "t": 0.0})


func _on_event(kind: String, info: Dictionary) -> void:
	var unit: Sim.Unit = info.get("unit")
	var head := Vector2.ZERO
	if unit != null:
		head = Vector2(unit.x + _shift(unit) * 0.5, -unit.fly - unit.size * (Sprites.frames(_look(unit) if unit.staged else unit.kind)[0].get_height() - 1.0))
	match kind:
		"hit":
			if info.tag != "":
				# Small but frequent damage: only show a small number, floating off to the side.
				var tint: Color = {"poison": Color("b4f05a"), "burn": Color("ffa05a"), "crush": Color("ff9a6a"), "blast": Color("ffd070"), "charm": Color("ff9ac8"), "lava": Color("ff8a4a"), "breath": Color("ffb04a"), "lotus": Color("b4f05a"), "phoenix": Color("ffa05a"), "dream": Color("e0b0ff")}.get(info.tag, Color("cfdbe4"))
				_popup(head + Vector2(randf_range(8, 22), 16), Data.fmt(info.amount), tint, 9, 0.45)
				return
			var color := Color("ff8f7a") if unit.is_ally() else Color.WHITE
			if info.crit:
				color = Color("ffd75e")
			_popup(head + Vector2(randf_range(-10, 10), 6), Data.fmt(info.amount), color, 14 if info.crit else 11, 0.6)
			_burst(head + Vector2(0, 22), color, 3, 60.0)
		"heal":
			_popup(head, "+" + Data.fmt(info.amount), Color("8fe388"), 11, 0.8)
			_burst(head + Vector2(0, 24), Color("9ff5c8"), 6, 40.0)
			_ring(unit.x, Color("8fd6ae"), 30.0, 0.7)
		"skill":
			# While a layer-up panel is showing, give way: do not shout the skill name over it.
			if not (unit.is_hero() and _notes.has(unit.hero)):
				_shout(head + Vector2(0, -12), Loc.t(info.name) + "!")
			if unit.is_boss():
				_poses[unit] = 0.7
			match str(info.id):
				"quyen_kim":
					_ring(unit.x, GOLD, 60.0, 0.6)
				"quyen_the", "chienthe":
					_shake = 0.9
					for i in 3:
						_ring(unit.x, Color("ffb04a"), 80.0 + i * 60.0, 0.5 + i * 0.2)
					_burst(Vector2(unit.x, -30.0), Color("ffd75e"), 34, 220.0)
				"quyen_hu", "toaihu":
					_ring(unit.x, Color("ff5a6e"), 90.0, 0.5)
				"thuan":
					_ring(unit.x, Color("ffd75e"), 115.0, 0.55)
					_ring(unit.x, Color("fff3c0"), 75.0, 0.4)
					_burst(Vector2(unit.x + 20, -4), Color("c9a25a"), 16, 130.0)
				"kiem":
					_ring(unit.x, Color("8fe0ff"), 38.0, 0.6)
				"kiem_vuc", "kiemvuc":
					var tone := Color("8fe0ff") if unit.is_ally() else Color("ff8a9a")
					for i in 4:
						_ring(unit.x, tone, 110.0 + i * 100.0, 0.5 + i * 0.22)
					_burst(head + Vector2(0, 26), tone, 30, 200.0)
				"kiem_tram", "tramthien":
					for i in 2:
						_ring(unit.x, GOLD, 60.0 + i * 50.0, 0.7 + i * 0.3)
				"phap":
					_ring(unit.x, Color("b6fff0"), 52.0, 1.0)
				"anh":
					_ring(unit.x, Color("ff5a6e"), 34.0, 0.4)
				"trieu":
					_ring(unit.x, Color("ffc46a"), 44.0, 0.9)
				"diachan":
					_ring(unit.x, Color("ffd9a0"), 175.0, 0.6)
					_ring(unit.x, Color("c98a4a"), 120.0, 0.45)
					_burst(Vector2(unit.x - 40, -4), Color("b08a5a"), 24, 170.0)
				"khoalinh":
					for hero in sim.heroes:
						if not hero.dead:
							_ring(hero.x, Color("c06af0"), 36.0, 0.9)
				"oankhoc":
					for i in 3:
						_ring(unit.x, Color("bfe8ff"), 120.0 + i * 70.0, 0.5 + i * 0.2)
				"muadoc":
					_ring(unit.x, Color("9fd84a"), 70.0, 0.7)
					_burst(head + Vector2(-20, 20), Color("9fd84a"), 16, 120.0)
				"hutmau":
					_ring(unit.x, Color("ff3c5a"), 60.0, 0.6)
				"docham":
					_ring(unit.x, Color("8affc0"), 64.0, 0.6)
					_burst(head + Vector2(-24, 24), Color("8affc0"), 12, 120.0)
				"lannghien":
					_shake = 0.6
					_ring(unit.x, Color("ffd9a0"), 220.0, 0.6)
					for hero in sim.friends():
						if not hero.dead:
							_burst(Vector2(hero.x, -6), SAND, 8, 120.0)
				"vanthu":
					_ring(unit.x, Color("b8f0a0"), 90.0, 0.7)
					_burst(head + Vector2(0, 30), Color("d8f5a0"), 20, 170.0)
				"cuongsa":
					_gust = 1.0
					for i in 3:
						_ring(unit.x, Color("ffe6b0"), 110.0 + i * 80.0, 0.5 + i * 0.2)
				"trungtrieu":
					_ring(unit.x, Color("f0a63c"), 70.0, 0.7)
					_burst(Vector2(unit.x - 30, -6), SAND, 18, 130.0)
				"saobao":
					_shake = 1.0
					for i in 4:
						_ring(unit.x, Color("ffd070"), 120.0 + i * 90.0, 0.6 + i * 0.25)
					_burst(head + Vector2(-30, 40), SAND, 40, 220.0)
				"khihai":
					_ring(unit.x, Color("ffd070"), 70.0, 0.7)
					_burst(head + Vector2(0, 30), WATER, 14, 110.0)
				"kiemtoa":
					_ring(unit.x, Color("ff8a5a"), 80.0, 0.5)
				"loiphat":
					_ring(unit.x, Color("d08af0"), 70.0, 0.6)
					_burst(head + Vector2(0, 24), Color("fff3a0"), 14, 140.0)
				"machai":
					_murk = 1.0
					_ring(unit.x, Color("4a3a70"), 110.0, 0.8)
					_burst(head + Vector2(-20, 26), Color("2a1c48"), 26, 190.0)
				"dungu":
					_ring(unit.x, Color("ffe27a"), 90.0, 0.8)
					_burst(head + Vector2(-26, 10), Color("fff3a8"), 16, 110.0)
				"haikhieu":
					_shake = 1.0
					_wave = 0.0
					for i in 4:
						_ring(unit.x, Color("8fe0ff"), 120.0 + i * 90.0, 0.6 + i * 0.25)
					_burst(head + Vector2(-30, 40), WATER, 40, 220.0)
				"sinhsinh":
					_ring(unit.x, LEAF, 90.0, 0.7)
				"mehon":
					_ring(unit.x, Color("c08af0"), 120.0, 0.8)
					_burst(head + Vector2(-10, 20), Color("d8a8ff"), 24, 160.0)
				"mihoac":
					_ring(unit.x, Color("ff9ac8"), 80.0, 0.7)
				"truyhon":
					_ring(unit.x, Color("d8e8f4"), 60.0, 0.5)
				"gieomam":
					_ring(unit.x, LEAF, 80.0, 0.8)
					_burst(Vector2(unit.x - 30, -8), LEAF, 16, 120.0)
				"cuuvi":
					for i in 3:
						_ring(unit.x, FIRE, 50.0 + i * 34.0, 0.5 + i * 0.2)
				"lietdia":
					_shake = 0.8
					_ring(unit.x, FIRE, 190.0, 0.6)
				"phanvu":
					_ring(unit.x, Color("7ac0f0"), 90.0, 0.6)
					_burst(head + Vector2(0, 30), Color("ff5a3a"), 24, 170.0)
				"daphoa":
					_shake = 0.5
					_ring(unit.x, FIRE, 70.0, 0.5)
				"phuntrao":
					_shake = 1.0
					_ring(unit.x, Color("ff5a2a"), 230.0, 0.9)
				"longviem":
					_shake = 0.6
					_ring(unit.x, Color("ffd75e"), 120.0, 0.8)
				"ketqua":
					_shake = 0.8
					for i in 3:
						_ring(unit.x, Color("ffd75e"), 110.0 + i * 80.0, 0.6 + i * 0.25)
				_:
					var node := Skills.node(str(info.id)) if unit.is_hero() else {}
					var ult := Legacy.info(str(info.id))
					if not ult.is_empty():
						for i in 3:
							_ring(unit.x, Color(ult.color), 60.0 + i * 60.0, 0.6 + i * 0.25)
						_burst(head + Vector2(0, 26), Color(ult.color), 26, 170.0)
					elif node.is_empty():
						_ring(unit.x, Color("ff6a4a"), 80.0, 0.7)
					else:
						_ring(unit.x, Color(node.color), 46.0, 0.7)
						_burst(head + Vector2(0, 26), Color(node.color), 10, 90.0)
		"sever":
			# A sword stroke slashing straight down from the sky into the ground.
			_flares.append({"kind": "sever", "x": unit.x, "t": 0.0, "life": SEVER_TIME, "seed": 0})
			for i in 3:
				_ring(unit.x, Color("fff3c0"), 90.0 + i * 80.0, 0.5 + i * 0.2)
			_burst(Vector2(unit.x, -20), Color("ffe9a0"), 46, 260.0)
		"quake":
			# The avatar dissolves into a shockwave ring.
			_flares.append({"kind": "nova", "x": unit.x, "t": 0.0, "life": 0.7, "seed": 0})
			for i in 4:
				_ring(unit.x, Color("ffe08a"), 130.0 + i * 110.0, 0.5 + i * 0.2)
			_burst(Vector2(unit.x + 30, -10), Color("ffd75e"), 50, 280.0)
		"cleave":
			_shake = 0.6
			_flares.append({"kind": "cleave", "x": unit.x, "t": 0.0, "life": CLEAVE_TIME, "seed": 1 if unit.is_ally() else -1})
			_burst(head + Vector2(0, 26), Color("ff5a4a"), 18, 130.0)
		"rebirth":
			_flares.append({"kind": "pillar", "x": unit.x, "t": 0.0, "life": 1.6, "seed": 0})
			_ring(unit.x, Color("8ff5d8"), 60.0, 1.0)
			_burst(Vector2(unit.x, -20), Color("b6ffe8"), 20, 120.0)
		"shade":
			_flares.append({"kind": "shade", "x": unit.x, "y": -unit.fly - 22.0, "t": 0.0, "life": 0.4, "seed": randi()})
		"reap":
			_flares.append({"kind": "reap", "x": unit.x, "y": -unit.fly - 24.0, "t": 0.0, "life": 0.6, "seed": 0})
			_burst(Vector2(unit.x, -unit.fly - 24.0), Color("ff5a6e"), 40, 240.0)
		"fuse":
			for from: float in info.from:
				_streaks.append({"from": from, "to": unit.x, "t": 0.0, "color": Color("8ff0dc")})
			_flares.append({"kind": "pillar", "x": unit.x, "t": 0.0, "life": 1.2, "seed": 0})
			for i in 3:
				_ring(unit.x, Color("8ff0dc"), 60.0 + i * 50.0, 0.7 + i * 0.2)
			_burst(Vector2(unit.x, -30), Color("b8fff0"), 40, 200.0)
		"dream":
			_ring(unit.x, Color("d69aff"), 36.0, 0.9)
			_burst(head + Vector2(0, 20), Color("e8c8ff"), 10, 80.0)
		"awake":
			_flares.append({"kind": "shatter", "x": unit.x, "y": -unit.fly - 24.0, "t": 0.0, "life": 0.55, "seed": 12})
			_ring(unit.x, Color("f0d0ff"), 90.0, 0.6)
			_burst(head + Vector2(0, 22), Color("e0b0ff"), 24, 200.0)
		"chosen":
			var pick: Dictionary = info.pick
			if pick.has("boon"):
				var boon: Dictionary = Legacy.BOONS[pick.boon]
				_popup(head, Loc.t(boon.name), Color(boon.color), 13, 1.8)
				_burst(head + Vector2(0, 26), Color(boon.color), 26, 150.0)
				return
			var door: Dictionary = Legacy.DOORS[pick.door]
			if pick.door == "trap":
				_flares.append({"kind": "spikes", "x": unit.x, "y": -26.0, "reach": 70.0, "t": 0.0, "life": 0.5, "seed": 16})
				_popup(head, "-%d%%" % int(door.hurt), Color("ff8f7a"), 15, 1.0)
				unit.flash = 1.0
			_burst(Vector2(unit.x, -26), Color(door.color), 24, 150.0)
		"inherit":
			# The remnant soul dissolves into light and the inheritance enters the hero.
			_title = {}
			banner(Loc.t("BATTLE_INHERIT") % Loc.t(Legacy.info(info.id).name))
			_banner_time = 5.0
			_flares.append({"kind": "pillar", "x": unit.x, "t": 0.0, "life": PILLAR_TIME, "seed": 0})
			_burst(head + Vector2(0, 26), _trial_tint(), 40, 190.0)
		"learned":
			banner(Loc.t("BATTLE_LEARNED") % [Loc.t(Data.HEROES[unit.hero].name), Loc.t(Legacy.info(sim.state.heroes[unit.hero].ults.keys()[-1]).name)])
			_banner_time = 5.0
			if unit in sim.heroes and not unit.dead:
				_flares.append({"kind": "pillar", "x": unit.x, "t": 0.0, "life": PILLAR_TIME, "seed": 0})
				_ring(unit.x, GOLD, 90.0, 1.2)
		"blink":
			_streaks.append({"from": float(info.from), "to": unit.x, "t": 0.0})
			_burst(Vector2(unit.x - 26, -24), Color("ff5a6e"), 12, 150.0)
		"dodge":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_DODGE"), Color("cfb0ff"), 11, 0.6)
		"curl":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_CURL"), Color("cfe0f4"), 11, 0.9)
			_ring(unit.x, Color("bcd0f0"), 30.0, 0.5)
		"unroll":
			_ring(unit.x, SAND, 30.0, 0.4)
			_burst(Vector2(unit.x, -8), SAND, 14, 130.0)
		"burrow":
			_burst(Vector2(unit.x, -8), SAND, 14, 120.0)
		"emerge":
			_ring(unit.x, SAND, 34.0, 0.5)
			_burst(Vector2(unit.x, -8), SAND, 20, 160.0)
		"relic":
			# Announce the name of the treasure that just took effect, so the player knows what it is helping with.
			_popup(head + Vector2(0, -4), Relics.title(info.index), RelicArt.RUNE, 11, 1.1)
			_ring(unit.x, RelicArt.RUNE, 32.0, 0.6)
		"bite":
			_mate_since = 0.0
			_mate_goal = maxf(unit.x, info.target.x - 30.0)
		"mate":
			_play_mate(unit, info.id, info.targets)
		"invoke":
			_play_relic(unit, head, info.index)
		"lure":
			_flares.append({"kind": "hook", "x": float(info.from), "to": unit.x, "t": 0.0, "life": 0.4, "seed": 0})
			_burst(Vector2(unit.x, -22.0), Color("bff4ff"), 10, 110.0)
		"mend":
			_ring(unit.x, Color("8affd0"), 24.0, 0.6)
			_burst(Vector2(unit.x + 16, -30), Color("b6fff0"), 8, 70.0)
		"blast":
			# Spines bursting out of the pufferfish that just exploded.
			var big: bool = info.big
			if big:
				_shake = 0.8
			var middle := Vector2(unit.x, -unit.fly - unit.size * Sprites.frames(unit.kind)[0].get_height() * 0.5)
			_flares.append({"kind": "spikes", "x": middle.x, "y": middle.y, "reach": 250.0 if big else Data.BLAST_RADIUS + 14.0, "t": 0.0, "life": 0.5 if big else 0.35, "seed": 20 if big else 10})
			_ring(unit.x, Color("ffd070"), 150.0 if big else Data.BLAST_RADIUS, 0.5)
			_burst(middle, Color("fff0b0"), 26 if big else 12, 200.0 if big else 130.0)
		"deflate":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_DEFLATE"), Color("bff4ff"), 12, 1.0)
			_burst(head + Vector2(0, 26), WATER, 24, 170.0)
		"frenzy":
			_burst(head + Vector2(0, 8), Color("ff5a4a"), 6, 70.0)
		"hook":
			var prey: Sim.Unit = info.target
			_flares.append({"kind": "hook", "x": float(info.from), "to": prey.x, "t": 0.0, "life": 0.4, "seed": 0})
			_popup(Vector2(prey.x, -58.0), Loc.t("BATTLE_HOOK"), Color("ffe27a"), 11, 0.8)
			_burst(Vector2(prey.x, -22.0), Color("fff3a8"), 10, 110.0)
		"bubble":
			var guarded: Sim.Unit = info.target
			_ring(guarded.x, WATER, 30.0, 0.6)
			_burst(Vector2(unit.x - 12, -unit.fly - 26.0), WATER, 8, 70.0)
		"grip":
			_ring(unit.x, Color("ff8a5a"), 40.0, 0.6)
			_burst(Vector2(unit.x, -unit.fly - 20.0), Color("ff8a5a"), 14, 120.0)
		"grow":
			_ring(unit.x, LEAF, 30.0, 0.5)
			_burst(head + Vector2(0, 16), LEAF, 8, 80.0)
		"split":
			_ring(unit.x, Color("c08af0"), 34.0, 0.5)
			_burst(Vector2(unit.x, -14), Color("d8a8ff"), 16, 120.0)
		"camo":
			_burst(Vector2(unit.x, -unit.fly - 20.0), LEAF, 12, 110.0)
		"taunt":
			_popup(head + Vector2(0, 2), Loc.t("BATTLE_TAUNT"), Color("ff9a6a"), 12, 1.0)
			for i in 2:
				_ring(unit.x, Color("ff7a4a"), 70.0 + i * 60.0, 0.5 + i * 0.2)
		"seed":
			var blessed: Sim.Unit = info.target
			_ring(blessed.x, LEAF, 24.0, 0.6)
			_burst(Vector2(blessed.x, -blessed.fly - 30.0), Color("d8ffb0"), 8, 70.0)
		"regrow":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_REGROW"), LEAF, 12, 1.0)
			_ring(unit.x, LEAF, 44.0, 0.7)
			_burst(head + Vector2(0, 24), LEAF, 18, 130.0)
		"fruit":
			_burst(Vector2(unit.x, -unit.fly - 12.0), Color("ffd75e"), 10, 90.0)
		"ripen":
			_popup(Vector2(unit.x, -unit.fly - 30.0), Loc.t("BATTLE_RIPEN"), Color("ffd75e"), 11, 0.9)
			_burst(Vector2(unit.x, -unit.fly - 12.0), Color("ffd75e"), 16, 150.0)
		"spores":
			_spore = 1.0
		"turn":
			_play_turn(unit, str(info.id))
		"merge":
			_streaks.append({"from": float(info.from), "to": unit.x, "t": 0.0, "color": Color("ffc85a")})
			_popup(head, "+" + Data.fmt(info.amount), Color("8fe388"), 12, 0.9)
			_ring(unit.x, Color("ffd94a"), 60.0, 0.6)
			_burst(Vector2(unit.x, -24), Color("ffc85a"), 16, 130.0)
		"shell":
			_flares.append({"kind": "shatter", "x": unit.x, "y": -unit.fly - 34.0, "t": 0.0, "life": 0.55, "seed": 12})
			_burst(Vector2(unit.x, -unit.fly - 34.0), Color("ff5a72"), 34, 210.0)
			_ring(unit.x, Color("ff5a72"), 90.0, 0.6)
			if info.broken:
				_popup(head + Vector2(0, 4), Loc.t("BATTLE_SHELL_BROKEN"), Color("9be7ff"), 13, 1.2)
		"pounce":
			var caught: Sim.Unit = info.target
			_streaks.append({"from": float(info.from), "to": unit.x, "t": 0.0, "color": Color("dfe8f4")})
			_flares.append({"kind": "reap", "x": caught.x, "y": -26.0, "t": 0.0, "life": 0.6, "seed": 0})
			_burst(Vector2(caught.x, -26), Color("ff6a5a"), 26, 210.0)
			_poses[unit] = 0.8
			_shake = 1.0
		"kneel":
			_ring(unit.x, Color("ff6a5a"), 60.0, 0.7)
			_burst(Vector2(unit.x, -6), Color("8a8498"), 16, 110.0)
		"stand":
			_shake = 0.8
			_popup(head, Loc.t("BATTLE_REGROW"), Color("ff9a8a"), 13, 1.2)
			_flares.append({"kind": "pillar", "x": unit.x, "t": 0.0, "life": 1.2, "seed": 0})
			_burst(Vector2(unit.x, -30), Color("ff6a5a"), 34, 200.0)
		"ward":
			_burst(Vector2(unit.x, -46.0), GOLD, 14, 150.0)
			if info.left == 0:
				_flares.append({"kind": "shatter", "x": unit.x, "y": -46.0, "t": 0.0, "life": 0.55, "seed": 10})
				_ring(unit.x, GOLD, 100.0, 0.6)
		"mark":
			_popup(Vector2(unit.x, -66.0), Loc.t("BATTLE_GRUDGE"), Color("e0a8ff"), 12, 1.0)
			_ring(unit.x, Color("c06af0"), 40.0, 0.8)
		"curse":
			_burst(Vector2(unit.x, -30.0), Color("c06af0") if info.landed else Color("d8d0e8"), 30 if info.landed else 10, 200.0 if info.landed else 90.0)
			if info.landed:
				_flares.append({"kind": "shatter", "x": unit.x, "y": -30.0, "t": 0.0, "life": 0.5, "seed": 9})
				_shake = maxf(_shake, 0.5)
		"venomburst":
			_ring(unit.x, Color("8affc0"), 26.0 + 10.0 * int(info.layers), 0.45)
			_burst(Vector2(unit.x, -unit.fly - 22.0), Color("8affc0"), 8 + 5 * int(info.layers), 180.0)
		"shards":
			_shake = 1.0
			_flares.append({"kind": "spikes", "x": unit.x, "y": -40.0, "reach": 260.0, "t": 0.0, "life": 0.5, "seed": 18})
			for i in 2:
				_burst(Vector2(unit.x, -40.0), [Color("d09a38"), Color("ffe08a")][i], 26, 280.0)
		"petal":
			_burst(head + Vector2(randf_range(-20, 20), 10), Color("ff9a6a"), 12, 100.0)
		"soar":
			_gust = maxf(_gust, 0.6)
			_burst(Vector2(unit.x, -10.0), SAND, 24, 170.0)
		"drop":
			_shake = 0.6
			_ring(unit.x, SAND, 90.0, 0.5)
			_burst(Vector2(unit.x, -8.0), SAND, 30, 190.0)
		"swoop":
			var struck: Sim.Unit = info.target
			_streaks.append({"from": float(info.from), "to": unit.x, "t": 0.0, "color": Color("ffe6b0")})
			_ring(struck.x, Color("ffd9a0"), 80.0, 0.5)
			_burst(Vector2(struck.x, -10.0), SAND, 30, 230.0)
			_poses[unit] = 0.7
			_shake = 0.9
		"swallow":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_SWALLOW"), Color("ff9a8a"), 13, 1.2)
			_streaks.append({"from": info.target.x, "to": unit.x, "t": 0.0, "color": Color("ff8a7a")})
			_burst(Vector2(info.target.x, -24.0), Color("ff8a7a"), 20, 150.0)
			_poses[unit] = 0.7
		"spit":
			_burst(Vector2(info.target.x, -24.0), Color("c8f07a"), 24, 170.0)
			_poses[unit] = 0.5
		"unclamp":
			_burst(Vector2(unit.x - 30.0, -24.0), Color("ff8a5a"), 20, 170.0)
			_ring(unit.x - 30.0, Color("ff8a5a"), 60.0, 0.4)
		"discharge":
			_shake = 1.0
			_poses[unit] = 0.7
			for i in 3:
				_ring(unit.x, Color("fff3a0"), 90.0 + i * 80.0, 0.4 + i * 0.15)
			_burst(head + Vector2(0, 26), Color("fff3a0"), 34, 230.0)
		"coil":
			_ring(info.target.x, Color("5a6ad0"), 40.0, 0.6)
			_burst(Vector2(info.target.x, -8.0), Color("2a1c48"), 18, 150.0)
		"uncoil":
			_burst(Vector2(unit.x, -16.0), Color("2a1c48"), 14, 120.0)
		"surface":
			_murk = maxf(_murk, 0.4)
			_burst(Vector2(unit.x, -30.0), Color("2a1c48"), 34, 190.0)
			_ring(unit.x, Color("5a6ad0"), 90.0, 0.6)
		"lamp":
			_flares.append({"kind": "shatter", "x": unit.x - 44.0, "y": -76.0, "t": 0.0, "life": 0.55, "seed": 12})
			_burst(Vector2(unit.x - 44.0, -76.0), Color("8affe0"), 30, 210.0)
		"chomp":
			_shake = 0.9
			_poses[unit] = 0.7
			_flares.append({"kind": "reap", "x": info.target.x, "y": -26.0, "t": 0.0, "life": 0.6, "seed": 0})
			_burst(Vector2(info.target.x, -24.0), Color("ff5a5a"), 26, 210.0)
		"part":
			_burst(Vector2(unit.x, -30.0), Color("b48aea"), 30, 190.0)
			_ring(unit.x, Color("b48aea"), 80.0, 0.6)
		"root":
			_burst(Vector2(unit.x, -6.0), Color("94603a"), 26, 150.0)
			_ring(unit.x, LEAF, 90.0, 0.8)
		"uproot":
			_shake = 0.8
			_burst(Vector2(unit.x, -8.0), Color("94603a"), 36, 220.0)
			_ring(unit.x, Color("d8a868"), 90.0, 0.5)
		"season":
			var petal := Color("ffb0d8") if info.id == "bloom" else Color("a8825a")
			for i in 2:
				_burst(head + Vector2(0, 24 + i * 16), petal, 22, 150.0)
			_ring(unit.x, petal, 80.0, 0.8)
		"hunt":
			_ring(unit.x, Color("ff6a5a"), 44.0, 0.4)
			if info.blocked:
				_popup(Vector2(unit.x, -66.0), Loc.t("BATTLE_BLOCK"), Color("9be7ff"), 12, 0.9)
		"whip":
			_shake = 1.0
			for ally in sim.friends():
				if not ally.dead:
					_flares.append({"kind": "spikes", "x": ally.x, "y": -8.0, "reach": 46.0, "t": 0.0, "life": 0.4, "seed": 7})
					_burst(Vector2(ally.x, -8.0), Color("94603a"), 12, 170.0)
		"tails":
			_shake = 0.6
			for i in 3:
				_burst(Vector2(unit.x + 40.0, -30.0 - i * 16.0), [Color("ff5a2a"), FIRE, Color("ffe27a")][i], 16, 200.0)
			_ring(unit.x, FIRE, 100.0, 0.6)
		"heat":
			_burst(Vector2(unit.x - 30.0, -50.0), Color("ffe27a"), 18, 190.0)
			_ring(unit.x, Color("ffb03a"), 40.0 + 12.0 * int(info.count), 0.5)
			_shake = maxf(_shake, 0.3)
		"quench":
			_burst(Vector2(unit.x - 30.0, -50.0), Color("c8d0dc"), 26, 120.0)
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_QUENCH"), Color("9be7ff"), 12, 1.1)
		"omen":
			_shake = 1.2
			for ally in sim.friends():
				if not ally.dead:
					_flares.append({"kind": "pillar", "x": ally.x, "t": 0.0, "life": 0.7, "seed": 0})
					_flares.append({"kind": "geyser", "x": ally.x, "t": 0.0, "life": 0.5, "seed": 1})
					_burst(Vector2(ally.x, -20.0), FIRE, 16, 220.0)
		"calm":
			_burst(head + Vector2(0, 20), Color("c8d0dc"), 16, 120.0)
		"fly":
			_gust = maxf(_gust, 0.6)
			_burst(Vector2(unit.x + _shift(unit), -20.0), FIRE, 30, 200.0)
		"pass":
			_shake = maxf(_shake, 0.7)
		"souldive":
			_shake = maxf(_shake, 0.8)
			_ring(unit.x, SOUL_FIRE[1], 130.0, 0.5)
		"soulhit":
			_shake = maxf(_shake, 0.6)
			_burst(head + Vector2(0, 26), SOUL_FIRE[2], 16, 220.0)
			_burst(head + Vector2(0, 30), SOUL_FIRE[1], 12, 170.0)
		"choke":
			_popup(head + Vector2(0, 18), Loc.t("BATTLE_CHOKE"), Color("9be7ff"), 13, 1.4)
			_burst(head + Vector2(-20, 40), Color("8a8a9a"), 24, 140.0)
		"soulfire":
			_jet = {"unit": unit, "t": 0.0, "cut": -1.0}
			_shake = maxf(_shake, 0.7)
			for i in 3:
				_ring(unit.x - 60.0, SOUL_FIRE[1], 110.0 + i * 90.0, 0.6 + i * 0.25)
		"ascend":
			_ascend = {"x": unit.x + _shift(unit), "fly": unit.fly, "size": unit.size, "t": 0.0}
			_shake = 1.2
			for i in 4:
				_ring(unit.x, Color("ffe9a0"), 120.0 + i * 110.0, 0.8 + i * 0.3)
			_burst(Vector2(unit.x, -50.0), Color("d8f8ff"), 60, 260.0)
		"crumble":
			_shake = 0.7
			_burst(Vector2(unit.x + _shift(unit), -40.0), Color("f0e8d4"), 50, 200.0)
		"pant":
			_popup(head + Vector2(0, 8), Loc.t("BATTLE_PANT"), Color("8ff0ff"), 12, 1.8)
		"ram":
			var rammed: Sim.Unit = info.target
			_popup(Vector2(rammed.x, -62.0), Loc.t("BATTLE_RAM"), Color("ffb06a"), 12, 0.9)
			_ring(rammed.x, FIRE, 56.0, 0.4)
			_burst(Vector2(rammed.x + 14.0, -20.0), FIRE, 20, 190.0)
			_shake = maxf(_shake, 0.35)
		"drum":
			_popup(head + Vector2(0, 2), Loc.t("BATTLE_DRUM"), Color("ffb06a"), 12, 1.0)
			for i in 3:
				_ring(unit.x, Color("ffb04a"), 60.0 + i * 70.0, 0.4 + i * 0.2)
		"ashes":
			_popup(Vector2(unit.x, -30.0), Loc.t("BATTLE_ASHES"), Color("d8c8c8"), 11, 0.9)
			_burst(Vector2(unit.x, -12.0), Color("a89aa0"), 14, 90.0)
		"rekindle":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_REKINDLE"), Color("ffc46a"), 12, 1.0)
			_ring(unit.x, FIRE, 50.0, 0.6)
			_burst(Vector2(unit.x, -16.0), FIRE, 24, 170.0)
		"impact":
			# A body cultivator's heavy punch; a big one cracks space.
			var big: bool = info.big
			_shake = maxf(_shake, 1.2 if big else 0.35)
			_ring(unit.x - 8.0, Color("fff3c0"), 150.0 if big else 60.0, 0.55 if big else 0.4)
			_burst(Vector2(unit.x - 8.0, -unit.fly - 24.0), Color("ffd75e") if big else Color("ffb04a"), 40 if big else 16, 270.0 if big else 180.0)
			if big:
				_flares.append({"kind": "crack", "x": unit.x - 14.0, "y": -unit.fly - 32.0, "t": 0.0, "life": 0.8, "seed": randi() % 100})
		"pact":
			_bonds[info.from] = BOND_TIME
		"laststand":
			_shake = 0.6
			_shout(head + Vector2(0, -10), Loc.t("BATTLE_LASTSTAND"))
			_ring(unit.x, BLOOD, 90.0, 0.6)
		"standup":
			_popup(head + Vector2(0, -6), Loc.t("BATTLE_STANDUP"), Color("9ff5a8"), 13, 1.2)
			_ring(unit.x, Color("8ff5a8"), 60.0, 0.7)
			_burst(head + Vector2(0, 26), Color("b6ffb8"), 16, 110.0)
		"smash":
			_flares.append({"kind": "geyser", "x": unit.x, "t": 0.0, "life": 0.5, "seed": 1 if info.big else 0})
			_ring(unit.x, FIRE, 60.0 if info.big else 36.0, 0.4)
			_burst(Vector2(unit.x, -8.0), Color("ffb04a"), 18 if info.big else 8, 190.0)
		"gallop":
			_flares.append({"kind": "gallop", "x": unit.x, "unit": unit, "t": 0.0, "life": GALLOP_TIME, "seed": 0})
		"inhale":
			_popup(head + Vector2(0, 18), Loc.t("BATTLE_WEAKPOINT"), Color("8ff0ff"), 12, 1.8)
		"breath":
			_jet = {"unit": unit, "t": 0.0, "cut": -1.0}
			_shake = 1.0
			for i in 4:
				_ring(unit.x - 70.0, FIRE, 120.0 + i * 90.0, 0.6 + i * 0.25)
		"charm":
			_popup(head + Vector2(0, 4), Loc.t("BATTLE_CHARM"), Color("ff9ac8"), 12, 1.0)
			_burst(head + Vector2(0, 20), Color("ff9ac8"), 14, 100.0)
		"shield":
			_ring(unit.x, Color("8fe0ff"), 34.0, 0.6)
		"trophy":
			# The picture of the item that has just helped, floating up. The same one not again while it still shows.
			if not _flares.any(func(f: Dictionary) -> bool: return f.kind == "trophy" and f.id == info.id and f.unit == unit):
				_flares.append({"kind": "trophy", "id": info.id, "unit": unit, "x": head.x, "y": maxf(head.y - 6.0, 22.0 - HEIGHT), "t": 0.0, "life": TROPHY_TIME, "seed": 0})
			_ring(unit.x, TROPHY, 30.0, 0.4)
		"peak":
			_show_secret(unit, info.id, info.look)
		"boar":
			_flares.append({"kind": "boar", "x": unit.x, "t": 0.0, "life": BOAR_TIME, "seed": 1 if info.get("back", false) else 0})
		"skyfire":
			_shake = maxf(_shake, 0.7)
			for foe in sim.enemies:
				if not foe.dead and foe.x < Sim.WIDTH:
					_flares.append({"kind": "geyser", "x": foe.x, "t": 0.0, "life": 0.5, "seed": 1})
					_burst(Vector2(foe.x, -20.0 - foe.fly), FIRE, 10, 180.0)
		"arrow":
			_flares.append({"kind": "arrow", "x": unit.x, "y": -unit.fly - 20.0, "from": Vector2(info.from.x, -40.0), "t": 0.0, "life": ARROW_TIME, "seed": 0})
		"bolt":
			_flares.append({"kind": "bolt", "x": unit.x, "y": -unit.fly - 14.0, "t": 0.0, "life": BOLT_TIME, "seed": randi()})
			_ring(unit.x, Color("ffe27a"), 34.0, 0.4)
			_burst(Vector2(unit.x, -unit.fly - 14.0), Color("fff3a0"), 10, 150.0)
		"river":
			_flares.append({"kind": "river", "x": unit.x + 20.0, "to": minf(unit.x + 340.0, Sim.WIDTH), "t": 0.0, "life": RIVER_TIME, "seed": 0})
		"burst":
			_ring(unit.x, Color("c8f07a"), 70.0, 0.5)
			_burst(Vector2(unit.x, -unit.fly - 16.0), Color("c8f07a"), 18, 160.0)
		"summon":
			_ring(unit.x, Color("8ff0dc"), 40.0, 0.8)
			_burst(Vector2(unit.x, -18 - unit.fly), Color("8ff0dc"), 14, 90.0)
		"death":
			if not _ascend.is_empty() and "longhon" in unit.begun:
				return
			_corpses.append({"flip": _flipped(unit), "kind": _look(unit) if unit.staged else unit.kind, "x": unit.x + _shift(unit), "fly": unit.fly, "size": unit.size, "t": 0.0})
			_burst(head + Vector2(0, 28), Color("cfd8c4"), 8, 80.0)
		"coin":
			_popup(head + Vector2(0, 16), "+%s" % Data.fmt(info.amount), Color("ffd75e"), 11, 1.0)
		"level":
			var level := int(sim.state.heroes[unit.hero].level)
			if sim.state.at_cap(unit.hero):
				_note(unit.hero, head, "%s!" % sim.state.realm_text(unit.hero), GOLD, info)
				_ring(unit.x, Color("ffd75e"), 60.0, 1.2)
				_burst(head + Vector2(0, 20), Color("ffd75e"), 26, 130.0)
			elif Data.is_milestone(level):
				_note(unit.hero, head, "%s!" % sim.state.realm_text(unit.hero), Color("b6f0a0"), info)
				_ring(unit.x, Color("b6f0a0"), 44.0, 0.9)
				_burst(head + Vector2(0, 20), Color("b6f0a0"), 18, 110.0)
			else:
				_note(unit.hero, head, Loc.t("BATTLE_LEVEL_UP") % level, Color("9be7ff"), info, true)
				_burst(head + Vector2(0, 20), Color("9be7ff"), 12, 90.0)
		"breakthrough":
			var realm: String = Loc.t(Data.REALMS[int(sim.state.heroes[unit.hero].realm)])
			_title = {}
			banner(Loc.t("BATTLE_BREAK_BANNER") % [Loc.t(Data.HEROES[unit.hero].name), realm])
			_banner_time = 4.0
			if unit in sim.heroes and not unit.dead:
				_notes.erase(unit.hero)
				_note(unit.hero, head, Loc.t("BATTLE_BREAK") % realm, GOLD, info)
				_flares.append({"kind": "pillar", "x": unit.x, "t": 0.0, "life": PILLAR_TIME, "seed": 0})
				for i in 3:
					_ring(unit.x, Color("ffd75e"), 60.0 + i * 50.0, 1.0 + i * 0.3)
				_burst(head + Vector2(0, 26), Color("ffe9a0"), 40, 190.0)
		"stage_start":
			_show_title(info.night, info.stage)
		"fury":
			_shake = 0.8
			banner(Loc.t("BATTLE_TOWER_FURY"))
		"boss_intro", "stele":
			_title = {}
			_alert = {}
			_banner_time = 0.0
		"box_open":
			_shake = 1.0
			_burst(Vector2(BOX_X, -30), Color("fff0a8"), 34, 190.0)
			for item: Dictionary in info.items:
				var color: Color = RelicArt.RUNE if item.has("relic") else _trophy_color(item.trophy) if item.has("trophy") else Alchemy.describe(item).color
				_burst(Vector2(BOX_X, -30), color, 8, 150.0)
		"wipe":
			var lost := int(info.night)
			if info.trial >= 0:
				banner(Loc.t("BATTLE_TRIAL_WIPE") % Loc.t(Data.HEROES[info.trial].name))
				return
			if info.tower > 0:
				banner(Loc.t("BATTLE_TOWER_WIPE") % info.tower)
				return
			if info.secret >= 0:
				var name: String = Loc.t(Alchemy.SECRETS[info.secret].name)
				banner(Loc.t("BATTLE_WIPE_SECRET") % [info.scene - 1, name] if info.scene > 1 else Loc.t("BATTLE_WIPE_LEAVE") % name)
				return
			banner(Loc.t("BATTLE_WIPE") % Data.scene_label(lost - 1) if lost > 1 else Loc.t("BATTLE_WIPE_FIRST"))


## A boss changes stage: the name of the stage shows beside it.
func _play_turn(unit: Sim.Unit, id: String) -> void:
	_shake = 1.0
	_poses[unit] = Data.TURN_TIME + 0.3
	var tone := Color(ACT_COLORS.get(id, "ff5a3a"))
	# Beside the boss, on the side it is not about to run to.
	_alert = {"name": Loc.t(Data.BOSS_ACTS[id].name), "color": tone, "x": 172.0 if id == "xungtran" else 590.0, "t": 0.0}
	for i in 3:
		_ring(unit.x, tone, 70.0 + i * 60.0, 0.6 + i * 0.25)
	_burst(Vector2(unit.x + _shift(unit), -unit.fly - 36.0), tone, 34, 210.0)
	if id == "lotxac":
		_husks.append({"kind": unit.kind, "x": unit.x, "size": unit.size, "flip": _flipped(unit), "t": 0.0})
	if id in NEW_FORMS:
		_flares.append({"kind": "pillar", "x": unit.x + _shift(unit), "t": 0.0, "life": 1.6, "seed": 0})


func _popup(pos: Vector2, text: String, color: Color, size: int, life: float) -> void:
	if _popups.size() > 40:
		_popups.pop_front()
	_popups.append({"pos": pos, "text": text, "color": color, "size": size, "life": life, "t": 0.0})


## Shout a skill name. If it lands where a name is already showing, move it up or down a row to avoid overlap.
func _shout(pos: Vector2, text: String) -> void:
	var half := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x * 0.5
	var spots: Array[float] = []
	for row in 5:
		spots.append(pos.y - row * 14.0)
	for row in range(1, 4):
		spots.append(pos.y + row * 14.0)
	for y in spots:
		if y < -HEIGHT + 10.0:
			continue
		var blocked := _popups.any(func(p: Dictionary) -> bool:
			return p.has("half") and absf(p.pos.x - pos.x) < p.half + half + 4.0 and absf(p.pos.y - y) < 13.0)
		if not blocked:
			pos.y = y
			break
	_popup(pos, text, Color("ffe9a0"), 12, 1.1)
	_popups[-1].half = half


## On consecutive level-ups, add the numbers into the panel already showing, keeping the new layer name if any.
func _note(hero: int, pos: Vector2, title: String, color: Color, gain: Dictionary, minor := false) -> void:
	var note := {"title": title, "minor": minor, "color": color, "pos": pos, "hp": float(gain.hp), "atk": float(gain.atk), "t": 0.0}
	if _notes.has(hero):
		var old: Dictionary = _notes[hero]
		note.hp += old.hp
		note.atk += old.atk
		if minor and not old.minor:
			note.title = old.title
			note.color = old.color
			note.minor = false
	_notes[hero] = note


func _burst(pos: Vector2, color: Color, count: int, power: float) -> void:
	for i in count:
		var angle := randf() * TAU
		_sparks.append({
			"pos": pos, "vel": Vector2.from_angle(angle) * power * randf_range(0.4, 1.0) + Vector2(0, -20),
			"color": color, "t": 0.0, "life": randf_range(0.25, 0.6), "gravity": 160.0,
		})


# --- Drawing -----------------------------------------------------------------

func _draw() -> void:
	if sim == null:
		return
	_sunlight = Color.WHITE.lerp(_sun_tone("ground"), _dry) * Color.WHITE.lerp(_sea_tone("ground"), _wet) * Color.WHITE.lerp(_wood_tone("ground"), _wood) * Color.WHITE.lerp(_fire_tone("ground"), _fire)
	_glow = maxf(float(_key(SEA_KEYS, _depth, "glow")) * _wet, float(_key(FOREST_KEYS, _grove, "glow")) * _wood)
	_glow = maxf(_glow, float(_key(VOLCANO_KEYS, _climb, "glow")) * _fire)
	if backdrop:
		_draw_backdrop()
	_draw_scenery()
	_draw_blood_moon()
	_draw_omen()
	if _lamp > 0.0:
		_shroud(Color("04141c"), 0.5 * _lamp)
	if _soul > 0.0:
		_shroud(Color("0c1440"), 0.62 * _soul)
	if _gloom > 0.0:
		_shroud(Color("0a0618"), 0.6 * _gloom)
	_draw_domain()
	_draw_lotus()
	_draw_dusk()
	_draw_titan()
	var intro := sim.phase == Sim.Phase.INTRO
	if intro:
		_draw_units()
		_draw_boss_intro(sim.scene_time())
		return
	if sim.phase == Sim.Phase.STELE:
		_draw_units()
		_draw_stele(sim.scene_time())
		return
	for ring in _rings:
		_draw_ring(ring)
	for corpse in _corpses:
		_draw_corpse(corpse)
	for streak in _streaks:
		_draw_streak(streak)
	_draw_lair()
	for zone in sim.zones:
		_draw_zone(zone)
	_draw_mirror()
	for husk in _husks:
		_draw_husk(husk)
	_draw_jet(1.0)
	_draw_units()
	_draw_lair_front()
	_draw_mist()
	_draw_abyss()
	_draw_lotus_front()
	_draw_ascend()
	for flare in _flares:
		_draw_flare(flare)
	_draw_phoenix()
	_draw_breath()
	_draw_charge()
	_draw_windup()
	if sim.phase == Sim.Phase.CHOICE:
		_draw_choice()
	if sim.phase == Sim.Phase.BOX:
		_draw_box(sim.scene_time())
	for shot in sim.shots:
		_draw_shot(shot)
	_draw_sand()
	_draw_water()
	_draw_haze()
	_draw_ash()
	for spark in _sparks:
		var alpha: float = 1.0 - spark.t / spark.life
		draw_rect(Rect2(spark.pos.round(), Vector2(3, 3)), Color(spark.color, alpha))
	for popup in _popups:
		var fade := clampf((popup.life - popup.t) * 4.0, 0.0, 1.0)
		_text(popup.pos, popup.text, popup.size, Color(popup.color, fade))
	_draw_notes()
	if sim.phase == Sim.Phase.BOX:
		_draw_cards(sim.scene_time())
	_draw_alert()
	_draw_title()
	if _banner_time > 0.0:
		_text(Vector2(Sim.WIDTH * 0.5, -HEIGHT + 20.0), _banner, 17, Color("ffe9a0", minf(1.0, _banner_time * 2.0)))


## The whole team often gains a layer at once, so the panels are spread out horizontally to avoid overlapping.
func _draw_notes() -> void:
	var notes := _notes.values()
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.x < b.pos.x)
	var xs: Array[float] = []
	var drift := 0.0
	var top := -72.0
	var last_half := 0.0
	for note: Dictionary in notes:
		var half := maxf(76.0, _font.get_string_size(note.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) * 0.5
		xs.append(note.pos.x if xs.is_empty() else maxf(note.pos.x, xs[-1] + last_half + half + NOTE_GAP))
		drift += (xs[-1] - note.pos.x) / notes.size()
		top = minf(top, note.pos.y - 36.0)
		last_half = half
	top = maxf(top, -HEIGHT + 20.0)
	for i in notes.size():
		var note: Dictionary = notes[i]
		var fade := clampf((NOTE_TIME - note.t) * 3.0, 0.0, 1.0)
		var at := Vector2(xs[i] - drift, top + 6.0 * (1.0 - minf(1.0, note.t * 3.0)))
		_text(at, note.title, 12, Color(note.color, fade))
		_text(at + Vector2(0, 14), Loc.t("UI_STAT_HP") + " " + Data.fmt_gain(note.hp), 11, Color(Color("8fe388"), fade))
		_text(at + Vector2(0, 28), Loc.t("UI_STAT_ATK") + " " + Data.fmt_gain(note.atk), 11, Color(Color("ffb27a"), fade))


func _draw_units() -> void:
	_draw_pact()
	var ahead := sim.mate != null and (_mate_reach() > 0.05 or _mate_rise > 0.05)
	if not ahead:
		_draw_mate()
	for unit in sim.enemies:
		_draw_unit(unit)
	for i in range(sim.heroes.size() - 1, -1, -1):
		if not sim.heroes[i].dead or sim.is_shade(sim.heroes[i]):
			_draw_unit(sim.heroes[i])
	for prop in sim.props:
		_draw_unit(prop)
	_draw_ghosts()
	for pet in sim.pets:
		_draw_unit(pet)
	_draw_grudge()
	_draw_curses()
	if ahead:
		# Out biting: in front of everyone.
		_draw_mate()


## Under the Blood Moon the sky turns dark red, with a huge moon behind the pack.
func _draw_blood_moon() -> void:
	if _moon <= 0.0:
		return
	_shroud(Color("3a0612"), 0.62 * _moon)
	var at := Vector2(560.0, -HEIGHT + 38.0 + 30.0 * (1.0 - _moon))
	draw_circle(at, 36.0 + sin(_time * 1.6) * 2.0, Color("ff3a2a", 0.16 * _moon))
	draw_circle(at, 26.0, Color("8a1420", _moon))
	draw_circle(at, 24.0, Color("d8323a", _moon))
	for spot: Array in [[-8.0, -6.0, 5.0], [7.0, 4.0, 6.0], [-3.0, 11.0, 3.5], [10.0, -10.0, 3.0]]:
		draw_circle(at + Vector2(spot[0], spot[1]), spot[2], Color("a81e2c", _moon))


## The tiger's mist: banks of fog drifting in front of everyone, with its eyes wandering inside.
func _draw_mist() -> void:
	if _mist <= 0.0:
		return
	_shroud(Color("c8d8e4"), 0.34 * _mist)
	for i in 16:
		var at := Vector2(fposmod(i * 97.0 + _time * (14.0 + i % 4 * 7.0), Sim.WIDTH + 160.0) - 80.0, -12.0 - float((i * 37) % 74))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 58.0 + i % 3 * 16.0, Color("eef4fa", 0.2 * _mist))
		draw_set_transform(Vector2.ZERO)
	var gaze := Vector2(470.0 + sin(_time * 0.7) * 130.0, -62.0 + sin(_time * 1.9) * 8.0)
	var wide := 0.0 if fposmod(_time, 2.6) < 0.16 else 1.0
	for way: float in [-1.0, 1.0]:
		var eye := gaze + Vector2(way * 13.0, 0)
		draw_circle(eye, 11.0, Color("ffb020", 0.18 * _mist))
		draw_colored_polygon([eye + Vector2(-7, -way * 2.0), eye + Vector2(0, -4.0 * wide - 0.5), eye + Vector2(7, way * 2.0), eye + Vector2(0, 4.0 * wide + 0.5)], Color("ffb020", _mist))
		draw_rect(Rect2(eye - Vector2(1, 3.0 * wide), Vector2(2, 6.0 * wide)), Color("23253a", _mist))


## The skin the snake king crawled out of: pale, empty, sinking to the ground.
func _draw_husk(husk: Dictionary) -> void:
	var texture := Sprites.frames(husk.kind)[0]
	var fade := clampf((HUSK_TIME - husk.t) * 0.6, 0.0, 1.0)
	var size: Vector2 = texture.get_size() * husk.size * Vector2(1.0 + minf(husk.t, 2.0) * 0.06, 1.0 - minf(husk.t, 2.0) * 0.24)
	var rect := Rect2((Vector2(husk.x + 46.0 - size.x * 0.5, husk.size - size.y)).round(), size)
	if husk.flip:
		rect.size.x = -size.x
	draw_texture_rect(texture, rect, false, Color(0.62, 0.66, 0.6, 0.75 * fade))
	draw_texture_rect(Sprites.frames(husk.kind, true)[0], rect, false, Color(0.93, 0.95, 0.85, 0.5 * fade))


## The name of the boss's new stage.
func _draw_alert() -> void:
	if _alert.is_empty():
		return
	var fade := clampf(minf(_alert.t * 5.0, (ALERT_TIME - _alert.t) * 2.0), 0.0, 1.0)
	var at := Vector2(_alert.x, -HEIGHT + 16.0)
	_text(at, str(_alert.name).to_upper(), 14, Color(Color(_alert.color).lightened(0.25), fade))


## The cactus elder in bloom: a flower for each one left, swaying on its head and arms.
func _draw_blooms(unit: Sim.Unit, foot: Vector2, size: Vector2) -> void:
	for i in unit.blooms:
		var at: Vector2 = foot + size * [Vector2(-0.02, -0.98), Vector2(0.4, -0.78), Vector2(-0.36, -0.6)][i] + Vector2(sin(_time * 2.0 + i) * 1.5, 0)
		var wide := 9.0 + sin(_time * 3.0 + i * 2.0)
		draw_circle(at, wide + 5.0, Color("ffb070", 0.2))
		for petal in 6:
			var out := Vector2.from_angle(petal * TAU / 6.0 + _time * 0.3) * wide * 0.62
			draw_circle(at + out, wide * 0.5 + 1.0, INK)
		for petal in 6:
			var out := Vector2.from_angle(petal * TAU / 6.0 + _time * 0.3) * wide * 0.62
			draw_circle(at + out, wide * 0.5, Color("ff7a5a") if petal % 2 == 0 else Color("ffa07a"))
		draw_circle(at, wide * 0.36, Color("ffe27a"))


## The elder's paper wards, circling him; around a hero they come from his talisman.
func _draw_wards(count: int, foot: Vector2, size: Vector2) -> void:
	for i in count:
		var angle := _time * 1.8 + i * TAU / count
		var at := foot + Vector2(cos(angle) * size.x * 0.62, -size.y * 0.5 + sin(angle) * size.y * 0.16)
		var lit := 0.72 + 0.28 * sin(angle)
		var paper := Rect2(at + Vector2(-6, -13), Vector2(12, 26))
		draw_circle(at, 17.0, Color("ffd75e", 0.14))
		draw_rect(paper.grow(1.0), INK)
		draw_rect(paper, Color("ffe08a") * Color(lit, lit, lit))
		for row: Array in [[-9, 6], [-5, 2], [-2, 8], [2, 2], [5, 6], [9, 2]]:
			draw_rect(Rect2(at + Vector2(-row[1] * 0.5, row[0]), Vector2(row[1], 2)), Color("c0281e"))


## Grudge: a violet eye over whoever is cursed, its ring closing as time runs out.
func _draw_grudge() -> void:
	for foe in sim.enemies:
		for caught in foe.held:
			_draw_pincer(caught)
		if foe.info.has("coil") or foe.victim == null or foe.dead or foe.victim.stance in ["eaten", "lured"]:
			continue
		if "liepan" in foe.begun:
			_draw_reticle(foe)
			continue
		var at := Vector2(foe.victim.x, -76.0 + sin(_time * 4.0) * 1.5)
		var left := clampf(foe.victim_left / Data.GRUDGE_TIME, 0.0, 1.0)
		draw_circle(at, 11.0, Color("2a0c3a", 0.85))
		draw_arc(at, 11.0, -PI * 0.5, -PI * 0.5 + TAU * left, 28, Color("d08af0"), 2.5)
		draw_colored_polygon([at + Vector2(-7, 0), at + Vector2(0, -4), at + Vector2(7, 0), at + Vector2(0, 4)], Color("f0d8ff"))
		draw_circle(at, 2.5, Color("8a1ab0"))


## The crab's claw closed around a hero.
func _draw_pincer(caught: Sim.Unit) -> void:
	var at := Vector2(caught.x, -26.0 + sin(_time * 18.0))
	for way: float in [-1.0, 1.0]:
		var turn := PI * 0.5 + way * PI * 0.5
		draw_arc(at, 27.0, turn - 1.25, turn + 1.25, 18, INK, 11.0)
		draw_arc(at, 27.0, turn - 1.2, turn + 1.2, 18, Color("e0a030"), 7.0)
		draw_arc(at, 28.5, turn - 1.1, turn + 0.2, 12, Color("ffd97a"), 2.0)


## The elf king's mark: a red sight closing on its prey.
func _draw_reticle(hunter: Sim.Unit) -> void:
	var left := clampf(hunter.victim_left / Data.HUNT_TIME, 0.0, 1.0)
	var at := Vector2(hunter.victim.x, -28.0)
	var wide := 15.0 + 26.0 * left
	draw_arc(at, wide, _time * 1.5, _time * 1.5 + TAU, 32, INK, 4.5)
	draw_arc(at, wide, _time * 1.5, _time * 1.5 + TAU, 32, Color("ff5a4a"), 2.0)
	for i in 4:
		var out := Vector2.from_angle(_time * 1.5 + i * PI * 0.5)
		draw_line(at + out * (wide - 7.0), at + out * (wide + 6.0), INK, 5.0)
		draw_line(at + out * (wide - 6.0), at + out * (wide + 5.0), Color("ff5a4a"), 2.5)


## Thunder gathering around the jellyfish queen; grey smoke while she is drained.
func _draw_thunder(unit: Sim.Unit, foot: Vector2, size: Vector2) -> void:
	var middle := foot + Vector2(0, -size.y * 0.55)
	if unit.buff("drained") > 0.0:
		for i in 5:
			var k := fposmod(_time * 0.7 + i * 0.2, 1.0)
			draw_circle(middle + Vector2((i - 2) * 12.0, -size.y * 0.3 - k * 26.0), 4.0 + k * 5.0, Color("8a8a9a", 0.45 * (1.0 - k)))
		return
	var part := minf(1.0, float(unit.charge) / Data.THUNDER_HITS)
	for i in int(part * 9.0) + 1:
		var angle := i * TAU / 9.0 + floorf(_time * 14.0) * 1.7
		var from := middle + Vector2.from_angle(angle) * size * 0.36
		var bend := middle + Vector2.from_angle(angle + 0.25) * size * 0.5
		var to := middle + Vector2.from_angle(angle - 0.1) * size * 0.66
		draw_polyline([from, bend, to], Color("d08af0", 0.7), 3.5)
		draw_polyline([from, bend, to], Color("fff8c8"), 1.5)
	draw_arc(middle, size.y * 0.62, -PI * 0.5, -PI * 0.5 + TAU * part, 40, Color("fff3a0", 0.5 + 0.4 * part), 2.0)


## Lights out: only the angler's lamp is left, and what stands in its light.
func _draw_abyss() -> void:
	if _dark <= 0.0:
		return
	var chief := sim.boss()
	var lamp := Vector2(420.0, -76.0)
	if chief != null:
		lamp = Vector2(chief.x - 44.0, -chief.fly - 82.0)
	const CELL := 12.0
	for row in ceili(HEIGHT / CELL):
		for column in ceili(Sim.WIDTH / CELL):
			var at := Vector2(column * CELL, -HEIGHT + row * CELL)
			var far := ((at + Vector2(CELL, CELL) * 0.5 - lamp) * Vector2(1.0, 1.15)).length()
			var shade := smoothstep(46.0, 190.0, far + sin(_time * 3.0) * 5.0)
			draw_rect(Rect2(at, Vector2(CELL, minf(CELL, -at.y))), Color(0.01, 0.03, 0.07, 0.9 * shade * _dark))
	for i in 3:
		draw_circle(lamp, 12.0 + i * 12.0 + sin(_time * 4.0) * 2.0, Color("8affe0", 0.13 * _dark))


## Tongues of flame behind a boss gone berserk, or behind the Mountain Lord on two legs.
func _draw_fury(unit: Sim.Unit, foot: Vector2, size: Vector2, colors: Array[Color]) -> void:
	for i in 18:
		var k := fposmod(_time * 1.3 + i * 0.377, 1.0)
		var x := (fposmod(i * 0.618, 1.0) - 0.5) * size.x * 0.94 * (1.0 - k * 0.3)
		var wide := 7.0 * (1.0 - k) + 2.0
		draw_rect(Rect2((foot + Vector2(x - wide * 0.5 + sin(_time * 7.0 + i) * 2.0, -4.0 - k * size.y * 1.12)).round(), Vector2(wide, wide + 4.0)), Color(colors[i % colors.size()], 0.75 * (1.0 - k)))


## Blood Pact: whenever someone has a hit taken for them, a thread of blood links them to the body cultivator.
func _draw_pact() -> void:
	var from := sim.heroes.filter(func(unit: Sim.Unit) -> bool: return unit.kind == "quyen" and not unit.dead)
	if from.is_empty():
		_bonds.clear()
		return
	var here := Vector2(from[0].x, -32.0)
	for ally: Sim.Unit in _bonds:
		if ally.dead or not ally in sim.heroes:
			continue
		var left: float = _bonds[ally] / BOND_TIME
		var show := clampf(left * 1.6, 0.0, 1.0)
		var there := Vector2(ally.x, -34.0)
		var bend := Vector2((here.x + there.x) * 0.5, -78.0)
		var line := PackedVector2Array()
		for i in 17:
			line.append(there.bezier_interpolate(bend, bend, here, i / 16.0))
		draw_polyline(line, Color(BLOOD, 0.55 * show), 2.0)
		draw_rect(Rect2(there.bezier_interpolate(bend, bend, here, 1.0 - left) - Vector2(3, 3), Vector2(6, 6)), Color("ffb0a4", show))


## Poses of the body cultivator and the Fist Sage: wind-up just before striking, punch, or arms crossed taking
## hits. Tattoos follow Blood Fury.
func _fist_look(unit: Sim.Unit) -> String:
	var pose := ""
	var flurry := false
	var charging := false
	for shot in sim.shots:
		if shot.source == unit and shot.style == "fist":
			flurry = flurry or not shot.big
			charging = charging or (shot.big and shot.t < 0.0)
	if charging:
		pose = "_da"
	elif flurry:
		pose = "_danh" if int(_time * 18.0) % 2 == 0 else "_da"
	elif unit.lunge > 0.05:
		pose = "_danh"
	elif unit.buff("steady") > 0.0:
		pose = "_do"
	elif sim.phase == Sim.Phase.FIGHT and not unit.moving and unit.stun <= 0.0 and unit.cooldown > 0.0 and unit.cooldown < 0.16:
		pose = "_da"
	return unit.kind + pose + ("@%d" % _blood_level(unit) if unit.is_hero() else "")


static func _blood_level(unit: Sim.Unit) -> int:
	return Data.BLOOD_STEPS.filter(func(step: float) -> bool: return unit.blood >= step).size()


## Eight Wastes War Body: grows at the start, shrinks back when about to end.
func _body_scale(unit: Sim.Unit) -> float:
	if unit.body <= 0.0:
		return 1.0
	var length := Legacy.value("quyen_the", "time", 1) if unit.is_hero() else Sim.MASTER_BODY
	var grown := 0.7 if unit.is_hero() else 0.35
	return 1.0 + grown * clampf(minf((length - unit.body) * 2.5, unit.body * 2.5), 0.0, 1.0)


## Blood Fury flames rising around the body, and the vajra halo while guarding. Drawn behind the hero.
func _draw_blood_aura(unit: Sim.Unit, foot: Vector2, big: float) -> void:
	var hot := _blood_level(unit) == 3 or unit.body > 0.0 or unit.buff("haste") > 0.0
	if hot:
		for i in 14:
			var k := fposmod(_time * 1.1 + i / 14.0, 1.0)
			var x := (float(i * 37 % 76) - 38.0) * big * (1.0 - k * 0.35)
			draw_rect(Rect2(foot + Vector2(x - 2.0, -6.0 - k * 70.0 * big), Vector2(3.0 + 2.0 * (1.0 - k), 6.0)), Color(1.0, 0.35 + 0.2 * (i % 3), 0.25, 0.65 * (1.0 - k)))


func _draw_blood_front(unit: Sim.Unit, foot: Vector2, height: float) -> void:
	var core := foot + Vector2(0, -height * 0.5)
	if unit.buff("steady") > 0.0:
		var show := clampf(unit.buffs.steady[1] * 4.0, 0.0, 1.0)
		var shell := PackedVector2Array()
		for i in 9:
			shell.append(core + Vector2.from_angle(i * TAU / 8.0 + PI / 8.0) * Vector2(41, 39))
		draw_colored_polygon(shell.slice(0, 8), Color(GOLD, 0.16 * show))
		draw_polyline(shell, Color("fff0b4", 0.9 * show), 2.0)
	if unit.last > 0.0:
		# Fight Past Death: the red ring drains; when it runs out the hero falls for real.
		var left := unit.last / maxf(0.1, unit.mod("last"))
		draw_arc(core, 42.0, 0.0, TAU, 40, Color(INK, 0.6), 5.0)
		draw_arc(core, 42.0, -PI * 0.5, -PI * 0.5 + TAU * left, 40, Color("ff4a4a"), 3.5)


# --- Chapter title ------------------------------------------------------------

func _draw_title() -> void:
	if _title.is_empty():
		return
	var length := TITLE_SCENE if _title.scene else TITLE_STAGE
	if _title_time >= length:
		return
	var show := smoothstep(0.0, 0.45, _title_time) * (1.0 - smoothstep(length - 0.6, length, _title_time))
	var middle := Sim.WIDTH * 0.5
	if not _title.scene:
		_draw_rules(middle, -HEIGHT + 24.0, 86.0, 120.0 * show, show)
		_text(Vector2(middle, -HEIGHT + 32.0), _title.big, 22, Color(GOLD, show))
		if _title.small != "":
			_text(Vector2(middle, -HEIGHT + 50.0), _title.small, 12, Color("ff9d86", show))
		return
	var day := _is_day()
	var ink := DAY_INK if day else NIGHT_INK
	if _is_desert():
		ink = DESERT_INK
	elif _is_ocean():
		ink = OCEAN_INK
	elif _is_forest():
		ink = FOREST_INK
	elif _is_volcano():
		ink = VOLCANO_INK
	if sim.state.secret >= 0:
		ink = Color(Alchemy.SECRETS[sim.state.secret].tint).darkened(0.72)
	elif _in_trial():
		ink = _trial_tint().darkened(0.8)
	_draw_band(-HEIGHT, 0.0, ink, 0.88 * show)
	# The sun or moon rises behind the scene name.
	var orb := Vector2(middle, -76.0 + 34.0 * (1.0 - smoothstep(0.0, 1.1, _title_time)))
	if _is_ocean():
		# A pearl floats up in the middle of a ring of bubbles.
		for i in 10:
			var out := Vector2.from_angle(i * TAU / 10.0 + _title_time * 0.5) * (48.0 + sin(_title_time * 2.0 + i) * 3.0)
			draw_arc(orb + out, 3.0 + float(i % 3), 0, TAU, 10, Color(WATER, 0.6 * show), 1.0)
		draw_circle(orb, 39.0, Color("3a9cc0", show))
		draw_circle(orb, 33.0, Color("8fdcec", show))
		draw_circle(orb + Vector2(-11, -12), 9.0, Color("f0ffff", 0.85 * show))
	elif _is_forest():
		# A cross-section of an ancient tree trunk with its wood rings, leaves circling around.
		for i in 8:
			var out := Vector2.from_angle(i * TAU / 8.0 + _title_time * 0.3)
			var side := out.orthogonal() * 5.0
			draw_colored_polygon([orb + out * 42.0 - side, orb + out * 56.0, orb + out * 42.0 + side], Color(LEAF, 0.85 * show))
		draw_circle(orb, 39.0, Color("5a3a22", show))
		draw_circle(orb, 34.0, Color("b88a54", show))
		for ring in 3:
			draw_arc(orb, 8.0 + ring * 9.0, 0, TAU, 28, Color("8a6238", 0.85 * show), 2.0)
	elif _is_volcano():
		# A volcano crater seen from above: a black rock rim around a boiling lava lake, fire spouting in all directions.
		for i in 14:
			var out := Vector2.from_angle(i * TAU / 14.0 + _title_time * 0.2)
			var tall := 9.0 + absf(sin(_title_time * 5.0 + i * 1.9)) * 9.0
			var side := out.orthogonal() * 6.0
			draw_colored_polygon([orb + out * 38.0 - side, orb + out * (40.0 + tall), orb + out * 38.0 + side], Color("ff5a2a", 0.9 * show))
			draw_colored_polygon([orb + out * 38.0 - side * 0.5, orb + out * (39.0 + tall * 0.55), orb + out * 38.0 + side * 0.5], Color("ffd75e", 0.9 * show))
		draw_circle(orb, 39.0, Color("2a1a22", show))
		draw_circle(orb, 31.0, Color("c8321c", show))
		draw_circle(orb, 26.0, Color("ff7a2a", show))
		for i in 5:
			var pulse := fposmod(_title_time * 0.7 + i * 0.23, 1.0)
			draw_circle(orb + Vector2.from_angle(i * 2.4) * 13.0, 7.0 * sin(pulse * PI), Color("ffe27a", show))
	elif day:
		for i in 12:
			var ray := Vector2.from_angle(i * TAU / 12.0 + _title_time * 0.25)
			draw_line(orb + ray * 43.0, orb + ray * (51.0 + i % 2 * 5.0), Color("ffd98a", 0.55 * show), 4.0)
		draw_circle(orb, 39.0, Color("e08a3c", show))
		draw_circle(orb, 33.0, Color("f0a84e", show))
	else:
		draw_circle(orb, 47.0, Color("f7e7a6", 0.10 * show))
		draw_circle(orb, 39.0, Color("3a4668", show))
		draw_circle(orb + Vector2(-13, -9), 6.0, Color("465379", show))
		draw_circle(orb + Vector2(15, 12), 8.0, Color("465379", show))
	var gap := maxf(118.0, _font.get_string_size(_title.big, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x * 0.5 + 14.0)
	_draw_rules(middle, -76.0, gap, minf(170.0, middle - gap - 20.0) * show, show)
	_text(Vector2(middle, -62.0), _title.big, 38, Color(GOLD, show))
	var late := smoothstep(0.5, 1.0, _title_time) * show
	_text(Vector2(middle, -34.0), _title.small, 17, Color("f4f8fb", late))
	_text(Vector2(middle, -14.0), _title.foot, 11, Color("d8ecf0" if day else "9fb4c4", late))


## A dark band running across the screen, fading at both ends.
func _draw_band(top: float, bottom: float, color: Color, alpha: float) -> void:
	var clear := Color(color, 0.0)
	var full := Color(color, alpha)
	var edge := 130.0
	var right := Sim.WIDTH
	draw_polygon([Vector2(0, top), Vector2(edge, top), Vector2(edge, bottom), Vector2(0, bottom)], [clear, full, full, clear])
	draw_rect(Rect2(edge, top, right - edge * 2.0, bottom - top), full)
	draw_polygon([Vector2(right - edge, top), Vector2(right, top), Vector2(right, bottom), Vector2(right - edge, bottom)], [full, clear, clear, full])


func _draw_rules(middle: float, y: float, gap: float, length: float, alpha: float) -> void:
	for side: float in [-1.0, 1.0]:
		var from := Vector2(middle + side * gap, y)
		draw_line(from, from + Vector2(side * length, 0), Color(TEXT_DARK, alpha), 5.0)
		draw_line(from, from + Vector2(side * length, 0), Color("d9a94a", alpha), 2.0)
		draw_circle(from, 4.0, Color("d9a94a", alpha))


# --- Boss intro ---------------------------------------------------------------

func _draw_boss_intro(t: float) -> void:
	var show := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(Sim.INTRO_TIME - 0.4, Sim.INTRO_TIME, t))
	draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("0b1120", 0.86 * show))
	var boss := sim.boss()
	# A red aura and streaks of light running horizontally behind the boss.
	var giant := boss.is_giant()
	var aura := Vector2(boss.x + _shift(boss), -44.0 if giant else -30.0)
	var spread := 1.5 if giant else 1.0
	draw_circle(aura, 70.0 * spread + sin(t * 5.0) * 4.0, Color("c8402f", 0.16 * show))
	draw_circle(aura, 48.0 * spread, Color("e8703f", 0.16 * show))
	for i in 14:
		var y := -HEIGHT + 20.0 + float((i * 41) % 88)
		var x := fposmod(float(i * 113) - t * (300.0 + float((i * 67) % 240)), Sim.WIDTH + 160.0) - 80.0
		draw_line(Vector2(x, y), Vector2(x + 70.0, y), Color("ff9a5c", 0.16 * show), 2.0)
	var bar := 13.0 * show
	draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, bar), Color.BLACK)
	draw_rect(Rect2(0, -bar, Sim.WIDTH, bar), Color.BLACK)
	_draw_unit(boss)

	var info: Dictionary = Data.ENEMIES[boss.kind]
	var middle := 262.0 if giant else 290.0
	_draw_running_name(Loc.t(boss.title if boss.title != "" else str(info.name)).to_upper(), Vector2(middle, -52), 36, t)
	var late := smoothstep(1.3, 1.7, t) * show
	draw_rect(Rect2(middle - 150.0 * late, -43, 300.0 * late, 2), Color("ff9a5c", late))
	var night := sim.state.night
	var rank_name := Loc.t("BATTLE_GIANT_OF") % Data.chapter(night) if giant else Loc.t("BATTLE_BOSS_OF") % Data.scene_label(night)
	var place := Data.night_name(night)
	if sim.state.tower > 0:
		rank_name = Loc.t("BATTLE_TOWER_BOSS") % sim.state.tower
		place = Loc.t("UI_TOWER")
	elif sim.state.secret >= 0:
		rank_name = Loc.t("BATTLE_BOSS_OF_SECRET") % sim.state.secret_scene
		place = "%s · %s" % [Loc.t(Alchemy.SECRETS[sim.state.secret].name), Loc.t(Alchemy.SECRETS[sim.state.secret].scenes[sim.state.secret_scene - 1])]
	elif _in_trial():
		rank_name = Loc.t(sim._master().title)
		place = Loc.t("UI_TRIAL_PLACE")
	_text(Vector2(middle, -24), "%s · %s" % [rank_name, place], 13, Color("ffd9b0", late))


# --- The Mystic Heaven Stele descends -----------------------------------------

## The player just activated a treasure: shout its name big, each with its own style of light.
func _play_relic(unit: Sim.Unit, head: Vector2, index: int) -> void:
	_shout(head + Vector2(0, -12), Relics.title(index) + "!")
	_flares.append({"kind": "invoke", "x": unit.x, "y": head.y - 18.0, "index": index, "t": 0.0, "life": 1.1, "seed": 0})
	match str(Relics.RELICS[index].id):
		"salau":
			for ally in sim.heroes:
				_ring(ally.x, GOLD, 40.0, 0.7)
				_burst(Vector2(ally.x, -26.0), Color("f0c070"), 10, 90.0)
		"tramsa":
			_shake = 0.8
			for i in 4:
				_ring(unit.x, Color("f4dc9a"), 140.0 + i * 130.0, 0.6 + i * 0.2)
			for foe in sim.enemies:
				_burst(Vector2(foe.x, -30.0), Color("f4dc9a"), 8, 80.0)
		"quykhu":
			_ring(unit.x, Color("8fe0c0"), 170.0, 0.8)
		"nghichlan":
			for foe in sim.enemies:
				_ring(foe.x, Color("ff8a5a"), 46.0, 0.7)
				_burst(Vector2(foe.x, -30.0), Color("ffb870"), 12, 120.0)


## The Reverse Scale Mirror is shining: every enemy shows a red glint under its feet.
func _draw_mirror() -> void:
	if sim.mirror <= 0.0:
		return
	var show := minf(1.0, sim.mirror)
	for foe in sim.enemies:
		if not foe.dead and not foe.buried:
			draw_arc(Vector2(foe.x + _shift(foe), -4.0), 20.0 + sin(_time * 8.0) * 2.0, PI, TAU, 18, Color("ff8a5a", 0.75 * show), 2.0)
			draw_circle(Vector2(foe.x + _shift(foe), -16.0), 24.0, Color("ff7a4a", 0.14 * show))


## Sandy wind rises before the Stele falls, and the impact on the ground.
func _watch_stele() -> void:
	if sim.phase != Sim.Phase.STELE:
		_stele_down = false
		return
	var t := sim.scene_time()
	if _is_desert():
		_gust = maxf(_gust, smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(Sim.STELE_LAND, Sim.STELE_LAND + 2.0, t)))
	if t >= Sim.STELE_LAND and not _stele_down:
		_stele_down = true
		_shake = 1.0
		_ring(STELE_X, RelicArt.RUNE, 150.0, 0.9)
		_ring(STELE_X, Color("fff3c0"), 90.0, 0.6)
		_burst(Vector2(STELE_X, -6), SAND if _is_desert() else Color("9fb0b8"), 34, 210.0)


## The sky darkens, a rift of light opens, the Stele falls, then its lines of text light up one by one; once read,
## the Stele dissolves into mist.
func _draw_stele(t: float) -> void:
	var fade := 1.0 - smoothstep(Sim.STELE_TIME - 1.6, Sim.STELE_TIME - 0.3, t)
	var show := smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(Sim.STELE_TIME - 0.6, Sim.STELE_TIME, t))
	draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("0b1120", 0.84 * show))
	var beam := smoothstep(0.7, 1.7, t) * fade
	if beam > 0.0:
		for wide: float in [1.0, 0.55]:
			var half := 74.0 * wide * beam
			var tone := Color(RelicArt.RUNE, 0.16 * beam)
			draw_polygon(
				[Vector2(STELE_X - half * 0.35, -HEIGHT), Vector2(STELE_X + half * 0.35, -HEIGHT), Vector2(STELE_X + half, 0), Vector2(STELE_X - half, 0)],
				[tone, tone, Color(tone, 0.02), Color(tone, 0.02)])
	for ring in _rings:
		_draw_ring(ring)
	var fall := clampf((t - 1.7) / (Sim.STELE_LAND - 1.7), 0.0, 1.0)
	if fall > 0.0:
		var stone := Vector2(RelicArt.STONE)
		var top := lerpf(-HEIGHT - stone.y, -stone.y + 1.0, fall * fall)
		var at := Vector2(STELE_X - stone.x * 0.5 + sin(t * 60.0) * 2.5 * _shake, top).round()
		var levels: Array[int] = []
		levels.resize(Relics.RELICS.size())
		RelicArt.draw(self, at, 1.0, levels, t, fade, (t - Sim.STELE_LAND - 0.4) / 0.4)
	if _shake > 0.5:
		draw_circle(Vector2(STELE_X, -20), 130.0 * (1.0 - _shake) + 40.0, Color("e8fffb", (_shake - 0.5) * 0.9))
	if fade < 1.0 or t > Sim.STELE_LAND:
		# Glowing dust rising around the Stele, thicker as it dissolves.
		for i in 26:
			var rise := fposmod(t * (0.22 + (i * 37 % 10) * 0.03) + i * 0.137, 1.0)
			var x := STELE_X - 62.0 + float((i * 53) % 124) + sin(t * 1.6 + i) * 4.0
			var strength := sin(rise * PI) * lerpf(1.0, 0.35, fade) * show
			draw_rect(Rect2(Vector2(x, -rise * 112.0).round(), Vector2(2, 2)), Color(RelicArt.RUNE, strength))
	_draw_sand()
	for spark in _sparks:
		draw_rect(Rect2(spark.pos.round(), Vector2(3, 3)), Color(spark.color, 1.0 - spark.t / spark.life))

	# The Stele's name is carved letter by letter, followed by two lines about its origin.
	var middle := 262.0
	var text := Loc.t("BATTLE_STELE_NAME").to_upper()
	var left := middle - _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x * 0.5
	for i in text.length():
		var cut := clampf((t - Sim.STELE_LAND - 0.5 - i * 0.06) / 0.35, 0.0, 1.0) * fade
		if cut <= 0.0 or text[i] == " ":
			continue
		var pos := Vector2(left + _font.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x, -58.0)
		draw_string_outline(_font, pos, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 7, Color("0d2a30", cut))
		draw_string(_font, pos, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(Color("f4fffd").lerp(RelicArt.RUNE, cut), cut))
	var line := smoothstep(4.3, 4.9, t) * fade
	draw_rect(Rect2(middle - 170.0 * line, -49, 340.0 * line, 2), Color(RelicArt.RUNE, line))
	_text(Vector2(middle, -29), Loc.t("BATTLE_STELE_LORE"), 13, Color("e4f2f0", line))
	_text(Vector2(middle, -11), Loc.t("BATTLE_STELE_VEIL"), 12, Color(RelicArt.RUNE, smoothstep(5.8, 6.4, t) * fade))


## Each letter runs in from the right, stops long enough to be read, then zips off to the left.
func _draw_running_name(text: String, center: Vector2, size: int, t: float) -> void:
	var total := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var left := center.x - total * 0.5
	for i in text.length():
		var enter := clampf((t - 0.3 - i * 0.05) / 0.5, 0.0, 1.0)
		var leave := clampf((t - (Sim.INTRO_TIME - 0.75) - i * 0.015) / 0.45, 0.0, 1.0)
		if enter <= 0.0 or leave >= 1.0 or text[i] == " ":
			continue
		var rest := left + _font.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var x := lerpf(Sim.WIDTH + 40.0, rest, 1.0 - pow(1.0 - enter, 3.0)) - leave * leave * (Sim.WIDTH + 60.0)
		var pos := Vector2(x, center.y)
		if enter < 1.0 or leave > 0.0:
			draw_string(_font, pos + Vector2(16, 0), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("ff7a4a", 0.35))
		draw_string_outline(_font, pos, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color("3a0f12"))
		draw_string(_font, pos, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("fff0cf").lerp(Color("ffb066"), 0.5 + 0.5 * sin(t * 4.0 - i * 0.5)))


# --- Treasure Box -------------------------------------------------------------

func _draw_box(t: float) -> void:
	var opened := t >= Sim.BOX_OPEN_AT
	var fall := clampf(t / 0.45, 0.0, 1.0)
	var y := -HEIGHT * (1.0 - fall * fall)
	if t > 0.45 and t < 0.75:
		y = -sin((t - 0.45) / 0.3 * PI) * 9.0
	var wobble := 0.0
	if t > 0.8 and not opened:
		wobble = sin(t * 55.0) * 4.0 * (t - 0.8) / (Sim.BOX_OPEN_AT - 0.8)
	var texture := Sprites.frames("box")[1 if opened else 0]
	var size := texture.get_size() * 3.0
	if opened:
		var glow := 0.75 + 0.25 * sin(t * 6.0)
		for i in 5:
			var angle := -PI * 0.5 + (i - 2) * 0.33 + sin(t * 1.4) * 0.06
			var tip := Vector2(BOX_X, -24) + Vector2.from_angle(angle) * 100.0
			var side := Vector2.from_angle(angle + PI * 0.5) * 13.0
			draw_polygon([Vector2(BOX_X, -24), tip + side, tip - side], [Color("fff0a8", 0.4 * glow), Color("fff0a8", 0.0), Color("fff0a8", 0.0)])
	draw_texture_rect(texture, Rect2((Vector2(BOX_X - size.x * 0.5 + wobble, y - size.y + 3.0)).round(), size), false)
	if _shake > 0.6:
		draw_circle(Vector2(BOX_X, -24), 90.0 * (1.0 - _shake) + 30.0, Color("fffbe0", (_shake - 0.6) * 1.8))


## Three cards spin randomly, then stop one by one on the real items.
func _draw_cards(t: float) -> void:
	var since := t - Sim.BOX_OPEN_AT
	if since < 0.0:
		return
	var fade := 1.0 - smoothstep(Sim.BOX_TIME - 0.35, Sim.BOX_TIME, t)
	var card := Vector2(128, 62)
	# A treasure and an egg together make five cards: shift the row left so it stays on the strip.
	var center := minf(BOX_X, Sim.WIDTH - sim.box_items.size() * 68.0)
	for i in sim.box_items.size():
		var item: Dictionary = sim.box_items[i]
		var rise := 1.0 - pow(1.0 - clampf((since - i * 0.08) / 0.4, 0.0, 1.0), 3.0)
		var middle := Vector2(BOX_X, -30).lerp(Vector2(center + (i - (sim.box_items.size() - 1) * 0.5) * 136.0, -HEIGHT + card.y * 0.5 + 3.0), rise)
		var stop := 0.9 + i * 0.6
		var settled := since >= stop
		var color := Color.WHITE
		var icon: Texture2D
		var title := ""
		var foot := ""
		var rare := false
		if item.has("relic"):
			# The treasure gradually emerges from its faint shadow on the Stele.
			var index := Relics.find(item.relic)
			var clear := clampf((since - stop) / 0.8, 0.0, 1.0)
			color = RelicArt.RUNE.lerp(GOLD, clear)
			icon = RelicArt.blend(index, Relics.Level.VEILED, Relics.Level.FOUND, clear, _time)
			title = Relics.title(index)
			foot = Loc.t("LOOT_RELIC_FOOT") % (index + 1)
			rare = true
		elif item.has("trophy"):
			# A boss always drops its own item, so nothing spins here: only how many copies counts.
			var id: String = item.trophy
			color = _trophy_color(id)
			icon = TrophyArt.icon(id)
			title = Trophies.title(id)
			foot = _trophy_note(item)
			rare = int(item.count) > 1 or not sim.state.trophies.has(id)
		else:
			var shown := item
			if not settled and item.kind == "egg":
				shown = {"kind": "egg", "id": int(since * 16.0) % Companions.SPECIES.size()}
			elif not settled and sim.state.secret >= 0:
				var roll := int(since * 16.0) + i * 2
				shown = {"kind": ["core", "seed", "recipe", "gold"][roll % 4], "id": sim.state.secret * (2 if roll % 4 == 1 else 1)}
			var info := Alchemy.describe(shown)
			color = info.color
			icon = Sprites.goods_icon(info.icon, info.tint)
			title = info.name
			foot = "+" + Data.fmt(float(item.count)) if item.kind == "gold" else info.foot
			rare = item.kind in ["recipe", "egg"]
		var pop := 1.0 + 0.14 * maxf(0.0, 1.0 - (since - stop) * 5.0) if settled else 1.0
		var size := card * rise * pop
		var rect := Rect2((middle - size * 0.5).round(), size)
		if settled and rare:
			draw_rect(rect.grow(5.0 + sin(t * 6.0) * 1.5), Color(color, 0.3 * fade))
		draw_rect(rect.grow(2.0), Color(TEXT_DARK, fade))
		draw_rect(rect, Color(color, fade))
		draw_rect(rect.grow(-2.0), Color(color.darkened(0.76), fade))
		if rise < 0.98:
			continue
		# Eggs are taller than wide.
		var shape := icon.get_size() * 32.0 / maxf(icon.get_width(), icon.get_height())
		draw_texture_rect(icon, Rect2((middle + Vector2(-shape.x * 0.5, 2.0 - shape.y)).round(), shape), false, Color(1, 1, 1, fade))
		if settled:
			var title_size := 12
			while title_size > 8 and _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > card.x - 10.0:
				title_size -= 1
			_text(middle + Vector2(0, 11), title, title_size, Color(Color.WHITE, fade))
			_text(middle + Vector2(0, 25), foot, 11, Color(color, fade))
			if int(item.get("count", 1)) > 1 and item.has("trophy"):
				_corner(rect.position + Vector2(6, 13), "×%d" % int(item.count), Color(GOLD, fade))
		else:
			_text(middle + Vector2(0, 14), "? ? ?", 12, Color(color, fade))


## The color of an item once the copies in this box count.
func _trophy_color(id: String) -> Color:
	return Trophies.rarity_color(maxi(0, sim.state.trophy_rarity(id)))


## What the copies in this box do: a new item, a new rarity, or how far it is to the next one.
func _trophy_note(item: Dictionary) -> String:
	var id: String = item.trophy
	if not sim.state.trophies.has(id):
		return Loc.t("LOOT_TROPHY_NEW")
	var next := sim.state.next_rarity(id)
	var now := int(sim.state.trophies[id])
	if next.is_empty() or not sim.state.trophy_room(id):
		return Loc.t("LOOT_TROPHY_FULL")
	if now + int(item.count) >= int(next.need) and int(next.chapter) == 0:
		return Loc.t("LOOT_TROPHY_UP") % Trophies.rarity_name(next.rarity)
	return "%d/%d" % [mini(now + int(item.count), int(next.need)), next.need]


func _corner(at: Vector2, text: String, color: Color) -> void:
	draw_string_outline(_font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color(TEXT_DARK, color.a))
	draw_string(_font, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _text(center: Vector2, text: String, size: int, color: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(clampf(center.x - width * 0.5, 4.0, Sim.WIDTH - width - 4.0), maxf(center.y, -HEIGHT + 12.0)).round()
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(TEXT_DARK, color.a))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Color between night and day, according to _light.
func _mix(night: Color, day: Color) -> Color:
	return _moody(night.lerp(day, _light))


## In a secret realm all scenery takes on that place's color, keeping its brightness.
func _moody(color: Color) -> Color:
	return color.lerp(Color(_mood_color * (0.25 + color.get_luminance() * 0.75), color.a), 0.6 * _mood) if _mood > 0.0 else color


func _draw_backdrop() -> void:
	var dry_top := _moody(Color(_sun_tone("top"), 0.0))
	var dry_low := _moody(Color(_sun_tone("low"), 0.94))
	# Under the sea, water covers nearly all of the upper area, more so the deeper we go, not left empty like a sky.
	var top := _mix(Color("20203c", 0.0), Color("5fb4e0", 0.0)).lerp(dry_top, _dry).lerp(_moody(Color(_sea_tone("top"), lerpf(0.6, 0.92, _depth))), _wet).lerp(_moody(Color(_wood_tone("top"), lerpf(0.55, 0.9, _grove))), _wood).lerp(_moody(Color(_fire_tone("top"), lerpf(0.45, 0.94, _climb))), _fire)
	var low := _mix(Color("3a5a70", 0.92), Color("cdeaf0", 0.92)).lerp(dry_low, _dry).lerp(_moody(Color(_sea_tone("low"), 0.94)), _wet).lerp(_moody(Color(_wood_tone("low"), 0.94)), _wood).lerp(_moody(Color(_fire_tone("low"), 0.95)), _fire)
	draw_polygon(
		[Vector2(0, -HEIGHT), Vector2(Sim.WIDTH, -HEIGHT), Vector2(Sim.WIDTH, 0), Vector2(0, 0)],
		[top, top, low, low])
	if _dry > 0.0:
		# With a sky backdrop the sun sits behind the mountains and dunes, so it rises and sets behind them.
		_draw_desert_sun(smoothstep(0.5, 1.0, _light) * _dry, 40.0 * (1.0 - smoothstep(0.5, 1.0, _light)))
	# Green mountains fade out, mesas and dunes fade in on entering the desert; going under the sea, it is reefs.
	var land := (1.0 - _dry) * (1.0 - _wet) * (1.0 - _wood) * (1.0 - _fire)
	if land > 0.0:
		_draw_ridge(0.12, 78.0, 26.0, _faded(_mix(Color("3c5672", 0.75), Color("9cc8d4", 0.8)), land))
		_draw_ridge(0.25, 50.0, 20.0, _faded(_mix(Color("2c4a58", 0.9), Color("74b094", 0.92)), land))
	if _wet > 0.0:
		_draw_ridge(0.10, 74.0, 24.0, _faded(_sunlit(Color("46a4c0")), 0.6 * _wet))
		_draw_ridge(0.20, 44.0, 17.0, _faded(_sunlit(Color("2c7c9c")), 0.9 * _wet))
		_draw_dunes(0.30, 13.0, 6.0, _faded(_sunlit(Color("d8cc98")), _wet), _faded(_sunlit(Color("fff8d0")), 0.9 * _wet))
	if _wood > 0.0:
		# Old forest: two distant canopy layers, a row of giant ancient trees, a moss carpet, then foliage overhead.
		_draw_ridge(0.08, 96.0, 15.0, _faded(_sunlit(Color("5fae6a")), 0.55 * _wood))
		_draw_ridge(0.15, 70.0, 20.0, _faded(_sunlit(Color("3f8a52")), 0.8 * _wood))
		_draw_elders(0.22, _faded(_sunlit(Color("2c5a40")), 0.9 * _wood), _faded(_sunlit(Color("3c7450")), 0.9 * _wood))
		_draw_dunes(0.30, 12.0, 5.0, _faded(_sunlit(Color("5a8a48")), _wood), _faded(_sunlit(Color("a8d870")), 0.9 * _wood))
		_draw_canopy(_wood)
	if _fire > 0.0:
		_draw_volcano()
	if _dry > 0.0:
		_draw_mesas(0.10, _faded(_sunlit(Color("b9603e")), 0.85 * _dry), _faded(_sunlit(Color("d8845a")), 0.85 * _dry))
		_draw_dunes(0.18, 34.0, 13.0, _faded(_sunlit(Color("e2a24e")), 0.95 * _dry), _faded(_sunlit(Color("ffd890")), 0.9 * _dry))
		_draw_dunes(0.30, 15.0, 7.0, _faded(_sunlit(Color("f0c070")), _dry), _faded(_sunlit(Color("fff0c0")), 0.9 * _dry))


## A value from a keyframe table (SUN_KEYS, SEA_KEYS) at time at, blended between the two nearest keys.
static func _key(keys: Array[Dictionary], at: float, part: String) -> Variant:
	for i in range(1, keys.size()):
		var next := keys[i]
		if at <= float(next.at):
			var last := keys[i - 1]
			return lerp(last[part], next[part], inverse_lerp(float(last.at), float(next.at), at))
	return keys[-1][part]


## Desert sunlight color at the current time of day.
func _sun_tone(part: String) -> Color:
	return _key(SUN_KEYS, _sun_time, part)


## Sea water color at the current depth.
func _sea_tone(part: String) -> Color:
	return _key(SEA_KEYS, _depth, part)


## Old forest light color at the current depth.
func _wood_tone(part: String) -> Color:
	return _key(FOREST_KEYS, _grove, part)


## Volcano light color at the current altitude.
func _fire_tone(part: String) -> Color:
	return _key(VOLCANO_KEYS, _climb, part)


## Color of an object under the desert sun or under water right now.
func _sunlit(color: Color) -> Color:
	return _moody(Color(minf(color.r * _sunlight.r, 1.0), minf(color.g * _sunlight.g, 1.0), minf(color.b * _sunlight.b, 1.0), color.a))


func _faded(color: Color, alpha: float) -> Color:
	return Color(color, color.a * alpha)


## Distant flat-topped mesas.
func _draw_mesas(depth: float, color: Color, light: Color) -> void:
	var span := 170.0
	var first := int(floor(sim.scroll * depth / span)) - 1
	for i in range(first, first + int(Sim.WIDTH / span) + 3):
		var x := i * span - sim.scroll * depth + float(hash(i * 11 + 3) % 60)
		var width := 70.0 + float(hash(i * 5 + 1) % 50)
		var height := 44.0 + float(hash(i * 17 + 9) % 30)
		draw_colored_polygon([Vector2(x - 14, 0), Vector2(x, -height * 0.55), Vector2(x + 6, -height), Vector2(x + width - 8, -height), Vector2(x + width, -height * 0.5), Vector2(x + width + 18, 0)], color)
		draw_colored_polygon([Vector2(x + 6, -height), Vector2(x + width - 8, -height), Vector2(x + width - 10, -height + 5), Vector2(x + 8, -height + 5)], light)
		if hash(i * 23) % 2 == 0:
			var px := x + width + 30.0
			draw_colored_polygon([Vector2(px - 6, 0), Vector2(px - 3, -height * 0.8), Vector2(px + 5, -height * 0.8), Vector2(px + 9, 0)], color)


## Gentle sand dunes, ridges catching the sun.
func _draw_dunes(depth: float, height: float, wave: float, color: Color, crest: Color) -> void:
	var points := PackedVector2Array([Vector2(Sim.WIDTH, 0), Vector2(0, 0)])
	var line := PackedVector2Array()
	for i in int(Sim.WIDTH / 12.0) + 2:
		var x := i * 12.0
		var at := x + sim.scroll * depth
		var y := -height - sin(at * 0.017) * wave - sin(at * 0.041 + 1.3) * wave * 0.45
		points.append(Vector2(x, y))
		line.append(Vector2(x, y))
	draw_colored_polygon(points, color)
	draw_polyline(line, crest, 1.5)


## Sun or moon in the corner of the sky; it sets and swaps with the other when the chapter changes.
func _draw_sky_orb() -> void:
	var at := Vector2(86.0, -HEIGHT + 30.0)
	var sun := smoothstep(0.5, 1.0, _light)
	var moon := smoothstep(0.5, 1.0, 1.0 - _light)
	if sun > 0.0:
		var spot := at + Vector2(0, 40.0 * (1.0 - sun))
		var mild := sun * (1.0 - _dry) * (1.0 - _wet) * (1.0 - _wood) * (1.0 - _fire)
		draw_circle(spot, 27.0 + sin(_time * 1.3) * 1.5, Color("ffe9a0", 0.22 * mild))
		draw_circle(spot, 18.0, Color("f0a63c", mild))
		draw_circle(spot, 15.5, Color("ffdc6a", mild))
		if _dry > 0.0 and not backdrop:
			_draw_desert_sun(sun * _dry, 40.0 * (1.0 - sun))
	if moon > 0.0:
		for i in 16:
			var twinkle := 0.45 + 0.45 * sin(_time * 1.7 + i * 2.1)
			draw_rect(Rect2(Vector2(20 + (i * 137) % 690, -HEIGHT + 6.0 + (i * 31) % 46), Vector2(2, 2)), Color("f4f6ff", twinkle * moon))
		var spot := at + Vector2(0, 40.0 * (1.0 - moon))
		draw_circle(spot, 24.0, Color("dfe8ff", 0.13 * moon))
		# Crescent moon: the outer arc, then the inner arc joined back to the same two sharp tips.
		var crescent := PackedVector2Array()
		var tilt := -0.45
		for i in 19:
			crescent.append(spot + Vector2.from_angle(tilt + lerpf(0.87, TAU - 0.87, i / 18.0)) * 15.0)
		for i in range(17, 0, -1):
			crescent.append(spot + Vector2(7.0, 0).rotated(tilt) + Vector2.from_angle(tilt + lerpf(1.34, TAU - 1.34, i / 18.0)) * 11.8)
		draw_colored_polygon(crescent, Color("f2ecc8", moon))


## The desert sun covers a full day across ten scenes: rises on the left at scene 1, stands at noon mid-sky at
## scene 5, sets on the right at scene 10. sink: extra sinking while switching between day and night.
func _draw_desert_sun(alpha: float, sink: float) -> void:
	if alpha <= 0.0:
		return
	var high := sin(_sun_time * PI)
	var low := 1.0 - high
	var evening := smoothstep(0.5, 1.0, _sun_time) * low
	var core := Vector2(lerpf(78.0, Sim.WIDTH - 78.0, _sun_time), -34.0 - high * 68.0 + sink)
	# Orange-gold in early morning, harsh white at noon, red at dusk.
	var rim := _moody(Color("f0963c").lerp(Color("ffe08a"), high).lerp(Color("e04a2c"), evening))
	var face := _moody(Color("ffd080").lerp(Color("fff6d0"), high).lerp(Color("ff8a4c"), evening))
	var radius := lerpf(27.0, 20.0, high)
	draw_circle(core, radius * 1.85 + sin(_time * 1.3) * 1.5, Color(rim, (0.10 + 0.08 * low) * alpha))
	draw_circle(core, radius * 1.4, Color(rim, 0.20 * alpha))
	draw_circle(core, radius, Color(rim, alpha))
	draw_circle(core, radius - 3.0, Color(face, alpha))
	draw_circle(core, radius - 9.0, Color(face.lightened(0.45), alpha))
	# Near the horizon, heat haze cuts across the lower half of the sun.
	var haze := smoothstep(0.3, 0.8, low)
	if haze > 0.0:
		for band: Array in [[0.38, 2.0], [0.62, 3.0], [0.86, 2.0]]:
			var drop: float = radius * band[0]
			var half := sqrt(maxf(0.0, radius * radius - drop * drop))
			draw_rect(Rect2(core.x - half, core.y + drop, half * 2.0, band[1]), Color(rim.lerp(Color("ffdc9a"), 0.55), 0.85 * alpha * haze))


## Distant mountain range, scrolling slower than the ground.
func _draw_ridge(depth: float, height: float, wave: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2(Sim.WIDTH, 0), Vector2(0, 0)])
	for i in int(Sim.WIDTH / 20.0) + 1:
		var x := i * 20.0
		var at := x + sim.scroll * depth
		points.append(Vector2(x, -height - sin(at * 0.021) * wave - absf(sin(at * 0.047)) * wave * 0.6))
	draw_colored_polygon(points, color)


## Scenery scrolling with the steps: bamboo forest, stone lanterns, spirit stones, clouds and spirit energy.
func _draw_scenery() -> void:
	_draw_sky_orb()
	_draw_clouds()
	if _wet > 0.0 or _wood > 0.0:
		_draw_shafts()
	if _wet > 0.0:
		_draw_fish()
	var span := 60.0
	var first := int(floor(sim.scroll / span)) - 1
	# The second half of the ocean chapter passes through a sunken ancient city: stone pillars replace wrecks.
	# The second half of the old forest chapter passes through the Vu tribe's land: totem poles replace tree roots.
	# The second half of the volcano chapter passes the ruined earthfire forge: old forges replace obsidian.
	var ruins := Data.scene_of(sim.state.scene_night()) > 5 if sim.state.secret < 0 else sim.state.secret_scene > 2
	for i in range(first, first + int(Sim.WIDTH / span) + 4):
		var x := i * span - sim.scroll + float(hash(i * 7 + 1) % 34)
		if sim.state.tower > 0:
			break
		if _fire > 0.5:
			match hash(i * 31 + 5) % 8:
				0:
					_draw_basalt(x, i)
				1:
					_draw_vent(x, i)
				2 when _climb < 0.75:
					_draw_charred(x, i)
				2:
					_draw_bones(x, Color("d8b0a0"), Color("a87868"))
				3, 6:
					_draw_fire_crystal(x, i)
				4 when ruins:
					_draw_forge(x, i)
				4:
					_draw_obsidian(x, i)
				5:
					_draw_lava_pool(x, i)
				_:
					_draw_rock(x, Color("4a4050"), Color("7a6c7c"))
			continue
		if _wood > 0.5:
			match hash(i * 31 + 5) % 8:
				0:
					_draw_tree(x, i)
				1, 5:
					_draw_fern(x, i)
				2:
					_draw_shroom(x, i)
				3:
					_draw_stump(x, i)
				4 when ruins:
					_draw_totem(x, i)
				4:
					_draw_root(x, i)
				6:
					_draw_bell(x, i)
				_:
					_draw_rock(x, Color("6a7a68"), Color("8fb878"))
			continue
		if _wet > 0.5:
			match hash(i * 31 + 5) % 8:
				0, 1:
					_draw_coral(x, i)
				2, 5:
					_draw_kelp(x, i)
				3:
					_draw_clam(x, i)
				4 when ruins:
					_draw_pillar(x, i)
				4:
					_draw_wreck(x, i)
				6:
					_draw_anemone(x, i)
				_:
					_draw_rock(x, Color("5a7a8c"), Color("8fb4c0"))
			continue
		if _dry > 0.5:
			match hash(i * 31 + 5) % 7:
				0, 1:
					_draw_cactus(x, i)
				2:
					_draw_pillar(x, i)
				3:
					_draw_bones(x)
				5:
					_draw_weed(x, i)
				_:
					_draw_rock(x)
			continue
		match hash(i * 31 + 5) % 6:
			0 when sim.state.secret >= 0:
				_draw_crystal(x)
			0, 1:
				_draw_bamboo(x, i)
			2:
				_draw_lantern(x)
			3:
				_draw_crystal(x)
			4:
				_draw_stone(x)
			_:
				_draw_stone(x)
	if sim.state.tower > 0:
		_draw_gallery()
	_draw_motes()


## Inside the tower: an open gallery of stone columns and hanging lanterns, with the land of this floor beyond it.
func _draw_gallery() -> void:
	var law := Color(Tower.law(sim.state.tower).color)
	var stone := _mix(Color("4a5070"), Color("8f8aa0")).lerp(law, 0.12)
	var light := stone.lightened(0.28)
	var dark := stone.darkened(0.45)
	# Balustrade behind the fighters.
	draw_rect(Rect2(0, -22, Sim.WIDTH, 5), INK)
	draw_rect(Rect2(0, -21, Sim.WIDTH, 3), light)
	var step := 22.0
	var shift := fposmod(sim.scroll * 0.7, step)
	for i in int(Sim.WIDTH / step) + 2:
		var x := roundf(i * step - shift)
		draw_rect(Rect2(x, -17, 7, 14), INK)
		draw_rect(Rect2(x + 1, -17, 5, 14), stone)
	draw_rect(Rect2(0, -5, Sim.WIDTH, 5), dark)
	# Columns, with a lantern in the middle of every bay.
	var span := 156.0
	var first := int(floor(sim.scroll * 0.7 / span)) - 1
	for i in range(first, first + int(Sim.WIDTH / span) + 4):
		var x := roundf(i * span - sim.scroll * 0.7)
		draw_rect(Rect2(x - 11, -HEIGHT, 22, HEIGHT), INK)
		draw_rect(Rect2(x - 9, -HEIGHT, 18, HEIGHT), stone)
		draw_rect(Rect2(x - 7, -HEIGHT, 4, HEIGHT), light)
		draw_rect(Rect2(x + 5, -HEIGHT, 4, HEIGHT), dark)
		for band: float in [-HEIGHT + 14.0, -11.0]:
			draw_rect(Rect2(x - 15, band - 1, 30, 11), INK)
			draw_rect(Rect2(x - 13, band + 1, 26, 7), light)
		# The rune of the law glows on each column.
		var pulse := 0.55 + 0.35 * sin(_time * 2.0 + i)
		draw_rect(Rect2(x - 2, -76, 4, 18), Color(law, pulse))
		draw_rect(Rect2(x - 5, -70, 10, 3), Color(law, pulse))
		var lamp := Vector2(x + span * 0.5 + sin(_time * 1.3 + i) * 2.0, -HEIGHT + 30.0)
		draw_line(Vector2(x + span * 0.5, -HEIGHT + 10.0), lamp, INK, 2.0)
		draw_circle(lamp + Vector2(0, 7), 17.0, Color(law, 0.16 * pulse))
		draw_rect(Rect2((lamp + Vector2(-7, 0)).round(), Vector2(14, 15)), INK)
		draw_rect(Rect2((lamp + Vector2(-5, 2)).round(), Vector2(10, 11)), law.lerp(Color.WHITE, 0.25 + 0.2 * pulse))
	# Beam carrying the floor above.
	draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, 11), INK)
	draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, 9), dark)
	draw_rect(Rect2(0, -HEIGHT + 6, Sim.WIDTH, 2), light)


## At night glowing spirit energy rises from the ground; by day peach blossom petals drift on the wind.
func _draw_motes() -> void:
	for i in 9:
		var fx := fposmod(i * 97.0 + sin(_time * 0.6 + i) * 22.0 - sim.scroll * 0.35, Sim.WIDTH)
		var rise := fposmod(_time * 0.09 + i * 0.137, 1.0)
		var at := Vector2(fx, -8.0 - rise * 96.0)
		# In the deep abyss, plankton glow like spirit energy at night.
		var glow := sin(rise * PI) * maxf(1.0 - _light, _glow) * (1.0 - _fire)
		if glow > 0.0:
			# In the old forest these are fireflies, shifting to yellow-green.
			draw_circle(at, 6.0, Color(Color("7ff0e0").lerp(Color("c8f070"), _wood), 0.13 * glow))
			draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(3, 3)), Color(Color("c8fff4").lerp(Color("f4ffb0"), _wood), glow))
	if _light <= 0.0 or _dry >= 1.0 or _wet >= 1.0 or _fire >= 1.0:
		return
	for i in 14:
		var fall := fposmod(_time * 0.11 + i * 0.173, 1.0)
		var at := Vector2(fposmod(i * 61.0 - _time * 26.0 + sin(_time * 1.4 + i) * 12.0 - sim.scroll * 0.35, Sim.WIDTH), -112.0 + fall * 108.0)
		var turn := Vector2.from_angle(_time * 2.2 + i * 1.7) * 3.2
		var side := turn.orthogonal() * 0.5
		var alpha := _light * (1.0 - _dry) * (1.0 - _wet) * (1.0 - _fire) * minf(1.0, sin(fall * PI) * 3.0)
		# Peach petals in the valley, falling leaves in the old forest.
		var petal := Color("f7a8c4" if i % 3 else "fff0f4").lerp(Color("8fd85a" if i % 3 else "e8d85a"), _wood)
		draw_colored_polygon([at - turn, at + side, at + turn, at - side], Color(petal, alpha))


func _draw_clouds() -> void:
	var texture := Sprites.frames("may")[0]
	for i in 5:
		var size := texture.get_size() * (2.0 + float(i % 3))
		var x := fposmod(i * 183.0 - _time * (3.0 + i) - sim.scroll * 0.2, Sim.WIDTH + 160.0) - 100.0
		var y := -HEIGHT + 16.0 + float((i * 29) % 50) if i % 2 == 0 else -size.y - 1.0
		var tone := _mix(Color(0.72, 0.78, 1.0, 0.34), Color(1, 1, 1, 0.75)).lerp(_sunlit(Color(1.0, 0.9, 0.76, 0.5)), _dry)
		# No clouds under the sea.
		draw_texture_rect(texture, Rect2(Vector2(x, y).round(), size), false, _faded(tone, (1.0 - _wet) * (1.0 - _wood) * (1.0 - _fire)))


func _draw_bamboo(x: float, id: int) -> void:
	for k in 1 + absi(id) % 2:
		var joints := 3 + hash(id * 13 + k) % 4
		var sway := sin(_time * 0.9 + id + k) * 3.0
		var foot := Vector2(x + k * 11.0, 0)
		var color := _mix(Color("355c4c"), Color("5a9c4c")) if k % 2 == 0 else _mix(Color("3f6d58"), Color("78b858"))
		var tip := foot + Vector2(sway, -joints * 15.0)
		draw_line(foot, tip, Color("1a1f2b"), 7.0)
		draw_line(foot, tip + Vector2(0, 1), color, 4.0)
		for j in range(1, joints + 1):
			var at := foot.lerp(tip, float(j) / joints)
			draw_line(at - Vector2(3, 0), at + Vector2(3, 0), color.darkened(0.45), 2.0)
			if j >= joints - 1:
				var side := 1.0 if (j + k) % 2 == 0 else -1.0
				for leaf: float in [-5.0, 6.0]:
					var end := at + Vector2(side * 17.0, leaf + 3.0)
					draw_colored_polygon([at, at + Vector2(side * 8.0, leaf - 4.0), end, at + Vector2(side * 7.0, leaf + 3.0)], Color("1a1f2b"))
					draw_line(at + Vector2(side * 2.0, 0), end - Vector2(side * 3.0, 0), color.lightened(0.12), 2.5)


func _draw_lantern(x: float) -> void:
	var px := roundf(x)
	var dark := Color("1a1f2b")
	var stone := _mix(Color("6f7a8c"), Color("a3aaa8"))
	draw_circle(Vector2(px, -33), 24.0 + sin(_time * 3.0 + x * 0.01) * 1.5, Color("ffcf5e", 0.16 * (1.0 - _light)))
	draw_rect(Rect2(px - 11, -7, 22, 7), dark)
	draw_rect(Rect2(px - 9, -5, 18, 5), stone)
	draw_rect(Rect2(px - 5, -24, 10, 18), dark)
	draw_rect(Rect2(px - 3, -24, 6, 18), stone.darkened(0.15))
	draw_rect(Rect2(px - 11, -43, 22, 20), dark)
	draw_rect(Rect2(px - 9, -41, 18, 16), stone)
	# Lanterns are lit only in the evening.
	draw_rect(Rect2(px - 5, -39, 10, 12), _mix(Color("ffcf5e"), Color("3a4350")))
	draw_rect(Rect2(px - 2, -36, 4, 8), _mix(Color("fff3bf"), Color("5a6472")))
	draw_colored_polygon([Vector2(px - 18, -41), Vector2(px - 7, -53), Vector2(px + 7, -53), Vector2(px + 18, -41)], dark)
	draw_colored_polygon([Vector2(px - 13, -43), Vector2(px - 6, -51), Vector2(px + 6, -51), Vector2(px + 13, -43)], stone.lightened(0.12))
	draw_rect(Rect2(px - 3, -58, 6, 6), dark)


func _draw_crystal(x: float) -> void:
	var px := roundf(x)
	var glow := 0.75 + 0.25 * sin(_time * 2.2 + px * 0.02)
	var tone := Color("3fb0bc").lerp(_mood_color.darkened(0.25), _mood)
	draw_circle(Vector2(px + 8, -12), 21.0, Color(tone.lightened(0.3), 0.13 * glow))
	for shard: Array in [[0.0, 17.0, -4.0], [9.0, 27.0, 1.0], [17.0, 14.0, 5.0]]:
		var foot := Vector2(px + shard[0], 0)
		var tip := foot + Vector2(shard[2], -shard[1])
		var bend := foot.lerp(tip, 0.68)
		draw_colored_polygon([foot - Vector2(6, 0), bend - Vector2(6, 0), tip - Vector2(0, 3), bend + Vector2(6, 0), foot + Vector2(6, 0)], Color("1a1f2b"))
		draw_colored_polygon([foot - Vector2(4, 0), bend - Vector2(4, 0), tip, bend + Vector2(4, 0), foot + Vector2(4, 0)], tone)
		draw_colored_polygon([foot - Vector2(3, 0), bend - Vector2(3, 0), tip, foot], Color(tone.lightened(0.6), glow))


func _draw_stone(x: float) -> void:
	var px := roundf(x)
	draw_rect(Rect2(px - 2, -11, 22, 11), Color("1a1f2b"))
	draw_rect(Rect2(px, -9, 18, 9), _mix(Color("525c6c"), Color("8a9088")))
	draw_rect(Rect2(px + 2, -9, 12, 3), _mix(Color("5a8a5a"), Color("8cc85a")))


# --- Desert scenery -----------------------------------------------------------

func _draw_cactus(x: float, id: int) -> void:
	var px := roundf(x)
	var tall := 30.0 + float(absi(hash(id * 13)) % 20)
	var left := tall * 0.45 + float(absi(hash(id * 3)) % 6)
	var right := tall * 0.6 + float(absi(hash(id * 5)) % 6)
	# Trunk and two arms: dark outline first, fill color on top.
	var parts: Array = [
		[px - 4.0, -tall, 9.0, tall], [px - 13.0, -left, 10.0, 5.0], [px - 13.0, -left - 11.0, 5.0, 12.0],
		[px + 4.0, -right, 10.0, 5.0], [px + 9.0, -right - 9.0, 5.0, 10.0],
	]
	for part: Array in parts:
		draw_rect(Rect2(part[0] - 2.0, part[1] - 2.0, part[2] + 4.0, part[3] + (4.0 if part[1] + part[3] < 0.0 else 2.0)), INK)
	for part: Array in parts:
		draw_rect(Rect2(part[0], part[1], part[2], part[3]), _sunlit(Color("4f9a52")))
	draw_rect(Rect2(px + 1.0, -tall, 4.0, tall), _sunlit(Color("2f6a3e")))
	draw_rect(Rect2(px - 2.0, -tall + 2.0, 2.0, tall - 4.0), _sunlit(Color("8fd070")))
	if id % 2 == 0:
		draw_rect(Rect2(px - 3.0, -tall - 5.0, 6.0, 4.0), INK)
		draw_rect(Rect2(px - 2.0, -tall - 4.0, 4.0, 3.0), _sunlit(Color("ff8ab0")))


## Broken stone pillar of the ancient city.
func _draw_pillar(x: float, id: int) -> void:
	var px := roundf(x)
	var tall := 26.0 + float(absi(hash(id * 19)) % 22)
	draw_rect(Rect2(px - 10, -6, 28, 6), INK)
	draw_rect(Rect2(px - 8, -4, 24, 4), _sunlit(Color("b98c58")))
	draw_colored_polygon([Vector2(px - 6, -4), Vector2(px - 6, -tall - 2), Vector2(px + 4, -tall - 8), Vector2(px + 14, -tall + 1), Vector2(px + 14, -4)], INK)
	draw_colored_polygon([Vector2(px - 4, -4), Vector2(px - 4, -tall), Vector2(px + 4, -tall - 5), Vector2(px + 12, -tall + 2), Vector2(px + 12, -4)], _sunlit(Color("d8ac70")))
	draw_rect(Rect2(px + 6, -tall + 2, 6, tall - 6), _sunlit(Color("b98c58")))
	for band in 3:
		draw_rect(Rect2(px - 4, -10.0 - band * (tall - 14.0) / 3.0, 16, 1), _sunlit(Color("9a7040")))
	draw_rect(Rect2(px - 3, -tall + 6, 2, tall - 12), _sunlit(Color("f2d49c")))


## Ribcage of a great beast, half buried in sand. Recolored, it becomes the wooden ribs of a wrecked ship.
func _draw_bones(x: float, bone := Color("f4ecd0"), keel := Color("d8cba8")) -> void:
	var px := roundf(x)
	for i in 4:
		var foot := Vector2(px + i * 8.0, 0)
		var arc := PackedVector2Array()
		for k in 7:
			var a := lerpf(PI, PI * 1.62, k / 6.0)
			arc.append(foot + Vector2(10.0 + cos(a) * 10.0, sin(a) * (22.0 - i * 3.0)))
		draw_polyline(arc, INK, 5.0)
		draw_polyline(arc, _sunlit(bone), 2.5)
	draw_rect(Rect2(px - 2, -4, 44, 4), INK)
	draw_rect(Rect2(px, -3, 40, 2), _sunlit(keel))


func _draw_rock(x: float, stone := Color("c08a58"), light := Color("e8bc80")) -> void:
	var px := roundf(x)
	draw_colored_polygon([Vector2(px - 2, 0), Vector2(px + 1, -9), Vector2(px + 9, -13), Vector2(px + 19, -8), Vector2(px + 22, 0)], INK)
	draw_colored_polygon([Vector2(px, 0), Vector2(px + 2, -7), Vector2(px + 9, -11), Vector2(px + 17, -7), Vector2(px + 20, 0)], _sunlit(stone))
	draw_colored_polygon([Vector2(px + 2, -7), Vector2(px + 9, -11), Vector2(px + 12, -8), Vector2(px + 5, -5)], _sunlit(light))


## Dry tumbleweed bouncing with the wind.
func _draw_weed(x: float, id: int) -> void:
	var at := Vector2(roundf(x) + 6.0, -9.0 - absf(sin(_time * 3.0 + id)) * 4.0)
	draw_circle(at, 10.0, INK)
	draw_circle(at, 8.0, _sunlit(Color("9a7440")))
	for k in 5:
		var a := _time * 2.0 + id + k * TAU / 5.0
		draw_arc(at, 3.0 + k, a, a + 2.4, 8, _sunlit(Color("e0bc78")), 1.0)


## Sand blowing sideways on the desert wind; in a sandstorm it is thick, fast and veils the whole field.
func _draw_sand() -> void:
	var wind := maxf(_storm, _gust)
	var show := maxf(_dry, wind)
	if show <= 0.0:
		return
	for i in 16 + int(wind * 60.0):
		var speed := 60.0 + float((i * 37) % 80) + wind * 160.0
		var x := fposmod(float(i * 97) - _time * speed - sim.scroll * 0.35, Sim.WIDTH + 40.0) - 20.0
		var y := -6.0 - float((i * 53) % 110)
		var length := 4.0 + float(i % 4) * 2.0 + wind * 14.0
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(length, 1.0 + float(i % 3 == 0))), _sunlit(Color("fff0c8", (0.35 + 0.35 * float(i % 2)) * show)))
	if wind > 0.0:
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("e8b060", 0.16 * wind))


# --- Ocean scenery ------------------------------------------------------------

## Color of a self-luminous object: the deeper we go, the less the water darkens it.
func _lumen(color: Color) -> Color:
	return _sunlit(color).lerp(color.lightened(0.25), _glow)


## Branching coral, tips glowing in the deep abyss.
func _draw_coral(x: float, id: int) -> void:
	var px := roundf(x) + 8.0
	var tone: Color = [Color("f07a9a"), Color("f0a04a"), Color("b88af0")][absi(id) % 3]
	var tall := 18.0 + float(absi(hash(id * 13)) % 14)
	var arms: Array = [
		[Vector2(0, 0), Vector2(0, -tall)], [Vector2(0, -tall * 0.35), Vector2(-9, -tall * 0.75)],
		[Vector2(0, -tall * 0.5), Vector2(9, -tall * 0.95)], [Vector2(-9, -tall * 0.75), Vector2(-13, -tall * 1.05)],
	]
	var foot := Vector2(px, 0)
	for arm: Array in arms:
		draw_line(foot + arm[0], foot + arm[1], INK, 8.0)
		draw_circle(foot + arm[1], 4.0, INK)
	for arm: Array in arms:
		draw_line(foot + arm[0], foot + arm[1], _sunlit(tone), 4.0)
		draw_circle(foot + arm[1], 2.6, _lumen(tone.lightened(0.3)))
		draw_circle(foot + arm[1], 7.0, Color(tone.lightened(0.4), 0.22 * _glow))
	draw_line(foot + Vector2(-1, -2), foot + Vector2(-1, -tall + 3.0), _sunlit(tone.lightened(0.35)), 1.0)


## Kelp swaying with the current.
func _draw_kelp(x: float, id: int) -> void:
	for strand in 2 + absi(id) % 2:
		var foot := Vector2(roundf(x) + strand * 9.0, 0)
		var tall := 38.0 + float(absi(hash(id * 17 + strand)) % 34)
		var line := PackedVector2Array()
		for k in 8:
			var up := k / 7.0
			line.append(foot + Vector2(sin(_time * 1.2 + id + strand + k * 0.7) * 5.0 * up, -tall * up))
		var leaf := _sunlit(Color("3f9a6a") if strand % 2 == 0 else Color("5fb86a"))
		draw_polyline(line, INK, 7.0)
		draw_polyline(line, leaf, 3.5)
		for k in range(2, 8):
			var side := 1.0 if (k + strand) % 2 == 0 else -1.0
			draw_colored_polygon([line[k], line[k] + Vector2(side * 8.0, -3.0), line[k] + Vector2(side * 3.0, 4.0)], leaf.lightened(0.15))


## A giant clam slightly open, with a pearl inside.
func _draw_clam(x: float, id: int) -> void:
	var px := roundf(x)
	var shell := _sunlit(Color("d8c8f0"))
	draw_colored_polygon([Vector2(px - 2, 0), Vector2(px, -8), Vector2(px + 8, -11), Vector2(px + 20, -11), Vector2(px + 28, -8), Vector2(px + 30, 0)], INK)
	draw_colored_polygon([Vector2(px, 0), Vector2(px + 2, -7), Vector2(px + 9, -9), Vector2(px + 19, -9), Vector2(px + 26, -7), Vector2(px + 28, 0)], _sunlit(Color("9a86c0")))
	var lid := -12.0 - (3.0 + sin(_time * 0.8 + id) * 2.0) * float(absi(id) % 2)
	draw_colored_polygon([Vector2(px - 1, -9), Vector2(px + 2, lid - 9.0), Vector2(px + 14, lid - 14.0), Vector2(px + 26, lid - 9.0), Vector2(px + 29, -9)], INK)
	draw_colored_polygon([Vector2(px + 1, -10), Vector2(px + 4, lid - 8.0), Vector2(px + 14, lid - 12.0), Vector2(px + 24, lid - 8.0), Vector2(px + 27, -10)], shell)
	for rib in 4:
		draw_line(Vector2(px + 6.0 + rib * 5.5, -11), Vector2(px + 8.0 + rib * 4.0, lid - 9.0), _sunlit(Color("9a86c0")), 1.0)
	if absi(id) % 2 == 1:
		draw_circle(Vector2(px + 14, -11), 9.0, Color("f0ffff", 0.12 + 0.3 * _glow))
		draw_circle(Vector2(px + 14, -11), 4.0, INK)
		draw_circle(Vector2(px + 14, -11), 3.0, _lumen(Color("f4fbff")))


## Shipwreck remains: a rusty anchor, or a wooden ribcage half buried in sand.
func _draw_wreck(x: float, id: int) -> void:
	if absi(id) % 2 == 0:
		_draw_bones(x, Color("a8845c"), Color("7a5c40"))
		return
	var px := roundf(x) + 10.0
	var rust := _sunlit(Color("8a7a70"))
	draw_set_transform(Vector2(px, 0), 0.22)
	draw_line(Vector2(0, -2), Vector2(0, -38), INK, 7.0)
	draw_arc(Vector2(0, -42), 5.0, 0, TAU, 12, INK, 5.0)
	draw_line(Vector2(-9, -30), Vector2(9, -30), INK, 6.0)
	draw_arc(Vector2(0, -16), 14.0, 0.15, PI - 0.15, 12, INK, 7.0)
	draw_line(Vector2(0, -2), Vector2(0, -38), rust, 3.0)
	draw_arc(Vector2(0, -42), 5.0, 0, TAU, 12, rust, 2.0)
	draw_line(Vector2(-8, -30), Vector2(8, -30), rust, 2.5)
	draw_arc(Vector2(0, -16), 14.0, 0.15, PI - 0.15, 12, rust, 3.0)
	draw_set_transform(Vector2.ZERO)


## Sea anemone waving its tentacles, tips glowing in the deep abyss.
func _draw_anemone(x: float, id: int) -> void:
	var px := roundf(x) + 10.0
	var tone := Color("f06aa0") if absi(id) % 2 == 0 else Color("6ad0c0")
	draw_colored_polygon([Vector2(px - 10, 0), Vector2(px - 7, -8), Vector2(px + 7, -8), Vector2(px + 10, 0)], INK)
	draw_colored_polygon([Vector2(px - 8, 0), Vector2(px - 5, -6), Vector2(px + 5, -6), Vector2(px + 8, 0)], _sunlit(tone.darkened(0.35)))
	for k in 7:
		var lean := (k - 3) * 0.3 + sin(_time * 1.6 + id + k) * 0.2
		var from := Vector2(px + (k - 3) * 2.2, -6)
		var tip := from + Vector2(sin(lean), -cos(lean)) * (12.0 + float(k % 2) * 4.0)
		draw_line(from, tip, INK, 4.5)
		draw_line(from, tip, _sunlit(tone), 2.0)
		draw_circle(tip, 2.0, _lumen(tone.lightened(0.45)))
		draw_circle(tip, 5.0, Color(tone.lightened(0.4), 0.2 * _glow))


## Shafts of sunlight through the water surface or forest canopy, fading the deeper we go.
func _draw_shafts() -> void:
	var strength := (0.2 if backdrop else 0.12) * maxf(_wet * pow(1.0 - _depth, 1.5), _wood * (1.0 - _grove * 0.55))
	if strength <= 0.005:
		return
	for i in 6:
		var x := fposmod(i * 131.0 + sin(_time * 0.35 + i * 1.7) * 26.0 - sim.scroll * 0.08, Sim.WIDTH + 200.0) - 100.0
		var wide := 16.0 + float(i % 3) * 12.0
		var lit := Color(Color("f4ffec").lerp(Color("fff4c0"), _wood), strength * (0.6 + 0.4 * sin(_time * 0.9 + i * 2.3)))
		var gone := Color(lit, 0.0)
		draw_polygon([Vector2(x, -HEIGHT), Vector2(x + wide, -HEIGHT), Vector2(x + wide - 46.0, -14.0), Vector2(x - 58.0, -14.0)], [lit, lit, gone, gone])


## A few small schools of fish swimming past in the distance; in the deep abyss each carries a dot of light.
func _draw_fish() -> void:
	var body := _faded(_sunlit(Color("1f5a78")), 0.55 * _wet)
	for school in 3:
		var way := 1.0 if school % 2 == 0 else -1.0
		var lead := Vector2(fposmod(school * 271.0 + way * _time * (14.0 + school * 5.0) - sim.scroll * 0.25, Sim.WIDTH + 120.0) - 60.0, -HEIGHT + 28.0 + school * 23.0)
		for k in 5:
			@warning_ignore("integer_division")
			var at := lead + Vector2(-way * float(k % 3) * 11.0 + float(k / 3) * 5.0, float(k % 2) * 7.0 + sin(_time * 2.0 + k + school) * 2.0)
			draw_colored_polygon([at + Vector2(way * 5.0, 0), at + Vector2(0, -2.5), at + Vector2(-way * 4.0, 0), at + Vector2(0, 2.5)], body)
			draw_colored_polygon([at + Vector2(-way * 3.0, 0), at + Vector2(-way * 7.0, -2.5), at + Vector2(-way * 7.0, 2.5)], body)
			if _glow > 0.0:
				draw_rect(Rect2((at + Vector2(way * 2.0, -1.0)).round(), Vector2(2, 2)), Color("9ff5e8", _glow * _wet))


## Bubbles rising in the ocean chapter; the great boss's rising water and tidal wave; the octopus boss's ink.
func _draw_water() -> void:
	var show := maxf(_wet, _flood)
	if show > 0.0:
		for i in 14 + int(_flood * 30.0):
			var rise := fposmod(_time * (0.10 + float(i % 5) * 0.03) + i * 0.173, 1.0)
			var at := Vector2(fposmod(float(i * 89) + sin(_time * 1.3 + i) * 8.0 - sim.scroll * 0.35, Sim.WIDTH), -4.0 - rise * 118.0).round()
			var fade := show * sin(rise * PI)
			draw_arc(at, 2.0 + float(i % 3), 0, TAU, 8, Color(WATER, 0.6 * fade), 1.0)
			draw_rect(Rect2(at + Vector2(-1, -2), Vector2(1, 1)), Color(1, 1, 1, 0.8 * fade))
	if _flood > 0.0:
		# Rising water: the whole field turns blue, with a swift current flowing through.
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("2a8ad8", 0.2 * _flood))
		for i in 18:
			var x := fposmod(float(i * 97) - _time * (140.0 + float((i * 37) % 120)), Sim.WIDTH + 80.0) - 40.0
			draw_rect(Rect2(Vector2(x, -8.0 - float((i * 53) % 112)).round(), Vector2(18.0 + float(i % 4) * 8.0, 1.0 + float(i % 3 == 0))), Color(WATER, 0.4 * _flood))
	if _wave < 1.0:
		# Tidal wave: a wall of water sweeping from right to left.
		var front := lerpf(Sim.WIDTH + 60.0, -380.0, _wave)
		var top := -HEIGHT * 0.94
		# The wave face curls to the left, its gentle back stretching out behind.
		var face := PackedVector2Array([Vector2(front + 6.0, 0), Vector2(front - 12.0, top * 0.4), Vector2(front - 34.0, top * 0.74), Vector2(front - 26.0, top * 0.96), Vector2(front + 4.0, top)])
		var inner := PackedVector2Array([Vector2(front + 30.0, 0), Vector2(front + 14.0, top * 0.36), Vector2(front - 4.0, top * 0.66), Vector2(front + 14.0, top * 0.84)])
		for i in range(1, 11):
			var back := i / 10.0
			var swell := sin(_time * 9.0 + i * 1.7) * 2.5 * (1.0 - back)
			face.append(Vector2(front + 4.0 + back * 380.0, top * (1.0 - back) * (1.0 - back) + swell))
			inner.append(Vector2(front + 14.0 + back * 250.0, top * 0.84 * (1.0 - back) * (1.0 - back) + swell))
		draw_colored_polygon(face, Color("1f6fc0", 0.84))
		draw_colored_polygon(inner, Color("4fa8e8", 0.7))
		draw_polyline(face.slice(0, 9), Color("f4ffff"), 4.0)
		for i in 6:
			# Foam streaks running along the wave face.
			var from := face[0].lerp(face[3], 0.15 + i * 0.14) + Vector2(18.0 + i * 5.0, 0)
			draw_line(from, from + Vector2(26.0, top * 0.1), Color("d8f6ff", 0.55), 2.0)
		for i in 11:
			var foam := face[2].lerp(face[4], i / 10.0) + Vector2(-10.0 - float(i % 3) * 7.0, sin(_time * 22.0 + i * 1.9) * 5.0 - 2.0)
			draw_circle(foam, 3.0 + float(i % 2) * 2.5, Color("f4ffff", 0.9))
	if _murk > 0.0:
		# Ink spreading around where the team stands.
		var dark := minf(1.0, _murk * 3.0)
		for i in 11:
			var at := Vector2(30.0 + i * 34.0 + sin(_time * 0.9 + i) * 12.0, -18.0 - float((i * 37) % 64) + cos(_time * 0.7 + i * 1.3) * 5.0)
			draw_circle(at, 24.0 + float(i % 3) * 9.0, Color("1a1030", 0.26 * dark))


# --- Old forest scenery -------------------------------------------------------

## A distant row of giant ancient trees: thick trunks reaching past the top edge, flared bases.
func _draw_elders(depth: float, color: Color, light: Color) -> void:
	var span := 150.0
	var first := int(floor(sim.scroll * depth / span)) - 1
	for i in range(first, first + int(Sim.WIDTH / span) + 3):
		var x := i * span - sim.scroll * depth + float(hash(i * 13 + 7) % 70)
		var wide := 22.0 + float(hash(i * 5 + 2) % 16)
		draw_colored_polygon([
			Vector2(x - wide * 0.9, 0), Vector2(x - wide * 0.5, -22), Vector2(x - wide * 0.42, -HEIGHT),
			Vector2(x + wide * 0.42, -HEIGHT), Vector2(x + wide * 0.5, -22), Vector2(x + wide * 0.9, 0),
		], color)
		draw_rect(Rect2(x - wide * 0.42, -HEIGHT, wide * 0.22, HEIGHT - 22.0), light)


## Canopy covering the top: a dark band fading downward and a few hanging vines. Drawn only with a backdrop.
func _draw_canopy(alpha: float) -> void:
	var shade := _faded(_sunlit(Color("1c4a30")), 0.85 * alpha)
	var none := Color(shade, 0.0)
	draw_polygon([Vector2(0, -HEIGHT), Vector2(Sim.WIDTH, -HEIGHT), Vector2(Sim.WIDTH, -HEIGHT + 34.0), Vector2(0, -HEIGHT + 34.0)], [shade, shade, none, none])
	var vine := _faded(_sunlit(Color("3f8a44")), alpha)
	var leaf := _faded(_sunlit(Color("7fc85a")), alpha)
	for i in 9:
		var x := fposmod(i * 113.0 - sim.scroll * 0.4, Sim.WIDTH + 60.0) - 30.0
		var tip := Vector2(x + sin(_time * 0.8 + i * 1.3) * 3.0, -HEIGHT + 16.0 + float((i * 37) % 26))
		draw_line(Vector2(x, -HEIGHT), tip, vine, 2.0)
		for k in 3:
			var at := Vector2(x, -HEIGHT).lerp(tip, (k + 1) / 3.0)
			draw_rect(Rect2((at + Vector2(-3.0 if k % 2 == 0 else 1.0, -1.0)).round(), Vector2(3, 2)), leaf)


## Roadside ancient tree: thick trunk, flared base, clinging moss, a clump of foliage on top; some have hollows.
func _draw_tree(x: float, id: int) -> void:
	var px := roundf(x) + 10.0
	var tall := 70.0 + float(absi(hash(id * 13)) % 20)
	var wide := 9.0 + float(absi(hash(id * 7)) % 5)
	var bark := _sunlit(Color("6a4a30"))
	var trunk := PackedVector2Array([
		Vector2(px - wide - 8, 0), Vector2(px - wide, -14), Vector2(px - wide + 2, -tall),
		Vector2(px + wide - 2, -tall), Vector2(px + wide, -14), Vector2(px + wide + 8, 0),
	])
	draw_polyline(trunk, INK, 5.0)
	draw_colored_polygon(trunk, bark)
	draw_rect(Rect2(px - wide + 3, -tall + 2, 3, tall - 16), _sunlit(Color("9a7a50")))
	for k in 3:
		var at := px - wide * 0.3 + k * wide * 0.5
		draw_line(Vector2(at, -18.0 - k * 9.0), Vector2(at, -34.0 - k * 9.0), _sunlit(Color("4a3222")), 2.0)
	draw_colored_polygon([Vector2(px - wide - 6, 0), Vector2(px - wide - 1, -8), Vector2(px - wide + 5, 0)], _sunlit(Color("5fb84a")))
	draw_colored_polygon([Vector2(px + wide - 4, 0), Vector2(px + wide + 2, -6), Vector2(px + wide + 7, 0)], _sunlit(Color("5fb84a")))
	if absi(id) % 3 == 0:
		# Tree hollow; deep in the forest a pair of glowing eyes peers out.
		draw_circle(Vector2(px + 1, -tall * 0.5), 5.0, Color("1a100c"))
		draw_rect(Rect2(px - 2, -tall * 0.5 - 1, 2, 2), Color("d8ff8a", _glow))
		draw_rect(Rect2(px + 2, -tall * 0.5 - 1, 2, 2), Color("d8ff8a", _glow))
	var crown: Array = [[Vector2(-13, -2), 15.0], [Vector2(12, -5), 16.0], [Vector2(0, -12), 14.0]]
	for part: Array in crown:
		draw_circle(Vector2(px, -tall) + part[0], part[1] + 2.0, INK)
	for part: Array in crown:
		draw_circle(Vector2(px, -tall) + part[0], part[1], _sunlit(Color("3f8a4a")))
	for part: Array in crown:
		draw_circle(Vector2(px, -tall) + part[0] + Vector2(-4, -4), part[1] * 0.5, _sunlit(Color("6fb85a")))


## A fern fanning out, swaying gently in the wind.
func _draw_fern(x: float, id: int) -> void:
	var foot := Vector2(roundf(x) + 8.0, 0)
	for k in 6:
		var lean := (k - 2.5) * 0.42 + sin(_time * 1.1 + id + k) * 0.06
		var tip := foot + Vector2(sin(lean), -cos(lean)) * (16.0 + float((k * 5 + absi(id)) % 3) * 4.0)
		var out := (tip - foot).orthogonal().normalized() * 3.0
		draw_line(foot, tip, INK, 4.0)
		draw_line(foot, tip, _sunlit(Color("4fa85a")), 2.0)
		for j in range(1, 4):
			var at := foot.lerp(tip, j / 4.0)
			draw_line(at - out, at + out, _sunlit(Color("7fd070")), 1.5)


## Giant mushroom; deep in the forest the cap glows by itself.
func _draw_shroom(x: float, id: int) -> void:
	var px := roundf(x) + 12.0
	var tall := 14.0 + float(absi(hash(id * 11)) % 14)
	var cap: Color = [Color("c85a8a"), Color("5ab8c8"), Color("d8a040")][absi(id) % 3]
	draw_circle(Vector2(px, -tall - 3.0), 20.0, Color(cap.lightened(0.3), 0.22 * _glow))
	draw_rect(Rect2(px - 5, -tall, 10, tall), INK)
	draw_rect(Rect2(px - 3, -tall, 6, tall), _sunlit(Color("e8e0c8")))
	draw_colored_polygon([Vector2(px - 15, -tall + 3), Vector2(px - 12, -tall - 7), Vector2(px - 5, -tall - 12), Vector2(px + 5, -tall - 12), Vector2(px + 12, -tall - 7), Vector2(px + 15, -tall + 3)], INK)
	draw_colored_polygon([Vector2(px - 13, -tall + 1), Vector2(px - 10, -tall - 6), Vector2(px - 4, -tall - 10), Vector2(px + 4, -tall - 10), Vector2(px + 10, -tall - 6), Vector2(px + 13, -tall + 1)], _lumen(cap))
	draw_rect(Rect2(px - 11, -tall - 1, 22, 2), _lumen(cap.darkened(0.3)))
	for spot: Vector2 in [Vector2(-7, -6), Vector2(1, -8), Vector2(6, -4)]:
		draw_rect(Rect2(px + spot.x, -tall + spot.y, 3, 2), _lumen(cap.lightened(0.55)))
	if absi(id) % 2 == 0:
		draw_rect(Rect2(px + 14, -8, 5, 8), INK)
		draw_rect(Rect2(px + 15, -7, 3, 7), _sunlit(Color("e8e0c8")))
		draw_colored_polygon([Vector2(px + 10, -6), Vector2(px + 13, -12), Vector2(px + 20, -12), Vector2(px + 23, -6)], INK)
		draw_colored_polygon([Vector2(px + 12, -7), Vector2(px + 14, -11), Vector2(px + 19, -11), Vector2(px + 21, -7)], _lumen(cap))


## A tree stump with wood rings; a young shoot sprouts from the top.
func _draw_stump(x: float, id: int) -> void:
	var px := roundf(x)
	draw_colored_polygon([Vector2(px - 3, 0), Vector2(px, -13), Vector2(px + 24, -13), Vector2(px + 27, 0)], INK)
	draw_colored_polygon([Vector2(px - 1, 0), Vector2(px + 2, -11), Vector2(px + 22, -11), Vector2(px + 25, 0)], _sunlit(Color("6a4a30")))
	draw_rect(Rect2(px + 2, -13, 20, 4), _sunlit(Color("c8a068")))
	draw_rect(Rect2(px + 7, -12, 10, 2), _sunlit(Color("8a6238")))
	draw_rect(Rect2(px + 5, -8, 2, 8), _sunlit(Color("4a3222")))
	draw_rect(Rect2(px + 16, -7, 2, 7), _sunlit(Color("4a3222")))
	if absi(id) % 2 == 0:
		var bud := Vector2(px + 12, -13)
		draw_line(bud, bud + Vector2(0, -6), INK, 3.0)
		draw_line(bud, bud + Vector2(0, -6), _sunlit(Color("3f8a3a")), 1.0)
		draw_colored_polygon([bud + Vector2(0, -6), bud + Vector2(-7, -11), bud + Vector2(-1, -12)], _sunlit(LEAF))
		draw_colored_polygon([bud + Vector2(0, -6), bud + Vector2(7, -11), bud + Vector2(1, -12)], _sunlit(LEAF))


## An ancient tree root rising into a moss-covered arch.
func _draw_root(x: float, id: int) -> void:
	var middle := Vector2(roundf(x) + 18.0, 0)
	var radius := 15.0 + float(absi(hash(id * 17)) % 8)
	draw_arc(middle, radius, PI, TAU, 16, INK, 9.0)
	draw_arc(middle, radius, PI, TAU, 16, _sunlit(Color("6a4a30")), 5.0)
	draw_arc(middle, radius + 2.0, PI * 1.2, PI * 1.8, 10, _sunlit(Color("5fb84a")), 2.0)


## Vu tribe totem pole: two stacked wooden faces, eyes brightening deeper in the forest.
func _draw_totem(x: float, id: int) -> void:
	var px := roundf(x) + 2.0
	var tall := 40.0 + float(absi(hash(id * 19)) % 10)
	var wood := _sunlit(Color("7a5a3c"))
	draw_rect(Rect2(px - 2, -tall - 2, 20, tall + 2), INK)
	draw_rect(Rect2(px, -tall, 16, tall), wood)
	draw_rect(Rect2(px, -tall, 4, tall), _sunlit(Color("9a7a50")))
	draw_colored_polygon([Vector2(px - 10, -tall + 8), Vector2(px - 2, -tall + 2), Vector2(px - 2, -tall + 10)], _sunlit(Color("c8a040")))
	draw_colored_polygon([Vector2(px + 26, -tall + 8), Vector2(px + 18, -tall + 2), Vector2(px + 18, -tall + 10)], _sunlit(Color("c8a040")))
	for face in 2:
		var top := -tall + 4.0 + face * (tall * 0.48)
		draw_circle(Vector2(px + 8, top + 5), 9.0, Color("8affc0", 0.16 * _glow))
		draw_rect(Rect2(px + 3, top + 3, 3, 3), _lumen(Color("8affc0")))
		draw_rect(Rect2(px + 10, top + 3, 3, 3), _lumen(Color("8affc0")))
		draw_rect(Rect2(px + 4, top + 9, 8, 2), _sunlit(Color("3a2a20")))
		draw_rect(Rect2(px, top + 14, 16, 1), _sunlit(Color("4a3222")))
	draw_rect(Rect2(px - 3, -3, 22, 3), _sunlit(Color("5fb84a")))


## Lantern flower: a bell flower hanging from a curved stem, self-luminous.
func _draw_bell(x: float, id: int) -> void:
	var foot := Vector2(roundf(x) + 6.0, 0)
	var tall := 22.0 + float(absi(hash(id * 23)) % 10)
	var tone := Color("ffd75e") if absi(id) % 2 == 0 else Color("8fe0ff")
	var stalk := PackedVector2Array()
	for k in 7:
		var along := k / 6.0
		stalk.append(foot + Vector2(sin(along * PI * 0.6) * 12.0 + sin(_time * 1.3 + id) * 1.5 * along, -tall * sin(along * PI * 0.62)))
	draw_polyline(stalk, INK, 4.0)
	draw_polyline(stalk, _sunlit(Color("4fa85a")), 2.0)
	var tip := stalk[6]
	draw_circle(tip + Vector2(0, 5), 12.0, Color(tone, 0.14 + 0.3 * _glow))
	draw_colored_polygon([tip + Vector2(-2, -1), tip + Vector2(2, -1), tip + Vector2(6, 8), tip + Vector2(-6, 8)], INK)
	draw_colored_polygon([tip + Vector2(-1, 0), tip + Vector2(1, 0), tip + Vector2(4, 7), tip + Vector2(-4, 7)], _lumen(tone))
	draw_rect(Rect2(tip + Vector2(-1, 7), Vector2(2, 2)), _lumen(tone.lightened(0.5)))


## The mushroom boss's sleep spores around where the team stands, fading.
func _draw_haze() -> void:
	if _spore <= 0.0:
		return
	var thick := minf(1.0, _spore * 3.0)
	for i in 10:
		var at := Vector2(34.0 + i * 36.0 + sin(_time * 0.8 + i) * 10.0, -22.0 - float((i * 41) % 60) + cos(_time * 0.6 + i * 1.7) * 5.0)
		draw_circle(at, 22.0 + float(i % 3) * 8.0, Color("b06ad8", 0.2 * thick))
	for i in 26:
		var fall := fposmod(_time * 0.25 + i * 0.137, 1.0)
		var at := Vector2(20.0 + fposmod(i * 53.0, 380.0) + sin(_time * 2.0 + i) * 4.0, -100.0 + fall * 96.0)
		draw_rect(Rect2(at.round(), Vector2(2, 2)), Color("f0c8ff", 0.8 * thick * sin(fall * PI)))


# --- Volcano scenery ----------------------------------------------------------

## Volcano backdrop: a smoking mountain in the distance, jagged cliffs, a lava river, then black ground underfoot.
## The higher we climb the bigger the mountain; inside the crater there are only sheer cliffs and lava falls.
func _draw_volcano() -> void:
	var inside := smoothstep(0.86, 0.97, _climb)
	if inside < 1.0:
		_draw_cone(_fire * (1.0 - inside))
	_draw_crags(0.10, 40.0 + inside * 44.0, 26.0, _faded(_sunlit(Color("6a5468")), 0.9 * _fire), 3)
	if inside > 0.0:
		_draw_lava_falls(inside * _fire)
	_draw_crags(0.20, 27.0 + inside * 8.0, 17.0, _faded(_sunlit(Color("463848")), _fire), 11)
	_draw_lava_river(_fire)
	_draw_dunes(0.34, 7.0, 3.0, _faded(_sunlit(Color("30252f")), _fire), _faded(Color("ff7a2a"), (0.35 + 0.5 * _glow) * _fire))


## The volcano on the horizon: smoke column, glowing red crater and lava streams running down the slopes.
func _draw_cone(alpha: float) -> void:
	var grow := lerpf(0.72, 1.35, _climb)
	var peak := Vector2(468.0 - sim.scroll * 0.004, -78.0 * grow)
	var wide := 150.0 * grow
	var mouth := 19.0 * grow
	# Smoke rises then bends with the wind.
	for i in 9:
		var up := fposmod(_time * 0.045 + i / 9.0, 1.0)
		var at := peak + Vector2(-up * up * 120.0 + sin(_time * 0.6 + i * 2.0) * 4.0, -4.0 - up * 62.0)
		draw_circle(at, 7.0 + up * 20.0, _faded(_sunlit(Color("5a4a58").lerp(Color("c84a2a"), (1.0 - up) * 0.55)), alpha * 0.62 * (1.0 - up)))
	draw_circle(peak, mouth * 2.0, Color("ff7a2a", (0.16 + 0.05 * sin(_time * 2.0)) * alpha))
	# Hot rocks shooting up from the crater.
	for i in 7:
		var k := fposmod(_time * 0.55 + i * 0.143, 1.0)
		var way := (float(i) - 3.0) * 9.0 * grow
		draw_rect(Rect2((peak + Vector2(way * k, -sin(k * PI) * (22.0 + float(i * 7 % 12)) * grow)).round(), Vector2(2, 2)), Color("ffd75e", alpha * (1.0 - k)))
	var body := _faded(_sunlit(Color("584658")), alpha)
	draw_colored_polygon([Vector2(peak.x - wide, 0), Vector2(peak.x - wide * 0.45, peak.y * 0.52), Vector2(peak.x - mouth, peak.y), Vector2(peak.x + mouth, peak.y), Vector2(peak.x + wide * 0.5, peak.y * 0.48), Vector2(peak.x + wide, 0)], body)
	draw_colored_polygon([Vector2(peak.x + mouth * 0.2, peak.y), Vector2(peak.x + mouth, peak.y), Vector2(peak.x + wide * 0.5, peak.y * 0.48), Vector2(peak.x + wide, 0), Vector2(peak.x + wide * 0.3, 0)], _faded(_sunlit(Color("42323f")), alpha))
	draw_line(peak - Vector2(mouth, 0), peak + Vector2(mouth, 0), Color("ffb04a", alpha), 3.0)
	for stream: Array in [[-0.55, -34.0, 0.0], [0.1, 8.0, 1.0], [0.7, 46.0, 2.0]]:
		var line := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			line.append(Vector2(peak.x + mouth * stream[0] + float(stream[1]) * grow * t * t + sin(t * 9.0 + stream[2]) * 3.0, peak.y * (1.0 - t * 0.92)))
		draw_polyline(line, Color("d83a1a", alpha), 4.0 * grow)
		draw_polyline(line, Color("ffa03a", alpha * (0.75 + 0.25 * sin(_time * 2.0 + stream[2]))), 2.0 * grow)


## Jagged cliffs; a few cracks in them glow with fire.
func _draw_crags(depth: float, height: float, wave: float, color: Color, salt: int) -> void:
	var span := 26.0
	var first := int(floor(sim.scroll * depth / span)) - 1
	var points := PackedVector2Array([Vector2(Sim.WIDTH + 60.0, 0), Vector2(-60.0, 0)])
	var tops := PackedVector2Array()
	for i in range(first, first + int(Sim.WIDTH / span) + 5):
		var at := Vector2(i * span - sim.scroll * depth, -height - (float(absi(hash(i * salt + 5)) % 100) / 100.0 - 0.35) * wave * (1.7 if i % 2 == 0 else 0.7))
		points.append(at)
		tops.append(at)
	draw_colored_polygon(points, color)
	draw_polyline(tops, color.lightened(0.18), 1.5)
	for i in range(1, tops.size() - 1):
		var id := first + i
		if absi(hash(id * 13 + salt)) % 4 == 0:
			var from := tops[i] + Vector2(2, 9)
			var crack := PackedVector2Array([from, from + Vector2(-3, 7), from + Vector2(2, 12), from + Vector2(-1, 20)])
			draw_polyline(crack, Color("ff7a2a", color.a * (0.25 + 0.6 * _glow) * (0.8 + 0.2 * sin(_time * 1.6 + id))), 1.5)


## Lava falls pouring from the crater walls, only in the dragon's lair.
func _draw_lava_falls(alpha: float) -> void:
	for i in 5:
		var x := fposmod(i * 171.0 + 60.0 - sim.scroll * 0.10, Sim.WIDTH + 120.0) - 60.0
		var wide := 9.0 + float(i * 5 % 3) * 4.0
		draw_rect(Rect2(x - wide * 1.6, -HEIGHT, wide * 3.2, HEIGHT), Color("ff5a1a", 0.16 * alpha))
		draw_rect(Rect2(x - wide * 0.5, -HEIGHT, wide, HEIGHT), Color("e0481c", alpha))
		draw_rect(Rect2(x - wide * 0.25, -HEIGHT, wide * 0.5, HEIGHT), Color("ffa03a", alpha))
		for k in 5:
			var fall := fposmod(_time * 0.8 + k * 0.2 + i * 0.37, 1.0)
			draw_rect(Rect2(Vector2(x - wide * 0.4 + float(k % 3) * wide * 0.25, -HEIGHT + fall * HEIGHT).round(), Vector2(2, 9)), Color("fff0a8", 0.9 * alpha))


## A lava river flowing across in front of the cliffs: bright surface, cooled crust plates drifting along.
func _draw_lava_river(alpha: float) -> void:
	draw_rect(Rect2(0, -26.0, Sim.WIDTH, 6.0), Color("ff7a2a", 0.18 * alpha))
	draw_rect(Rect2(0, -20.0, Sim.WIDTH, 20.0), Color("b82a14", alpha))
	draw_rect(Rect2(0, -18.0, Sim.WIDTH, 12.0), Color("f0641e", alpha))
	for i in 34:
		var x := fposmod(float(i * 67) - _time * (9.0 + float(i % 4) * 4.0) - sim.scroll * 0.26, Sim.WIDTH + 60.0) - 30.0
		var y := -18.0 + float((i * 13) % 11)
		if i % 3 == 0:
			draw_rect(Rect2(Vector2(x, y).round(), Vector2(10.0 + float(i % 5) * 4.0, 3)), Color("5a1c1c", 0.85 * alpha))
		else:
			draw_rect(Rect2(Vector2(x, y).round(), Vector2(12.0 + float(i % 4) * 7.0, 2)), Color("ffd75e", (0.6 + 0.3 * sin(_time * 2.0 + i)) * alpha))


## A cluster of hexagonal basalt columns of mixed heights.
func _draw_basalt(x: float, id: int) -> void:
	var px := roundf(x)
	for k in 4:
		var tall := 22.0 + float(absi(hash(id * 7 + k * 3)) % 34)
		var at := px + k * 9.0
		draw_rect(Rect2(at - 1, -tall - 3, 11, tall + 3), INK)
		draw_rect(Rect2(at + 1, -tall, 8, tall), _sunlit(Color("574a5c")))
		draw_rect(Rect2(at + 1, -tall, 3, tall), _sunlit(Color("7c6c80")))
		draw_rect(Rect2(at + 1, -tall - 2, 8, 3), _sunlit(Color("9c8a9c")))
	draw_rect(Rect2(px + 9, -7, 2, 7), Color("ff8a3a", 0.35 + 0.6 * _glow))
	draw_rect(Rect2(px + 27, -12, 2, 12), Color("ff8a3a", 0.35 + 0.6 * _glow))


## A small roadside vent: heaving, now and then spitting sparks.
func _draw_vent(x: float, id: int) -> void:
	var px := roundf(x) + 16.0
	draw_circle(Vector2(px, -18), 17.0, Color("ff7a2a", 0.10 + 0.14 * _glow))
	var puff := fposmod(_time * 0.8 + id * 0.37, 1.0)
	draw_circle(Vector2(px - puff * 8.0, -22.0 - puff * 30.0), 4.0 + puff * 7.0, Color(_sunlit(Color("8a7884")), 0.4 * (1.0 - puff)))
	for k in 6:
		var t := fposmod(_time * 1.1 + k * 0.17 + id * 0.21, 1.0)
		var way := (float(k) - 2.5) * 7.0
		draw_rect(Rect2(Vector2(px + way * t, -18.0 - sin(t * PI) * (12.0 + float(k % 3) * 6.0)).round(), Vector2(3, 3)), Color("ffc04a" if k % 2 else "ff6a2a", 1.0 - t * 0.6))
	draw_colored_polygon([Vector2(px - 19, 0), Vector2(px - 8, -19), Vector2(px + 8, -19), Vector2(px + 19, 0)], INK)
	draw_colored_polygon([Vector2(px - 16, 0), Vector2(px - 7, -16), Vector2(px + 7, -16), Vector2(px + 16, 0)], _sunlit(Color("4c3e4c")))
	draw_colored_polygon([Vector2(px - 16, 0), Vector2(px - 7, -16), Vector2(px - 3, -16), Vector2(px - 7, 0)], _sunlit(Color("74626f")))
	draw_rect(Rect2(px - 7, -18, 14, 3), Color("ffb03a"))
	draw_rect(Rect2(px + 1, -15, 3, 11), Color("ff7a2a"))
	draw_rect(Rect2(px + 2, -6, 5, 4), Color("ff7a2a"))


## A burnt-out tree: black trunk, branch tips still glowing red.
func _draw_charred(x: float, id: int) -> void:
	var foot := Vector2(roundf(x) + 12.0, 0)
	var way := 1.0 if absi(id) % 2 == 0 else -1.0
	var top := foot + Vector2(5.0 * way, -52.0 - float(absi(hash(id * 3)) % 14))
	var middle := foot + Vector2(-3.0 * way, -26)
	var limbs: Array = [[foot, middle, 8.0], [middle, top, 6.0], [middle, middle + Vector2(18.0 * way, -17), 4.0], [foot.lerp(top, 0.68), foot.lerp(top, 0.68) + Vector2(-15.0 * way, -13), 3.5]]
	for limb: Array in limbs:
		draw_line(limb[0], limb[1], INK, limb[2] + 3.0)
	for limb: Array in limbs:
		draw_line(limb[0], limb[1], _sunlit(Color("3c2c34")), limb[2])
	draw_line(foot + Vector2(-2, -4), middle + Vector2(-1, 0), _sunlit(Color("6a525c")), 2.0)
	for k in range(1, 4):
		var tip: Vector2 = limbs[k][1]
		draw_circle(tip, 5.0, Color("ff6a2a", 0.16 + 0.1 * sin(_time * 3.0 + k)))
		draw_rect(Rect2((tip - Vector2(2, 2)).round(), Vector2(4, 4)), Color("ff8a3a").lerp(Color("ffe27a"), 0.5 + 0.5 * sin(_time * 4.0 + k + id)))


## A cluster of fire crystals, brighter the higher we go.
func _draw_fire_crystal(x: float, id: int) -> void:
	var foot := Vector2(roundf(x) + 12.0, 0)
	draw_circle(foot + Vector2(0, -14), 22.0, Color("ff8a3a", 0.06 + 0.16 * _glow))
	for shard: Array in [[-9.0, 17.0, -0.4], [8.0, 20.0, 0.35], [0.0, 31.0 + float(absi(id) % 3) * 4.0, 0.0]]:
		var base := foot + Vector2(shard[0] * 0.6, 0)
		var tip := base + Vector2(sin(shard[2]), -cos(shard[2])) * float(shard[1])
		var side := (tip - base).normalized().orthogonal() * 5.0
		var waist := base.lerp(tip, 0.66)
		draw_colored_polygon([base - side * 1.3, waist - side * 1.45, tip + (tip - base).normalized() * 3.0, waist + side * 1.45, base + side * 1.3], INK)
		draw_colored_polygon([base - side, waist - side, tip, waist + side, base + side], _sunlit(Color("e0481e")).lerp(Color("ff5a22"), _glow))
		draw_colored_polygon([base - side * 0.1, waist - side * 0.1, tip, waist + side, base + side], _sunlit(Color("ff9a40")).lerp(Color("ffb04a"), _glow))
		draw_line(base.lerp(tip, 0.2) + side * 0.4, waist + side * 0.4, Color("fff0b8", 0.8), 1.5)


## Glossy black obsidian spikes.
func _draw_obsidian(x: float, id: int) -> void:
	var px := roundf(x)
	for k in 3:
		var tall := 24.0 + float(absi(hash(id * 5 + k)) % 22)
		var at := px + 4.0 + k * 11.0
		var lean := (float(k) - 1.0) * 7.0
		draw_colored_polygon([Vector2(at - 8, 0), Vector2(at + lean, -tall - 4), Vector2(at + 8, 0)], INK)
		draw_colored_polygon([Vector2(at - 5, 0), Vector2(at + lean, -tall), Vector2(at + 5, 0)], _sunlit(Color("3a2c4a")))
		draw_colored_polygon([Vector2(at - 5, 0), Vector2(at + lean, -tall), Vector2(at - 1, 0)], _sunlit(Color("8a74a8")))


## An abandoned old forge: iron anvil, an unfinished sword still red hot, chains hanging from a post.
func _draw_forge(x: float, id: int) -> void:
	var px := roundf(x)
	draw_rect(Rect2(px - 2, -58, 8, 58), INK)
	draw_rect(Rect2(px, -56, 4, 56), _sunlit(Color("6a5860")))
	draw_rect(Rect2(px - 2, -58, 40, 6), INK)
	draw_rect(Rect2(px, -56, 36, 2), _sunlit(Color("8a7680")))
	var sway := sin(_time * 1.2 + id) * 2.0
	for k in 4:
		draw_arc(Vector2(px + 30.0 + sway * k * 0.3, -50.0 + k * 5.0), 2.5, 0, TAU, 8, _sunlit(Color("a09098")), 1.5)
	draw_colored_polygon([Vector2(px + 10, 0), Vector2(px + 14, -10), Vector2(px + 8, -20), Vector2(px + 44, -20), Vector2(px + 34, -10), Vector2(px + 38, 0)], INK)
	draw_colored_polygon([Vector2(px + 13, 0), Vector2(px + 17, -10), Vector2(px + 13, -18), Vector2(px + 40, -18), Vector2(px + 31, -10), Vector2(px + 35, 0)], _sunlit(Color("5c5262")))
	draw_rect(Rect2(px + 13, -18, 27, 3), _sunlit(Color("9a90a4")))
	var heat := 0.5 + 0.5 * sin(_time * 1.8 + id)
	draw_rect(Rect2(px + 12, -23, 28, 5), INK)
	draw_rect(Rect2(px + 13, -22, 22, 3), Color("ff6a2a").lerp(Color("ffe27a"), heat))
	draw_rect(Rect2(px + 35, -22, 5, 3), _sunlit(Color("8a5a34")))
	draw_circle(Vector2(px + 24, -21), 15.0, Color("ff8a3a", 0.08 + 0.08 * heat))


## A small bubbling lava pool close to the road.
func _draw_lava_pool(x: float, id: int) -> void:
	var middle := Vector2(roundf(x) + 18.0, -2)
	draw_circle(middle + Vector2(0, -5), 24.0, Color("ff7a2a", 0.08 + 0.12 * _glow))
	draw_set_transform(middle, 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, 23.0, INK)
	draw_circle(Vector2.ZERO, 20.0, Color("c8321c"))
	draw_circle(Vector2(-2, 0), 14.0, Color("ff8a2a"))
	draw_circle(Vector2(-4, 0), 7.0, Color("ffd75e"))
	draw_set_transform(Vector2.ZERO)
	for k in 3:
		var t := fposmod(_time * 0.9 + k * 0.33 + id * 0.2, 1.0)
		draw_circle(middle + Vector2(-10.0 + k * 9.0, -2.0 - t * 6.0), 3.0 * sin(t * PI), Color("ffd75e"))


## Grey ash drifting down and embers rising; the higher we go, the thicker the embers.
func _draw_ash() -> void:
	if _fire <= 0.0:
		return
	for i in 26:
		var fall := fposmod(_time * (0.05 + float(i % 4) * 0.015) + i * 0.173, 1.0)
		var at := Vector2(fposmod(float(i * 83) - _time * 14.0 + sin(_time * 0.9 + i) * 10.0 - sim.scroll * 0.35, Sim.WIDTH), -HEIGHT + fall * HEIGHT)
		draw_rect(Rect2(at.round(), Vector2(2.0 + float(i % 2), 2)), Color("d8ccd0", 0.55 * _fire * (1.0 - 0.6 * _glow) * minf(1.0, sin(fall * PI) * 3.0)))
	for i in 12 + int(_glow * 22.0):
		var rise := fposmod(_time * (0.14 + float(i % 5) * 0.035) + i * 0.137, 1.0)
		var at := Vector2(fposmod(float(i * 61) + sin(_time * 1.6 + i * 1.3) * 14.0 - sim.scroll * 0.4, Sim.WIDTH), -rise * 122.0)
		draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(Color("ffd75e").lerp(Color("ff5a2a"), rise), _fire * sin(rise * PI)))


## Layers of a stream of fire, from the outer flames to the hot core, and the glow of the whole.
const DRAGON_FIRE: Array[Color] = [Color("d8321a"), Color("ff8a2a"), Color("ffe88a"), Color("ff6a1a")]
const SOUL_FIRE: Array[Color] = [Color("3a4ad8"), Color("4ab0ff"), Color("d8f8ff"), Color("3a7aff")]
## The head of the stream takes this long to cross the whole team; once the mouth closes its tail follows as fast.
const JET_TIME := 0.6


func _step_jet(dt: float) -> void:
	if not _jet.is_empty():
		var unit: Sim.Unit = _jet.unit
		var gone := unit.dead or unit.turning > 0.0 or not unit in sim.enemies
		if gone or unit.stun <= 0.0:
			_jet.t += dt
		if _jet.cut < 0.0 and (gone or _jet.t >= Data.BREATH_REACH + Data.BREATH_COUNT * Data.BREATH_TICK - 0.1):
			_jet.cut = _jet.t
		if _jet.cut >= 0.0 and _jet.t >= _jet.cut + JET_TIME:
			_jet = {}
	_breath = move_toward(_breath, 0.0 if _jet.is_empty() or _jet.cut >= 0.0 else 1.0, dt * 4.0)


## The dragon's lair catches fire behind the dragon on its first pass, and from then on burns until the battle is over.
func _step_lair(dragon: Sim.Unit, dt: float) -> void:
	var burning := dragon != null and not dragon.dead and "longphi" in dragon.begun and sim.state.on_road()
	_lair = move_toward(_lair, 1.0 if burning else 0.0, dt * (3.0 if burning else 0.8))
	if not burning:
		return
	_lair_edge = dragon.x if dragon.stance == "flight" and dragon.lasted < Data.FLIGHT_TIME else -40.0
	_lair_heat = Sim.lair_heat(dragon) / Data.LAIR_BURN
	_lair_tick -= dt
	if _lair_tick > 0.0:
		return
	_lair_tick = 1.0
	for ally in sim.friends():
		if not ally.dead and not ally.is_absent() and ally.buff("immortal") <= 0.0:
			_popup(Vector2(ally.x - 18.0, -20.0), Data.fmt(ally.max_hp * Sim.lair_heat(dragon) / 100.0), Color("ff7a3a"), 11, 0.8)
			_burst(Vector2(ally.x, -8.0), Color("ffb03a"), 5, 90.0)


## Tongues of fire standing on the ground from one place to another, each one flickering on its own.
func _draw_flames(from: float, to: float, gap: float, tall: float, show: float, shift: float) -> void:
	for i in range(ceili((from - shift) / gap), floori((to - shift) / gap) + 1):
		var x := i * gap + shift
		var beat := 0.5 + 0.5 * sin(_time * (6.0 + absi(i * 5 % 4)) + i * 2.3)
		var high := tall * (0.5 + 0.17 * absi(i * 7 % 4)) * (0.72 + 0.28 * beat) * (0.3 + 0.7 * show)
		var lean := sin(_time * 5.0 + i * 1.7) * gap * 0.35
		for layer: Array in [[0.95, 1.0, Color("d8321a", 0.8)], [0.62, 0.7, Color("ff8a2a", 0.9)], [0.32, 0.4, Color("ffe88a", 0.95)]]:
			var half: float = gap * layer[0]
			var top: float = high * layer[1]
			draw_colored_polygon([Vector2(x - half, 0), Vector2(x - half * 0.75 + lean * 0.2, -top * 0.42), Vector2(x + lean, -top), Vector2(x + half * 0.7 + lean * 0.2, -top * 0.36), Vector2(x + half, 0)], Color(layer[2], layer[2].a * show))


## The burning lair: a wall of fire behind everyone, higher as it gets hotter, and low flames in front of their feet.
func _draw_lair() -> void:
	if _lair <= 0.0:
		return
	_draw_flames(_lair_edge, Sim.WIDTH + 20.0, 25.0, minf(88.0, 62.0 * _lair_heat), _lair * 0.85, 9.0)
	for i in 30:
		var rise := fposmod(_time * (0.5 + i % 4 * 0.12) + i * 0.173, 1.0)
		var at := Vector2(fposmod(i * 71.0 + sin(_time * 2.0 + i) * 12.0, Sim.WIDTH), -10.0 - rise * 100.0)
		if at.x > _lair_edge:
			draw_rect(Rect2(at.round(), Vector2(3, 3)), Color("ffd75e" if i % 2 else "ff8a2a", _lair * (1.0 - rise)))


func _draw_lair_front() -> void:
	if _lair > 0.0:
		_draw_flames(_lair_edge, Sim.WIDTH + 20.0, 21.0, 20.0, _lair * 0.85, 0.0)


## Where the open mouth of the dragon, or of its soul, is.
func _maw(unit: Sim.Unit) -> Vector2:
	if "longhon" in unit.begun:
		return Vector2(unit.x - 14.0, -44.0 - unit.fly) + _soul_sway(unit)
	return Vector2(unit.x - float(unit.info.muzzle[0]) * unit.facing, -float(unit.info.muzzle[1]) - unit.fly)


## The dragon inhales (fire swirling into its mouth), then breathes a stream of fire that rolls out over the team.
func _draw_breath() -> void:
	var dragon := sim.boss()
	if dragon != null and dragon.info.get("rage", "") == "longviem" and dragon.turning <= 0.0:
		if dragon.breath > 0.0 and not dragon.blown:
			_draw_inhale(_maw(dragon), 1.0 - clampf((dragon.breath - Data.BREATH_REACH - Data.BREATH_COUNT * Data.BREATH_TICK) / Data.INHALE_TIME, 0.0, 1.0), DRAGON_FIRE)
			# The reverse scale under its neck lights up: this is when it takes extra damage.
			var scale_at := _maw(dragon) + Vector2(58.0, 26.0)
			draw_circle(scale_at, 10.0 + sin(_time * 12.0) * 2.0, Color("8ff0ff", 0.35))
			draw_colored_polygon([scale_at + Vector2(-5, -4), scale_at + Vector2(0, -7), scale_at + Vector2(5, -4), scale_at + Vector2(0, 7)], Color("e0ffff"))
		elif "longhon" in dragon.begun and dragon.pulse < Data.SOUL_DRAW:
			_draw_inhale(_maw(dragon), dragon.pulse / Data.SOUL_DRAW, SOUL_FIRE)
		elif dragon.stance == "flight":
			# On the wing it pours fire on the ground under it.
			var mouth := _maw(dragon)
			_draw_stream(mouth, Vector2(mouth.x + dragon.facing * 26.0, 0.0), 1.0, 0.0, 26.0, DRAGON_FIRE)
	# The stream itself rolls behind the team; only a veil of it passes in front, so everyone can still be seen.
	_draw_jet(0.4)


func _draw_jet(show: float) -> void:
	if _jet.is_empty():
		return
	var colors := SOUL_FIRE if "longhon" in _jet.unit.begun else DRAGON_FIRE
	var tail: float = 0.0 if _jet.cut < 0.0 else (_jet.t - _jet.cut) / JET_TIME
	_draw_stream(_maw(_jet.unit), Vector2(-30.0, -30.0), minf(1.0, _jet.t / JET_TIME), tail, 58.0 * (0.6 if _jet.unit.choked and colors == DRAGON_FIRE else 1.0), colors, show)
	if show < 1.0:
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color(colors[3], 0.12 * _breath))


func _draw_inhale(mouth: Vector2, full: float, colors: Array[Color]) -> void:
	for i in 26:
		var t := fposmod(_time * 1.5 + i * 0.137, 1.0)
		var from := mouth + Vector2.from_angle(PI * 0.55 + i * 2.4) * Vector2(150.0, 74.0) * (1.0 - t)
		draw_rect(Rect2(from.round(), Vector2(3, 3)), Color(colors[2] if i % 2 else colors[1], t))
	draw_circle(mouth, 8.0 + full * 16.0, Color(colors[1], 0.35))
	draw_circle(mouth, 4.0 + full * 9.0 + sin(_time * 30.0), Color(colors[2], 0.9))


## A stream of fire flaring from a mouth toward goal. Only the part between tail and head (0 at the mouth, 1 at the
## goal) is there: the head rolls outward when the breath starts, and the tail leaves the mouth when it ends.
func _draw_stream(mouth: Vector2, goal: Vector2, head: float, tail: float, wide: float, colors: Array[Color], show := 1.0) -> void:
	if head - tail < 0.02:
		return
	var girth := func(t: float) -> float:
		var tip := 1.0 if head >= 1.0 else sqrt(clampf((head - t) / 0.16, 0.0, 1.0))
		var end := 1.0 if tail <= 0.0 else sqrt(clampf((t - tail) / 0.22, 0.0, 1.0))
		return (4.0 + wide * pow(t, 0.8)) * tip * end
	for layer: Array in [[Color(colors[0], 0.7 * show), 1.0, 0.0], [Color(colors[1], 0.7 * show), 0.68, 1.7], [Color(colors[2], 0.75 * show), 0.3, 3.1]]:
		var above := PackedVector2Array()
		var below := PackedVector2Array()
		for k in 21:
			var t := lerpf(tail, head, k / 20.0)
			var spine := mouth.lerp(goal, t)
			var half: float = girth.call(t) * float(layer[1])
			above.append(spine + Vector2(0, -half + sin(_time * 26.0 - t * 16.0 + layer[2]) * 5.0 * t))
			below.append(Vector2(spine.x, minf(0.0, spine.y + half * 0.8 + sin(_time * 23.0 - t * 14.0 + layer[2]) * 4.0 * t)))
		for k in 20:
			draw_primitive([above[k], above[k + 1], below[k + 1], below[k]], [layer[0]], [])
	if head < 1.0:
		# The rolling front: a ball of fire that grows on its way.
		var front := mouth.lerp(goal, head)
		var ball: float = 7.0 + wide * 0.62 * pow(head, 0.8)
		for i in 7:
			var puff := front + Vector2.from_angle(i * TAU / 7.0 + _time * 9.0) * ball * 0.55
			draw_circle(Vector2(puff.x, minf(puff.y, -ball * 0.3)), ball * 0.5, Color(colors[i % 2], 0.75 * show))
		draw_circle(front, ball * 0.5, Color(colors[2], 0.9 * show))
	# Clots of fire carried along by the stream, so the eye can follow it outward.
	for i in 30:
		var t := fposmod(_time * 1.6 + i * 0.0333 + 0.21 * (i % 3), 1.0)
		if t < tail or t > head:
			continue
		var at := mouth.lerp(goal, t) + Vector2(0, sin(i * 2.7) * girth.call(t) * 0.75)
		var long := 6.0 + 16.0 * t
		var along := (goal - mouth).normalized() * long
		draw_line(at - along, at, Color(colors[2] if i % 3 else colors[0], 0.55 * show), 2.0 + 3.0 * t)
		draw_circle(at, 2.0 + 4.0 * t, Color(colors[2] if i % 3 else colors[1], 0.8 * show))


# --- The dragon soul ------------------------------------------------------------

## Whether the soul has its mouth open: drawing breath, breathing fire, or diving.
func _soul_gapes(unit: Sim.Unit) -> bool:
	return "longhon" in unit.begun and (unit.pulse < Sim.SOUL_BLOWN or Sim.soul_dive(unit) >= 0.0)


## The soul never holds still: it weaves in the air, rears back while drawing breath and leans into its fire.
func _soul_sway(unit: Sim.Unit) -> Vector2:
	var sway := Vector2(sin(_time * 2.1) * 7.0, -7.0 + sin(_time * 3.3) * 5.0)
	if unit.pulse < Data.SOUL_DRAW:
		sway += Vector2(18.0, -4.0) * smoothstep(0.0, 1.0, unit.pulse / Data.SOUL_DRAW)
	elif unit.pulse < Sim.SOUL_BLOWN:
		sway += Vector2(18.0, -4.0).lerp(Vector2(-10.0 + sin(_time * 40.0) * 1.5, 2.0), minf(1.0, (unit.pulse - Data.SOUL_DRAW) * 6.0))
	return sway


## The soul dives through the team and out of sight, then comes back higher up. A pale shape stays where it stood,
## because that is where the team keeps aiming.
func _draw_soul_dive(unit: Sim.Unit) -> void:
	var dive := Sim.soul_dive(unit)
	var arts := Sprites.frames("hoalong_2_danh")
	var art := arts[int(_time * 10.0) % arts.size()]
	var size := art.get_size() * unit.size
	var still := Sprites.frames("hoalong_2")[0]
	draw_texture_rect(still, Rect2((Vector2(unit.x + _shift(unit), 0.0) + _soul_sway(unit) - Vector2(size.x * 0.5, size.y - unit.size)).round(), still.get_size() * unit.size), false, Color(0.6, 0.8, 1.0, 0.28))
	for i in range(5, -1, -1):
		var then := dive - i * 0.028
		if then < 0.0 or (then < 0.5) != (dive < 0.5):
			continue
		var out := then < 0.5
		var foot := Vector2(Sim.soul_x(unit, then) + 40.0, 0.0 if out else -22.0 * sin((then - 0.5) * TAU))
		var rect := Rect2((foot - Vector2(size.x * 0.5, size.y - unit.size)).round(), size)
		if not out:
			rect.size.x = -size.x
		draw_texture_rect(art, rect, false, Color.WHITE if i == 0 else Color(0.45, 0.75, 1.0, 0.34 - i * 0.05))
		if i == 0:
			# Blue fire streaming off its body.
			for k in 26:
				var drift := fposmod(_time * 2.2 + k * 0.137, 1.0)
				var at := foot + Vector2((drift * 150.0 - 40.0) * (1.0 if out else -1.0), -size.y * (0.15 + 0.7 * fposmod(k * 0.618, 1.0)))
				draw_circle(at, 7.0 * (1.0 - drift) + 1.0, Color(SOUL_FIRE[k % 3], 0.6 * (1.0 - drift)))


# --- Spirit pet of the team ---------------------------------------------------

## How far (0 to 1) the pet is on its way to its prey: it sets off a moment before the bite and trots back after.
func _mate_reach() -> float:
	var back := 1.0 - clampf((_mate_since - 0.12) / 0.38, 0.0, 1.0)
	var out := 0.0
	if sim.phase == Sim.Phase.FIGHT and not sim.mate.owner.dead and sim.mate.cooldown < MATE_LEAD and _mate_since > 0.4:
		out = 1.0 - maxf(0.0, sim.mate.cooldown) / MATE_LEAD
	var reach := maxf(back, out)
	return reach * reach * (3.0 - 2.0 * reach)


func _step_mate(dt: float) -> void:
	_mate_since += dt
	_mate_pose = maxf(0.0, _mate_pose - dt)
	if sim.mate == null:
		return
	if sim.mate.kind.ends_with("@rare") and randf() < dt * 5.0:
		# A Rare pet glitters.
		_sparks.append({"pos": _mate_spot() + Vector2(randf_range(-20, 20), randf_range(-44, -6)), "vel": Vector2(0, -12), "color": [Color("ff9ae0"), GOLD, Color.WHITE][randi() % 3], "t": 0.0, "life": 0.7, "gravity": 0.0})
	_mate_rise = move_toward(_mate_rise, 0.0 if sim.mate_breath.is_empty() else 1.0, dt * 4.0)
	if _mate_since > 0.5:
		# Aim at the first enemy in line, the one it is about to bite.
		var near := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return not foe.dead and not foe.buried and foe.x < Sim.WIDTH - 12.0)
		if near.is_empty():
			_mate_goal = sim.mate.x
		else:
			_mate_goal = maxf(sim.mate.x, near.map(func(foe: Sim.Unit) -> float: return foe.x).min() - 30.0)
	if _mate_rise > 0.6:
		var mouth := _mate_spot() + Vector2(26, -24)
		for i in 3:
			_sparks.append({"pos": mouth + Vector2(0, randf_range(-3, 3)), "vel": Vector2(randf_range(280, 560), randf_range(-40, 90)), "color": [Color("fff3b0"), Color("ffc84a"), FIRE, Color("e8483a")][randi() % 4], "t": 0.0, "life": randf_range(0.4, 0.8), "gravity": 30.0})


## Where the pet's feet are right now.
func _mate_spot() -> Vector2:
	var reach := _mate_reach()
	var lift := sin(reach * PI) * 14.0
	if sim.mate.fly > 0.0:
		lift = sim.mate.fly * (1.0 - reach * 0.5) + sin(sim.mate.age * 2.6) * 4.0
	# Chiyan rises over the team to breathe fire.
	return Vector2(lerpf(lerpf(sim.mate.x, _mate_goal, reach), 150.0, _mate_rise), -lift - _mate_rise * 50.0)


func _draw_mate() -> void:
	var mate := sim.mate
	if mate == null:
		return
	var reach := _mate_reach()
	var foot := _mate_spot()
	var walking := sim.phase == Sim.Phase.WALK or (reach > 0.02 and reach < 0.98)
	var frame := int(mate.age * (12.0 if reach > 0.0 else 6.0)) % 2 if walking or mate.fly > 0.0 or _mate_rise > 0.1 else 0
	if _mate_pose > 0.0 or reach > 0.75 or not sim.mate_breath.is_empty():
		frame = 2
	if sim.phase == Sim.Phase.WALK and mate.fly <= 0.0:
		foot.y -= absf(sin(mate.age * 9.0)) * 2.0
	var art := Sprites.frames(mate.kind)[frame]
	var breathe := sin(mate.age * 3.0) * 0.02
	var size := art.get_size() * mate.size * Vector2(1.0 - breathe, 1.0 + breathe)
	draw_texture_rect(art, Rect2((foot - Vector2(size.x * 0.5, size.y - mate.size)).round(), size), false, Color(0.6, 0.6, 0.68) if mate.owner.dead else Color.WHITE)
	if _mate_rise > 0.6:
		# A jet of flame over the team's heads, widening toward the enemies.
		var mouth := foot + Vector2(26, -22)
		for i in 64:
			var t := fposmod(_time * 1.6 + i / 64.0, 1.0)
			var at := mouth + Vector2(t * 430.0, t * t * 52.0 + sin(i * 2.7) * 18.0 * t)
			draw_circle(at, 5.0 + 12.0 * t, Color([Color("fff3b0"), Color("ffc84a"), FIRE, Color("e8483a")][mini(3, int(t * 3.0) + i % 2)], (1.0 - t * 0.75) * 0.75 * _mate_rise))
	for i in sim.mate_souls if mate.kind.begins_with("pet_meo") else 0:
		# Souls waiting for the pounce.
		var at := foot + Vector2(-20.0 + i * 10.0, -size.y - 8.0 + sin(_time * 4.0 + i) * 2.0)
		draw_circle(at, 5.0, Color("5a96ff", 0.45))
		draw_rect(Rect2((at - Vector2(2, 3)).round(), Vector2(4, 6)), Color("8ff8ff"))


## The pet casts: announce the move, and show what it does to each target.
func _play_mate(unit: Sim.Unit, id: String, targets: Array) -> void:
	var from := _mate_spot() + Vector2(12, -26)
	var info: Dictionary = Companions.SPECIES[Companions.find(id)]
	var color := Color(info.color)
	_mate_pose = 0.45
	if id != "moclinh":
		# The leaf flies so often that shouting its name each time would drown everyone else.
		_shout(from + Vector2(0, -34), Loc.t(info.skill) + "!")
	match id:
		"meo":
			var prey: Sim.Unit = targets[0]
			_mate_goal = maxf(unit.x, prey.x - 24.0)
			_mate_since = -0.15
			_streaks.append({"from": unit.x, "to": prey.x, "t": 0.0, "color": color})
			_flares.append({"kind": "claw", "x": prey.x, "y": -prey.fly - 26.0, "t": 0.0, "life": 0.4, "seed": 0})
			_burst(Vector2(prey.x, -prey.fly - 24.0), Color("8ff8ff"), 26, 210.0)
			_shake = maxf(_shake, 0.4)
		"rong":
			_ring(unit.x, FIRE, 70.0, 0.6)
			_shake = maxf(_shake, 0.4)
		_:
			for target: Sim.Unit in targets:
				_flares.append({"kind": "toss", "style": id, "x": from.x, "y": from.y, "to": target, "t": 0.0, "life": MATE_TOSS, "seed": 0})
	for target: Sim.Unit in targets:
		match id:
			"gau":
				_ring(target.x, color, 40.0, 0.6)
				_burst(Vector2(target.x, -target.fly - 26.0), color, 12, 140.0)
			"cao":
				_burst(Vector2(target.x, -target.fly - 26.0), SAND, 16, 90.0)
			"ca":
				_ring(target.x, WATER, 40.0, 0.7)
				_burst(Vector2(target.x, -30.0), WATER, 18, 120.0)
			"moclinh":
				_ring(target.x, LEAF, 30.0, 0.6)


## Something thrown by the pet, on its way to target: bamboo, sand, water or leaves.
func _draw_toss(flare: Dictionary) -> void:
	var target: Sim.Unit = flare.to
	var goal := Vector2(target.x, -target.fly - 24.0)
	for i in 1 if flare.style == "gau" else 6:
		var k := clampf(flare.t / flare.life * 1.3 - i * 0.05, 0.0, 1.0)
		if k <= 0.0 or k >= 1.0:
			continue
		var at := Vector2(flare.x, flare.y).lerp(goal, k) + Vector2(0, -sin(k * PI) * 30.0)
		match str(flare.style):
			"gau":
				draw_set_transform(at, k * 9.0)
				draw_rect(Rect2(-15, -4, 30, 8), INK)
				draw_rect(Rect2(-13, -2, 26, 4), Color("5fae4a"))
				for joint: float in [-6.0, 4.0]:
					draw_rect(Rect2(joint, -2, 2, 4), Color("c8f08a"))
			"moclinh":
				draw_set_transform(at, k * 8.0 + i)
				var long := 8.0 if i == 0 else 4.0
				draw_rect(Rect2(-long - 1, -long * 0.5 - 1, long * 2 + 2, long + 2), INK)
				draw_rect(Rect2(-long, -long * 0.5, long * 2, long), [LEAF, Color("e6f7a0"), Color("5fb84a")][i % 3])
			"ca":
				draw_circle(at, 5.0 - i * 0.6, Color("4fb8e8") if i % 2 == 0 else WATER)
			_:
				at += Vector2(sin(i * 2.4), cos(i * 1.7)) * 7.0
				draw_rect(Rect2(at.round(), Vector2(4, 4)), Color("ffe2a0") if i % 2 == 0 else SAND)
		draw_set_transform(Vector2.ZERO)


# --- Heroes -------------------------------------------------------------------

## Cultivator sprites are drawn facing right; beasts and enemies face left.
func _flipped(unit: Sim.Unit) -> bool:
	return (unit.facing > 0.0) != (unit.is_hero() or unit.info.has("mirror"))


# --- Ultimates and the Grounds of Inheritance ---------------------------------

## Boundless Sword Domain: the sky darkens, swords hang thickly overhead, a sword array spreads across the ground.
func _draw_domain() -> void:
	if _domain <= 0.0:
		return
	var clear := Color(_domain_color.darkened(0.8), 0.0)
	var dark := Color(_domain_color.darkened(0.8), 0.72 * _domain)
	var right := Sim.WIDTH
	draw_polygon([Vector2(0, -HEIGHT), Vector2(right, -HEIGHT), Vector2(right, 0), Vector2(0, 0)], [dark, dark, Color(dark, 0.45 * _domain), Color(dark, 0.45 * _domain)])
	draw_polygon([Vector2(0, -HEIGHT), Vector2(right, -HEIGHT), Vector2(right, -HEIGHT + 40.0), Vector2(0, -HEIGHT + 40.0)], [Color(_domain_color, 0.3 * _domain), Color(_domain_color, 0.3 * _domain), clear, clear])
	draw_set_transform(Vector2(right * 0.5, -3), 0.0, Vector2(1.0, 0.07))
	for ring in 3:
		draw_arc(Vector2.ZERO, 330.0 - ring * 80.0, 0, TAU, 64, Color(_domain_color, (0.7 - ring * 0.18) * _domain), 10.0)
	draw_set_transform(Vector2.ZERO)
	for i in 26:
		var row := i % 3
		var x := fposmod(i * 28.4 + _time * (6.0 + row * 5.0), right + 40.0) - 20.0
		var y := -HEIGHT + 14.0 + row * 17.0 + sin(_time * 2.0 + i * 1.7) * 3.0
		_draw_sword(Vector2(x, y), PI * 0.5, 1.5 + row * 0.35, (0.4 + row * 0.2) * _domain)


## Wash a color over the whole field, strong at the top and fading toward the ground.
func _shroud(color: Color, alpha: float) -> void:
	var top := Color(color, alpha)
	var low := Color(color, alpha * 0.5)
	draw_polygon([Vector2(0, -HEIGHT), Vector2(Sim.WIDTH, -HEIGHT), Vector2(Sim.WIDTH, 0), Vector2(0, 0)], [top, top, low, low])


## Sacred Mountain Avatar: a giant golden figure behind the whole team, glowing outline, a halo spinning behind.
## When about to vanish it swells and blazes, warning of the explosion.
func _draw_titan() -> void:
	if _titan <= 0.0:
		return
	var ours := _titan_kind == "thuan"
	var tone := Color("ffd75e") if ours else Color("ff9a7a")
	var ending := 0.0 if sim.titan.is_empty() else 1.0 - clampf(sim.titan.left / 0.7, 0.0, 1.0)
	_shroud(Color("1a1408") if ours else Color("240c0c"), 0.78 * _titan)
	var shape := Sprites.frames(_titan_kind)[0]
	var glow := Sprites.frames(_titan_kind, true)[0]
	var size := shape.get_size() * (6.6 + ending * 0.7)
	var foot := Vector2(clampf(_titan_x, 90.0, Sim.WIDTH - 90.0), 4.0 + 40.0 * (1.0 - _titan))
	var heart := foot + Vector2(0, -74.0)
	for i in 16:
		var ray := Vector2.from_angle(i * TAU / 16.0 + _time * 0.35)
		draw_colored_polygon([heart + ray * 44.0 + ray.orthogonal() * 7.0, heart + ray * (118.0 + 10.0 * sin(_time * 3.0 + i)), heart + ray * 44.0 - ray.orthogonal() * 7.0], Color(tone, 0.26 * _titan))
	draw_circle(heart, 66.0, Color(tone, 0.22 * _titan))
	draw_arc(heart, 66.0, 0, TAU, 56, Color(tone.lightened(0.4), 0.9 * _titan), 4.0)
	draw_arc(heart, 76.0, 0, TAU, 56, Color(tone, 0.5 * _titan), 2.0)
	var rect := Rect2((foot - Vector2(size.x * 0.5, size.y)).round(), size)
	if not ours:
		rect.size.x = -size.x
	# Glowing outline: a white silhouette tinted gold, offset in four directions.
	for way: Vector2 in [Vector2(-4, 0), Vector2(4, 0), Vector2(0, -4), Vector2(0, 3)]:
		draw_texture_rect(glow, Rect2(rect.position + way, rect.size), false, Color(tone.lightened(0.55), 0.85 * _titan))
	draw_texture_rect(shape, rect, false, Color(1.15, 0.92, 0.5, _titan) if ours else Color(1.2, 0.8, 0.65, _titan))
	draw_texture_rect(glow, rect, false, Color(tone.lightened(0.5), (0.06 + 0.05 * sin(_time * 5.0) + 0.8 * ending) * _titan))


## A fire phoenix flying across with wings spread, trailing a tail of fire.
func _draw_phoenix() -> void:
	if sim.phoenix.is_empty():
		return
	var dir: float = sim.phoenix.dir
	var at := Vector2(sim.phoenix.x, -58.0 + sin(_time * 6.0) * 5.0)
	var flap := sin(_time * 13.0)
	_shroud(Color("5a1a08"), 0.4)
	for i in 16:
		var back := at + Vector2(-dir * (20.0 + i * 13.0), 12.0 + sin(_time * 10.0 - i * 0.7) * (4.0 + i * 0.9))
		draw_circle(back, 17.0 - i * 0.9, Color("ff5a2a").lerp(Color("ffd75e"), fposmod(i * 0.37 + _time * 2.0, 1.0)))
		draw_circle(Vector2(back.x, -4.0 - fposmod(_time * 60.0 + i * 11.0, 26.0)), 7.0 - i * 0.3, Color("ff8a3a", 0.8))
	for layer: Array in [[1.25, Color("d83a1a")], [1.0, Color("ff8a3a")], [0.62, Color("ffe08a")]]:
		var k: float = layer[0]
		var tone: Color = layer[1]
		for side: float in [-1.0, 1.0]:
			# The wings flare up and down on both sides of the body, tips swept back.
			var lift := side * (44.0 + 13.0 * flap) * (1.0 if side < 0.0 else 0.72)
			draw_colored_polygon([at + Vector2(dir * 16.0, side * 3.0) * k, at + Vector2(-dir * 2.0, lift) * k, at + Vector2(-dir * 44.0, lift * 1.1) * k, at + Vector2(-dir * 24.0, lift * 0.5) * k, at + Vector2(-dir * 20.0, side * 4.0) * k], tone)
		draw_colored_polygon([at + Vector2(dir * 40.0, -3.0) * k, at + Vector2(dir * 16.0, -13.0) * k, at + Vector2(-dir * 26.0, -4.0) * k, at + Vector2(-dir * 22.0, 9.0) * k, at + Vector2(dir * 14.0, 10.0) * k], tone)
	draw_colored_polygon([at + Vector2(dir * 38.0, -7.0), at + Vector2(dir * 52.0, -2.0), at + Vector2(dir * 38.0, 2.0)], Color("ffe9a0"))
	draw_circle(at + Vector2(dir * 28.0, -5.0), 2.5, INK)
	for i in 3:
		draw_line(at + Vector2(dir * 20.0, -11.0), at + Vector2(dir * (8.0 - i * 5.0), -26.0 - i * 3.0), Color("ffe08a"), 2.5)


## Center of the venom lotus: amid the poisoned pack, drifting very smoothly with them.
func _bloom_goal() -> float:
	var prey := sim._prey(sim.lotus.source)
	if prey.is_empty():
		return _bloom_x
	var total := 0.0
	for foe in prey:
		total += foe.x
	return clampf(total / prey.size(), 150.0, Sim.WIDTH - 150.0)


## A black lotus petal edged with venom, from base at, tilted by lean (0 is straight up), of length long.
func _draw_petal(at: Vector2, lean: float, long: float, wide: float, color: Color, alpha: float) -> void:
	var way := Vector2(sin(lean) * 1.35, -cos(lean))
	var side := way.orthogonal().normalized() * wide
	var tip := at + way * long
	var low := at + way * long * 0.3
	var belly := at + way * long * 0.62
	var points := PackedVector2Array([at, low + side * 0.8, belly + side, tip, belly - side, low - side * 0.8])
	draw_colored_polygon(points, Color(color, alpha))
	draw_line(at, tip, Color(color.lightened(0.25), alpha * 0.8), 2.0)
	draw_polyline(PackedVector2Array([low + side * 0.8, belly + side, tip, belly - side, low - side * 0.8]), Color("b8f05a", alpha), 2.0)


## Netherworld Venom Lotus: a giant black lotus blooming around the whole enemy pack. The back petals reach above
## the boss's head; the front petals (_draw_lotus_front) spread low over the feet, so the pack seems to stand inside the flower.
func _draw_lotus() -> void:
	if _bloom <= 0.0:
		return
	_shroud(Color("0a140c"), 0.74 * _bloom)
	var at := Vector2(_bloom_x, -2.0)
	var glow := Color("9fd84a")
	draw_circle(at + Vector2(0, -40), 118.0 + sin(_time * 2.0) * 5.0, Color(glow, 0.10 * _bloom))
	draw_circle(at + Vector2(0, -34), 82.0, Color(glow, 0.13 * _bloom))
	var sway := sin(_time * 1.4) * 0.03
	for row: Array in [[9, 124.0, 17.0, "2a1c40", 1.5], [8, 100.0, 16.0, "43286a", 1.28], [7, 74.0, 14.0, "673c98", 1.05]]:
		var count: int = row[0]
		for i in count:
			var lean := lerpf(-1.0, 1.0, i / float(count - 1)) * float(row[4]) * (0.3 + 0.7 * _bloom) + sway
			_draw_petal(at, lean, float(row[1]) * _bloom, float(row[2]), Color(str(row[3])), _bloom)
	for i in 14:
		var rise := fposmod(_time * 0.45 + i * 0.0714, 1.0)
		draw_rect(Rect2(at.x - 150.0 + i * 23.0 + sin(_time * 2.0 + i) * 6.0, -rise * 118.0, 4, 4), Color("d8ff8a", (1.0 - rise) * _bloom))


func _draw_lotus_front() -> void:
	if _bloom <= 0.0:
		return
	var at := Vector2(_bloom_x, 2.0)
	var sway := sin(_time * 1.4 + 1.0) * 0.04
	for i in 6:
		var lean := lerpf(-1.0, 1.0, i / 5.0) * 1.5 + sway
		var root_at := at + Vector2(sin(lean) * 34.0, 0)
		_draw_petal(root_at, lean, lerpf(20.0, 92.0, absf(lean) / 1.5) * _bloom, 10.0, Color("7a48b0"), 0.82 * _bloom)
	for i in 12:
		var drift := _bloom_x - 170.0 + fposmod(i * 61.0 + _time * (12.0 + i % 4 * 5.0), 340.0)
		draw_circle(Vector2(drift, -7.0 - sin(_time * 1.3 + i) * 4.0), 15.0 + i % 3 * 5.0, Color("8fc83a", 0.16 * _bloom))


## Butterfly Dream: purple dusk, butterflies fluttering everywhere.
func _draw_dusk() -> void:
	if _dusk <= 0.0:
		return
	_shroud(Color("3a1a5a"), 0.6 * _dusk)
	draw_circle(Vector2(560, -92), 26.0, Color("f8e0ff", 0.35 * _dusk))
	draw_circle(Vector2(560, -92), 20.0, Color("fff0ff", 0.5 * _dusk))
	for i in 16:
		var at := Vector2(fposmod(i * 47.0 + _time * (22.0 + i % 5 * 7.0), Sim.WIDTH + 40.0) - 20.0, -64.0 + sin(_time * 1.6 + i * 1.9) * 40.0)
		_draw_butterfly(at, 1.0 + 0.35 * float(i % 3), [Color("d69aff"), Color("ffb0e0"), Color("b0c8ff")][i % 3], 0.85 * _dusk, i)


func _draw_butterfly(at: Vector2, scale_by: float, color: Color, alpha: float, order: int) -> void:
	var flap := 0.35 + 0.65 * absf(sin(_time * 9.0 + order * 1.3))
	for side: float in [-1.0, 1.0]:
		var wing := Vector2(side * 7.0 * flap, -6.0) * scale_by
		draw_colored_polygon([at, at + wing, at + Vector2(side * 8.0 * flap, 1.0) * scale_by], Color(color, alpha))
		draw_colored_polygon([at, at + Vector2(side * 6.0 * flap, 1.0) * scale_by, at + Vector2(side * 4.0 * flap, 6.0) * scale_by], Color(color.lightened(0.3), alpha))
	draw_line(at + Vector2(0, -3) * scale_by, at + Vector2(0, 4) * scale_by, Color(INK, alpha), 1.5)


## Peak Splitting Slash wind-up: a great sword appears behind the back and is raised gradually, blood turning into
## fire that gathers into the blade.
func _draw_windup() -> void:
	for unit in sim.friends() + sim.enemies:
		if unit.windup <= 0.0 or unit.dead:
			continue
		var k := 1.0 - unit.windup / Sim.WINDUP_TIME
		var way := unit.facing
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("1a0806", 0.5 * minf(1.0, k * 3.0)))
		var grip := Vector2(unit.x - way * 6.0, -40.0)
		# From tipped backward to upright, trembling at the end of the beat.
		var lean := lerpf(2.5, 1.75, smoothstep(0.0, 1.0, k))
		var angle := -lean if way > 0.0 else lean - PI
		angle += sin(_time * 60.0) * 0.03 * k
		var texture := Sprites.frames("phikiem")[0]
		var big := 2.0 + 4.4 * smoothstep(0.0, 0.7, k)
		var blade := grip + Vector2.from_angle(angle) * texture.get_width() * big * 0.42
		draw_circle(blade, 30.0 + 22.0 * k, Color("ff7a3a", 0.22 + 0.1 * sin(_time * 30.0)))
		draw_set_transform(blade, angle, Vector2(big * 1.12, big * 1.3))
		draw_texture(Sprites.frames("phikiem", true)[0], -texture.get_size() * 0.5, Color("ff8a3a", 0.85))
		draw_set_transform(blade, angle, Vector2(big, big))
		draw_texture(texture, -texture.get_size() * 0.5, Color(1.3, 0.95, 0.7))
		draw_set_transform(Vector2.ZERO)
		for i in 18:
			var pull := fposmod(_time * 1.8 + i * 0.055, 1.0)
			var from := Vector2(unit.x + sin(i * 2.4) * 60.0, -8.0 - fposmod(i * 17.0, 50.0))
			draw_rect(Rect2(from.lerp(blade, pull), Vector2(4, 4)), Color("ff4a3a").lerp(Color("ffd75e"), pull))


## Heaven Severing Slash charging: a giant sword grows above the prey as spirit energy gathers toward it.
func _draw_charge() -> void:
	for unit in sim.friends() + sim.enemies:
		if unit.channel <= 0.0 or unit.dead:
			continue
		var target := sim._mark(unit)
		if target == null:
			continue
		var k := 1.0 - unit.channel / Sim.CHARGE_TIME
		var tone := Color("ffd75e") if unit.is_ally() else Color("ff8a7a")
		var at := Vector2(target.x, -HEIGHT + 34.0 - 10.0 * (1.0 - k))
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color(TEXT_DARK, 0.35 * minf(1.0, k * 3.0)))
		draw_rect(Rect2(target.x - 1.0 - 9.0 * k, -HEIGHT, 2.0 + 18.0 * k, HEIGHT), Color(tone, 0.10 + 0.16 * k))
		draw_circle(at, 26.0 + 20.0 * k + sin(_time * 14.0) * 3.0, Color(tone, 0.16 + 0.14 * k))
		for i in 16:
			var pull := fposmod(_time * 1.3 + i * 0.173, 1.0)
			var out := Vector2.from_angle(i * 2.4) * Vector2(150.0, 70.0) * (1.0 - pull)
			draw_line(at + out, at + out * 0.86, Color(tone, pull * 0.9), 2.0)
		_draw_sword(at + Vector2(sin(_time * 50.0) * 1.5 * k, 0), PI * 0.5, 2.0 + 4.6 * k, 0.55 + 0.45 * k)
		draw_set_transform(Vector2(target.x, -3), 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 60.0 - 26.0 * k, 0, TAU, 36, Color(tone, 0.9), 4.0)
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2(unit.x, -unit.fly - 26.0), 22.0 + sin(_time * 20.0) * 2.0, Color(tone, 0.25))


## The fork at trial 1, or the remnant soul asking a question at trial 2. The text on the choices is placed by ui.gd.
func _draw_choice() -> void:
	var show := smoothstep(0.0, 0.4, (Sim.DOOR_TIME if sim.wave == 1 else Sim.ASK_TIME) - sim.timer)
	draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color(TEXT_DARK, 0.4 * show))
	var hero := sim.heroes[0]
	_draw_unit(hero)
	if sim.wave == 1:
		for i in sim.choices.size():
			_draw_gate(sim.choice_x(i), Color(Legacy.DOORS[sim.choices[i].door].color), i, show)
		_text(Vector2(Sim.WIDTH * 0.5, -HEIGHT + 14.0), Loc.t("UI_TRIAL_DOORS") % [sim.room + 1, Legacy.ROOMS, sim.wit, ceili(sim.timer)], 12, Color(GOLD, show))
		return
	# The remnant soul floats in a halo of light.
	var at := Vector2(648, -20.0 + sin(_time * 1.6) * 4.0)
	draw_circle(at + Vector2(0, -36), 54.0 + sin(_time * 2.0) * 3.0, Color(_trial_tint(), 0.14 * show))
	draw_circle(at + Vector2(0, -36), 38.0, Color(_trial_tint(), 0.16 * show))
	var soul := Sprites.frames(sim._master().kind)[0]
	var size := soul.get_size() * 4.0
	draw_texture_rect(soul, Rect2((at - Vector2(size.x * 0.5, size.y)).round(), Vector2(-size.x, size.y)), false, Color(1, 1, 1, 0.85 * show))
	_text(Vector2(420.0, -HEIGHT + 14.0), Loc.t("UI_ASK_TIME") % [Loc.t(sim.question), ceili(sim.timer)], 13, Color(GOLD, show))


## An ancient stone gate, filled with spirit energy in the color of what waits behind it.
func _draw_gate(x: float, tone: Color, order: int, show: float) -> void:
	var stone := Color("5a6a86", show)
	var light := Color("8a9cba", show)
	draw_rect(Rect2(x - 27, -62, 54, 62), Color(TEXT_DARK, show))
	draw_rect(Rect2(x - 24, -58, 48, 58), Color(tone.darkened(0.65), show))
	for i in 7:
		var rise := fposmod(_time * 0.5 + i * 0.143 + order * 0.3, 1.0)
		draw_circle(Vector2(x + sin(i * 2.1 + _time * 1.7) * 14.0, -rise * 52.0 - 4.0), 7.0 * (1.0 - rise) + 2.0, Color(tone, 0.55 * (1.0 - rise) * show))
	for side: float in [-1.0, 1.0]:
		var left := x + side * 28.0 - 6.0
		draw_rect(Rect2(left - 1, -65, 14, 65), Color(TEXT_DARK, show))
		draw_rect(Rect2(left, -64, 12, 64), stone)
		draw_rect(Rect2(left, -64, 4, 64), light)
	draw_colored_polygon([Vector2(x - 46, -62), Vector2(x - 38, -74), Vector2(x + 38, -74), Vector2(x + 46, -62)], Color(TEXT_DARK, show))
	draw_colored_polygon([Vector2(x - 42, -64), Vector2(x - 36, -72), Vector2(x + 36, -72), Vector2(x + 42, -64)], light)
	draw_circle(Vector2(x, -68), 4.0, Color(tone, (0.7 + 0.3 * sin(_time * 4.0 + order)) * show))


## Great bosses are huge, so they are drawn further back, placing their standing point at the front foot rather than mid-body.
func _shift(unit: Sim.Unit) -> float:
	return -40.0 * unit.facing if unit.is_giant() else 0.0


## Ye Ying's afterimage along the dash to behind the prey.
func _draw_streak(streak: Dictionary) -> void:
	var fade: float = 1.0 - streak.t / STREAK_TIME
	if streak.has("color"):
		# The spirit beasts turn into streaks of light merging into the colossal beast.
		draw_line(Vector2(streak.from, -22), Vector2(streak.to, -40), Color(streak.color, fade * 0.7), 9.0 * fade)
		draw_line(Vector2(streak.from, -22), Vector2(streak.to, -40), Color(1, 1, 1, fade), 3.0 * fade)
		return
	var texture := Sprites.frames("anh")[0]
	var size := texture.get_size() * 3.0
	for i in 5:
		var x := lerpf(streak.from, streak.to, i / 5.0)
		draw_texture_rect(texture, Rect2(Vector2(x - size.x * 0.5, -size.y + 3.0).round(), size), false, Color(0.75, 0.35, 0.6, fade * (0.15 + i * 0.09)))
	draw_line(Vector2(streak.from, -26), Vector2(streak.to, -26), Color("ff6a7e", fade * 0.7), 5.0 * fade)
	draw_line(Vector2(streak.from, -26), Vector2(streak.to, -26), Color(1, 1, 1, fade), 2.0 * fade)


## A flat ring of light lying on the ground.
func _draw_ring(ring: Dictionary) -> void:
	var k: float = ring.t / ring.life
	var grow := 1.0 - pow(1.0 - k, 3.0)
	var color := Color(ring.color, 1.0 - k)
	draw_set_transform(Vector2(ring.x, -3), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, ring.radius * grow, Color(color, color.a * 0.22))
	draw_arc(Vector2.ZERO, ring.radius * grow, 0, TAU, 40, color, 5.0)
	draw_set_transform(Vector2.ZERO)


## The magic circle spinning under Ling Zhi whenever she casts.
func _draw_circle_of_power(unit: Sim.Unit) -> void:
	var power := sin(unit.lunge * PI)
	if power <= 0.02:
		return
	var color := Color("8ff5d8", power)
	draw_set_transform(Vector2(unit.x, -3), 0.0, Vector2(1.0, 0.3))
	draw_arc(Vector2.ZERO, 34.0, 0, TAU, 36, color, 3.0)
	draw_arc(Vector2.ZERO, 24.0, 0, TAU, 30, Color(color, power * 0.7), 2.0)
	for i in 3:
		var from := Vector2.from_angle(_time * 2.0 + i * TAU / 3.0) * 33.0
		var to := Vector2.from_angle(_time * 2.0 + (i + 1) * TAU / 3.0) * 33.0
		draw_line(from, to, Color(color, power * 0.8), 2.0)
	draw_set_transform(Vector2.ZERO)


## A spell area on the ground, fading in its last second.
func _draw_zone(zone: Sim.Zone) -> void:
	var fade := minf(1.0, minf(zone.age * 4.0, zone.left * 2.0))
	if zone.style == "heal":
		for ally in sim.friends():
			if not ally.dead:
				for i in 4:
					var fall := fposmod(_time * 1.4 + i * 0.27 + ally.x * 0.01, 1.0)
					var top := Vector2(ally.x - 18.0 + i * 12.0, -84.0 + fall * 78.0)
					draw_line(top, top + Vector2(0, 9), Color("9ff5c8", fade * (1.0 - fall * 0.6)), 2.0)
		return
	if zone.blaze:
		# Laid by the dragon: a wall of fire, only as far as it has flown.
		var from := zone.x - zone.radius
		var to := zone.x + zone.radius
		if zone.way < 0.0:
			from = maxf(from, zone.edge)
		elif zone.way > 0.0:
			to = minf(to, zone.edge)
		_draw_flames(from, to, 17.0, 62.0, fade, 0.0)
		return
	var color: Color = {"sword": Color("8fe0ff"), "fire": Color("ff7a3a"), "poison": Color("9fd84a"), "lava": Color("ff5a1a")}[zone.style]
	draw_set_transform(Vector2(zone.x, -3), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, zone.radius, Color(color, 0.2 * fade))
	draw_arc(Vector2.ZERO, zone.radius, 0, TAU, 40, Color(color, 0.8 * fade), 4.0)
	draw_set_transform(Vector2.ZERO)
	if zone.style == "lava":
		# The ground cracks red, flames licking up from the cracks. Wider areas get more flames.
		var count := maxi(6, int(zone.radius / 9.0))
		for i in count:
			var x := zone.x + (float(i) / (count - 1) - 0.5) * zone.radius * 1.8
			var tall := 9.0 + 9.0 * absf(sin(_time * 7.0 + i * 2.3))
			draw_line(Vector2(x - 9, -1 - i % 2 * 2), Vector2(x + 9, -2 + i % 2), Color("ffb03a", 0.9 * fade), 3.0)
			draw_colored_polygon([Vector2(x - 5, 0), Vector2(x + sin(_time * 6.0 + i) * 4.0, -tall), Vector2(x + 5, 0)], Color("ff4a1a", 0.8 * fade))
			draw_colored_polygon([Vector2(x - 3, 0), Vector2(x + sin(_time * 6.0 + i) * 2.0, -tall * 0.55), Vector2(x + 3, 0)], Color("ffd75e", 0.95 * fade))
		return
	for i in 9:
		var x := zone.x + (i - 4) * zone.radius * 0.23
		match zone.style:
			"sword":
				# Swords stab down then pull out one after another.
				var drop := absf(sin(_time * 5.0 + i * 1.9))
				_draw_sword(Vector2(x, -10.0 - drop * 26.0), PI * 0.5, 1.5, fade * (1.0 - drop * 0.5))
			"fire":
				var tall := 16.0 + 12.0 * absf(sin(_time * 9.0 + i * 2.3))
				draw_colored_polygon([Vector2(x - 7, 0), Vector2(x + sin(_time * 7.0 + i) * 4.0, -tall), Vector2(x + 7, 0)], Color("ff5a2a", 0.75 * fade))
				draw_colored_polygon([Vector2(x - 4, 0), Vector2(x + sin(_time * 7.0 + i) * 2.0, -tall * 0.6), Vector2(x + 4, 0)], Color("ffd75e", 0.9 * fade))
			"poison":
				var bob := sin(_time * 1.8 + i * 1.3)
				draw_circle(Vector2(x + bob * 7.0, -11.0 - bob * 5.0 - i % 3 * 7.0), 13.0 + i % 3 * 3.0, Color("7fb83a", 0.2 * fade))


## Shows the power of an awakened item at work.
func _show_secret(unit: Sim.Unit, id: String, look: String) -> void:
	var middle := Vector2(unit.x, -unit.fly - 22.0)
	if not _flares.any(func(f: Dictionary) -> bool: return f.kind == "peak" and f.id == id):
		_flares.append({"kind": "peak", "id": id, "x": unit.x, "y": maxf(-unit.fly - 78.0, 24.0 - HEIGHT), "t": 0.0, "life": PEAK_TIME, "seed": 0})
		_ring(unit.x, PEAK, 46.0, 0.5)
	match look:
		"claw":
			_flares.append({"kind": "claw", "x": unit.x, "y": middle.y, "t": 0.0, "life": 0.4, "seed": 0})
		"split":
			_burst(middle, Color("8be05a"), 16, 130.0)
		"ghost":
			_burst(middle, Color("b8f0ff"), 20, 190.0)
			_ring(unit.x, Color("b8f0ff"), 54.0, 0.4)
		"flash":
			for i in 3:
				_ring(unit.x, Color("fffbe0"), 140.0 + i * 150.0, 0.5 + i * 0.15)
		"bloom", "bats":
			_burst(middle, Color("ff9ac8") if look == "bloom" else Color("c83a5a"), 22, 150.0)
		"fall":
			for foe in sim.enemies:
				if not foe.dead and foe.x < Sim.WIDTH:
					_burst(Vector2(foe.x, -24.0 - foe.fly), Color("e0a040"), 12, 110.0)
		"dragon", "qilin":
			_shake = 1.0
			for foe in sim.enemies:
				if not foe.dead and foe.x < Sim.WIDTH:
					_flares.append({"kind": "geyser", "x": foe.x, "t": 0.0, "life": 0.5, "seed": 1})
					_burst(Vector2(foe.x, -20.0 - foe.fly), FIRE, 14, 210.0)
		"venom", "spores":
			_ring(unit.x, Color("8affc0") if look == "venom" else Color("d8b0ff"), 150.0, 0.6)
			_burst(middle, Color("8affc0") if look == "venom" else Color("d8b0ff"), 24, 220.0)
		"shards", "spines":
			_flares.append({"kind": "spikes", "x": unit.x, "y": middle.y, "reach": 150.0, "t": 0.0, "life": 0.45, "seed": 14})
			_burst(middle, Color("ffe08a"), 18, 220.0)
		"smash", "snap":
			_shake = maxf(_shake, 0.6)
			_burst(middle, Color("ffb04a"), 20, 200.0)
			_ring(unit.x, FIRE, 50.0, 0.35)
		"ink":
			_burst(middle, Color("5a4a9a"), 24, 170.0)
		"wind":
			_ring(unit.x, Color("d8f4ff"), 90.0, 0.35)
			_burst(middle, Color("d8f4ff"), 14, 240.0)
		"talisman":
			_burst(middle, Color("18d890"), 18, 170.0)
		"curse":
			_burst(middle, Color("f0505a"), 16, 130.0)
		"bones":
			_shake = maxf(_shake, 0.8)
			_burst(middle, Color("fff8e4"), 30, 200.0)
			_ring(unit.x, Color("ffd75e"), 80.0, 0.8)
		"rise", "shed":
			_burst(middle, PEAK, 16, 120.0)


func _draw_flare(flare: Dictionary) -> void:
	var fade: float = 1.0 - flare.t / flare.life
	if flare.kind == "trophy":
		var icon := TrophyArt.icon(flare.id)
		var rise := 1.0 - pow(1.0 - minf(1.0, flare.t * 3.0), 3.0)
		var spot := Vector2(flare.x, flare.y - 12.0 * rise)
		draw_circle(spot, 15.0, Color(TROPHY, 0.22 * minf(1.0, fade * 2.0)))
		draw_texture_rect(icon, Rect2((spot - Vector2(13, 13)).round(), Vector2(26, 26)), false, Color(1, 1, 1, minf(1.0, fade * 2.5)))
		return
	if flare.kind == "peak":
		var swell := 1.0 - pow(1.0 - minf(1.0, flare.t * 4.0), 3.0)
		var spot := Vector2(flare.x, flare.y)
		for i in 8:
			var ray := Vector2.from_angle(flare.t * 1.6 + i * TAU / 8.0)
			draw_line(spot + ray * 15.0, spot + ray * (19.0 + 9.0 * swell), Color(PEAK, 0.8 * minf(1.0, fade * 2.0)), 2.0)
		draw_circle(spot, 18.0 * swell, Color(PEAK, 0.35 * minf(1.0, fade * 2.0)))
		draw_texture_rect(TrophyArt.icon(flare.id), Rect2((spot - Vector2(16, 16) * swell).round(), Vector2(32, 32) * swell), false, Color(1, 1, 1, minf(1.0, fade * 2.5)))
		return
	if flare.kind == "boar":
		# The phantom boar crosses the whole field; seed 1 is the same boar on its way back.
		var back: bool = flare.seed == 1
		var run: float = lerpf(Sim.WIDTH + 80.0 if back else flare.x, -80.0 if back else Sim.WIDTH + 80.0, flare.t / flare.life)
		var beasts := Sprites.frames("heo")
		var beast: Texture2D = beasts[int(flare.t * 16.0) % beasts.size()]
		var size: Vector2 = beast.get_size() * 4.0
		for i in 3:
			# Enemies face left, so it is mirrored to charge right.
			var rect := Rect2((Vector2(run - i * (-20.0 if back else 20.0), 4.0) - Vector2(size.x * 0.5, size.y)).round(), Vector2(size.x if back else -size.x, size.y))
			draw_texture_rect(beast, rect, false, Color(0.6, 0.85, 1.0, (0.75 - i * 0.25) * minf(1.0, fade * 4.0)))
		return
	if flare.kind == "arrow":
		var flown := minf(1.0, flare.t / flare.life * 2.0)
		var goal := Vector2(flare.x, flare.y)
		var tip: Vector2 = flare.from.lerp(goal, flown)
		var tail: Vector2 = flare.from.lerp(goal, maxf(0.0, flown - 0.35))
		draw_line(tail, tip, Color("4fd08a", fade * 0.7), 6.0)
		draw_line(tail, tip, Color("f4fff8", fade), 2.0)
		return
	if flare.kind == "toss":
		_draw_toss(flare)
		return
	if flare.kind == "claw":
		# Three claw marks torn from the top right to the bottom left.
		var torn := minf(1.0, flare.t / flare.life * 3.0)
		for i in 3:
			var top := Vector2(flare.x + 22.0 - i * 13.0, flare.y - 30.0 + i * 4.0)
			var end := top.lerp(top + Vector2(-24, 54), torn)
			draw_line(top, end, Color("5a96ff", fade * 0.7), 8.0 * fade)
			draw_line(top, end, Color("e8ffff", fade), 3.0 * fade)
		return
	if flare.kind == "bolt":
		var rng := RandomNumberGenerator.new()
		rng.seed = flare.seed
		var points := PackedVector2Array()
		for i in 7:
			points.append(Vector2(flare.x + (rng.randf_range(-13, 13) if i < 6 else 0.0), lerpf(-HEIGHT, flare.y, i / 6.0)))
		draw_polyline(points, Color("ffe27a", fade * 0.6), 8.0)
		draw_polyline(points, Color(1, 1, 1, fade), 3.0)
		return
	if flare.kind == "geyser":
		# A column of lava spurts up and falls; seed 1 is the great hammer blow, a low but wide column.
		var big: bool = flare.seed == 1
		var tall := (54.0 if big else 96.0) * sin(clampf(flare.t / flare.life, 0.0, 1.0) * PI * 0.75 + PI * 0.25)
		var thick := 26.0 if big else 17.0
		for layer: Array in [[1.0, Color("d8321a", 0.85)], [0.62, Color("ff8a2a", 0.95)], [0.28, Color("fff0a8")]]:
			var half: float = thick * layer[0]
			var plume := Color(layer[1], layer[1].a * minf(1.0, fade * 2.0))
			draw_colored_polygon([Vector2(flare.x - half * 1.3, 0), Vector2(flare.x - half * 0.7, -tall * 0.6), Vector2(flare.x + sin(_time * 30.0) * 3.0, -tall * (0.7 + 0.3 * layer[0])), Vector2(flare.x + half * 0.7, -tall * 0.6), Vector2(flare.x + half * 1.3, 0)], plume)
		for i in 8:
			var out := (float(i) - 3.5) * 11.0
			var k: float = flare.t / flare.life
			draw_circle(Vector2(flare.x + out * (0.3 + k * 1.3), -tall * (0.35 + float(i * 3 % 8) * 0.09) - sin(k * PI) * 18.0 + k * 30.0), 3.0, Color("ffb03a", fade))
		return
	if flare.kind == "gallop":
		# The qilin gallops left through the whole team, turns around and gallops back.
		var k: float = flare.t / flare.life
		var away := k < 0.5
		var run := k * 2.0 if away else (1.0 - k) * 2.0
		var home: float = flare.unit.x
		var x := lerpf(home, 30.0, run * run * (3.0 - 2.0 * run))
		var steeds := Sprites.frames("hoakylan")
		var steed: Texture2D = steeds[int(flare.t * 14.0) % steeds.size()]
		var size: Vector2 = steed.get_size() * flare.unit.size
		var back := 1.0 if away else -1.0
		for i in 7:
			var tail := Vector2(x + back * (24.0 + i * 13.0), -10.0 - float(i % 3) * 9.0 + sin(_time * 20.0 + i) * 3.0)
			draw_circle(tail, 12.0 - i * 1.3, Color("ff5a1a" if i % 2 else "ffb03a", 0.6 - i * 0.07))
		var rect := Rect2((Vector2(x, -absf(sin(flare.t * 16.0)) * 5.0) - Vector2(size.x * 0.5, size.y - flare.unit.size)).round(), size)
		if not away:
			rect.size.x = -size.x
		draw_texture_rect(steed, rect, false)
		return
	if flare.kind == "pillar":
		# A pillar of light from the sky shines on the one who just broke through, narrowing then going out.
		var width: float = 34.0 * smoothstep(0.0, 0.25, flare.t) * (0.35 + 0.65 * fade)
		for layer: Array in [[1.6, 0.16], [1.0, 0.28], [0.45, 0.6]]:
			var half: float = width * layer[0]
			draw_rect(Rect2(flare.x - half, -HEIGHT, half * 2.0, HEIGHT), Color("ffe9a0", layer[1] * minf(1.0, fade * 2.0)))
		for i in 10:
			var rise := fposmod(flare.t * 0.8 + i * 0.137, 1.0)
			draw_rect(Rect2(flare.x - width + fposmod(i * 23.0, width * 2.0 + 1.0), -rise * HEIGHT, 3, 3), Color(1, 1, 1, fade))
		return
	if flare.kind == "nova":
		var reach: float = 420.0 * (1.0 - fade * fade)
		draw_set_transform(Vector2(flare.x, -2), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, reach, Color("ffd75e", 0.22 * fade))
		draw_arc(Vector2.ZERO, reach, PI, TAU, 48, Color("fff3c0", fade), 9.0 * fade + 1.0)
		draw_arc(Vector2.ZERO, reach * 0.8, PI, TAU, 48, Color("e8b84a", fade * 0.7), 5.0 * fade + 1.0)
		draw_set_transform(Vector2.ZERO)
		return
	if flare.kind == "cleave":
		# A crescent blade crosses the field in the first 0.4 seconds; the horizontal slash mark lingers, splits in two, then fades.
		var way := float(flare.seed)
		var run := clampf(flare.t / 0.4, 0.0, 1.0)
		var tip: float = flare.x + way * (20.0 + run * 760.0)
		var linger := 1.0 - smoothstep(0.55, CLEAVE_TIME, flare.t)
		var split := 7.0 * smoothstep(0.4, 0.75, flare.t)
		if flare.t < 0.18:
			draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("fff0d0", 0.5 * (1.0 - flare.t / 0.18)))
		draw_rect(Rect2(minf(flare.x, tip), -34.0 - split, absf(tip - flare.x), 8.0 + split * 2.0), Color("5a0f0a", 0.75 * linger))
		for edge: float in [-1.0, 1.0]:
			var y := -30.0 + edge * (2.0 + split)
			draw_line(Vector2(flare.x, y), Vector2(tip, y), Color("ff7a3a", 0.8 * linger), 6.0)
			draw_line(Vector2(flare.x, y), Vector2(tip, y), Color("fff3d8", linger), 2.5)
		for i in 26:
			var at: float = flare.x + way * (30.0 + i * 27.0)
			if (tip - at) * way > 0.0:
				var fall := clampf(flare.t - 0.05 * i / 3.0, 0.0, 1.0)
				draw_rect(Rect2(at, -30.0 - 26.0 * sin(fall * PI) * (1.0 if i % 2 == 0 else -0.7), 4, 4), Color("ffb04a", linger))
		if run < 1.0:
			for ghost in 4:
				var x := tip - way * ghost * 26.0
				var moon := PackedVector2Array()
				for i in 13:
					var angle := lerpf(-1.35, 1.35, i / 12.0)
					moon.append(Vector2(x + cos(angle) * 44.0 * way, -40.0 + sin(angle) * 72.0))
				for i in range(12, -1, -1):
					var angle := lerpf(-1.35, 1.35, i / 12.0)
					moon.append(Vector2(x + (cos(angle) * 30.0 - 16.0) * way, -40.0 + sin(angle) * 72.0))
				draw_colored_polygon(moon, Color("fff6e0", 1.0) if ghost == 0 else Color("ff9a4a", 0.5 - ghost * 0.13))
		return
	if flare.kind == "shade":
		# A shadow darts across the prey, leaving a slash mark.
		var turn := -1.0 if int(flare.seed) % 2 == 0 else 1.0
		var shape := Sprites.frames("anh")[0]
		var area := shape.get_size() * 2.8
		var at := Vector2(flare.x - turn * 46.0 * (fade - 0.4), flare.y - 10.0 - float(int(flare.seed) % 4) * 7.0)
		draw_texture_rect(shape, Rect2((at - area * 0.5).round(), Vector2(area.x * turn, area.y)), false, Color(0.35, 0.12, 0.3, 0.8 * fade))
		var tilt := Vector2.from_angle(float(int(flare.seed) % 7) * 0.45) * 30.0
		draw_line(Vector2(flare.x, flare.y) - tilt, Vector2(flare.x, flare.y) + tilt, Color("ff5a6e", fade * 0.7), 8.0 * fade)
		draw_line(Vector2(flare.x, flare.y) - tilt, Vector2(flare.x, flare.y) + tilt, Color(1, 1, 1, fade), 2.5)
		return
	if flare.kind == "reap":
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("2a0a18", 0.5 * fade))
		for turn: float in [-1.0, 1.0]:
			var arm := Vector2(130.0, 62.0 * turn) * (1.0 - fade * 0.5)
			draw_line(Vector2(flare.x, flare.y) - arm, Vector2(flare.x, flare.y) + arm, Color("ff3c5a", fade * 0.7), 14.0 * fade)
			draw_line(Vector2(flare.x, flare.y) - arm, Vector2(flare.x, flare.y) + arm, Color(1, 1, 1, fade), 4.0 * fade + 0.5)
		return
	if flare.kind == "crack":
		# Space cracks outward from the point of the punch.
		var origin := Vector2(flare.x, flare.y)
		if flare.t < 0.12:
			draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("fff3e0", 0.45 * (1.0 - flare.t / 0.12)))
		for i in 9:
			var way: float = i * 0.7 + float(flare.seed)
			var at := origin
			for j in range(1, 5):
				var turn := way + sin(i * 7.0 + j * 3.0 + float(flare.seed)) * 0.6
				var next := at + Vector2(cos(turn) * 26.0, sin(turn) * 16.0)
				next.y = clampf(next.y, -HEIGHT, 0.0)
				draw_line(at, next, Color("ff5a6e", fade * 0.6), 6.0 - j)
				draw_line(at, next, Color(1, 1, 1, fade), 2.5)
				at = next
		return
	if flare.kind == "shatter":
		# The dream shatters into butterfly-wing shards.
		var out_by: float = 1.0 - fade
		for i in int(flare.seed):
			var way := Vector2.from_angle(i * TAU / float(flare.seed) + 0.4)
			_draw_butterfly(Vector2(flare.x, flare.y) + way * Vector2(90.0, 50.0) * out_by, 1.0 + 0.4 * float(i % 3), Color("e0b0ff") if i % 2 == 0 else Color("ffd0f0"), fade, i)
		draw_circle(Vector2(flare.x, flare.y), 40.0 * out_by, Color(1, 1, 1, 0.5 * fade))
		return
	if flare.kind == "sever":
		# Slash: a white streak across the whole screen, narrowing, leaving a glowing crack on the ground.
		var slash := fade * fade
		draw_rect(Rect2(0, -HEIGHT, Sim.WIDTH, HEIGHT), Color("fffbe0", 0.35 * slash))
		for layer: Array in [[26.0, Color("ffd75e", 0.35)], [12.0, Color("fff3c0", 0.7)], [4.0, Color.WHITE]]:
			var half: float = layer[0] * slash
			if half > 0.5:
				draw_colored_polygon([Vector2(flare.x - half * 0.2, -HEIGHT), Vector2(flare.x + half * 0.2, -HEIGHT), Vector2(flare.x + half, 0), Vector2(flare.x - half, 0)], Color(layer[1], layer[1].a * fade))
		draw_line(Vector2(flare.x - 90.0 * (1.0 - slash), -2), Vector2(flare.x + 90.0 * (1.0 - slash), -2), Color("ffe9a0", fade), 3.0)
		return
	if flare.kind == "spikes":
		# Pufferfish spines bursting in all directions; seed is the number of spines.
		var grown: float = flare.t / flare.life
		for i in int(flare.seed):
			var out := Vector2.from_angle(i * TAU / float(flare.seed) + 0.2) * Vector2(1.0, 0.7)
			var tip: Vector2 = Vector2(flare.x, flare.y) + out * float(flare.reach) * grown
			draw_line(tip - out * 13.0, tip, Color(INK, fade), 4.0)
			draw_line(tip - out * 12.0, tip, Color("fff0b0", fade), 2.0)
		return
	if flare.kind == "invoke":
		# The treasure's icon appears above its bearer's head, then fades away.
		var size := 32.0 * (1.0 + 0.5 * (1.0 - fade))
		draw_circle(Vector2(flare.x, maxf(flare.y, -HEIGHT + 30.0)), size * 0.8, Color(GOLD, 0.3 * fade))
		draw_texture_rect(RelicArt.picture(flare.index, Relics.Level.FOUND), Rect2(Vector2(flare.x, maxf(flare.y, -HEIGHT + 30.0)) - Vector2(size, size) * 0.5, Vector2(size, size)), false, Color(1, 1, 1, fade))
		return
	if flare.kind == "hook":
		# A glowing line yanks the last one in the team toward the soul-hooking angler.
		var from := Vector2(flare.x, -22.0)
		var to := Vector2(flare.to, -22.0)
		draw_line(from, to, Color("ffe27a", fade * 0.5), 7.0 * fade)
		draw_line(from, to, Color(1, 1, 1, fade), 2.0 * fade)
		draw_circle(to, 5.0 * fade, Color("fff3a8", fade))
		return
	# A flock of swords sweeps across like a stream of water.
	var k: float = flare.t / flare.life
	for i in 14:
		var along := clampf(k * 1.5 - i * 0.035, 0.0, 1.0)
		if along <= 0.0 or along >= 1.0:
			continue
		var at := Vector2(lerpf(flare.x, flare.to, along), -26.0 + sin(along * 9.0 + i) * 16.0)
		draw_line(at - Vector2(34, 0), at, Color("8fe0ff", 0.4), 4.0)
		_draw_sword(at, 0.0, 1.9)


func _draw_sword(at: Vector2, angle: float, size: float, alpha := 1.0) -> void:
	var texture := Sprites.frames("phikiem")[0]
	draw_set_transform(at, angle, Vector2(size, size))
	draw_texture(texture, -texture.get_size() * 0.5, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


## Two flying swords hovering behind Ling Wei; just after being launched they fade, then reappear.
func _draw_idle_swords(unit: Sim.Unit, foot: Vector2) -> void:
	for i in 2:
		var bob := sin(_time * 2.4 + i * 1.6) * 2.0
		var alpha := 1.0 - unit.lunge if i == 1 else 1.0
		_draw_sword(foot + Vector2(-19.0 + i * 3.0, -20.0 - i * 13.0 + bob), -0.6 + i * 0.12, 1.4, alpha)


func _draw_slash(unit: Sim.Unit, foot: Vector2) -> void:
	if unit.lunge <= 0.0:
		return
	var sweep := 1.0 - unit.lunge
	var assassin := unit.kind in ["anh", "anhto"]
	var center := foot + Vector2(16 * unit.facing, -24)
	var radius := 22.0 if assassin else 33.0
	var glow := Color("ff5a6e" if assassin else "8fe0ff", unit.lunge * 0.5)
	# The dagger makes two crossing slashes; Pan Shi's sword makes one circular slash.
	for turn: float in ([1.0, -1.0] if assassin else [1.0]):
		var from := -1.5 * turn
		var to := from + 2.5 * turn * minf(1.0, sweep * 1.8)
		if unit.facing < 0.0:
			from = PI - from
			to = PI - to
		draw_arc(center, radius, from, to, 14, glow, 9.0)
		draw_arc(center, radius, from, to, 14, Color(1, 1, 1, unit.lunge), 4.0)


## The sprite a unit is currently using: while curled up it switches to the armored ball sprite.
func _look(unit: Sim.Unit) -> String:
	if unit.kind in ["quyen", "quyento"]:
		return _fist_look(unit)
	var changed: bool = unit.staged and NEW_FORMS.any(func(id: String) -> bool: return id in unit.begun)
	if (unit.rolling or unit.buff("guard") > 0.0) and not changed and Sprites.has(unit.kind + "_cuon"):
		return unit.kind + "_cuon"
	if unit.stance == "cocoon":
		return unit.kind + "_ken"
	if unit.kind == "kienmoc" and (unit.stance == "kneel" or unit.turn == "khomoc" and unit.turning > 0.0 and fposmod(_time * 9.0, 1.0) > unit.turning / Data.TURN_TIME):
		return "kienmoc_kho"
	if unit.kind == "viemho" and "doanvi" in unit.begun:
		return "viemho_%d" % (unit.begun.count("doanvi") + 1) + ("_danh" if unit.lunge > 0.05 or _poses.has(unit) else "")
	if unit.season == "wither":
		return "hoahau_2" + ("_danh" if unit.lunge > 0.05 or _poses.has(unit) else "")
	# A new body; while changing it flickers between the two.
	var kind := unit.kind
	if changed or (unit.turning > 0.0 and unit.turn in NEW_FORMS and unit.kind != "kienmoc" and fposmod(_time * 9.0, 1.0) > unit.turning / Data.TURN_TIME):
		kind += "_2"
	# Bosses have their own attack pose, and the dragon keeps its mouth open throughout inhaling and breathing fire.
	if (unit.lunge > 0.05 or unit.breath > 0.0 or _poses.has(unit) or unit.stance in ["rush", "flight"] or _soul_gapes(unit)) and Sprites.has(kind + "_danh"):
		return kind + "_danh"
	return kind


func _draw_unit(unit: Sim.Unit) -> void:
	if unit.stance == "dive":
		# The dragon runs under the sand.
		var hump := Sprites.frames("satrung_lan")[0]
		var spread := hump.get_size() * unit.size * 1.9
		draw_texture_rect(hump, Rect2((Vector2(unit.x, unit.size) - Vector2(spread.x * 0.5, spread.y)).round(), spread), false, unit.tint)
		return
	if unit.stance in ["gone", "eaten", "ink"] or (unit.stance == "kneel" and unit.pledge == "namcon"):
		return
	if Sim.soul_dive(unit) >= 0.0:
		_draw_soul_dive(unit)
		return
	if unit.stance == "soar":
		draw_set_transform(Vector2(unit.x, -2.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 34.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	if unit.kind == "hoakylan" and _flares.any(func(f: Dictionary) -> bool: return f.kind == "gallop" and f.unit == unit):
		# While galloping across the field, its image is drawn by the fire trail.
		return
	if unit.info.has("hatch"):
		# The ash pile turns redder the closer it is to reigniting.
		var heat := 1.0 - clampf(unit.aid / float(unit.info.hatch), 0.0, 1.0)
		draw_circle(Vector2(unit.x, -10), 12.0 + heat * 12.0 + sin(_time * 10.0) * heat * 2.0, Color("ff7a2a", 0.15 + 0.35 * heat))
	if unit.buried:
		# A burrowing sandworm only shows a mound of sand running along the ground.
		var mound := Sprites.frames("satrung_lan")[0]
		var area := mound.get_size() * unit.size
		draw_texture_rect(mound, Rect2((Vector2(unit.x, unit.size) - Vector2(area.x * 0.5, area.y)).round(), area), false, unit.tint)
		return
	if unit.info.has("ripen"):
		# The spirit fruit hangs from a vine, glowing brighter as it ripens.
		var ripe := 1.0 - clampf(unit.aid / float(unit.info.ripen), 0.0, 1.0)
		var stem := Vector2(unit.x, -unit.fly - unit.size * 10.0)
		draw_line(Vector2(unit.x, -HEIGHT), stem, INK, 3.0)
		draw_line(Vector2(unit.x, -HEIGHT), stem, Color("3f8a44"), 1.0)
		draw_circle(Vector2(unit.x, -unit.fly - unit.size * 5.0), unit.size * (5.0 + ripe * 4.0) + sin(_time * 8.0) * ripe * 2.0, Color("ffd75e", 0.15 + 0.3 * ripe))
	# Very large bosses would be glaring if flashed fully white, so they only brighten slightly.
	var huge := unit.is_giant() or (unit.is_boss() and Sprites.has(unit.kind + "_danh"))
	var white := unit.flash > 0.55 and not huge
	var look := _look(unit)
	# The armored ball does not change frames: the whole sprite spins while rolling and stays still while curled.
	var ball := look.ends_with("_cuon")
	var frames := Sprites.frames(look, white)
	var on_cloud := unit.kind in ["phap", "duocto"]
	# Sea creatures swim slowly: each kind has its own stroke rate (beat) instead of the flyers' wingbeat rate.
	var rate := float(unit.info.get("beat", 9.0 if unit.fly > 0.0 else (2.5 if on_cloud else 6.0)))
	var animated := (unit.moving or unit.fly > 0.0 or on_cloud) and not ball
	if unit.info.has("idle"):
		animated = true
	if unit.charging:
		rate = 14.0
	if unit.info.has("burrow"):
		# The sandworm wriggles even when standing still.
		animated = true
		rate = 3.0
	var texture := frames[int(unit.age * rate) % frames.size() if animated and unit.stun <= 0.0 else 0]
	var lift := unit.fly
	if on_cloud:
		lift += 5.0 + sin(unit.age * 3.0) * 3.0
	elif unit.fly > 0.0:
		lift += sin(unit.age * 5.0) * 4.0
	elif unit.moving:
		lift += absf(sin(unit.age * 9.0)) * 2.0
	var breathe := sin(unit.age * (7.0 if unit.kind == "slime" else 3.0)) * (0.09 if unit.kind == "slime" else 0.02)
	var stretch := Vector2(1.0 - breathe, 1.0 + breathe)
	# The pufferfish boss is swelling: growing and shaking faster and faster.
	var swell := 1.0 - unit.fuse / Data.SWELL_TIME if unit.fuse > 0.0 else 0.0
	if unit.fuse > 0.0:
		stretch *= 1.0 + 0.3 * swell + 0.03 * sin(_time * (12.0 + swell * 30.0))
	if unit.turning > 0.0:
		# Changing stage: it swells and trembles; the snake rises again out of its old skin.
		var k := 1.0 - unit.turning / Data.TURN_TIME
		stretch *= Vector2(1.3 - 0.3 * k, 0.35 + 0.65 * k) if unit.turn == "lotxac" else Vector2.ONE * (1.0 + 0.1 * sin(k * PI))
	elif unit.stance == "root":
		stretch *= Vector2(1.0 + 0.02 * sin(_time * 5.0), 1.0 + 0.03 * sin(_time * 5.0))
	elif unit.stance == "kneel" and unit.pledge == "chienky":
		stretch *= Vector2(1.05, 0.8)
	elif unit.victim != null and unit.victim.stance == "eaten":
		# Someone is struggling inside.
		stretch *= Vector2(1.1 + 0.04 * sin(_time * 15.0), 1.0 + 0.03 * sin(_time * 19.0))
	elif unit.stance == "pant":
		stretch *= Vector2(1.0, 0.95 + 0.05 * sin(_time * 11.0))
	elif unit.stance == "paw":
		stretch *= Vector2(1.04, 0.94 + 0.03 * sin(_time * 24.0))
	# The two ranged heroes cast from where they stand; only melee fighters lunge.
	var thrust := 3.0 if unit.kind in ["kiem", "phap"] else 10.0
	if unit.kind == "trieu":
		thrust = 3.0
	elif unit.kind in ["quyen", "quyento"]:
		# Step in so the fist touches the prey.
		thrust = clampf(unit.strike - 62.0, 6.0, 60.0)
	elif unit.kind in ["anh", "anhto"] or unit.owner != null:
		# Lunge right up to the prey, then fall back.
		thrust = clampf(unit.strike - 34.0, 10.0, 90.0)
	var foot := Vector2(unit.x + _shift(unit) + unit.facing * sin(unit.lunge * PI) * thrust, -lift)
	if "longhon" in unit.begun:
		foot += _soul_sway(unit)
	var big := _body_scale(unit)
	var size := texture.get_size() * unit.size * stretch * big
	if unit.turning > 0.0:
		foot.x += sin(_time * 60.0) * 2.0
	if "cuongno" in unit.begun:
		_draw_fury(unit, foot, size, [Color("ff3a2a"), Color("ff7a2a"), Color("a81420")])
	elif "hienhinh" in unit.begun:
		_draw_fury(unit, foot, size, [Color("8fd8ff"), Color("ffd75e"), Color("f4fbff")])
	if "quyanh" in unit.begun:
		_draw_fury(unit, foot, size, [Color("50347a"), Color("2fd0a0"), Color("1c1430")])
	elif "longhon" in unit.begun:
		_draw_fury(unit, foot, size, [Color("4a9af0"), Color("d8f8ff"), Color("8a6af0")])
	elif "phanno" in unit.begun and unit.heat > 0:
		_draw_fury(unit, foot, size * Vector2(1.0, 0.5 + 0.14 * unit.heat), [Color("ff5a2a"), FIRE, Color("ffe27a")])
	elif "longcot" in unit.begun:
		_draw_fury(unit, foot, size, [Color("35c8b8"), Color("a8fff0"), Color("f0e8d4")])
	if unit.kind in ["quyen", "quyento"]:
		# The straight-punch sprite is wider toward the front; shift it so the body stays in place.
		foot.x += (texture.get_width() - Sprites.frames(unit.kind)[0].get_width()) * 0.5 * unit.size * big * unit.facing
		_draw_blood_aura(unit, Vector2(unit.x + _shift(unit), foot.y), big)
	if on_cloud:
		_draw_circle_of_power(unit)
	elif unit.kind in ["kiem", "kiemto"]:
		_draw_idle_swords(unit, foot)
	var rect := Rect2((foot - Vector2(size.x * 0.5, size.y - unit.size)).round(), size)
	if _flipped(unit):
		rect.size.x = -size.x
	var split: bool = not sim.shades.is_empty() and sim.shades.source == unit
	var tone := Color(Color.WHITE if white else unit.tint, 0.12 if split else 0.4 if unit.hidden > 0.0 else 1.0)
	if unit.last > 0.0:
		tone = Color(1.0, 0.32, 0.28)
	if unit.dead:
		tone = Color(0.55, 0.5, 1.0, 0.5 + 0.12 * sin(_time * 7.0))
	if unit.fuse > 0.0:
		tone = tone.lerp(Color("ff7a5a"), swell * (0.35 + 0.35 * sin(_time * (12.0 + swell * 30.0))))
	if unit.rolling:
		# Rotate by the distance rolled, like a wheel rolling without slipping.
		draw_set_transform(rect.get_center(), unit.x / (size.y * 0.5))
		draw_texture_rect(texture, Rect2(-size * 0.5, size), false, tone)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(texture, rect, false, tone)
	if huge and unit.flash > 0.0:
		draw_texture_rect(Sprites.frames(look, true)[frames.find(texture)], rect, false, Color(1, 1, 1, unit.flash * 0.28))
	if unit.turning > 0.0:
		draw_texture_rect(Sprites.frames(look, true)[frames.find(texture)], rect, false, Color(1, 1, 1, 0.35 + 0.35 * sin(_time * 26.0)))
	if unit.charge > 0 or unit.buff("drained") > 0.0:
		_draw_thunder(unit, foot, size)
	if "toibinh" in unit.begun:
		_draw_forge_work(unit, foot, size)
	if unit.stance == "root":
		for i in 7:
			var out := (i - 3) * 13.0
			draw_polyline([foot + Vector2(out * 0.5, -8), foot + Vector2(out, -3 - i % 2 * 3), foot + Vector2(out * 1.7, 0)], INK, 6.0)
			draw_polyline([foot + Vector2(out * 0.5, -8), foot + Vector2(out, -3 - i % 2 * 3), foot + Vector2(out * 1.7, 0)], Color("94603a"), 3.5)
	if unit.blooms > 0:
		_draw_blooms(unit, foot, size)
	if unit.wards > 0:
		_draw_wards(unit.wards, foot, size)
	if unit.buff("spikes") > 0.0:
		# Spiked armor: spikes circling the body.
		var middle := foot + Vector2(0, -size.y * 0.5)
		for i in 10:
			var out := Vector2.from_angle(_time * 1.5 + i * TAU / 10.0)
			draw_line(middle + out * size.y * 0.46, middle + out * (size.y * 0.46 + 9.0), INK, 4.0)
			draw_line(middle + out * size.y * 0.46, middle + out * (size.y * 0.46 + 8.0), Color("d8f5a0"), 2.0)
	if unit.kind in ["thuan", "anh", "thachto", "anhto"]:
		_draw_slash(unit, foot)
	elif unit.kind in ["quyen", "quyento"]:
		foot.x = unit.x + _shift(unit)
		_draw_blood_front(unit, foot, size.y)
	if unit.buff("immortal") > 0.0:
		# Invulnerable: a jade glow surrounds the body.
		var core := foot + Vector2(0, -size.y * 0.5)
		draw_circle(core, size.y * 0.62, Color("b6ffe8", 0.22 + 0.08 * sin(_time * 9.0)))
		draw_arc(core, size.y * 0.62, 0, TAU, 32, Color("f0fffa", 0.9), 2.5)
	if unit.shield > 0.0 and unit.stance != "cocoon":
		var middle := foot + Vector2(0, -size.y * 0.5)
		var strength := 0.35 + 0.15 * sin(_time * 6.0)
		draw_set_transform(middle, 0.0, Vector2(1.0, 1.25))
		draw_circle(Vector2.ZERO, size.y * 0.52, Color("8fe0ff", strength * 0.35))
		draw_arc(Vector2.ZERO, size.y * 0.52, 0, TAU, 32, Color("d8f6ff", strength + 0.2), 2.0)
		draw_set_transform(Vector2.ZERO)
	if unit.seed > 0.0:
		# Rebirth seed: a young shoot sprouting on the head.
		var bud := foot + Vector2(0, -size.y - 2.0 + sin(_time * 4.0))
		draw_line(bud, bud + Vector2(0, -5), INK, 3.0)
		draw_line(bud, bud + Vector2(0, -5), Color("3f8a3a"), 1.0)
		for way: float in [-1.0, 1.0]:
			draw_colored_polygon([bud + Vector2(0, -4), bud + Vector2(way * 8.0, -10), bud + Vector2(way * 1.0, -11)], INK)
			draw_colored_polygon([bud + Vector2(0, -5), bud + Vector2(way * 6.0, -9), bud + Vector2(way * 1.0, -10)], LEAF)
	if unit.charm > 0.0:
		# Charmed: a few pink hearts circling the head.
		for i in 3:
			var angle := _time * 4.0 + i * TAU / 3.0
			var at := foot + Vector2(cos(angle) * 13.0, -size.y - 3.0 + sin(angle) * 4.0)
			draw_colored_polygon([at + Vector2(0, 3), at + Vector2(-3, -1), at + Vector2(-1.5, -3), at + Vector2(0, -1.5), at + Vector2(1.5, -3), at + Vector2(3, -1)], Color("ff7ab0"))
	if unit.stun > 0.0 and unit.asleep:
		# Asleep: z letters float up instead of stun stars.
		for i in 3:
			var rise := fposmod(_time * 0.8 + i * 0.33, 1.0)
			_text(foot + Vector2(8.0 + i * 5.0 + rise * 4.0, -size.y - rise * 14.0), "z", 9 + i, Color("d8c8ff", 1.0 - rise))
	elif unit.dream > 0.0:
		for i in 2:
			_draw_butterfly(foot + Vector2(cos(_time * 2.2 + i * PI) * 17.0, -size.y - 4.0 + sin(_time * 4.0 + i) * 5.0), 1.1, Color("e0b0ff"), 1.0, i)
	elif unit.stun > 0.0:
		for i in 3:
			var angle := _time * 6.0 + i * TAU / 3.0
			draw_rect(Rect2(foot + Vector2(cos(angle) * 14.0, -size.y - 4.0 + sin(angle) * 4.0), Vector2(4, 4)), Color("ffe27a"))
	if not unit.kit.is_empty():
		_draw_kit(unit, foot, size)
	if not unit.dead:
		_draw_bar(unit, foot.y - size.y - 1.0)


func _draw_bar(unit: Sim.Unit, y: float) -> void:
	var width := 34.0 + unit.rank * 18.0 if unit.owner == null else 24.0
	if unit.staged:
		width += 26.0
	var ratio := clampf(unit.hp / unit.max_hp, 0.0, 1.0)
	if not unit.is_ally() and unit.rank == 0 and ratio >= 1.0:
		return
	if unit.kind == "quyen":
		# Leave room for the Blood Fury bar.
		y -= 4.0
	var at := Vector2(unit.x + _shift(unit) - width * 0.5, maxf(y, 3.0 - HEIGHT)).round()
	draw_rect(Rect2(at - Vector2(1, 1), Vector2(width + 2, 6)), Color("1a1f2b"))
	var color := Color("7fd35f") if unit.is_hero() else Color("5fd0c0") if unit.is_ally() else Color("e2574c")
	if unit.is_ally() and ratio < 0.35:
		color = Color("f0a63c")
	draw_rect(Rect2(at, Vector2(width * ratio, 4)), color)
	if unit.shield > 0.0:
		draw_rect(Rect2(at, Vector2(width * minf(1.0, unit.shield / unit.max_hp), 2)), Color("d8f6ff"))
	if unit.stance in ["split", "cocoon", "paw", "pant", "kneel", "soar", "root", "forge"] and unit.clock > 0.0:
		# How long what the boss is doing still lasts.
		draw_rect(Rect2(at + Vector2(-1, 6), Vector2(width + 2, 5)), Color("1a1f2b"))
		draw_rect(Rect2(at + Vector2(0, 7), Vector2(width * clampf(unit.clock / unit.clock_full, 0.0, 1.0), 3)), Color("8ff0ff") if unit.stance == "pant" else Color("ffb04a"))
	if not unit.is_hero():
		return
	if unit.ult != "":
		# The True Essence bar is at the bottom and blinks when full.
		var full := unit.chi >= Sim.CHI_MAX
		draw_rect(Rect2(at + Vector2(-1, 8), Vector2(width + 2, 4)), Color("1a1f2b"))
		draw_rect(Rect2(at + Vector2(0, 8), Vector2(width * unit.chi / Sim.CHI_MAX, 3)), Color("e0a8ff").lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 10.0) if full else 0.0))
	if unit.kind == "quyen":
		# Blood Fury bar: red, gold when full.
		var row := 12.0 if unit.ult != "" else 8.0
		draw_rect(Rect2(at + Vector2(-1, row), Vector2(width + 2, 4)), Color("1a1f2b"))
		draw_rect(Rect2(at + Vector2(0, row), Vector2(width * unit.blood / 100.0, 3)), GOLD if _blood_level(unit) == 3 else BLOOD)
	# One cooldown bar for each equipped skill.
	var used: Array = range(unit.loadout.size()).filter(func(slot: int) -> bool: return unit.loadout[slot] != "")
	if used.is_empty():
		return
	draw_rect(Rect2(at + Vector2(-1, 5), Vector2(width + 2, 3)), Color("1a1f2b"))
	var part := (width - (used.size() - 1) * 2.0) / used.size()
	for i in used.size():
		var charge := 1.0 - clampf(unit.waits[used[i]] / sim.skill_cd(unit, used[i]), 0.0, 1.0)
		draw_rect(Rect2(at + Vector2(i * (part + 2.0), 5), Vector2(part * charge, 2)), Color("9be7ff") if used[i] == 0 else Color("ffc46a"))


## The smith at his anvil, and the hammer hotter with every heat.
func _draw_forge_work(unit: Sim.Unit, foot: Vector2, size: Vector2) -> void:
	var hammer := foot + Vector2(-size.x * 0.4, -size.y * 0.86)
	if unit.heat > 0:
		var hot := minf(1.0, unit.heat / 4.0)
		draw_circle(hammer, 18.0 + 5.0 * hot + sin(_time * 8.0) * 2.0, Color("ff7a2a", 0.2 + 0.25 * hot))
		draw_circle(hammer, 9.0 + 3.0 * hot, Color("ffe27a", 0.25 + 0.35 * hot))
	if unit.stance != "forge":
		return
	var at := foot + Vector2(-size.x * 0.62, 0)
	draw_colored_polygon([at + Vector2(-17, -21), at + Vector2(16, -21), at + Vector2(12, -13), at + Vector2(6, -11), at + Vector2(10, 1), at + Vector2(-10, 1), at + Vector2(-6, -11), at + Vector2(-10, -13)], INK)
	draw_colored_polygon([at + Vector2(-14, -19), at + Vector2(13, -19), at + Vector2(10, -15), at + Vector2(4, -12), at + Vector2(7, -1), at + Vector2(-7, -1), at + Vector2(-4, -12), at + Vector2(-8, -15)], Color("5a5668"))
	draw_rect(Rect2(at + Vector2(-9, -23), Vector2(18, 4)), Color("ffb03a").lerp(Color("fff3a0"), 0.5 + 0.5 * sin(_time * 12.0)))


# --- Boss items ---------------------------------------------------------------

## What a hero's items look like while they work: talismans, scales, a totem, a hot hammer, tails, the hungry worm.
func _draw_kit(unit: Sim.Unit, foot: Vector2, size: Vector2) -> void:
	var middle := foot + Vector2(0, -size.y * 0.5)
	if unit.charms > 0:
		for i in unit.charms:
			var angle := _time * 1.8 + i * TAU / 3.0
			var at := middle + Vector2(cos(angle) * size.x * 0.6, sin(angle) * 7.0)
			draw_rect(Rect2(at - Vector2(4, 7), Vector2(8, 14)), INK)
			draw_rect(Rect2(at - Vector2(3, 6), Vector2(6, 12)), Color("f0e6c0").darkened(0.25 - 0.25 * sin(angle)))
			draw_rect(Rect2(at - Vector2(1, 4), Vector2(2, 8)), Color("18a880"))
	if unit.plate > 0.0:
		var whole := unit.plate / maxf(1.0, sim.full_plate(unit))
		for i in int(ceilf(whole * 6.0)):
			var at := middle + Vector2((i % 3 - 1) * size.x * 0.26, (floorf(i / 3.0) - 0.4) * size.y * 0.3)
			draw_arc(at, 5.0, 0.0, PI, 8, INK, 4.0)
			draw_arc(at, 5.0, 0.0, PI, 8, Color("f0b840"), 2.0)
	if not unit.heats.is_empty():
		var hot := minf(1.6, unit.heats.size() / 4.0)
		var hand := middle + Vector2(unit.facing * size.x * 0.38, 0)
		draw_circle(hand, 6.0 + 6.0 * hot + sin(_time * 9.0), Color("ff7a2a", 0.25 + 0.3 * hot))
		draw_circle(hand, 3.0 + 3.0 * hot, Color("ffe27a", 0.4 + 0.4 * hot))
	if unit.totem > 0.0:
		var at := Vector2(unit.x - 22.0, 0)
		draw_rect(Rect2(at + Vector2(-5, -30), Vector2(10, 30)), INK)
		draw_rect(Rect2(at + Vector2(-4, -29), Vector2(8, 28)), Color("a87444"))
		for row in 2:
			draw_rect(Rect2(at + Vector2(-3, -25 + row * 12), Vector2(2, 3)), Color("ff6a5a"))
			draw_rect(Rect2(at + Vector2(1, -25 + row * 12), Vector2(2, 3)), Color("ff6a5a"))
	if unit.item("viemho") > 0.0:
		for i in sim.tails:
			var at := foot + Vector2(-unit.facing * (size.x * 0.42 + i * 9.0), -13.0 + sin(_time * 3.0 + i) * 1.5)
			draw_texture_rect(TrophyArt.icon("viemho"), Rect2((at - Vector2(9, 9)).round(), Vector2(18, 18)), false)
	if unit.item("thulao") > 0.0:
		for i in sim.flowers:
			var at := foot + Vector2((i - 1) * 9.0, -size.y - 14.0 + sin(_time * 3.0 + i) * 1.5)
			draw_circle(at, 4.5, Color("ff8a3c"))
			draw_circle(at, 2.0, Color("ffe27a"))
	if sim.is_bare(unit):
		_draw_fury(unit, foot, size, [Color("e0503a"), Color("ffd75e"), Color("fff8e4")])


## Ghosts of slain enemies floating behind the one who wears the tiger pendant.
func _draw_ghosts() -> void:
	for i in sim.ghosts.size():
		var ghost: Dictionary = sim.ghosts[i]
		var texture := Sprites.frames("matranh")[0]
		var size := texture.get_size() * 1.2
		var at := Vector2(ghost.source.x - 24.0 - i * 20.0, -30.0 - (i % 2) * 12.0 + sin(_time * 3.0 + i * 2.0) * 4.0)
		draw_texture_rect(texture, Rect2((at - size * 0.5).round(), Vector2(-size.x, size.y)), false, Color(0.8, 1.0, 1.0, 0.7 * minf(1.0, ghost.left)))


## The weeping mark over whoever the red silk has chosen, closing until it bursts.
func _draw_curses() -> void:
	for unit in sim.heroes:
		if unit.cursed == null or unit.cursed.dead:
			continue
		var at := Vector2(unit.cursed.x, -unit.cursed.fly - 62.0 + sin(_time * 4.0) * 1.5)
		var left := clampf(unit.cursed_left / Trophies.RULES.curse_time, 0.0, 1.0)
		draw_circle(at, 9.0, Color("3a0814", 0.8))
		draw_arc(at, 9.0, -PI * 0.5, -PI * 0.5 + TAU * left, 24, Color("f0505a"), 2.5)
		draw_circle(at + Vector2(0, 1), 3.0, Color("ffb0b8"))
		draw_colored_polygon([at + Vector2(-3, 0), at + Vector2(0, -6), at + Vector2(3, 0)], Color("ffb0b8"))


## The heavenly fire gathering, or the heat of a bare core: the sky glows red and embers fall.
func _draw_omen() -> void:
	if _omen <= 0.0:
		return
	_shroud(Color("d8301a"), 0.42 * _omen)
	for i in int(34 * _omen):
		var fall := fposmod(_time * (0.35 + i % 4 * 0.1) + i * 0.173, 1.0)
		var at := Vector2(fposmod(i * 67.0 - fall * 60.0, Sim.WIDTH), -HEIGHT + fall * HEIGHT)
		draw_line(at, at + Vector2(5, -10), Color("ffb04a", 0.7 * _omen), 2.0)
		draw_rect(Rect2(at.round(), Vector2(3, 3)), Color("ffe27a", 0.9 * _omen))


## The end of the last battle: the soul lets go of the world and rises into the first light.
func _draw_ascend() -> void:
	if _ascend.is_empty():
		return
	var k: float = _ascend.t / ASCEND_TIME
	var show := clampf(minf(k * 5.0, (1.0 - k) * 2.5), 0.0, 1.0)
	_shroud(Color("ffd98a"), 0.5 * show)
	var heart := Vector2(_ascend.x, -HEIGHT * 0.45 - k * 30.0)
	for i in 12:
		var angle := i * TAU / 12.0 + k * 0.6
		var wide := 0.07 + 0.03 * sin(_time * 2.0 + i)
		draw_colored_polygon([heart, heart + Vector2.from_angle(angle - wide) * 420.0, heart + Vector2.from_angle(angle + wide) * 420.0], Color("fff6d0", 0.16 * show))
	var texture := Sprites.frames("hoalong_2")[int(_time * 5.0) % 2]
	var size: Vector2 = texture.get_size() * _ascend.size * (1.0 + k * 0.25)
	var foot := Vector2(_ascend.x + sin(k * 5.0) * 26.0, -float(_ascend.fly) - k * 110.0)
	draw_texture_rect(texture, Rect2((foot - Vector2(size.x * 0.5, size.y)).round(), size), false, Color(1.0, 0.96, 0.86, 0.9 * (1.0 - k)))
	for i in 40:
		var rise := fposmod(k * 1.6 + i * 0.137, 1.0)
		var at := Vector2(_ascend.x + sin(i * 2.4) * (30.0 + 150.0 * rise), -10.0 - rise * HEIGHT)
		draw_rect(Rect2(at.round(), Vector2(3, 3)), Color([Color("d8f8ff"), Color("ffe9a0"), Color("ffffff")][i % 3], show * (1.0 - rise)))


func _draw_corpse(corpse: Dictionary) -> void:
	var texture := Sprites.frames(corpse.kind, true)[0]
	var k: float = corpse.t / 0.45
	var size: Vector2 = texture.get_size() * corpse.size * Vector2(1.0 + k * 0.5, 1.0 - k * 0.8)
	var rect := Rect2(Vector2(corpse.x - size.x * 0.5, -corpse.fly * (1.0 - k) - size.y), size)
	if corpse.flip:
		rect.size.x = -size.x
	draw_texture_rect(texture, rect, false, Color(1, 1, 1, 1.0 - k))


func _draw_shot(shot: Sim.Shot) -> void:
	if shot.t < 0.0:
		if shot.style == "fist" and shot.big:
			# The Fist Sage gathers power into the fist behind the back.
			var charge := clampf(1.0 + shot.t / 4.0, 0.0, 1.0)
			var palm := Vector2(shot.source.x - 26.0 * shot.source.facing, -44.0)
			draw_circle(palm, 8.0 + charge * 16.0, Color("ff5a6e", 0.25 + 0.3 * charge))
			draw_circle(palm, 4.0 + charge * 7.0, Color("fff3c0", 0.9))
		if shot.style == "geyser" and shot.t * shot.duration > -0.9:
			# The ground reddens and bubbles right where it is about to erupt.
			var warn := 1.0 + shot.t * shot.duration / 0.9
			draw_set_transform(Vector2(shot.target.x, -2), 0.0, Vector2(1.0, 0.25))
			draw_circle(Vector2.ZERO, 12.0 + warn * 14.0, Color("ff4a1a", 0.3 + 0.4 * warn))
			draw_arc(Vector2.ZERO, 26.0, 0, TAU, 24, Color("ffd75e", 0.5 + 0.5 * sin(_time * 24.0)), 4.0)
			draw_set_transform(Vector2.ZERO)
		return
	var at := Vector2(shot.x, -shot.y)
	var goal := Vector2(shot.target.x, -20.0 - shot.target.fly)
	match shot.style:
		"fist":
			# The phantom fist lunges at the prey.
			var palm := goal + Vector2((1.0 - clampf(shot.t, 0.0, 1.0)) * -34.0 * shot.source.facing, float(int(shot.damage * 100.0) % 27) - 16.0)
			var side := 17.0 if shot.big else 9.0
			draw_line(palm - Vector2(side * 3.4 * shot.source.facing, 0), palm, Color(1, 1, 1, 0.55), 3.0)
			draw_rect(Rect2(palm - Vector2(side, side * 0.85), Vector2(side * 2.0, side * 1.7)), INK)
			draw_rect(Rect2(palm - Vector2(side - 3.0, side * 0.85 - 3.0), Vector2(side * 2.0 - 6.0, side * 1.7 - 6.0)), Color("f0e6cc"))
		"cut":
			var side := 1.0 if int(shot.damage * 100.0) % 2 == 0 else -1.0
			var alpha := 1.0 - clampf(shot.t, 0.0, 1.0) * 0.6
			draw_line(goal + Vector2(-20, -15 * side), goal + Vector2(20, 15 * side), Color("ff5a6e", alpha * 0.6), 8.0)
			draw_line(goal + Vector2(-20, -15 * side), goal + Vector2(20, 15 * side), Color(1, 1, 1, alpha), 3.0)
		"sword" when shot.big:
			var aim := (goal - Vector2(shot.from_x, -shot.from_y)).normalized()
			draw_line(at - aim * 110.0, at, Color("ffd75e", 0.35), 16.0)
			draw_line(at - aim * 90.0, at, Color(1, 1, 1, 0.7), 5.0)
			_draw_sword(at, aim.angle(), 4.2)
		"sword":
			var heading := (goal - Vector2(shot.from_x, -shot.from_y)).normalized()
			for i in 4:
				draw_line(at - heading * (14.0 + i * 11.0), at - heading * (25.0 + i * 11.0), Color("8fe0ff", 0.6 - i * 0.14), 5.0 - i)
			_draw_sword(at, heading.angle(), 2.2)
		"spell":
			draw_circle(at, 13.0, Color("6ff0d0", 0.25))
			draw_circle(at, 7.0, Color("6ff0d0"))
			draw_circle(at, 3.5, Color("f0fffa"))
			for i in 3:
				var orbit := Vector2.from_angle(_time * 14.0 + i * TAU / 3.0) * 11.0
				draw_rect(Rect2(at + orbit - Vector2(1.5, 1.5), Vector2(3, 3)), Color("ffe9a0"))
		"spirit":
			# Spirit butterflies flying out of the flute's sound.
			var flap := 0.45 + 0.55 * absf(sin(_time * 16.0))
			draw_circle(at, 13.0, Color("ffc46a", 0.22))
			for wing: float in [-1.0, 1.0]:
				var tip := at + Vector2(-5.0, wing * 11.0 * flap)
				draw_colored_polygon([at + Vector2(5, 0), tip + Vector2(5, 0), tip + Vector2(-6, 0), at + Vector2(-4, 0)], Color("ffb04a"))
				draw_colored_polygon([at + Vector2(3, 0), tip + Vector2(3, -wing * 2.0), at + Vector2(-2, 0)], Color("fff0b8"))
			draw_line(at - Vector2(5, 0), at + Vector2(6, 0), Color("5a3a30"), 2.5)
		"venom":
			draw_circle(at, 7.0, Color("1a1f2b"))
			draw_circle(at, 5.0, Color("9fd84a"))
			draw_circle(at - Vector2(1.5, 1.5), 2.0, Color("ecffb0"))
		"hex":
			draw_circle(at, 12.0, Color("b04ae0", 0.25))
			draw_circle(at, 6.5, Color("7a2fae"))
			draw_circle(at, 3.0, Color("f0b0ff"))
		"thorn":
			var along := (goal - Vector2(shot.from_x, -shot.from_y)).normalized()
			draw_line(at - along * 13.0, at + along * 3.0, INK, 5.0)
			draw_line(at - along * 12.0, at, Color("7fb85a"), 3.0)
			draw_line(at - along * 4.0, at + along * 2.0, Color("f4f8d8"), 2.0)
		"arrow":
			var flight := (goal - Vector2(shot.from_x, -shot.from_y)).normalized()
			draw_line(at - flight * 15.0, at + flight * 3.0, INK, 4.0)
			draw_line(at - flight * 14.0, at, Color("e8e0c8"), 2.0)
			draw_line(at - flight * 14.0, at - flight * 10.0, Color("7fc85a"), 3.0)
			draw_line(at, at + flight * 2.0, Color("c8d8e8"), 3.0)
		"leaf":
			var spin := Vector2.from_angle(_time * 12.0) * 7.0
			var edge := spin.orthogonal() * 0.5
			draw_circle(at, 9.0, Color(LEAF, 0.25))
			draw_colored_polygon([at - spin * 1.25, at + edge * 1.5, at + spin * 1.25, at - edge * 1.5], INK)
			draw_colored_polygon([at - spin, at + edge, at + spin, at - edge], LEAF)
		"ink":
			draw_circle(at, 10.0, Color("1a1030", 0.3))
			draw_circle(at, 6.5, Color("1a1030"))
			draw_circle(at, 5.0, Color("3a2a58"))
			draw_circle(at - Vector2(1.5, 1.5), 1.6, Color("b8a0e8"))
		"bubble":
			draw_circle(at, 6.5, Color("8fe0ff", 0.3))
			draw_arc(at, 6.5, 0, TAU, 12, Color("d8f6ff"), 1.5)
			draw_rect(Rect2(at + Vector2(-3, -4), Vector2(2, 2)), Color.WHITE)
		"spark":
			draw_circle(at, 11.0, Color("ffe27a", 0.25))
			for i in 4:
				var out := Vector2.from_angle(_time * 20.0 + i * TAU / 4.0)
				draw_line(at + out * 2.0, at + out.rotated(0.6) * 10.0, Color("fff3a0"), 2.0)
			draw_circle(at, 3.5, Color.WHITE)
		"ember":
			draw_circle(at, 9.0, Color("ff8a3a", 0.3))
			draw_circle(at, 5.5, Color("1a1f2b"))
			draw_circle(at, 4.0, Color("ff8a3a"))
			draw_circle(at - Vector2(1, 1), 1.8, Color("fff0b8"))
		"flame":
			var flying := (goal - Vector2(shot.from_x, -shot.from_y)).normalized()
			for i in 5:
				draw_circle(at - flying * (5.0 + i * 6.0) + flying.orthogonal() * sin(_time * 20.0 + i * 1.7) * 2.0, 7.0 - i * 1.1, Color("ff5a1a", 0.75 - i * 0.13))
			draw_circle(at, 8.5, Color("ff7a2a"))
			draw_circle(at, 5.5, Color("ffd75e"))
			draw_circle(at, 2.5, Color("fffbe0"))
		"magma":
			draw_circle(at, 10.0, Color("ff7a2a", 0.3))
			draw_circle(at, 7.0, INK)
			draw_circle(at, 5.5, Color("d8401e"))
			draw_circle(at - Vector2(1.5, 1.5), 3.0, Color("ffc04a"))
			for i in 3:
				draw_rect(Rect2(at + Vector2(8.0 + i * 6.0, sin(_time * 16.0 + i) * 3.0), Vector2(3, 3)), Color("ff8a3a", 0.8 - i * 0.2))
		"plume":
			# The Bifang's blue-red fire feathers, spinning slightly in flight.
			var aim_at := (goal - Vector2(shot.from_x, -shot.from_y)).normalized().rotated(sin(_time * 18.0) * 0.25)
			var edge_at := aim_at.orthogonal() * 4.0
			draw_line(at - aim_at * 34.0, at - aim_at * 8.0, Color("ff5a1a", 0.5), 7.0)
			draw_colored_polygon([at + aim_at * 10.0, at + edge_at * 1.5, at - aim_at * 14.0, at - edge_at * 1.5], INK)
			draw_colored_polygon([at + aim_at * 8.0, at + edge_at, at - aim_at * 11.0, at - edge_at], Color("2f6fb8"))
			draw_colored_polygon([at + aim_at * 8.0, at + edge_at * 0.6, at, at - edge_at * 0.6], Color("ff8a2a"))
			draw_line(at - aim_at * 11.0, at + aim_at * 6.0, Color("bfe4ff"), 1.0)
		"geyser":
			# The head of the lava column rising; on hit, the "smash" event draws the whole column.
			var lift := 60.0 * clampf(shot.t, 0.0, 1.0)
			draw_rect(Rect2(shot.target.x - 9.0, -lift, 18.0, lift), Color("ff5a1a"))
			draw_rect(Rect2(shot.target.x - 5.0, -lift - 4.0, 10.0, lift), Color("ffd75e"))
		"smash":
			var sink := clampf(shot.t, 0.0, 1.0)
			draw_arc(goal + Vector2(20, -8), 34.0, -PI * 0.75, -PI * 0.75 - PI * 0.6 * sink, 14, Color("ff8a2a", 0.6), 10.0)
			draw_arc(goal + Vector2(20, -8), 34.0, -PI * 0.75, -PI * 0.75 - PI * 0.6 * sink, 14, Color("fff0c0"), 4.0)
		"claw":
			var fade := 1.0 - clampf(shot.t, 0.0, 1.0) * 0.5
			for i in 3:
				var top := goal + Vector2(16.0 - i * 11.0, -24.0)
				draw_line(top, top + Vector2(-15, 38), Color("5a1210", fade), 6.0)
				draw_line(top, top + Vector2(-15, 38), Color("ffb08a", fade), 2.5)
