extends SceneTree
## Run: godot --headless --path . --script res://tests/fist_test.gd
## Each of Tie Gu's mechanics, measured in numbers: Blood Fury, 13 skills, two Ultimates, and the Wildlands Fist Sage.

const Data := preload("res://scripts/data.gd")
const State := preload("res://scripts/state.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const Skills := preload("res://scripts/skills.gd")
var bad := 0
var hard: float = Data.HEROES[5].taken
func check(ok: bool, text: String) -> void:
	print("ok   " if ok else "FAIL ", text.replace("%%", "%"))
	bad += int(not ok)
func arena(team: Array, skills: Dictionary, load_out: Array, ult := "") -> Sim:
	var s := State.new()
	s.settings.auto_equip = false
	s.team.assign(team)
	for h in s.heroes:
		h.level = 200
		h.realm = 6
	s.heroes[5].skills = skills
	s.heroes[5].loadout.assign(load_out)
	if ult != "":
		s.heroes[5].ults = {ult: 1}
		s.heroes[5].ult = ult
	s.night = 3
	s.best_depth = 200
	var sim := Sim.new(s)
	sim.phase = Sim.Phase.FIGHT
	sim.enemies.clear()
	for u in sim.heroes:
		u.x = u.front
		u.crit = 0.0
		if u.kind == "quyen":
			for id in skills:
				u.ranks[id] = skills[id]
	return sim
func foe(sim: Sim, x: float, atk := 0.0, hp := 1e13, kind := "heo", rank := 0) -> Sim.Unit:
	var f := sim._enemy({"kind": kind, "rank": rank}, 10)
	f.x = x; f.max_hp = hp; f.hp = hp; f.atk = atk; f.speed = 0.0
	sim.enemies.append(f)
	return f
func fist(sim: Sim) -> Sim.Unit:
	return sim.heroes.filter(func(u: Sim.Unit) -> bool: return u.kind == "quyen")[0]
func run(sim: Sim, t: float) -> void:
	for i in roundi(t * 60): sim.step(1.0 / 60.0)
func _initialize() -> void:
	seed(1)
	var mate: Sim.Unit
	var hits: Array
	# Blood Fury
	var sim := arena([5], {}, ["", ""])
	var u := fist(sim)
	var f := foe(sim, u.x + 60)
	sim._hit(f, u, u.max_hp * 0.25, false)
	check(absf(u.blood - 25.0 * hard) < 0.01 and absf(u.hp / u.max_hp - (1.0 - 0.25 * hard)) < 0.001, "mất 20%% máu được 20 Huyết Khí (%.1f)" % u.blood)
	sim._heal(u, u.max_hp)
	check(u.blood >= 25.0 * hard - 0.01 and u.hp == u.max_hp, "hồi máu không mất Huyết Khí")
	var seen := []
	sim.event.connect(func(k: String, i: Dictionary) -> void:
		if k == "hit": seen.append([i.unit, i.amount, i.tag]))
	u.blood = 0.0
	sim._hit(u, f, 1000.0, false); var cold: float = seen[-1][1]
	u.blood = 100.0
	sim._hit(u, f, 1000.0, false)
	check(absf(seen[-1][1] / cold - 1.0 - Data.BLOOD_POWER / 100.0) < 0.001, "đầy thì +40%% sát thương (%.2f)" % (seen[-1][1] / cold))
	u.blood = 30.0; u.calm = 0.0; f.x = 1200.0; f.buried = true
	run(sim, 5.0)
	check(absf(u.blood - 20.0) < 1.0, "nghỉ 3 giây mới tụt, 5 mỗi giây (%.1f)" % u.blood)
	# Bronze Skin
	sim = arena([5], {"quyen_dongbi": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60)
	u.blood = 100.0; var hp := u.hp
	sim._hit(f, u, u.max_hp * 0.1, false)
	check(absf((hp - u.hp) / u.max_hp - 0.1 * hard * (1.0 - Skills.value("quyen_dongbi", "hide", 5) / 100.0)) < 0.001, "Đồng Bì đầy giảm 20%%")
	# Living Flesh
	sim = arena([5], {"quyen_sinhco": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 500)
	u.hp = u.max_hp * 0.3; run(sim, 2.0)
	check(absf(u.hp / u.max_hp - 0.3 - 0.02 * Skills.value("quyen_sinhco", "regrow", 5)) < 0.004, "Sinh Cơ hồi đều (%.3f)" % (u.hp / u.max_hp))
	# Fight Past Death
	for case in 3:
		sim = arena([5] if case == 1 else [5, 1], {"quyen_tuchien": 3}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60, 0.0, 1e13 if case != 1 else 1.0)
		if case == 1: foe(sim, u.x + 200)
		if case == 2: f.hp = 1e13
		u.cooldown = 0.5
		sim._hit(f, u, u.max_hp * 5.0, false)
		check(not u.dead and u.last == 4.0, "gục rồi vẫn đứng 4 giây")
		sim._hit(f, u, u.max_hp * 5.0, false); sim._heal(u, u.max_hp)
		check(not u.dead and u.hp == 1.0, "lúc đó không chết thêm, không hồi được")
		if case == 0:
			run(sim, 4.2); check(u.dead, "hết giờ mà chưa hạ được ai thì ngã")
		elif case == 1:
			for i in 120:
				if u.last <= 0.0: break
				sim.step(1.0 / 60.0)
			check(not u.dead and u.hp > u.max_hp * 0.2, "hạ được quái thì đứng dậy")
			sim._hit(f, u, u.max_hp * 9.0, false); check(u.dead, "mỗi đợt chỉ một lần")
		else:
			sim.enemies.clear(); sim.step(1.0 / 60.0); check(not u.dead and u.last == 0.0 and u.hp > u.max_hp * 0.2, "đồng đội dọn hết quái thì cũng đứng dậy")
	# Chain Fists
	var slow_beat: float = fist(arena([5], {}, ["", ""])).interval
	sim = arena([5], {"quyen_lien": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60); seen = []
	check(absf(slow_beat / u.interval - 1.0 - Skills.value("quyen_lien", "haste", 5) / 100.0) < 0.001, "Liên Quyền tăng tốc đánh (%.2f lên %.2f đòn/giây)" % [1.0 / slow_beat, 1.0 / u.interval])
	sim.event.connect(func(k: String, i: Dictionary) -> void:
		if k == "hit" and i.unit == f: seen.append(i.amount))
	for i in 3: sim._attack(u, f)
	check(seen.size() == 3, "đòn thứ ba không còn đánh thêm")
	# Ultimate
	sim = arena([5], {}, ["", ""], "quyen_the"); u = fist(sim); f = foe(sim, u.x + 60); var g := foe(sim, u.x + 120)
	sim._unleash(u); run(sim, 1.0)
	check(u.body > 6.9 and u.blood == 100.0 and u.buff("guard") == 50.0 and g.hp < g.max_hp, "Chiến Thể: Huyết Khí đầy, đấm lan"); f.hp = 1e13
	run(sim, 7.2); check(u.body <= 0.0, "hết 8 giây thì thôi")
	sim = arena([5], {}, ["", ""], "quyen_hu"); u = fist(sim); f = foe(sim, u.x + 60); u.hp = u.max_hp * 0.4; hp = f.hp; seen = []
	sim.event.connect(func(k: String, i: Dictionary) -> void:
		if k == "hit" and i.unit == f: seen.append(i.amount / u.atk))
	sim._unleash(u); check(seen[0] > 17.0 * 0.89 and seen[0] < 17.0 * 1.11, "Toái Hư lúc còn 40%% máu: %.1f lần công" % seen[0])
	# Wildlands Fist Sage: punches harder when turned giant; the charged punch hits harder the more HP is lost.
	sim = arena([5], {}, ["", ""]); u = fist(sim); var sage := foe(sim, u.x + 60, 100.0, 1e13, "quyento", 2)
	sim._attack(sage, u); var light: float = sim.shots[-1].damage
	sage.skills.assign(["chienthe"]); sim._cast_boss(sage, sim.heroes); sim._attack(sage, u)
	check(sim.shots[-1].damage > light * 1.2 and sage.buff("guard") == 40.0, "Quyền Tổ hóa khổng lồ"); run(sim, 4.2)
	check(sage.body == 0.0, "rồi trở lại như thường"); sim.shots.clear()
	sage.skills.assign(["toaihu"]); sim._cast_boss(sage, sim.heroes); var fresh: float = sim.shots[-1].damage
	sage.hp = sage.max_hp * 0.1; sim._cast_boss(sage, sim.heroes); check(sim.shots[-1].damage > fresh * 1.4 and sim.shots[-1].t < 0.0, "đấm dồn lực, càng thương càng nặng")
	# No move runs on a cooldown, nothing to put into a slot.
	check(Skills.nodes("quyen").keys().filter(Skills.is_active).is_empty() and State.new().heroes[5].loadout == ["", ""] and State.new().heroes[1].loadout == ["kiem", ""], "không còn chiêu hồi theo giờ")
	# Mountain Crusher: the fifth strike, even with no points spent; it has a base rank.
	sim = arena([5], {}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60); var log := []
	sim.event.connect(func(k: String, i: Dictionary) -> void:
		if k == "skill": log.append(i.id))
	for i in 4: sim._attack(u, f)
	check(log.is_empty(), "bốn đòn đầu chưa có gì"); var at := f.x; sim._attack(u, f)
	check(log == ["quyen"] and f.x - at == Data.FIST_PUSH, "đòn thứ năm là Băng Sơn Quyền, đẩy lùi")
	# If the fifth strike finishes off the target, the heavy punch must not be lost.
	log.clear(); u.combo = 4; f.x = u.x + 60; f.hp = 1.0; var rear := foe(sim, u.x + 90); var full := rear.hp; sim._attack(u, f)
	check(f.dead and log == ["quyen"] and rear.hp < full and u.combo == 0, "đòn thứ năm hạ quái thì Băng Sơn đấm con gần nhất")
	log.clear(); u.combo = 4; rear.hp = 1.0; sim._attack(u, rear)
	check(rear.dead and log.is_empty() and u.combo == 5, "không còn ai gần thì giữ cú đấm lại"); f = foe(sim, u.x + 60); sim._attack(u, f)
	check(log == ["quyen"] and u.combo == 0, "đòn sau đấm bù ngay")
	check(sim._roster[1].mod("heavy") == 0.0 and u.mod("heavy") == Skills.value("quyen", "heavy", 1), "chỉ Thiết Cốt có, đúng cấp 1")
	# Blood Pact is always on.
	sim = arena([5, 1, 2], {"quyen_an": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60)
	mate = sim.heroes.filter(func(x: Sim.Unit) -> bool: return x.kind == "kiem")[0]
	var part := Skills.value("quyen_an", "share", 5) / 100.0
	sim._hit(f, mate, mate.max_hp * 0.5, false)
	check(absf(mate.hp / mate.max_hp - (1.0 - 0.5 * (1.0 - part))) < 0.001 and u.hp < u.max_hp, "Huyết Ấn luôn gánh %.0f%%" % (part * 100)); u.dead = true; mate.hp = mate.max_hp
	sim._hit(f, mate, mate.max_hp * 0.5, false); check(absf(mate.hp / mate.max_hp - 0.5) < 0.001, "Thiết Cốt gục thì hết gánh")
	sim = arena([0, 5, 1], {"quyen_an": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60); sim.titan = {"source": sim.heroes.filter(func(x: Sim.Unit) -> bool: return x.kind == "thuan")[0], "left": 5.0, "stored": 0.0, "guard": 60.0, "power": 1.0, "back": 1.0}
	sim._hit(f, sim.heroes[2], 100.0, false); check(u.hp == u.max_hp, "có pháp tướng thì không chuyền qua lại")
	# Vajra: below 40%, once per wave.
	sim = arena([5], {"quyen_kim": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60); u.hp = u.max_hp * 0.5; run(sim, 0.1)
	check(u.buff("steady") == 0.0, "còn nửa máu thì chưa bật"); u.hp = u.max_hp * 0.25; u.stun = 3.0; u.blood = 80.0; run(sim, 0.1)
	check(u.buff("steady") > 0.0 and u.stun <= 0.0 and u.buff("guard") == Skills.value("quyen_kim", "plate", 5) and u.blood < 5.0, "dưới 30%% thì tự bật, gỡ choáng, đốt hết Huyết Khí"); run(sim, 7.0); u.hp = u.max_hp * 0.2; run(sim, 0.1)
	check(u.buff("steady") == 0.0, "mỗi đợt một lần"); u.ironed = false; run(sim, 0.1); check(u.buff("steady") > 0.0, "đợt sau lại có")
	# Hundred Fists: fires when full, waits if enemies are far, waits while turned giant.
	sim = arena([5], {"quyen_liet": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 400); u.cooldown = 99.0; u.blood = 100.0; hits = [0, 0.0]
	sim.event.connect(func(k: String, i: Dictionary) -> void:
		if k == "hit" and i.unit == f: hits[0] += 1; hits[1] += i.amount)
	run(sim, 0.05); check(u.blood == 100.0 and sim.shots.is_empty(), "chưa có ai trong tầm thì giữ"); f.x = u.x + 60; u.body = 1.0; run(sim, 0.1); check(sim.shots.is_empty(), "đang hóa khổng lồ thì chờ"); u.body = 0.0
	run(sim, 2.0); check(hits[0] == 10 and u.blood < 5.0, "đầy thì nổ mười quyền, tổng %.1f lần công" % (hits[1] / u.atk))
	# Ignite Blood: enters a wave with hot blood already, and the fuller it is the faster the attacks.
	sim = arena([5], {"quyen_nhien": 5}, ["", ""]); u = fist(sim); sim._spawn_wave(); check(u.blood == Skills.value("quyen_nhien", "ember", 5), "đầu đợt có sẵn %d Huyết Khí" % int(u.blood))
	sim.enemies.clear(); f = foe(sim, u.x + 60, 0.0, 1e13, "langvuong", 2); f.skill_left = 1e9; var beats := []
	for blood: float in [0.0, 100.0]:
		var count := [0]; u.combo = 1; u.cooldown = 0.0
		var hear := func(k: String, i: Dictionary) -> void: if k == "hit" and i.unit == f: count[0] += 1
		sim.event.connect(hear)
		for i in 600: u.blood = blood; sim.step(1.0 / 60.0)
		sim.event.disconnect(hear); beats.append(count[0])
	check(beats[1] > beats[0] * 1.15, "đầy Huyết Khí đánh nhanh hơn: %s" % [beats])
	# Thirst for Battle heals when a move goes off.
	sim = arena([5], {"quyen_chien": 3}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60); u.hp = u.max_hp * 0.5; u.combo = 4; sim._attack(u, f)
	check(absf(u.hp / u.max_hp - 0.5 - 0.5 * Skills.value("quyen_chien", "thirst", 3) / 100.0) < 0.001, "Huyết Chiến hồi khi chiêu nổ (%.2f)" % (u.hp / u.max_hp))
	# Blood Rage.
	sim = arena([5], {"quyen_no": 5}, ["", ""]); u = fist(sim); f = foe(sim, u.x + 60); u.hp = u.max_hp * 0.4
	check(absf(sim._bonus(u, f) - (1.0 + 0.6 * Skills.value("quyen_no", "fury", 5))) < 0.001, "Huyết Nộ mất 60%% máu (%.2f)" % sim._bonus(u, f))
	print("RESULT: ", "OK" if bad == 0 else "%d FAILED" % bad)
	quit(mini(bad, 1))
