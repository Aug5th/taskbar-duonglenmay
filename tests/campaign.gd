extends SceneTree
## Measures the progression pace of the whole journey: how many boxes must be farmed to clear each scene, and how long it takes.
## Run: godot --headless --path . --script res://tests/campaign.gd -- --from=1 --to=10 --team=0 --seed=1
## Real battles only run when trying a new scene. Re-farming cleared scenes only counts the rewards
## (experience, spirit stones, real item boxes) and adds the time of that scene's winning run, because the result hardly changes.
## --relics=0: carry no treasures, for comparison. --save=0: don't record the state for the next run.
## Add --final=N: only measure the win rate at scene --to of a fully maxed team with N Heaven items of --ilvl.
## --from greater than 1 starts from the state the previous run left on reaching that scene
## (user://camp_<team>_<seed>_<scene>.json); if missing, take seed 1's; if that is missing too, guess with
## _arrive. This lets several segments run in parallel; repeat a few passes and the figures match up.
const Data := preload("res://scripts/data.gd")
const State := preload("res://scripts/state.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const Skills := preload("res://scripts/skills.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Relics := preload("res://scripts/relics.gd")

const TEAMS: Array = [[3, 4, 1], [0, 1, 2], [0, 3, 2], [3, 1, 2], [0, 4, 1], [5, 2, 4], [5, 1, 3], [5, 2, 0]]
const DT := 1.0 / 20.0
## After each loss, farm this many more boxes, then try again.
const RETRY := 2
## One breakthrough costs this many secret realm runs for the whole team.
const BREAK_RUNS := 24

var s: State
var clock := 0.0
var team: Array[int] = []
var use_relics := true


func _initialize() -> void:
	var opt := {"from": 1, "to": 10, "team": 0, "seed": 1, "limit": 300, "final": -1, "ilvl": 294, "relics": 1, "save": 1}
	for arg in OS.get_cmdline_user_args():
		var part := arg.trim_prefix("--").split("=")
		if opt.has(part[0]):
			opt[part[0]] = int(part[1])
	s = State.new()
	s.rng.seed = int(opt.seed)
	s.settings.auto_merge = [true, true, true, true]
	s.settings.auto_advance = false
	team.assign(TEAMS[opt.team])
	s.team.assign(team)
	if int(opt.from) > 1:
		_arrive(int(opt.from))
		s.save_path = _camp(opt, int(opt.from))
		if not FileAccess.file_exists(s.save_path):
			s.save_path = _camp({"team": opt.team, "seed": 1}, int(opt.from))
		if FileAccess.file_exists(s.save_path):
			s.load_game()
			s.settings.auto_merge = [true, true, true, true]
			s.settings.auto_equip = true
	use_relics = int(opt.relics) > 0
	if int(opt.from) >= Relics.FALL_NIGHT:
		# An old record may lack items that should already have been found on the way here.
		s.raise_stele()
		for relic in Relics.RELICS:
			if int(relic.get("night", 999)) < int(opt.from):
				s.find_relic(relic.id)
	s.rng.seed = int(opt.seed)
	if int(opt.final) >= 0:
		_final(opt)
		return
	var tag := "đội %d hạt %d" % [opt.team, opt.seed]
	var kills := 45.0
	var minutes := 5.0
	var total := 0
	for night in range(int(opt.from), int(opt.to) + 1):
		var runs := 0
		var tries := 0
		var start := clock
		while true:
			tries += 1
			var fight := _attempt(night)
			clock += fight.time
			if fight.won:
				kills = fight.kills
				minutes = fight.time
				_visit()
				break
			if runs >= int(opt.limit):
				break
			# The more stuck, the longer it farms before retrying.
			@warning_ignore("integer_division")
			for i in RETRY + runs / 6:
				runs += 1
				_farm(maxi(1, night - 1), kills, minutes)
			_visit()
		total += runs + 1
		var worn := _worn()
		print("%s | %5s | cày %3d hộp, %d lần thử | %5.1fh tổng %6.1fh | qua cảnh %4.1fp trùm %3ds | cấp %d luyện %d | đồ %s cấp %d | Thiên %d/9" % [
			tag, Data.scene_label(night), runs, tries, (clock - start) / 60.0, clock / 60.0, minutes, _last_boss,
			s.heroes[team[0]].level, s.heroes[team[0]].train, worn.rarity, worn.ilvl, worn.top])
		if runs >= int(opt.limit):
			print(tag, " KẸT ở ", Data.scene_label(night))
			break
	if s.night == int(opt.to) and int(opt.save) > 0:
		s.save_path = _camp(opt, int(opt.to) + 1)
		s.save()
	print("%s TỔNG %d-%d: %d lượt, %.1f giờ ở tốc độ x1" % [tag, opt.from, opt.to, total, clock / 60.0])
	quit()


## Rate of killing the final great boss for a team at the top (level, training, skills), wearing `final` Heaven
## items, the rest Earth gear.
func _final(opt: Dictionary) -> void:
	var wins := 0
	var minutes := 0.0
	var tries := 8
	for round in tries:
		for i in s.heroes.size():
			s.heroes[i].level = Data.level_cap(Data.REALMS.size() - 1)
			s.heroes[i].realm = Data.REALMS.size() - 1
			s.heroes[i].train = Data.MAX_TRAIN
			for slot in Data.SLOTS:
				s.heroes[i].equip[slot] = s.make_item(slot, 3, int(opt.ilvl))
		for piece in int(opt.final):
			@warning_ignore("integer_division")
			var who: int = team[piece / 3]
			s.heroes[who].equip[Data.SLOTS[piece % 3]] = s.make_item(Data.SLOTS[piece % 3], 4, int(opt.ilvl))
		_spend()
		var fight := _attempt(int(opt.to))
		if fight.won:
			wins += 1
			minutes += _last_boss
	print("CUỐI %s đội %d · %d món Thiên cấp %d: thắng %d/%d%s" % [Data.scene_label(int(opt.to)), opt.team, opt.final, opt.ilvl, wins, tries, ", trùm %ds" % int(minutes / wins) if wins > 0 else ""])
	quit()


var _last_boss := 0
## Enemies defeated in the latest won run.
var _last_count := 45.0


static func _camp(opt: Dictionary, night: int) -> String:
	return "user://camp_%d_%d_%d.json" % [opt.team, opt.seed, night]


## A player who has just reached scene `night`: levels, training ranks and gear as if played straight through from the start.
func _arrive(night: int) -> void:
	var d := Data.depth(night, 1)
	var rarity := clampi(roundi(0.6 + (night - 1) / 20.0), 1, 3)
	for i in s.heroes.size():
		var level := clampi(d - 6, 1, 270)
		s.heroes[i].level = level
		s.heroes[i].realm = clampi((level - 1) / 30, 0, 8)
		s.heroes[i].train = clampi(roundi(37 + d * 0.76), 0, Data.MAX_TRAIN)
		for slot in Data.SLOTS:
			s.heroes[i].equip[slot] = s.make_item(slot, rarity, d - 6)
	s.best_depth = d
	_spend()


## Fights this scene from stage 1 until a box opens or it loses. Time is in minutes at x1 speed.
func _attempt(night: int) -> Dictionary:
	s.best_depth = maxi(s.best_depth, Data.depth(night, 1))
	s.night = night
	s.stage = 1
	s.settings.auto_advance = false
	var sim := Sim.new(s)
	s.changed.connect(sim.refresh_stats)
	var result := {"won": false, "done": false, "kills": 0.0}
	var before := s.kills
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "coin":
			result.kills += [1.0, 3.5, 12.0, 24.0][info.unit.rank] * (Data.BUD_WORTH if info.unit.bud else 1.0)
		if kind == "box_open":
			result.won = true
			result.done = true
		if kind == "wipe":
			result.done = true)
	var ticks := 0
	var boss := 0
	while not result.done and ticks < 20 * 60 * 25:
		sim.step(DT)
		_click(sim)
		ticks += 1
		boss += int(sim.phase == Sim.Phase.FIGHT and sim.boss() != null)
	sim.claim_box()
	s.changed.disconnect(sim.refresh_stats)
	_last_boss = int(boss * DT)
	if result.won:
		_last_count = s.kills - before
	return {"won": result.won, "time": ticks * DT / 60.0, "kills": result.kills}


## Presses active treasures like a real player: saves them for the boss, except the shield, which waits until
## someone is in danger.
func _click(sim: Sim) -> void:
	var king := sim.boss() if sim.phase == Sim.Phase.FIGHT else null
	if king == null or king.hp > king.max_hp * 0.97:
		return
	for who in team:
		if s.heroes[who].relic != "quykhu" or sim.heroes.any(func(unit: Sim.Unit) -> bool: return unit.hp < unit.max_hp * 0.45):
			sim.use_relic(who)


## Re-farms a cleared scene: real rewards, no fighting.
func _farm(night: int, kills: float, minutes: float) -> void:
	var d := Data.depth(night, 3)
	s.gold += kills * Data.enemy_gold(d)
	for i in s.heroes.size():
		s.add_xp(i, kills * Data.enemy_xp(d) * (1.0 if i in team else Data.BENCH_XP))
	s.add_pet_kills(_last_count)
	for item in s.roll_box(night):
		if item.has("kind"):
			s.gain_loot(item)
		else:
			s.gain_item(item)
	clock += minutes


## The player drops by: spends all spirit stones training the lowest hero first, spends points, breaks through.
func _visit() -> void:
	s.set_auto_refine(true)
	while true:
		var low: int = team[0]
		for i in team:
			if int(s.heroes[i].train) < int(s.heroes[low].train):
				low = i
		if not s.train(low):
			break
	if team.all(func(i: int) -> bool: return s.at_bottleneck(i)):
		clock += BREAK_RUNS * 3.0
		for i in s.heroes.size():
			if s.at_bottleneck(i):
				s.heroes[i].realm += 1
	_spend()


## The branch filled first and the Ultimate carried by each hero (0 or 1), as real players usually choose.
const PLANS: Array = [0, 1, 0, 1, 0, 1]


## Treasures that suit each hero (in Data.HEROES order), earlier ones preferred.
const FITS: Array = [
	["thinhtrieu", "tramsa", "caunguyet", "bachhoa", "thanhmoc"],
	["nghichlan", "hatvi", "salau", "thanhmoc"],
	["quykhu", "thanhmoc", "salau", "bachhoa"],
	["thinhtrieu", "tramsa", "hatvi", "caunguyet", "bachhoa"],
	["quykhu", "nghichlan", "salau", "thanhmoc"],
	["thinhtrieu", "thanhmoc", "bachhoa", "tramsa", "nghichlan"],
]


## Hands the found treasures to the team following FITS, one each.
func _hand_out() -> void:
	for hero in s.heroes:
		hero.relic = ""
	if use_relics:
		for i in team:
			for id: String in FITS[i]:
				if s.relic_level(id) == Relics.Level.FOUND and s.relic_holder(id) < 0:
					s.heroes[i].relic = id
					break
	s.changed.emit()


## Spends all skill points: finishes the main branch then the other, carries the main branch's two highest active moves.
func _spend() -> void:
	_hand_out()
	for i in s.heroes.size():
		var id: String = Data.HEROES[i].id
		var branches: Array = Skills.TREES[id].branches
		for turn in 2:
			for node: Dictionary in branches[(PLANS[i] + turn) % 2].nodes:
				s.learn(i, node.id, 99)
		var active: Array = branches[PLANS[i]].nodes.filter(func(node: Dictionary) -> bool: return Skills.is_active(node.id) and s.skill_rank(i, node.id) > 0)
		for slot in mini(2, active.size()):
			s.set_loadout(i, slot, active[active.size() - 1 - slot].id)
		if int(s.heroes[i].realm) >= Legacy.REALM and s.heroes[i].ult == "":
			# By Void Refining one Ultimate has already been learned.
			var ult: String = Legacy.ULTIMATES[id][PLANS[i]].id
			s.heroes[i].ults = {ult: 1}
			s.heroes[i].ult = ult


func _worn() -> Dictionary:
	var count := {}
	var ilvl := 0
	for i in team:
		for slot: String in s.heroes[i].equip:
			var item: Dictionary = s.heroes[i].equip[slot]
			count[int(item.rarity)] = count.get(int(item.rarity), 0) + 1
			ilvl += int(item.ilvl)
	var text := ""
	for r in Data.RARITY_NAMES.size():
		text += str(count.get(r, 0))
	return {"rarity": text, "ilvl": ilvl / 9, "top": count.get(Data.RARITY_NAMES.size() - 1, 0)}
