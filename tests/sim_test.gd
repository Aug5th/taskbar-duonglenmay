extends SceneTree
## Run: godot --headless --path . --script res://tests/sim_test.gd
## Checks the logic, then quickly simulates 60 minutes of play to view progress.
## Add "-- --only=logic", "-- --only=7" (seed number) or "-- --only=teams" to run each part separately
## in parallel. "--only=teams-N" runs only part N (0..3) of the team lineups,
## "--only=teams-N/M" part N of M.
## "--only=path-N" plays through all of realm N (0..4) to measure breakthrough time; runs only when named.

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const State := preload("res://scripts/state.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Skills := preload("res://scripts/skills.gd")
const SkillArt := preload("res://scripts/skill_art.gd")
const Gems := preload("res://scripts/gems.gd")
const GemArt := preload("res://scripts/gem_art.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Relics := preload("res://scripts/relics.gd")
const RelicArt := preload("res://scripts/relic_art.gd")
const Companions := preload("res://scripts/companions.gd")
const Tower := preload("res://scripts/tower.gd")

## The great bosses' own moves, cast once at half HP rather than being in the skill rotation.
const RAGES := ["saobao", "haikhieu", "ketqua", "longviem"]
## Ultimates of the founding master remnant souls, only in the Grounds of Inheritance.
const MASTER_SKILLS := ["kiemvuc", "tramthien", "tuongson", "doannhac", "hoisinh", "hoaphung", "anhquy", "doclien", "hopthe", "mongdiep", "chienthe", "toaihu"]
## Ranged enemies stop beyond Pan Shi's sword reach, so Pan Shi has to chase them.
const RANGED := ["ran", "matu", "xuongrong", "saho", "thulao", "muc", "haima", "muclao", "xathu", "vuchuc", "tienvuong", "daivu", "phunham", "cotru", "viemho", "tatphuong"]

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)


func _initialize() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	if only in ["", "logic"]:
		_test_sounds()
		_test_gem_rules()
		_test_gem_drops()
		_test_gem_looks()
		_test_gem_stats()
		_test_gem_raise()
		_test_gem_wear()
		_test_gem_form()
		_test_gem_merge()
		_test_gem_scrap()
		_test_gem_tower()
		_test_gem_save()
		_test_old_gear()
		_test_gem_battle()
		_test_auto_train()
		_test_limits()
		_test_save()
		_test_stages()
		_test_chapters()
		_test_boss_skills()
		_test_stage_plans()
		_test_boss_stages()
		_test_tiger_stages()
		_test_night_stages()
		_test_sand_stages()
		_test_sea_stages()
		_test_wood_stages()
		_test_fire_stages()
		_test_box()
		_test_reach()
		_test_team()
		_test_assassin()
		_test_summoner()
		_test_theme()
		_test_chase()
		_test_skill_range()
		_test_level_gain()
		_test_late_balance()
		_test_skill_data()
		_test_skill_points()
		_test_skill_save()
		_test_actives()
		_test_passives()
		_test_realms()
		_test_secret()
		_test_new_realms()
		_test_garden()
		_test_field()
		_test_merge_goods()
		_test_sell_goods()
		_test_alchemy_save()
		_test_egg_drops()
		_test_hatching()
		_test_bloods()
		_test_core_refund()
		_test_pet_xp()
		_test_pet_growth()
		_test_pet_wash()
		_test_pet_save()
		_test_mate_pick()
		_test_mate_auras()
		_test_mate_skills()
		_test_localization()
		_test_desert()
		_test_desert_traits()
		_test_desert_bosses()
		_test_ocean()
		_test_ocean_traits()
		_test_ocean_bosses()
		_test_forest()
		_test_forest_traits()
		_test_forest_bosses()
		_test_volcano()
		_test_volcano_traits()
		_test_volcano_bosses()
		_test_finale()
		_test_tower_data()
		_test_tower_climb()
		_test_tower_save()
		_test_tower_battle()
		_test_tower_laws()
		_test_relic_data()
		_test_stele()
		_test_stele_save()
		_test_relic_carry()
		_test_relic_powers()
		_test_legacy()
		_test_ultimates()
		_test_more_ultimates()
		_test_trial()
		_test_legacy_save()
	for hero in Data.HEROES.size():
		if only in ["", "trials", "trials-%d" % hero]:
			_test_all_trials(hero)
	if only.begins_with("path"):
		var parts := only.trim_prefix("path-").split("-")
		_simulate_path(int(parts[0]), int(parts[1]) if parts.size() > 1 else 7)
	if only in ["", "builds"]:
		_test_builds()
	for seed_value: int in [7, 21]:
		if only in ["", str(seed_value)]:
			_simulate(seed_value)
	if only == "" or only.begins_with("teams"):
		_simulate_teams(only.trim_prefix("teams").trim_prefix("-"))
	print("RESULT: ", "OK" if failures == 0 else "%d FAILED" % failures)
	quit(mini(failures, 1))


## Auto-train: off by default, only for the battle team, lowest first, never spends more than is held.
## Dresses a hero in the six gems that suit them.
func _dress(s: State, index: int, star: int, rarity: int, plus: int) -> void:
	var id: String = Data.HEROES[index].id
	var mains: Array = Gems.KIT_MAINS[1 if id in ["thuan", "quyen"] else 0]
	for at in Gems.SLOTS:
		s.heroes[index].gems[at] = Gems.make(s.rng, Gems.KITS[id][at], at + 1, star, rarity, plus, mains[at])


## Equal once written to a file and read back, where the last digits of a number may change.
func _same_gems(a: Array, b: Array) -> bool:
	return JSON.stringify(a) == JSON.stringify(b)


## A gem without sub-stats, for exact numbers.
func _plain(kind: String, slot: int, star := 6, plus := 12, main := "") -> Dictionary:
	return {"suit": kind, "slot": slot, "star": star, "rarity": 0, "plus": plus, "main": main if main != "" else Gems.MAINS[slot - 1][0], "subs": [] as Array[Dictionary]}


func _test_gem_rules() -> void:
	var s := State.new()
	s.rng.seed = 4
	check(Gems.STARS == 6 and Gems.SETS.size() == 8 and Gems.MAINS.size() == Gems.SLOTS and is_equal_approx(Gems.CHANCES.reduce(func(sum: float, x: float) -> float: return sum + x, 0.0), 100.0), "6 sao, 8 bộ, 6 ô, tỉ lệ phẩm cộng lại đủ 100%")
	check(is_equal_approx(Gems.star_scale(6), 1.0) and is_equal_approx(Gems.star_scale(1), 0.3), "sao cao hơn thì mạnh hơn")
	check(is_equal_approx(Gems.main_value(_plain("cong", 1)), 36.0) and is_equal_approx(Gems.main_value(_plain("cong", 1, 6, 0)), 14.4), "chỉ số chính ở +12 và +0")
	for rarity in Gems.TOP_RARITY + 1:
		for slot in range(1, 7):
			var gem := Gems.make(s.rng, "son", slot, 3, rarity)
			var stats: Array = gem.subs.map(func(sub: Dictionary) -> String: return sub.stat)
			check(gem.subs.size() == rarity and gem.main in Gems.MAINS[slot - 1] and not gem.main in stats, "phẩm %d có sẵn %d dòng phụ, không trùng chỉ số chính" % [rarity, rarity])
			for i in stats.size():
				check(stats.count(stats[i]) == 1, "dòng phụ không trùng nhau")
				var span: Array = Gems.STATS[stats[i]].sub
				check(gem.subs[i].value >= span[0] * Gems.star_scale(3) - 0.006 and gem.subs[i].value <= span[1] * Gems.star_scale(3) + 0.006, "dòng phụ %s nằm trong khoảng: %s" % [stats[i], gem.subs[i].value])
	# Every third level brings a new line, or raises one once there are four.
	var gem := Gems.make(s.rng, "cong", 4, 6, 0)
	for level in range(1, 13):
		var before: Array = gem.subs.map(func(sub: Dictionary) -> float: return sub.value)
		var at := Gems.level_up(s.rng, gem)
		check((at >= 0) == (level % 3 == 0), "+%d %s dòng phụ" % [level, "có" if level % 3 == 0 else "không có"])
		if at >= 0:
			check(gem.subs.size() == mini(4, level / 3) and (at >= before.size() or gem.subs[at].value > before[at]), "+%d: thêm dòng, đủ 4 thì tăng dòng" % level)
	# Whatever the rarity, +12 ends with four lines; the better ones have had more of them raised.
	for rarity in Gems.TOP_RARITY + 1:
		var full := Gems.make(s.rng, "cong", 1, 6, rarity)
		var added := 0
		for level in 12:
			var had: int = full.subs.size()
			added += int(Gems.level_up(s.rng, full) >= had)
		check(full.subs.size() == 4 and added == 4 - rarity, "%s lên +12: thêm %d dòng, tăng %d lần" % [Gems.rarity_name(rarity), added, 4 - added])
		var ups: Array = full.subs.map(func(sub: Dictionary) -> int: return sub.ups)
		check(ups.reduce(func(sum: int, x: int) -> int: return sum + x, 0) == rarity, "%s +12: đếm đủ %d lần vào dòng phụ: %s" % [Gems.rarity_name(rarity), rarity, ups])
		check(_same_gems(Gems.clean(JSON.parse_string(JSON.stringify(full))).subs, full.subs), "lưu rồi mở lại vẫn nhớ số lần")
	# Gems saved before raises were counted: worked out from the values.
	for i in 400:
		var known := Gems.make(s.rng, "cong", 1 + i % 6, 1 + i % 6, 1 + i % 4, 12)
		var old := known.duplicate(true)
		for sub: Dictionary in old.subs:
			sub.erase("ups")
		check_quiet(_same_gems(Gems.clean(old).subs, known.subs), "ngọc cũ suy ra đúng số lần: %s, thật là %s" % [Gems.clean(old).subs, known.subs])
	check(range(5).map(Gems.rarity_name) == ["Phàm", "Linh", "Bảo", "Địa", "Thiên"], "năm phẩm")
	check(Gems.raise_cost(gem, 12, 0) == 111 * 6 and Gems.raise_cost(gem, 3, 0) == 36 and Gems.raise_cost(gem, 13) == 0, "giá cường hóa theo sao")
	check(Gems.refund(gem) == roundi(666 * 0.8) and Gems.scrap_value(gem) == 6 + roundi(666 * 0.8), "tán trả lại 80% và thêm phần của phẩm")
	check(Gems.next_stop({"plus": 0}) == 3 and Gems.next_stop({"plus": 3}) == 6 and Gems.next_stop({"plus": 11}) == 12, "mốc dòng phụ kế tiếp")
	for bad: Variant in [null, 5, {}, {"slot": 7, "suit": "cong", "main": "atk_pct"}, {"slot": 1, "suit": "la", "main": "atk_pct"}, {"slot": 1, "suit": "cong", "main": "crit"}]:
		check(Gems.clean(bad).is_empty(), "ngọc hỏng trong bản lưu thì bỏ: %s" % [bad])
	var odd := Gems.clean({"slot": 2.0, "suit": "cong", "main": "haste", "star": 99, "rarity": 9, "plus": 50, "subs": [{"stat": "la", "value": 5}, {"stat": "hp_pct", "value": 3.0}]})
	check(odd.star == 6 and odd.rarity == 4 and odd.plus == 12 and odd.subs.size() == 1, "số quá mức được đưa về giới hạn: %s" % odd)


func _test_gem_drops() -> void:
	for chapter in range(1, 7):
		var seen := {}
		for scene in range(1, 11):
			var info := Gems.drops(chapter, scene)
			check(info.stars.reduce(func(sum: int, entry: Array) -> int: return sum + int(entry[1]), 0) == 100, "%d-%d: tỉ lệ sao đủ 100%%" % [chapter, scene])
			check(info.slots.size() == (6 if scene % 5 == 0 else 3) and (chapter == 1 or info.sets.size() == (8 if scene % 5 == 0 else 4)), "%d-%d: %s" % [chapter, scene, info])
			check(info.stars[0][0] == chapter and (scene <= 5 and chapter > 1) == (info.stars.size() == 2), "%d-%d rơi đúng hạng sao" % [chapter, scene])
			for kind: String in info.sets:
				for slot: int in info.slots:
					seen[[kind, slot]] = true
					check(scene in Gems.scenes(chapter, kind, slot), "%d-%d có trong danh sách chỗ rơi" % [chapter, scene])
		check(seen.size() == (24 if chapter == 1 else 48), "màn %d rơi đủ mọi bộ ở mọi ô: %d" % [chapter, seen.size()])
	check(Gems.drops(5, 1) == Gems.drops(5, 6).merged({"stars": Gems.drops(5, 1).stars}, true) and Gems.drops(5, 3).sets == Gems.drops(5, 1).sets, "nửa sau màn lặp lại nếp của nửa đầu")
	check(Gems.boxes_for(5, 3, "cong", 4) == 6.0 and Gems.boxes_for(5, 5, "cong", 4) == 24.0 and Gems.boxes_for(5, 3, "cong", 0) == 2.0, "số hộp trung bình")
	# Real boxes match what the map says.
	var s := State.new()
	s.rng.seed = 8
	var count := [0, 0, 0, 0, 0]
	var total := 0
	for night: int in [3, 24, 47, 50, 60]:
		var info := Gems.drops(Data.chapter(night), Data.scene_of(night))
		var stars := {}
		for i in 400:
			var box := s.roll_box(night)
			check_quiet(box.size() == 3 and box[2].kind == "dust" and box[2].count == 6 * Data.chapter(night), "hộp %d gồm 2 viên và Linh Sa" % night)
			check_quiet(int(box[0].rarity) >= 1 and (not Data.is_finale(night) or box.slice(0, 2).all(func(gem: Dictionary) -> bool: return int(gem.rarity) >= 2)), "phẩm tối thiểu của hộp %d" % night)
			for gem: Dictionary in box.slice(0, 2):
				check_quiet(gem.suit in info.sets and int(gem.slot) in info.slots and int(gem.plus) == 0, "cảnh %d rơi đúng bộ và ô đã ghi" % night)
				stars[int(gem.star)] = stars.get(int(gem.star), 0) + 1
			if not Data.is_finale(night):
				count[int(box[1].rarity)] += 1
				total += 1
		check(stars.size() == info.stars.size() and stars.keys().all(func(star: int) -> bool: return info.stars.any(func(entry: Array) -> bool: return entry[0] == star)), "cảnh %d rơi đúng sao: %s" % [night, stars])
	for rarity in 5:
		check(absf(100.0 * count[rarity] / total - Gems.CHANCES[rarity]) < 4.0, "tỉ lệ phẩm %d: %.1f%%" % [rarity, 100.0 * count[rarity] / total])


func _test_gem_looks() -> void:
	var pictures := {}
	for kind: String in Gems.SETS.keys() + [""]:
		check(GemArt.SIGNS[kind].size() == 7 and GemArt.SIGNS[kind].all(func(row: String) -> bool: return row.length() == 7), "biểu tượng %s đúng cỡ" % kind)
		for slot in 7:
			var icon := GemArt.icon(kind, slot)
			check(icon.get_size() == Vector2(14, 14), "hình %s ô %d đúng cỡ" % [kind, slot])
			pictures[icon.get_image().get_data()] = true
	check(pictures.size() == 9 * 7, "mỗi bộ, mỗi ô một hình riêng: %d" % pictures.size())
	for id: String in Gems.KITS:
		check(Data.HEROES.any(func(hero: Dictionary) -> bool: return hero.id == id) and Gems.KITS[id].size() == 6, "bộ gợi ý của %s" % id)
		var six: Array = range(6).map(func(at: int) -> Dictionary: return _plain(Gems.KITS[id][at], at + 1))
		check(Gems.working(six).all(func(on: bool) -> bool: return on), "bộ gợi ý của %s đủ bộ cả 6 ô" % id)
	check(Gems.KITS.size() == Data.HEROES.size(), "nhân vật nào cũng có bộ gợi ý")


func _test_gem_stats() -> void:
	var s := State.new()
	var bare := s.hero_stats(1)
	s.heroes[1].gems[0] = _plain("cong", 1)
	check(is_equal_approx(s.hero_stats(1).atk, bare.atk * 1.36) and s.hero_stats(1).hp == bare.hp, "ngọc Công +36%")
	for slot in [2, 4, 6]:
		s.heroes[1].gems[slot - 1] = _plain("cong", slot, 6, 12, "hp_pct")
	check(is_equal_approx(s.hero_stats(1).atk, bare.atk * 1.76) and is_equal_approx(s.hero_stats(1).hp, bare.hp * 2.08), "đủ 4 viên Cuồng Công thêm 40% Công")
	s.heroes[1].gems[2] = _plain("sat", 3)
	check(is_equal_approx(s.hero_stats(1).crit, bare.crit), "một viên Sát Ý chưa đủ bộ")
	s.heroes[1].gems[4] = _plain("sat", 5)
	var full := s.hero_stats(1)
	check(is_equal_approx(full.crit, bare.crit + 0.1) and is_equal_approx(full.guard, 0.12), "đủ 2 viên Sát Ý, ô 5 giảm sát thương")
	check(Gems.sets_of(s.heroes[1].gems) == [{"suit": "cong", "count": 4, "times": 1}, {"suit": "sat", "count": 2, "times": 1}], "đếm bộ")
	var six := range(1, 7).map(func(slot: int) -> Dictionary: return _plain("son", slot))
	check(Gems.sets_of(six)[0].times == 3 and is_equal_approx(Gems.bonus(six).hp_pct, 36.0 + 45.0), "bộ 2 viên lặp lại được ba lần")
	check(Gems.suit_text("son") == "Máu +15%" and Gems.suit_text("son", 3) == "Máu +45%" and Gems.suit_text("the", 2).contains("+2% ") and Gems.suit_text("the", 2).contains("+24%"), "lời mô tả ghi đúng tổng khi lặp bộ: %s" % Gems.suit_text("the", 2))
	check(Gems.suit_text("hoan").contains("50%") and Gems.suit_text("hoan").contains("Thiết Cốt") and Gems.suit_text("hoan").contains("25%"), "Liên Hoàn nói cả luật riêng của Thiết Cốt: %s" % Gems.suit_text("hoan"))
	six[5] = _plain("ho", 6)
	check(Gems.working(six) == ([true, true, true, true, false, false] as Array[bool]), "viên dư không góp vào bộ nào: %s" % [Gems.working(six)])
	for kind: String in Gems.SETS:
		var need := int(Gems.SETS[kind].need)
		var plain := range(1, need + 1).map(func(slot: int) -> Dictionary: return _plain(kind, slot))
		var mixed := plain.map(func(gem: Dictionary) -> Dictionary: return gem.merged({"suit": ""}, true))
		check(State.power_of(s.stats_with(1, plain)) > State.power_of(s.stats_with(1, mixed)), "đủ bộ %s thì mạnh hơn" % kind)
	# Damage cuts from the skill tree and the gems are taken one after the other.
	check(is_equal_approx(State._join_guard(50.0, 20.0), 60.0) and is_equal_approx(s.battle_mods(1).guard, 12.0), "giảm sát thương không cộng thẳng: 50% rồi 20% là 60%")


func _test_gem_raise() -> void:
	var s := State.new()
	s.rng.seed = 2
	check(not s.settings.auto_raise, "chơi mới thì tự cường hóa tắt sẵn")
	s.heroes[0].gems[0] = Gems.make(s.rng, "cong", 1, 2, 0)
	check(s.raise(0, 1) == -2 and s.raise(0, 2) == -2, "hết Linh Sa hoặc ô trống thì không cường hóa được")
	s.dust = 12
	check(s.raise(0, 1) == -1 and s.raise(0, 1) == -1 and s.raise(0, 1) == 0 and s.dust == 0, "ba mức đầu tốn 4 mỗi mức, mức 3 thêm dòng đầu tiên")
	s.dust = 1000000
	while s.raise(0, 1) > -2:
		pass
	check(int(s.heroes[0].gems[0].plus) == 12, "dừng ở +12")
	for i in s.team:
		_dress(s, i, 2, 0, 0)
	_dress(s, s.bench()[0], 2, 0, 0)
	s.heroes[1].gems[3].plus = 2
	s.dust = 4 * 17
	s.set_auto_raise(true)
	var levels: Array = []
	for i in s.team:
		levels.append_array(s.heroes[i].gems.map(func(gem: Dictionary) -> int: return int(gem.plus)))
	check(levels.min() == 1 and levels.max() == 2 and s.dust == 0, "tự cường hóa nâng viên thấp nhất trước: %s" % [levels])
	check(s.heroes[s.bench()[0]].gems.all(func(gem: Dictionary) -> bool: return int(gem.plus) == 0), "người đang nghỉ thì không tốn gì")
	s.gain_loot({"kind": "dust", "count": 4})
	check(s.dust == 0, "nhận Linh Sa là dùng tiếp")
	s.set_auto_raise(false)
	s.gain_loot({"kind": "dust", "count": 40})
	check(s.dust == 40, "tắt thì để dành")


func _test_gem_wear() -> void:
	var s := State.new()
	s.rng.seed = 2
	s.settings.auto_equip = false
	var old := _plain("cong", 1, 2, 6)
	s.heroes[0].gems[0] = old
	for i in Gems.BAG_SIZE:
		s.bag.append(Gems.make(s.rng, "sat", 1 if i < 3 else 2, 2, 1))
	check(not s.can_unequip(0, 1), "túi đầy thì chưa tháo được")
	s.unequip(0, 1)
	check(is_same(s.heroes[0].gems[0], old), "nên viên đang mặc vẫn ở nguyên")
	var picked := s.bag[1]
	s.equip_from_bag(0, 1)
	check(is_same(s.heroes[0].gems[0], picked) and is_same(s.bag[1], old) and s.bag.size() == Gems.BAG_SIZE, "đổi viên thì viên cũ nằm đúng chỗ vừa lấy")
	s.equip_from_bag(0, 1)
	check(is_same(s.heroes[0].gems[0], old) and is_same(s.bag[1], picked), "bấm lại thì về như cũ")
	s.bag.pop_back()
	s.unequip(0, 1)
	check(s.heroes[0].gems[0].is_empty() and is_same(s.bag[-1], old), "tháo ra thì vào túi")
	s.bag.pop_front()
	s.equip_from_bag(0, s.bag.size() - 1)
	check(is_same(s.heroes[0].gems[0], old) and s.bag.size() == Gems.BAG_SIZE - 2, "mặc vào ô trống thì túi vơi một viên")
	# A fresh gem is judged as if it were as enhanced as the worn one.
	var fresh := _plain("cong", 1, 3, 0)
	check(s.equip_gain(0, fresh) < 0.0 and s.fair_gain(0, fresh) > 0.0 and s.fair_plus(0, fresh) == 6 and int(fresh.plus) == 0, "viên +0 tốt hơn không bị chê oan, và không bị đổi mức")
	check(s.best_fit(fresh) >= 0 and s.is_useful(fresh), "nên được coi là có ích")
	# Breaking and completing sets.
	for slot in 4:
		s.heroes[1].gems[slot] = _plain("cong", slot + 1)
	s.heroes[1].gems[4] = _plain("sat", 5)
	check(s.set_change(1, _plain("sat", 6)) == {"lost": [], "won": ["sat"]} and s.set_change(1, _plain("sat", 1)) == {"lost": ["cong"], "won": ["sat"]}, "báo bộ nào vỡ, bộ nào đủ")
	# Picked up with automatic wearing on.
	var t := State.new()
	t.rng.seed = 6
	t.gain_gem(_plain("cong", 1, 1, 0))
	check(t.bag.is_empty() and t.team.any(func(i: int) -> bool: return not t.heroes[i].gems[0].is_empty()), "nhặt được thì mặc cho người còn ô trống")
	for i in 2:
		t.gain_gem(_plain("cong", 1, 1, 0))
	check(t.team.all(func(i: int) -> bool: return not t.heroes[i].gems[0].is_empty()) and t.bag.is_empty(), "ba viên cho ba người")
	for i in t.team:
		t.heroes[i].gems[0].plus = 6
	t.gain_gem(_plain("cong", 1, 2, 0))
	check(t.bag.size() == 1 and int(t.bag[0].star) == 2, "viên +0 chưa mạnh hơn viên +6 thì vào túi")
	t.dust = 1000
	t.settings.auto_raise = true
	t.gain_gem(_plain("cong", 1, 2, 0))
	var up: Array = t.team.filter(func(i: int) -> bool: return int(t.heroes[i].gems[0].star) == 2)
	check(up.size() == 1 and int(t.heroes[up[0]].gems[0].plus) >= 6 and t.dust < 1000, "bật tự cường hóa thì nâng viên mới ngang viên cũ rồi mặc")
	for i in 200:
		t.settings.auto_equip = false
		t.gain_gem(Gems.make(t.rng, "sat", 1 + i % 6, 1 + i % 3, i % 3))
	check(t.bag.size() == Gems.BAG_SIZE and t.dust > 0, "túi đầy thì tán viên kém nhất, túi không vượt giới hạn")


func _test_gem_form() -> void:
	var s := State.new()
	s.rng.seed = 12
	s.settings.auto_equip = false
	for i in 90:
		s.bag.append(Gems.make(s.rng, Gems.SETS.keys()[i % 8], 1 + s.rng.randi() % 6, 3, Gems.roll_rarity(s.rng), 3 * (i % 3)))
	s.bag.append(Gems.make(s.rng, "", 4, 6, 4))
	var all := s.bag.duplicate()
	var power: Array = s.team.map(func(i: int) -> float: return s.hero_power(i))
	var gain := s.form_up(s.team)
	check(gain > 0.3 and s.can_undo(), "lập bộ cả đội mạnh lên %.0f%%" % (gain * 100.0))
	var held: Array = s.bag.duplicate()
	for i in s.team:
		held.append_array(s.heroes[i].gems)
		check(s.heroes[i].gems.all(func(gem: Dictionary) -> bool: return not gem.is_empty() and not Gems.is_wild(gem)), "ai cũng đủ 6 viên, không ai mặc viên chưa định bộ")
		check(Gems.working(s.heroes[i].gems).count(true) >= 4, "phần lớn các viên góp vào bộ: %s" % [Gems.sets_of(s.heroes[i].gems)])
		for at in 6:
			check(int(s.heroes[i].gems[at].slot) == at + 1, "viên nào vào đúng ô nấy")
	check(held.size() == all.size() and all.all(func(gem: Dictionary) -> bool: return held.filter(func(other: Dictionary) -> bool: return is_same(gem, other)).size() == 1), "không mất và không nhân đôi viên nào")
	check(s.form_up([s.team[0]]) >= 0.0, "lập lại cho một người thì không yếu đi")
	var better := s.team.map(func(i: int) -> float: return s.hero_power(i))
	for i in s.team.size():
		check(better[i] > power[i], "người thứ %d mạnh hơn" % i)
	# Taking it back, with a gem arriving in between.
	var t := State.new()
	t.rng.seed = 3
	t.settings.auto_equip = false
	var first := _plain("son", 1, 1, 0)
	t.heroes[0].gems[0] = first
	t.bag.assign([_plain("cong", 1), _plain("cong", 2)])
	t.form_up(t.team)
	check(t.can_undo() and t.bag.size() < 2, "có thay đổi")
	t.gain_gem(_plain("ho", 3))
	t.undo_form()
	check(is_same(t.heroes[0].gems[0], first) and t.heroes[0].gems[1].is_empty() and t.bag.size() == 3 and not t.can_undo(), "hoàn tác thì về như cũ, viên mới nhặt vẫn còn")
	t.form_up(t.team)
	t.unequip(t.team.filter(func(i: int) -> bool: return not t.heroes[i].gems[0].is_empty())[0], 1)
	check(not t.can_undo(), "tự tay đổi ngọc rồi thì thôi hoàn tác")
	check(State.new().form_up([0, 1, 2]) == 0.0, "không có ngọc thì không đổi gì")


func _test_gem_merge() -> void:
	var s := State.new()
	s.rng.seed = 5
	s.settings.auto_equip = false
	var three := [_plain("cong", 4, 3, 0, "crit"), _plain("cong", 4, 3, 0, "crit"), _plain("cong", 4, 3, 6, "crit")]
	s.bag.assign(three)
	check(s.merge([three[0], three[1]]).is_empty() and s.bag.size() == 3, "thiếu một viên thì không ghép")
	var made := s.merge(three)
	check(made.suit == "cong" and int(made.slot) == 4 and made.main == "crit" and int(made.star) == 3 and int(made.rarity) == 1 and int(made.plus) == 0 and made.subs.size() == 1, "ba viên giống nhau thì giữ bộ, ô và chỉ số chính: %s" % made)
	check(s.bag.size() == 1 and is_same(s.bag[0], made) and s.dust == roundi(21 * 3 * 0.8), "trả lại 80% Linh Sa: %d" % s.dust)
	check(s.merge([made, made, made]).is_empty(), "một viên không ghép với chính nó")
	for other: Dictionary in [_plain("cong", 4, 2, 0, "crit"), made, _plain("", 4, 3, 0, "crit")]:
		check(not Gems.can_merge([_plain("cong", 4, 3), _plain("cong", 4, 3), other]), "khác sao, khác phẩm hay chưa định bộ thì không ghép được")
	check(not Gems.can_merge(range(3).map(func(_i: int) -> Dictionary: return Gems.make(s.rng, "cong", 1, 3, 4))), "phẩm Thiên thì không ghép nữa")
	for i in 60:
		var mixed := [_plain("cong", 2, 3, 0, "haste"), _plain("sat", 4, 3, 0, "crit"), _plain("cong", 5, 3, 0)]
		var gem := Gems.merged(s.rng, mixed)
		check_quiet(gem.main in Gems.MAINS[gem.slot - 1] and int(gem.slot) in [2, 4, 5] and gem.suit in ["cong", "sat"] and mixed.any(func(part: Dictionary) -> bool: return part.slot == gem.slot and part.main == gem.main), "ô và chỉ số chính đi cùng nhau: %s" % gem)
	# Suggestions share as much as possible.
	s.bag.assign([_plain("cong", 1, 3, 0), _plain("sat", 2, 3, 0, "hp_pct"), _plain("ho", 3, 3, 0), _plain("son", 4, 3, 0, "hp_pct"), _plain("son", 4, 3, 0, "hp_pct"), _plain("son", 4, 3, 0, "hp_pct")])
	for i in s.team:
		_dress(s, i, 6, 4, 12)
	var pick := s.suggest_merge()
	check(pick.size() == 3 and pick.all(func(gem: Dictionary) -> bool: return gem.suit == "son"), "chọn giúp ba viên giống nhau nhất")
	s.bag.resize(2)
	check(s.suggest_merge().is_empty(), "không đủ ba viên thì thôi")
	# By itself: same set only, never enhanced gems, and chains upward.
	s.bag.clear()
	s.settings.auto_merge = [true, true, false, false]
	for i in 9:
		s.gain_gem(_plain("sat", 1 + i % 6, 2, 0))
	check(s.bag.size() == 1 and int(s.bag[0].rarity) == 2 and s.bag[0].suit == "sat", "chín viên Phàm cùng bộ thành một viên Bảo: %s" % [s.bag.map(func(gem: Dictionary) -> int: return int(gem.rarity))])
	s.bag.clear()
	for kind: String in ["sat", "sat", "cong"]:
		s.gain_gem(_plain(kind, 1, 2, 0))
	s.gain_gem(_plain("sat", 1, 2, 3))
	check(s.bag.size() == 4, "khác bộ hoặc đã cường hóa thì không tự ghép")


func _test_gem_scrap() -> void:
	var s := State.new()
	s.settings.auto_equip = false
	for i in s.team:
		_dress(s, i, 6, 4, 12)
	s.best_depth = Data.depth(41, 1)
	check(not s.settings.auto_scrap and s.spare_gems().is_empty(), "chơi mới thì không tự tán")
	var kept := _plain("cong", 1, 1, 0)
	s.bag.append(kept)
	s.settings.auto_scrap = true
	s.gain_gem(_plain("cong", 1, 1, 0))
	check(s.bag.size() == 1 and is_same(s.bag[0], kept) and s.dust == 1, "viên mới thừa thì tán ngay, viên có sẵn không đụng tới")
	s.gain_gem(_plain("cong", 1, 2, 0))
	s.gain_gem(Gems.make(s.rng, "cong", 1, 1, 1))
	check(s.bag.size() == 3, "đủ sao hoặc đủ phẩm thì giữ")
	var stars: Array = []
	for i in 6:
		stars.append(int(s.settings.scrap_star))
		s.turn_scrap_star()
	check(stars == [2, 3, 4, 5, State.SCRAP_ALL, 2], "chọn được tới sao mới nhất, rồi mọi sao: %s" % [stars])
	for rarity in 5:
		check(int(s.settings.scrap_rarity) == rarity % 4, "phẩm Thiên không bao giờ nằm trong mức tán")
		s.turn_scrap_rarity()
	s.settings.scrap_star = State.SCRAP_ALL
	s.settings.scrap_rarity = 2
	s.heroes[1].gems[0] = {}
	check(s.spare_gems().size() < 3 or s.bag.all(func(gem: Dictionary) -> bool: return not s.is_useful(gem)), "viên giúp đội mạnh hơn thì được giữ")
	_dress(s, 1, 6, 4, 12)
	s.bag.append(Gems.make(s.rng, "", 1, 1, 0))
	check(s.spare_gems().size() == 3 and s.scrap(s.spare_gems()) > 0 and s.bag.size() == 1 and Gems.is_wild(s.bag[0]), "tán hết ngọc thừa, chừa viên chưa định bộ")
	check(s.scrap([kept]) == 0, "viên không còn trong túi thì bỏ qua")
	s.report_scrapped()
	var said: Array[String] = []
	s.notice.connect(func(text: String) -> void: said.append(text))
	s.gain_gem(_plain("cong", 1, 1, 0))
	s.report_scrapped()
	s.report_scrapped()
	check(said == [Loc.t("NOTICE_AUTO_SCRAPPED") % [1, "1"]], "mỗi hộp báo một lần: %s" % [said])
	s.reset()
	check(not s.settings.auto_scrap, "chơi lại từ đầu thì tắt tự tán")


func _test_gem_tower() -> void:
	var s := State.new()
	s.rng.seed = 9
	var gem := Gems.make(s.rng, "", 4, 6, 4)
	s.gain_gem(gem)
	check(s.bag.size() == 1 and s.best_target(gem) == -1 and s.best_fit(gem) == -1, "viên chưa định bộ nằm chờ trong túi, không ai tự mặc")
	s.equip_from_bag(0, 0)
	check(s.bag.size() == 1 and s.heroes[0].gems[3].is_empty(), "chưa chọn bộ thì không mặc được")
	s.choose_set(gem, "khongco")
	check(Gems.is_wild(gem), "bộ lạ thì bỏ qua")
	s.choose_set(gem, "hoan")
	s.choose_set(gem, "cong")
	check(gem.suit == "hoan", "chọn một lần là xong")
	s.equip_from_bag(0, 0)
	check(is_same(s.heroes[0].gems[3], gem), "chọn rồi thì mặc được")


func _test_gem_save() -> void:
	var s := State.new()
	s.rng.seed = 5
	s.save_path = "user://save_gem_test.json"
	_dress(s, 0, 3, 2, 7)
	s.bag.assign([Gems.make(s.rng, "the", 2, 4, 1, 4), Gems.make(s.rng, "", 6, 6, 4)])
	s.dust = 321
	s.settings.auto_merge = [true, false, true, true]
	s.settings.scrap_star = 4
	s.settings.scrap_rarity = 2
	s.settings.auto_raise = true
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(_same_gems(back.heroes[0].gems, s.heroes[0].gems) and back.heroes[1].gems == Gems.empty() and _same_gems(back.bag, s.bag), "ngọc lưu rồi mở lại y nguyên")
	check(back.dust == 321 and back.settings.auto_merge == [true, false, true, true] and back.settings.scrap_star == 4 and back.settings.scrap_rarity == 2 and back.settings.auto_raise, "Linh Sa và cài đặt cũng vậy")
	check(not FileAccess.file_exists(s.save_path + ".v2"), "bản lưu mới thì không cần bản sao cũ")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(s.save_path))
	data.heroes[0].gems[2] = {"slot": 3, "suit": "la"}
	data.heroes[0].gems[3] = 5
	data.heroes[2].gems = "hỏng"
	data.bag.append({"slot": 99})
	data.dust = -50
	data.settings.scrap_star = 99
	_write(s.save_path, data)
	back.load_game()
	check(back.heroes[0].gems[2].is_empty() and back.heroes[0].gems[3].is_empty() and not back.heroes[0].gems[0].is_empty() and back.heroes[2].gems == Gems.empty() and back.bag.size() == 2 and back.dust == 0 and back.settings.scrap_star == State.SCRAP_ALL, "file sửa bậy thì chỉ mất viên hỏng")
	DirAccess.remove_absolute(s.save_path)


## Saves from before gems: gear turns into gems already in place, the rest into dust.
func _test_old_gear() -> void:
	var s := State.new()
	s.rng.seed = 5
	s.save_path = "user://save_old_gear_test.json"
	s.best_depth = 230
	var data := s.to_dict().duplicate(true)
	data.version = 2
	data.erase("dust")
	for hero: Dictionary in data.heroes:
		hero.erase("gems")
		hero.equip = {}
	# Tier 10 (counted from 0: 9) Heaven weapon at +3, tier 9 Rare armor at +0, no charm.
	data.heroes[1].equip = {
		"weapon": {"slot": "weapon", "rarity": 4, "ilvl": 9 * 25 - 1 + 15, "tier": 9, "affixes": [{"stat": "gold", "value": 9.0}]},
		"armor": {"slot": "armor", "rarity": 2, "ilvl": 8 * 25 - 1, "tier": 8, "affixes": []},
	}
	data.bag = [{"slot": "weapon", "rarity": 3, "ilvl": 9 * 25 - 1, "tier": 9, "affixes": []}, {"slot": "charm", "rarity": 0, "ilvl": 0, "affixes": []}]
	data.irons = [3, 0, 2]
	data.settings.auto_sell = 5
	data.settings.auto_merge = [true, true, true, true]
	data.settings.auto_refine = true
	_write(s.save_path, data)
	DirAccess.remove_absolute(s.save_path + ".v2")
	var t := State.new()
	t.save_path = s.save_path
	t.load_game()
	var gems: Array = t.heroes[1].gems
	check(gems[0].suit == "cong" and int(gems[0].star) == 5 and int(gems[0].rarity) == 4 and int(gems[0].plus) == 9 and gems[0].main == "atk_pct", "pháp khí Thiên bậc 10 +3 thành viên Thiên 5 sao +9 ở ô 1: %s" % gems[0])
	check(int(gems[3].rarity) == 3 and int(gems[3].slot) == 4 and gems[3].main == "crit", "và một viên Địa ở ô 4")
	check(int(gems[2].rarity) == 2 and int(gems[2].plus) == 6 and int(gems[4].rarity) == 1 and gems[1].is_empty() and gems[5].is_empty(), "đạo bào thành ô 3 và 5, chưa có ngọc bội thì ô 2 và 6 trống")
	check(t.heroes[0].gems == Gems.empty() and t.bag.is_empty() and t.dust == 5 * 7 + 1 + 3 * 1 + 2 * 2, "đồ trong túi và Tinh Thiết thành Linh Sa: %d" % t.dust)
	check(not t.settings.auto_scrap and not t.settings.auto_raise and t.settings.auto_merge == [true, true, true, true], "tự bán theo bậc cũ thì tắt")
	check(not FileAccess.file_exists(s.save_path + ".v2"), "mới xem thì chưa cần bản sao")
	t.save()
	check(FileAccess.file_exists(s.save_path + ".v2") and JSON.parse_string(FileAccess.get_file_as_string(s.save_path + ".v2")).heroes[1].has("equip"), "lưu đè thì giữ một bản sao của bản lưu cũ")
	t.save()
	var again := State.new()
	again.save_path = s.save_path
	again.load_game()
	check(_same_gems(again.heroes[1].gems, t.heroes[1].gems) and again.dust == t.dust, "lưu lại rồi thì không đổi lần nữa")
	# Saves of the first gem version knew four rarities, the highest one numbered 3. Every line stays.
	var three: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(s.save_path))
	three.version = 3
	var best := Gems.make(t.rng, "cong", 1, 5, 4, 3)
	three.heroes[1].gems[0] = best.merged({"rarity": 3}, true)
	three.bag = [Gems.make(t.rng, "ho", 2, 5, 3).merged({"rarity": 2}, true), Gems.make(t.rng, "ho", 2, 5, 1).merged({"rarity": 0}, true)]
	three.settings.auto_merge = [true, false, true]
	_write(s.save_path, three)
	again.load_game()
	check(int(again.heroes[1].gems[0].rarity) == 4 and _same_gems(again.heroes[1].gems[0].subs, best.subs), "viên Thiên của bản 4 phẩm vẫn là Thiên, đủ dòng phụ")
	check(int(again.bag[0].rarity) == 2 and again.bag[0].subs.size() == 3 and int(again.bag[1].rarity) == 0 and again.bag[1].subs.size() == 1, "viên khác giữ tên phẩm và mọi dòng phụ đã có")
	check(again.settings.auto_merge == [true, false, true, false], "công tắc tự ghép của phẩm mới tắt sẵn")
	again.save()
	again.load_game()
	check(int(again.heroes[1].gems[0].rarity) == 4 and int(again.bag[0].rarity) == 2, "lưu lại rồi thì không đổi lần nữa")
	# A full old set comes out as a complete formation, whoever wore it.
	for i in Data.HEROES.size():
		var six := Gems.empty()
		for slot: String in Gems.OLD_SLOTS:
			for gem in Gems.from_gear(t.rng, Data.HEROES[i].id, slot, {"slot": slot, "rarity": 4, "ilvl": 299, "tier": 11}):
				six[gem.slot - 1] = gem
		check(Gems.working(six).all(func(on: bool) -> bool: return on) and six.all(func(gem: Dictionary) -> bool: return int(gem.star) == 6 and int(gem.plus) == 11), "%s mặc đủ đồ cũ thì ra đủ bộ" % Data.HEROES[i].id)
	DirAccess.remove_absolute(s.save_path)
	DirAccess.remove_absolute(s.save_path + ".v2")


## The three sets that act in battle.
func _test_gem_battle() -> void:
	# Guardian: a shield at the start of every wave, for as long as it lasts.
	var s := State.new()
	s.rng.seed = 5
	s.settings.auto_equip = false
	for slot in 2:
		s.heroes[0].gems[slot] = _plain("ho", slot + 1)
	var sim := Sim.new(s)
	sim._spawn_wave()
	var tank := sim.heroes[0]
	check(is_equal_approx(tank.shield, tank.max_hp * 0.2) and sim.heroes[1].shield == 0.0, "Hộ Thể: vào đợt quái có khiên 20% máu")
	for slot in [2, 3]:
		s.heroes[0].gems[slot] = _plain("ho", slot + 1)
	sim.refresh_stats()
	sim._spawn_wave()
	check(is_equal_approx(tank.shield, tank.max_hp * 0.4), "hai bộ Hộ Thể thì khiên 40% máu")
	for slot in [2, 3]:
		s.heroes[0].gems[slot] = {}
	sim.refresh_stats()
	tank.shield = 1.0
	sim._spawn_wave()
	check(is_equal_approx(tank.shield, tank.max_hp * 0.2), "đợt sau có lại")
	tank.shield = tank.max_hp
	sim._spawn_wave()
	check(is_equal_approx(tank.shield, tank.max_hp), "khiên đang dày hơn thì giữ nguyên")

	# Momentum: 2% per basic hit on the same target, up to 12%, gone on a new target.
	s = State.new()
	s.settings.auto_equip = false
	for slot in 2:
		s.heroes[1].gems[slot] = _plain("the", slot + 1)
	sim = _arena({"slime": 500.0, "soi": 520.0}, s)
	var archer := sim.heroes[1]
	var one := sim.enemies[0]
	var two := sim.enemies[1]
	for foe in [one, two]:
		foe.max_hp = 1e9
		foe.hp = 1e9
	var plain := sim._bonus(archer, one)
	var steps: Array = []
	for i in 8:
		sim._on_basic(archer, one, 1.0)
		steps.append(roundi((sim._bonus(archer, one) / plain - 1.0) * 100.0))
	check(steps == [2, 4, 6, 8, 10, 12, 12, 12], "Tích Thế: mỗi đòn +2%%, tối đa +12%%: %s" % [steps])
	check(is_equal_approx(sim._bonus(archer, two), plain), "mục tiêu khác thì không được cộng")
	sim._on_basic(archer, two, 1.0)
	check(is_equal_approx(sim._bonus(archer, one), plain) and is_equal_approx(sim._bonus(archer, two), plain * 1.02), "đổi mục tiêu thì tính lại")
	check(is_equal_approx(sim._bonus(sim.heroes[0], one), plain), "người không mặc bộ thì không có gì")

	# Echo: about half the casts come back at once, never twice in a row.
	s = State.new()
	s.rng.seed = 21
	s.settings.auto_equip = false
	for slot in 4:
		s.heroes[1].gems[slot] = _plain("hoan", slot + 1)
	sim = _arena({"slime": 400.0}, s)
	sim.enemies[0].max_hp = 1e12
	sim.enemies[0].hp = 1e12
	archer = sim.heroes[1]
	var rings := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void: rings[0] += int(kind == "echo"))
	var fresh := 0
	var again := false
	for i in 400:
		sim._cast(archer, sim.enemies, 0)
		check_quiet(not (again and archer.waits[0] == 0.0), "không nối tiếp hai lần")
		fresh += int(not again)
		again = archer.waits[0] == 0.0
	check(absf(100.0 * rings[0] / fresh - 50.0) < 9.0, "Liên Hoàn: %d%% số lần dùng được hồi ngay" % (100 * rings[0] / fresh))

	# The body cultivator has no cooldowns: his moves go off twice instead.
	s = State.new()
	s.rng.seed = 3
	s.settings.auto_equip = false
	s.team.assign([5])
	for slot in 4:
		s.heroes[5].gems[slot] = _plain("hoan", slot + 1)
	sim = _arena({"slime": 380.0}, s)
	var foe := sim.enemies[0]
	foe.max_hp = 1e12
	foe.hp = 1e12
	var blows := [0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void: blows[0] += int(kind == "skill" and info.id == "quyen"))
	for i in 400:
		foe.x = 380.0
		sim._crush(sim.heroes[0], foe)
	check(blows[0] > 460 and blows[0] < 545, "Thiết Cốt: khoảng một phần tư số chiêu tung hai lần (%d/400)" % blows[0])

	# Without any gems nothing changes.
	s = State.new()
	check(s.battle_mods(1).echo == 0.0 and s.battle_mods(1).ward == 0.0 and s.battle_mods(1).press == 0.0 and s.battle_mods(1).guard == float(s.hero_mods(1).get("guard", 0.0)), "không mặc ngọc thì không có hiệu ứng")


func _test_auto_train() -> void:
	var s := State.new()
	check(not s.settings.auto_train, "chơi mới thì tự luyện tắt sẵn")
	s.gold = 1e6
	s.auto_train()
	check(s.gold == s.purse() and s.heroes.all(func(h: Dictionary) -> bool: return int(h.train) == 0), "đang tắt thì không tiêu gì")
	s.settings.auto_train = true
	s.heroes[s.team[0]].train = 12
	s.heroes[s.team[1]].train = 10
	s.heroes[s.team[2]].train = 11
	s.gold = Data.train_cost(10) + Data.train_cost(11) * 0.5
	s.auto_train()
	check(int(s.heroes[s.team[1]].train) == 11 and is_equal_approx(s.gold, Data.train_cost(11) * 0.5), "luyện người thấp nhất, thiếu thì để dành")
	s.gold = 1e6
	s.auto_train()
	var ranks := s.team.map(func(i: int) -> int: return int(s.heroes[i].train))
	check(ranks.max() - ranks.min() <= 1 and s.gold >= 0.0 and s.gold < Data.train_cost(ranks.min()), "tiêu hết phần đủ luyện, cả đội lên đều: %s" % [ranks])
	check(s.bench().all(func(i: int) -> bool: return int(s.heroes[i].train) == 0), "người đang nghỉ thì không luyện")
	for i in s.team:
		s.heroes[i].train = Data.MAX_TRAIN
	s.gold = 1e30
	s.auto_train()
	check(s.gold == s.purse(), "cả đội đã tối đa thì dừng")
	s.save_path = "user://save_autotrain_test.json"
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.settings.auto_train, "nhớ lựa chọn tự luyện")
	var data := s.to_dict().duplicate(true)
	data.settings.erase("auto_train")
	_write(s.save_path, data)
	var old := State.new()
	old.save_path = s.save_path
	old.load_game()
	check(not old.settings.auto_train, "bản lưu cũ thì tự luyện tắt")
	DirAccess.remove_absolute(s.save_path)


## Training ranks and spirit stones stop at the maximum, no number overflows into negatives.
func _test_limits() -> void:
	check(Data.MAX_TRAIN == 250, "bậc luyện cao nhất là 250")
	for rank in range(1, Data.MAX_TRAIN):
		check_quiet(Data.train_cost(rank) > Data.train_cost(rank - 1), "Bậc luyện sau luôn đắt hơn (%d)" % rank)
	check(Data.train_cost(Data.MAX_TRAIN + 500) == Data.train_cost(Data.MAX_TRAIN - 1), "giá luyện không vượt bậc cuối")
	check(Data.train_cost(0) == 25.0 and Data.train_cost(1) == 30.0 and Data.train_cost(221) < Data.train_cost(222), "giá luyện giữ nguyên, qua bậc 222 vẫn tăng")
	check(is_finite(Data.max_gold()) and Data.max_gold() == Data.PURSE_TRAINS * Data.train_cost(Data.MAX_TRAIN - 1), "túi lớn nhất chứa đúng %d lần luyện đắt nhất" % int(Data.PURSE_TRAINS))
	for rank in range(0, Data.MAX_TRAIN + 1):
		check_quiet(Data.purse(rank) >= Data.PURSE_TRAINS * Data.train_cost(rank) and Data.purse(rank) <= Data.max_gold(), "Túi luôn chứa đủ %d lần luyện ở bậc %d" % [int(Data.PURSE_TRAINS), rank])
		check_quiet(rank == 0 or Data.purse(rank) >= Data.purse(rank - 1), "Bậc luyện cao hơn thì túi không nhỏ đi (%d)" % rank)
	check(Data.purse(0) == Data.purse(Data.PURSE_FLOOR) and Data.purse(Data.PURSE_FLOOR + 1) > Data.purse(Data.PURSE_FLOOR), "mới chơi thì túi tính như bậc %d" % Data.PURSE_FLOOR)
	var shown := {0.0: "0", 999.0: "999", 1500.0: "1.5K", 2.5e6: "2.5M", 3.5e9: "3.5B", 4.5e12: "4.5T", 5.5e15: "5.5aa", 6.5e18: "6.5ab", 7.5e90: "7.5az", 8.5e93: "8.5ba"}
	for value: float in shown:
		check(Data.fmt(value) == shown[value], "%s hiện là %s, được %s" % [value, shown[value], Data.fmt(value)])
	check(Data.fmt(Data.max_gold()).length() <= 7, "linh thạch tối đa vẫn hiện gọn: %s" % Data.fmt(Data.max_gold()))
	var s := State.new()
	s.settings.auto_equip = false
	# The purse grows with the highest training rank, benched heroes included; surplus spirit stones are discarded.
	var said: Array[String] = []
	s.notice.connect(func(text: String) -> void: said.append(text))
	check(is_equal_approx(s.add_gold(100.0), 100.0 * Data.stone_flow(1)) and said.is_empty(), "túi còn chỗ thì nhận đủ và không báo gì")
	check(Data.stone_flow(1) < Data.stone_flow(2) and Data.stone_flow(2) == Data.stone_flow(6), "từ màn 2 linh thạch vào nhiều hơn, bù cho dòng phụ cũ")
	s.gold = INF
	check(s.gold == Data.purse(0) and s.purse() == Data.purse(0), "chưa luyện thì túi ở mức thấp nhất")
	check(s.add_gold(1e6) == 0.0 and s.gold == s.purse() and said.is_empty(), "đầy rồi thì không nhận thêm")
	s.heroes[s.bench()[0]].train = 100
	check(s.purse() == Data.PURSE_TRAINS * Data.train_cost(100), "túi tính theo người luyện cao nhất, kể cả người đang nghỉ")
	s.gold = 0.0
	check(is_equal_approx(s.add_gold(s.purse() * 3.0), s.purse()) and s.gold == s.purse(), "nhặt quá túi thì chỉ nhận phần còn chứa được")
	check(said == [Loc.t("NOTICE_PURSE_FULL") % Data.fmt(s.purse())], "túi vừa đầy thì báo đúng một lần: %s" % [said])
	var trained := 0
	while s.train(s.bench()[0]):
		trained += 1
	check(trained >= 3 and trained <= int(Data.PURSE_TRAINS), "một túi đầy chỉ đủ luyện vài bậc cho người cao nhất: %d" % trained)
	# The whole team at equal rank: idling to fill the purse and then training all at once only adds a few ranks.
	for hero in s.heroes:
		hero.train = 120
	s.gold = INF
	var spree := 0
	while s.train(s.team[spree % s.team.size()]):
		spree += 1
	check(spree >= 3 and spree <= int(Data.PURSE_TRAINS), "đầy túi chỉ đủ luyện dồn %d lần cho cả đội" % spree)
	s.heroes[0].train = Data.MAX_TRAIN - 1
	s.gold = INF
	check(s.gold == Data.max_gold(), "linh thạch dừng ở mức tối đa")
	check(s.train(0) and int(s.heroes[0].train) == Data.MAX_TRAIN and s.gold == Data.max_gold() - Data.train_cost(Data.MAX_TRAIN - 1), "đủ linh thạch để luyện tới bậc cuối")
	s.gold = INF
	check(not s.train(0) and int(s.heroes[0].train) == Data.MAX_TRAIN and s.gold == Data.max_gold(), "bậc cuối thì không luyện nữa, không đổi linh thạch")
	# Saving and reloading doesn't lose spirit stones when the purse is full.
	s.save_path = "user://save_limits_test.json"
	s.heroes[0].train = Data.MAX_TRAIN - 1
	s.save()
	var full := State.new()
	full.save_path = s.save_path
	full.load_game()
	# A very large number written to file and read back may differ in the last digit.
	check(is_equal_approx(full.gold, Data.max_gold()) and full.gold <= Data.max_gold() and full.train(0), "nạp lại lúc đầy linh thạch vẫn đủ luyện bậc cuối")
	# A save file with numbers beyond the limits.
	var data := s.to_dict()
	data.gold = 5e90
	data.heroes[0].train = 5000
	_write(s.save_path, data)
	var loaded := State.new()
	loaded.save_path = s.save_path
	loaded.load_game()
	check(loaded.gold == Data.max_gold() and int(loaded.heroes[0].train) == Data.MAX_TRAIN, "file lưu vượt mức được đưa về tối đa")
	# An old save with more spirit stones than the purse holds: keep only what fits.
	data.gold = 5e90
	for hero: Dictionary in data.heroes:
		hero.train = 40
	_write(s.save_path, data)
	loaded.load_game()
	check(loaded.gold == Data.purse(40), "bản lưu cũ dư linh thạch thì chỉ giữ phần vừa túi")
	DirAccess.remove_absolute(s.save_path)


func _test_save() -> void:
	var s := State.new()
	s.save_path = "user://sim_test_save.json"
	s.gold = 1234.0
	s.heroes[2].level = 7
	s.heroes[0].gems[1] = Gems.make(s.rng, "son", 2, 1, 2, 4)
	s.bag.append(Gems.make(s.rng, "ho", 3, 2, 1))
	s.best_depth = 7
	s.night = 2
	s.stage = 3
	s.save()
	var loaded := State.new()
	loaded.save_path = s.save_path
	loaded.load_game()
	check(loaded.gold == 1234.0 and int(loaded.heroes[2].level) == 7, "nạp vàng và cấp")
	check(is_equal_approx(loaded.hero_stats(0).atk, s.hero_stats(0).atk), "nạp ngọc đang mặc")
	check(loaded.bag.size() == 1 and loaded.current_depth() == 7, "nạp túi và chặng")
	var data := s.to_dict()
	data.time = Time.get_unix_time_from_system() - 7200.0
	var file := FileAccess.open(s.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var reward := loaded.load_game()
	check(absf(float(reward.get("hours", 0.0)) - 2.0) < 0.01 and loaded.gold > 1234.0, "thưởng vắng mặt")
	file = FileAccess.open(s.save_path, FileAccess.WRITE)
	file.store_string("{hỏng")
	file.close()
	check(State.new().gold == 0.0 and loaded.load_game().is_empty(), "file hỏng không làm sập")
	DirAccess.remove_absolute(s.save_path + ".bad")
	# Old save: night 2 stage 4 (10 stages per night) = difficulty 13 = what is now scene 1-3 stage 4.
	data = s.to_dict()
	data.merge({"version": 1, "night": 2, "stage": 4, "best_depth": 13}, true)
	file = FileAccess.open(s.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	loaded = State.new()
	loaded.save_path = s.save_path
	loaded.load_game()
	check(loaded.night == 3 and loaded.stage == 4 and loaded.best_depth == 13, "chuyển bản lưu cũ")
	DirAccess.remove_absolute(s.save_path)
	DirAccess.remove_absolute(s.save_path + ".v2")


func _test_stages() -> void:
	var s := State.new()
	check(not s.go_to(2) and not s.go_to(0), "cảnh chưa mở")
	s.stage = Data.STAGES_PER_NIGHT
	s.on_stage_cleared()
	check(s.night == 2 and s.stage == 1, "qua cảnh 1-2")
	s.stage = 4
	check(s.go_to(1) and s.stage == 1, "quay lại cảnh cũ thì vào từ chặng 1")
	s.stage = Data.STAGES_PER_NIGHT
	check(s.go_to(1) and s.stage == 1, "bấm lại cảnh đang chơi cũng về chặng 1")
	s.stage = Data.STAGES_PER_NIGHT
	s.settings.auto_advance = false
	s.on_stage_cleared()
	check(s.night == 1 and s.stage == 1, "tắt tự qua chặng thì lặp lại cả cảnh")
	s.settings.auto_advance = true
	s.night = 1
	s.stage = 3
	s.on_party_wiped()
	check(s.night == 1 and s.stage == 1, "thua cảnh 1-1 thì chơi lại 1-1")
	s.best_depth = 13
	s.settings.auto_advance = true
	s.go_to(3)
	s.stage = 4
	s.on_party_wiped()
	check(s.night == 2 and s.stage == 1 and not s.settings.auto_advance, "thua cảnh 1-3 thì lùi về 1-2 và lặp")
	for i in Data.STAGES_PER_NIGHT:
		s.on_stage_cleared()
	check(s.night == 2 and s.stage == 1 and not s.settings.auto_advance, "thắng vẫn lặp 1-2")
	s.go_to(1)
	check(not s.settings.auto_advance, "chọn cảnh thấp hơn không đổi cài đặt")
	s.go_to(2)
	check(s.settings.auto_advance, "tự lên cảnh cao hơn thì bật lại tự lên cảnh")
	s.night = 10
	s.stage = Data.STAGES_PER_NIGHT
	s.on_stage_cleared()
	check(Data.scene_label(s.night) == "2-1", "hết 1-10 thì sang 2-1")


func _test_chapters() -> void:
	var labels := {1: "1-1", 10: "1-10", 11: "2-1", 12: "2-2", 20: "2-10", 21: "3-1"}
	for night: int in labels:
		check(Data.scene_label(night) == labels[night], "cảnh thứ %d là %s" % [night, labels[night]])
	check(Data.is_day(1) and Data.is_day(10) and not Data.is_day(11) and not Data.is_day(20), "màn 1 buổi sáng, màn 2 buổi tối")
	for night in range(1, 81):
		var kind := Data.boss_kind(night)
		var skills := Data.boss_skills(night)
		check(Data.ENEMIES[kind].get("giant", false) == (night % 10 == 0), "chỉ cảnh thứ 10 có đại trùm: %d" % night)
		if night % 10 != 0:
			check(skills == [Data.ENEMIES[kind].skill], "trùm cảnh %d có một kỹ năng" % night)
			continue
		# Great bosses from the desert on only use the skills of the bosses in their own chapter.
		for before in range(night - 9 if Data.theme(night) >= Data.Land.DESERT else 1, night):
			check(Data.boss_skills(before).all(func(id: String) -> bool: return id in skills), "đại trùm %d biết kỹ năng của trùm cảnh %d" % [night, before])
	check(Data.boss_skills(10).size() == 5 and Data.boss_skills(20).size() == 8, "đại trùm màn 1 có 5 kỹ năng, màn 2 có 8")
	check(Data.boss_skills(30).size() == 5 and Data.boss_skills(40).size() == 5 and Data.boss_skills(50).size() == 5 and Data.boss_skills(60).size() == 5 and Data.boss_skills(70).size() == 28, "đại trùm màn 3, 4, 5, 6 có 5 kỹ năng, màn 7 có 28")
	for id: String in Data.BOSS_SKILLS:
		check(id in Data.boss_skills(70) or id in RAGES or id in MASTER_SKILLS, "kỹ năng %s có trùm dùng" % id)


## Every boss of the main road fights in stages, and so do those of the tower; secret realms keep plain bosses.
func _test_stage_plans() -> void:
	var ids := func(night: int) -> Array: return Data.boss_acts(night).map(func(act: Dictionary) -> String: return act.id)
	check(range(1, 11).map(ids) == [["phanthan"], ["huyetnguyet"], ["huyetken"], ["lotxac"], ["xungtran", "xungtran"], ["phanthan", "cuongno"], ["huyetnguyet", "cuongno"], ["huyetken", "cuongno"], ["cuongno", "lotxac"], ["matranh", "hienhinh"]], "giai đoạn của mười trùm màn 1: %s" % [range(1, 11).map(ids)])
	check([1, 6, 9, 10, 11, 14, 17].map(Data.boss_meeting) == [1, 2, 2, 1, 1, 2, 3], "đếm đúng lần gặp trùm")
	check(range(11, 21).map(ids) == [["chienky"], ["tamphu"], ["oanniem"], ["cuongno", "chienky"], ["tamphu", "cuongno"], ["oanniem", "cuongno"], ["cuongno", "chienky"], ["tamphu", "cuongno"], ["oanniem", "cuongno"], ["quymon", "quyanh"]], "giai đoạn của mười trùm màn 2: %s" % [range(11, 21).map(ids)])
	check(range(21, 31).map(ids) == [["docbao"], ["vogiap"], ["khaihoa"], ["bonhao", "bonhao"], ["nuot"], ["docbao", "cuongno"], ["vogiap", "cuongno"], ["khaihoa", "cuongno"], ["bonhao", "bonhao", "cuongno"], ["satlong", "longcot"]], "giai đoạn của mười trùm màn 3: %s" % [range(21, 31).map(ids)])
	check(Data.boss_acts(18).map(func(act: Dictionary) -> float: return act.at) == [65.0, 35.0] and Data.boss_acts(15).map(func(act: Dictionary) -> float: return act.at) == [50.0, 20.0], "gặp lần thứ ba thì mốc đến sớm hơn")
	check(range(31, 41).map(ids) == [["lienhoan"], ["songkiem"], ["tichloi"], ["battrao"], ["tatden"], ["lienhoan", "cuongno"], ["songkiem", "cuongno"], ["tichloi", "cuongno"], ["battrao", "cuongno"], ["songthan", "phanthe"]], "giai đoạn của mười trùm màn 4: %s" % [range(31, 41).map(ids)])
	check(range(41, 51).map(ids) == [["camre", "camre"], ["nammoc"], ["khovinh"], ["liepan"], ["songtru", "songtru"], ["camre", "camre", "cuongno"], ["cuongno", "nammoc"], ["khovinh", "cuongno"], ["liepan", "cuongno"], ["ketqua", "khomoc"]], "giai đoạn của mười trùm màn 5: %s" % [range(41, 51).map(ids)])
	check(range(51, 61).map(ids) == [["doanvi", "doanvi"], ["toibinh", "toibinh"], ["hoadiem"], ["phanno"], ["lolo"], ["cuongno", "doanvi", "doanvi"], ["toibinh", "toibinh", "cuongno"], ["hoadiem", "cuongno"], ["phanno", "cuongno"], ["longphi", "nghichlan", "longhon"]], "giai đoạn của mười trùm màn 6: %s" % [range(51, 61).map(ids)])
	check(range(1, 61).all(func(night: int) -> bool: return Data.BOSS_STAGES.has(Data.boss_kind(night))) and Data.BOSS_STAGES.size() == 34, "đủ 34 trùm đường chính")
	for kind: String in Data.BOSS_STAGES:
		for act: Array in Data.BOSS_STAGES[kind].acts:
			check(Data.BOSS_ACTS.has(act[1]), "%s có trong danh sách giai đoạn" % act[1])
	var realm := State.new()
	realm.best_depth = 400
	realm.secret = 0
	var plain := Sim.new(realm)._enemy({"kind": "nhayvuong", "rank": 2})
	check(plain.acts.is_empty() and not plain.staged and plain.skill_left == 6.0, "trùm Bí Cảnh không có giai đoạn")
	var climber := State.new()
	climber.best_depth = 400
	climber.tower = 5
	plain = Sim.new(climber)._enemy({"kind": "truvuong", "rank": 2})
	check(plain.staged and plain.acts.size() == 2, "trùm Thông Thiên Tháp cũng đánh theo giai đoạn")
	climber.tower = 60
	var peak := Sim.new(climber)._enemy({"kind": "hoalong", "rank": 3})
	check(peak.acts.size() == 3, "Hỏa Long trong tháp đủ ba giai đoạn")
	for look in ["sonquan", "sonquan_2", "quyvuong", "quyvuong_2", "longvuong", "longvuong_2", "giapvuong_2", "huyenquy", "huyenquy_2", "huyenxa", "hoahau_2", "kienmoc", "kienmoc_2", "viemho_2", "viemho_3", "nhamtam_2", "hoalong_2"]:
		check(Sprites.frames(look).size() >= 2 and Sprites.frames(look)[0].get_size() == Sprites.frames(look + "_danh")[0].get_size(), "%s có dáng ra đòn cùng khổ" % look)
	check(Sprites.has("docvuong_ken"), "Huyết Dực Vương có hình kén")
	check(Sprites.frames("kienmoc_kho")[0].get_size() == Sprites.frames("kienmoc")[0].get_size(), "Kiến Mộc có hình lúc trơ cành")
	# Ordinary enemies get easier only on the road of chapters whose bosses got harder; leaders and bosses called by name stay as they are.
	var road := State.new()
	road.best_depth = 400
	road.go_to(41)
	var walker := Sim.new(road)._enemy({"kind": "mocdong", "rank": 0})
	var ease := Data.ROAD_EASE[4]
	check(ease < 1.0 and is_equal_approx(walker.max_hp, road.foe_hp() * float(Data.ENEMIES.mocdong.hp) * ease) and is_equal_approx(walker.atk, road.foe_atk() * float(Data.ENEMIES.mocdong.atk) * ease), "quái thường màn 5 nhẹ đi %d%%" % roundi(100.0 - ease * 100.0))
	road.secret = 0
	walker = Sim.new(road)._enemy({"kind": "mocdong", "rank": 0})
	check(is_equal_approx(walker.max_hp, road.foe_hp() * float(Data.ENEMIES.mocdong.hp)), "Bí Cảnh thì không nhẹ đi")


## The boss of a scene, already fighting a team that cannot die.
func _duel_boss(night: int, seen: Dictionary = {}) -> Sim:
	var s := State.new()
	s.rng.seed = 11
	s.best_depth = 400
	s.go_to(night)
	s.stage = Data.STAGES_PER_NIGHT
	var sim := Sim.new(s)
	sim.wave = Data.WAVES_PER_STAGE
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		var key: String = "turn_" + str(info.id) if kind == "turn" else kind
		seen[key] = int(seen.get(key, 0)) + 1)
	_run_arena(sim, Sim.NIGHT_TITLE_TIME + 0.5)
	for hero in sim.heroes:
		hero.max_hp = 1e12
		hero.hp = 1e12
		hero.atk = 0.001
	_run_arena(sim, Sim.INTRO_TIME)
	var king := sim.boss()
	sim.enemies.assign([king])
	king.max_hp = 1e6
	king.hp = 1e6
	# Later chapters hit so hard that even this team would fall.
	king.atk = minf(king.atk, 1e9)
	king.skill_left = 999.0
	return sim


## A blow far too heavy, to push the boss to its next mark.
func _smite(sim: Sim) -> void:
	sim._hit(sim.heroes[0], sim.boss(), 1e15, false)


func _test_boss_stages() -> void:
	# Marks: damage past one is lost, the boss cannot be hurt while changing, and a second blow finds the next mark.
	var seen := {}
	var sim := _duel_boss(1, seen)
	var king := sim.boss()
	check(king.staged and king.acts.size() == 1, "trùm 1-1 có một giai đoạn")
	_smite(sim)
	check(is_equal_approx(king.hp, 5e5) and king.turning > 0.0 and seen.get("turn_phanthan", 0) == 1, "đòn mạnh cỡ nào cũng dừng ở mốc 50%%: %.0f" % king.hp)
	_smite(sim)
	check(is_equal_approx(king.hp, 5e5) and not king.dead, "đang đổi giai đoạn thì không mất máu")
	# Splitting Body: health moves into the slimelets; the one left alive brings its share back.
	_run_arena(sim, Data.TURN_TIME + 0.1)
	var parts := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "nhaycon")
	check(parts.size() == Data.SPLIT_COUNT and is_equal_approx(king.hp, 5e5 - 1e4 * Data.SPLIT_SHARE * Data.SPLIT_COUNT) and parts.all(func(part: Sim.Unit) -> bool: return is_equal_approx(part.max_hp, 1e4 * Data.SPLIT_SHARE)), "tách hai con, máu chia ra chứ không thêm: %.0f" % king.hp)
	var before := king.hp
	parts[0].dead = true
	parts[1].hp = 5e4
	_run_arena(sim, Data.SPLIT_TIME + 0.2)
	check(absf(king.hp - before - 5e4) < 100.0 and parts[1].dead and king.stance == "" and seen.get("merge", 0) == 1, "con còn sống chui lại, trả đúng phần máu nó còn: %.0f" % (king.hp - before))
	_smite(sim)
	check(king.dead, "hết giai đoạn thì chết như thường")
	# Killing both early ends the act at once.
	sim = _duel_boss(1)
	king = sim.boss()
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.1)
	for foe in sim.enemies:
		if foe.master == king:
			foe.dead = true
	before = king.hp
	_run_arena(sim, 0.2)
	check(king.stance == "" and king.hp <= before, "diệt cả hai con thì trùm không hồi gì")

	# Blood Moon: faster, and stronger for each wolf alive.
	sim = _duel_boss(2)
	king = sim.boss()
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.1)
	var wolves := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "soi" and foe.master == king)
	check(wolves.size() == 2 and king.buff("haste") == Data.MOON_HASTE and king.buff("power") == Data.MOON_POWER * 2, "trăng đỏ: hai con sói cho thêm 20%% sát thương: %.0f" % king.buff("power"))
	var hurt := func() -> float:
		var hero: Sim.Unit = sim.heroes[0]
		hero.hp = hero.max_hp
		hero.shield = 0.0
		hero.buffs.clear()
		sim._hit(king, hero, 1000.0, false)
		return hero.max_hp - hero.hp
	var strong: float = hurt.call()
	for wolf: Sim.Unit in wolves:
		wolf.dead = true
	_run_arena(sim, 0.1)
	var weak: float = hurt.call()
	check(king.buff("power") == 0.0 and is_equal_approx(strong / weak, 1.0 + Data.MOON_POWER * 2 / 100.0), "hết sói thì trùm yếu lại: %.3f" % (strong / weak))

	# Blood Cocoon: broken in time it is stunned, otherwise it heals.
	for broken: bool in [true, false]:
		sim = _duel_boss(3)
		king = sim.boss()
		_smite(sim)
		_run_arena(sim, Data.TURN_TIME + 0.1)
		check(king.stance == "cocoon" and absf(king.shield - 1e4 * Data.COCOON_SHELL) < 100.0, "dơi quấn kén")
		before = king.hp
		if broken:
			king.shield = 0.0
			_run_arena(sim, 0.1)
			check(king.stun > Data.COCOON_DAZE - 0.2 and king.hp <= before and king.stance == "", "phá kén kịp thì trùm choáng, không hồi máu")
		else:
			_run_arena(sim, Data.COCOON_TIME)
			check(absf(king.hp - before - 1e4 * Data.COCOON_HEAL) < 100.0 and king.shield == 0.0 and king.stance == "", "để hết giờ thì hồi máu: %.0f" % (king.hp - before))

	# Shedding: one life more, clean of everything bad.
	sim = _duel_boss(4)
	king = sim.boss()
	sim._add_dot(sim.heroes[0], king, "poison", 10.0, 99.0, 3)
	king.add_buff("slow", 30.0, 99.0)
	_smite(sim)
	check(not king.dead and king.hp == 1.0, "hết máu lần đầu thì chưa chết")
	_run_arena(sim, Data.TURN_TIME + 0.05)
	check(absf(king.hp - 1e4 * Data.SHED_HP) < 100.0 and king.dots.is_empty() and not king.buffs.has("slow") and king.buff("haste") == Data.SHED_HASTE, "lột xác: sống lại với 25%% máu, sạch độc: %.0f" % king.hp)
	_smite(sim)
	check(king.dead, "chỉ lột xác một lần")

	# Frenzied Charge: through everyone, then out of breath, then back in front of the team. Twice.
	seen.clear()
	sim = _duel_boss(5, seen)
	king = sim.boss()
	_smite(sim)
	var homes := sim.heroes.map(func(hero: Sim.Unit) -> float: return hero.x)
	_run_arena(sim, Data.TURN_TIME + 1.3)
	check(king.stance == "paw" and king.x > 600.0 and seen.get("ram", 0) == 0, "lợn rừng lùi ra xa rồi cào đất: %.0f" % king.x)
	_run_arena(sim, Data.RUSH_PAW + 1.0)
	check(king.stance == "pant" and king.buff("vuln") == Data.RUSH_WEAK and seen.get("ram", 0) == 3, "húc trúng cả ba người rồi thở dốc: %s, %s" % [king.stance, seen])
	check(range(3).all(func(i: int) -> bool: return sim.heroes[i].x < homes[i] or i == 0), "người bị húc văng lùi lại")
	_run_arena(sim, Data.RUSH_PANT + 2.5)
	check(king.stance == "" and king.x > sim.heroes[0].x, "thở xong thì về lại trước mặt đội: %.0f và %.0f" % [king.x, sim.heroes[0].x])
	_smite(sim)
	check(is_equal_approx(king.hp, 3e5) and seen.get("turn_xungtran", 0) == 2, "còn 30% thì húc lần nữa")

	# Met again: berserk at 20%, on top of its own act.
	sim = _duel_boss(6)
	king = sim.boss()
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.1)
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.1)
	check(king.begun == ["phanthan", "cuongno"] and king.buff("haste") == Data.FURY_HASTE and king.buff("power") == Data.FURY_POWER and king.stance == "split", "gặp lại thì cuồng nộ, nhầy con vẫn còn đó: %s" % [king.begun])

	# Ultimates wait while the boss cannot be hurt.
	sim = _duel_boss(1)
	var hero := sim.heroes[0]
	hero.ult = "thuan_son"
	hero.chi = Sim.CHI_MAX
	sim._ult_wait = 0.0
	check(sim._ult_wanted(hero, sim.enemies), "có trùm thì tung tuyệt kỹ")
	_smite(sim)
	check(not sim._ult_wanted(hero, sim.enemies), "trùm đang đổi giai đoạn thì giữ tuyệt kỹ lại")


## The White Tiger: into the mist behind its thralls, then up on two legs.
func _test_tiger_stages() -> void:
	for killed: bool in [true, false]:
		var seen := {}
		var sim := _duel_boss(10, seen)
		var tiger := sim.boss()
		var frail := sim.heroes[2]
		_smite(sim)
		check(is_equal_approx(tiger.hp, 6e5), "mốc đầu của Sơn Quân là 60%")
		_run_arena(sim, Data.TURN_TIME + 0.1)
		var ghosts := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "matranh")
		check(ghosts.size() == Data.THRALL_COUNT and tiger.stance == "gone" and sim._pick_target(sim.heroes[0], sim.enemies) in ghosts and not tiger in sim._on_screen(sim.enemies), "hổ biến vào sương, cả đội đánh ma trành")
		_smite(sim)
		check(is_equal_approx(tiger.hp, 6e5), "không đánh được con hổ trong sương")
		for ally in sim.heroes:
			ally.hp = ally.max_hp
		frail.hp = frail.max_hp * 0.5
		if killed:
			for ghost: Sim.Unit in ghosts:
				ghost.dead = true
			_run_arena(sim, 0.1)
		else:
			_run_arena(sim, Data.MIST_TIME - 0.6)
			check(tiger.stance == "gone", "ma còn thì hổ chưa ra")
			frail.hp = frail.max_hp * 0.3
			_run_arena(sim, 0.7)
		check(seen.get("pounce", 0) == 1 and frail.stun > 0.0 and tiger.stance == "home", "hổ vồ người yếu máu nhất")
		_run_arena(sim, 3.0)
		check(tiger.stance == "" and tiger.x > sim.heroes[0].x, "vồ xong thì về trước mặt đội")
		_smite(sim)
		check(is_equal_approx(tiger.hp, 2.5e5), "mốc sau là 25%")
		_run_arena(sim, Data.TURN_TIME + 0.1)
		check(tiger.buff("haste") == Data.RISE_HASTE and tiger.buff("power") == Data.RISE_POWER and not "goibay" in tiger.skills and tiger.skills.size() == 4, "đứng dậy: nhanh, mạnh hơn, thôi gọi sói: %s" % [tiger.skills])
		_smite(sim)
		check(tiger.dead, "không sống lại")


## The boss's first act of this scene, begun and running.
func _begun(night: int, seen: Dictionary = {}) -> Sim:
	var sim := _duel_boss(night, seen)
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.05)
	return sim


func _test_night_stages() -> void:
	# Deathless Banner: broken in time he stays down, otherwise he gets up once.
	for broken: bool in [true, false]:
		var seen := {}
		var sim := _begun(11, seen)
		var king := sim.boss()
		var flags := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "chienky")
		check(king.stance == "kneel" and flags.size() == 1 and is_equal_approx(flags[0].max_hp, 1e4 * Data.BANNER_HP) and sim._pick_target(sim.heroes[0], sim.enemies) == flags[0], "quỳ xuống thì cả đội đánh lá cờ")
		_smite(sim)
		check(not king.dead and king.hp <= 1.0, "đang quỳ thì không ai đánh được hắn")
		if broken:
			sim._hit(sim.heroes[0], flags[0], 1e15, false)
			_run_arena(sim, 0.1)
			check(king.dead, "gãy cờ là gục hẳn")
			continue
		_run_arena(sim, Data.KNEEL_TIME + 0.1)
		check(is_equal_approx(king.hp, 1e4 * Data.KNEEL_HP) and flags[0].dead and seen.get("stand", 0) == 1, "cờ còn thì đứng dậy: %.0f" % king.hp)
		_smite(sim)
		check(king.dead, "chỉ đứng dậy một lần")

	# Three Wards: every skill of the team takes one down.
	var sim := _begun(12)
	var elder := sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	var bite := func() -> float:
		var before := elder.hp
		sim._hit(sim.heroes[0], elder, 1e4, false)
		return before - elder.hp
	check(elder.wards == Data.WARD_COUNT, "ba lá bùa")
	var guarded: float = bite.call()
	for left in [2, 1, 0]:
		sim._cast(sim.heroes[0], sim.enemies, 0)
		check(elder.wards == left, "một kỹ năng làm rụng một lá: còn %d" % elder.wards)
	var open: float = bite.call()
	check(elder.stun >= Data.WARD_DAZE and is_equal_approx(guarded / open, 1.0 - Data.WARD_GUARD * Data.WARD_COUNT / 100.0), "rụng hết bùa thì choáng, chịu đủ sát thương: %.2f" % (guarded / open))

	# Grudge: lands only on someone still badly hurt when it comes due.
	for healed: bool in [true, false]:
		var seen := {}
		sim = _duel_boss(13, seen)
		var bride := sim.boss()
		var frail := sim.heroes[1]
		_smite(sim)
		frail.hp = frail.max_hp * 0.4
		for hero in sim.heroes:
			hero.stun = 99.0
			hero.loadout.assign(["", ""])
		_run_arena(sim, Data.TURN_TIME + 0.1)
		check(bride.victim == frail and seen.get("mark", 0) == 1, "oán niệm bám người yếu máu nhất")
		if healed:
			frail.hp = frail.max_hp
		var before := frail.hp
		var health := bride.hp
		_run_arena(sim, Data.GRUDGE_TIME)
		var lost := (before - frail.hp) / frail.max_hp * 100.0
		check(bride.victim == null and (lost < 1.0 if healed else lost > Data.GRUDGE_HIT * 0.6) and (bride.hp > health) == not healed, "đã hồi máu %s: mất %.1f%%" % [healed, lost])
		_run_arena(sim, Data.GRUDGE_EVERY - Data.GRUDGE_TIME + 0.1)
		check(seen.get("mark", 0) == 2, "rồi lại đánh dấu người khác")

	# Demon King: a gate that keeps letting ghosts out, then a second body that hits two at once.
	var seen := {}
	sim = _begun(20, seen)
	var demon := sim.boss()
	var gate := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "quymon")[0] as Sim.Unit
	demon.skill_left = 999.0
	var ghosts := func() -> int: return sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "oan" and foe.master == gate).size()
	_run_arena(sim, 1.1)
	check(ghosts.call() == 1, "cổng nhả oán linh")
	_run_arena(sim, Data.GATE_EVERY)
	check(ghosts.call() == 2 and sim.enemies.all(func(foe: Sim.Unit) -> bool: return foe.kind != "oan" or foe.spoils == 0.0), "cứ 4 giây thêm một con, không cho thưởng")
	gate.dead = true
	_run_arena(sim, Data.GATE_EVERY + 0.2)
	check(ghosts.call() == 2, "cổng sập thì thôi")
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.05)
	check(absf(demon.hp - 1e4 * Data.SHADE_HP) < 200.0 and not demon.dead, "áo choàng rơi, bóng quỷ bay lên: %.0f" % demon.hp)
	sim.shots.clear()
	sim._attack(demon, sim.heroes[0])
	check(sim.shots.size() == 2 and sim.shots[0].target != sim.shots[1].target, "một đòn trúng hai người")
	_smite(sim)
	check(demon.dead, "giết xong bóng là xong")


func _test_sand_stages() -> void:
	# Venom Burst: layers turn into damage and are gone.
	var seen := {}
	var sim := _duel_boss(21, seen)
	var king := sim.boss()
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME - 0.1)
	for hero in sim.heroes:
		hero.dots.clear()
		hero.hp = hero.max_hp
	for i in 3:
		sim._add_dot(king, sim.heroes[0], "poison", 0.0, 99.0, 3)
	_run_arena(sim, 0.2)
	check(seen.get("venomburst", 0) == 1 and sim.heroes[0].hp < sim.heroes[0].max_hp and sim.heroes[1].dotted("poison"), "độc nổ trên người có độc, người khác dính một tầng")

	# Broken Armor.
	sim = _duel_boss(22)
	king = sim.boss()
	var bite := func() -> float:
		var before := king.hp
		sim._hit(sim.heroes[0], king, 1e4, false)
		return before - king.hp
	king.rolling = false
	var whole: float = bite.call()
	_smite(sim)
	for hero in sim.heroes:
		hero.hp = hero.max_hp
	_run_arena(sim, Data.TURN_TIME + 0.05)
	king.buffs.erase("guard")
	king.hp = 4e5
	var bare: float = bite.call()
	check(is_equal_approx(whole / bare, (1.0 - Data.PLATE_GUARD / 100.0) / (1.0 + Data.PLATE_WEAK / 100.0)) and king.buff("haste") == Data.PLATE_HASTE, "vỡ giáp thì mềm mà nhanh: %.3f" % (whole / bare))
	check(sim.heroes.all(func(hero: Sim.Unit) -> bool: return hero.hp < hero.max_hp), "mảnh giáp văng trúng cả đội")
	sim._cast(king, sim.friends())
	check(king.skill_left == Data.PLATE_SKILL_CD, "mất giáp thì lăn dày hơn")

	# Desert Bloom.
	sim = _begun(23)
	king = sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	var before := king.hp
	_run_arena(sim, 2.1)
	check(king.blooms == 3 and absf(king.hp - before - 1e4 * Data.BLOOM_HEAL * 3 * 2) < 500.0, "ba bông hồi máu mỗi giây: %.0f" % (king.hp - before))
	for i in Data.BLOOM_HITS * 3:
		sim._hit(sim.heroes[0], king, 1.0, false)
	check(king.blooms == 0, "đủ đòn thì rụng hết hoa")

	# Skyfall: melee cannot touch it; enough damage from afar brings it down.
	for shot: bool in [true, false]:
		seen.clear()
		sim = _begun(24, seen)
		king = sim.boss()
		var fists := sim.heroes.filter(func(hero: Sim.Unit) -> bool: return hero.melee)[0] as Sim.Unit
		var bow := sim.heroes.filter(func(hero: Sim.Unit) -> bool: return not hero.melee)[0] as Sim.Unit
		before = king.hp
		sim._hit(fists, king, 1e8, false)
		check(king.stance == "soar" and king.hp == before and sim._pick_target(fists, [king] as Array[Sim.Unit]) == null and sim._pick_target(bow, [king] as Array[Sim.Unit]) == king, "đang bay thì cận chiến không với tới")
		if shot:
			sim._hit(bow, king, 6e4, false)
			_run_arena(sim, 0.1)
			check(king.stance == "" and king.stun > Data.SOAR_DAZE - 0.3 and seen.get("drop", 0) == 1, "bị bắn đủ đau thì rơi")
			_run_arena(sim, 1.0)
			check(king.fly == king.perch, "rơi về độ cao thường")
		else:
			_run_arena(sim, Data.SOAR_TIME + 0.1)
			check(seen.get("swoop", 0) == 1 and sim.heroes[-1].stun > 0.0, "không thì bổ xuống người đứng cuối")
			_run_arena(sim, 3.0)
			check(king.stance == "" and king.x > sim.heroes[0].x, "rồi về trước mặt đội")

	# Swallow Whole: spat out after enough damage or enough time, or when it dies; never the last one standing.
	for way in ["time", "hurt", "death"]:
		seen.clear()
		sim = _duel_boss(25, seen)
		king = sim.boss()
		var meal := sim.heroes[2]
		_smite(sim)
		meal.hp = meal.max_hp * 0.5
		_run_arena(sim, Data.TURN_TIME + 0.1)
		check(king.victim == meal and meal.stance == "eaten" and sim._pick_target(king, sim.friends()) != meal, "nuốt người yếu máu nhất")
		match way:
			"time":
				_run_arena(sim, Data.SWALLOW_TIME)
			"hurt":
				sim._hit(sim.heroes[0], king, 1e8, false)
				king.hp = 2e5
				_run_arena(sim, 0.1)
			"death":
				_smite(sim)
		check(meal.stance == "" and seen.get("spit", 0) == 1 and not meal.dead, "được nhả ra (%s)" % way)
	sim = _duel_boss(25)
	for hero in sim.heroes.slice(1):
		hero.dead = true
		hero.revive = 99.0
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 1.0)
	check(sim.heroes[0].stance == "" and sim.boss().victim == null, "còn một người thì không nuốt")

	# Sand Sea Dragon King: dives in its storm, then the bones fight on and fall apart by themselves.
	seen.clear()
	sim = _begun(30, seen)
	king = sim.boss()
	check(sim.storm > 0.0 and king.stance == "dive" and king.is_untouchable(), "bão cát nổi lên, rồng lặn xuống")
	_run_arena(sim, Data.DIVE_TIME + 0.1)
	check(seen.get("swoop", 0) == 1 and sim.heroes[-1].stun > 0.0, "trồi lên dưới chân người đứng cuối")
	_run_arena(sim, 3.0)
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.05)
	check(absf(king.hp - 1e4 * Data.BONES_HP) < 3000.0 and king.buff("power") == Data.BONES_POWER, "bộ xương đứng dậy: %.0f" % king.hp)
	before = king.hp
	sim._heal(king, 1e5)
	check(king.hp == before, "xương không hồi máu được")
	_run_arena(sim, Data.BONES_HP / Data.BONES_DECAY + 0.5)
	check(king.dead and seen.get("crumble", 0) == 1, "để yên thì xương tự rã")


func _test_sea_stages() -> void:
	# Chained Blasts: swells again right after an unbroken blast, harder each time; a broken shield ends it.
	var seen := {}
	var sim := _begun(31, seen)
	var king := sim.boss()
	check(king.fuse > 0.0 and king.shield > 0.0, "vừa vào giai đoạn là phồng")
	var hurts: Array[float] = []
	for i in Data.CHAIN_MAX:
		for hero in sim.heroes:
			hero.hp = hero.max_hp
			hero.stun = 99.0
			hero.shield = 0.0
		_run_arena(sim, Data.SWELL_TIME + 0.05)
		hurts.append(sim.heroes[0].max_hp - sim.heroes[0].hp)
	check(seen.get("blast", 0) == Data.CHAIN_MAX and hurts[1] > hurts[0] * 1.1 and hurts[2] > hurts[1] * 1.1, "ba lần nổ, lần sau mạnh hơn: %s" % [hurts])
	_run_arena(sim, 0.5)
	check(king.fuse <= 0.0, "đủ ba lần thì thôi")
	sim._cast_boss(king, sim.friends())
	king.shield = 0.0
	_run_arena(sim, 0.1)
	check(king.stun > Data.CHAIN_DAZE - 0.3 and king.fuse == 0.0, "vỡ khiên thì xẹp và choáng")

	# Twin Claws.
	for freed: bool in [true, false]:
		seen.clear()
		sim = _begun(32, seen)
		king = sim.boss()
		king.skill_left = 999.0
		check(king.held.size() == Data.CLAMP_COUNT and king.held.all(func(hero: Sim.Unit) -> bool: return hero.stun > 0.0 and hero.dotted("crush")), "kẹp hai người cùng lúc")
		var caught := king.held.duplicate()
		if freed:
			king.effort = king.max_hp
			_run_arena(sim, 0.1)
			check(king.buff("bare") > 0.0, "bung càng thì hở vỏ")
		else:
			_run_arena(sim, Data.CLAMP_TIME + 0.1)
			check(king.buff("bare") <= 0.0, "tự nhả thì vẫn còn vỏ")
		check(king.held.is_empty() and caught.all(func(hero: Sim.Unit) -> bool: return not hero.dotted("crush")) and seen.get("unclamp", 0) == 1, "nhả ra thì hết bị nghiến")

	# Gathering Thunder.
	seen.clear()
	sim = _begun(33, seen)
	king = sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	king.skill_left = 999.0
	sim.shots.clear()
	king.charge = 0
	for i in Data.THUNDER_HITS - 1:
		sim._hit(sim.heroes[0], king, 1.0, false)
	_run_arena(sim, 0.1)
	check(seen.get("discharge", 0) == 0 and king.charge == Data.THUNDER_HITS - 1, "chưa đủ đòn thì chưa phóng")
	sim._hit(sim.heroes[0], king, 1.0, false)
	_run_arena(sim, 0.1)
	check(seen.get("discharge", 0) == 1 and sim.heroes.all(func(hero: Sim.Unit) -> bool: return hero.hp < hero.max_hp) and king.buff("vuln") == Data.THUNDER_WEAK, "đủ đòn thì sét nhảy qua cả đội rồi cạn điện")
	sim._hit(sim.heroes[0], king, 1.0, false)
	check(king.charge == 0, "cạn điện thì không nạp")

	# Eight Arms: the hero in front stays free, a cut arm lets go.
	seen.clear()
	sim = _begun(34, seen)
	king = sim.boss()
	var arms := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "xuctu")
	check(king.is_untouchable() and arms.size() == 2 and arms.all(func(arm: Sim.Unit) -> bool: return arm.victim != sim.heroes[0]), "hai xúc tu, chừa người đứng đầu")
	_run_arena(sim, 0.2)
	check(sim.heroes[1].stun > 0.0 and sim.heroes[2].stun > 0.0 and sim.heroes[0].stun <= 0.0, "người bị quấn không làm gì được")
	var free: Sim.Unit = arms[0].victim
	sim._hit(sim.heroes[0], arms[0], 1e15, false)
	_run_arena(sim, 0.3)
	check(free.stun <= 0.0 and king.stance == "ink", "đứt xúc tu thì người đó thoát, trùm vẫn lặn")
	_run_arena(sim, Data.ARM_TIME)
	check(king.stance == "" and seen.get("surface", 0) == 1 and sim.enemies.all(func(foe: Sim.Unit) -> bool: return foe.kind != "xuctu"), "hết giờ thì xúc tu rút, trùm trồi lên")

	# Lights Out.
	for broken: bool in [true, false]:
		seen.clear()
		sim = _duel_boss(35, seen)
		king = sim.boss()
		_smite(sim)
		for hero in sim.heroes:
			hero.loadout.assign(["", ""])
		_run_arena(sim, Data.TURN_TIME + 0.2)
		var prey := king.victim
		check(prey == sim.heroes[-1] and prey.stance == "lured", "người đứng cuối bị mê")
		var from := prey.x
		_run_arena(sim, 0.5)
		check(prey.x > from + Data.LURE_PACE * 0.4, "tự đi về phía ngọn đèn")
		if broken:
			king.effort = king.max_hp
			_run_arena(sim, 0.1)
			check(seen.get("lamp", 0) == 1 and king.stun > 0.0 and prey.stance == "", "đèn vỡ thì tỉnh")
		else:
			_run_arena(sim, Data.LURE_TIME)
			check(seen.get("chomp", 0) == 1 and prey.stance == "" and prey.hp < prey.max_hp, "tới nơi thì bị đớp")

	# Turtle and Snake.
	seen.clear()
	sim = _begun(40, seen)
	king = sim.boss()
	king.skill_left = 999.0
	check(sim.flood > 0.0 and is_equal_approx(king.hp, 7e5), "mốc 70% là sóng thần")
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.2)
	var snakes := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "huyenxa")
	check(snakes.size() == 1 and is_equal_approx(snakes[0].max_hp, 1e4 * Data.SNAKE_HP) and king.cover == Data.SHELL_COVER, "rắn tách ra, rùa thu vào mai")
	sim.flood = 0.0
	snakes[0].dead = true
	_run_arena(sim, 0.1)
	check(king.cover == 0.0 and sim.flood > 0.0, "rắn chết thì sóng thần tới lần nữa")
	sim.flood = 0.0
	_run_arena(sim, 1.0)
	check(sim.flood <= 0.0, "chỉ một lần")


func _test_wood_stages() -> void:
	# Taking Root.
	for torn: bool in [true, false]:
		var seen := {}
		var sim := _begun(41, seen)
		var king := sim.boss()
		sim._thrive(king, Data.GROW_KING)
		var before := king.hp
		for hero in sim.heroes:
			hero.loadout.assign(["", ""])
		_run_arena(sim, 2.1)
		check(king.stance == "root" and absf(king.hp - before - 1e4 * Data.ROOT_HEAL * 2) < 500.0 and sim.heroes[0].stun > 0.0, "cắm rễ: hồi máu, trói người đứng đầu: %.0f" % (king.hp - before))
		if torn:
			king.effort = king.max_hp
			_run_arena(sim, 0.1)
			check(king.stun > Data.ROOT_DAZE - 0.3 and is_zero_approx(king.gain) and seen.get("uproot", 0) == 1, "bật gốc: choáng, mất một lần lớn")
		else:
			_run_arena(sim, Data.ROOT_TIME)
			check(king.stance == "" and king.gain >= Data.GROW_KING and seen.get("uproot", 0) == 0, "hết giờ thì tự nhổ rễ")

	# Mother Mushroom: all four gone means dead, otherwise back with a share for each.
	for left in [0, 3]:
		var sim := _begun(42)
		var king := sim.boss()
		var caps := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "namcon")
		check(caps.size() == Data.SPORE_COUNT and king.is_untouchable(), "vỡ thành bốn cây nấm con")
		for cap: Sim.Unit in caps.slice(left):
			cap.dead = true
		_run_arena(sim, 0.1 if left == 0 else Data.SPORE_TIME + 0.1)
		if left == 0:
			check(king.dead and sim.enemies.all(func(foe: Sim.Unit) -> bool: return foe.kind != "conam"), "dọn sạch là xong, không tách thêm nữa")
		else:
			check(is_equal_approx(king.hp, 1e4 * Data.SPORE_BACK * left) and king.stance == "", "ba cây còn lại góp máu: %.0f" % king.hp)

	# Bloom and Wither.
	var seen := {}
	var sim := _begun(43, seen)
	var king := sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	_run_arena(sim, 1.0)
	check(king.season == "wither" and king.buff("war") == Data.SEASON_POWER, "mùa tàn đánh đau hơn")
	_run_arena(sim, Data.SEASON_TIME)
	var health := king.hp
	_run_arena(sim, 2.0)
	check(king.season == "bloom" and king.buff("war") == 0.0 and king.hp > health and seen.get("season", 0) == 2, "mùa nở thì hồi máu, đánh thường")

	# Hunter's Mark.
	for sturdy: bool in [true, false]:
		seen.clear()
		sim = _duel_boss(44, seen)
		king = sim.boss()
		_smite(sim)
		for hero in sim.heroes:
			hero.stun = 99.0
			hero.loadout.assign(["", ""])
		var prey := sim.heroes[2]
		prey.hp = prey.max_hp * 0.2
		sim.heroes[0].hp = sim.heroes[0].max_hp * (0.9 if sturdy else 0.4)
		_run_arena(sim, Data.TURN_TIME + 0.1)
		check(king.victim == prey, "ngắm người yếu máu nhất")
		king.skill_left = 999.0
		king.cooldown = 999.0
		sim.shots.clear()
		_run_arena(sim, Data.HUNT_TIME)
		var arrows := sim.shots.filter(func(shot: Sim.Shot) -> bool: return shot.big)
		check(arrows.size() == 1 and arrows[0].target == (sim.heroes[0] if sturdy else prey), "người đứng đầu %s" % ("đỡ thay" if sturdy else "yếu quá, không đỡ nổi"))

	# Ancestor Totems.
	sim = _begun(45)
	king = sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	_run_arena(sim, 0.1)
	var totems := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind in ["trusinh", "truchien"])
	check(totems.size() == 2 and king.cover == Data.TOTEM_COVER and king.buff("war") == Data.TOTEM_POWER, "hai trụ che chở cho đại vu")
	health = king.hp
	_run_arena(sim, 1.0)
	check(king.hp > health, "trụ sinh linh hồi máu")
	for totem: Sim.Unit in totems:
		totem.dead = true
	_run_arena(sim, 0.4)
	check(king.cover == 0.0 and king.buff("war") == 0.0, "đổ hết trụ thì mất che chở")

	# Spring From Dead Wood.
	for stopped: bool in [true, false]:
		seen.clear()
		sim = _begun(50, seen)
		king = sim.boss()
		check(king.raged and sim.enemies.any(func(foe: Sim.Unit) -> bool: return foe.kind == "linhqua"), "mốc 50% vẫn là kết quả")
		_smite(sim)
		_run_arena(sim, Data.TURN_TIME + 0.1)
		var hearts := sim.enemies.filter(func(foe: Sim.Unit) -> bool: return foe.kind == "moctam")
		check(hearts.size() == 1 and king.stance == "kneel", "rụng lá, lộ Mộc Tâm")
		if stopped:
			sim._hit(sim.heroes[0], hearts[0], 1e15, false)
			_run_arena(sim, 0.1)
			check(king.dead, "tim ngừng đập thì cây chết hẳn")
		else:
			_run_arena(sim, Data.HEART_TIME + 0.1)
			check(absf(king.hp - 1e4 * Data.HEART_BACK) < 100.0 and seen.get("whip", 0) == 1, "nở hoa sống lại, quất rễ cả đội: %.0f" % king.hp)
			_smite(sim)
			check(king.dead, "chỉ sống lại một lần")


func _test_fire_stages() -> void:
	# A boss that changes while among the team goes back in front of it.
	var lost := _duel_boss(10)
	lost.boss().x = 90.0
	_smite(lost)
	lost.boss().acts.pop_front()
	lost.boss().turn = "hienhinh"
	_run_arena(lost, Data.TURN_TIME + 0.1)
	check(lost.boss().stance == "home", "đổi giai đoạn giữa đội thì đi ra trước")
	_run_arena(lost, 3.0)
	check(lost.boss().stance == "" and lost.heroes.all(func(ally: Sim.Unit) -> bool: return ally.x < lost.boss().x), "ra tới trước mặt đội rồi mới đánh tiếp")

	# Severed Tails: two more lives, fewer but heavier fireballs.
	var seen := {}
	var sim := _duel_boss(51, seen)
	var king := sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	var damages: Array[float] = []
	for life in 3:
		sim.shots.clear()
		sim._cast_boss(king, sim.friends())
		check(sim.shots.size() == 9 - 3 * life, "mạng %d bắn %d quả cầu lửa" % [life + 1, sim.shots.size()])
		damages.append(sim.shots.map(func(shot: Sim.Shot) -> float: return shot.damage).reduce(func(a: float, b: float) -> float: return a + b) / sim.shots.size())
		sim.shots.clear()
		_smite(sim)
		if life < 2:
			check(not king.dead, "còn đuôi thì chưa chết")
			_run_arena(sim, Data.TURN_TIME + 0.05)
			check(is_equal_approx(king.hp, 1e4 * Data.TAILS_HP), "sống lại với 20%% máu: %.0f" % king.hp)
	check(king.dead and seen.get("tails", 0) == 2 and damages[1] > damages[0] * 1.2 and damages[2] > damages[1] * 1.2, "hết ba mạng thì chết, mỗi quả một nặng hơn: %s" % [damages])

	# Tempering.
	for stopped: bool in [true, false]:
		sim = _begun(52)
		king = sim.boss()
		check(king.stance == "forge", "quay về đe rèn")
		_run_arena(sim, Data.FORGE_EVERY + 0.1)
		if stopped:
			king.effort = king.max_hp
		_run_arena(sim, Data.FORGE_TIME)
		var heats := 1 if stopped else floori(Data.FORGE_TIME / Data.FORGE_EVERY)
		check(king.stance == "" and king.heat == heats and is_equal_approx(king.buff("war"), Data.FORGE_POWER * heats), "búa nóng %d nấc: %d" % [heats, king.heat])

	# Fire Omen: lost health puts it off.
	seen.clear()
	sim = _begun(53, seen)
	king = sim.boss()
	for hero in sim.heroes:
		hero.stun = 99.0
	sim.shots.clear()
	_run_arena(sim, 6.0)
	var due := king.again
	king.effort = king.max_hp * Data.OMEN_STEP / 100.0
	_run_arena(sim, 0.1)
	check(king.again > due + Data.OMEN_DELAY - 0.3 and seen.get("omen", 0) == 0, "mất 5% máu thì thiên hỏa lùi lại")
	_run_arena(sim, king.again + 0.1)
	check(seen.get("omen", 0) == 1 and king.again > Data.OMEN_TIME - 0.5 and sim.heroes.all(func(hero: Sim.Unit) -> bool: return hero.dotted("burn")), "hết giờ thì lửa trút xuống cả đội, rồi đếm lại")

	# Wrath of the Qilin.
	sim = _begun(54)
	king = sim.boss()
	for hero in sim.heroes:
		hero.loadout.assign(["", ""])
	_run_arena(sim, Data.WRATH_EVERY * 3 + 0.2)
	check(king.heat == 3 and is_equal_approx(king.buff("haste"), Data.WRATH_HASTE * 3), "ba lần bốc lửa: %d" % king.heat)
	sim._stun(king, 1.0)
	_run_arena(sim, 0.2)
	check(king.heat == 1, "bị choáng thì mất hai nấc: %d" % king.heat)
	_run_arena(sim, Data.WRATH_EVERY * 6)
	check(king.heat == Data.WRATH_MAX, "không quá năm nấc")

	# Bare Core: drains more and more, but never kills by itself.
	sim = _begun(55)
	king = sim.boss()
	king.stun = 999.0
	sim.zones.clear()
	sim.shots.clear()
	var hero := sim.heroes[1]
	hero.loadout.assign(["", ""])
	for ally in sim.heroes:
		ally.stun = 99.0
	hero.hp = hero.max_hp
	_run_arena(sim, 2.0)
	var early := hero.max_hp - hero.hp
	_run_arena(sim, Data.CORE_EVERY * 2)
	hero.hp = hero.max_hp
	_run_arena(sim, 2.0)
	var late := hero.max_hp - hero.hp
	check(absf(early / hero.max_hp * 100.0 - Data.CORE_DRAIN * 2) < 0.3 and late > early * 1.8 and king.buff("vuln") == Data.CORE_WEAK, "hơi nóng mỗi lúc một tăng: %.2f%% rồi %.2f%%" % [early / hero.max_hp * 100.0, late / hero.max_hp * 100.0])
	hero.hp = 1.0
	_run_arena(sim, 1.0)
	check(not hero.dead, "hơi nóng không tự giết ai")

	# The Fire Dragon: flight, reverse scale, soul.
	seen.clear()
	sim = _begun(60, seen)
	king = sim.boss()
	check(king.stance == "flight" and king.is_untouchable(), "mốc 70% thì cất cánh")
	_run_arena(sim, Data.FLIGHT_TIME * 0.3)
	var strip: Sim.Zone = sim.zones.filter(func(zone: Sim.Zone) -> bool: return zone.blaze)[0]
	check(not strip.covers(king.x - 5.0) and strip.x - strip.radius < king.x, "lửa chỉ bén tới chỗ rồng đã lướt qua")
	_run_arena(sim, Data.FLIGHT_TIME * (Data.FLIGHT_PASSES - 0.3) + 0.1)
	check(strip.covers(strip.x - strip.radius + 1.0), "lướt xong thì cả dải đều cháy")
	check(seen.get("pass", 0) == Data.FLIGHT_PASSES and king.stance == "home" and king.fly == king.perch, "lướt ba lượt rồi đáp xuống: %s" % [seen.get("pass", 0)])
	_run_arena(sim, 3.0)
	for choked: bool in [true, false]:
		seen.clear()
		sim = _begun(60, seen)
		king = sim.boss()
		king.stance = ""
		king.fly = king.perch
		king.x = 400.0
		_smite(sim)
		_run_arena(sim, Data.TURN_TIME + 0.1)
		check(king.breath > 0.0 and is_equal_approx(king.hp, 4e5), "mốc 40% thì hít hơi")
		if choked:
			king.effort = king.max_hp
		_run_arena(sim, Data.INHALE_TIME + 0.3)
		check(king.choked == choked and seen.get("choke", 0) == int(choked), "đánh đủ đau thì nghẹn lửa")
	_smite(sim)
	_run_arena(sim, Data.TURN_TIME + 0.05)
	check(absf(king.hp - 1e4 * Data.SOUL_HP) < 100.0, "long hồn bay lên: %.0f" % king.hp)
	# One round of the soul: blue fire over everyone, then a dive through everyone, front hero first.
	var burnt := {}
	var struck: Array[Sim.Unit] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.tag == "breath":
			burnt[info.unit] = burnt.get(info.unit, 0) + 1
		if kind == "soulhit":
			struck.append(info.unit))
	# The team holds still, so nothing stuns the soul in the middle of its round.
	for ally in sim.heroes:
		ally.stun = 99.0
	var post := king.x
	_run_arena(sim, Sim.SOUL_BLOWN + 0.05)
	check(seen.get("soulfire", 0) == 1 and sim.heroes.all(func(ally: Sim.Unit) -> bool: return burnt.get(ally, 0) == Data.SOUL_PUFFS), "long hồn phun lửa lên cả đội: %s" % [burnt.values()])
	check(Sim.soul_dive(king) < 0.0 and struck.is_empty(), "phun xong mới lao")
	_run_arena(sim, Data.SOUL_REST + Data.SOUL_DIVE * 0.5)
	check(seen.get("souldive", 0) == 1 and Sim.soul_x(king, Sim.soul_dive(king)) < 0.0 and king.x == post, "lao xuyên qua đội rồi khuất hẳn: %.0f" % Sim.soul_x(king, Sim.soul_dive(king)))
	var order := struck.map(func(ally: Sim.Unit) -> float: return ally.x)
	var sorted := order.duplicate()
	sorted.sort()
	sorted.reverse()
	check(struck.size() == sim.heroes.size() and order == sorted, "mỗi người trúng đúng một cú, từ trước ra sau: %s" % [order])
	_run_arena(sim, Data.SOUL_DIVE * 0.5 + Data.SOUL_REST + Data.SOUL_DRAW + 0.1)
	check(seen.get("soulfire", 0) == 2 and struck.size() == sim.heroes.size() and Sim.soul_dive(king) < 0.0, "về chỗ rồi lại phun lượt nữa: %d" % seen.get("soulfire", 0))
	_smite(sim)
	check(king.dead and seen.get("ascend", 0) == 1, "hồn tan vào trời")


## Great bosses must really use all their skills, and each skill must have an effect.
func _test_boss_skills() -> void:
	for night: int in [10, 20, 30, 40, 50, 60]:
		var s := State.new()
		s.best_depth = 400
		s.go_to(night)
		s.stage = Data.STAGES_PER_NIGHT
		var sim := Sim.new(s)
		sim.wave = Data.WAVES_PER_STAGE
		_run_arena(sim, Sim.NIGHT_TITLE_TIME + 0.5)
		check(sim.phase == Sim.Phase.INTRO and sim.boss().is_giant(), "đại trùm ra mắt ở cảnh %s" % Data.scene_label(night))
		sim.boss().max_hp = 1e12
		sim.boss().hp = 1e12
		var seen := {}
		sim.event.connect(func(kind: String, info: Dictionary) -> void:
			if kind == "skill" and info.unit.is_boss():
				seen[info.id] = true)
		for tick in 30 * 90:
			# Very thick HP: in chapter 5 a single great boss hit already exceeds 1e12.
			for unit in sim.friends():
				unit.max_hp = 1e18
				unit.hp = 1e18
			sim.step(1.0 / 30.0)
		check(seen.size() == Data.boss_skills(night).size(), "đại trùm %s dùng đủ %d kỹ năng: %s" % [Data.scene_label(night), Data.boss_skills(night).size(), seen.keys()])
	for id: String in Data.BOSS_SKILLS:
		if id in RAGES:
			# A great boss's own move is not in the skill rotation; it is checked in the _test_..._bosses functions.
			continue
		var sim := _arena({"slime": 390.0})
		var king := sim.enemies[0]
		king.kind = "nhayvuong"
		king.rank = 2
		king.skills.assign([id])
		king.hp = king.max_hp * 0.5
		var hurt := {}
		sim.event.connect(func(kind: String, info: Dictionary) -> void:
			if kind == "hit" and info.unit.is_hero():
				hurt[info.unit.kind] = true)
		for hero in sim.heroes:
			hero.skill_left = 2.0
		sim._cast(king, sim.friends())
		match id:
			"goibay", "goithi", "trungtrieu", "dungu", "gieomam":
				check(sim.enemies.size() == 1 + int(Data.BOSS_SKILLS[id].count), "%s gọi thêm quái" % id)
			"lannghien":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.stun > 0.0) and king.buff("guard") == 50.0, "lăn nghiền làm choáng cả đội và dựng giáp")
			"vanthu":
				check(king.buff("spikes") == 25.0, "vạn thứ dựng giáp gai")
			"cuongsa":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.buff("slow") == 30.0 and u.x < u.home), "cuồng sa đẩy lùi và làm chậm cả đội")
			"taisinh", "hutmau":
				check(king.hp > king.max_hp * 0.5, "%s hồi máu" % id)
			"khoalinh":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.skill_left == 5.0), "khóa linh làm chậm kỹ năng")
			"oankhoc":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.stun > 0.0), "oan khốc làm choáng cả đội")
			"diachan":
				check(sim.heroes[0].stun > 0.0 and sim.heroes[2].stun == 0.0, "địa chấn chỉ choáng người đứng gần")
			"khihai":
				check(king.shield > 0.0 and king.fuse == Data.SWELL_TIME, "khí hải dựng khiên và bắt đầu phình")
			"kiemtoa":
				check(sim.heroes[0].stun >= Data.GRIP_TIME and sim.heroes[0].dotted("crush") and sim.heroes[1].stun == 0.0, "cự kiềm chỉ kẹp người đứng đầu")
			"loiphat":
				check(sim.heroes[2].stun >= Data.SMITE_STUN and sim.heroes[1].stun > 0.0 and sim.heroes[0].stun == 0.0, "lôi phạt đánh người có công cao nhất rồi nảy sang người kế bên")
			"machai":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.buff("weak") == Data.MURK_WEAK), "mặc hải làm cả đội đánh yếu đi")
			"sinhsinh":
				check(is_equal_approx(king.gain, Data.GROW_KING), "sinh sinh làm trùm lớn thêm")
			"mehon":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.asleep and u.stun >= Data.SLEEP_TIME), "mê hồn ru cả đội ngủ")
			"mihoac":
				check(sim.heroes[2].charm == Data.CHARM_TIME and sim.heroes[0].charm == 0.0, "mê tâm mê hoặc người có công cao nhất")
			"kiemvuc":
				check(sim.domain.source == king and sim.domain.left > 0.0, "tàn hồn mở kiếm vực")
			"tramthien":
				check(king.channel == Sim.CHARGE_TIME, "tàn hồn tụ lực trước khi chém")
			"tuongson":
				check(sim.titan.source == king and sim._prey(king).size() == 3, "tàn hồn dựng pháp tướng")
			"doannhac":
				check(king.windup == Sim.WINDUP_TIME, "đoạn nhạc lấy đà trước khi chém")
				sim._cleave(king)
				check(hurt.size() == 3 and king.hp < king.max_hp * 0.5, "đoạn nhạc đốt máu mình, chém trúng cả đội")
			"hoisinh":
				check(king.hp > king.max_hp * 0.5 and king.buff("immortal") > 0.0, "hồi sinh hồi máu và bất tử")
			"hoaphung":
				check(sim.phoenix.dir < 0.0, "hỏa phượng của tàn hồn bay về phía đội")
			"anhquy":
				check(sim.shades.source == king and king.hidden > 0.0, "tàn hồn tách bóng")
			"doclien":
				check(sim.lotus.source == king, "tàn hồn nở độc liên")
			"hopthe":
				check(sim.enemies.size() == 2 and sim.enemies[1].kind == "cuthu", "tàn hồn gọi cự thú")
			"mongdiep":
				check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.dream > 0.0 and u.stun > 0.0), "mộng điệp ru cả đội")
			"truyhon":
				check(king.hidden == Data.BOSS_CAMO and sim.shots.size() == 3, "truy hồn bắn ba mũi tên rồi ẩn mình")
		if id == "gieomam":
			check(sim.enemies.filter(func(e: Sim.Unit) -> bool: return e.kind == "mocdong" and e.seed > 0.0).size() == 2, "phùng xuân gọi hai Mộc Đồng mang hạt tái sinh")
		king.stun = 9.0
		_run_arena(sim, 0.9)
		if id in ["muadoc", "khoalinh", "oankhoc", "lannghien", "vanthu", "cuongsa", "machai"]:
			check(hurt.size() == 3, "%s đánh trúng cả đội" % id)
		if id == "truyhon":
			check(hurt.size() == 1, "truy hồn chỉ bắn một người: %s" % [hurt.keys()])
		if id == "docham":
			var stacks := sim.heroes[0].dots.filter(func(dot: Dictionary) -> bool: return dot.id == "poison").size()
			check(stacks == Data.VENOM_STACKS and hurt.size() == 1, "độc châm chích 3 phát vào người đứng đầu: %d tầng" % stacks)


## Every way of picking a team of 1 to 3 heroes.
func _all_teams() -> Array[Array]:
	var result: Array[Array] = []
	for mask in range(1, 1 << Data.HEROES.size()):
		var team: Array[int] = []
		for i in Data.HEROES.size():
			if mask & (1 << i):
				team.append(i)
		if team.size() <= Data.TEAM_MAX:
			result.append(team)
	return result


## Where enemies stop to hit the front hero, everyone in the team must be able to reach them, except
## melee heroes facing ranged enemies (they will chase).
func _test_reach() -> void:
	for team: Array in _all_teams():
		var s := State.new()
		s.team.assign(team)
		var sim := Sim.new(s)
		check(sim.heroes.size() == team.size(), "đội %s ra trận đủ người" % [team])
		var lead: float = sim.heroes.map(func(u: Sim.Unit) -> float: return u.front).max()
		for kind: String in Data.ENEMIES:
			if Data.ENEMIES[kind].has("mirror") or kind == "cuthu":
				# A founding master remnant soul only fights its own disciple one on one, see _test_trial.
				continue
			var boss: bool = Data.ENEMIES[kind].has("shot")
			var stop: float = lead + Data.ENEMIES[kind].range + (0.0 if boss else Data.ENEMY_REACH_SPREAD)
			for unit in sim.heroes:
				if unit.melee and kind in RANGED:
					continue
				check(unit.front + unit.reach >= stop, "đội %s: %s với tới %s" % [team, unit.kind, kind])


func _test_team() -> void:
	var s := State.new()
	check(s.team == [0, 1, 2] and s.bench() == [3, 4, 5], "đội ban đầu")
	check(not s.put_in_team(0, 1), "không thêm người đã có trong đội")
	check(s.put_in_team(1, 3) and s.team == [0, 3, 2] and s.bench() == [1, 4, 5], "thay người")
	check(s.drop_from_team(0) and s.team == [3, 2], "xóa người")
	check(s.drop_from_team(1) and s.team == [3], "xóa tới khi còn một người")
	check(not s.drop_from_team(0) and s.team == [3], "không xóa được người cuối cùng")
	check(s.put_in_team(1, 4) and s.put_in_team(2, 0) and s.team == [3, 4, 0], "thêm người")
	check(not s.put_in_team(3, 1) and s.team.size() == 3, "không quá 3 người")

	check(s.best_target(Gems.make(s.rng, "cong", 1, 6, 4)) in s.team, "ngọc chỉ gợi ý cho người trong đội")

	s.save_path = "user://sim_test_team.json"
	s.save()
	var loaded := State.new()
	loaded.save_path = s.save_path
	loaded.load_game()
	check(loaded.team == [3, 4, 0], "nạp đội hình %s" % [loaded.team])
	# Old save: only three heroes, no lineup yet.
	var data := s.to_dict()
	data.erase("team")
	data.heroes = data.heroes.slice(0, 3)
	for i in 3:
		data.heroes[i].level = 12 + i
		data.heroes[i].train = 9 - i
	for bad: Variant in [null, ["ai do", 5, "thuan", "thuan"], []]:
		if bad != null:
			data.team = bad
		var file := FileAccess.open(s.save_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
		loaded = State.new()
		loaded.save_path = s.save_path
		loaded.load_game()
		check(loaded.team == ([0] if bad is Array and bad.size() == 4 else [0, 1, 2]), "đội hình hỏng hoặc thiếu: %s" % [loaded.team])
		check(int(loaded.heroes[3].level) == 12 and int(loaded.heroes[4].level) == 12 and int(loaded.heroes[2].level) == 14 and int(loaded.heroes[3].train) == 7, "nhân vật mới bằng cấp người thấp nhất")
	DirAccess.remove_absolute(s.save_path)

	# Swapping heroes mid-battle: HP is kept, the newcomer runs in from the left edge.
	var sim := _arena({"slime": 600.0})
	s = sim.state
	var archer := sim.heroes[1]
	archer.hp = archer.max_hp * 0.3
	s.put_in_team(1, 3)
	sim.step(1.0 / 30.0)
	check(sim.heroes[1].kind == "anh" and sim.heroes[1].x < 0.0 and sim.enemies.size() == 1, "người mới vào giữa trận")
	_run_arena(sim, 3.0)
	check(sim.heroes[1].x >= sim.heroes[1].home, "người mới chạy tới chỗ của mình")
	s.put_in_team(1, 1)
	sim.step(1.0 / 30.0)
	check(sim.heroes[1] == archer and archer.hp < archer.max_hp * 0.6, "đổi ra đổi vào không hồi đầy máu")
	# With one hero left, falling still counts as a loss.
	s.drop_from_team(2)
	s.drop_from_team(0)
	sim.step(1.0 / 30.0)
	sim.heroes[0].hp = 0.1
	sim.heroes[0].max_hp = 0.1
	_run_arena(sim, 8.0)
	check(sim.phase == Sim.Phase.WIPED or not s.settings.auto_advance, "đội một người gục là thua")


func _test_assassin() -> void:
	var s := State.new()
	s.team.assign([0, 3])
	var sim := _arena({"slime": 380.0, "ran": 470.0}, s)
	var assassin := sim.heroes[1]
	for foe in sim.enemies:
		foe.speed = 0.0
	assassin.x = assassin.front
	assassin.skill_left = 0.0
	var snake := sim.enemies[1]
	sim.step(1.0 / 30.0)
	check(assassin.x > snake.x and assassin.hidden > 0.0 and snake.hp < snake.max_hp, "Dạ Ảnh hiện ra sau lưng quái đánh xa")
	check(sim._pick_target(snake, sim.friends()) == sim.heroes[0], "đang ẩn thân thì không bị nhắm tới")
	sim.heroes[0].dead = true
	check(sim._pick_target(snake, sim.friends()) == assassin, "không còn ai khác thì vẫn bị nhắm")
	sim.heroes[0].dead = false
	snake.hp = 0.0
	snake.dead = true
	_run_arena(sim, 5.0)
	check(assassin.x <= assassin.front + 0.1 and not assassin.returning, "đánh xong thì rút về hàng: %.0f" % assassin.x)


func _test_summoner() -> void:
	var s := State.new()
	s.team.assign([4])
	var sim := _arena({"heo": 600.0}, s)
	var owner := sim.heroes[0]
	sim.enemies[0].atk = 0.0
	for count in [1, 2, 3, 3]:
		owner.skill_left = 0.0
		sim.enemies[0].x = 480.0
		for tick in 150:
			sim.step(1.0 / 30.0)
			if owner.skill_left > 0.0:
				break
		check(sim.pets.size() == count, "gọi được %d linh thú, có %d" % [count, sim.pets.size()])
	var hurt := sim.enemies[0].hp
	owner.atk = 0.0
	owner.stun = 99.0
	_run_arena(sim, 4.0)
	check(sim.enemies[0].hp < hurt, "linh thú tự đánh")
	check(sim._pick_target(sim.enemies[0], sim.friends()) in sim.pets, "linh thú đứng trước đỡ đòn")
	var kills := s.kills
	var money := s.gold
	sim._kill(sim.pets[0])
	sim.step(1.0 / 30.0)
	check(sim.pets.size() == 2 and s.kills == kills and s.gold == money, "linh thú chết không cho thưởng")
	s.put_in_team(1, 0)
	s.drop_from_team(0)
	sim.step(1.0 / 30.0)
	check(sim.pets.is_empty(), "Thanh Loan rời đội thì linh thú đi theo")


## A battle with only the given enemies, very thick HP so nobody dies.
func _arena(kinds: Dictionary, s: State = null) -> Sim:
	var sim := Sim.new(s if s != null else State.new())
	sim.phase = Sim.Phase.FIGHT
	for hero in sim.heroes:
		hero.max_hp = 1e9
		hero.hp = 1e9
	for kind: String in kinds:
		var foe := Sim.Unit.new()
		foe.kind = kind
		foe.info = Data.ENEMIES[kind]
		foe.x = kinds[kind]
		foe.max_hp = 1e9
		foe.hp = 1e9
		foe.reach = Data.ENEMIES[kind].range
		foe.interval = Data.ENEMIES[kind].interval
		foe.speed = Data.ENEMIES[kind].speed * Data.ENEMY_PACE
		sim.enemies.append(foe)
	return sim


func _run_arena(sim: Sim, seconds: float) -> void:
	for tick in int(seconds * 30.0):
		sim.step(1.0 / 30.0)


func _test_chase() -> void:
	var sim := _arena({"ran": 600.0})
	var tank := sim.heroes[0]
	var before_hit := [0.0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.unit == tank and before_hit[0] == 0.0:
			before_hit[0] = tank.x)
	_run_arena(sim, 12.0)
	var snake := sim.enemies[0]
	check(before_hit[0] > 0.0 and before_hit[0] <= 321.0, "chưa bị bắn thì chưa đuổi")
	check(tank.x > 321.0 and absf(snake.x - tank.x) <= tank.reach, "bị rắn bắn thì áp sát: %.0f và %.0f" % [tank.x, snake.x])
	var hurt := snake.hp
	tank.cooldown = 0.0
	for hero in [sim.heroes[1], sim.heroes[2]]:
		hero.dead = true
		hero.revive = 99.0
	_run_arena(sim, 2.0)
	check(snake.hp < hurt, "tự Bàn Thạch chém được rắn")
	snake.hp = 0.1
	snake.max_hp = 0.1
	for tick in 90:
		if sim.phase == Sim.Phase.WALK:
			break
		sim.step(1.0 / 30.0)
	check(sim.phase == Sim.Phase.WALK and not tank.chasing, "hạ rắn thì hết đợt")
	while sim.phase == Sim.Phase.WALK:
		sim.step(1.0 / 30.0)
	check(tank.x == tank.home, "về hàng trước khi đợt sau ra")

	# While a melee enemy is in reach, hit it first; don't leave the line.
	sim = _arena({"slime": 400.0, "ran": 480.0})
	_run_arena(sim, 10.0)
	check(sim.heroes[0].chasing and sim.heroes[0].x <= 321.0, "đang có quái áp sát thì giữ hàng")
	sim.enemies[0].hp = 0.1
	_run_arena(sim, 3.0)
	check(sim.heroes[0].x > 321.0 and absf(sim.enemies[0].x - sim.heroes[0].x) <= sim.heroes[0].reach, "dọn xong thì đuổi rắn")


## The best gear picked up in a scene plus the level at that point must be enough to clear the next scene.
func _test_late_balance() -> void:
	for d in range(0, 150):
		check_quiet(Data.enemy_hp(d + 1) > Data.enemy_hp(d) and Data.enemy_atk(d + 1) > Data.enemy_atk(d), "Quái chặng sau luôn mạnh hơn (%d)" % d)
	for level in range(1, 150):
		check_quiet(Data.xp_need(level + 1) > Data.xp_need(level), "Cấp sau luôn cần nhiều kinh nghiệm hơn (%d)" % level)
	check(is_equal_approx(Data.enemy_hp(49), 30.0 * pow(Data.HP_STEP[0], 49)) and is_equal_approx(Data.xp_need(60), 45.0 * pow(1.24, 59)), "Màn 1 giữ nguyên độ khó")
	var wins := 0
	for seed_value in 6:
		var s := State.new()
		s.rng.seed = seed_value
		s.settings.auto_equip = false
		s.settings.auto_advance = false
		s.team.assign([3, 1, 4])
		for i in s.team:
			s.heroes[i].level = 72
			s.heroes[i].train = 80
			_dress(s, i, 2, 2, 6)
		s.night = 14
		var sim := Sim.new(s)
		s.changed.connect(sim.refresh_stats)
		var result := [""]
		sim.event.connect(func(kind: String, _info: Dictionary) -> void:
			if kind in ["wipe", "box_open"] and result[0] == "":
				result[0] = kind)
		for tick in 30 * 900:
			sim.step(1.0 / 30.0)
			if result[0] != "":
				break
		wins += int(result[0] == "box_open")
	check(wins >= 5, "Đủ bộ ngọc Bảo 2 sao +6 thì qua được 2-4 (%d/6)" % wins)


func check_quiet(ok: bool, label: String) -> void:
	if not ok:
		check(false, label)


func _test_level_gain() -> void:
	var s := State.new()
	s.team.assign([1])
	s.heroes[1].level = 5
	_dress(s, 1, 1, 2, 3)
	var sim := _arena({"slime": 700.0}, s)
	var seen: Array[Dictionary] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "level":
			seen.append(info))
	var before := s.hero_stats(1)
	s.heroes[1].xp = Data.xp_need(5) - 0.001
	sim._kill(sim.enemies[0])
	var after := s.hero_stats(1)
	check(s.heroes[1].level > 5 and seen.size() == 1, "Hạ quái đủ kinh nghiệm thì báo lên tầng một lần")
	check(is_equal_approx(seen[0].hp, after.hp - before.hp) and seen[0].hp > 0.0, "Báo đúng số máu tăng thêm")
	check(is_equal_approx(seen[0].atk, after.atk - before.atk) and seen[0].atk > 0.0, "Báo đúng số công tăng thêm")
	check(Data.fmt_gain(0.77) == "+0.8" and Data.fmt_gain(9.97) == "+9" and Data.fmt_gain(2169.0) == "+2.2K", "Số tăng thêm không hiện thành +0")


func _test_skill_range() -> void:
	for i in Data.HEROES.size():
		var base: Dictionary = Data.HEROES[i]
		if not Skills.is_active(base.id):
			# The body cultivator's moves come with normal strikes and have no range of their own.
			continue
		check(Skills.node(base.id).range >= base.range, "%s: tầm kỹ năng không ngắn hơn đòn thường" % Loc.t(base.name))
		var s := State.new()
		s.team.assign([i])
		var sim := _arena({"slime": 700.0}, s)
		var casts := [0]
		sim.event.connect(func(kind: String, info: Dictionary) -> void:
			if kind == "skill" and info.unit == sim.heroes[0]:
				casts[0] += 1)
		var hero := sim.heroes[0]
		var foe := sim.enemies[0]
		foe.speed = 0.0
		foe.reach = 1.0
		hero.skill_left = 0.0
		_run_arena(sim, 5.0)
		check(casts[0] == 0 and hero.skill_left == 0.0, "%s giữ kỹ năng khi chưa ai trong tầm" % Loc.t(base.name))
		foe.x = hero.x + Skills.node(base.id).range + 5.0
		sim.step(0.0)
		check(casts[0] == 0, "%s: ngoài tầm một chút vẫn giữ" % Loc.t(base.name))
		foe.x = hero.x + Skills.node(base.id).range - 1.0
		sim.step(0.0)
		check(casts[0] == 1, "%s dùng ngay khi có quái trong tầm" % Loc.t(base.name))


## Boxes only come from killing a boss, and quitting while a box is opening doesn't lose the items.
func _test_box() -> void:
	var s := State.new()
	s.settings.auto_equip = false
	s.best_depth = 4
	s.stage = 5
	for hero in s.heroes:
		hero.level = 30
	var sim := Sim.new(s)
	var intro := false
	for tick in 30 * 240:
		sim.step(1.0 / 30.0)
		intro = intro or sim.phase == Sim.Phase.INTRO
		if sim.phase == Sim.Phase.BOX:
			break
		check(s.bag.is_empty(), "không có đồ trước khi hạ trùm")
	check(intro and sim.phase == Sim.Phase.BOX and sim.box_items.size() == Gems.BOX_GEMS + 1, "có cảnh trùm rồi tới hộp")
	check(sim.box_items.any(func(item: Dictionary) -> bool: return int(item.get("rarity", 0)) >= 1), "hộp có ít nhất một viên từ phẩm Linh")
	sim.claim_box()
	sim.claim_box()
	check(s.bag.size() == Gems.BOX_GEMS and s.dust == Gems.BOX_DUST and s.night == 2 and s.stage == 1, "nhận hộp đúng một lần và sang cảnh 1-2")


func _test_theme() -> void:
	const BASIC := ["slime", "soi", "doi", "ran", "heo", "nhayvuong", "langvuong", "docvuong", "xavuong", "truvuong", "sonquan"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var dark := {}
	var dry := {}
	var wet := {}
	var wood := {}
	var hot := {}
	for night in range(1, 61):
		check(Data.night_name(night) != "", "cảnh %d có tên" % night)
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			for wave in range(1, Data.WAVES_PER_STAGE + 1):
				for repeat in 10:
					for entry in Data.wave_enemies(night, stage, wave, rng):
						if Data.is_desert(night):
							dry[entry.kind] = true
						elif Data.is_ocean(night):
							wet[entry.kind] = true
						elif Data.is_forest(night):
							wood[entry.kind] = true
						elif Data.is_volcano(night):
							hot[entry.kind] = true
						elif Data.is_day(night):
							check(entry.kind in BASIC, "cảnh %d chỉ có thú hoang, gặp %s" % [night, entry.kind])
						else:
							dark[entry.kind] = true
	check(dark.keys().all(func(kind: String) -> bool: return not kind in BASIC) and dark.size() == 7, "màn buổi tối là tà vật")
	check(dry.keys().all(func(kind: String) -> bool: return not kind in BASIC and not dark.has(kind)) and dry.size() == 13, "màn sa mạc có 7 quái, 5 trùm và đại trùm riêng: %s" % [dry.keys()])
	check(wet.keys().all(func(kind: String) -> bool: return not kind in BASIC and not dark.has(kind) and not dry.has(kind)) and wet.size() == 13, "màn đại dương có 7 quái, 5 trùm và đại trùm riêng: %s" % [wet.keys()])
	check(wood.keys().all(func(kind: String) -> bool: return not kind in BASIC and not dark.has(kind) and not dry.has(kind) and not wet.has(kind)) and wood.size() == 13, "màn rừng già có 7 quái, 5 trùm và đại trùm riêng: %s" % [wood.keys()])
	check(hot.keys().all(func(kind: String) -> bool: return not kind in BASIC and not dark.has(kind) and not dry.has(kind) and not wet.has(kind) and not wood.has(kind)) and hot.size() == 13, "màn núi lửa có 7 quái, 5 trùm và đại trùm riêng: %s" % [hot.keys()])
	for hero in Data.HEROES:
		check(Sprites.frames(hero.id).size() > 0, "hình %s" % hero.id)
	# Every scene boss must have its own picture (not a recoloured normal enemy) and an attack pose of the same frame size.
	for night in range(1, 61):
		var king := Data.boss_kind(night)
		if Data.is_finale(night):
			continue
		var own: Dictionary = Sprites.BossArt.ART.get(king, Sprites.VolcanoArt.ART.get(king, {}))
		check(not Sprites.ART.has(king) and not own.is_empty() and not own.has("base") and own.frames.size() >= 2, "trùm %s có hình riêng" % king)
		check(Sprites.has(king + "_danh") and Sprites.frames(king)[0].get_size() == Sprites.frames(king + "_danh")[0].get_size(), "trùm %s có dáng ra đòn cùng khổ" % king)
	for kind: String in Data.ENEMIES:
		check(Sprites.frames(kind).size() > 0 and Sprites.frames(kind, true).size() > 0, "hình %s" % kind)


func _test_realms() -> void:
	var names := {
		[0, 1]: "Luyện Khí tầng 1", [0, 3]: "Luyện Khí tầng 1", [0, 4]: "Luyện Khí tầng 2", [0, 29]: "Luyện Khí tầng 10",
		[0, 30]: "Luyện Khí đại viên mãn", [1, 30]: "Trúc Cơ sơ kỳ", [1, 39]: "Trúc Cơ sơ kỳ", [1, 40]: "Trúc Cơ trung kỳ",
		[1, 50]: "Trúc Cơ hậu kỳ", [1, 59]: "Trúc Cơ hậu kỳ", [1, 60]: "Trúc Cơ đại viên mãn", [2, 60]: "Kim Đan sơ kỳ",
		[5, 151]: "Luyện Hư sơ kỳ", [5, 180]: "Luyện Hư đại viên mãn", [6, 195]: "Hợp Thể trung kỳ", [7, 239]: "Đại Thừa hậu kỳ", [8, 269]: "Độ Kiếp hậu kỳ", [8, 270]: "Độ Kiếp đại viên mãn",
	}
	for key: Array in names:
		check(Data.realm_name(key[0], key[1]) == names[key], "%s là %s, có %s" % [key, names[key], Data.realm_name(key[0], key[1])])
	for level in range(2, 181):
		@warning_ignore("integer_division")
		var realm := (level - 2) / 30
		var gain := Data.growth(realm, level) / Data.growth(realm, level - 1)
		check(is_equal_approx(gain, Data.LAYER_GAIN[1] if level <= 30 and Data.is_milestone(level) else Data.PHASE_GAIN[1] if Data.is_milestone(level) else Data.LAYER_GAIN[0] if level <= 30 else Data.PHASE_GAIN[0]), "cấp %d tăng đúng mức: %.3f" % [level, gain])
	check(range(2, 31).filter(Data.is_milestone) == [4, 7, 10, 13, 16, 19, 22, 25, 28, 30], "Luyện Khí vượt tầng mỗi 3 cấp")

	var s := State.new()
	s.heroes[0].level = 29
	s.add_xp(0, 1e12)
	check(int(s.heroes[0].level) == 30 and s.heroes[0].xp == 0.0 and s.at_bottleneck(0), "dừng ở cấp 30 với 0 kinh nghiệm")
	check(not s.add_xp(0, 1e12) and s.heroes[0].xp == 0.0, "đại viên mãn thì không nhận kinh nghiệm")
	check(s.next_breaker() == 0 and not s.break_through(0), "chưa có đan thì chưa đột phá được")
	s.pills[0] = 2
	s.pills[1] = 1
	check(not s.break_through(1), "chưa đủ cấp thì không dùng được đan")
	var preview := s.stats_after_break(0)
	var before := s.hero_stats(0)
	var seen := []
	s.broke.connect(func(index: int, gain: Dictionary) -> void: seen.append([index, gain]))
	check(s.break_through(0) and s.pills[0] == 1 and s.pills[1] == 1, "đột phá tốn đúng một viên")
	check(int(s.heroes[0].level) == 30 and int(s.heroes[0].realm) == 1 and s.hero_stats(0) == preview, "vẫn cấp 30, chỉ số như đã báo trước")
	check(is_equal_approx(preview.hp, before.hp * 2.0) and seen.size() == 1 and seen[0][1].atk > 0.0, "phần thưởng đột phá lớn")
	check(not s.break_through(0), "không đột phá hai lần ở cùng một cấp")
	s.add_xp(0, Data.xp_need(30) + 1.0)
	check(int(s.heroes[0].level) == 31, "đột phá xong lại nhận kinh nghiệm")
	s.heroes[0].level = 180
	s.heroes[0].realm = Data.REALMS.size() - 1
	s.heroes[0].level = Data.level_cap(Data.REALMS.size() - 1)
	check(s.at_cap(0) and not s.at_bottleneck(0) and s.next_breaker() == -1, "Độ Kiếp viên mãn là hết đường")


func _test_secret() -> void:
	check(Alchemy.SECRETS.size() == Data.REALMS.size() - 1 and Alchemy.PILLS.size() == Alchemy.SECRETS.size() and Alchemy.HERBS.size() == Alchemy.PILLS.size() * 2, "đủ bí cảnh, đan và linh thảo")
	for info in Alchemy.SECRETS:
		check(info.scenes.size() == Alchemy.SCENES and info.bosses.size() == Alchemy.SCENES, "%s đủ cảnh và trùm" % Loc.t(info.name))
		for king: Array in info.bosses:
			check(Data.ENEMIES[king[0]].has("skill"), "%s có kỹ năng" % king[1])
		for kind: String in info.pool:
			check(Data.ENEMIES.has(kind), "%s có trong danh sách quái" % kind)
	for loot: Dictionary in [{"kind": "gold", "count": 5}] + range(Alchemy.PILLS.size()).map(func(i: int) -> Dictionary: return {"kind": "core", "id": i}) + range(Alchemy.HERBS.size()).map(func(i: int) -> Dictionary: return {"kind": "herb", "id": i, "years": 3}) + range(Alchemy.HERBS.size()).map(func(i: int) -> Dictionary: return {"kind": "seed", "id": i}) + range(Alchemy.PILLS.size()).map(func(i: int) -> Dictionary: return {"kind": "recipe", "id": i}):
		var about := Alchemy.describe(loot)
		check(Sprites.goods_icon(about.icon, about.tint).get_size() == Vector2(14, 14), "%s có hình" % about.name)

	var s := State.new()
	s.rng.seed = 3
	s.settings.auto_equip = false
	s.best_depth = 12
	s.go_to(3)
	check(not s.enter_secret(1, 1) and not s.enter_secret(0, 2), "thiếu cảnh giới hoặc chưa mở thì không vào được")
	s.heroes[0].realm = 1
	check(not s.enter_secret(1, 1), "cả đội phải đủ cảnh giới")
	s.heroes[0].realm = 2
	check(s.enter_secret(0, 1), "cảnh giới cao vào được nơi thấp")
	for i in s.heroes.size():
		s.heroes[i].realm = 1
		s.heroes[i].level = 45
	var levels := s.heroes.map(func(h: Dictionary) -> float: return h.xp + h.level)
	var sim := Sim.new(s)
	s.changed.connect(sim.refresh_stats)
	var box := []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "box_open":
			box.append(info.items.duplicate())
		if kind in ["coin", "level"]:
			check(false, "bí cảnh không cho %s" % kind))
	for tick in 30 * 600:
		sim.step(1.0 / 30.0)
		check(sim.enemies.all(func(e: Sim.Unit) -> bool: return e.tint != Color.WHITE), "quái bí cảnh có màu riêng")
		if box.size() == 2 and sim.phase == Sim.Phase.WALK:
			break
	check(box.size() == 2 and box[0].size() == 3 and s.secret == 0 and s.secret_scene == 1 and s.secret_open[0] == 2, "hạ trùm thì mở cảnh 2 và lặp lại cảnh 1")
	check(levels == s.heroes.map(func(h: Dictionary) -> float: return h.xp + h.level) and s.bag.is_empty(), "không có kinh nghiệm hay trang bị")
	check(s.night == 3 and s.best_depth == 12, "đường chính giữ nguyên")
	s.enter_secret(0, 2)
	s.on_party_wiped()
	check(s.secret == 0 and s.secret_scene == 1, "thua thì lùi một cảnh")
	s.on_party_wiped()
	check(s.secret == -1 and s.night == 3 and s.stage == 1 and s.settings.auto_advance, "thua cảnh đầu thì về đường chính")
	s.enter_secret(0, 1)
	s.go_to(2)
	check(s.secret == -1 and s.night == 2, "chọn cảnh trên đường chính thì rời bí cảnh")
	s.enter_secret(0, 1)
	s.heroes[3].realm = 0
	s.put_in_team(0, 3)
	check(s.secret == 0, "người Luyện Khí vẫn ở lại được bí cảnh Luyện Khí")
	s.heroes[1].realm = 1
	s.heroes[2].realm = 1
	s.put_in_team(0, 0)
	s.enter_secret(1, 1)
	s.put_in_team(0, 3)
	check(s.secret == -1, "thay người chưa đủ cảnh giới thì cả đội ra ngoài")
	# Leaving while a box is opening still gives all the items.
	s.put_in_team(0, 0)
	s.enter_secret(0, 1)
	sim.step(1.0 / 30.0)
	s.cores.fill(0)
	sim.phase = Sim.Phase.BOX
	sim.timer = 3.0
	sim.box_items.assign([{"kind": "core", "id": 0}, {"kind": "core", "id": 0}])
	s.secret_open[0] = 1
	s.leave_secret()
	sim.step(1.0 / 30.0)
	check(s.cores[0] == 2 and s.secret_open[0] == 2 and s.best_depth == 12, "rời đi giữa lúc mở hộp không mất đồ")

	# Recipes: at most once, and guaranteed after a few bosses.
	var worst := 0
	for seed_value in 200:
		var t := State.new()
		t.rng.seed = seed_value
		var tries := 0
		while not t.recipes[0] and tries < 50:
			tries += 1
			var loots := t.roll_secret_box(0, 1)
			check(loots.size() == 3 and loots.filter(func(l: Dictionary) -> bool: return l.kind == "recipe").size() <= 1, "mỗi hộp nhiều nhất một đan phương")
			for loot in loots:
				t.gain_loot(loot)
			t._open_secret_scene(0, 1)
		worst = maxi(worst, tries)
		for k in 20:
			check(t.roll_secret_box(0, 5).all(func(l: Dictionary) -> bool: return l.kind != "recipe"), "đã học thì không rơi nữa")
	check(worst == Alchemy.RECIPE_PITY, "chậm nhất %d trùm là có đan phương" % worst)


## Realms from Void Refining up: figures increase, old saves carry on, the bosses of the three new secret realms fight normally.
func _test_new_realms() -> void:
	for i in range(1, Alchemy.PILLS.size()):
		var old := Alchemy.PILLS[i - 1]
		var pill := Alchemy.PILLS[i]
		check(pill.need[0] > old.need[0] and pill.need[1] > old.need[1] and pill.cores >= old.cores and pill.chance < old.chance, "%s khó luyện hơn đan trước" % Loc.t(pill.name))
		check(Alchemy.SECRETS[i].depth - Alchemy.SECRETS[i - 1].depth == Data.LEVELS_PER_REALM and Alchemy.SECRETS[i].level - Alchemy.SECRETS[i - 1].level in [30, 32], "%s sâu hơn đúng một cảnh giới" % Loc.t(Alchemy.SECRETS[i].name))
		check(pill.need[0] * 2 < Alchemy.MAX_YEARS, "cây già gấp đôi vẫn dưới mức tối đa")
	var looks := {}
	for i in Alchemy.HERBS.size():
		looks[Alchemy.HERBS[i].icon + Alchemy.HERBS[i].color] = true
	check(looks.size() == Alchemy.HERBS.size(), "mỗi thảo dược một hình")
	# A save from the previous version has only 5 pill types and 6 realms.
	var s := State.new()
	s.save_path = "user://save_realmtest.json"
	var data := s.to_dict().duplicate(true)
	for key: String in ["secret_open", "recipe_wait", "cores", "pills", "recipes", "fails"]:
		data[key] = data[key].slice(0, 5)
	data.seeds = [1, 0, 2, 1, 0, 0, 2, 0, 7, 8]
	data.recipes = [true, true, true, true, true]
	data.cores = [0, 0, 2, 1, 10]
	data.pills = [0, 0, 0, 0, 2]
	data.secret_open = [5, 5, 5, 5, 4]
	for i in 5:
		data.heroes[i].level = [120, 150, 151, 180, 139][i]
		data.heroes[i].realm = [3, 4, 5, 5, 4][i]
	_write(s.save_path, data)
	s.load_game()
	check(s.heroes.map(func(h: Dictionary) -> int: return int(h.realm)) == [3, 4, 5, 5, 4, 0] and s.realm_text(3) == "Luyện Hư đại viên mãn", "bản lưu cũ giữ nguyên bậc, Đại Thừa cũ thành Luyện Hư")
	check(s.seeds.slice(8, 11) == [7, 8, 0] and s.cores == [0, 0, 2, 1, 10, 0, 0, 0] and s.pills[4] == 2 and s.recipes == [true, true, true, true, true, false, false, false] and s.secret_open == [5, 5, 5, 5, 4, 1, 1, 1], "nguyên liệu, đan phương và bí cảnh cũ còn nguyên")
	check(s.break_through(1) and s.realm_text(1) == "Luyện Hư sơ kỳ" and s.at_bottleneck(3), "đan cũ dùng để lên Luyện Hư, người viên mãn đi tiếp được")
	DirAccess.remove_absolute(s.save_path)
	for secret in range(5, Alchemy.SECRETS.size()):
		for scene in range(1, Alchemy.SCENES + 1):
			var play := State.new()
			play.rng.seed = secret * 100 + scene
			for hero in play.heroes:
				hero.realm = secret
				hero.level = secret * 30 + 20
			play.secret_open[secret] = Alchemy.SCENES
			check(play.enter_secret(secret, scene), "vào %s cảnh %d" % [Loc.t(Alchemy.SECRETS[secret].name), scene])
			play.secret_stage = Alchemy.STAGES
			var sim := Sim.new(play)
			sim.wave = Data.WAVES_PER_STAGE
			var skills := [0]
			sim.event.connect(func(kind: String, info: Dictionary) -> void:
				if kind == "skill" and info.unit.is_boss():
					skills[0] += 1)
			_run_arena(sim, Sim.NIGHT_TITLE_TIME + Sim.INTRO_TIME + 1.0)
			var king := sim.boss()
			var wanted: Array = Alchemy.SECRETS[secret].bosses[scene - 1]
			check(king != null and king.kind == wanted[0], "trùm %s ra trận" % Loc.t(wanted[1]))
			if king == null:
				continue
			for unit in sim.heroes + [king]:
				unit.max_hp = 1e15
				unit.hp = 1e15
			_run_arena(sim, 25.0)
			check(skills[0] > 0 and not king.dead, "%s dùng kỹ năng %d lần" % [Loc.t(wanted[1]), skills[0]])


func _test_garden() -> void:
	var s := State.new()
	var now := [5e8]
	s.clock = func() -> float: return now[0]
	check(not s.plant(0, 0), "không có hạt thì không trồng được")
	s.seeds[0] = 3
	s.seeds[1] = 1
	check(s.plant(0, 0) and s.plant(1, 1) and not s.plant(0, 0) and s.seeds[0] == 2, "mỗi ô một cây")
	check(not s.harvest(0), "chưa được 1 năm thì chưa thu hoạch")
	now[0] += 60.0
	check(s.plot_years(0) == 6, "1 phút = 6 năm")
	now[0] += 540.0
	check(s.harvest(0) and s.herbs[0] == {"id": 0, "years": 60} and s.garden[0].is_empty(), "thu hoạch kèm số năm")
	now[0] -= 9999.0
	check(s.plot_years(1) == 0, "đồng hồ máy bị chỉnh lùi thì không âm")
	now[0] += 9999.0
	s.harvest(1)
	check(not s.brew(0) and s.herbs.size() == 2, "chưa có đan phương thì không luyện được")
	s.recipes[0] = true
	s.cores[0] = 1
	check(not s.can_brew(0), "thiếu yêu đan")
	s.cores[0] = 2
	check(s.can_brew(0) and s.brew_chance(0) == {"base": 70, "age": 10, "luck": 0, "total": 80}, "tỉ lệ thành công %s" % s.brew_chance(0))
	s.herbs[0].years = 59
	check(not s.can_brew(0), "cây chưa đủ tuổi")
	var wins := 0
	for k in 2000:
		s.herbs.assign([{"id": 0, "years": 60}, {"id": 1, "years": 30}, {"id": 0, "years": 90}])
		s.cores[0] = 2
		s.fails[0] = 0
		s.rng.seed = k * 7919
		wins += int(s.brew(0))
		check(s.herbs == [{"id": 0, "years": 60}] and s.cores[0] == 0, "thành hay bại đều tốn nguyên liệu, dùng cây già nhất")
	check(absf(wins / 2000.0 - 0.75) < 0.04 and s.pills[0] == wins, "luyện đúng tỉ lệ: %.3f" % (wins / 2000.0))
	s.pills[0] = 0
	s.fails[0] = 3
	check(int(s.brew_chance(0).total) == 100, "hỏng nhiều lần thì chắc thành")
	var order := s.pill_steps(0).map(func(step: Dictionary) -> bool: return step.done)
	check(order == [true, false, false, false, false], "các bước hướng dẫn theo đúng tình trạng %s" % [order])


func _test_field() -> void:
	var s := State.new()
	var now := [5e8]
	s.clock = func() -> float: return now[0]
	# A hero with no training at all can still upgrade the Spirit Field at every level: the spirit stone price never
	# exceeds the purse capacity.
	for level in range(1, Alchemy.FIELD_MAX):
		s.field_level = level
		s.cores[level - 1] = Alchemy.FIELD_CORES
		s.gold = INF
		var price := minf(float(Alchemy.field_cost(level).gold), Data.purse(0))
		check(s.purse() == Data.purse(0) and float(s.field_cost().gold) == price, "giá nâng Linh Điền lên cấp %d không vượt quá túi: %s" % [level + 1, s.field_cost()])
		check(s.upgrade_field() and s.field_level == level + 1 and s.gold == Data.purse(0) - price, "túi nhỏ vẫn nâng được Linh Điền lên cấp %d" % (level + 1))
	s.field_level = 1
	s.cores.fill(0)
	s.gold = 0.0
	# From here on test the base price, so make the purse very large.
	s.heroes[0].train = Data.MAX_TRAIN
	check(s.field_cost() == Alchemy.field_cost(1), "túi đủ rộng thì trả đúng giá gốc")
	check(s.field_level == 1 and is_equal_approx(Alchemy.field_speed(1), 6.0) and is_equal_approx(Alchemy.field_speed(6), 12.0) and is_equal_approx(Alchemy.field_speed(Alchemy.FIELD_MAX), 15.6) and Alchemy.FIELD_MAX == Alchemy.PILLS.size() + 1, "cấp 1 như cũ, cấp 6 nhanh gấp đôi, mỗi bậc yêu đan một cấp")
	s.seeds[0] = 1
	s.plant(0, 0)
	now[0] += 605.0
	check(s.plot_years(0) == 60, "trước khi nâng: %d năm" % s.plot_years(0))
	s.gold = 1e15
	check(not s.can_upgrade_field() and not s.upgrade_field(), "thiếu yêu đan thì không nâng được")
	s.cores[0] = 6
	s.gold = float(Alchemy.field_cost(1).gold) - 1.0
	check(not s.upgrade_field() and s.cores[0] == 6 and s.field_level == 1, "thiếu linh thạch thì không nâng, không mất gì")
	s.gold += 11.0
	check(s.upgrade_field() and s.field_level == 2 and s.cores[0] == 1 and s.gold == 10.0, "nâng cấp trừ đúng giá")
	check(s.plot_years(0) == 60, "nâng xong cây giữ nguyên số năm: %d" % s.plot_years(0))
	now[0] += 600.0
	check(s.plot_years(0) == 132, "10 phút sau thêm 72 năm: %d" % s.plot_years(0))
	s.save_path = "user://save_fieldtest.json"
	s.save()
	var back := State.new()
	back.clock = s.clock
	back.save_path = s.save_path
	back.load_game()
	check(back.field_level == 2 and back.plot_years(0) == 132, "lưu và nạp cấp Linh Điền, cây còn %d năm" % back.plot_years(0))
	var data := s.to_dict().duplicate(true)
	data.erase("field_level")
	data.garden = [{"id": 0, "at": int(now[0]) - 600}, {"id": 1, "at": int(now[0]), "years": "x"}, {"id": 1, "at": int(now[0]), "years": -5}]
	_write(s.save_path, data)
	back.load_game()
	check(back.field_level == 1 and back.plot_years(0) == 60 and back.plot_years(1) == 0 and back.plot_years(2) == 0, "bản lưu cũ là cấp 1, số năm hỏng thì bỏ qua")
	data.field_level = 99
	_write(s.save_path, data)
	back.load_game()
	check(back.field_level == Alchemy.FIELD_MAX, "cấp quá lớn thì về tối đa")
	DirAccess.remove_absolute(s.save_path)
	var last := 0.0
	for level in range(s.field_level, Alchemy.FIELD_MAX):
		var cost := Alchemy.field_cost(level)
		check(cost.core == level - 1 and cost.gold > last and cost.gold < Data.max_gold(), "giá lên cấp %d: %s" % [level + 1, cost])
		last = cost.gold
		s.cores[cost.core] = cost.cores
		s.gold = cost.gold
		check(s.upgrade_field(), "lên cấp %d" % (level + 1))
	s.gold = 1e30
	s.cores.fill(99)
	check(s.field_level == Alchemy.FIELD_MAX and Alchemy.field_cost(s.field_level).is_empty() and not s.upgrade_field() and s.cores.min() == 99, "tối đa thì không nâng nữa")
	s.reset()
	check(s.field_level == 1, "chơi lại từ đầu thì về cấp 1")


func _test_merge_goods() -> void:
	var s := State.new()
	var seed0 := {"kind": "seed", "id": 0}
	s.seeds[0] = 10
	check(s.merge_times(seed0) == 0 and not s.merge_goods(seed0) and s.seeds[0] == 10, "chưa có đan phương bậc trên thì không ghép")
	s.recipes[1] = true
	check(s.merge_times(seed0) == 3 and not s.merge_goods(seed0, 4) and not s.merge_goods(seed0, 0), "ghép tối đa 3 lần")
	check(s.merge_goods(seed0) and s.seeds[0] == 7 and s.seeds[2] == 1 and s.seeds[3] == 0, "vị chính ghép ra vị chính bậc trên")
	check(s.merge_goods(seed0, 2) and s.seeds[0] == 1 and s.seeds[2] == 3 and not s.merge_goods(seed0), "ghép hết một lượt")
	check(not s.merge_goods({"kind": "seed", "id": 2}), "đan phương bậc 3 chưa có thì dừng ở bậc 2")
	s.cores[0] = 3
	check(s.merge_goods({"kind": "core", "id": 0}) and s.cores[0] == 0 and s.cores[1] == 1, "ghép yêu đan")
	s.recipes.fill(true)
	s.seeds.fill(9)
	s.cores.fill(9)
	for loot: Dictionary in [{"kind": "seed", "id": 14}, {"kind": "seed", "id": 15}, {"kind": "core", "id": 7}, {"kind": "pill", "id": 0}, {"kind": "herb", "id": 0, "years": 5}]:
		check(s.merge_times(loot) == 0 and not s.merge_goods(loot), "không ghép được %s" % loot)
	check(s.merge_goods({"kind": "seed", "id": 7}) and s.seeds[9] == 10, "vị phụ ghép ra vị phụ")
	s.seeds.fill(0)
	s.seeds[4] = 3
	check(s.swap_seed(4) and s.seeds[4] == 1 and s.seeds[5] == 1 and not s.swap_seed(4), "đổi 2 lấy 1 hạt cùng bậc")
	s.seeds[5] = 2
	check(s.swap_seed(5) and s.seeds[4] == 2 and s.seeds[5] == 0, "đổi ngược lại")


func _test_sell_goods() -> void:
	for id in Alchemy.HERBS.size():
		var last := 0
		for years: int in [1, 10, 60, 300, 1000, 9999]:
			var price := Alchemy.sell_price({"kind": "herb", "id": id, "years": years})
			check(price > last or price == 1, "%s %d năm đắt hơn cây non: %d" % [Alchemy.HERBS[id].name, years, price])
			last = price
	for id in Alchemy.PILLS.size():
		var pill := Alchemy.sell_price({"kind": "pill", "id": id})
		var parts := 0
		for part in 2:
			parts += Alchemy.sell_price({"kind": "herb", "id": id * 2 + part, "years": Alchemy.PILLS[id].need[part]})
		check(pill * int(Alchemy.PILLS[id].chance) / 100 > parts, "luyện %s rồi bán lời hơn bán thảo dược" % Loc.t(Alchemy.PILLS[id].name))
		check(id == 0 or pill > Alchemy.sell_price({"kind": "pill", "id": id - 1}), "đan bậc cao đắt hơn")
	var s := State.new()
	s.heroes[0].train = Data.MAX_TRAIN
	s.herbs.assign([{"id": 0, "years": 60}, {"id": 0, "years": 200}, {"id": 1, "years": 60}, {"id": 0, "years": 60}])
	s.pills[1] = 1
	s.cores[0] = 3
	var old := {"kind": "herb", "id": 0, "years": 200}
	check(s.sell_goods(old) and s.gold == Alchemy.sell_price(old) and s.herbs.size() == 3, "bán đúng một cây, đúng giá")
	check(not s.sell_goods(old) and s.herbs.size() == 3, "hết cây tuổi đó thì không bán được nữa")
	var before := s.gold
	var worth := s.herb_worth(0)
	check(worth.count == 2 and s.sell_herbs(0) and s.gold == before + worth.total and s.herbs == [{"id": 1, "years": 60}], "bán cả loại, loại khác còn nguyên")
	before = s.gold
	check(s.sell_goods({"kind": "pill", "id": 1}) and s.pills[1] == 0 and s.gold == before + Alchemy.sell_price({"kind": "pill", "id": 1}), "bán đan dược")
	check(not s.sell_goods({"kind": "pill", "id": 1}) and not s.sell_goods({"kind": "core", "id": 0}) and s.cores[0] == 3, "không có hoặc không bán được thì giữ nguyên")


func _test_alchemy_save() -> void:
	var s := State.new()
	s.save_path = "user://save_alchemytest.json"
	s.seeds[3] = 4
	s.cores[1] = 7
	s.pills[2] = 1
	s.fails[0] = 2
	s.recipes[1] = true
	s.secret_open[0] = 3
	s.herbs.append({"id": 5, "years": 321})
	s.seeds[0] = 1
	s.plant(2, 0)
	s.guide_seen = true
	s.enter_secret(0, 3)
	s.secret_stage = 2
	s.heroes[1].level = 30
	s.heroes[1].realm = 1
	s.heroes[2].level = 30
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	for key: String in ["seeds", "cores", "pills", "fails", "recipes", "secret_open", "recipe_wait", "herbs", "garden", "guide_seen", "secret", "secret_scene", "secret_stage"]:
		check(back.get(key) == s.get(key), "lưu và nạp %s: %s" % [key, back.get(key)])
	check(int(back.heroes[1].realm) == 1 and int(back.heroes[2].realm) == 0 and back.at_bottleneck(2), "lưu cảnh giới")
	# Old saves without realms, and corrupt saves.
	var old := s.to_dict().duplicate(true)
	for key: String in ["seeds", "cores", "pills", "fails", "recipes", "secret_open", "recipe_wait", "herbs", "garden", "guide_seen", "secret", "secret_scene", "secret_stage"]:
		old.erase(key)
	for i in 5:
		old.heroes[i].erase("realm")
		old.heroes[i].level = [97, 90, 30, 31, 250][i]
	_write(s.save_path, old)
	back = State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.heroes.map(func(h: Dictionary) -> int: return int(h.realm)) == [3, 2, 0, 1, 8, 0], "bản lưu cũ suy ra cảnh giới từ cấp")
	check(back.secret == -1 and back.garden.size() == Alchemy.PLOTS and back.seeds.max() == 0, "bản lưu cũ chưa có nguyên liệu")
	old.merge({"seeds": "x", "cores": [-5, "a"], "herbs": [5, {"id": 99, "years": 3}, {"id": 1}], "garden": [{"id": -1}, 3, {"id": 2}], "secret": 4, "recipes": [1, true]}, true)
	_write(s.save_path, old)
	back = State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.cores.max() == 0 and back.herbs.is_empty() and back.garden[0].is_empty() and back.garden[2].id == 2 and back.secret == -1 and back.recipes == [false, true, false, false, false, false, false, false], "dữ liệu hỏng thì bỏ qua")
	s.reset()
	check(s.seeds.max() == 0 and s.herbs.is_empty() and s.recipes.count(true) == 0 and s.secret == -1 and s.garden[2].is_empty() and not s.guide_seen and int(s.heroes[1].realm) == 0, "chơi lại từ đầu xóa hết")
	DirAccess.remove_absolute(s.save_path)


func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


## A player plays through a realm: farms the main road, goes into secret realms when stuck, plants, brews, breaks through.
## start = 0 plays from the beginning; higher starts near the end of that realm with matching gear.
func _simulate_path(start: int, seed_value: int) -> void:
	var hours := 2 if start < 2 else 4 if start < 5 else 6
	var s := State.new()
	s.rng.seed = seed_value
	if start > 0:
		for i in s.heroes.size():
			s.heroes[i].level = start * 30 + 28
			s.heroes[i].realm = start
			s.heroes[i].train = roundi((start * 30 + 28) * 1.1)
			_dress(s, i, mini(Gems.STARS, start + 1), 2, 6)
		s.best_depth = start * 30 + 35
		# A player this far has used demon cores of the previous tier to upgrade the Spirit Field.
		s.field_level = start + 1
		s.go_to(roundi(s.best_depth / 5.0))
	var now := [1e9]
	s.clock = func() -> float: return now[0]
	var sim := Sim.new(s)
	s.changed.connect(sim.refresh_stats)
	var boxes := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "box_open":
			boxes[0] += 1
		elif kind == "wipe":
			boxes[0] = 0
			if s.secret >= 0:
				wipes[0] += 1)
	s.broke.connect(func(index: int, _gain: Dictionary) -> void:
		print("  %.0fp %s lên %s (sâu %d)" % [(now[0] - 1e9) / 60.0, Loc.t(Data.HEROES[index].name), Loc.t(Data.REALMS[int(s.heroes[index].realm)]), s.best_depth]))
	var brews := [0]
	var cap := {}
	for tick in hours * 3600 * 30:
		sim.step(1.0 / 30.0)
		now[0] += 1.0 / 30.0
		if tick % 900 != 0:
			continue
		_visit(s, boxes[0])
		for i in s.team:
			if s.at_bottleneck(i) and not cap.has(s.realm_text(i)):
				cap[s.realm_text(i)] = true
				print("  %.0fp %s (sâu %d)" % [(now[0] - 1e9) / 60.0, s.realm_text(i), s.best_depth])
			s.break_through(i)
			if s.free_points(i) > 0:
				_spend(s, i, 1)
		var who := s.next_breaker()
		if who < 0:
			s.leave_secret()
			continue
		var realm := int(s.heroes[who].realm)
		for plot in s.garden.size():
			if not s.garden[plot].is_empty() and s.plot_years(plot) >= Alchemy.herb_need(int(s.garden[plot].id)):
				s.harvest(plot)
			# Plant the kind there is less of first, so the garden doesn't fill with one kind.
			var kinds := [realm * 2, realm * 2 + 1]
			kinds.sort_custom(func(x: int, y: int) -> bool: return _grown(s, x) < _grown(s, y))
			for herb: int in kinds:
				s.plant(plot, herb)
		for herb: int in [realm * 2, realm * 2 + 1]:
			var other := Alchemy.other_herb(herb)
			if s.seeds[herb] >= Alchemy.SWAP_COUNT + 1 and s.seeds[other] == 0:
				s.swap_seed(herb)
		if s.cores[realm] >= int(Alchemy.PILLS[realm].cores) * 2 + Alchemy.FIELD_CORES:
			s.upgrade_field()
		if s.brew(realm):
			brews[0] += 1
		var lacking: int = s.team.filter(func(i: int) -> bool: return s.at_bottleneck(i)).size() - s.pills[realm]
		var ready := s.recipes[realm] and s.cores[realm] >= lacking * int(Alchemy.PILLS[realm].cores)
		for herb: int in [realm * 2, realm * 2 + 1]:
			var stock := s.seeds[herb] + _grown(s, herb)
			ready = ready and stock >= lacking
		if ready:
			s.leave_secret()
		elif s.secret < 0 and s.too_low(realm).is_empty():
			# Start from the highest unlocked scene; on a loss the battle falls back by itself.
			s.enter_secret(realm, s.secret_open[realm] if wipes[0] == 0 else maxi(1, s.secret_open[realm] - 1))
			wipes[0] = 0
	print("  luyện đan được %d viên, Linh Điền cấp %d, yêu đan %s, hạt %s" % [brews[0], s.field_level, s.cores, s.seeds])
	print("  sau %d giờ: sâu %d, cấp %s, luyện %d, bí cảnh mở tới %s, thảo dược dư %d" % [hours, s.best_depth, s.team.map(func(i: int) -> int: return int(s.heroes[i].level)), s.heroes[0].train, s.secret_open, s.herbs.size()])
	check(s.team.all(func(i: int) -> bool: return int(s.heroes[i].realm) > start), "cả đội đột phá được trong %d giờ" % hours)


var wipes := [0]


## Number of plants of one kind growing and already picked.
static func _grown(s: State, herb: int) -> int:
	return s.garden.filter(func(p: Dictionary) -> bool: return p.get("id", -1) == herb).size() + s.herbs.filter(func(h: Dictionary) -> bool: return h.id == herb).size()


## Lets every team play 30 minutes, to see which teams are too strong or too weak.
func _simulate_teams(part: String) -> void:
	var parts := int(part.get_slice("/", 1)) if "/" in part else 4
	var teams := _all_teams()
	for index in teams.size():
		if part != "" and index % parts != int(part.get_slice("/", 0)):
			continue
		var depths: Array[int] = []
		var engaged := 0
		var idle := {}
		for seed_value in [7, 21]:
			var s := State.new()
			s.rng.seed = seed_value
			s.team.assign(teams[index])
			var sim := Sim.new(s)
			s.changed.connect(sim.refresh_stats)
			var boxes := [0]
			sim.event.connect(func(kind: String, _info: Dictionary) -> void:
				if kind == "box_open":
					boxes[0] += 1
				elif kind == "wipe":
					boxes[0] = 0)
			for tick in 30 * 60 * 30:
				sim.step(1.0 / 30.0)
				if tick % 900 == 0:
					_visit(s, boxes[0])
				if sim.pets.size() > Data.PETS.size() or sim.heroes.size() != s.team.size():
					check(false, "sai số người hoặc linh thú")
					return
				# Once an enemy has stopped to hit someone, count the time each hero stands idle with nobody in range.
				if sim.phase == Sim.Phase.FIGHT and sim.enemies.any(func(e: Sim.Unit) -> bool: return e.x < 600.0 and sim.friends().any(func(f: Sim.Unit) -> bool: return not f.dead and absf(e.x - f.x) <= e.reach)):
					engaged += 1
					for unit in sim.heroes:
						if not unit.dead and not unit.moving and not sim.enemies.any(func(e: Sim.Unit) -> bool: return absf(e.x - unit.x) <= unit.reach):
							idle[unit.kind] = idle.get(unit.kind, 0) + 1
				for unit in sim.friends():
					if is_nan(unit.hp) or is_nan(unit.x) or unit.hp > unit.max_hp * 1.0001 or unit.x > Sim.WIDTH:
						check(false, "%s sai máu hoặc vị trí: %f/%f x=%f" % [unit.kind, unit.hp, unit.max_hp, unit.x])
						return
			depths.append(s.best_depth)
		var waiting := {}
		for kind: String in idle:
			waiting[kind] = roundi(100.0 * idle[kind] / engaged)
			# Pan Shi beside two fast killers waits the longest: they finish what comes close before he reaches it.
			check(waiting[kind] < 18, "%s không đứng chờ quá lâu: %d%%" % [kind, waiting[kind]])
		print("  đội %s: sâu %s, %% thời gian đứng chờ %s" % ["+".join(teams[index].map(func(i: int) -> String: return Data.HEROES[i].id)), depths, waiting])
		check(depths.min() >= 1, "đội nào cũng qua được chặng đầu")
		if teams[index].size() == Data.TEAM_MAX:
			check(depths.min() >= 10, "đội 3 người nào cũng qua được cảnh 1-2")


## The player drops by: spends spirit stones, puts on the best gems, enhances them, and goes back up a scene after 2 boxes.
func _visit(s: State, boxes: int) -> void:
	if not s.settings.auto_advance and boxes >= 2:
		s.climb()
	for i in s.team:
		while s.train(i):
			pass
	s.form_up(s.team)
	s.set_auto_raise(true)


func _simulate(seed_value: int) -> void:
	var s := State.new()
	s.rng.seed = seed_value
	var sim := Sim.new(s)
	s.changed.connect(sim.refresh_stats)
	var counts := {}
	sim.event.connect(func(kind: String, _info: Dictionary) -> void: counts[kind] = counts.get(kind, 0) + 1)
	var dt := 1.0 / 30.0
	var line := "seed %d:" % seed_value
	var nights := []
	var boxes := [0]
	var engaged := 0
	var idle := [0, 0, 0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "box_open":
			boxes[0] += 1
		elif kind == "wipe":
			boxes[0] = 0
		elif kind == "skill" and _info.unit.is_hero():
			var caster: Sim.Unit = _info.unit
			check(sim.enemies.any(func(e: Sim.Unit) -> bool: return not e.dead and absf(e.x - caster.x) <= Skills.node(_info.id).range), "%s dùng kỹ năng khi không có ai trong tầm" % caster.kind))
	var last_night := 1
	var chase_ticks := 0
	var farthest := 0.0
	for tick in 60 * 60 * 30:
		sim.step(dt)
		if s.night > last_night:
			last_night = s.night
			nights.append(snappedf(tick * dt / 60.0, 0.1))
		if tick % 900 == 0:
			_visit(s, boxes[0])
		var tank := sim.heroes[0]
		farthest = maxf(farthest, tank.x)
		if sim.phase == Sim.Phase.FIGHT and tank.x > 321.0:
			chase_ticks += 1
			check(tank.chasing, "Bàn Thạch chỉ vượt quá giữa màn hình khi đuổi quái đánh xa")
		# Once an enemy has closed on Pan Shi, count the time each hero has nobody in range.
		if sim.phase == Sim.Phase.FIGHT and not sim.heroes[0].dead:
			var near := sim.enemies.filter(func(e: Sim.Unit) -> bool: return absf(e.x - sim.heroes[0].x) <= e.reach)
			if not near.is_empty():
				engaged += 1
				for hero in sim.heroes:
					# Ranged enemies deliberately stand outside Pan Shi's range.
					if hero.hero == 0 and near.all(func(e: Sim.Unit) -> bool: return e.kind in RANGED):
						continue
					if not hero.dead and not near.any(func(e: Sim.Unit) -> bool: return absf(e.x - hero.x) <= hero.reach):
						idle[hero.hero] += 1
		for unit in sim.heroes:
			if is_nan(unit.hp) or unit.hp > unit.max_hp + 0.01:
				check(false, "máu không hợp lệ")
				return
		if tick in [9000, 18000, 36000, 72000, 107999]:
			@warning_ignore("integer_division")
			line += "  %dp→sâu %d (Lv%d)" % [(tick + 1) / 1800, s.best_depth, s.heroes[0].level]
	print(line, "  ", counts)
	print("  phút bắt đầu từng cảnh mới: ", nights)
	print("  %% thời gian không với tới quái (Bàn Thạch, Lăng Vi, Linh Chi): ", idle.map(func(n: int) -> int: return roundi(100.0 * n / engaged)))
	print("  Bàn Thạch đuổi quái: %.1f%% thời gian, xa nhất x=%d" % [100.0 * chase_ticks / (60 * 60 * 30), farthest])
	check(idle[0] < engaged * 0.05, "Bàn Thạch luôn đánh được quái cận chiến và trùm")
	check(idle[1] < engaged * 0.05 and idle[2] < engaged * 0.05, "Lăng Vi và Linh Chi gần như luôn với tới quái")
	check(s.best_depth >= 10, "qua được cảnh 1-2 trong 60 phút")
	check(counts.get("skill", 0) > 0 and counts.get("box_open", 0) > 0, "có kỹ năng và hộp thưởng")


# --- Skill tree -------------------------------------------------------------

func _test_skill_data() -> void:
	var ids := {}
	for hero in Data.HEROES:
		var nodes := Skills.nodes(hero.id)
		check(Skills.TREES[hero.id].branches.size() == 2, "%s có hai nhánh" % hero.id)
		# The body cultivator has no cooldowns; its five moves use themselves.
		check(nodes.keys().filter(func(id: String) -> bool: return Skills.is_active(id) or nodes[id].has("auto")).size() >= 4, "%s có nhiều chiêu chủ động hoặc tự sử dụng" % hero.id)
		for id: String in nodes:
			check(not ids.has(id), "%s không trùng id" % id)
			ids[id] = true
			var node: Dictionary = nodes[id]
			check(Skills.node(id) == node, "%s tìm được bằng id" % id)
			check(Sprites.skill_icon(id).get_size() == Vector2(14, 14), "%s có hình" % id)
			for rank in range(1, int(node.max) + 1):
				var text := Skills.describe(id, rank, rank < int(node.max))
				check(not text.contains("{") and not text.contains("}"), "%s điền đủ số: %s" % [id, text])
			for key: String in node.v:
				for code: String in Loc.languages():
					Loc.use(code)
					check(Loc.t(node.desc).contains("{%s}" % key), "%s có nói tới %s (%s)" % [id, key, code])
				Loc.use(Loc.DEFAULT)


func _skilled(index: int, level := 400) -> State:
	var s := State.new()
	s.team.assign([index])
	s.heroes[index].level = level
	return s


func _test_skill_points() -> void:
	var s := _skilled(0, 1)
	check(s.free_points(0) == 0 and not s.learn(0, "thuan"), "cấp 1 chưa có điểm")
	for index in s.heroes.size():
		var full := 0
		for branch: Dictionary in Skills.TREES[Data.HEROES[index].id].branches:
			var cost: int = branch.nodes.reduce(func(sum: int, node: Dictionary) -> int: return sum + int(node.max), 0)
			full += cost
			check(cost <= Skills.points(180), "cấp cao nhất đủ điểm cho trọn nhánh %s" % Loc.t(branch.name))
		check(full > Skills.points(180), "không đủ điểm cho cả hai nhánh")
	s.heroes[0].level = 100
	check(s.skill_points(0) == 20, "5 cấp được 1 điểm")
	check(not s.learn(0, "thuan_vung"), "bậc sau còn khóa")
	check(s.learn(0, "thuan_kim", 99) and s.skill_rank(0, "thuan_kim") == 5, "cộng tối đa dừng ở cấp cao nhất")
	check(s.learn(0, "thuan_vung") and s.heroes[0].loadout == ["thuan", "thuan_vung"], "chiêu mới tự vào ô trống")
	s.forget(0, "thuan_kim")
	check(s.skill_rank(0, "thuan_kim") == 4 and not s.can_forget(0, "thuan_kim"), "không rút được điểm đang giữ bậc sau mở")
	check(not s.can_forget(0, "thuan"), "chiêu gốc luôn còn 1 cấp")
	check(s.set_loadout(0, 0, "thuan_vung") and s.heroes[0].loadout == ["thuan_vung", "thuan"], "đặt sang ô kia thì đổi chỗ")
	check(not s.set_loadout(0, 0, "thuan_ho") and not s.set_loadout(0, 0, "thuan_kim"), "chưa học hoặc bị động thì không mang được")
	s.forget(0, "thuan_vung")
	check(s.heroes[0].loadout == ["", "thuan"], "quên chiêu thì ô trống")
	var gold := s.gold
	s.reset_skills(0)
	check(s.free_points(0) == 20 and s.gold == gold and s.heroes[0].loadout == ["thuan", ""], "tẩy điểm miễn phí")
	check(s.set_loadout(0, 0, ""), "bỏ trống cả hai ô được")
	var sim := _arena({"slime": 330.0}, s)
	_run_arena(sim, 3.0)
	check(sim.heroes[0].waits.max() == 0.0, "không mang chiêu nào vẫn đánh bình thường")


func _test_skill_save() -> void:
	var s := _skilled(1, 60)
	s.save_path = "user://save_skilltest.json"
	s.learn(1, "kiem_nhan", 5)
	s.learn(1, "kiem_nhat", 3)
	s.learn(1, "kiem", 2)
	s.set_loadout(1, 0, "kiem_nhat")
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.heroes[1].skills == s.heroes[1].skills and back.heroes[1].loadout == s.heroes[1].loadout, "lưu và nạp cây kỹ năng")
	check(back.heroes[0].skills.is_empty() and back.heroes[0].loadout == ["thuan", ""], "người chưa cộng điểm giữ mặc định")
	# Tampered file: too many points, unknown ids, another hero's moves.
	s.heroes[1].skills = {"kiem_doat": 3, "kiem_nhan": 99, "ma": 2, "thuan_kim": 1}
	s.heroes[1].loadout.assign(["kiem_ha", "thuan"])
	s.save()
	back.reset()
	back.load_game()
	check(back.heroes[1].skills.is_empty() and back.heroes[1].loadout == ["kiem", ""], "cây không hợp lệ thì trả lại điểm và mang chiêu gốc")
	# Old files have no skill tree.
	var old := s.to_dict().duplicate(true)
	for hero: Dictionary in old.heroes:
		hero.erase("skills")
		hero.erase("loadout")
	var file := FileAccess.open(s.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	back.reset()
	back.load_game()
	check(back.free_points(1) == 12 and back.heroes[1].loadout == ["kiem", ""], "file cũ có đủ điểm và chiêu gốc")
	DirAccess.remove_absolute(s.save_path)


## Every active move must be usable in battle and have its intended effect.
func _test_actives() -> void:
	for i in Data.HEROES.size():
		for id: String in Skills.nodes(Data.HEROES[i].id):
			if not Skills.is_active(id):
				continue
			for rank: int in [1, 5]:
				_try_active(i, id, rank)


func _try_active(index: int, id: String, rank: int) -> void:
	var s := _skilled(index)
	s.heroes[index].skills = {id: rank - (1 if id == Data.HEROES[index].id else 0)}
	s.heroes[index].loadout.assign([id, ""])
	var sim := _arena({"slime": 330.0, "soi": 350.0, "ran": 380.0}, s)
	var hero := sim.heroes[0]
	for foe in sim.enemies:
		foe.max_hp = hero.atk * 1e4
		foe.hp = foe.max_hp
		foe.speed = 0.0
		foe.atk = 0.0
	hero.x = 270.0
	hero.home = 270.0
	hero.cooldown = 99.0
	match str(Skills.node(id).get("need", "")):
		"hurt":
			hero.hp = hero.max_hp * 0.3
		"poisoned":
			for foe in sim.enemies:
				sim._add_dot(hero, foe, "poison", 10.0, 4.0, 3)
	var casts := [0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "skill":
			casts[0] += 1
			check(info.id == id, "%s đúng chiêu" % id))
	hero.skill_left = 0.0
	var before := hero.hp / hero.max_hp
	sim.step(1.0 / 30.0)
	check(casts[0] == 1 and is_equal_approx(hero.skill_left, Skills.cooldown(id, rank)), "%s cấp %d dùng được và vào hồi chiêu" % [id, rank])
	var foe := sim.enemies[0]
	match id:
		"thuan_vung":
			check(hero.shield > 0.0 and foe.taunted > 0.0 and sim._pick_target(foe, sim.friends()) == hero, "ép quái đánh mình")
		"thuan_ho", "phap_lien":
			check(hero.shield > 0.0, "%s có khiên" % id)
		"thuan_cuong":
			check(hero.buff("haste") > 0.0 and hero.buff("leech") > 0.0, "cuồng sơn có hiệu lực")
		"kiem_tam":
			check(hero.buff("crit") > 0.0 and hero.buff("atk") > 0.0, "kiếm tâm có hiệu lực")
		"trieu":
			check(sim.pets.size() == 1, "gọi linh thú")
		"trieu_hong":
			check(sim.pets.size() == 1 and sim.pets[0].buff("haste") > 0.0, "chưa có linh thú thì gọi ra rồi mới hăng lên")
		"trieu_mien", "phap_loi", "trieu_giang", "thuan":
			check(foe.stun > 0.0, "%s làm choáng" % id)
		"anh", "anh_vu_dieu":
			check(hero.hidden > 0.0, "%s ẩn thân" % id)
	_run_arena(sim, 2.5)
	if id in ["phap", "phap_vu"]:
		check(hero.hp / hero.max_hp > before or before >= 1.0, "%s hồi máu" % id)
	if Skills.node(id).v.has("dmg"):
		check(sim.enemies.any(func(e: Sim.Unit) -> bool: return e.hp < e.max_hp), "%s gây sát thương" % id)


## Every passive slot must change a measurable number.
func _test_passives() -> void:
	for i in Data.HEROES.size():
		for id: String in Skills.nodes(Data.HEROES[i].id):
			if Skills.is_active(id):
				continue
			for stat: String in Skills.node(id).v:
				var bare := _measure(i, {}, stat)
				var with := _measure(i, {id: int(Skills.node(id).max)}, stat)
				check(with > bare * 1.01, "%s (%s) có tác dụng: %.2f → %.2f" % [id, stat, bare, with])


func _measure(index: int, skills: Dictionary, stat: String) -> float:
	var s := _skilled(index, 20)
	s.rng.seed = 5
	s.heroes[index].skills = skills
	var stats := s.hero_stats(index)
	match stat:
		"hp_pct":
			return stats.hp
		"atk_pct", "hp_atk":
			return stats.atk
		"haste":
			return 1.0 / stats.interval
		"crit":
			return stats.crit
	s.heroes[index].loadout.assign(["", ""])
	var sim := _arena({"slime": 330.0, "soi": 350.0}, s)
	var hero := sim.heroes[0]
	var foe := sim.enemies[0]
	for enemy in sim.enemies:
		enemy.max_hp = 1e7
		enemy.hp = 1e7
		enemy.speed = 0.0
		enemy.atk = 0.0
	hero.x = 270.0
	match stat:
		"undying":
			sim._hit(foe, hero, hero.max_hp * 9.0, false)
			return hero.hp + 1.0
		"hide":
			hero.blood = 100.0
			for k in 50:
				sim._hit(foe, hero, 1.0 * hero.max_hp / 1e4, false)
			return 1.0 / (hero.max_hp - hero.hp)
		"regrow":
			hero.hp = hero.max_hp * 0.2
			_run_arena(sim, 2.0)
			return hero.hp
		"last":
			sim._hit(foe, hero, hero.max_hp * 9.0, false)
			return 1.0 + hero.last
		"fury":
			hero.hp = hero.max_hp * 0.5
			sim._hit(hero, foe, 100.0, false)
			return foe.max_hp - foe.hp
		"thirst":
			hero.hp = hero.max_hp * 0.5
			sim._slake(hero)
			return hero.hp
		"heavy":
			hero.combo = Data.HEAVY_EVERY - 1
			sim._punch(hero, foe)
			return foe.max_hp - foe.hp
		"share":
			sim.heroes.append(sim._roster[0])
			sim._hit(foe, sim._roster[0], sim._roster[0].max_hp * 0.1, false)
			return 1.0 / (1.0 - sim._roster[0].hp / sim._roster[0].max_hp)
		"iron", "plate":
			hero.hp = hero.max_hp * 0.2
			sim._step_blood(hero, 0.01)
			return 1.0 + (hero.buffs.guard[1] if stat == "iron" else hero.buffs.guard[0]) if hero.buff("guard") > 0.0 else 1.0
		"flurry":
			hero.blood = 100.0
			hero.cooldown = 99.0
			_run_arena(sim, 2.0)
			return 2e7 - sim.enemies[0].hp - sim.enemies[1].hp + 1.0
		"ember":
			sim._spawn_wave()
			return 1.0 + hero.blood
		"zeal":
			hero.blood = 100.0
			hero.cooldown = 10.0
			sim._act(hero, sim.enemies, 1.0, 1.0)
			return 20.0 - hero.cooldown
		"cdr":
			hero.loadout[0] = Data.HEROES[index].id
			hero.ranks[hero.loadout[0]] = 1
			return 1.0 / sim.skill_cd(hero, 0)
		"aura_regen":
			hero.hp = hero.max_hp * 0.5
			_run_arena(sim, 2.0)
			return hero.hp
		"aura_revive":
			# Only someone still standing can save a teammate.
			sim.heroes.append(sim._roster[(index + 1) % sim._roster.size()])
			sim._kill(sim.heroes[1])
			sim.step(1.0)
			return Sim.REVIVE_TIME - sim.heroes[1].revive
		"guard", "dodge":
			for k in 200:
				sim._hit(foe, hero, 1.0 * hero.max_hp / 1e4, false)
			return 1.0 / (hero.max_hp - hero.hp)
		"thorns":
			sim._hit(foe, hero, 50.0, false)
			return 1.0 + 1e7 - foe.hp
		"heal_pct":
			hero.hp = 1.0
			sim._heal(hero, 10.0, hero)
			return hero.hp
		"skill_dmg":
			hero.ranks["kiem_ha"] = 1
			sim._cast_hero(hero, "kiem_ha", sim.enemies)
			return 2e7 - sim.enemies[0].hp - sim.enemies[1].hp
		"mercy", "drain":
			hero.hp = 1.0
			sim._hit(hero, foe, 100.0, false, "poison")
			return hero.hp
		"execute":
			foe.hp = foe.max_hp * 0.05
			sim._hit(hero, foe, 1.0, false)
			return 2.0 if foe.dead else 1.0
		"finish", "boss_dmg":
			foe.rank = 2
			foe.hp = foe.max_hp * 0.3
			sim._hit(hero, foe, 100.0, false)
			return foe.max_hp * 0.3 - foe.hp
		"opener", "crit_dmg":
			sim._hit(hero, foe, 100.0, true)
			return foe.max_hp - foe.hp
		"rot":
			sim._add_dot(hero, foe, "poison", 1.0, 9.0, 1)
			sim._hit(hero, foe, 100.0, false)
			return foe.max_hp - foe.hp
		"reap", "flow":
			hero.waits[0] = 9.0
			if stat == "reap":
				sim._hit(hero, foe, 1e9, false)
			else:
				for k in 5:
					sim._on_basic(hero, foe, 1.0)
			return 10.0 - hero.waits[0]
		"daze":
			sim._on_basic(hero, foe, 1.0)
			return 1.0 + foe.buff("slow")
		"twin":
			for k in 8:
				sim._call_pet(hero, 0.0)
			return sim.pets.size()
		"pet_hp", "pet_atk", "pack", "aura_dmg":
			sim._call_pet(hero, 0.0)
			if stat == "pet_hp":
				return sim.pets[0].max_hp
			if stat == "pet_atk":
				return sim.pets[0].atk
			sim._hit(hero, foe, 100.0, false)
			return foe.max_hp - foe.hp
	# The rest are effects on normal attacks: measure total damage after a while.
	_run_arena(sim, 20.0)
	return 2e7 - sim.enemies[0].hp - sim.enemies[1].hp


## Puts points into each branch then really fights, to make sure no build direction is useless or breaks the battle.
func _test_builds() -> void:
	for hero in Data.HEROES.size():
		var plain := _build_time([hero, -1])
		print("Đội có %s, không cộng điểm: %.0f giây" % [Data.HEROES[hero].name, plain])
		for branch in 2:
			var time := _build_time([hero, branch])
			print("%s nhánh %s: %.0f giây (%.2fx)" % [Data.HEROES[hero].name, Skills.TREES[Data.HEROES[hero].id].branches[branch].name, time, plain / time])


## Spends points by branch: from the start of the branch to the end, any surplus into the root move. Carries
## the branch's two moves.
func _spend(s: State, index: int, branch: int) -> void:
	var kind: String = Data.HEROES[index].id
	s.reset_skills(index)
	var slot := 0
	for node: Dictionary in Skills.TREES[kind].branches[branch].nodes:
		s.learn(index, node.id, 99)
		if node.has("cd") and s.skill_rank(index, node.id) > 0:
			s.set_loadout(index, slot, node.id)
			slot += 1
	s.learn(index, kind, 99)
	if slot < Skills.SLOTS and not kind in s.heroes[index].loadout:
		# Not enough points to unlock the branch's second move, so carry the root move.
		s.set_loadout(index, slot, kind)
	if kind == "trieu" and branch == 0:
		# The beast pack needs the root move to summon its full number.
		s.set_loadout(index, 0, kind)


## Time for a team of 3 to clear scene 2-1 twice; losses count toward the time as usual.
func _build_time(plan: Array) -> float:
	var s := State.new()
	s.rng.seed = 11
	s.save_path = "user://save_buildtest.json"
	s.settings.auto_equip = false
	var index: int = plan[0]
	s.team.assign([0, 1, 2])
	if index > 2:
		s.team[1] = index
	for i in s.heroes.size():
		s.heroes[i].level = 72
		s.heroes[i].train = 80
		_dress(s, i, 2, 1, 6)
	if plan[1] >= 0:
		_spend(s, index, plan[1])
		# The body cultivator carries no moves.
		check(s.free_points(index) >= 0 and "" not in s.heroes[index].loadout or not Skills.is_active(Data.HEROES[index].id), "nhánh có đủ hai chiêu chủ động")
	s.best_depth = 200
	s.settings.auto_advance = false
	s.go_to(11)
	s.settings.auto_advance = false
	var sim := Sim.new(s)
	var clears := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "clear":
			clears[0] += 1)
	var time := 0.0
	while clears[0] < Data.STAGES_PER_NIGHT * 2 and time < 1500.0:
		sim.step(1.0 / 30.0)
		time += 1.0 / 30.0
	check(clears[0] == Data.STAGES_PER_NIGHT * 2, "đội build %s qua được cảnh 2-1" % str(plan))
	return time


## Desert chapter: theme rotation, scene names, bosses and how enemies are arranged in a wave.
func _test_desert() -> void:
	check(Data.theme(1) == Data.Land.DAY and Data.theme(11) == Data.Land.NIGHT and Data.theme(21) == Data.Land.DESERT, "màn 1 sáng, màn 2 tối, màn 3 sa mạc")
	check(Data.theme(31) == Data.Land.OCEAN and Data.theme(41) == Data.Land.FOREST and Data.theme(51) == Data.Land.VOLCANO and Data.theme(61) == Data.Land.DAY and Data.theme(71) == Data.Land.NIGHT and Data.theme(81) == Data.Land.DESERT, "sáu chủ đề xoay vòng")
	check(Data.is_day(21) and Data.is_desert(30) and not Data.is_desert(31), "sa mạc là trời sáng, dài đúng một màn")
	check(Data.map_name(5) == Loc.t(Data.MAP_NAME) and Data.map_name(25) == Loc.t(Data.DESERT_MAP) and Data.map_name(5) != Data.map_name(25), "sa mạc có tên vùng đất riêng")
	check(Data.night_name(21) == Loc.t(Data.DESERT_NAMES[0]) and Data.night_name(30) == Loc.t(Data.DESERT_NAMES[9]), "cảnh sa mạc có tên riêng")
	check(Data.boss_kind(21) == "hatvuong" and Data.boss_kind(25) == "trungmau" and Data.boss_kind(26) == "hatvuong" and Data.boss_kind(30) == "longvuong", "năm trùm sa mạc xoay vòng, cảnh 10 là rồng")
	check(Data.boss_skills(30) == ["docham", "lannghien", "vanthu", "cuongsa", "trungtrieu"], "rồng dùng kỹ năng của năm trùm sa mạc: %s" % [Data.boss_skills(30)])
	check(Data.desert_pool(21) == ["bocap", "giap", "bohung"], "cảnh 3-1 có ba loại quái")
	# Desert sun: just rising in scene 1, overhead in scene 5, sunset in scene 10, and only moves forward.
	check(Data.sun_time(21, 1) == 0.0 and is_equal_approx(Data.sun_time(25, 3), 0.5) and is_equal_approx(Data.sun_time(30, 5), 1.0), "mặt trời mọc ở 3-1, đứng bóng ở 3-5, lặn ở 3-10")
	check(Data.sun_time(25, 1) > 0.4 and Data.sun_time(25, 5) < 0.6 and Data.sun_time(81, 1) == 0.0, "cả cảnh 5 mặt trời ở gần đỉnh; màn sa mạc sau cũng bắt đầu từ bình minh")
	var last_sun := -1.0
	for night in range(21, 31):
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			check(Data.sun_time(night, stage) > last_sun, "mặt trời chỉ đi tới: %s chặng %d" % [Data.scene_label(night), stage])
			last_sun = Data.sun_time(night, stage)
	for i in Data.DESERT_LATER.size():
		check(not Data.DESERT_LATER[i] in Data.desert_pool(21 + i) and Data.DESERT_LATER[i] in Data.desert_pool(22 + i), "%s ra mắt ở cảnh 3-%d" % [Data.DESERT_LATER[i], i + 2])
	check(Data.desert_pool(30).size() == 7 and Data.desert_pool(81).size() == 7, "từ 3-5 và các màn sa mạc sau có đủ 7 loại")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for night: int in [21, 25, 29, 30, 85]:
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			for wave in range(1, Data.WAVES_PER_STAGE + 1):
				for repeat in 30:
					var list := Data.wave_enemies(night, stage, wave, rng)
					var count := func(kind: String) -> int: return list.filter(func(entry: Dictionary) -> bool: return entry.kind == kind).size()
					for entry in list:
						seen[entry.kind] = true
					check(count.call("bohung") in [0, 3], "bọ hung đi đúng một bầy 3 con: %d" % count.call("bohung"))
					check(count.call("saho") <= 1, "mỗi đợt nhiều nhất một cáo hồi máu")
					check(list.all(func(entry: Dictionary) -> bool: return entry.rank != 1 or entry.kind != "bohung"), "đầu đàn không phải bọ hung")
					check(list.size() <= 7, "một đợt không quá 7 con: %d" % list.size())
					if stage == Data.STAGES_PER_NIGHT and wave == Data.WAVES_PER_STAGE:
						check(list.size() == 2 and list[0].kind == Data.boss_kind(night) and list[1].kind == "xuongrong", "đợt trùm sa mạc: trùm và một xương rồng")
	check(seen.size() == 7 + 2 + 1 + 1, "gặp đủ 7 loại quái và các trùm của những cảnh đã thử: %s" % [seen.keys()])
	for kind: String in ["satrung_lan", "giap_cuon", "giapvuong_cuon"]:
		check(Sprites.frames(kind).size() > 0 and Sprites.frames(kind, true).size() > 0, "hình %s" % kind)
	# The part only the queen has must really be hidden on the normal enemy.
	check(Sprites.frames("hatvuong")[0].get_image().get_used_rect().size.y >= Sprites.frames("bocap")[0].get_image().get_used_rect().size.y, "bản vương không nhỏ hơn quái thường") if DisplayServer.get_name() != "headless" else null
	# Play a few desert scenes with a very strong team: no errors, no getting stuck, stages get cleared.
	for night: int in [21, 25, 30]:
		var s := State.new()
		s.rng.seed = night
		s.best_depth = 400
		s.go_to(night)
		var sim := Sim.new(s)
		var start := s.current_depth()
		var bad := false
		for tick in 30 * 150:
			for unit in sim.friends():
				unit.max_hp = 1e15
				unit.hp = 1e15
				unit.atk = Data.enemy_hp(s.current_depth()) * 0.4
			sim.step(1.0 / 30.0)
			bad = bad or sim.enemies.any(func(e: Sim.Unit) -> bool: return is_nan(e.hp) or e.hp > e.max_hp + 0.01)
		check(not bad, "máu quái sa mạc luôn hợp lệ ở cảnh %s" % Data.scene_label(night))
		check(s.current_depth() >= start + 3 or s.night > night, "đội mạnh đi qua cảnh %s không kẹt: sâu %d → %d" % [Data.scene_label(night), start, s.current_depth()])


## The own function of each kind of desert enemy.
func _test_desert_traits() -> void:
	var dummy := Sim.Unit.new()
	# Redtail Scorpion: each strike adds one poison stack, up to 3 stacks, the poison drains HP over time.
	var sim := _arena({"bocap": 280.0})
	var tank := sim.heroes[0]
	var most := [0, 0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.unit == tank and info.tag == "poison":
			most[1] += 1)
	for tick in 30 * 8:
		sim.step(1.0 / 30.0)
		most[0] = maxi(most[0], tank.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "poison").size())
	check(most[0] == Data.VENOM_STACKS and most[1] > 6, "bọ cạp dồn đủ %d tầng độc: %d tầng, %d nhịp" % [Data.VENOM_STACKS, most[0], most[1]])

	# Ironscale Beast: below half HP it curls up once, takes 70% less damage, lies still.
	sim = _arena({"giap": 280.0})
	var shell := sim.enemies[0]
	shell.max_hp = 1000.0
	shell.hp = 1000.0
	for hero in sim.heroes:
		hero.stun = 99.0
	sim._hit(dummy, shell, 400.0, false)
	check(not shell.curled and shell.buff("guard") == 0.0, "còn trên nửa máu thì chưa cuộn")
	sim._hit(dummy, shell, 200.0, false)
	check(shell.curled and shell.buff("guard") == float(Data.ENEMIES.giap.curl), "dưới nửa máu thì cuộn tròn")
	var before := shell.hp
	sim._hit(dummy, shell, 100.0, false)
	check(is_equal_approx(before - shell.hp, 100.0 - float(Data.ENEMIES.giap.curl)), "đang cuộn thì giảm %d%%%% sát thương: %.1f" % [int(Data.ENEMIES.giap.curl), before - shell.hp])
	var hits := [0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.unit.is_hero():
			hits[0] += 1)
	var place := shell.x
	_run_arena(sim, Data.CURL_TIME - 0.2)
	check(hits[0] == 0 and shell.x == place and not shell.rolling, "đang cuộn thì nằm im, không đánh")
	_run_arena(sim, 2.5)
	check(shell.buff("guard") == 0.0 and hits[0] > 0, "hết cuộn thì đánh tiếp")
	sim._hit(dummy, shell, 10.0, false)
	check(shell.buff("guard") == 0.0, "mỗi con chỉ cuộn một lần")

	# Ironscale Beast rolls into battle: arrives ahead of the whole pack, its shell absorbs part of each hit while
	# rolling, and only uncurls to attack once there.
	sim = _arena({"giap": 900.0, "bohung": 720.0, "bocap": 740.0})
	var roller := sim.enemies[0]
	roller.rolling = true
	tank = sim.heroes[0]
	before = roller.hp
	sim._hit(dummy, roller, 100.0, false)
	check(is_equal_approx(before - roller.hp, 100.0 - Data.ROLL_GUARD), "đang lăn thì đỡ %d%%%% sát thương: %.1f" % [int(Data.ROLL_GUARD), before - roller.hp])
	var roll_log: Array[String] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "unroll":
			roll_log.append("unroll")
		elif kind == "hit" and info.unit.is_hero() and roll_log.is_empty():
			roll_log.append("hit"))
	var rolled := 0.0
	while roller.rolling and rolled < 6.0:
		sim.step(1.0 / 30.0)
		rolled += 1.0 / 30.0
	check(roll_log == ["unroll"] and rolled < 3.0, "thú giáp lăn tới nơi trong %.1f giây, trước khi con nào kịp đánh: %s" % [rolled, roll_log])
	check(absf(roller.x - tank.x) <= roller.reach and sim.enemies.all(func(e: Sim.Unit) -> bool: return e == roller or e.x > roller.x + 60.0), "thú giáp đứng chắn trước mặt đội, cả đàn còn ở phía sau: x=%.0f" % roller.x)
	before = roller.hp
	sim._hit(dummy, roller, 100.0, false)
	check(is_equal_approx(before - roller.hp, 100.0), "duỗi ra rồi thì nhận đủ sát thương")
	hits = [0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.unit == tank:
			hits[0] += 1)
	_run_arena(sim, 1.0)
	check(hits[0] > 0, "duỗi ra rồi thì đánh như thường")
	# In a real enemy wave, the armoured beast comes out in front and is rolling.
	var road := State.new()
	road.rng.seed = 5
	road.best_depth = 400
	road.go_to(23)
	var field := Sim.new(road)
	var met := 0
	for round in 40:
		field.enemies.clear()
		field._spawn_wave()
		var shells := field.enemies.filter(func(e: Sim.Unit) -> bool: return e.info.has("roll"))
		var others := field.enemies.filter(func(e: Sim.Unit) -> bool: return not e.info.has("roll"))
		met += shells.size()
		check(shells.all(func(e: Sim.Unit) -> bool: return e.rolling and others.all(func(o: Sim.Unit) -> bool: return o.x > e.x)), "thú giáp ra đầu hàng và lăn vào trận")
		check(others.all(func(e: Sim.Unit) -> bool: return not e.rolling), "quái khác không lăn")
	check(met > 5, "có gặp thú giáp trong 40 đợt: %d" % met)

	# Thorn Cactus: reflects 15% of melee damage, no more than half its attack; ranged hits are safe.
	sim = _arena({"xuongrong": 300.0})
	var cactus := sim.enemies[0]
	cactus.atk = 100.0
	tank = sim.heroes[0]
	var archer := sim.heroes[1]
	var hp := tank.hp
	before = cactus.hp
	sim._hit(tank, cactus, 200.0, false)
	var dealt := before - cactus.hp
	check(dealt > 0.0 and is_equal_approx(hp - tank.hp, dealt * float(Data.ENEMIES.xuongrong.spikes) / 100.0 * tank.taken), "gai dội lại 15%%: %.1f của %.1f" % [hp - tank.hp, dealt])
	hp = tank.hp
	sim._hit(tank, cactus, 1e6, false)
	check(is_equal_approx(hp - tank.hp, cactus.atk * Data.SPIKES_CAP * tank.taken), "gai dội lại không quá một phần công của nó: %.1f" % (hp - tank.hp))
	hp = archer.hp
	sim._hit(archer, cactus, 200.0, false)
	check(archer.hp == hp, "đánh xa không bị gai dội lại")
	var bolts := {}
	sim.shots.clear()
	sim._attack(cactus, tank)
	for shot in sim.shots:
		bolts[shot.style] = true
	check(bolts.keys() == ["thorn"], "xương rồng bắn gai: %s" % [bolts.keys()])

	# Carrion Vulture: targets the lowest-HP hero, hits 50% harder on anyone below 40% HP.
	sim = _arena({"kenken": 300.0})
	var bird := sim.enemies[0]
	bird.atk = 100.0
	bird.backline = Data.ENEMIES.kenken.backline
	var healer := sim.heroes[2]
	healer.hp = healer.max_hp * 0.9
	check(sim._pick_target(bird, sim.friends()) == healer, "kền kền chọn người ít máu nhất")
	healer.max_hp = 1000.0
	healer.hp = 1000.0
	sim._attack(bird, healer)
	var normal := 1000.0 - healer.hp
	healer.hp = 390.0
	sim._attack(bird, healer)
	var finisher := 390.0 - healer.hp
	check(normal >= 89.0 and normal <= 111.0 and finisher >= 134.0 and finisher <= 166.0, "kền kền kết liễu người yếu máu: %.0f rồi %.0f" % [normal, finisher])

	# Sand Lurker: untouchable under the sand, surfaces beside the rearmost hero, bites 3 times then dives again.
	sim = _arena({"satrung": 700.0})
	var worm := sim.enemies[0]
	worm.buried = true
	var rear := sim.heroes[2]
	before = worm.hp
	sim._hit(sim.heroes[1], worm, 500.0, false)
	check(worm.hp == before, "sâu cát đang lặn thì không trúng đòn")
	check(sim._pick_target(sim.heroes[1], sim.enemies) == null and sim._on_screen(sim.enemies).is_empty(), "không ai nhắm được sâu cát đang lặn")
	var log: Array[String] = []
	var bitten := {}
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind in ["emerge", "burrow"]:
			log.append(kind)
		if kind == "hit" and info.unit.is_hero() and log.size() == 1:
			bitten[info.unit.kind] = bitten.get(info.unit.kind, 0) + 1)
	_run_arena(sim, 3.6)
	check(log == ["emerge"] and not worm.buried and absf(worm.x - rear.x) <= worm.reach, "sâu cát trồi lên cạnh người đứng cuối: %s, x=%.0f" % [log, worm.x])
	_run_arena(sim, 4.0)
	check(log.slice(0, 2) == ["emerge", "burrow"] and bitten == {rear.kind: int(Data.ENEMIES.satrung.burrow)}, "cắn người đứng cuối đủ 3 đòn rồi lặn lại: %s %s" % [log, bitten])
	_run_arena(sim, 4.0)
	check(log.size() >= 3 and log[2] == "emerge", "nằm một lúc rồi trồi lên lần nữa: %s" % [log])
	var worm_hits := [0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.unit == worm:
			worm_hits[0] += 1)
	worm.buried = false
	worm.bites = -99
	_run_arena(sim, 3.0)
	check(worm_hits[0] > 0, "sâu cát đã trồi lên thì cả đội đánh được")

	# Fire-Eared Fox: heals the most badly wounded one for 12% HP, no more than 60% of its own HP.
	sim = _arena({"saho": 560.0, "giap": 300.0, "bocap": 320.0})
	var fox := sim.enemies[0]
	for hero in sim.heroes:
		hero.stun = 99.0
	for foe in sim.enemies:
		foe.max_hp = 1000.0
		foe.hp = 1000.0
		foe.curled = true
	fox.aid = 0.0
	_run_arena(sim, 0.1)
	check(sim.enemies.all(func(e: Sim.Unit) -> bool: return e.hp == 1000.0) and fox.aid <= 0.0, "không ai bị thương thì cáo chưa hồi máu")
	sim.enemies[1].hp = 500.0
	sim.enemies[2].hp = 700.0
	_run_arena(sim, 0.1)
	check(is_equal_approx(sim.enemies[1].hp, 620.0) and sim.enemies[2].hp == 700.0 and fox.aid > 3.0, "cáo hồi 12%% máu cho con bị thương nặng nhất: %.0f" % sim.enemies[1].hp)
	fox.max_hp = 100.0
	fox.hp = 100.0
	fox.aid = 0.0
	_run_arena(sim, 0.1)
	check(is_equal_approx(sim.enemies[1].hp, 620.0 + 100.0 * Data.MEND_CAP), "mỗi lần hồi không quá 60%% máu của cáo: %.0f" % sim.enemies[1].hp)
	check(sim._pick_target(fox, sim.friends()) != null and fox.reach >= 130.0, "cáo đứng xa bắn hỏa cầu")


## Desert boss skills that take time to show, and the great boss's own move.
func _test_desert_bosses() -> void:
	# Beetle Tide: while beetles live the boss heals every second, once they are gone it stops.
	var sim := _arena({"slime": 600.0})
	var queen := sim.enemies[0]
	queen.kind = "trungmau"
	queen.rank = 2
	queen.skills.assign(["trungtrieu"])
	queen.skill_left = 99.0
	queen.max_hp = 1000.0
	queen.hp = 500.0
	queen.aid = 1.0
	for hero in sim.heroes:
		hero.stun = 99.0
	sim._summon(queen, "bohung", 3)
	check(sim.enemies.filter(func(e: Sim.Unit) -> bool: return e.master == queen).size() == 3, "bọ nhớ trùm đã gọi nó")
	_run_arena(sim, 2.05)
	check(is_equal_approx(queen.hp, 500.0 + 1000.0 * Data.BROOD_REGEN / 100.0 * 3 * 2), "ba con bọ giúp trùm hồi 3%% máu mỗi giây: %.0f" % queen.hp)
	for foe in sim.enemies:
		if foe.master == queen:
			foe.dead = true
	var healed := queen.hp
	_run_arena(sim, 2.0)
	check(queen.hp == healed, "hết bọ thì trùm thôi hồi máu")

	# Ironscale King: after the introduction it rolls up to the team, then uncurls to attack.
	var gate := State.new()
	gate.best_depth = 400
	gate.go_to(22)
	gate.stage = Data.STAGES_PER_NIGHT
	sim = Sim.new(gate)
	sim.wave = Data.WAVES_PER_STAGE
	# A boss stage has no scene name display: walk a short stretch, then the introduction.
	_run_arena(sim, Sim.WALK_TIME + Sim.INTRO_TIME - 0.3)
	var roller := sim.boss()
	check(roller != null and roller.kind == "giapvuong" and roller.rolling and sim.phase == Sim.Phase.INTRO, "Thiết Giáp Vương ra mắt ở cảnh 3-2")
	for unit in sim.heroes:
		unit.max_hp = 1e12
		unit.hp = 1e12
	roller.max_hp = 1e12
	roller.hp = 1e12
	var from := roller.x
	_run_arena(sim, 2.0)
	check(not roller.rolling and roller.x < from - 150.0 and sim.heroes.any(func(u: Sim.Unit) -> bool: return absf(u.x - roller.x) <= roller.reach), "trùm lăn tới sát đội rồi duỗi ra: x %.0f → %.0f" % [from, roller.x])

	# Sand Sea Dragon King: at half HP raises a sandstorm exactly once.
	var s := State.new()
	s.best_depth = 400
	s.go_to(30)
	s.stage = Data.STAGES_PER_NIGHT
	sim = Sim.new(s)
	sim.wave = Data.WAVES_PER_STAGE
	var named := {}
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "skill" and info.unit.is_boss():
			named[info.id] = named.get(info.id, 0) + 1)
	_run_arena(sim, Sim.NIGHT_TITLE_TIME + Sim.INTRO_TIME + 0.5)
	var dragon := sim.boss()
	check(dragon != null and dragon.kind == "longvuong" and dragon.is_giant() and sim.phase == Sim.Phase.FIGHT, "rồng ra trận ở cảnh 3-10")
	for unit in sim.heroes:
		unit.max_hp = 1e12
		unit.hp = 1e12
	dragon.max_hp = 1e12
	dragon.hp = 0.6e12
	_run_arena(sim, 1.0)
	check(sim.storm <= 0.0 and not dragon.raged, "còn trên nửa máu thì chưa có bão cát")
	dragon.hp = 0.49e12
	_run_arena(sim, 0.1)
	check(dragon.turning > 0.0 and sim.storm <= 0.0, "chạm mốc thì rồng dừng lại trước đã")
	_run_arena(sim, Data.TURN_TIME)
	check(dragon.stance == "dive" and sim.storm > Data.STORM_TIME - 0.5 and dragon.raged and named.get("saobao", 0) == 1, "còn nửa máu thì rồng nổi bão cát")
	check(sim.enemies.filter(func(e: Sim.Unit) -> bool: return e.master == dragon and e.kind == "bohung").size() == 2, "bão cát kéo theo 2 bọ hung")
	# Back above the sand, or nothing could hit it.
	dragon.stance = ""
	for unit in sim.heroes:
		unit.hp = unit.max_hp
		unit.shield = 0.0
	sim._storm_tick = 0.0
	sim._step_storm(0.001)
	check(sim.heroes.all(func(u: Sim.Unit) -> bool: return is_equal_approx((u.max_hp - u.hp) / u.max_hp, Data.STORM_DRAIN / 100.0)), "bão cát rút đúng phần máu tối đa của từng người mỗi nhịp")
	var tank := sim.heroes[0]
	var archer := sim.heroes[1]
	var dealt: Array[float] = []
	for calm: bool in [false, true]:
		var left := sim.storm
		if calm:
			sim.storm = 0.0
		for hitter: Sim.Unit in [archer, tank]:
			var before := dragon.hp
			sim._hit(hitter, dragon, 1e6, false)
			dealt.append(before - dragon.hp)
			dragon.hp = before
		sim.storm = left
	check(is_equal_approx(dealt[0] / dealt[2], 1.0 - Data.STORM_BLIND / 100.0) and is_equal_approx(dealt[1], dealt[3]), "trong bão cát người đánh xa giảm 30%% sát thương, cận chiến thì không: %s" % [dealt])
	_run_arena(sim, Data.STORM_TIME + 1.0)
	check(sim.storm <= 0.0 and named.get("saobao", 0) == 1, "bão cát tan sau %d giây và không nổi lại" % int(Data.STORM_TIME))
	sim._wave_cleared()
	check(sim.storm <= 0.0, "hết đợt thì hết bão")


## Adds one enemy to the test battle, with very thick HP.
func _add_foe(sim: Sim, kind: String, x: float) -> Sim.Unit:
	var foe := Sim.Unit.new()
	foe.kind = kind
	foe.info = Data.ENEMIES[kind]
	foe.x = x
	foe.max_hp = 1e9
	foe.hp = 1e9
	foe.reach = Data.ENEMIES[kind].range
	foe.interval = Data.ENEMIES[kind].interval
	foe.speed = Data.ENEMIES[kind].speed * Data.ENEMY_PACE
	sim.enemies.append(foe)
	return foe


## Ocean chapter: fourth theme, scene names, bosses, depth and how enemies are arranged in a wave.
func _test_ocean() -> void:
	check(Data.theme(31) == Data.Land.OCEAN and Data.theme(91) == Data.Land.OCEAN and Data.theme(41) == Data.Land.FOREST, "màn 4 và màn 10 là đại dương, màn 5 là rừng già")
	check(Data.is_day(31) and Data.is_ocean(40) and not Data.is_ocean(41) and not Data.is_ocean(30), "đại dương là trời sáng, dài đúng một màn")
	check(Data.map_name(35) == Loc.t(Data.OCEAN_MAP) and Data.map_name(35) != Data.map_name(5) and Data.map_name(35) != Data.map_name(25), "đại dương có tên vùng biển riêng")
	check(Data.night_name(31) == Loc.t(Data.OCEAN_NAMES[0]) and Data.night_name(40) == Loc.t(Data.OCEAN_NAMES[9]), "cảnh đại dương có tên riêng")
	check(Data.boss_kind(31) == "donvuong" and Data.boss_kind(35) == "cauvuong" and Data.boss_kind(36) == "donvuong" and Data.boss_kind(40) == "huyenquy", "năm trùm đại dương xoay vòng, cảnh 10 là Huyền Quy")
	check(Data.boss_skills(40) == ["khihai", "kiemtoa", "loiphat", "machai", "dungu"], "Huyền Quy dùng kỹ năng của năm trùm đại dương: %s" % [Data.boss_skills(40)])
	check(Data.ocean_pool(31) == ["canoc", "cua", "nhangu"], "cảnh 4-1 có ba loại quái")
	for i in Data.OCEAN_LATER.size():
		check(not Data.OCEAN_LATER[i] in Data.ocean_pool(31 + i) and Data.OCEAN_LATER[i] in Data.ocean_pool(32 + i), "%s ra mắt ở cảnh 4-%d" % [Data.OCEAN_LATER[i], i + 2])
	check(Data.ocean_pool(40).size() == 7 and Data.ocean_pool(91).size() == 7, "từ 4-5 và các màn đại dương sau có đủ 7 loại")
	# Depth: shallows in scene 1, bottom of the abyss at the boss stage of scene 10, and only goes deeper.
	check(Data.sea_depth(31, 1) == 0.0 and is_equal_approx(Data.sea_depth(40, 5), 1.0) and Data.sea_depth(91, 1) == 0.0, "bãi cạn ở 4-1, đáy vực ở 4-10; màn đại dương sau cũng bắt đầu từ bãi cạn")
	var last_depth := -1.0
	for night in range(31, 41):
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			check(Data.sea_depth(night, stage) > last_depth, "càng đi càng xuống sâu: %s chặng %d" % [Data.scene_label(night), stage])
			last_depth = Data.sea_depth(night, stage)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for night: int in [31, 35, 39, 40, 95]:
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			for wave in range(1, Data.WAVES_PER_STAGE + 1):
				for repeat in 30:
					var list := Data.wave_enemies(night, stage, wave, rng)
					var count := func(kind: String) -> int: return list.filter(func(entry: Dictionary) -> bool: return entry.kind == kind).size()
					for entry in list:
						seen[entry.kind] = true
					check(count.call("nhangu") in [0, 3], "cá răng đi đúng một bầy 3 con: %d" % count.call("nhangu"))
					check(count.call("haima") <= 1 and count.call("cauhon") <= 1, "mỗi đợt nhiều nhất một hải mã và một cá câu hồn")
					check(list.all(func(entry: Dictionary) -> bool: return entry.rank != 1 or entry.kind != "nhangu"), "đầu đàn không phải cá răng")
					check(list.size() <= 7, "một đợt không quá 7 con: %d" % list.size())
					if stage == Data.STAGES_PER_NIGHT and wave == Data.WAVES_PER_STAGE:
						check(list.size() == 2 and list[0].kind == Data.boss_kind(night) and list[1].kind == "muc", "đợt trùm đại dương: trùm và một bạch tuộc phun mực")
	check(seen.size() == 7 + 2 + 1 + 1, "gặp đủ 7 loại quái và các trùm của những cảnh đã thử: %s" % [seen.keys()])
	# Play a few ocean scenes with very strong teams (including Ye Ying and spirit beasts): no errors, no getting
	# stuck, stages get cleared.
	for plan: Array in [[31, [0, 1, 2]], [35, [0, 3, 4]], [38, [3, 1, 4]], [40, [0, 1, 2]], [40, [0, 3, 4]]]:
		var night: int = plan[0]
		var s := State.new()
		s.rng.seed = night
		s.team.assign(plan[1])
		s.best_depth = 400
		s.go_to(night)
		var sim := Sim.new(s)
		var start := s.current_depth()
		var bad := false
		for tick in 30 * 150:
			for unit in sim.friends():
				unit.max_hp = 1e15
				unit.hp = 1e15
				unit.atk = Data.enemy_hp(s.current_depth()) * 0.4
			sim.step(1.0 / 30.0)
			bad = bad or sim.enemies.any(func(e: Sim.Unit) -> bool: return is_nan(e.hp) or e.hp > e.max_hp + 0.01)
			bad = bad or sim.friends().any(func(u: Sim.Unit) -> bool: return is_nan(u.x) or u.x < 0.0 or u.x > Sim.WIDTH)
		check(not bad, "máu quái và chỗ đứng của đội %s luôn hợp lệ ở cảnh %s" % [plan[1], Data.scene_label(night)])
		check(s.current_depth() >= start + 3 or s.night > night, "đội mạnh %s đi qua cảnh %s không kẹt: sâu %d → %d" % [plan[1], Data.scene_label(night), start, s.current_depth()])


## The own function of each kind of sea demon.
func _test_ocean_traits() -> void:
	var dummy := Sim.Unit.new()
	# Burst Puffer: explodes on death, hitting heroes in range; those standing far are safe.
	var sim := _arena({"canoc": 300.0})
	var puffer := sim.enemies[0]
	puffer.atk = 100.0
	puffer.max_hp = 100.0
	puffer.hp = 100.0
	var tank := sim.heroes[0]
	var archer := sim.heroes[1]
	tank.x = 280.0
	var blasts := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "blast":
			blasts[0] += 1)
	var hp := tank.hp
	var far := archer.hp
	sim._hit(dummy, puffer, 500.0, false)
	var lost := hp - tank.hp
	var full := float(Data.ENEMIES.canoc.blast) * tank.taken
	check(puffer.dead and blasts[0] == 1 and lost >= full * 0.9 - 0.01 and lost <= full * 1.1 + 0.01, "cá nóc chết thì nổ %d%%%% công vào người đứng gần: %.1f" % [int(Data.ENEMIES.canoc.blast), lost])
	check(archer.hp == far and absf(archer.x - puffer.x) > Data.BLAST_RADIUS, "người đứng ngoài tầm nổ không sao")

	# Ironclaw Crab: its shell absorbs half the damage of ranged hits; melee and poison work as usual.
	sim = _arena({"cua": 300.0})
	var crab := sim.enemies[0]
	tank = sim.heroes[0]
	archer = sim.heroes[1]
	var dealt: Array[float] = []
	for hit: Array in [[archer, ""], [tank, ""], [archer, "poison"]]:
		var before := crab.hp
		sim._hit(hit[0], crab, 200.0, false, hit[1])
		dealt.append(before - crab.hp)
	check(is_equal_approx(dealt[0], 200.0 * (1.0 - float(Data.ENEMIES.cua.shell) / 100.0)) and is_equal_approx(dealt[1], 200.0) and is_equal_approx(dealt[2], 200.0), "vỏ cua chỉ đỡ đòn đánh xa: %s" % [dealt])
	check(float(Data.ENEMIES.giaivuong.shell) < float(Data.ENEMIES.cua.shell), "vỏ của cua vương mỏng hơn để trận trùm không quá dài")

	# Bloodfang Fish: when one dies the rest of the school goes into a frenzy for a while, other enemies don't.
	sim = _arena({"nhangu": 300.0, "cua": 340.0})
	var other := sim.enemies[1]
	var school: Array[Sim.Unit] = [sim.enemies[0], _add_foe(sim, "nhangu", 310.0), _add_foe(sim, "nhangu", 320.0)]
	for hero in sim.heroes:
		hero.stun = 99.0
	school[0].hp = 1.0
	sim._hit(dummy, school[0], 10.0, false)
	var rage := float(Data.ENEMIES.nhangu.avenge)
	check(school[0].dead and school[1].buff("haste") == rage and school[2].buff("haste") == rage and other.buff("haste") == 0.0, "một con cá răng chết thì bầy còn lại đánh nhanh thêm %d%%%%" % int(rage))
	_run_arena(sim, Data.AVENGE_TIME + 0.2)
	check(school[1].buff("haste") == 0.0 and school[2].buff("haste") == 0.0, "hết %d giây thì hết cuồng" % int(Data.AVENGE_TIME))

	# Thunder Jelly: targets the lowest-HP hero, its sting numbs the hands for a while.
	sim = _arena({"sua": 300.0})
	var jelly := sim.enemies[0]
	jelly.atk = 10.0
	jelly.backline = Data.ENEMIES.sua.backline
	var healer := sim.heroes[2]
	healer.hp = healer.max_hp * 0.9
	check(sim._pick_target(jelly, sim.friends()) == healer, "sứa chọn người ít máu nhất")
	sim._attack(jelly, healer)
	check(healer.buff("slow") == float(Data.ENEMIES.sua.numb), "sứa chích làm đánh chậm đi %d%%%%" % int(Data.ENEMIES.sua.numb))
	jelly.stun = 99.0
	_run_arena(sim, Data.NUMB_TIME + 0.2)
	check(healer.buff("slow") == 0.0, "không bị chích nữa thì hết tê")

	# Ink Octopus: spits ink from range, an inked hero deals less damage.
	sim = _arena({"muc": 300.0, "slime": 500.0})
	var squid := sim.enemies[0]
	var target := sim.enemies[1]
	squid.atk = 10.0
	tank = sim.heroes[0]
	for unit in sim.heroes + sim.enemies:
		unit.stun = 99.0
	var clean := target.hp
	sim._hit(tank, target, 1000.0, false)
	clean -= target.hp
	sim.shots.clear()
	sim._attack(squid, tank)
	check(sim.shots.size() == 1 and sim.shots[0].style == "ink" and squid.reach >= 130.0, "bạch tuộc đứng xa bắn mực")
	_run_arena(sim, 0.7)
	var murky := target.hp
	sim._hit(tank, target, 1000.0, false)
	murky -= target.hp
	check(tank.buff("weak") == float(Data.ENEMIES.muc.ink) and is_equal_approx(murky / clean, 1.0 - float(Data.ENEMIES.muc.ink) / 100.0), "dính mực thì gây ít hơn %d%%%% sát thương: %.0f rồi %.0f" % [int(Data.ENEMIES.muc.ink), clean, murky])

	# Soulhook Angler: closes in on the team, then yanks the rearmost hero in front of it; that hero is stunned, then walks back.
	sim = _arena({"cauhon": 330.0})
	var angler := sim.enemies[0]
	angler.atk = 10.0
	var rear := sim.heroes[2]
	# Remove the team's skills: a stunned enemy's yank timer also stops, making the rhythm hard to measure.
	for hero in sim.heroes:
		hero.loadout.assign(["", ""])
	var hooks: Array[Sim.Unit] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hook":
			hooks.append(info.target))
	var waited := 0.0
	while hooks.is_empty() and waited < 4.0:
		sim.step(1.0 / 30.0)
		waited += 1.0 / 30.0
	check(hooks == [rear] and absf(rear.x - (angler.x - Data.HOOK_GAP)) < 4.0 and rear.stun > 0.0 and rear.returning, "cá câu hồn giật người đứng cuối tới trước mặt nó: x=%.0f, cá ở %.0f" % [rear.x, angler.x])
	_run_arena(sim, 4.0)
	check(hooks.size() == 1 and rear.x <= rear.front + 1.0 and not rear.returning, "người bị giật tự lùi về hàng: x=%.0f" % rear.x)
	_run_arena(sim, float(Data.ENEMIES.cauhon.hook) - 3.5)
	check(hooks.size() == 2, "cứ %d giây lại giật một lần: %d" % [int(Data.ENEMIES.cauhon.hook), hooks.size()])
	var alone := State.new()
	alone.team.assign([0])
	sim = _arena({"cauhon": 330.0}, alone)
	var solo_hooks := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "hook":
			solo_hooks[0] += 1)
	_run_arena(sim, 9.0)
	check(solo_hooks[0] == 0, "người đã đứng sát nó thì không bị giật")

	# Bubble Seahorse: blows a bubble on the frontmost one without a bubble; the bubble absorbs hits then pops.
	sim = _arena({"haima": 560.0, "cua": 300.0, "canoc": 330.0})
	var horse := sim.enemies[0]
	crab = sim.enemies[1]
	var fish := sim.enemies[2]
	for hero in sim.heroes:
		hero.stun = 99.0
	for foe in sim.enemies:
		foe.max_hp = 1000.0
		foe.hp = 1000.0
	crab.stun = 99.0
	fish.stun = 99.0
	horse.aid = 0.0
	_run_arena(sim, 0.1)
	var bubble := 1000.0 * float(Data.ENEMIES.haima.bubble) / 100.0
	check(is_equal_approx(crab.shield, bubble) and fish.shield == 0.0 and horse.aid > Data.BUBBLE_EVERY - 0.2, "hải mã che bong bóng cho con đứng đầu: %.0f" % crab.shield)
	var crab_hp := crab.hp
	sim._hit(dummy, crab, 100.0, false)
	check(crab.hp == crab_hp and is_equal_approx(crab.shield, bubble - 100.0), "bong bóng đỡ đòn thay cho quái")
	horse.aid = 0.0
	_run_arena(sim, 0.1)
	check(is_equal_approx(fish.shield, bubble), "con đứng đầu đã có bong bóng thì che con kế tiếp")
	_run_arena(sim, Data.BUBBLE_TIME)
	check(crab.shield == 0.0 and fish.shield == 0.0, "bong bóng tan sau %d giây" % int(Data.BUBBLE_TIME))
	horse.max_hp = 100.0
	horse.hp = 100.0
	horse.aid = 0.0
	_run_arena(sim, 0.1)
	check(is_equal_approx(crab.shield, 100.0 * Data.BUBBLE_CAP), "bong bóng không dày quá máu của hải mã: %.0f" % crab.shield)


## Ocean boss skills that take time to show, and the great boss's own move.
func _test_ocean_bosses() -> void:
	# Swell Burst: break the shield in time and the boss deflates and is stunned; too late and the blast hits the whole team.
	for broken: bool in [true, false]:
		var sim := _arena({"slime": 390.0})
		var king := sim.enemies[0]
		king.kind = "donvuong"
		king.info = Data.ENEMIES.donvuong
		king.rank = 2
		king.skills.assign(["khihai"])
		king.max_hp = 1000.0
		king.hp = 1000.0
		king.atk = 100.0
		for hero in sim.heroes:
			hero.stun = 99.0
		var log: Array[String] = []
		var hurt := {}
		sim.event.connect(func(kind: String, info: Dictionary) -> void:
			if kind in ["blast", "deflate"]:
				log.append(kind)
			if kind == "hit" and info.unit.is_hero():
				hurt[info.unit.kind] = true)
		sim._cast(king, sim.friends())
		check(is_equal_approx(king.shield, 1000.0 * Data.SWELL_SHIELD / 100.0) and king.fuse == Data.SWELL_TIME, "khí hải dựng khiên %d%%%% máu và bắt đầu phình" % int(Data.SWELL_SHIELD))
		king.skill_left = 99.0
		if broken:
			sim._hit(Sim.Unit.new(), king, king.shield + 1.0, false)
			_run_arena(sim, 0.1)
			check(log == ["deflate"] and king.fuse == 0.0 and king.stun > Data.SWELL_DAZE - 0.2 and hurt.is_empty(), "phá kịp khiên thì trùm xì hơi và choáng: %s" % [log])
			_run_arena(sim, Data.SWELL_TIME + 1.0)
			check(log == ["deflate"], "đã xì hơi thì không nổ nữa: %s" % [log])
		else:
			_run_arena(sim, Data.SWELL_TIME - 0.3)
			check(log.is_empty() and hurt.is_empty() and king.shield > 0.0, "đang phình thì trùm đứng yên, chưa đánh ai")
			_run_arena(sim, 0.6)
			check(log == ["blast"] and hurt.size() == 3 and king.shield == 0.0 and king.fuse == 0.0, "không phá kịp thì nổ trúng cả đội: %s %s" % [log, hurt.keys()])

	# Sea-Warding Black Tortoise: at its first mark raises a tsunami exactly once.
	var s := State.new()
	s.best_depth = 400
	s.go_to(40)
	s.stage = Data.STAGES_PER_NIGHT
	var sea := Sim.new(s)
	sea.wave = Data.WAVES_PER_STAGE
	var named := {}
	sea.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "skill" and info.unit.is_boss():
			named[info.id] = named.get(info.id, 0) + 1)
	_run_arena(sea, Sim.NIGHT_TITLE_TIME + Sim.INTRO_TIME + 0.5)
	var turtle := sea.boss()
	check(turtle != null and turtle.kind == "huyenquy" and turtle.is_giant() and sea.phase == Sim.Phase.FIGHT, "Huyền Quy ra trận ở cảnh 4-10")
	for unit in sea.heroes:
		unit.max_hp = 1e12
		unit.hp = 1e12
	turtle.max_hp = 1e12
	turtle.hp = 0.75e12
	_run_arena(sea, 1.0)
	check(sea.flood <= 0.0 and not turtle.raged, "chưa tới mốc thì chưa có sóng thần")
	var places: Array = sea.heroes.map(func(u: Sim.Unit) -> float: return u.x)
	turtle.hp = 0.69e12
	_run_arena(sea, Data.TURN_TIME + 0.1)
	check(sea.flood > Data.FLOOD_TIME - 0.5 and turtle.raged and named.get("haikhieu", 0) == 1, "tới mốc thì Huyền Quy dâng sóng thần")
	check(sea.enemies.filter(func(e: Sim.Unit) -> bool: return e.master == turtle and e.kind == "nhangu").size() == 3, "sóng thần cuốn theo 3 cá răng")
	check(sea.heroes.all(func(u: Sim.Unit) -> bool: return u.stun > 0.0) and range(sea.heroes.size()).all(func(i: int) -> bool: return sea.heroes[i].x < places[i]), "sóng thần đẩy lùi và làm choáng cả đội")
	var tank := sea.heroes[0]
	tank.hp = 1e11
	sea._heal(tank, 1000.0)
	check(is_equal_approx(tank.hp - 1e11, 1000.0 * (1.0 - Data.FLOOD_CHOKE / 100.0)), "lúc nước dâng thì hồi máu chỉ còn một nửa: %.0f" % (tank.hp - 1e11))
	_run_arena(sea, Data.FLOOD_TIME + 1.0)
	check(sea.flood <= 0.0 and named.get("haikhieu", 0) == 1, "nước rút sau %d giây và không dâng lại" % int(Data.FLOOD_TIME))
	tank.hp = 1e11
	sea._heal(tank, 1000.0)
	check(is_equal_approx(tank.hp - 1e11, 1000.0), "nước rút rồi thì hồi máu như thường")
	sea.flood = 3.0
	sea._wave_cleared()
	check(sea.flood <= 0.0, "hết đợt thì nước rút")


## Old forest chapter: fifth theme, scene names, bosses, depth into the forest and how enemies are arranged in a wave.
func _test_forest() -> void:
	check(Data.theme(41) == Data.Land.FOREST and Data.theme(101) == Data.Land.FOREST and Data.theme(51) == Data.Land.VOLCANO, "màn 5 và màn 11 là rừng già, màn 6 là núi lửa")
	check(Data.is_day(41) and Data.is_forest(50) and not Data.is_forest(51) and not Data.is_forest(40), "rừng già là trời sáng, dài đúng một màn")
	check(Data.map_name(45) == Loc.t(Data.FOREST_MAP) and not Data.map_name(45) in [Data.map_name(5), Data.map_name(25), Data.map_name(35)], "rừng già có tên vùng đất riêng")
	check(Data.night_name(41) == Loc.t(Data.FOREST_NAMES[0]) and Data.night_name(50) == Loc.t(Data.FOREST_NAMES[9]), "cảnh rừng già có tên riêng")
	check(Data.boss_kind(41) == "mocvuong" and Data.boss_kind(45) == "daivu" and Data.boss_kind(46) == "mocvuong" and Data.boss_kind(50) == "kienmoc", "năm trùm rừng già xoay vòng, cảnh 10 là Kiến Mộc")
	check(Data.boss_skills(50) == ["sinhsinh", "mehon", "mihoac", "truyhon", "gieomam"], "Kiến Mộc dùng kỹ năng của năm trùm rừng già: %s" % [Data.boss_skills(50)])
	check(Data.forest_pool(41) == ["mocdong", "mocve", "conam"], "cảnh 5-1 có ba loại quái")
	for i in Data.FOREST_LATER.size():
		check(not Data.FOREST_LATER[i] in Data.forest_pool(41 + i) and Data.FOREST_LATER[i] in Data.forest_pool(42 + i), "%s ra mắt ở cảnh 5-%d" % [Data.FOREST_LATER[i], i + 2])
	check(Data.forest_pool(50).size() == 7 and Data.forest_pool(101).size() == 7, "từ 5-5 và các màn rừng già sau có đủ 7 loại")
	# Depth into the forest: forest edge in scene 1, the foot of the World Tree at the boss stage of scene 10, and only goes deeper.
	check(Data.wood_depth(41, 1) == 0.0 and is_equal_approx(Data.wood_depth(50, 5), 1.0) and Data.wood_depth(101, 1) == 0.0, "bìa rừng ở 5-1, gốc Kiến Mộc ở 5-10; màn rừng già sau cũng bắt đầu từ bìa rừng")
	var last_depth := -1.0
	for night in range(41, 51):
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			check(Data.wood_depth(night, stage) > last_depth, "càng đi càng vào sâu: %s chặng %d" % [Data.scene_label(night), stage])
			last_depth = Data.wood_depth(night, stage)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for night: int in [41, 45, 49, 50, 105]:
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			for wave in range(1, Data.WAVES_PER_STAGE + 1):
				for repeat in 30:
					var list := Data.wave_enemies(night, stage, wave, rng)
					var count := func(kind: String) -> int: return list.filter(func(entry: Dictionary) -> bool: return entry.kind == kind).size()
					for entry in list:
						seen[entry.kind] = true
					check(count.call("thaokhoi") <= 1 and count.call("vuchuc") <= 1, "mỗi đợt nhiều nhất một Thảo Khôi và một Vu Chúc")
					check(count.call("linhqua") == 0, "linh quả chỉ do Kiến Mộc kết ra, không nằm trong đợt quái")
					check(list.size() <= 5, "một đợt không quá 5 con: %d" % list.size())
					if stage == Data.STAGES_PER_NIGHT and wave == Data.WAVES_PER_STAGE:
						check(list.size() == 2 and list[0].kind == Data.boss_kind(night) and list[1].kind == "xathu", "đợt trùm rừng già: trùm và một xạ thủ")
	check(seen.size() == 7 + 2 + 1 + 1, "gặp đủ 7 loại quái và các trùm của những cảnh đã thử: %s" % [seen.keys()])
	# Play a few old forest scenes with very strong teams (including Ye Ying and spirit beasts): no errors, no
	# getting stuck, stages get cleared.
	for plan: Array in [[41, [0, 1, 2]], [45, [0, 3, 4]], [48, [3, 1, 4]], [50, [0, 1, 2]], [50, [0, 3, 4]]]:
		var night: int = plan[0]
		var s := State.new()
		s.rng.seed = night
		s.team.assign(plan[1])
		s.best_depth = 400
		s.go_to(night)
		var sim := Sim.new(s)
		var start := s.current_depth()
		var bad := false
		for tick in 30 * 150:
			for unit in sim.friends():
				unit.max_hp = 1e15
				unit.hp = 1e15
				unit.atk = Data.enemy_hp(s.current_depth()) * 0.4
			sim.step(1.0 / 30.0)
			bad = bad or sim.enemies.any(func(e: Sim.Unit) -> bool: return is_nan(e.hp) or e.hp > e.max_hp + 0.01)
			bad = bad or sim.friends().any(func(u: Sim.Unit) -> bool: return is_nan(u.x) or u.x < 0.0 or u.x > Sim.WIDTH)
		check(not bad, "máu quái và chỗ đứng của đội %s luôn hợp lệ ở cảnh %s" % [plan[1], Data.scene_label(night)])
		check(s.current_depth() >= start + 3 or s.night > night, "đội mạnh %s đi qua cảnh %s không kẹt: sâu %d → %d" % [plan[1], Data.scene_label(night), start, s.current_depth()])


## The own function of each forest tribe.
func _test_forest_traits() -> void:
	var dummy := Sim.Unit.new()
	# Sproutling: grows every few seconds, attack stacking up to a maximum; stops growing while stunned.
	var sim := _arena({"mocdong": 300.0})
	var sprout := sim.enemies[0]
	sprout.atk = 100.0
	var size := sprout.size
	for hero in sim.heroes:
		hero.stun = 99.0
	_run_arena(sim, 0.1)
	var step := float(Data.ENEMIES.mocdong.grow)
	check(is_equal_approx(sprout.atk, 100.0 + step) and sprout.size > size, "Mộc Đồng lớn thêm %d%%%% công: %.0f" % [int(step), sprout.atk])
	_run_arena(sim, Data.GROW_EVERY * 2.0 + 0.3)
	check(is_equal_approx(sprout.atk, 100.0 + step * 3.0), "cứ %d giây lớn thêm một lần: %.0f" % [int(Data.GROW_EVERY), sprout.atk])
	sprout.stun = 5.0
	_run_arena(sim, 4.0)
	check(is_equal_approx(sprout.atk, 100.0 + step * 3.0), "bị choáng thì ngừng lớn")
	_run_arena(sim, Data.GROW_EVERY * 6.0)
	check(is_equal_approx(sprout.atk, 100.0 + step * Data.GROW_MAX) and is_equal_approx(sprout.size, size * (1.0 + step * Data.GROW_MAX / 100.0 * Data.GROW_SIZE)), "lớn tối đa %d lần: công %.0f" % [Data.GROW_MAX, sprout.atk])

	# Ironwood Guard: its bark subtracts flatly from each direct hit, no more than half the hit; poison is not reduced.
	sim = _arena({"mocve": 300.0})
	var guard := sim.enemies[0]
	guard.bark = 15.0
	var taken: Array[float] = []
	for hit: Array in [[10.0, ""], [100.0, ""], [10.0, "poison"]]:
		var before := guard.hp
		sim._hit(dummy, guard, hit[0], false, hit[1])
		taken.append(before - guard.hp)
	check(is_equal_approx(taken[0], 10.0 * (1.0 - Data.BARK_CAP)) and is_equal_approx(taken[1], 85.0) and is_equal_approx(taken[2], 10.0), "vỏ cây ăn nửa đòn nhỏ, chỉ trừ 15 vào đòn lớn, không trừ độc: %s" % [taken])
	# In a real enemy wave, the bark of normal and leader units is equally thick.
	var woods := State.new()
	woods.rng.seed = 3
	woods.best_depth = 400
	woods.go_to(41)
	var field := Sim.new(woods)
	var barks := {}
	for round in 60:
		field.enemies.clear()
		field.wave = Data.WAVES_PER_STAGE
		field._spawn_wave()
		for foe in field.enemies:
			if foe.kind == "mocve":
				barks[foe.rank] = foe.bark
			else:
				check(foe.bark == 0.0, "chỉ Thiết Mộc Vệ có vỏ cây")
	var thick := Data.enemy_hp(woods.fight_depth()) * float(Data.ENEMIES.mocve.hp) * float(Data.ENEMIES.mocve.bark) / 100.0
	check(barks.size() == 2 and is_equal_approx(barks[0], thick) and is_equal_approx(barks[1], thick), "vỏ của con thường và con đầu đàn dày như nhau: %s" % [barks])

	# Sporefolk: splits into two little Sporefolk on death; the little ones don't split again and reward less.
	sim = _arena({"conam": 300.0})
	var shroom := sim.enemies[0]
	for hero in sim.heroes:
		hero.stun = 99.0
	shroom.hp = 1.0
	sim._hit(dummy, shroom, 10.0, false)
	_run_arena(sim, 0.05)
	var d := sim.state.fight_depth()
	var buds := sim.enemies
	check(shroom.dead and buds.size() == int(Data.ENEMIES.conam.split) and buds.all(func(e: Sim.Unit) -> bool: return e.bud and e.kind == "conam"), "Khuẩn Nhân chết thì tách ra %d con nhỏ: %d" % [int(Data.ENEMIES.conam.split), buds.size()])
	check(is_equal_approx(buds[0].max_hp, Data.enemy_hp(d) * float(Data.ENEMIES.conam.hp) * Data.BUD_HP) and is_equal_approx(buds[0].atk, Data.enemy_atk(d) * float(Data.ENEMIES.conam.atk) * Data.BUD_ATK), "Khuẩn Nhân con yếu hơn bản thường")
	var gold := sim.state.gold
	sim._hit(dummy, buds[0], 1e12, false)
	_run_arena(sim, 0.05)
	check(sim.enemies.size() == 1, "Khuẩn Nhân con chết thì không tách nữa: %d" % sim.enemies.size())
	check(is_equal_approx(sim.state.gold - gold, Data.enemy_gold(d) * Data.BUD_WORTH * Data.stone_flow(sim.state.top_chapter())), "thưởng của Khuẩn Nhân con chỉ bằng một phần: %.2f" % (sim.state.gold - gold))

	# Bloom Fairy: targets the lowest-HP hero, each strike slows that hero's skill cooldown further.
	sim = _arena({"hoatien": 300.0})
	var fairy := sim.enemies[0]
	fairy.atk = 10.0
	fairy.backline = Data.ENEMIES.hoatien.backline
	var healer := sim.heroes[2]
	healer.hp = healer.max_hp * 0.9
	check(sim._pick_target(fairy, sim.friends()) == healer, "hoa tiên chọn người ít máu nhất")
	healer.waits[0] = 2.0
	sim._attack(fairy, healer)
	check(is_equal_approx(healer.waits[0], 2.0 + float(Data.ENEMIES.hoatien.sap)), "hoa tiên làm kỹ năng hồi chậm thêm %s giây: %.1f" % [Data.ENEMIES.hoatien.sap, healer.waits[0]])
	var full := sim.skill_cd(healer, 0)
	healer.waits[0] = full - 0.2
	sim._attack(fairy, healer)
	check(is_equal_approx(healer.waits[0], full), "không đẩy quá một lượt hồi chiêu")

	# Leafshade Archer: hides after shooting; while hidden the team only targets it when nothing else is left; area
	# moves still hit it.
	sim = _arena({"xathu": 260.0, "slime": 420.0})
	var archer := sim.enemies[0]
	var decoy := sim.enemies[1]
	archer.atk = 10.0
	for unit in sim.heroes + sim.enemies:
		unit.stun = 99.0
	var swordsman := sim.heroes[1]
	check(sim._pick_target(swordsman, sim.enemies) == archer, "chưa ẩn thì xạ thủ bị nhắm như thường")
	sim.shots.clear()
	sim._attack(archer, sim.heroes[0])
	check(sim.shots.size() == 1 and sim.shots[0].style == "arrow" and is_equal_approx(archer.hidden, float(Data.ENEMIES.xathu.camo)), "bắn tên xong thì ẩn vào tán lá")
	check(sim._pick_target(swordsman, sim.enemies) == decoy and archer in sim._within(swordsman, sim.enemies, 300.0), "đang ẩn thì không bị nhắm, nhưng chiêu diện rộng vẫn trúng")
	decoy.dead = true
	check(sim._pick_target(swordsman, sim.enemies) == archer, "không còn con nào khác thì vẫn nhắm được")
	decoy.dead = false
	_run_arena(sim, float(Data.ENEMIES.xathu.camo) + 0.2)
	check(archer.hidden == 0.0 and sim._pick_target(swordsman, sim.enemies) == archer, "hết giờ ẩn thì hiện ra")

	# Straw Effigy: once it closes in it forces the whole team to turn and hit it, even if others stand nearer.
	sim = _arena({"thaokhoi": 300.0, "slime": 262.0})
	var effigy := sim.enemies[0]
	var near := sim.enemies[1]
	near.stun = 99.0
	for hero in sim.heroes:
		hero.stun = 99.0
	var tank := sim.heroes[0]
	check(sim._pick_target(tank, sim.enemies) == near, "chưa khiêu khích thì đội đánh con gần nhất")
	_run_arena(sim, 0.1)
	check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.taunter == effigy and u.taunted > Data.TAUNT_TIME - 0.2) and sim._pick_target(tank, sim.enemies) == effigy, "Thảo Khôi ép cả đội quay sang đánh nó")
	_run_arena(sim, Data.TAUNT_TIME + 0.1)
	check(sim._pick_target(tank, sim.enemies) == near and effigy.aid > 0.0, "hết %d giây thì đội lại đánh con gần nhất" % int(Data.TAUNT_TIME))

	# Wood Shaman: plants a seed on the frontmost one without a seed; a seed carrier that dies rises exactly once.
	sim = _arena({"vuchuc": 560.0, "slime": 300.0, "soi": 330.0})
	var shaman := sim.enemies[0]
	var first := sim.enemies[1]
	var second := sim.enemies[2]
	for hero in sim.heroes:
		hero.stun = 99.0
	first.stun = 99.0
	second.stun = 99.0
	first.max_hp = 1000.0
	first.hp = 1000.0
	shaman.aid = 0.0
	var regrown := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "regrow":
			regrown[0] += 1)
	_run_arena(sim, 0.1)
	var seed := float(Data.ENEMIES.vuchuc.seed)
	check(first.seed == seed and second.seed == 0.0 and shaman.seed == 0.0 and shaman.aid > Data.SEED_EVERY - 0.2, "Vu Chúc gieo hạt lên con đứng đầu")
	shaman.aid = 0.0
	_run_arena(sim, 0.1)
	check(second.seed == seed, "con đứng đầu đã có hạt thì gieo cho con kế tiếp")
	sim._hit(dummy, first, 5000.0, false)
	check(not first.dead and is_equal_approx(first.hp, 1000.0 * seed / 100.0) and first.seed == 0.0 and regrown[0] == 1, "con mang hạt chết thì đứng dậy với %d%%%% máu: %.0f" % [int(seed), first.hp])
	shaman.aid = 0.0
	_run_arena(sim, 0.1)
	check(first.seed == 0.0 and first.regrown, "con đã tái sinh thì không được gieo hạt lần nữa")
	sim._hit(dummy, first, 5000.0, false)
	check(first.dead and regrown[0] == 1, "chỉ đứng dậy một lần")


## Old forest boss skills that take time to show, and the great boss's own move.
func _test_forest_bosses() -> void:
	# Ceaseless Growth: each use raises attack over the starting value, stopping at the maximum.
	var sim := _arena({"slime": 390.0})
	var king := sim.enemies[0]
	king.kind = "mocvuong"
	king.info = Data.ENEMIES.mocvuong
	king.rank = 2
	king.skills.assign(["sinhsinh"])
	king.atk = 100.0
	for i in Data.GROW_KING_MAX + 2:
		sim._cast_boss(king, sim.friends())
	check(is_equal_approx(king.atk, 100.0 + Data.GROW_KING * Data.GROW_KING_MAX) and is_equal_approx(king.gain, Data.GROW_KING * Data.GROW_KING_MAX), "trùm lớn tối đa %d lần, mỗi lần %d%%%%: công %.0f" % [Data.GROW_KING_MAX, int(Data.GROW_KING), king.atk])

	# Slumber Spores: the whole team sleeps; whoever is hit wakes, the rest sleep until time is up. The mushroom
	# boss splits off young on death.
	sim = _arena({"slime": 390.0})
	king = sim.enemies[0]
	king.kind = "covuong"
	king.info = Data.ENEMIES.covuong
	king.rank = 2
	king.skills.assign(["mehon"])
	king.stun = 99.0
	sim._cast_boss(king, sim.friends())
	check(sim.heroes.all(func(u: Sim.Unit) -> bool: return u.asleep and u.stun >= Data.SLEEP_TIME), "bào tử ru cả đội ngủ %d giây" % int(Data.SLEEP_TIME))
	sim._hit(king, sim.heroes[0], 10.0, false)
	check(not sim.heroes[0].asleep and sim.heroes[0].stun == 0.0 and sim.heroes[1].asleep and sim.heroes[1].stun > 0.0, "trúng đòn thì tỉnh, người khác vẫn ngủ")
	_run_arena(sim, Data.SLEEP_TIME + 0.2)
	check(sim.heroes.all(func(u: Sim.Unit) -> bool: return not u.asleep and u.stun <= 0.0), "hết giờ thì cả đội tỉnh")
	king.hp = 1.0
	sim._hit(Sim.Unit.new(), king, 10.0, false)
	_run_arena(sim, 0.05)
	check(king.dead and sim.enemies.size() == 2 and sim.enemies.all(func(e: Sim.Unit) -> bool: return e.bud), "trùm nấm chết thì tách ra hai Khuẩn Nhân con")

	# Heart-Bewitching Bloom: the hero with the highest attack turns on teammates with weaker hits, until time is up.
	sim = _arena({"slime": 390.0})
	king = sim.enemies[0]
	king.kind = "hoahau"
	king.info = Data.ENEMIES.hoahau
	king.rank = 2
	king.skills.assign(["mihoac"])
	king.stun = 99.0
	var mage := sim.heroes[2]
	var friendly: Array[Dictionary] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.tag == "charm":
			friendly.append({"kind": info.unit.kind, "amount": info.amount, "taken": info.unit.taken}))
	sim._cast_boss(king, sim.friends())
	check(mage.charm == Data.CHARM_TIME and sim.heroes[0].charm == 0.0 and sim.heroes[1].charm == 0.0, "mê hoặc người có công cao nhất")
	_run_arena(sim, Data.CHARM_TIME - 0.2)
	var soft := mage.atk * Data.CHARM_HIT / 100.0
	check(friendly.size() >= 1 and friendly.all(func(hit: Dictionary) -> bool: return hit.kind != mage.kind and hit.amount <= soft * 1.1 * hit.taken + 0.01), "người bị mê hoặc đánh đồng đội bằng %d%%%% công: %s" % [int(Data.CHARM_HIT), friendly])
	var count := friendly.size()
	_run_arena(sim, 2.0)
	check(mage.charm == 0.0 and friendly.size() == count, "hết mê hoặc thì thôi đánh đồng đội")
	# A charmed hero cannot finish off teammates with their own moves.
	mage.mods = {"execute": 90.0}
	var victim := sim.heroes[1]
	victim.max_hp = 1000.0
	victim.hp = 500.0
	sim._hit(mage, victim, 1.0, false, "charm")
	check(victim.hp > 400.0, "đòn mê hoặc không kích hoạt kết liễu lên đồng đội: %.0f" % victim.hp)

	# Three Soul-Chasing Arrows: three arrows into the lowest-HP hero, stronger if that hero is below 40% HP; after
	# shooting the boss hides.
	sim = _arena({"slime": 390.0})
	king = sim.enemies[0]
	king.kind = "tienvuong"
	king.info = Data.ENEMIES.tienvuong
	king.rank = 2
	king.skills.assign(["truyhon"])
	king.atk = 100.0
	var weak := sim.heroes[1]
	weak.max_hp = 1000.0
	weak.hp = 330.0
	var arrows: Array[float] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.unit == weak and info.tag == "":
			arrows.append(info.amount))
	sim._cast_boss(king, sim.friends())
	king.stun = 99.0
	check(sim.shots.size() == 3 and sim.shots.all(func(shot: Sim.Shot) -> bool: return shot.target == weak and shot.style == "arrow") and is_equal_approx(king.hidden, Data.BOSS_CAMO), "ba mũi tên vào người yếu máu nhất, rồi trùm ẩn mình")
	_run_arena(sim, 1.2)
	var each := 100.0 * Data.ARROW_HIT / 100.0 * (1.0 + Data.ARROW_FINISH / 100.0) * weak.taken
	check(arrows.size() == 3 and arrows.all(func(amount: float) -> bool: return amount >= each * 0.9 - 0.01 and amount <= each * 1.1 + 0.01), "mỗi mũi tên mạnh thêm khi mục tiêu dưới 40%%%% máu: %s" % [arrows])

	# Heaven-Piercing World Tree: at half HP forms a spirit fruit exactly once; if the fruit isn't destroyed in
	# time it ripens and the tree grows stronger.
	var s := State.new()
	s.best_depth = 400
	s.go_to(50)
	s.stage = Data.STAGES_PER_NIGHT
	var grove := Sim.new(s)
	grove.wave = Data.WAVES_PER_STAGE
	var named := {}
	var ripened := [0]
	grove.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "skill" and info.unit.is_boss():
			named[info.id] = named.get(info.id, 0) + 1
		if kind == "ripen":
			ripened[0] += 1)
	_run_arena(grove, Sim.NIGHT_TITLE_TIME + Sim.INTRO_TIME + 0.5)
	var tree := grove.boss()
	check(tree != null and tree.kind == "kienmoc" and tree.is_giant() and grove.phase == Sim.Phase.FIGHT, "Kiến Mộc ra trận ở cảnh 5-10")
	for unit in grove.heroes:
		unit.max_hp = 1e18
		unit.hp = 1e18
	tree.max_hp = 1e12
	tree.hp = 0.6e12
	_run_arena(grove, 1.0)
	check(not tree.raged and grove.enemies.all(func(e: Sim.Unit) -> bool: return e.kind != "linhqua"), "còn trên nửa máu thì chưa kết quả")
	tree.hp = 0.49e12
	_run_arena(grove, Data.TURN_TIME + 0.1)
	var pods := grove.enemies.filter(func(e: Sim.Unit) -> bool: return e.kind == "linhqua")
	check(tree.raged and named.get("ketqua", 0) == 1 and pods.size() == Data.FRUIT_COUNT and pods.all(func(e: Sim.Unit) -> bool: return e.master == tree), "còn nửa máu thì Kiến Mộc kết %d linh quả" % Data.FRUIT_COUNT)
	var lead: float = grove.heroes.map(func(u: Sim.Unit) -> float: return u.x).max()
	check(pods.all(func(e: Sim.Unit) -> bool: return e.x > lead and e.x - lead <= grove.heroes[0].reach), "quả mọc ngay trước mặt đội, trong tầm của người đứng đầu")
	check(grove._pick_target(grove.heroes[1], grove.enemies) in pods, "đội quay sang đánh quả trước")
	tree.skill_left = 99.0
	for unit in grove.heroes:
		unit.stun = 99.0
	var base := tree.atk
	grove._hit(Sim.Unit.new(), pods[0], 1e30, false)
	_run_arena(grove, float(Data.ENEMIES.linhqua.ripen) + 0.3)
	var gain := float(Data.ENEMIES.linhqua.fruit)
	var left := Data.FRUIT_COUNT - 1
	check(ripened[0] == left and is_equal_approx(tree.gain, gain * left) and is_equal_approx(tree.atk, base * (1.0 + gain * left / 100.0)), "hạ được một quả, hai quả còn lại chín: cây thêm %d%%%% công" % int(gain * left))
	check(grove.enemies.all(func(e: Sim.Unit) -> bool: return e.kind != "linhqua") and named.get("ketqua", 0) == 1, "quả chín xong thì biến mất, cây không kết quả lần nữa")


## Every event, enemy and skill has its own sound (or is deliberately silent), and every file really exists.
func _test_sounds() -> void:
	var Sounds: GDScript = load("res://scripts/sounds.gd")
	var regex := RegEx.create_from_string("event\\.emit\\(\"(\\w+)\"")
	var found_events := regex.search_all(FileAccess.get_file_as_string("res://scripts/battle_sim.gd"))
	check(found_events.size() > 60, "đọc được các sự kiện từ mã nguồn: %d" % found_events.size())
	var lost: Array = found_events.map(func(found: RegExMatch) -> String: return found.get_string(1)).filter(func(kind: String) -> bool:
		return int(Sounds.EVENTS.has(kind)) + int(kind in Sounds.CHOSEN) + int(kind in Sounds.SILENT) != 1)
	check(lost.is_empty(), "mọi sự kiện trong trận đều được chọn tiếng hoặc cố ý im %s" % [lost])
	var kinds: Array = Data.ENEMIES.keys().filter(func(kind: String) -> bool:
		return Sounds.BODIES.values().filter(func(body: Dictionary) -> bool: return kind in body.kinds).size() != 1)
	check(kinds.is_empty(), "mỗi con quái thuộc đúng một nhóm tiếng kêu %s" % [kinds])
	var styles: Array = Data.ENEMIES.values().map(func(foe: Dictionary) -> String: return foe.get("bolt", foe.get("shot", "claw"))).filter(func(style: String) -> bool: return not Sounds.STYLES.has(style))
	check(styles.is_empty(), "mỗi kiểu đạn đều có tiếng trúng đòn %s" % [styles])
	check(Data.BOSS_ACTS.keys().all(func(id: String) -> bool: return Sounds.BOSS_ACTS.has(id)), "mỗi giai đoạn của trùm có tiếng riêng")
	var mute: Array = Data.BOSS_SKILLS.keys().filter(func(id: String) -> bool: return Sounds.skill_of(id, "", false).is_empty())
	for hero: Dictionary in Data.HEROES:
		var ids: Array = Skills.nodes(hero.id).keys().filter(func(id: String) -> bool: return Skills.is_active(id) or (Skills.node(id).has("auto") and not id in Sounds.AMBIENT)) + Legacy.ULTIMATES[hero.id].map(func(ult: Dictionary) -> String: return ult.id)
		mute.append_array(ids.filter(func(id: String) -> bool: return Sounds.skill_of(id, hero.id, true).is_empty()))
		if not Sounds.WEAPONS.has(hero.id):
			mute.append(hero.id)
	check(mute.is_empty(), "mọi kỹ năng của đội, của boss và mọi tuyệt kỹ đều có tiếng %s" % [mute])
	var files := {"crit": 1, "ult": 1, "hero_fall": 1, "boss_fall": 1, "level_up": 1, "blast": 1}
	check(Sounds.MATE_SKILLS.keys() == Companions.SPECIES.map(func(info: Dictionary) -> String: return info.id), "mọi linh sủng đều có tiếng kỹ năng")
	for table: Dictionary in [Sounds.ICONS, Sounds.SPECIAL, Sounds.BOSS_SKILLS, Sounds.EVENTS, Sounds.MATE_SKILLS, Sounds.BOSS_ACTS]:
		for line: Array in table.values():
			files[line[0]] = 1
	for pair: Array in Sounds.STYLES.values():
		files[pair[0]] = 1
		files[pair[1]] = 1
	for body: Dictionary in Sounds.BODIES.values():
		for part: String in ["bite", "cry", "die"]:
			files[body[part]] = 1
	files.erase("")
	var gone: Array = files.keys().filter(func(file: String) -> bool: return Sounds.takes(file).is_empty())
	check(gone.is_empty() and files.size() > 50, "%d tiếng đều có file thật %s" % [files.size(), gone])
	var same: Array = files.keys().filter(func(file: String) -> bool: return (file.begins_with("hit_") or file == "crit") and Sounds.takes(file).size() < 4)
	check(same.is_empty(), "tiếng trúng đòn nào cũng có ít nhất bốn bản để không lặp %s" % [same])


## The boss of 2-5 gives the first egg, each great boss one of its chapter, other bosses now and then.
func _test_egg_drops() -> void:
	check(Companions.SPECIES.size() == Data.LAST_CHAPTER, "mỗi màn một loài linh sủng")
	for info in Companions.SPECIES:
		for form in Companions.FORMS.size():
			var name := "pet_%s_%d" % [info.id, form]
			check(Sprites.frames(name).size() == 3, "%s dạng %d có đủ hình" % [info.id, form])
			check(Sprites.frames(name + "@rare").size() == 3 and Sprites.frames(name + "@rare")[0].get_image().get_data() != Sprites.frames(name)[0].get_image().get_data(), "%s dạng %d có màu Dị Chủng" % [info.id, form])
		check(Sprites.frames("egg_" + info.id).size() == 2 and not Sprites.ART.has("pet_%s_0" % info.id), "trứng %s có hình lành và nứt" % info.id)
	var s := State.new()
	s.rng.seed = 5
	for night: int in [1, 10, 14, 16, 20]:
		s.night = night
		check(s.egg_loot().is_empty(), "chưa có quả đầu tiên thì trùm cảnh %d không rơi trứng" % night)
	s.night = Companions.FIRST_NIGHT
	check(Data.scene_label(s.night) == "2-5", "quả đầu tiên ở %s" % Data.scene_label(s.night))
	var first := s.egg_loot()
	check(first.size() == 1 and first[0].id == 1 and s.egg_loot() == first, "trùm 2-5 chắc chắn rơi trứng U Minh")
	s.gain_loot(first[0])
	s.gain_loot(first[0])
	check(s.eggs.is_empty() and s.nest.kind == 1 and s.egg_gifts == ["first"], "quà chỉ nhận một lần, tự vào ổ")
	s.best_depth = Data.depth(21, 1)
	check(s.egg_chapters() == [1, 2], "đại trùm màn 1 và 2 còn giữ trứng: %s" % [s.egg_chapters()])
	for chapter in range(1, Data.LAST_CHAPTER + 1):
		s.night = chapter * Data.SCENES_PER_CHAPTER
		var gift := s.egg_loot()
		check(gift.size() == 1 and gift[0].id == chapter - 1, "đại trùm màn %d rơi trứng loài màn đó" % chapter)
		s.gain_loot(gift[0])
	check(s.eggs == [0, 1, 2, 3, 4, 5] and s.egg_chapters().is_empty(), "trứng hứa trước không mất dù quá ba chỗ: %s" % [s.eggs])
	for k in 50:
		check(s.egg_loot().is_empty(), "đủ trứng chờ thì trùm không rơi nữa")
	check(s.egg_wait == [0, 0], "đủ trứng thì cũng không tính lượt hụt")
	s.eggs.assign([0])
	s.ready_eggs.assign([{"kind": 0, "warmth": 0}, {"kind": 0, "warmth": 0}])
	for k in 50:
		check(s.egg_loot().is_empty(), "trứng chờ đón cũng chiếm chỗ")
	s.eggs.clear()
	s.ready_eggs.clear()
	# Truncated geometric distribution: mean wait (1 - q^n) / p, that is 12.83 scene bosses and 9.21 great bosses.
	for case: Array in [[33, 0, 12.83], [40, 1, 9.21]]:
		s.night = case[0]
		var drops := 0
		var dry := 0
		var longest := 0
		for k in 9000:
			var loot := s.egg_loot()
			dry += 1
			if not loot.is_empty():
				check(loot[0].id == 3, "cảnh màn 4 rơi trứng Thương Hải")
				drops += 1
				longest = maxi(longest, dry)
				dry = 0
		check(longest == Companions.EGG_PITIES[case[1]] and absf(9000.0 / drops - case[2]) < 0.8, "cảnh %d: trung bình %.2f trùm một trứng, chậm nhất %d" % [case[0], 9000.0 / drops, longest])
	s.enter_secret(0, 1)
	check(s.secret == 0 and s.egg_loot().is_empty(), "bí cảnh không rơi trứng")
	# In a real battle: the egg sits in the boss's box and reaches the pen.
	var play := State.new()
	play.night = Companions.FIRST_NIGHT
	play.stage = Data.STAGES_PER_NIGHT
	play.best_depth = play.current_depth()
	for hero in play.heroes:
		hero.level = 200
		hero.realm = 6
		hero.train = 200
	var sim := Sim.new(play)
	sim.wave = Data.WAVES_PER_STAGE
	for tick in 30 * 120:
		sim.step(1.0 / 30.0)
		if not play.nest.is_empty():
			break
	check(play.nest.get("kind", -1) == 1, "hạ trùm 2-5 trong trận thật thì có trứng")


func _test_hatching() -> void:
	var s := State.new()
	var now := [5e8]
	s.rng.seed = 9
	s.clock = func() -> float: return now[0]
	s.tend_nest()
	check(s.nest.is_empty() and s.hatch() == -1 and not s.pen_waiting() and s.shown_egg().is_empty(), "chưa có trứng")
	s._gain_egg(1)
	check(s.nest.kind == 1 and s.hatch_left() == 600.0 and s.eggs.is_empty() and not s.pen_waiting(), "trứng đầu tiên tự vào ổ, ấp 10 phút")
	check(not s.warm_egg(), "không có linh thảo thì không ủ được")
	s.herbs.assign([{"id": 0, "years": 59}, {"id": 2, "years": 100}, {"id": 0, "years": 60}, {"id": 1, "years": 30}, {"id": 0, "years": 500}])
	check(s.ripe_herbs() == [3, 2, 4, 1], "cây đủ tuổi rẻ nhất trước: %s" % [s.ripe_herbs()])
	check(s.warm_egg() and s.herbs.size() == 4 and not s.herbs.any(func(h: Dictionary) -> bool: return int(h.id) == 1), "ủ tốn cây rẻ nhất, cây non không bị dùng")
	for kind: int in [0, 2, 3]:
		s._gain_egg(kind)
	check(s.eggs == [0, 2, 3] and s.hurry_egg(2) and s.eggs == [3, 0, 2] and not s.hurry_egg(0) and not s.hurry_egg(7), "xếp quả muốn ấp trước")
	now[0] += 599.0
	s.tend_nest()
	check(s.hatch() == -1 and s.ready_eggs.is_empty(), "chưa tới giờ thì chưa nở")
	now[0] -= 99999.0
	check(s.hatch_left() == 600.0, "đồng hồ máy chỉnh lùi thì chờ lại từ đầu, không quá")
	now[0] += 99999.0 + 1.0
	s.tend_nest()
	check(s.can_hatch() and s.pen_waiting() and s.nest.kind == 3 and s.hatch_left() == 3600.0 and s.eggs == [0, 2], "nở xong thì quả kế tiếp tự vào ổ, ấp 1 giờ")
	check(s.shown_egg().kind == 1 and s.warm_egg() and s.warm_egg() and not s.warm_egg() and s.ready_eggs[0].warmth == 3 and s.nest.warmth == 0, "trứng chờ đón vẫn ủ thêm được, nhiều nhất ba cây")
	# The game closed for a long time: the line keeps moving without losing a second.
	now[0] += 3600.0 * 2.5
	s.tend_nest()
	check(s.ready_eggs.map(func(egg: Dictionary) -> int: return egg.kind) == [1, 3, 0] and s.nest.kind == 2 and is_equal_approx(s.hatch_left(), 1800.0), "tắt game 2,5 giờ: thêm hai quả nở, quả sau còn %s giây" % s.hatch_left())
	now[0] += 36000.0
	s.tend_nest()
	check(s.ready_eggs.size() == 4 and s.nest.is_empty(), "hết trứng thì ổ trống")
	check(s.hatch() == 0 and s.companions[0].kind == 1 and s.companions[0].level == 1 and s.companions[0].form == 0 and s.hatched == 1, "đón U Minh cấp 1")
	while s.companions.size() < Companions.PEN_SIZE:
		s.companions.append(Companions.newborn(2, [0, 0, 0]))
	check(not s.can_hatch() and s.hatch() == -1 and s.ready_eggs.size() == 3, "Linh Viên đầy thì trứng chờ, không mất")
	s.release(3)
	check(s.hatch() == Companions.PEN_SIZE - 1 and s.companions[-1].kind == 3, "có chỗ thì nở")
	for warmth in Companions.WARM_MAX + 1:
		var odds := Companions.odds(warmth)
		check(is_equal_approx(odds.reduce(func(a: float, b: float) -> float: return a + b, 0.0), 100.0) and odds.min() >= 0.0, "tỉ lệ ủ %d cây cộng lại đủ 100" % warmth)
		var seen: Array[int] = [0, 0, 0, 0, 0]
		for k in 20000:
			seen[Companions.roll_grade(s.rng, warmth)] += 1
		for grade in 5:
			check(absf(seen[grade] / 200.0 - odds[grade]) < 1.2, "ủ %d cây, phẩm %d ra %.1f%%, đúng %.1f%%" % [warmth, grade, seen[grade] / 200.0, odds[grade]])
	check(is_equal_approx(Companions.top_odds(0), 9.0) and is_equal_approx(Companions.top_odds(3), 16.5), "ủ đủ thì Địa, Thiên từ 9% lên 16.5%")


## Bloodlines: odds, and that nothing in a pet's life changes them.
func _test_bloods() -> void:
	var s := State.new()
	s.rng.seed = 21
	check(is_equal_approx(Companions.BLOOD_ODDS.reduce(func(a: float, b: float) -> float: return a + b, 0.0), 100.0), "tỉ lệ Huyết Mạch cộng đủ 100")
	var seen: Array[int] = [0, 0, 0]
	for k in 40000:
		seen[Companions.roll_blood(s.rng)] += 1
	for blood in 3:
		check(absf(seen[blood] / 400.0 - Companions.BLOOD_ODDS[blood]) < 0.8, "Huyết Mạch %d ra %.1f%%" % [blood, seen[blood] / 400.0])
	var rares := 0
	for k in 8000:
		s.ready_eggs.assign([{"kind": 2, "warmth": 0}])
		var pet: Dictionary = s.companions[s.hatch()]
		rares += int(pet.blood == Companions.Blood.RARE)
		s.companions.clear()
		s.mate_pick = -1
	check(absf(rares / 80.0 - 5.0) < 0.9, "ấp thật cũng ra %.1f%% Dị Chủng, không có bảo hiểm" % (rares / 80.0))
	var plain := Companions.newborn(1, [2, 2, 2])
	var rare := Companions.newborn(1, [2, 2, 2], Companions.Blood.RARE)
	var twin := Companions.newborn(1, [2, 2, 2], Companions.Blood.TWIN)
	for info in Companions.SPECIES:
		for form in 3:
			for grade in 5:
				var auras: Array = range(3).map(func(blood: int) -> float:
					var pet := Companions.newborn(Companions.find(info.id), [0, grade, 0], blood)
					pet.form = form
					return Companions.aura(pet))
				var base: float = info.aura * Companions.AURA_GROWTH[form] * Companions.GRADES[grade]
				check(auras[0] == roundf(base) and auras[0] < auras[1] and auras[1] < auras[2] and auras.all(func(value: float) -> bool: return value == roundf(value)), "bị động %s là số nguyên, Huyết Mạch cao hơn thì nhiều hơn: %s" % [info.id, auras])
				if base >= 10.0:
					check(auras[1] == roundf(base * 1.15) and auras[2] == roundf(base * 1.25), "bị động %s đúng +15%%, +25%%: %s" % [info.id, auras])
	check(Companions.blood_text(Companions.Blood.TWIN).contains("15%") and Companions.blood_text(Companions.Blood.RARE).contains("25%"), "chữ Huyết Mạch nói tới bị động")
	for power: Callable in [Companions.bite, Companions.skill_power]:
		check(is_equal_approx(power.call(rare), power.call(plain) * 1.4) and is_equal_approx(power.call(twin), power.call(plain)), "Dị Chủng mạnh ×1.4, Song Nha chỉ cắn thêm")
	check(Companions.art(rare) == "pet_meo_0@rare" and Companions.art(twin) == "pet_meo_0", "chỉ Dị Chủng đổi màu")
	check(Companions.talent_text(rare, 1).contains("2 hồn") and Companions.talent_text(plain, 1).contains("3 hồn"), "U Minh Dị Chủng giữ ít hồn hơn")
	rare.merge({"form": 2, "level": 41}, true)
	s.companions.assign([rare])
	s.marrow = 9000
	for k in 200:
		s.wash(0, k % 3)
	check(rare.blood == Companions.Blood.RARE and not s.set_talent(0, 1), "tẩy tủy không đổi Huyết Mạch, Dị Chủng không cần chọn thiên phú")
	# In battle.
	for blood: int in [0, 1, 2]:
		var sim := _mated("ca", 2, 0)
		sim.state.companions[0].merge({"blood": blood, "level": 60}, true)
		var foe := _foe(sim, "soi", 300.0)
		foe.bark = 0.0
		sim._mate_wait = 1e12
		sim.mate.cooldown = 0.0
		var count := [0]
		sim.event.connect(func(kind: String, _info: Dictionary) -> void: count[0] += int(kind == "bite"))
		for k in 30000:
			sim._step_mate(0.1)
		var each: float = (foe.max_hp - foe.hp) / count[0] / (sim.mate.owner.atk * 1.8 * sim._bonus(sim.mate, foe) * foe.taken)
		check(absf(each - [1.0, 1.5, 1.4][blood]) < 0.05, "Huyết Mạch %d: mỗi lượt cắn ×%.2f" % [blood, each])
	var sim := _mated("gau", 2, -1)
	sim.state.companions[0].blood = Companions.Blood.RARE
	var line: Array = [_foe(sim, "soi", 300.0), _foe(sim, "soi", 330.0)]
	sim._step_mate(0.05)
	check(line[1].stun > 0.0 and line[0].buff("vuln") == 20.0, "Dị Chủng dùng cả hai thiên phú")
	sim = _mated("meo", 2, -1)
	sim.state.companions[0].blood = Companions.Blood.RARE
	for k in 12:
		var weak := _foe(sim, "soi", 300.0 + k * 20.0)
		weak.hp = 1.0
	sim.mate_souls = 3
	for k in 12:
		sim._step_mate(0.05)
		sim.enemies = sim.enemies.filter(func(foe: Sim.Unit) -> bool: return not foe.dead)
	check(sim.enemies.size() == 11 and sim.mate_souls == 2, "U Minh Dị Chủng không vồ liên hoàn: còn %d con" % sim.enemies.size())


## Setting a pet free gives back 80% of its demon cores, highest tiers first, and never more than it ate.
func _test_core_refund() -> void:
	var s := State.new()
	s.companions.assign([Companions.newborn(0, [0, 0, 0]), Companions.newborn(1, [0, 0, 0])])
	check(s.refund(0).is_empty(), "chưa ăn gì thì không hoàn gì")
	s.companions[0].kills = INF
	s.cores.assign([10, 9, 8, 0, 0, 0, 0, 0])
	for k in 19:
		s.feed(0)
	s.best_depth = Data.depth(21, 1)
	s.herbs.assign([{"id": 0, "years": 60}, {"id": 0, "years": 60}])
	check(s.evolve(0) and s.core_count() == 0 and s.companions[0].eaten == [10, 9, 8, 0, 0, 0, 0, 0], "nhớ đúng yêu đan đã ăn")
	check(s.refund(0) == [4, 9, 8, 0, 0, 0, 0, 0], "27 viên hoàn 21, giữ lại viên bậc thấp: %s" % [s.refund(0)])
	s.release(0)
	check(s.cores == [4, 9, 8, 0, 0, 0, 0, 0] and s.companions.size() == 1, "thả xong yêu đan về kho")


## Pets learn from kills, but only a demon core turns a full bar into a level.
func _test_pet_xp() -> void:
	var s := State.new()
	s.companions.assign([Companions.newborn(0, [0, 0, 0]), Companions.newborn(1, [0, 0, 0])])
	s.set_mate(0, 0)
	s.field_mate()
	var pet := s.companions[0]
	s.cores[0] = 99
	check(Companions.kills_need(1) == 20 and Companions.kills_need(59) == 150, "cấp 1 cần 20 con, cấp 59 cần 150 con")
	check(not s.can_feed(0) and not s.feed(0) and s.cores[0] == 99, "chưa đủ kinh nghiệm thì có yêu đan cũng không ăn")
	for k in 19:
		s.add_pet_kills(1.0)
	check(not s.feed(0) and pet.kills == 19.0 and s.companions[1].kills == 0.0, "mỗi con quái là 1, con ở nhà không nhận gì")
	s.add_pet_kills(2.0)
	check(pet.level == 1 and s.can_feed(0) and not s.can_feed(1), "đầy thanh thì chờ cho ăn, không tự lên cấp")
	check(s.feed(0) and pet.level == 2 and s.cores[0] == 98 and pet.kills == 1.0 and not s.feed(0), "ăn một viên lên một cấp, phần dư giữ lại")
	s.add_pet_kills(1e30)
	check(Companions.levels_ready(pet) == Companions.LEVEL_STORE and s.companions[1].kills == 0.0, "trữ nhiều nhất %d cấp" % Companions.levels_ready(pet))
	for k in 9:
		s.feed(0)
	check(pet.level == 7 and s.cores[0] == 93, "ăn hết phần đã trữ rồi dừng: cấp %d" % pet.level)
	s.cores.fill(0)
	s.add_pet_kills(1e30)
	check(not s.can_feed(0), "đủ kinh nghiệm mà hết yêu đan thì chờ")
	pet.level = 20
	pet.kills = 0.0
	s.cores[0] = 99
	s.add_pet_kills(1e30)
	check(pet.kills == 0.0 and Companions.levels_ready(pet) == 0 and not s.feed(0), "đầy cấp mà chưa tiến hóa thì không nhận kinh nghiệm")
	pet.level = 18
	s.add_pet_kills(1e30)
	check(Companions.levels_ready(pet) == 2 and s.feed(0) and s.feed(0) and pet.level == 20 and pet.kills < 1.0, "gần đầy cấp thì chỉ trữ tới cấp 20: còn dư %s" % pet.kills)
	s.best_depth = Data.depth(21, 1)
	s.herbs.assign([{"id": 0, "years": 60}, {"id": 0, "years": 60}])
	check(s.evolve(0) and pet.level == 21, "tiến hóa")
	s.add_pet_kills(1.0)
	check(is_equal_approx(pet.kills, 1.0), "tiến hóa xong thì nhận tiếp")
	pet.merge({"form": 2, "level": 60, "kills": 0.0}, true)
	s.add_pet_kills(1e60)
	check(pet.kills == 0.0, "cấp 60 thì thôi nhận")
	s.set_mate(1, 0)
	s.add_pet_kills(1.0)
	check(s.companions[1].kills == 0.0, "vừa chọn, chưa ra trận thì chưa nhận")
	s.field_mate()
	s.add_pet_kills(1.0)
	check(s.companions[1].kills == 1.0, "ra trận rồi thì nhận")
	s.rest_mate()
	s.field_mate()
	s.add_pet_kills(1.0)
	check(s.companions[1].kills == 1.0, "cả bầy nghỉ thì không con nào nhận")
	for level in range(1, 60):
		var full := Companions.newborn(0, [0, 0, 0])
		full.merge({"level": level, "form": 0 if level < 20 else 1 if level < 40 else 2}, true)
		full.kills = Companions.kills_room(full)
		check(Companions.levels_ready(full) == mini(Companions.LEVEL_STORE, Companions.CAPS[full.form] - level), "cấp %d trữ đầy thì lên được %d cấp" % [level, Companions.levels_ready(full)])
	# Mulin's passive helps pets too, and each level asks for more than the one before.
	var t := State.new()
	t.companions.append(Companions.newborn(4, [0, 0, 0]))
	t.set_mate(0, 0)
	t.field_mate()
	t.add_pet_kills(1.0)
	check(is_equal_approx(t.companions[0].kills, 1.06), "bị động Mộc Linh cộng cả cho linh sủng")
	for level in range(2, 60):
		check(Companions.kills_need(level) > Companions.kills_need(level - 1), "cấp %d cần nhiều hơn cấp trước" % level)
	# A strong enemy counts the same as a weak one.
	for night: int in [2, 28, 58]:
		var there := _mated("gau", 0)
		there.state.companions[0].merge({"level": 1, "kills": 0.0}, true)
		there.state.night = night
		there._kill(_foe(there, "soi", 300.0))
		there._kill(_foe(there, "langvuong", 300.0, 2))
		check(there.state.companions[0].kills == 2.0, "cảnh %d: hai con quái là 2 kinh nghiệm" % night)
	# From real kills on the main road, none from secret realms.
	var sim := _mated("gau", 0)
	var one := sim.state.companions[0]
	one.merge({"level": 1, "kills": 0.0}, true)
	sim._kill(_foe(sim, "soi", 300.0))
	check(one.kills == 1.0, "hạ quái thì có kinh nghiệm")
	one.kills = 0.0
	sim.state.secret = 0
	sim._kill(_foe(sim, "soi", 300.0))
	check(one.kills == 0.0, "bí cảnh không cho kinh nghiệm")


func _test_pet_growth() -> void:
	var s := State.new()
	s.companions.append(Companions.newborn(4, [0, 0, 0]))
	var pet := s.companions[0]
	pet.kills = INF
	check(not s.feed(0), "không có yêu đan thì không ăn")
	s.cores.assign([0, 2, 40, 0, 0, 0, 0, 0])
	check(s.food_core() == 1 and s.feed(0) and s.feed(0) and s.feed(0) and s.cores[1] == 0 and s.cores[2] == 39 and pet.level == 4, "ăn bậc thấp trước, mỗi viên một cấp")
	for k in 30:
		s.feed(0)
	check(pet.level == 20 and s.cores[2] == 23 and not s.feed(0), "đầy cấp thì không ăn thêm, không phí yêu đan")
	s.herbs.assign([{"id": 0, "years": 60}, {"id": 0, "years": 60}, {"id": 0, "years": 5}])
	check(not s.can_evolve(0) and not s.evolve(0), "chưa tới màn 3 thì chưa tiến hóa")
	s.best_depth = Data.depth(21, 1) - 1
	check(not s.form_open(0), "vừa đánh trùm 2-10 vẫn chưa mở")
	s.best_depth += 1
	s.cores[2] = 7
	check(not s.evolve(0), "thiếu yêu đan")
	s.cores[2] = 5
	s.cores[0] = 4
	check(s.evolve(0) and pet.form == 1 and pet.level == 21 and s.core_count() == 1 and s.herbs == [{"id": 0, "years": 5}], "tiến hóa trừ đúng 8 yêu đan và 2 linh thảo đủ tuổi")
	check(not s.set_talent(0, 0), "chưa Thánh thể thì chưa có thiên phú")
	s.cores[0] = 99
	for k in 40:
		s.feed(0)
	s.herbs.assign([{"id": 0, "years": 60}, {"id": 1, "years": 30}])
	check(pet.level == 40 and not s.evolve(0), "chưa tới màn 5 thì chưa lên Thánh thể")
	s.best_depth = Data.depth(41, 1)
	check(s.evolve(0) and pet.form == 2 and pet.level == 41, "Thánh thể từ màn 5")
	check(s.set_talent(0, 1) and s.set_talent(0, 0) and pet.talent == 0 and not s.set_talent(0, 2), "chọn và đổi thiên phú")
	for k in 40:
		s.feed(0)
	check(pet.level == 60 and not s.form_open(0) and not s.can_evolve(0) and not s.feed(0), "cấp 60 là cao nhất")
	# Same numbers as the measured set.
	check(is_equal_approx(Companions.bite(pet), 180.0) and is_equal_approx(Companions.bite(Companions.newborn(0, [4, 0, 0])), 105.0), "cú cắn 70% tới 180% Công")
	check(is_equal_approx(Companions.skill_power(pet), 2.4) and is_equal_approx(Companions.aura(pet), 23.0), "Thánh thể cấp 60: kỹ năng ×2.4, bị động +50%")
	_test_pet_late()
	check(is_equal_approx(Companions.aura(Companions.newborn(2, [0, 4, 0])), 18.0), "Ấu thể được 40% bị động, tư chất Thiên ×1.5")
	check(Companions.skill_text(pet).contains("1.9 giây") and Companions.aura_text(pet).contains("23%"), "chữ kỹ năng theo sức hiện tại: %s" % Companions.skill_text(pet))
	for kind in Companions.SPECIES.size():
		for form in 3:
			var one := Companions.newborn(kind, [1, 1, 1])
			one.form = form
			for text: String in [Companions.skill_text(one), Companions.aura_text(one), Companions.talent_text(one, 0), Companions.talent_text(one, 1)]:
				check(not text.contains("{") and not text.begins_with("MATE_"), "chữ đủ số: %s" % text)


## In the last form every level raises the skill and the passive; the first two forms only bite harder.
func _test_pet_late() -> void:
	for kind in Companions.SPECIES.size():
		for blood in 3:
			var pet := Companions.newborn(kind, [0, 0, 0], blood)
			for form in 3:
				pet.form = form
				pet.level = 1 if form == 0 else Companions.CAPS[form - 1] + 1
				var skill := Companions.skill_power(pet)
				var aura := Companions.aura(pet)
				var last := skill
				while pet.level < Companions.CAPS[form]:
					var before := Companions.aura(pet)
					pet.level += 1
					check(Companions.aura(pet) >= before and (Companions.skill_power(pet) > last if form == 2 else Companions.skill_power(pet) == last), "dạng %d cấp %d: kỹ năng, bị động đúng theo cấp" % [form + 1, pet.level])
					last = Companions.skill_power(pet)
				check(is_equal_approx(last, skill * (1.5 if form == 2 else 1.0)) and (Companions.aura(pet) > aura if form == 2 else Companions.aura(pet) == aura), "%s dạng %d: cả dạng tăng kỹ năng ×%.2f, bị động %s lên %s" % [Companions.SPECIES[kind].id, form + 1, last / skill, aura, Companions.aura(pet)])
	var best := Companions.newborn(2, [4, 4, 4], Companions.Blood.RARE)
	best.merge({"form": 2, "level": 60}, true)
	check(Companions.skill_text(best).contains("80%"), "chữ Dương Sa không vượt mức trần: %s" % Companions.skill_text(best))


## Washing never makes a pet worse, and improves it within WASH_PITY tries.
func _test_pet_wash() -> void:
	var s := State.new()
	s.rng.seed = 11
	s.companions.append(Companions.newborn(0, [0, 3, 4]))
	var pet := s.companions[0]
	check(s.wash(0, 0) == -1, "không có Linh Tủy thì không tẩy được")
	s.marrow = 1000000
	check(s.wash(0, 2) == -1 and s.marrow == 1000000, "đã Thiên thì không tẩy, không tốn")
	var slowest := 0
	for k in 3000:
		pet.apt.assign([k % 4, 0, 0])
		pet.miss.assign([0, 0, 0])
		var tries := 0
		while pet.apt[0] == k % 4 and tries < 50:
			tries += 1
			var before := s.marrow
			var rolled := s.wash(0, 0)
			check(s.marrow == before - Companions.WASH_COST and pet.apt[0] == maxi(rolled, k % 4), "chỉ nhận phẩm cao hơn")
		check(pet.miss[0] == 0 and pet.miss[1] == 0, "lên phẩm thì đếm lại từ đầu")
		slowest = maxi(slowest, tries)
	check(slowest == Companions.WASH_PITY, "chậm nhất %d lần là lên phẩm" % slowest)
	s.marrow = 0
	s.companions.assign([Companions.newborn(5, [1, 2, 3]), Companions.newborn(3, [0, 0, 0])])
	s.companions[0].form = 1
	check(s.release(0) == 12 and s.marrow == 12 and s.companions.size() == 1 and s.companions[0].kind == 3, "thả về rừng đúng con, để lại Linh Tủy")
	check(s.release(5) == 0 and s.companions.size() == 1, "thả con không có thì không sao")


func _test_pet_save() -> void:
	var s := State.new()
	s.save_path = "user://save_pettest.json"
	s.eggs.assign([5, 0])
	s.nest = {"kind": 3, "at": 1234, "warmth": 2, "time": 3600}
	s.clock = func() -> float: return 2000.0
	s.companions.assign([Companions.newborn(1, [0, 2, 4]), Companions.newborn(4, [1, 1, 1])])
	s.companions[1].merge({"form": 2, "level": 52, "talent": 1, "miss": [3, 0, 9] as Array[int]}, true)
	s.marrow = 17
	s.egg_wait.assign([6, 3])
	s.ready_eggs.assign([{"kind": 2, "warmth": 3}])
	s.companions[0].blood = Companions.Blood.RARE
	s.companions[0].kills = 13.0
	s.companions[1].eaten.assign([1, 2, 0, 0, 0, 0, 0, 5])
	s.companions[0].eaten.assign([0, 0, 0, 0, 0, 0, 0, 0])
	s.hatched = 4
	s.egg_gifts.assign(["first", "2"])
	s.set_mate(1, 2)
	s.save()
	var back := State.new()
	back.clock = s.clock
	back.save_path = s.save_path
	back.load_game()
	for key: String in ["eggs", "nest", "ready_eggs", "companions", "marrow", "egg_wait", "hatched", "egg_gifts", "mate_pick", "mate_owner"]:
		check(back.get(key) == s.get(key), "lưu và nạp %s: %s" % [key, back.get(key)])
	check(back.companions[1].apt is Array[int] and back.companions[1].miss is Array[int], "nạp xong vẫn đúng kiểu")
	check(str(s.to_dict().eggs) == str(["rong", "gau"]) and s.eggs == [5, 0], "lưu theo tên loài, không đụng tới trạng thái đang chơi")
	check(back.fielded.pet.kind == 4 and back.fielded.owner == 2, "mở lại game thì linh sủng vẫn ra trận")
	# Closed for an hour and a half more.
	back = State.new()
	back.clock = func() -> float: return 1234.0 + 5400.0
	back.save_path = s.save_path
	back.load_game()
	check(back.ready_eggs == [{"kind": 2, "warmth": 3}, {"kind": 3, "warmth": 2}] and back.nest.kind == 5 and back.eggs == [0] and is_equal_approx(back.hatch_left(), 1800.0), "mở lại game thì trứng đã nở thêm: %s" % [back.ready_eggs])
	# Broken entries are dropped or pulled back into range.
	var data := s.to_dict().duplicate(true)
	data.ready_eggs = [3, {"kind": "lạ"}, {"kind": "ca", "warmth": 99}]
	data.companions[0].erase("blood")
	data.egg_wait = 7
	data.mate = {"pet": 77, "owner": "lạ"}
	data.eggs = ["gau", "lạ", 5]
	data.nest = {"kind": "lạ"}
	data.companions = [7, {"kind": "lạ"}, {"kind": "rong", "level": 99, "form": 1, "apt": [9, "x"], "talent": 1}, {"kind": "ca", "level": 3, "form": 2, "blood": 9}]
	data.marrow = -4
	_write(s.save_path, data)
	back.load_game()
	check(back.eggs.is_empty() and back.nest.kind == 0 and back.ready_eggs == [{"kind": 3, "warmth": 3}] and back.egg_wait == [0, 0] and back.marrow == 0 and back.companions.size() == 2, "bản lưu hỏng một phần vẫn nạp được")
	check(back.companions[0].level == 40 and back.companions[0].apt == [4, 0, 0] and back.companions[0].talent == -1 and back.companions[1].level == 41, "cấp và tư chất về đúng khoảng: %s" % [back.companions])
	check(back.companions[1].blood == Companions.Blood.RARE and back.companions[0].blood in [0, 1, 2] and back.companions[0].eaten[0] == 46, "pet cũ được quay Huyết Mạch và tính lại yêu đan đã ăn: %s" % [back.companions[0].eaten])
	check(back.mate_pick == 1 and back.mate_owner in back.team, "chủ nhân lạ thì theo người trong đội")
	# Saves from before pets get the eggs promised along the road they have travelled, exactly once.
	for key: String in ["eggs", "nest", "ready_eggs", "companions", "marrow", "egg_wait", "hatched", "egg_gifts"]:
		data.erase(key)
	for case: Array in [[Data.depth(15, 5), []], [Data.depth(16, 1), [0]], [Data.depth(35, 2), [0, 1, 2]], [Data.depth(Data.LAST_NIGHT + 1, 1), [0, 1, 2, 3, 4, 5]]]:
		data.best_depth = case[0]
		data.night = 1
		_write(s.save_path, data)
		back = State.new()
		back.save_path = s.save_path
		back.load_game()
		check(back.eggs == case[1] and back.nest.get("kind", -1) == (-1 if case[1].is_empty() else 1), "bản lưu cũ ở độ sâu %d được bù %s" % [case[0], back.eggs])
		back.save()
		back.load_game()
		check(back.eggs == case[1], "nạp lại không bù thêm lần nữa")
	back.reset()
	check(back.eggs.is_empty() and back.companions.is_empty() and back.nest.is_empty() and back.egg_gifts.is_empty(), "chơi lại từ đầu thì Linh Viên trống")
	DirAccess.remove_absolute(s.save_path)


## A team of heroes at this scene with one pet of common aptitude, in the middle of an empty fight.
func _mated(species: String, form: int, talent := -1, owner := 1, line: Array[int] = [0, 1, 2]) -> Sim:
	var s := State.new()
	s.rng.seed = 5
	s.settings.auto_equip = false
	s.team.assign(line)
	for hero in s.heroes:
		hero.level = 100
		hero.realm = 3
	for i in s.heroes.size():
		_spend(s, i, 0)
	s.night = 28
	s.best_depth = Data.depth(28, 1)
	var pet := Companions.newborn(Companions.find(species), [0, 0, 0])
	pet.merge({"form": form, "level": [20, 40, 41][form], "talent": talent}, true)
	s.companions.append(pet)
	s.set_mate(0, owner)
	var sim := Sim.new(s)
	sim.phase = Sim.Phase.FIGHT
	sim.enemies.clear()
	for unit in sim.heroes:
		unit.crit = 0.0
	sim.mate.cooldown = 1e9
	sim._reset_mate_wave()
	return sim


func _foe(sim: Sim, kind: String, x: float, rank := 0) -> Sim.Unit:
	var foe := sim._enemy({"kind": kind, "rank": rank})
	# As strong as an enemy of depth 100.
	foe.atk *= Data.enemy_atk(100) / sim.state.foe_atk()
	foe.bark *= Data.enemy_hp(100) / sim.state.foe_hp()
	foe.x = x
	foe.max_hp = 1e12
	foe.hp = 1e12
	foe.buried = false
	sim.enemies.append(foe)
	return foe


## Who the pet follows, when changes take effect, and what happens when its owner leaves.
func _test_mate_pick() -> void:
	var s := State.new()
	s.rng.seed = 3
	s.companions.assign([Companions.newborn(0, [0, 0, 0]), Companions.newborn(5, [0, 0, 0]), Companions.newborn(4, [0, 0, 0])])
	check(s.pen_waiting() and not s.set_mate(0, 5) and not s.set_mate(9, 0) and s.mate_pick == -1, "chỉ theo người trong đội")
	var sim := Sim.new(s)
	check(sim.mate == null and s.fielded.is_empty(), "chưa chọn thì không có linh sủng ra trận")
	check(s.set_mate(0, 1) and not s.pen_waiting() and sim.mate == null, "vừa chọn thì chưa vào ngay")
	sim._spawn_wave()
	check(sim.mate != null and sim.mate.owner.hero == 1 and sim.mate.kind == "pet_gau_0", "linh sủng đầu tiên vào từ đợt kế tiếp")
	check(not sim.mate in sim.friends() and not sim.mate in sim.heroes and sim.mate.is_ally(), "quái không nhắm được vào linh sủng")
	s.set_mate(1, 2)
	sim._spawn_wave()
	check(sim.mate.kind == "pet_gau_0" and s.fielded.owner == 1, "đổi con khác giữa cảnh thì chưa đổi ngay")
	check(s.release(1) == 0 and s.companions.size() == 3, "con đang theo đội thì không thả được")
	s.release(0)
	check(s.mate_pick == 0 and s.companions[0].kind == 5, "thả con khác thì vẫn giữ đúng con đang theo")
	s.stage = 1
	sim.restart_stage()
	check(sim.mate.kind == "pet_rong_0" and sim.mate.owner.hero == 2, "đầu cảnh sau thì đổi")
	s.companions[0].form = 1
	s.changed.emit()
	sim.refresh_stats()
	check(sim.mate.kind == "pet_rong_1", "tiến hóa giữa trận thì đổi hình ngay")
	s.put_in_team(s.team.find(2), 3)
	check(s.mate_owner in s.team and s.fielded.owner == s.mate_owner, "chủ nhân rời đội thì theo người khác ngay")
	sim.step(0.05)
	check(sim.mate.owner in sim.heroes, "trong trận cũng đổi chủ")
	s.rest_mate()
	sim.restart_stage()
	check(sim.mate == null and s.fielded.is_empty() and s.mate_aura("rong") == 0.0, "cho nghỉ thì cảnh sau vắng mặt, hết bị động")
	s.set_mate(0, s.team[0])
	sim.restart_stage()
	s.changed.connect(sim.refresh_stats)
	var pets := s.companions.duplicate()
	s.reset()
	check(sim.mate == null, "chơi lại từ đầu giữa cảnh thì linh sủng biến mất")
	sim.step(0.05)
	s.changed.disconnect(sim.refresh_stats)
	s.companions.assign(pets)
	# Mulin does not pick Tie Gu by itself.
	s.team.assign([5, 2])
	s.heroes[5].train = 100
	s.set_mate(1, 2)
	check(s.companions[1].kind == 4 and s._best_owner() == 2, "Mộc Linh không tự theo Thiết Cốt")
	s.set_mate(0, 2)
	check(s._best_owner() == 5, "con khác thì theo người Công cao nhất")
	# The Grounds of Inheritance are entered alone.
	s.field_mate()
	s.trial_hero = 5
	s.field_mate()
	check(s.fielded.is_empty() and s.mate_pick == 0, "vào Truyền Thừa thì linh sủng ở ngoài")
	# The first pet hatched follows someone by itself, unless automatic gear is off.
	for auto: bool in [true, false]:
		var t := State.new()
		t.settings.auto_equip = auto
		t.ready_eggs.assign([{"kind": 1, "warmth": 0}])
		t.hatch()
		check((t.mate_pick == 0 and t.mate_owner in t.team) == auto, "con đầu tiên nở ra, tự mang đồ %s" % auto)


## Each passive changes its own stat by the exact amount, and nothing else.
func _test_mate_auras() -> void:
	for info in Companions.SPECIES:
		var s := State.new()
		s.heroes[0].train = 100
		s.companions.append(Companions.newborn(Companions.find(info.id), [0, 1, 0]))
		s.companions[0].form = 1
		var plain := s.hero_stats(0)
		s.set_mate(0, 0)
		check(s.hero_stats(0) == plain, "%s mới chọn, chưa ra trận thì chưa có bị động" % info.id)
		s.field_mate()
		var now := s.hero_stats(0)
		var share: float = roundf(info.aura * 0.7 * 1.1) / 100.0
		for key: String in plain:
			var want: float = plain[key]
			if key == {"gau": "hp", "rong": "atk"}.get(info.id, ""):
				want *= 1.0 + share
			elif key == "crit" and info.id == "meo":
				want += share
			check(is_equal_approx(now[key], want), "bị động %s: %s = %s, đúng %s" % [info.id, key, now[key], want])
		var gained := s.add_gold(100.0)
		check(is_equal_approx(gained, 100.0 * (Data.stone_flow(s.top_chapter()) + (share if info.id == "ca" else 0.0))), "bị động %s: linh thạch %s" % [info.id, gained])
		s.add_xp(0, 1.0)
		check(is_equal_approx(s.heroes[0].xp, 1.0 + (share if info.id == "moclinh" else 0.0)), "bị động %s: kinh nghiệm %s" % [info.id, s.heroes[0].xp])
		var sim := Sim.new(s)
		sim.timer = 10.0
		sim._step_walk(1.0)
		check(is_equal_approx(sim.timer, 9.0 - (share if info.id == "cao" else 0.0)), "bị động %s: đi đường %s" % [info.id, sim.timer])


## Every skill and talent, against the numbers written in Companions.
func _test_mate_skills() -> void:
	var seen := []
	var watch := func(sim: Sim) -> void:
		seen.clear()
		sim.event.connect(func(kind: String, info: Dictionary) -> void:
			if kind in ["bite", "mate"]:
				seen.append(kind))
	# Bite: every 1.4 seconds at the first enemy, none while the owner is down.
	var sim := _mated("gau", 0)
	watch.call(sim)
	var near := _foe(sim, "soi", 300.0)
	var far := _foe(sim, "soi", 500.0)
	near.bark = 0.0
	sim.mate.cooldown = 0.0
	var atk := sim._roster[1].atk
	for i in 100:
		sim._step_mate(0.1)
	var bites := seen.count("bite")
	check(bites in [7, 8] and far.hp == far.max_hp, "10 giây cắn %d lần, chỉ con đứng đầu" % bites)
	var each := (near.max_hp - near.hp) / bites / (atk * Companions.bite(sim.state.companions[0]) / 100.0 * sim._bonus(sim.mate, near) * near.taken)
	check(absf(each - 1.0) < 0.1, "mỗi cú đúng sát thương: %.2f" % each)
	check(seen.count("mate") == 0, "Ấu thể chưa có kỹ năng")
	sim._roster[1].dead = true
	seen.clear()
	for i in 50:
		sim._step_mate(0.1)
	check(seen.is_empty(), "chủ nhân gục thì linh sủng đứng yên")
	# Yunzhu.
	for talent: int in [-1, 0, 1]:
		sim = _mated("gau", 1 if talent < 0 else 2, talent)
		watch.call(sim)
		var power := 1.0 if talent < 0 else 1.6
		var line: Array = [_foe(sim, "soi", 500.0), _foe(sim, "soi", 520.0), _foe(sim, "soi", 540.0), _foe(sim, "soi", 560.0)]
		sim._step_mate(0.05)
		check(seen.is_empty(), "Phi Trúc chờ quái tới gần")
		line[0].x = 430.0
		for i in 40:
			sim._step_mate(0.05)
		check(seen.count("mate") == 1 and is_equal_approx(line[0].stun, 2.0 * power), "Phi Trúc mỗi đợt một lần, choáng %.2f giây" % line[0].stun)
		check(line.slice(1).map(func(foe: Sim.Unit) -> bool: return is_equal_approx(foe.stun, 0.8 * power)) == [talent == 0, talent == 0, false], "Trúc Lâm nảy sang hai con sau")
		check(line[0].buff("vuln") == (20.0 if talent == 1 else 0.0), "Thiết Trúc")
		sim._reset_mate_wave()
		sim._step_mate(0.05)
		check(seen.count("mate") == 2, "đợt sau ném tiếp")
	var boss := _foe(_mated("gau", 1), "langvuong", 400.0, 2)
	check(boss.is_boss(), "có trùm để thử")
	# Youming.
	for talent: int in [-1, 0, 1]:
		sim = _mated("meo", 1 if talent < 0 else 2, talent)
		watch.call(sim)
		var weak := _foe(sim, "soi", 300.0)
		var strong := _foe(sim, "soi", 500.0)
		weak.hp = 1e9
		var need := 3 if talent == 0 else 5
		sim.mate_souls = need - 1
		sim._step_mate(0.05)
		check(seen.is_empty(), "chưa đủ hồn thì chưa vồ")
		var victim := _foe(sim, "soi", 600.0)
		if talent == 1:
			strong.hp = 5e8
			strong.max_hp = 5e8
			weak.hp = 1.0
			strong.hp = 2.0
		sim._kill(victim)
		sim.enemies.erase(victim)
		sim._step_mate(0.05)
		check(seen == ["mate"] and strong.hp < (2.0 if talent == 1 else strong.max_hp) and weak.hp in [1.0, 1e9], "đủ %d hồn thì vồ con nhiều máu nhất" % need)
		if talent == 1:
			check(strong.dead and sim.mate_souls >= 3, "Đoạt Mệnh giữ lại hồn khi vồ chết")
		else:
			check(sim.mate_souls == 0, "vồ xong thì hết hồn")
	sim = _mated("meo", 1)
	boss = _foe(sim, "langvuong", 500.0, 2)
	boss.hp = boss.max_hp * 0.83
	sim._step_mate(0.05)
	check(sim.mate_souls == 2, "trùm mất 17%% máu cho %d hồn" % sim.mate_souls)
	sim._step_mate(0.05)
	check(sim.mate_souls == 2, "không tính lại phần máu cũ")
	# Sha'er.
	for talent: int in [-1, 0, 1]:
		sim = _mated("cao", 1 if talent < 0 else 2, talent)
		watch.call(sim)
		var weaken := 22.0 if talent < 0 else 35.2
		var front := _foe(sim, "soi", 200.0)
		var shooters: Array = [_foe(sim, "saho", 450.0), _foe(sim, "saho", 480.0), _foe(sim, "saho", 510.0)]
		for i in 58:
			sim._step_mate(0.05)
		check(seen.is_empty(), "Dương Sa chưa tới 3 giây đầu")
		for i in 6:
			sim._step_mate(0.05)
		var hit := shooters.filter(func(foe: Sim.Unit) -> bool: return is_equal_approx(foe.buff("sand"), weaken)).size()
		check(seen == ["mate"] and hit == (3 if talent == 0 else 2) and front.buff("sand") == 0.0, "hất trúng %d con đánh xa, giảm %.1f%%" % [hit, shooters[0].buff("sand")])
		check(shooters[0].buff("slow") == (25.0 if talent == 1 else 0.0), "Lưu Sa")
		var hero := sim._roster[0]
		hero.mods = {}
		hero.hp = hero.max_hp
		var clean := _foe(sim, "saho", 550.0)
		sim._hit(clean, hero, hero.max_hp * 0.1, false)
		var full := hero.max_hp - hero.hp
		hero.hp = hero.max_hp
		sim._hit(shooters[0], hero, hero.max_hp * 0.1, false)
		check(absf((hero.max_hp - hero.hp) / full - (1.0 - weaken / 100.0)) < 0.01, "quái dính cát đánh yếu đi")
	sim = _mated("cao", 1)
	boss = _foe(sim, "langvuong", 400.0, 2)
	sim._mate_wait = 0.0
	sim._step_mate(0.05)
	var ranged := float(boss.info.range) >= Sim.SAND_RANGED
	check(is_equal_approx(boss.buff("sand"), 11.0 if ranged else 5.5), "trùm chỉ chịu một nửa, không có quái đánh xa thì thêm một nửa: %.1f" % boss.buff("sand"))
	# Canghai.
	for talent: int in [-1, 0, 1]:
		sim = _mated("ca", 1 if talent < 0 else 2, talent)
		watch.call(sim)
		var foe := _foe(sim, "soi", 500.0)
		foe.atk = 100.0
		for i in 2:
			sim._add_dot(foe, sim._roster[i], "burn", 100.0 * (2 - i), 9.0, 1)
			sim._roster[i].add_buff("weak", 30.0, 9.0)
			sim._roster[i].hp = sim._roster[i].max_hp * 0.5
		sim._mate_wait = 0.0
		sim._step_mate(0.05)
		var washed := range(3).filter(func(i: int) -> bool: return sim._roster[i].dots.is_empty() and sim._roster[i].buff("weak") == 0.0 and sim._roster[i].hp > sim._roster[i].max_hp * 0.5 and sim._roster[i].hp < sim._roster[i].max_hp)
		check(seen == ["mate"] and washed == ([0, 1] if talent == 0 else washed.slice(0, 1)) and washed.size() == (2 if talent == 0 else 1), "rửa và hồi máu cho %s" % [washed])
		var one := sim._roster[washed[0]]
		check(is_equal_approx(one.hp / one.max_hp, 0.5 + (0.05 if talent < 0 else 0.08)), "hồi đúng %.3f" % (one.hp / one.max_hp - 0.5))
		var before := one.hp
		sim._hit(foe, one, 1000.0, false, "burn")
		check((one.hp == before) == (talent == 1), "Thủy Y miễn lửa")
	sim = _mated("ca", 1)
	watch.call(sim)
	sim._mate_wait = 0.0
	sim._step_mate(0.05)
	check(seen.is_empty(), "cả đội khỏe và sạch thì để dành")
	sim._roster[2].hp = sim._roster[2].max_hp * 0.7
	sim._roster[0].hp = sim._roster[0].max_hp * 0.6
	sim._step_mate(0.05)
	check(seen == ["mate"] and sim._roster[0].hp > sim._roster[0].max_hp * 0.64 and is_equal_approx(sim._roster[2].hp, sim._roster[2].max_hp * 0.7), "không ai dính thì hồi người yếu nhất")
	# Mulin.
	for talent: int in [-1, 0, 1]:
		sim = _mated("moclinh", 1 if talent < 0 else 2, talent)
		for i in 3:
			sim._roster[i].loadout.assign(["a", "b"])
			sim._roster[i].waits = [9.0 - i, 4.0]
		sim._pass_leaf(sim._roster[0])
		check(sim._roster[2].waits == [7.0, 4.0], "người không phải chủ nhân tung chiêu thì thôi")
		sim._pass_leaf(sim._roster[1])
		var got: Array = [0, 1, 2].map(func(i: int) -> Array: return [snappedf(9.0 - i - sim._roster[i].waits[0], 0.001), snappedf(4.0 - sim._roster[i].waits[1], 0.001)])
		var wanted: Array = {-1: [[0.8, 0.8], [0.0, 0.0], [0.0, 0.0]], 0: [[0.896, 0.896], [0.0, 0.0], [0.896, 0.896]], 1: [[3.84, 0.0], [0.0, 0.0], [0.0, 0.0]]}[talent]
		check(got == wanted, "Truyền Diệp thiên phú %d: %s" % [talent, got])
	# Chiyan.
	for talent: int in [-1, 0, 1]:
		sim = _mated("rong", 1 if talent < 0 else 2, talent)
		watch.call(sim)
		boss = _foe(sim, "langvuong", 500.0, 2)
		boss.hp = boss.max_hp * 0.51
		sim._step_mate(0.05)
		check(seen.is_empty(), "trùm còn quá nửa máu thì chưa phun")
		boss.hp = boss.max_hp * 0.5
		var start := boss.hp
		for i in 40:
			sim._step_mate(0.05)
		var dealt := (start - boss.hp) / (sim.mate.owner.atk * 30.0 * (1.0 if talent < 0 else 1.6) * sim._bonus(sim.mate, boss) * boss.taken)
		check(seen == ["mate"] and absf(dealt - 1.0) < 0.08, "Long Tức một lần, sát thương %.2f" % dealt)
		check(boss.dotted("burn") == (talent == 1), "Phần Cốt")
		boss.hp = boss.max_hp * 0.25
		for i in 40:
			sim._step_mate(0.05)
		check(seen.count("mate") == (2 if talent == 0 else 1), "Tái Viêm phun thêm lần nữa")
	sim = _mated("rong", 1)
	watch.call(sim)
	var small := _foe(sim, "soi", 400.0)
	var tough := _foe(sim, "soi", 500.0)
	tough.max_hp = 2e12
	tough.hp = 1.1e12
	small.hp = 1.0e11
	sim._step_mate(0.05)
	check(seen.is_empty(), "đợt thường chờ con trâu nhất còn nửa máu")
	tough.hp = 1e12
	for i in 60:
		sim._step_mate(0.05)
	check(seen == ["mate"] and small.hp < 1.0e11, "đợt thường phun nhỏ một lần")


func _test_localization() -> void:
	var tables := Loc.parse(Loc.PATH)
	check(tables.keys().slice(0, 2) == ["EN", "VI"] and tables.VI.size() > 600, "đọc được file Excel: %s, %d dòng" % [tables.keys(), tables.get("VI", {}).size()])
	var id_shape := RegEx.create_from_string("\"((?:UI|GUIDE|STEP|NOTICE|LOOT|BATTLE|GAME|MAP|SCENE|REALM|HERO|PET|BOSS_SKILL|BOSS_ACT|ENEMY|GEM|RARITY|SECRET|PILL|CORE|HERB|SKILL|RELIC|MATE)_[A-Z0-9_]+)\"")
	var used := {"LANGUAGE_NAME": true}
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd"):
			for found in id_shape.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
				used[found.get_string(1)] = true
	var number := RegEx.create_from_string("%[-+0-9.]*[a-z%]")
	var key := RegEx.create_from_string("\\{\\w+\\}")
	var viet := RegEx.create_from_string("[ăâđêôơưĂÂĐÊÔƠƯà-ãè-ìò-õùúýạ-ỹ]")
	for id: String in used:
		for code: String in tables:
			check(tables[code].has(id), "%s có chữ ở cột %s" % [id, code])
	for id: String in tables.VI:
		check(used.has(id), "%s trong file Excel có được dùng" % id)
		for code: String in tables:
			var text: String = tables[code].get(id, "")
			var source: String = tables.VI[id]
			# %s, %d must have the right type and order; {name} ones can be reordered.
			check(number.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string()) == number.search_all(source).map(func(m: RegExMatch) -> String: return m.get_string()), "%s cột %s: các chỗ %%s, %%d khớp với bản tiếng Việt" % [id, code])
			var keys := key.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string())
			for name in key.search_all(source):
				check(name.get_string() in keys, "%s cột %s: còn thiếu %s" % [id, code, name.get_string()])
		check(id == "LANGUAGE_NAME" or viet.search(tables.EN.get(id, "")) == null, "%s cột EN không còn chữ tiếng Việt" % id)
	check(Loc.use("EN") == "EN" and Loc.t("UI_TAB_BAG") == "Bag" and Data.night_name(1) == "Misty Bamboo Dawn", "đổi sang tiếng Anh")
	check(Data.realm_name(0, 10) == "Qi Refining 4" and Data.realm_name(1, 60) == "Foundation (Peak)", "tên cảnh giới tiếng Anh: %s, %s" % [Data.realm_name(0, 10), Data.realm_name(1, 60)])
	check(Loc.t("KHONG_CO_ID") == "KHONG_CO_ID" and Loc.use("XX") == "VI", "ID lạ trả về nguyên vẹn, ngôn ngữ lạ thì dùng tiếng Việt")
	check(Loc.t("GUIDE_PEAK_TEXT").contains("\n\n") and not Loc.t("GUIDE_PEAK_TEXT").contains("\r"), "chữ nhiều dòng giữ đúng chỗ xuống dòng")
	var s := State.new()
	check(s.settings.lang == "VI", "mặc định là tiếng Việt")
	check(not Gems.make(s.rng, "cong", 1, 1, 1).has("name"), "tên ngọc không lưu theo viên nên đổi ngôn ngữ là đổi theo")


## A Ling Wei who has reached Void Refining, with enough points in this branch.
func _heir(branch: int, scrolls := 99, index := 1) -> State:
	var s := State.new()
	s.rng.seed = 4
	s.save_path = "user://save_legacytest.json"
	s.settings.auto_equip = false
	for hero in s.heroes:
		hero.level = 155
		hero.realm = Legacy.REALM
	_spend(s, index, branch)
	s.scrolls = scrolls
	return s


## Ultimate data, requirements to learn, price, layers.
func _test_legacy() -> void:
	for hero in Data.HEROES:
		var ults: Array = Legacy.ULTIMATES[hero.id]
		check(ults.size() == Skills.TREES[hero.id].branches.size(), "%s có một tuyệt kỹ cho mỗi nhánh" % hero.id)
		for ult: Dictionary in ults:
			check(SkillArt.ICONS.has(ult.icon) and Loc.t(ult.hint) != ult.hint, "%s có hình và câu bí ẩn" % ult.id)
			for key: String in ult.v:
				check(Loc.t(ult.desc).contains("{%s}" % key), "%s có nói tới %s" % [ult.id, key])
			var master: Dictionary = Legacy.MASTERS[hero.id]
			check(Data.BOSS_SKILLS[master.skills[ult.id]].name == ult.name and master.might.size() == 2, "%s có tổ sư truyền dạy" % ult.id)
			check(Skills.node(ult.id).is_empty(), "%s không trùng id với kỹ năng thường" % ult.id)
	var s := _heir(0, 0)
	check(not s.can_enter_trial(1, "kiem_vuc"), "thiếu Tàn Quyển thì chưa vào được")
	s.scrolls = 3
	check(s.can_enter_trial(1, "kiem_vuc") and s.can_enter_trial(1, "kiem_tram"), "cộng nhánh nào cũng học được cả hai tuyệt kỹ")
	var ranks: Dictionary = s.heroes[1].skills.duplicate()
	s.reset_skills(1)
	check(s.can_enter_trial(1, "kiem_vuc"), "chưa cộng điểm nào cũng vào được")
	s.heroes[1].skills = ranks
	s.heroes[1].realm = Legacy.REALM - 1
	check(not s.can_enter_trial(1, "kiem_vuc") and not s.legacy_revealed(1), "chưa tới Luyện Hư thì chưa đọc được, chưa vào được")
	s.heroes[1].realm = Legacy.REALM
	check(s.can_enter_trial(0, "thuan_nhac") and not s.can_enter_trial(0, "kiem_vuc"), "tuyệt kỹ của người khác thì không vào được")
	check(s.enter_trial(1, "kiem_vuc") and s.scrolls == 0 and s.fighters() == [1], "vào truyền thừa một mình, tốn 3 Tàn Quyển")
	s.leave_trial()
	check(s.fighters() == s.team and s.can_enter_trial(1, "kiem_vuc") and s.enter_trial(1, "kiem_vuc"), "rời ra rồi vào lại không tốn thêm")
	var now := [1000000.0]
	s.clock = func() -> float: return now[0]
	s.pass_trial(6, "")
	s.pass_trial(6, "edge")
	s.finish_trial()
	check(s.trial_hero == -1 and s.insight_left(1) == (30 - 12) * 60, "6 ngộ tính thì ngộ đạo 18 phút")
	check(s.settle_insights().is_empty() and not s.can_enter_trial(1, "kiem_tram"), "chưa ngộ xong thì chưa học được, cũng chưa đi truyền thừa khác")
	now[0] += 18 * 60 + 1
	check(s.settle_insights() == [1] and s.ult_rank(1, "kiem_vuc") == 1 and s.heroes[1].ult == "kiem_vuc", "hết giờ thì học được và mang theo luôn")
	check(s.trial_cost(1) == Legacy.NEXT_COST, "tuyệt kỹ thứ hai tốn nhiều hơn")
	s.reset_skills(1)
	check(s.heroes[1].ult == "kiem_vuc" and s.ult_rank(1, "kiem_vuc") == 1, "tẩy điểm vẫn giữ tuyệt kỹ")
	check(not s.set_ult(1, "kiem_tram") and s.set_ult(1, "") and s.set_ult(1, "kiem_vuc"), "chỉ mang được tuyệt kỹ đã học")
	s.scrolls = 100
	check(not s.upgrade_ult(1, "kiem_vuc"), "chưa lên Hợp Thể thì chưa lên tầng 2")
	s.heroes[1].realm = Data.REALMS.size() - 1
	check(s.upgrade_ult(1, "kiem_vuc") and s.upgrade_ult(1, "kiem_vuc") and s.upgrade_ult(1, "kiem_vuc") and not s.upgrade_ult(1, "kiem_vuc"), "lên tới tầng 4 là hết")
	check(s.scrolls == 100 - 25 and Legacy.REALM + Legacy.MAX_RANK == Data.REALMS.size(), "tốn 5 + 8 + 12 Tàn Quyển, mỗi cảnh giới cao một tầng")
	var found := [0, 0]
	for i in 400:
		found[0] += s.roll_secret_box(4, 5).filter(func(loot: Dictionary) -> bool: return loot.kind == "scroll").size()
		found[1] += s.roll_secret_box(5, 5).filter(func(loot: Dictionary) -> bool: return loot.kind == "scroll").size()
	check(found[0] == 0 and found[1] > 170 and found[1] < 260, "Tàn Quyển chỉ rơi từ Hư Không Liệt Cốc: %s" % [found])
	var dry := 0
	var longest := 0
	for i in 400:
		dry = 0 if s.roll_secret_box(5, 1).any(func(loot: Dictionary) -> bool: return loot.kind == "scroll") else dry + 1
		longest = maxi(longest, dry)
	check(longest == Legacy.SCROLL_PITY - 1, "chậm nhất 4 hộp phải có một Tàn Quyển: %d" % longest)


## True Essence, and Ling Wei's two Ultimates in battle.
func _test_ultimates() -> void:
	for id: String in ["kiem_vuc", "kiem_tram"]:
		var s := _heir(0)
		s.team.assign([1])
		s.heroes[1].ults = {id: 1}
		s.heroes[1].ult = id
		s.heroes[1].loadout.assign(["", ""])
		var sim := _arena({"nhayvuong": 400.0, "slime": 380.0}, s)
		var hero := sim.heroes[0]
		for foe in sim.enemies:
			foe.max_hp = hero.atk * 1e4
			foe.hp = foe.max_hp
			foe.atk = 0.0
			foe.speed = 0.0
		sim.enemies[0].hp = sim.enemies[0].max_hp
		sim.enemies[1].hp *= 0.5
		sim.enemies[0].rank = 2
		sim.enemies[0].skill_left = 1e9
		hero.x = 250.0
		var king := sim.enemies[0]
		_run_arena(sim, 5.0)
		check(hero.chi > 5.0 and hero.chi < Sim.CHI_MAX and sim.domain.is_empty() and hero.channel == 0.0, "%s: đánh thường tích Chân Nguyên, chưa đầy thì chưa tung" % id)
		hero.chi = Sim.CHI_MAX
		_run_arena(sim, 0.7)
		if id == "kiem_vuc":
			check(not sim.domain.is_empty() and hero.chi < 10.0, "đầy Chân Nguyên thì mở kiếm vực")
			var before := king.hp
			_run_arena(sim, 8.5)
			var worth := (before - king.hp) / hero.atk
			check(sim.domain.is_empty() and worth > 25.0, "kiếm vực kéo dài 8 giây, đánh rất đau: %.0f lần công" % worth)
		else:
			check(hero.channel > 0.0, "đầy Chân Nguyên thì tụ lực")
			var before := king.hp
			_run_arena(sim, 1.5)
			check(is_equal_approx(before, king.hp) or before - king.hp < hero.atk * 5.0, "đang tụ lực thì chưa chém")
			_run_arena(sim, 1.6)
			check(before - king.hp > hero.atk * 24.0 and sim.enemies[1].hp > 0.0, "chém con nhiều máu nhất, chắc chắn chí mạng")
			king.hp = 1.0
			sim.enemies[1].hp = 0.5
			hero.chi = Sim.CHI_MAX
			hero.cooldown = 99.0
			_run_arena(sim, 3.3)
			check(king.dead and hero.chi >= 30.0, "hạ được mục tiêu thì hoàn lại Chân Nguyên: %.0f" % hero.chi)
	# Saving it for the boss, a swapped Ultimate applies from the next stage, and running out of enemies while
	# charging loses no True Essence.
	var s := _heir(1)
	s.heroes[1].ults = {"kiem_vuc": 1, "kiem_tram": 1}
	s.heroes[1].ult = "kiem_tram"
	s.stage = Data.STAGES_PER_NIGHT - 1
	var sim := Sim.new(s)
	var hero := sim._roster[1]
	hero.chi = Sim.CHI_MAX
	sim.wave = 3
	sim.phase = Sim.Phase.FIGHT
	sim._spawn_wave()
	for foe in sim.enemies:
		foe.x = 420.0
	check(not sim._ult_wanted(hero, sim.enemies), "chặng ngay trước trùm thì để dành")
	s.stage = 2
	check(sim._ult_wanted(hero, sim.enemies), "đợt cuối của chặng thường thì tung")
	s.set_ult(1, "kiem_vuc")
	sim._stage_key = s.place_key()
	sim.step(1.0 / 30.0)
	check(hero.ult == "kiem_tram", "đang đánh thì chưa đổi tuyệt kỹ")
	sim._begin_stage()
	check(hero.ult == "kiem_vuc" and hero.chi == 0.0, "sang chặng sau thì đổi, tích lại Chân Nguyên từ đầu")
	hero.channel = 1.0
	sim._settle(hero)
	check(hero.channel == 0.0 and hero.chi == Sim.CHI_MAX, "hết quái giữa lúc tụ lực thì giữ Chân Nguyên")


## Goes through the whole Grounds of Inheritance: if nobody chooses it chooses itself, a loss re-enters the
## same trial, clearing it brings enlightenment.
## Everyone can complete both of their inheritances on automatic choices, with no battle that never ends.
func _test_all_trials(index: int) -> void:
	var kind: String = Data.HEROES[index].id
	# Four combinations: two skill branches times two Ultimates.
	for combo in 4:
		var id: String = Legacy.ULTIMATES[kind][combo % 2].id
		@warning_ignore("integer_division")
		var s := _heir(combo / 2, 99, index)
		var sim := Sim.new(s)
		var used := [0]
		var longest := [0.0]
		sim.event.connect(func(what: String, info: Dictionary) -> void:
			if what == "skill" and info.unit.kind == Legacy.MASTERS[kind].kind and info.id == Legacy.MASTERS[kind].skills[id]:
				used[0] += 1)
		var time := 0.0
		var duel := 0.0
		while s.heroes[index].insight.is_empty() and time < 1200.0:
			if s.trial_hero < 0:
				s.enter_trial(index, id)
				duel = 0.0
			sim.step(1.0 / 30.0)
			time += 1.0 / 30.0
			if sim.boss() != null and sim.phase == Sim.Phase.FIGHT:
				duel += 1.0 / 30.0
				longest[0] = maxf(longest[0], duel)
		check(time < 1200.0, "%s: để máy tự đi cũng qua được, mất %.0f giây" % [id, time])
		check(used[0] > 0, "%s: tổ sư có dùng chính tuyệt kỹ đó" % id)
		check(longest[0] < 90.0, "%s: trận với tổ sư không quá dài: %.0f giây" % [id, longest[0]])


func _test_trial() -> void:
	for branch in 2:
		var id: String = ["kiem_vuc", "kiem_tram"][branch]
		var s := _heir(branch)
		var sim := Sim.new(s)
		s.enter_trial(1, id)
		var xp := float(s.heroes[1].xp)
		var seen := {}
		var fresh := [true]
		sim.event.connect(func(kind: String, info: Dictionary) -> void:
			seen[kind] = int(seen.get(kind, 0)) + 1
			if kind == "skill" and info.unit.kind == "kiemto":
				seen[info.id] = true
			if kind == "hit" and info.unit.is_hero():
				fresh[0] = false)
		var time := 0.0
		var solo := true
		while s.heroes[1].insight.is_empty() and time < 900.0:
			if s.trial_hero < 0:
				s.enter_trial(1, id)
			sim.step(1.0 / 30.0)
			time += 1.0 / 30.0
			solo = solo and (s.trial_hero < 0 or sim.heroes.size() == 1)
		check(solo, "vào truyền thừa chỉ có một người")
		check(time < 900.0 and not s.heroes[1].insight.is_empty(), "%s: để máy tự đi cũng qua được, mất %.0f giây" % [id, time])
		check(int(seen.get("choice", 0)) >= 4 and seen.has("inherit") and seen.has(Legacy.MASTERS.kiem.skills[id]), "%s: đủ ngã rẽ, câu hỏi, và tổ sư dùng đúng tuyệt kỹ đó" % id)
		check(is_equal_approx(float(s.heroes[1].xp), xp), "truyền thừa không cho kinh nghiệm")
		sim.step(1.0 / 30.0)
		check(sim.heroes.size() == 3 and s.stage == 1, "xong thì cả đội về lại đường chính")
	var s := _heir(0)
	var sim := Sim.new(s)
	s.enter_trial(1, "kiem_vuc")
	_run_arena(sim, Sim.NIGHT_TITLE_TIME + 0.2)
	check(sim.phase == Sim.Phase.CHOICE and sim.choices.size() >= 2, "tới ngã rẽ thì dừng lại chờ chọn")
	var hero := sim.heroes[0]
	var one: Array[Dictionary] = [{"door": "trap"}]
	sim.choices = one
	sim.choose(0)
	check(is_equal_approx(hero.hp, hero.max_hp * 0.65) and sim.wit == 3 and sim.room == 1, "kiếm trận cũ lấy 35% máu, cho 3 ngộ tính")
	_run_arena(sim, 2.0)
	sim.choices.assign([{"door": "luck"}])
	sim.choose(0)
	check(is_equal_approx(hero.hp, hero.max_hp) and sim.wit == 4, "linh tuyền hồi máu, cho 1 ngộ tính")
	_run_arena(sim, 2.0)
	hero.hp = hero.max_hp * 0.2
	sim.choices.assign([{"door": "trap"}])
	sim.choose(0)
	check(sim.phase == Sim.Phase.WIPED, "yếu máu mà vào kiếm trận thì gục")
	_run_arena(sim, 2.5)
	check(s.trial_hero == -1 and int(s.heroes[1].trial.step) == 1 and sim.heroes.size() == 3, "thua thì về đội, ải đang dở vẫn còn")
	s.heroes[1].trial.step = 3
	s.enter_trial(1, "kiem_vuc")
	_run_arena(sim, Sim.NIGHT_TITLE_TIME + Sim.INTRO_TIME + 0.4)
	check(sim.boss() != null and sim.boss().kind == "kiemto", "ải 3 gặp tổ sư")
	sim._kill(sim.heroes[0])
	_run_arena(sim, 2.6)
	check(int(s.heroes[1].trial.step) == 3 and int(s.heroes[1].trial.tries) == 1, "thua tổ sư thì lần sau mạnh thêm")
	s.enter_trial(1, "kiem_vuc")
	_run_arena(sim, 0.1)
	s.go_to(1)
	_run_arena(sim, 0.1)
	check(s.trial_hero == -1 and sim.heroes.size() == 3, "chọn cảnh trên bản đồ thì rời truyền thừa")


## The eight Ultimates of the other four heroes.
func _test_more_ultimates() -> void:
	# The avatar takes hits for the whole team, then bursts.
	var sim := _ult_arena(0, "thuan_tuong")
	var hero := sim.heroes[0]
	var mate := sim.heroes[1]
	var foe := sim.enemies[0]
	sim._unleash(hero)
	check(foe.taunter == hero and sim.titan.source == hero, "pháp tướng ép quái đánh mình")
	var full := mate.hp
	var own := hero.hp
	sim._hit(foe, mate, 1000.0, false)
	check(mate.hp == full and own - hero.hp > 0.0 and own - hero.hp < 1000.0 * hero.taken * 0.5, "đỡ thay đồng đội và giảm sát thương")
	check(sim.titan.stored > 0.0, "nhớ phần đã đỡ")
	var before := foe.hp
	_run_arena(sim, 8.2)
	check(sim.titan.is_empty() and before - foe.hp > hero.atk * 15.0, "hết giờ thì nổ")
	# Peak Splitting Slash: burns own HP, hits every enemy, doesn't kill the user, not used at low HP.
	sim = _ult_arena(0, "thuan_nhac")
	hero = sim.heroes[0]
	hero.hp = hero.max_hp * 0.2
	sim._unleash(hero)
	sim._settle(hero)
	check(hero.windup == 0.0 and hero.chi == Sim.CHI_MAX, "hết quái giữa lúc lấy đà thì giữ Chân Nguyên")
	sim._unleash(hero)
	_run_arena(sim, 0.5)
	check(sim.enemies.all(func(u: Sim.Unit) -> bool: return u.hp > u.max_hp - hero.atk * 5.0), "đang lấy đà thì chưa chém")
	_run_arena(sim, 0.4)
	check(hero.hp >= 1.0 and not hero.dead, "đốt máu nhưng không tự gục")
	check(sim.enemies.all(func(u: Sim.Unit) -> bool: return u.hp < u.max_hp), "chém trúng cả bầy")
	hero.chi = Sim.CHI_MAX
	sim._ult_wait = 0.0
	sim.wave = 3
	check(not sim._ult_wanted(hero, sim.enemies), "dưới nửa máu thì giữ lại")
	hero.hp = hero.max_hp
	check(sim._ult_wanted(hero, sim.enemies), "khỏe thì tung")
	# Return From Death.
	sim = _ult_arena(2, "phap_hoi")
	hero = sim._roster[2]
	hero.chi = Sim.CHI_MAX
	check(not sim._ult_wanted(hero, sim.enemies), "cả đội khỏe thì không tung")
	sim._kill(sim.heroes[0])
	sim.heroes[1].hp *= 0.3
	check(sim._ult_wanted(hero, sim.enemies), "có người gục thì tung ngay")
	sim._unleash(hero)
	check(sim.heroes.all(func(u: Sim.Unit) -> bool: return not u.dead and is_equal_approx(u.hp, u.max_hp)), "dựng dậy và hồi đầy cả đội")
	sim._hit(sim.enemies[0], sim.heroes[0], 1e6, false)
	check(is_equal_approx(sim.heroes[0].hp, sim.heroes[0].max_hp), "bất tử trong lúc hiệu lực")
	_run_arena(sim, 3.2)
	check(sim.heroes[0].buff("immortal") == 0.0, "bất tử chỉ kéo dài 3 giây")
	# Fire phoenix.
	sim = _ult_arena(2, "phap_phung")
	hero = sim._roster[2]
	mate = sim.heroes[0]
	mate.hp = mate.max_hp * 0.5
	sim._unleash(hero)
	_run_arena(sim, 1.6)
	check(sim.phoenix.is_empty() and sim.enemies.all(func(u: Sim.Unit) -> bool: return u.dotted("phoenix")), "phượng hoàng bay hết sân, đốt mọi con")
	check(mate.hp > mate.max_hp * 0.5, "lửa phượng hoàng hồi máu cho đồng đội")
	# Myriad Shadows.
	sim = _ult_arena(3, "anh_quy")
	hero = sim._roster[3]
	var hits := {"shade": 0, "reap": 0}
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if hits.has(kind):
			hits[kind] += 1)
	sim._unleash(hero)
	check(hero.hidden > Sim.SHADE_TIME, "tách bóng thì quái không nhắm vào")
	_run_arena(sim, Sim.SHADE_TIME + 0.2)
	check(hits.shade == 10 and hits.reap == 1 and sim.shades.is_empty(), "chém 10 nhát rồi nhập một: %s" % hits)
	# Venom Lotus: the poison thickens over time, and spreads on death.
	sim = _ult_arena(3, "anh_lienhoa")
	hero = sim._roster[3]
	sim._unleash(hero)
	_run_arena(sim, 1.2)
	foe = sim.enemies[0]
	var early: float = foe.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "lotus")[0].dps
	_run_arena(sim, 3.0)
	var late: float = foe.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "lotus")[0].dps
	check(late > early * 2.0 and foe.dotted("poison"), "độc đậm dần và tính là trúng độc")
	var other := sim.enemies[1]
	var had: float = other.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "lotus")[0].dps
	sim._kill(foe)
	check(other.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "lotus")[0].dps > had * 1.5, "quái chết thì lây độc")
	_run_arena(sim, 9.0)
	check(sim.lotus.is_empty() and not other.dotted("lotus"), "sen tàn thì độc cũng hết")
	# Union of All Beasts.
	sim = _ult_arena(4, "trieu_hop")
	hero = sim._roster[4]
	sim._call_pet(hero, 0.0)
	sim._unleash(hero)
	check(sim.pets.size() == 1 and sim.pets[0].fused.size() == sim._pack(hero).size(), "cả bầy nhập thành một cự thú")
	var beast := sim.pets[0]
	check(beast.max_hp > hero.max_hp and beast.atk > hero.atk * 0.8, "cự thú khỏe bằng cả bầy")
	sim._call_pet(hero, 50.0)
	check(sim.pets.size() == 1, "đang hợp thể thì không gọi thêm thú")
	_run_arena(sim, 10.5)
	check(sim.pets.size() == beast.fused.size() and sim.pets.all(func(u: Sim.Unit) -> bool: return u.fused.is_empty()), "hết giờ thì tách lại thành bầy")
	# Butterfly Dream.
	sim = _ult_arena(4, "trieu_mong")
	hero = sim._roster[4]
	foe = sim.enemies[0]
	sim._unleash(hero)
	check(foe.dream > 0.0 and foe.stun >= 5.0, "quái chìm vào mộng 5 giây")
	sim._hit(sim.heroes[0], foe, foe.max_hp * 0.1, false)
	check(foe.stun > 0.0 and foe.dreamt > 0.0, "bị đánh không tỉnh, sát thương được dồn lại")
	before = foe.hp
	foe.dream = 0.01
	sim._tick_status(foe, 0.02)
	check(before - foe.hp > foe.max_hp * 0.05, "mộng tan thì nổ")
	# Two heroes full at the same time cast apart from each other.
	sim = _ult_arena(0, "thuan_tuong")
	sim.state.heroes[1].ults = {"kiem_vuc": 1}
	sim.state.heroes[1].ult = "kiem_vuc"
	sim._sync_ults()
	sim.wave = 3
	sim.heroes[0].chi = Sim.CHI_MAX
	sim.heroes[1].chi = Sim.CHI_MAX
	sim._unleash(sim.heroes[0])
	check(not sim._ult_wanted(sim.heroes[1], sim.enemies), "hai tuyệt kỹ không tung chồng lên nhau")
	sim._ult_wait = 0.0
	check(sim._ult_wanted(sim.heroes[1], sim.enemies), "chờ một nhịp rồi tung tiếp")


func _ult_arena(index: int, id: String) -> Sim:
	var s := _heir(Legacy.info(id).branch, 0, index)
	s.team.assign([0, 1, index] if index > 1 else [0, 1, 2])
	s.heroes[index].ults = {id: 1}
	s.heroes[index].ult = id
	var sim := _arena({"slime": 400.0, "soi": 420.0, "ran": 440.0}, s)
	for foe in sim.enemies:
		foe.max_hp = sim._roster[index].atk * 1e5
		foe.hp = foe.max_hp
		foe.atk = 0.0
		foe.speed = 0.0
	for hero in sim.heroes:
		hero.x = hero.home
	return sim


func _test_legacy_save() -> void:
	var s := _heir(1)
	s.heroes[1].ults = {"kiem_tram": 2}
	s.heroes[1].ult = "kiem_tram"
	s.heroes[1].trial = {"id": "kiem_vuc", "step": 3, "wit": 7, "boon": "guard", "tries": 2}
	s.heroes[2].realm = 6
	s.scrolls = 11
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.heroes[1].ults == {"kiem_tram": 2} and back.heroes[1].ult == "kiem_tram" and back.heroes[1].trial == s.heroes[1].trial and back.scrolls == 11, "lưu và nạp đủ tuyệt kỹ, ải đang dở, Tàn Quyển: %s" % [back.heroes[1].trial])
	var data := s.to_dict().duplicate(true)
	data.heroes[1].trial = {}
	data.heroes[1].insight = {"id": "kiem_vuc", "until": Time.get_unix_time_from_system() + 1e7}
	data.heroes[0].ults = {"kiem_vuc": 4, "la": 2}
	data.heroes[0].ult = "kiem_vuc"
	data.scrolls = "hong"
	_write(s.save_path, data)
	back.load_game()
	check(back.insight_left(1) <= 30 * 60 and back.insight_left(1) > 0, "đồng hồ sai cũng không chờ quá 30 phút")
	check(back.heroes[0].ults.is_empty() and back.heroes[0].ult == "" and back.scrolls == 0, "dữ liệu lạ thì bỏ qua")
	for hero: Dictionary in data.heroes:
		for key: String in ["ults", "ult", "trial", "insight"]:
			hero.erase(key)
	data.erase("scrolls")
	_write(s.save_path, data)
	back.load_game()
	check(back.heroes.all(func(hero: Dictionary) -> bool: return hero.ults.is_empty() and hero.ult == "" and hero.trial.is_empty()), "bản lưu cũ chưa có tuyệt kỹ vẫn nạp được")
	DirAccess.remove_absolute(s.save_path)


## Volcano chapter: sixth theme, scene names, bosses, height and how enemies are arranged in a wave.
func _test_volcano() -> void:
	check(Data.theme(51) == Data.Land.VOLCANO and Data.theme(60) == Data.Land.VOLCANO and Data.theme(111) == Data.Land.VOLCANO and not Data.is_volcano(50) and not Data.is_volcano(61), "màn 6 và màn 12 là núi lửa, dài đúng một màn")
	check(Data.map_name(55) == Loc.t(Data.VOLCANO_MAP) and Data.night_name(51) == Loc.t(Data.VOLCANO_NAMES[0]) and Data.night_name(60) == Loc.t(Data.VOLCANO_NAMES[9]), "núi lửa có tên vùng đất và tên cảnh riêng")
	check(Data.boss_kind(51) == "viemho" and Data.boss_kind(55) == "nhamtam" and Data.boss_kind(56) == "viemho" and Data.boss_kind(60) == "hoalong", "năm trùm núi lửa xoay vòng, cảnh 10 là rồng lửa")
	check(Data.boss_skills(60) == ["cuuvi", "lietdia", "phanvu", "daphoa", "phuntrao"], "rồng lửa dùng kỹ năng của năm trùm núi lửa: %s" % [Data.boss_skills(60)])
	check(Data.volcano_pool(51) == ["hoatich", "nhamnhan", "hoalinh"], "cảnh 6-1 có ba loại quái")
	for i in Data.VOLCANO_LATER.size():
		check(not Data.VOLCANO_LATER[i] in Data.volcano_pool(51 + i) and Data.VOLCANO_LATER[i] in Data.volcano_pool(52 + i), "%s ra mắt ở cảnh 6-%d" % [Data.VOLCANO_LATER[i], i + 2])
	check(Data.volcano_pool(60).size() == 7 and Data.volcano_pool(111).size() == 7, "từ 6-5 và các màn núi lửa sau có đủ 7 loại")
	check(Data.climb(51, 1) == 0.0 and is_equal_approx(Data.climb(60, 5), 1.0) and Data.climb(111, 1) == 0.0, "chân núi ở 6-1, long sào ở 6-10")
	# The bosses and the fire dragon must have their own pictures: borrowing nobody's look, and with an attack pose.
	for kind: String in Data.VOLCANO_BOSSES + [Data.VOLCANO_GIANT]:
		check(Sprites.VolcanoArt.ART.has(kind) and not Sprites.VolcanoArt.ART[kind].has("base") and Sprites.has(kind + "_danh"), "trùm %s có hình riêng và dáng ra đòn" % kind)
		check(Sprites.frames(kind).size() >= 2 and Sprites.frames(kind)[0].get_size() == Sprites.frames(kind + "_danh")[0].get_size(), "dáng ra đòn của %s cùng khổ với hình thường" % kind)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	for night: int in [51, 55, 59, 60, 115]:
		for stage in range(1, Data.STAGES_PER_NIGHT + 1):
			for wave in range(1, Data.WAVES_PER_STAGE + 1):
				for repeat in 30:
					var list := Data.wave_enemies(night, stage, wave, rng)
					var count := func(kind: String) -> int: return list.filter(func(entry: Dictionary) -> bool: return entry.kind == kind).size()
					for entry in list:
						seen[entry.kind] = true
					check(count.call("cotru") <= 1 and count.call("hoalinh") in [0, 3] and count.call("trotan") == 0, "mỗi đợt nhiều nhất một Hỏa Cổ Đồng và một bầy Hỏa Tinh Linh")
					check(list.size() <= 7, "một đợt không quá 7 con: %d" % list.size())
					if stage == Data.STAGES_PER_NIGHT and wave == Data.WAVES_PER_STAGE:
						check(list.size() == 2 and list[0].kind == Data.boss_kind(night) and list[1].kind == "phunham", "đợt trùm núi lửa: trùm và một con cóc")
	check(seen.size() == 7 + 4, "gặp đủ 7 loại quái và các trùm của những cảnh đã thử: %s" % [seen.keys()])
	# Play a few scenes with very strong teams: no errors, no getting stuck, stages get cleared.
	for plan: Array in [[51, [0, 1, 2]], [55, [0, 3, 4]], [58, [3, 1, 4]], [60, [0, 1, 2]], [60, [0, 3, 4]]]:
		var night: int = plan[0]
		var s := State.new()
		s.rng.seed = night
		s.team.assign(plan[1])
		s.best_depth = 400
		s.go_to(night)
		for i in s.team:
			_dress(s, i, Gems.STARS, 4, Gems.MAX_PLUS)
		var sim := Sim.new(s)
		var start := s.current_depth()
		var bad := false
		for tick in 30 * 150:
			for unit in sim.friends():
				# Very thick HP: in chapter 6 a single enemy hit already exceeds 1e15.
				unit.max_hp = 1e30
				unit.hp = 1e30
				unit.atk = Data.enemy_hp(s.current_depth()) * 0.4
			sim.step(1.0 / 30.0)
			bad = bad or sim.enemies.any(func(e: Sim.Unit) -> bool: return is_nan(e.hp) or e.hp > e.max_hp + 0.01)
			bad = bad or sim.friends().any(func(u: Sim.Unit) -> bool: return is_nan(u.x) or u.x < 0.0 or u.x > Sim.WIDTH)
		check(not bad, "máu quái và chỗ đứng của đội %s luôn hợp lệ ở cảnh %s" % [plan[1], Data.scene_label(night)])
		check(s.current_depth() >= start + 3 or s.night > night or (night == Data.LAST_NIGHT and s.has_finished()), "đội mạnh %s đi qua cảnh %s không kẹt: sâu %d → %d" % [plan[1], Data.scene_label(night), start, s.current_depth()])


## The own function of each kind of fire demon.
func _test_volcano_traits() -> void:
	var dummy := Sim.Unit.new()
	# Flame Salamander: its strikes set targets on fire, fire doesn't stack, healing is reduced while burning.
	var sim := _arena({"hoatich": 300.0})
	var newt := sim.enemies[0]
	var tank := sim.heroes[0]
	newt.atk = 100.0
	sim._attack(newt, tank)
	sim._attack(newt, tank)
	var fires := tank.dots.filter(func(dot: Dictionary) -> bool: return dot.id == "burn")
	check(fires.size() == 1 and is_equal_approx(fires[0].dps, float(Data.ENEMIES.hoatich.scorch)) and is_equal_approx(fires[0].left, Data.SCORCH_TIME), "cháy một ngọn lửa duy nhất: %s" % [fires.size()])
	sim._ignite(newt, tank, 5.0, 6.0)
	check(is_equal_approx(fires[0].dps, float(Data.ENEMIES.hoatich.scorch)) and is_equal_approx(fires[0].left, 6.0), "lửa yếu hơn chỉ kéo dài thời gian cháy")
	tank.max_hp = 1000.0
	tank.hp = 100.0
	sim._heal(tank, 100.0)
	check(is_equal_approx(tank.hp, 100.0 + 100.0 - Data.SCORCH_CHOKE), "đang cháy thì hồi máu giảm %d%%%%: %.0f" % [int(Data.SCORCH_CHOKE), tank.hp])

	# Magma Golem: one direct hit can't take more than a fraction of its HP; poison is not capped.
	sim = _arena({"nhamnhan": 300.0})
	var golem := sim.enemies[0]
	golem.max_hp = 1000.0
	golem.hp = 1000.0
	sim._hit(dummy, golem, 900.0, false)
	var cap := 10.0 * float(Data.ENEMIES.nhamnhan.crust)
	check(is_equal_approx(golem.hp, 1000.0 - cap), "một đòn chỉ lấy được %.0f máu: còn %.0f" % [cap, golem.hp])
	sim._hit(dummy, golem, 20.0, false)
	sim._hit(dummy, golem, 300.0, false, "poison")
	check(is_equal_approx(golem.hp, 1000.0 - cap - 320.0), "đòn nhỏ và độc thì trúng đủ: %.0f" % golem.hp)

	# Ember Sprite: leaves a fire pool on death that burns its own side, overlapping pools don't stack, and they go out by themselves.
	sim = _arena({"hoalinh": 330.0, "slime": 600.0})
	var wisp := sim.enemies[0]
	wisp.atk = 100.0
	for unit in sim.heroes + sim.enemies:
		unit.stun = 99.0
	sim.heroes[0].x = 320.0
	sim._kill(wisp)
	check(sim.zones.size() == 1 and sim.zones[0].foe and sim.enemies[1].hp == sim.enemies[1].max_hp, "Hỏa Tinh Linh chết để lại một vũng lửa")
	sim._scald(wisp, 335.0, 60.0, 4.0, 5.0)
	var burns := [0, 0]
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit" and info.tag == "lava":
			burns[0 if info.unit == sim.heroes[0] else 1] += 1)
	_run_arena(sim, Data.PUDDLE_TIME + 1.0)
	check(burns[0] in [3, 4] and burns[1] == 0, "vũng lửa đốt người đứng trên nó mỗi giây một lần, chỉ tính vũng nóng nhất: %s" % [burns])
	check(sim.zones.is_empty(), "vũng lửa tự tắt")

	# Blazing Bull: charges in with one ram, knocks back and stuns, then attacks as usual.
	sim = _arena({"viemnguu": 600.0})
	var bull := sim.enemies[0]
	bull.charging = true
	bull.atk = 10.0
	for hero in sim.heroes:
		hero.stun = 0.0
	var rams: Array[float] = []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "ram":
			rams.append(info.target.stun))
	_run_arena(sim, 2.5)
	check(rams.size() == 1 and rams[0] >= Data.CHARGE_STUN and not bull.charging, "trâu lửa húc đúng một lần: %s" % [rams])

	# Three-Legged Fire Crow: becomes a pile of ash on death; stamped out in time it stays dead, otherwise it revives exactly once.
	sim = _arena({"hoanha": 300.0})
	for hero in sim.heroes:
		hero.stun = 99.0
	var crow := sim.enemies[0]
	crow.max_hp = 1000.0
	var gold := sim.state.gold
	sim._kill(crow)
	var first := sim.state.gold - gold
	_run_arena(sim, 0.1)
	check(first > 0.0 and sim.enemies.size() == 1 and sim.enemies[0].kind == "trotan", "quạ lửa chết thì để lại đống tro")
	_run_arena(sim, float(Data.ENEMIES.trotan.hatch) + 0.2)
	var again := sim.enemies[0]
	check(sim.enemies.size() == 1 and again.kind == "hoanha" and is_equal_approx(again.hp, 10.0 * float(Data.ENEMIES.hoanha.ashes)), "không dập kịp thì quạ sống lại với %d%%%% máu: %.0f" % [int(Data.ENEMIES.hoanha.ashes), again.hp])
	gold = sim.state.gold
	sim._kill(again)
	check(sim.state.gold == gold and sim.enemies.all(func(e: Sim.Unit) -> bool: return e.dead), "quạ chỉ sống lại một lần và không cho thêm thưởng")
	sim = _arena({"hoanha": 300.0})
	sim._kill(sim.enemies[0])
	sim._hit(dummy, sim.enemies[1], 1e12, false)
	check(sim.enemies.all(func(e: Sim.Unit) -> bool: return e.dead), "dập đống tro thì quạ không sống lại")

	# Lava-Spitting Toad: lava splashes onto those standing nearby, not onto those standing far.
	sim = _arena({"phunham": 420.0})
	for unit in sim.heroes + sim.enemies:
		unit.stun = 99.0
	sim.heroes[0].x = 300.0
	sim.heroes[1].x = 250.0
	sim.heroes[2].x = 130.0
	sim.enemies[0].atk = 100.0
	sim._attack(sim.enemies[0], sim.heroes[0])
	var hurt := {}
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "hit":
			hurt[info.unit.kind] = info.amount / info.unit.taken)
	_run_arena(sim, 1.0)
	check(hurt.size() == 2 and hurt.has("kiem") and is_equal_approx(hurt.kiem, hurt.thuan * 0.5), "dung nham văng một nửa sang người đứng cạnh: %s" % [hurt])

	# Fire Drummer Imp: while it drums the others attack faster; alone it doesn't drum.
	sim = _arena({"cotru": 560.0, "slime": 300.0})
	var drummer := sim.enemies[0]
	for hero in sim.heroes:
		hero.stun = 99.0
	drummer.aid = 0.0
	_run_arena(sim, 0.1)
	check(sim.enemies[1].buff("haste") == float(Data.ENEMIES.cotru.drum) and drummer.buff("haste") == 0.0 and drummer.aid > Data.DRUM_EVERY - 0.2, "tiếng trống làm con khác đánh nhanh hơn")
	sim.enemies[1].dead = true
	drummer.aid = 0.0
	_run_arena(sim, 0.1)
	check(drummer.aid <= 0.0, "còn một mình thì không đánh trống")


## The volcano bosses' moves and the dragon's fire breath.
func _test_volcano_bosses() -> void:
	var cast := func(kind: String) -> Sim:
		var field := _arena({"slime": 390.0})
		var king := field.enemies[0]
		king.kind = kind
		king.info = Data.ENEMIES[kind]
		king.rank = 2
		king.atk = 100.0
		king.max_hp = 1e6
		king.hp = 1e6
		king.stun = 99.0
		king.skills.assign([Data.ENEMIES[kind].skill])
		for hero in field.heroes:
			hero.max_hp = 1e6
			hero.hp = 1e6
			hero.stun = 0.0
		field._cast_boss(king, field.friends())
		return field
	var fox: Sim = cast.call("viemho")
	check(fox.shots.size() == Data.FOXFIRE_COUNT and fox.shots.all(func(shot: Sim.Shot) -> bool: return shot.scorch > 0.0), "Cửu Vĩ Liên Hỏa bắn chín quả cầu lửa")
	var smith: Sim = cast.call("luyenkhi")
	check(smith.heroes[0].stun >= Data.ANVIL_STUN and smith.zones.size() == 3 and smith.zones.all(func(zone: Sim.Zone) -> bool: return zone.foe), "đại chùy làm choáng người đứng đầu, nứt đất dưới chân ba người")
	var bird: Sim = cast.call("tatphuong")
	_run_arena(bird, 0.8)
	check(bird.heroes.all(func(u: Sim.Unit) -> bool: return u.dotted("burn")), "lông lửa đốt cả đội")
	var steed: Sim = cast.call("hoakylan")
	check(steed.heroes.all(func(u: Sim.Unit) -> bool: return u.hp < u.max_hp and steed._hottest(u) != null), "Kỳ Lân phi qua cả đội và để lại vệt lửa")
	var giant: Sim = cast.call("nhamtam")
	var order: Array[String] = []
	giant.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "smash":
			order.append(info.unit.kind))
	_run_arena(giant, Data.GEYSER_WAIT - 0.1)
	check(order.is_empty(), "cột dung nham báo trước rồi mới phun")
	_run_arena(giant, 2.0)
	check(order == ["thuan", "kiem", "phap"], "cột dung nham phun lần lượt từ người đứng đầu: %s" % [order])

	# Infernal Fire Dragon: at its second mark it inhales, exposes its reverse scale, then breathes fire exactly once.
	var s := State.new()
	s.best_depth = 400
	s.go_to(60)
	s.stage = Data.STAGES_PER_NIGHT
	# Good gear, so the team lives through this part.
	for i in s.team:
		_dress(s, i, Gems.STARS, 4, Gems.MAX_PLUS)
	var nest := Sim.new(s)
	nest.wave = Data.WAVES_PER_STAGE
	var log := {"longviem": 0, "breath": 0, "puffs": 0}
	nest.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "skill" and info.id == "longviem":
			log.longviem += 1
		if kind == "breath":
			log.breath += 1
		if kind == "hit" and info.tag == "breath" and info.unit == nest.heroes[0]:
			log.puffs += 1)
	_run_arena(nest, Sim.NIGHT_TITLE_TIME + Sim.INTRO_TIME + 0.5)
	var dragon := nest.boss()
	check(dragon != null and dragon.kind == "hoalong" and dragon.is_giant() and nest.phase == Sim.Phase.FIGHT, "rồng lửa ra trận ở cảnh 6-10")
	for hero in nest.heroes:
		hero.max_hp = 1e30
		hero.hp = 1e30
		hero.atk = 1.0
	# Past its flight already, so only the breath is left to see.
	dragon.acts.pop_front()
	dragon.hp = dragon.max_hp * 0.39
	_run_arena(nest, Data.TURN_TIME + 0.5)
	check(log.longviem == 1 and dragon.breath > 0.0 and dragon.buff("vuln") == Data.INHALE_WEAK and log.puffs == 0, "tới mốc thì rồng hít hơi, chịu thêm %d%%%% sát thương" % int(Data.INHALE_WEAK))
	_run_arena(nest, Data.INHALE_TIME + Data.BREATH_REACH + Data.BREATH_COUNT * Data.BREATH_TICK + 0.5)
	check(log.breath == 1 and log.puffs == Data.BREATH_COUNT and dragon.breath == 0.0 and nest.zones.any(func(zone: Sim.Zone) -> bool: return zone.foe), "phun đủ %d nhịp lửa rồi mặt đất còn cháy: %s" % [Data.BREATH_COUNT, log])
	_run_arena(nest, 20.0)
	check(log.longviem == 1, "chỉ phun một lần")


## The game stops at chapter 6: killing the fire dragon beats the game. No gear is asked for; its burning lair asks for healing.
func _test_finale() -> void:
	var last := Data.LAST_NIGHT
	check(Data.LAST_CHAPTER == 6 and last == 60 and Data.scene_label(last) == "6-10" and Data.boss_kind(last) == Data.VOLCANO_GIANT, "màn cuối là màn 6, đại trùm cuối là rồng lửa")
	var s := State.new()
	s.best_depth = 9999
	check(s.is_open(last) and not s.is_open(last + 1) and not s.go_to(last + 1), "không có cảnh nào sau 6-10")
	check(s.go_to(last) and not s.can_climb() and not s.climb() and s.night == last, "đang ở 6-10 thì không lên tiếp được")
	# Kill the final great boss: announces the game is beaten once, then replays that scene from stage 1.
	s.best_depth = Data.depth(last, Data.STAGES_PER_NIGHT)
	s.stage = Data.STAGES_PER_NIGHT
	s.settings.auto_advance = true
	var said: Array[String] = []
	s.notice.connect(func(text: String) -> void: said.append(text))
	check(not s.has_finished(), "chưa hạ rồng lửa thì chưa phá đảo")
	s.on_stage_cleared()
	check(s.has_finished() and s.night == last and s.stage == 1 and said == [Loc.t("NOTICE_FINISHED")], "hạ rồng lửa là phá đảo, rồi chơi lại 6-10: %s" % [said])
	s.stage = Data.STAGES_PER_NIGHT
	s.on_stage_cleared()
	check(said.size() == 1 and s.night == last and s.stage == 1, "hạ thêm lần nữa thì không báo lại")
	# A save from an old version of the game that already went past chapter 6: bring it back to 6-10 and treat the game as beaten.
	s.save_path = "user://save_finale_test.json"
	var data := s.to_dict().duplicate(true)
	data.night = 75
	data.stage = 3
	data.best_depth = 9999
	_write(s.save_path, data)
	var old := State.new()
	old.save_path = s.save_path
	old.load_game()
	check(old.night == last and old.stage == 1 and old.has_finished() and old.best_depth == Data.depth(last + 1, 1), "bản lưu đi quá màn 6 thì về lại 6-10: %s chặng %d" % [Data.scene_label(old.night), old.stage])
	DirAccess.remove_absolute(s.save_path)

	# After its flight the lair burns: a share of everyone's health every second, the same whatever they wear. Only on
	# the main road, and never the last blow.
	for road: bool in [true, false]:
		var f := State.new()
		f.rng.seed = 3
		f.best_depth = 9999
		f.go_to(last)
		if not road:
			f.tower = 60
		var sim := Sim.new(f)
		sim.phase = Sim.Phase.FIGHT
		# The law of that tower floor also burns; leave it out of the count.
		sim.law = ""
		var dragon := sim._enemy({"kind": Data.VOLCANO_GIANT, "rank": 3})
		dragon.x = 420.0
		dragon.stun = 99.0
		sim.enemies.append(dragon)
		var lost := func() -> float:
			for hero in sim.heroes:
				hero.stun = 99.0
				hero.hp = hero.max_hp
			_run_arena(sim, 1.0)
			return (1.0 - sim.heroes[0].hp / sim.heroes[0].max_hp) * 100.0
		check(lost.call() == 0.0, "chưa bay thì hang chưa cháy")
		dragon.acts.pop_front()
		dragon.begun.append("longphi")
		var bare: float = lost.call()
		check(absf(bare - (Data.LAIR_BURN if road else 0.0)) < 0.3, "hang rồng %s: mất %.2f%% mỗi giây" % ["cháy" if road else "trong tháp không cháy", bare])
		if road:
			dragon.burning = Data.LAIR_EVERY * 5.0
			var later: float = lost.call()
			check(absf(later - Data.LAIR_BURN - Data.LAIR_RISE * 5.0) < 0.4, "cháy càng lâu càng nóng: %.2f%%" % later)
		sim.heroes[0].hp = 1.0
		_run_arena(sim, 0.5)
		check(not sim.heroes[0].dead, "lửa trong hang không tự giết ai")


## The table of 12 treasures, their pictures and the gradually wearing engravings.
func _test_relic_data() -> void:
	var ids := {}
	var spots := {}
	for index in Relics.RELICS.size():
		var relic := Relics.RELICS[index]
		ids[relic.id] = true
		check(Relics.find(relic.id) == index, "%s tìm đúng theo id" % relic.id)
		var art: Dictionary = RelicArt.ART.get(relic.id, {})
		check(art.get("rows", []).size() == RelicArt.SIDE and art.rows.all(func(row: String) -> bool: return row.length() == RelicArt.SIDE), "%s có hình 16x16" % relic.id)
		for row: String in art.rows:
			for symbol in row:
				check_quiet(symbol == "." or art.pal.has(symbol), "%s thiếu màu %s" % [relic.id, symbol])
		var spot := Rect2(RelicArt.cell_at(index), Vector2(RelicArt.CELL, RelicArt.CELL))
		check(Rect2(12, 4, 94, 104).encloses(spot) and not spots.values().any(func(other: Rect2) -> bool: return other.intersects(spot)), "ô hạng %d nằm gọn trên mặt bia, không đè ô khác: %s" % [index + 1, spot])
		spots[index] = spot
		if Relics.is_sealed(index):
			check(not relic.has("name") and not relic.has("night"), "%s bị phong ấn thì không lộ tên, không có chỗ tìm" % relic.id)
			continue
		var worn := func(text: String, level: int) -> int: return Relics.carve(text, level).filter(func(word: Dictionary) -> bool: return word.worn).size()
		for code in ["EN", "VI"]:
			Loc.use(code)
			var name := Loc.t(relic.name)
			var all := Relics.carve(name, Relics.Level.VEILED).size()
			check(worn.call(name, Relics.Level.VEILED) > worn.call(name, Relics.Level.CLUE) and worn.call(name, Relics.Level.CLUE) > 0 and worn.call(name, Relics.Level.FOUND) == 0, "%s %s: tên rõ dần qua ba mức" % [code, name])
			check(worn.call(name, Relics.Level.VEILED) < all, "%s %s: lúc mờ vẫn đọc được một tiếng" % [code, name])
			check(worn.call(Loc.t(relic.say), Relics.Level.CLUE) > 0 and worn.call(Loc.t(relic.say), Relics.Level.FOUND) == 0, "%s %s: lời bình chỉ đọc trọn khi đã tìm thấy" % [code, name])
			check(not "|" in Relics.title(index) and not "[" in Relics.title(index), "tên đầy đủ không còn dấu: %s" % Relics.title(index))
		check(not Relics.describe(index).contains("{") and Relics.describe(index).length() > 20, "%s có công dụng, đã điền số: %s" % [relic.id, Relics.describe(index)])
		check(index == 11 or int(relic.night) > int(Relics.RELICS[index + 1].night), "%s tìm được sau món hạng thấp hơn" % relic.id)
		check(int(relic.clue_night) >= Relics.FALL_NIGHT and int(relic.clue_night) < int(relic.night) and int(relic.night) <= Data.LAST_NIGHT and relic.has("clue") and relic.has("story"), "%s có manh mối trước khi gặp trùm giữ nó" % relic.id)
	Loc.use("VI")
	# The drawing code handles each event type in exactly one place: with a duplicate name, the effect declared
	# later is lost without any error.
	var kinds := {}
	var view := FileAccess.get_file_as_string("res://scripts/battle_view.gd").get_slice("func _on_event(", 1).get_slice("\nfunc ", 0)
	for found in RegEx.create_from_string("\\n\\t\\t(\"[a-z_\", ]+\"):").search_all(view):
		for kind in found.get_string(1).replace("\"", "").split(", "):
			check(not kinds.has(kind), "sự kiện %s được vẽ ở hai chỗ" % kind)
			kinds[kind] = true
	check(kinds.size() > 40 and kinds.has("charm") and kinds.has("invoke"), "đọc được các sự kiện trong phần vẽ: %d" % kinds.size())
	check(ids.size() == 12 and RelicArt.ART.size() == 12 and Relics.find("khongco") == -1, "đủ 12 pháp bảo, id không trùng")
	check(Relics.title(11) == "Vọng Nhật Sa Lậu" and Data.boss_kind(int(Relics.RELICS[11].night)) == "trungmau", "hạng 12 do Sa Trùng Mẫu ở 3-5 giữ")
	var words := Relics.carve("Đã mua [ba lần]. |Lần| nào", Relics.Level.CLUE)
	check(words.map(func(word: Dictionary) -> String: return word.text) == ["Đã", "mua", "ba", "lần", ".", "Lần", "nào"] and words.map(func(word: Dictionary) -> bool: return word.worn) == [false, false, true, true, false, false, false] and words[4].glued and not words[5].glued, "cắt câu khắc thành từng tiếng: %s" % [words])
	check(Relics.half_worn("một hai ba bốn").map(func(word: Dictionary) -> bool: return word.worn) == [false, false, true, true], "có manh mối thì đọc được nửa đầu lai lịch")
	for level: int in [Relics.Level.VEILED, Relics.Level.CLUE, Relics.Level.FOUND]:
		check(RelicArt.picture(11, level).get_size() == Vector2(16, 16), "hình hạng 12 ở mức %d" % level)
	check(RelicArt.blend(11, 0, 2, 0.0) == RelicArt.picture(11, 0) and RelicArt.blend(11, 0, 2, 1.0) == RelicArt.picture(11, 2) and RelicArt.blend(11, 0, 2, 0.5) != RelicArt.picture(11, 2), "món vừa tìm thấy rõ dần lên")


## The Stele descends in the desert, shows clues, then boss 3-5 drops the rank 12 treasure exactly once.
func _test_stele() -> void:
	var fall := Relics.FALL_NIGHT
	check(Data.scene_label(fall) == "3-1", "bia giáng thế ở 3-1")
	var s := State.new()
	s.rng.seed = 5
	s.settings.auto_equip = false
	var said: Array[String] = []
	s.notice.connect(func(text: String) -> void: said.append(text))
	s.best_depth = Data.depth(fall, 1)
	s.go_to(fall - 1)
	check(not s.stele_due() and s.relic_levels().all(func(level: int) -> bool: return level == Relics.Level.VEILED), "còn ở 2-10 thì bia chưa hiện")
	s.go_to(fall)
	check(s.stele_due(), "bước vào 3-1 là tới lúc")
	s.secret_open[0] = 1
	s.enter_secret(0, 1)
	check(not s.stele_due(), "đang ở bí cảnh thì chưa")
	s.go_to(fall)
	var sim := Sim.new(s)
	var scenes := [0]
	sim.event.connect(func(kind: String, _info: Dictionary) -> void: scenes[0] += int(kind == "stele"))
	_run_arena(sim, Sim.NIGHT_TITLE_TIME + 0.5)
	check(sim.phase == Sim.Phase.STELE and scenes[0] == 1 and sim.is_cinematic() and sim.enemies.is_empty() and not s.stele, "xong tên cảnh thì tới cảnh bia giáng thế, chưa có quái")
	check(sim.scene_time() > 0.0 and sim.scene_time() < 1.0, "cảnh bắt đầu tính giờ từ 0: %.2f" % sim.scene_time())
	# Teleporting away midway stops the scene; next time it replays from the start.
	s.go_to(1)
	_run_arena(sim, 1.0)
	check(sim.phase == Sim.Phase.WALK and not s.stele, "rời đi giữa chừng thì chưa tính là đã thấy bia")
	s.go_to(fall)
	_run_arena(sim, Sim.NIGHT_TITLE_TIME + Sim.STELE_TIME + 0.5)
	check(s.stele and scenes[0] == 2 and sim.phase == Sim.Phase.WALK and s.stele_news == {"": 0}, "hết cảnh thì bia nằm trong Bản đồ, có chấm báo mới: %s" % s.stele_news)
	check(said == [Loc.t("NOTICE_STELE")], "báo đúng một lần: %s" % [said])
	_run_arena(sim, Sim.WALK_TIME + 1.0)
	check(sim.phase == Sim.Phase.FIGHT and sim.wave == 1 and not sim.enemies.is_empty() and scenes[0] == 2, "rồi đánh đợt đầu như thường, không diễn lại")
	check(s.read_stele_news() == {"": 0} and s.stele_news.is_empty(), "mở bia ra xem thì hết báo mới")

	# Clearing 3-2 gives a clue.
	var id: String = Relics.RELICS[11].id
	s.go_to(fall)
	s.best_depth = Data.depth(23, 1) - 1
	s.night = 22
	s.stage = Data.STAGES_PER_NIGHT
	check(s.relic_level(id) == Relics.Level.VEILED and s.relic_loot().is_empty(), "chưa tới 3-3 thì chưa có manh mối")
	s.on_stage_cleared()
	check(s.relic_level(id) == Relics.Level.CLUE and s.stele_news == {id: 0} and said[-1] == Loc.t("NOTICE_RELIC_CLUE") % 12, "tới 3-3 thì bia hiện manh mối hạng 12")

	# Boss 3-5 holds a treasure. The team's power doesn't change by having it.
	s.night = 25
	s.stage = Data.STAGES_PER_NIGHT
	check(s.relic_loot() == [{"kind": "relic", "relic": id}], "Sa Trùng Mẫu giữ hạng 12")
	s.night = 24
	check(s.relic_loot().is_empty(), "trùm cảnh khác thì không")
	s.night = 25
	var fight := Sim.new(s)
	fight.wave = Data.WAVES_PER_STAGE
	fight.phase = Sim.Phase.FIGHT
	fight.enemies.clear()
	fight._wave_cleared()
	check(fight.phase == Sim.Phase.BOX and fight.box_items.size() == Data.BOX_ITEMS + 1 and fight.box_items[-1] == {"kind": "relic", "relic": id}, "Bảo Hạp có thêm pháp bảo ngoài ba phần thường")
	var power := s.team.map(func(i: int) -> float: return s.hero_power(i))
	var strongest: int = s.team[power.find(power.max())]
	fight.claim_box()
	check(s.heroes.all(func(hero: Dictionary) -> bool: return hero.relic == ""), "tắt tự mặc đồ thì không tự mang")
	check(s.relic_level(id) == Relics.Level.FOUND and s.relics[id].by == Data.HEROES[strongest].id and s.night == 26, "nhận pháp bảo, khắc tên người mạnh nhất: %s" % s.relics)
	check(s.stele_news == {id: 0, "hatvi": 0}, "chưa mở bia xem thì vẫn nhớ mức cũ để hiện rõ dần: %s" % s.stele_news)
	check(s.team.map(func(i: int) -> float: return s.hero_power(i)) == power and s.bag.size() == Gems.BOX_GEMS, "pháp bảo không cộng thẳng vào chỉ số, không chiếm chỗ trong túi")
	s.night = 25
	s.stage = Data.STAGES_PER_NIGHT
	check(s.relic_loot().is_empty(), "đã có rồi thì không rơi nữa")
	var before := s.relics.duplicate(true)
	s.find_relic(id)
	s.find_relic("vodanh")
	s.find_relic("khongco")
	check(s.relics == before, "không nhận lại, không nhận món bị phong ấn hay món lạ")
	s.reset()
	check(not s.stele and s.relics.is_empty() and s.stele_news.is_empty(), "chơi lại từ đầu thì bia cũng biến mất")

	# The main menu has the team walk forever as a backdrop (main.gd), so it never plays this scene.
	var idle := State.new()
	idle.best_depth = Data.depth(fall, 1)
	idle.go_to(fall)
	var stroll := Sim.new(idle)
	for tick in 600:
		stroll.timer = 1.0
		stroll.step(1.0 / 30.0)
	check(idle.stele_due() and stroll.phase == Sim.Phase.WALK and not idle.stele, "cảnh nền của menu không làm bia hiện sớm")

	# An old player who has gone far: the stele appears right where they are, with the clues they should already have.
	var far := State.new()
	far.best_depth = Data.depth(56, 1)
	far.go_to(56)
	far.stage = 3
	var late := Sim.new(far)
	_run_arena(late, Sim.WALK_TIME + 0.3)
	check(late.phase == Sim.Phase.STELE, "bản lưu cũ ở 6-6 cũng được xem bia giáng thế")
	_run_arena(late, Sim.STELE_TIME)
	check(far.stele and far.relic_level(id) == Relics.Level.CLUE, "và có luôn manh mối hạng 12")


func _test_stele_save() -> void:
	var id: String = Relics.RELICS[11].id
	var s := State.new()
	s.save_path = "user://save_stele_test.json"
	s.best_depth = Data.depth(30, 1)
	s.raise_stele()
	s.find_relic(id)
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.stele and back.relics == s.relics and back.stele_news == s.stele_news and back.relic_level(id) == Relics.Level.FOUND, "lưu rồi nạp lại giữ nguyên bia: %s, %s" % [back.relics, back.stele_news])
	# A save from before the stele existed.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(s.save_path))
	for key: String in ["stele", "relics", "stele_news"]:
		data.erase(key)
	_write(s.save_path, data)
	back.load_game()
	check(not back.stele and back.relics.is_empty() and back.stele_news.is_empty(), "bản lưu cũ thì bia chưa hiện")
	# A corrupt or tampered save.
	data.stele = true
	data.relics = {id: {"level": 99, "by": "ailatoi"}, "vodanh": {"level": 2, "by": ""}, "la": {"level": 1}, "hatvi": 5, "tramsa": {"level": "x"}}
	data.stele_news = {"": 0, "la": 1, id: -4, "hatvi": 1}
	_write(s.save_path, data)
	back.load_game()
	for other: String in ["hatvi", "tramsa"]:
		# Already reached 3-10, so these two items get their clues back.
		check(back.relic_level(other) == Relics.Level.CLUE and back.relics.erase(other) and back.stele_news.erase(other), "%s có lại manh mối" % other)
	check(back.relics == {id: {"level": Relics.Level.FOUND, "by": ""}} and back.stele_news == {"": 0, id: 0}, "bỏ qua món lạ, món phong ấn và số sai: %s, %s" % [back.relics, back.stele_news])
	data.relics = "x"
	data.stele_news = [1]
	_write(s.save_path, data)
	back.load_game()
	check(back.stele and back.relic_level(id) == Relics.Level.CLUE and back.stele_news == {"tramsa": 0, "hatvi": 0, id: 0}, "mất dữ liệu pháp bảo thì có lại manh mối: %s" % back.relics)
	DirAccess.remove_absolute(s.save_path)


## Who carries what: one item per hero, one hero per item, and it saves.
func _test_relic_carry() -> void:
	var s := State.new()
	s.rng.seed = 3
	s.settings.auto_equip = false
	check(not s.carry_relic(0, "salau") and s.heroes[0].relic == "", "chưa tìm thấy thì không mang được")
	s.stele = true
	for relic in Relics.RELICS:
		s.find_relic(relic.id)
	check(s.relic_levels().count(Relics.Level.FOUND) == 9 and s.relic_holder("salau") == -1, "tìm được cả 9 món, chưa ai mang")
	check(s.carry_relic(0, "salau") and s.relic_holder("salau") == 0, "giao cho Bàn Thạch")
	check(s.carry_relic(1, "hatvi") and s.carry_relic(1, "salau"), "giao món người khác đang mang")
	check(s.heroes[1].relic == "salau" and s.heroes[0].relic == "hatvi", "thì hai người đổi cho nhau")
	check(s.carry_relic(1, "") and s.heroes[1].relic == "" and s.relic_holder("salau") == -1 and s.relic_holder("") == -1, "bỏ ra thì không ai mang")
	check(not s.carry_relic(1, "vodanh") and not s.carry_relic(1, "khongco"), "không mang được món phong ấn hay món lạ")
	s.carry_relic(4, "tramsa")
	s.save_path = "user://save_carry_test.json"
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.heroes.map(func(hero: Dictionary) -> String: return hero.relic) == ["hatvi", "", "", "", "tramsa", ""], "lưu rồi nạp lại vẫn đúng người mang")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(s.save_path))
	data.heroes[1].relic = "hatvi"
	data.heroes[2].relic = "vodanh"
	data.heroes[3].relic = 5
	data.relics.erase("tramsa")
	data.best_depth = 0
	_write(s.save_path, data)
	back.load_game()
	check(back.heroes.map(func(hero: Dictionary) -> String: return hero.relic) == ["hatvi", "", "", "", "", ""], "file sửa bậy thì mỗi món vẫn chỉ một người, chỉ món đã tìm thấy")
	DirAccess.remove_absolute(s.save_path)
	var auto := State.new()
	auto.stele = true
	auto.settings.auto_equip = true
	for id: String in ["salau", "hatvi", "tramsa", "caunguyet"]:
		auto.find_relic(id)
	check(auto.team.all(func(i: int) -> bool: return auto.heroes[i].relic != "") and auto.relic_holder("caunguyet") == -1 and auto.bench().all(func(i: int) -> bool: return auto.heroes[i].relic == ""), "bật tự mặc đồ thì ai trong đội tay không sẽ mang, đủ rồi thì thôi: %s" % [auto.heroes.map(func(hero: Dictionary) -> String: return hero.relic)])


## A test battle with one hero carrying one treasure.
func _bearing(id: String, who: int, kinds: Dictionary) -> Sim:
	var s := State.new()
	s.rng.seed = 9
	s.settings.auto_equip = false
	s.stele = true
	if id != "":
		s.find_relic(id)
		s.carry_relic(who, id)
	return _arena(kinds, s)


func _test_relic_powers() -> void:
	# Active items: only pressable with an enemy in front, once per scene.
	check(range(Relics.RELICS.size()).filter(Relics.is_active).map(func(index: int) -> String: return Relics.RELICS[index].id) == ["nghichlan", "quykhu", "tramsa", "salau"], "bốn món chủ động")
	var glass := _bearing("salau", 1, {"slime": 400.0})
	var played := [0]
	glass.event.connect(func(kind: String, _info: Dictionary) -> void: played[0] += int(kind == "invoke"))
	check(glass.relic_use(0) == Sim.RelicUse.NONE and not glass.use_relic(0), "người tay không thì không có gì để bấm")
	glass.enemies[0].x = Sim.WIDTH + 30.0
	check(glass.relic_use(1) == Sim.RelicUse.WAIT and not glass.use_relic(1), "quái chưa ra thì chưa bấm được")
	glass.enemies[0].x = 400.0
	glass.phase = Sim.Phase.WALK
	check(glass.relic_use(1) == Sim.RelicUse.WAIT, "đang đi đường cũng chưa")
	glass.phase = Sim.Phase.FIGHT
	glass.heroes[1].dead = true
	check(glass.relic_use(1) == Sim.RelicUse.DOWN and not glass.use_relic(1), "người mang gục thì không bấm được")
	glass.heroes[1].dead = false
	for hero in glass.heroes:
		hero.waits.assign([4.0, 9.0])
	check(glass.relic_use(1) == Sim.RelicUse.READY and glass.use_relic(1) and played[0] == 1, "gặp quái thì bấm được")
	check(glass.heroes.all(func(u: Sim.Unit) -> bool: return u.waits == [0.0, 0.0]), "Sa Lậu: mọi kỹ năng của cả đội hồi xong")
	check(glass.relic_use(1) == Sim.RelicUse.SPENT and not glass.use_relic(1) and played[0] == 1, "dùng rồi thì thôi")
	# Swapping items mid-battle doesn't take effect yet, so it can't be used an extra time either.
	glass.state.find_relic("quykhu")
	glass.state.carry_relic(1, "quykhu")
	glass.state.carry_relic(0, "salau")
	glass.refresh_stats()
	check(glass.relic_of(1) == "salau" and glass.relic_of(0) == "" and glass.relic_use(1) == Sim.RelicUse.SPENT and glass.relic_use(0) == Sim.RelicUse.NONE, "đổi giữa trận thì trong trận vẫn là món cũ")
	glass.state.stage = 2
	glass.restart_stage()
	check(glass.relic_of(1) == "salau" and glass.relic_use(1) == Sim.RelicUse.SPENT, "sang chặng khác trong cùng cảnh vẫn chưa đổi, chưa hồi")
	glass.state.stage = 1
	glass.restart_stage()
	check(glass.relic_of(1) == "quykhu" and glass.relic_of(0) == "salau" and glass.relic_use(1) == Sim.RelicUse.WAIT and glass.relic_use(0) == Sim.RelicUse.WAIT, "vào cảnh từ chặng 1 thì món mới có hiệu lực và dùng được")
	glass.state.stage = 4
	check(Sim.new(glass.state).relic_of(1) == "quykhu", "mở lại game giữa cảnh thì vẫn có món đang mang")
	glass.state.stage = 1
	glass.state.put_in_team(0, 3)
	glass.step(0.01)
	check(glass.relic_use(0) == Sim.RelicUse.NONE, "người đang nghỉ thì không có ô")
	# Scorpion Tail Hairpin
	var pin := _bearing("hatvi", 1, {"slime": 400.0})
	var foe := pin.enemies[0]
	pin._hit(pin.heroes[1], foe, 10.0, false)
	check(not foe.dotted("poison"), "Hạt Vĩ Trâm: đòn thường không gây độc")
	pin._hit(pin.heroes[0], foe, 10.0, true)
	check(not foe.dotted("poison"), "người khác chí mạng cũng không")
	for i in 5:
		pin._hit(pin.heroes[1], foe, 10.0, true)
	check(foe.dots.size() == Sim.POISON_STACKS and is_equal_approx(foe.dots[0].dps, pin.heroes[1].atk * Relics.value("hatvi", "poison") / 100.0), "chí mạng thì gây độc, dồn tối đa ba lớp")
	# If Ye Ying's stronger poison already has enough stacks, the hairpin doesn't replace it with a weaker one,
	# only makes it last longer.
	foe.dots.clear()
	for i in Sim.POISON_STACKS:
		pin._add_dot(pin.heroes[1], foe, "poison", 30.0, 1.0 + i * 0.1, Sim.POISON_STACKS)
	pin._hit(pin.heroes[1], foe, 10.0, true)
	check(foe.dots.size() == Sim.POISON_STACKS and foe.dots.all(func(dot: Dictionary) -> bool: return is_equal_approx(dot.dps, pin.heroes[1].atk * 0.3)) and foe.dots.map(func(dot: Dictionary) -> float: return dot.left).max() == Relics.value("hatvi", "time"), "không đẩy mất lớp độc mạnh hơn")
	check(pin.relic_use(1) == Sim.RelicUse.PASSIVE and not pin.use_relic(1), "món bị động thì không bấm được")
	# Sand-Drowned Old Bell
	var bell := _bearing("tramsa", 0, {"slime": 400.0, "nhayvuong": 450.0, "ran": Sim.WIDTH + 40.0})
	bell.enemies[1].rank = 2
	bell.enemies[1].skill_left = 3.0
	check(bell.use_relic(0), "rung chuông")
	check(bell.enemies[0].stun == Relics.value("tramsa", "stun") and is_equal_approx(bell.enemies[1].stun, bell.enemies[0].stun * Sim.BOSS_STUN) and bell.enemies[2].stun == 0.0, "Cổ Linh: quái trước mặt choáng hết, trùm ngắn hơn, con chưa ra thì không")
	check(bell.enemies[1].skill_left == 3.0 + Relics.value("tramsa", "delay"), "chiêu kế của trùm chậm lại")
	# Moon Angler's Lantern
	for id: String in ["caunguyet", ""]:
		var sim := _bearing(id, 0, {"ran": 600.0, "slime": 640.0})
		var pulls := [0]
		sim.event.connect(func(kind: String, _info: Dictionary) -> void: pulls[0] += int(kind == "lure"))
		_run_arena(sim, 6.0)
		check(pulls[0] == int(id != ""), "Nguyệt Đăng: chỉ kéo rắn đánh xa, đúng một lần: %d" % pulls[0])
		var gap := sim.enemies[0].x - sim.heroes[0].x
		check((gap < 90.0) == (id != ""), "rắn đứng cách đội %.0f" % gap)
	var stout := _bearing("caunguyet", 0, {"thulao": 420.0})
	stout.enemies[0].rank = 2
	stout._lure()
	check(stout.enemies[0].x == 420.0, "không kéo được trùm")
	# Whispering Tide Conch
	var shell := _bearing("thinhtrieu", 0, {"slime": 700.0})
	shell.heroes[0].hp = shell.heroes[0].max_hp - 100.0
	shell._restore(shell.heroes[0], 60.0)
	check(shell.heroes[0].shield == 0.0, "Triều Loa: chưa đầy máu thì chưa có khiên")
	shell._restore(shell.heroes[0], shell.heroes[0].max_hp * 0.1)
	check(shell.heroes[0].hp == shell.heroes[0].max_hp and shell.heroes[0].shield > 0.0, "máu dư thành khiên khí")
	for i in 5:
		shell._restore(shell.heroes[0], shell.heroes[0].max_hp)
	check(is_equal_approx(shell.heroes[0].shield, shell.heroes[0].max_hp * Relics.value("thinhtrieu", "cap") / 100.0), "khiên không dày quá mức cho phép")
	shell.heroes[0].shield = shell.heroes[0].max_hp * 0.5
	shell._restore(shell.heroes[0], shell.heroes[0].max_hp)
	check(is_equal_approx(shell.heroes[0].shield, shell.heroes[0].max_hp * 0.5), "không làm mỏng khiên dày hơn đang có")
	shell._restore(shell.heroes[1], shell.heroes[1].max_hp)
	check(shell.heroes[1].shield == 0.0, "người không mang thì không có")
	# Abyssal Tortoise Compass
	var ward := _bearing("quykhu", 2, {"slime": 700.0})
	ward._hit(ward.enemies[0], ward.heroes[0], ward.heroes[0].max_hp * 0.9 / ward.heroes[0].taken, false, "burn")
	check(ward.heroes.all(func(u: Sim.Unit) -> bool: return u.shield == 0.0), "Quy Khư Bàn: không tự che nữa")
	ward.enemies[0].x = 500.0
	check(ward.use_relic(2) and ward.heroes.all(func(u: Sim.Unit) -> bool: return u.shield >= u.max_hp * Relics.value("quykhu", "shield") / 100.0 * 0.99), "bấm thì cả đội được che")
	# Hundred Flower Parasol
	var parasol := _bearing("bachhoa", 0, {"slime": 700.0})
	parasol.heroes[0].stun = 3.0
	parasol.heroes[1].stun = 3.0
	_run_arena(parasol, 0.1)
	check(parasol.heroes[0].stun == 0.0 and parasol.heroes[1].stun > 0.0, "Hoa Tán: đỡ choáng cho người mang")
	parasol.heroes[0].charm = 2.0
	_run_arena(parasol, 0.1)
	check(parasol.heroes[0].charm > 0.0, "vừa đỡ xong thì phải chờ")
	parasol.heroes[0].charm = 0.0
	_run_arena(parasol, Relics.value("bachhoa", "every"))
	parasol.heroes[0].charm = 2.0
	parasol.heroes[0].asleep = true
	parasol.heroes[0].stun = 2.0
	_run_arena(parasol, 0.1)
	check(parasol.heroes[0].charm == 0.0 and parasol.heroes[0].stun == 0.0 and not parasol.heroes[0].asleep, "hồi xong thì đỡ được cả mê hoặc và ru ngủ")
	for id: String in ["bachhoa", ""]:
		var angler := _bearing(id, 2, {"cauhon": 350.0})
		var tail := angler.heroes[-1]
		tail.x = 132.0
		angler.enemies[0].aid = 0.0
		angler._hook(angler.enemies[0], angler.heroes, 20.0, 0.1)
		check((tail.x == 132.0) == (id != ""), "Hoa Tán: cá câu hồn không kéo được người mang: %.0f" % tail.x)
	# Heart of the Green Wood
	var heart := _bearing("thanhmoc", 1, {})
	var still := heart.heroes[1]
	still.hp = still.max_hp * 0.5
	still.moving = false
	var gains: Array[float] = []
	for second in 8:
		var before := still.hp
		for tick in 30:
			heart._take_root(still, 1.0 / 30.0)
		gains.append((still.hp - before) / still.max_hp * 100.0)
	check(gains[0] < 0.4 and gains[3] > gains[0] * 3.0 and absf(gains[7] - Relics.value("thanhmoc", "cap")) < 0.01, "Mộc Tâm: đứng yên càng lâu hồi càng nhanh, tới %.2f%% mỗi giây" % gains[7])
	still.moving = true
	heart._take_root(still, 0.1)
	check(still.rooted == 0.0, "nhúc nhích thì đếm lại từ đầu")
	# Reverse Scale Mirror
	var glint := _bearing("nghichlan", 1, {"slime": 400.0})
	var prey := glint.enemies[0]
	var calm := glint._bonus(glint.heroes[0], prey)
	check(glint.use_relic(1) and is_equal_approx(glint._bonus(glint.heroes[0], prey) / calm, 1.0 + Relics.value("nghichlan", "dmg") / 100.0), "Lân Kính: cả đội đánh đau hơn")
	_run_arena(glint, Relics.value("nghichlan", "time") + 0.2)
	check(glint.mirror == 0.0 and is_equal_approx(glint._bonus(glint.heroes[0], prey), calm), "hết giờ thì thôi")
	# The Grounds of Inheritance test that very hero.
	var heir := _heir(0)
	heir.stele = true
	heir.find_relic("salau")
	heir.carry_relic(1, "salau")
	var hall := Sim.new(heir)
	heir.changed.connect(hall.refresh_stats)
	check(hall._roster[1].relic == "salau", "ngoài đường thì pháp bảo có tác dụng")
	heir.enter_trial(1, "kiem_vuc")
	hall.step(0.01)
	check(heir.trial_hero == 1 and hall._roster[1].relic == "" and hall.relic_use(1) == Sim.RelicUse.NONE, "vào Truyền Thừa thì pháp bảo ngủ yên")
	heir.leave_trial()
	hall.step(0.01)
	check(hall._roster[1].relic == "salau", "ra ngoài thì lại có tác dụng")


# --- Heavenreach Tower ------------------------------------------------------

## A player who has beaten the game.
func _climber() -> State:
	var s := State.new()
	s.rng.seed = 5
	s.settings.auto_equip = false
	s.stele = true
	s.best_depth = Data.depth(Data.LAST_NIGHT + 1, 1)
	return s


func _test_tower_data() -> void:
	check(Tower.LAWS.size() == Data.Land.size() and Tower.LAND_FLOORS % Tower.FLIGHT == 0, "mỗi vùng đất một luật")
	check(Tower.FLIGHT == Data.STAGES_PER_NIGHT, "một chặng tháp dài bằng một cảnh")
	var s := _climber()
	var bosses := {}
	for level in range(1, 401):
		s.tower = level
		var night := s.scene_night()
		check(night >= 1 and night <= Data.LAST_NIGHT and s.scene_stage() == (level - 1) % 5 + 1, "tầng %d mượn cảnh %d" % [level, night])
		check(Data.theme(night) == Tower.law_index(level), "tầng %d: cảnh và luật cùng một vùng" % level)
		var last := s.wave_enemies(Data.WAVES_PER_STAGE)
		check(last[0].rank == (3 if level % 10 == 0 else 2 if level % 5 == 0 else 1), "tầng %d có đúng hạng trùm: %s" % [level, last[0]])
		check(s.is_boss_stage() == (level % 5 == 0) and s.is_boss_next() == (level % 5 == 4) and s.is_first_stage() == (level % 5 == 1), "tầng %d ở đúng chỗ trong chặng" % level)
		check(Tower.foe_hp(level + 1) > Tower.foe_hp(level) and Tower.foe_atk(level + 1) > Tower.foe_atk(level) and is_finite(Tower.foe_hp(level)), "tầng %d yếu hơn tầng sau" % level)
		check(not Tower.law_text(level).contains("%s"), "luật tầng %d điền đủ số" % level)
		if level % 5 == 0:
			bosses[last[0].kind] = true
			for loot in s.tower_goods(level):
				if loot.kind != "heaven":
					check(Alchemy.describe(loot).foot != "", "phần thưởng %s có chú thích" % loot.kind)
		else:
			check(s.tower_goods(level).is_empty(), "tầng %d không có hộp" % level)
	check(bosses.size() >= 6 + 5 * 5 + 3, "leo đủ lâu thì gặp đủ trùm các màn: %d" % bosses.size())


func _test_tower_climb() -> void:
	var s := State.new()
	check(not s.tower_open() and not s.enter_tower(1), "chưa phá đảo thì tháp đóng")
	s = _climber()
	s.night = 40
	s.stage = 3
	check(s.tower_open() and not s.enter_tower(6) and not s.enter_tower(0) and not s.enter_tower(2), "chỉ vào được đầu chặng đã mở")
	check(s.enter_tower(1) and s.tower == 1 and not s.on_road(), "vào tầng 1")
	var keys := {}
	for level in 30:
		keys[s.place_key()] = true
		s.on_stage_cleared()
	check(keys.size() == 30 and s.tower == 31 and s.tower_best == 30 and s.night == 40 and s.stage == 3, "leo 30 tầng, đường chính giữ nguyên")
	check(s.stele_due() == false and s.relic_loot().is_empty() and s.egg_loot().is_empty(), "trong tháp không rơi đồ của đường chính")
	s.settings.auto_advance = true
	s.tower = 33
	s.on_party_wiped()
	check(s.tower == 0 and s.tower_best == 30 and s.night == 40 and s.stage == 1 and s.settings.auto_advance, "ngã thì về đúng cảnh cũ, giữ kỷ lục và cài đặt")
	check(s.tower_door() == 31 and s.enter_tower(31) and s.enter_tower(1) and s.enter_tower(16), "vào lại được từ mọi chặng đã mở")
	for i in s.heroes.size():
		s.heroes[i].realm = 8
	check(s.enter_secret(0, 1) and s.tower == 0, "vào bí cảnh là rời tháp")
	check(s.enter_tower(1) and s.secret == -1, "vào tháp là rời bí cảnh")
	check(s.go_to(5) and s.tower == 0, "chọn cảnh trên bản đồ là rời tháp")

	# Each box opens only once.
	s.tower_best = 4
	var box := s.roll_tower_box(5)
	check(box.map(func(loot: Dictionary) -> String: return loot.kind) == ["dust", "core", "marrow"], "hộp trùm: %s" % [box])
	var had := [s.dust, s.cores[-1], s.marrow]
	for loot in box:
		s.gain_loot(loot)
	check([s.dust - had[0], s.cores[-1] - had[1], s.marrow - had[2]] == [Tower.BOSS_DUST, Tower.BOSS_CORES, Tower.BOSS_MARROW], "nhận đủ số lượng trong hộp")
	s.record_floor(5)
	check(s.roll_tower_box(5).is_empty(), "hộp đã mở thì không mở lại")
	box = s.roll_tower_box(10)
	check(box.size() == 3 and int(box[0].rarity) == 4 and int(box[0].star) == Gems.STARS and Gems.is_wild(box[0]), "đại trùm cho một viên Thiên 6 sao chưa định bộ")
	var scrolls := s.scrolls
	s.gain_loot(box[1])
	check(s.scrolls == scrolls + Tower.GIANT_SCROLLS, "nhận đủ Tàn Quyển")
	var eggs := s.eggs.size() + s.ready_eggs.size() + int(not s.nest.is_empty())
	s.gain_loot(box[2])
	check(s.eggs.size() + s.ready_eggs.size() + int(not s.nest.is_empty()) == eggs + 1, "nhận một quả trứng")


func _test_tower_save() -> void:
	var s := _climber()
	s.save_path = "user://save_tower_test.json"
	s.tower_best = 27
	s.tower_seen = true
	s.enter_tower(26)
	s.tower = 28
	s.save()
	var back := State.new()
	back.save_path = s.save_path
	back.load_game()
	check(back.tower == 28 and back.tower_best == 27 and back.tower_seen, "lưu và mở lại đúng tầng đang leo")
	var data := s.to_dict().duplicate(true)
	data.tower = 500
	_write(s.save_path, data)
	back.load_game()
	check(back.tower == 28, "tầng lưu sai thì về tầng kế kỷ lục: %d" % back.tower)
	data.best_depth = 100
	_write(s.save_path, data)
	back.load_game()
	check(back.tower == 0, "chưa phá đảo thì không ở trong tháp")
	for key: String in ["tower", "tower_best", "tower_seen"]:
		data.erase(key)
	data.best_depth = s.best_depth
	_write(s.save_path, data)
	back.load_game()
	check(back.tower == 0 and back.tower_best == 0 and not back.tower_seen and back.tower_open(), "bản lưu cũ đã phá đảo thì tháp mở sẵn")
	back.reset()
	check(back.tower == 0 and back.tower_best == 0 and not back.tower_open(), "chơi lại từ đầu thì tháp đóng")
	DirAccess.remove_absolute(s.save_path)


## Really fights the first floors with a team far too strong for them.
func _test_tower_battle() -> void:
	var s := _climber()
	for i in s.heroes.size():
		s.heroes[i].merge({"level": 270, "realm": 8, "train": Data.MAX_TRAIN * 40}, true)
		_dress(s, i, Gems.STARS, 4, Gems.MAX_PLUS)
	s.enter_tower(1)
	var sim := Sim.new(s)
	s.changed.connect(sim.refresh_stats)
	var boxes := []
	sim.event.connect(func(kind: String, info: Dictionary) -> void:
		if kind == "box_open":
			boxes.append([s.tower, info.items.size()])
		if kind in ["coin", "level"]:
			check(false, "tháp không cho %s" % kind))
	var ticks := 0
	while s.tower < 7 and ticks < 30 * 900:
		sim.step(1.0 / 30.0)
		ticks += 1
	check(s.tower == 7 and boxes == [[5, 3]] and s.tower_best == 6, "leo qua trùm tầng 5, mở một hộp: tầng %d %s" % [s.tower, boxes])
	s.enter_tower(1)
	while s.tower < 7 and s.tower > 0 and ticks < 30 * 1800:
		sim.step(1.0 / 30.0)
		ticks += 1
	check(s.tower == 7 and boxes.size() == 1, "leo lại thì không có hộp nhưng vẫn đi tiếp: tầng %d %s" % [s.tower, boxes])
	# Leaving while the box is opening still counts the floor and keeps the reward.
	s.tower_best = 4
	s.tower = 5
	sim.restart_stage()
	var marrow := s.marrow
	while sim.phase != Sim.Phase.BOX and ticks < 30 * 2400:
		sim.step(1.0 / 30.0)
		ticks += 1
	s.leave_tower()
	sim.step(1.0 / 30.0)
	check(s.tower == 0 and s.tower_best == 5 and s.marrow == marrow + Tower.BOSS_MARROW and sim.law == "", "rời tháp lúc hộp đang mở vẫn nhận thưởng")
	# The fire dragon of floor 60 is a tower boss: its lair does not burn, whatever scene the main road is on.
	s.night = Data.LAST_NIGHT
	s.heroes[s.team[0]].gems = Gems.empty()
	s.tower = 60
	sim.restart_stage()
	sim.wave = Data.WAVES_PER_STAGE
	sim._spawn_wave()
	check(sim.boss() != null and sim.boss().kind == Data.VOLCANO_GIANT, "rồng lửa ở tầng 60")
	check(sim.boss().skills == Data.boss_skills(Data.LAST_NIGHT) and is_equal_approx(sim.boss().max_hp, Tower.foe_hp(60) * Data.ENEMIES.hoalong.hp * Data.BOSS_STAGES.hoalong.hp), "trùm tháp dùng đúng chiêu và máu")


func _test_tower_laws() -> void:
	var s := _climber()
	s.team.assign([0, 1, 4])
	s.tower = 1
	var sim := Sim.new(s)
	check(sim.law == "gale", "tầng 1 theo luật Cuồng Phong")
	sim._spawn_wave()
	var foe := sim.enemies[0]
	var guard: Sim.Unit = sim.heroes.filter(func(u: Sim.Unit) -> bool: return u.melee)[0]
	var archer: Sim.Unit = sim.heroes.filter(func(u: Sim.Unit) -> bool: return not u.melee)[0]
	check(sim._law_damage(guard) == 1.0 and sim._law_damage(foe) == 1.0 and sim._heal_rate(guard) == 1.0, "luật tốc độ không đổi sát thương")
	guard.cooldown = 0.0
	foe.x = guard.x + 10.0
	sim._act(guard, sim.enemies, 1.0, 0.0)
	check(is_equal_approx(guard.cooldown, guard.interval / 1.25), "Cuồng Phong: đánh nhanh hơn 25%%: %s" % guard.cooldown)
	sim.law = "gloom"
	check(is_equal_approx(sim._heal_rate(guard), 0.6) and sim._heal_rate(foe) == 1.0, "U Minh: đội hồi máu ít hơn")
	sim.law = "blaze"
	check(is_equal_approx(sim._law_damage(foe), 1.15) and sim._law_damage(guard) == 1.0, "Liệt Nhật: quái đánh mạnh hơn")
	sim.law = "brine"
	check(is_equal_approx(sim._law_damage(guard), 1.2) and is_equal_approx(sim._law_damage(archer), 0.8) and sim._law_damage(foe) == 1.0, "Trọng Thủy: gần mạnh, xa yếu")
	sim.law = "bloom"
	guard.hp = guard.max_hp * 0.5
	foe.hp = foe.max_hp * 0.5
	sim._step_law(1.0)
	check(is_equal_approx(guard.hp, guard.max_hp * 0.515) and is_equal_approx(foe.hp, foe.max_hp * 0.505), "Sinh Cơ: hai phe cùng hồi máu")
	sim.law = "ember"
	guard.hp = 0.5
	sim._step_law(1.0)
	check(is_equal_approx(foe.hp, foe.max_hp * 0.495) and guard.hp == 0.5 and not guard.dead, "Địa Hỏa: cả hai phe mất máu nhưng không chết vì nó")
	var angry := []
	sim.event.connect(func(kind: String, _info: Dictionary) -> void:
		if kind == "fury":
			angry.append(kind))
	sim.siege = Tower.FURY_AFTER - 0.5
	sim._step_law(1.0)
	sim.siege = Tower.FURY_AFTER + 10.0
	sim._step_law(1.0)
	check(angry.size() == 1 and is_equal_approx(sim._law_damage(foe), 1.33), "đợt quá lâu thì quái đánh mạnh dần: %s" % sim._law_damage(foe))
	sim._spawn_wave()
	check(sim.siege == 0.0 and sim._law_damage(foe) == 1.0, "sang đợt mới thì tháp nguôi giận")
	s.leave_tower()
	sim.step(0.05)
	check(sim.law == "", "ra ngoài thì hết luật")
