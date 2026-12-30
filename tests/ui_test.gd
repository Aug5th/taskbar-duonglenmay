extends SceneTree
## Run: godot --headless --path . --script res://tests/ui_test.gd -- --profile=uitest
## Really clicks the buttons on the main scene.

const SAVE := "user://save_uitest.json"

var failures := 0
var main: Node


func check(ok: bool, label: String) -> void:
	print("ok   " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func _item_name(item: Dictionary) -> String:
	return main.ui.Data.item_name(item.slot, main.ui.Data.tier_of(item))


func _initialize() -> void:
	# The tests keep modifying progress, so they must never run on a real save file.
	if not "--profile=uitest" in OS.get_cmdline_user_args():
		printerr("Thiếu -- --profile=uitest, dừng lại để không đụng vào file lưu thật.")
		quit(1)
		return
	DirAccess.remove_absolute(SAVE)
	_run()


func _test_bulk_sell(state: RefCounted) -> void:
	var bag: Array = state.bag.duplicate()
	var worn: Array = state.heroes.map(func(h: Dictionary) -> Dictionary: return h.equip)
	for hero: Dictionary in state.heroes:
		hero.equip = {"weapon": state.make_item("weapon", 4, 60), "armor": state.make_item("armor", 4, 60)}
	state.bag.clear()
	for i in 12:
		state.bag.append(state.make_item("weapon", i % 4, 5))
	state.bag.append(state.make_item("charm", 2, 60))
	state.changed.emit()
	await _frames(3)
	await _click("Bán nhiều")
	check(_named("sell_all").disabled and _named("merge_0") == null, "vào chế độ bán, chưa chọn gì thì chưa bán được")
	var grid: Node = main.ui.find_children("*", "GridContainer", true, false)[0]
	await _press(grid.get_child(3))
	check(_has_button("Bán 1 món") and state.bag.size() == 13, "bấm vào món thì chỉ đánh dấu, chưa bán")
	check(_has_text("Giá bán"), "rê chuột vẫn xem được chỉ số")
	await _press(_named("sell_rarity_0"))
	check(_has_button("Bán 4 món"), "chọn cả phẩm cấp Phàm")
	await _press(_named("sell_rarity_0"))
	check(_has_button("Bán 1 món"), "bấm lại thì bỏ chọn phẩm cấp đó")
	await _press(_named("sell_pick_all"))
	check(_has_button("Bán 12 món"), "chọn tất cả thì chừa món đội mặc vào mạnh hơn")
	check(main.ui._panel.size == Vector2(712, 276) and main.ui._panel.get_combined_minimum_size().x <= 712.0, "bảng bán vừa khung %s" % main.ui._panel.get_combined_minimum_size())
	grid = main.ui.find_children("*", "GridContainer", true, false)[0]
	await _press(grid.get_child(12))
	await _point(main.ui._bar)
	check(_has_button("Bán 13 món") and _has_text("Trong số đã chọn có 1 món"), "chọn tay món tốt thì có nhắc")
	await _press(grid_child(12))
	state.bag.remove_at(0)
	state.changed.emit()
	await _frames(3)
	check(_has_button("Bán 11 món"), "món bị ghép mất thì tự bỏ khỏi danh sách")
	# With a full spirit stone purse, selling adds nothing, so empty the purse before measuring.
	state.gold = 0.0
	var gold: float = state.gold
	await _press(_named("sell_all"))
	check(state.bag.size() == 1 and state.gold > gold and not main.ui._selling, "bán một lần hết các món đã chọn")
	await _click("Bán nhiều")
	await _press(_named("sell_pick_none") if not _named("sell_pick_none").disabled else _named("bulk"))
	check(not main.ui._selling and _named("merge_0") != null, "bấm Thôi bán thì về như cũ")
	for i in worn.size():
		state.heroes[i].equip = worn[i]
	state.bag.assign(bag)
	state.changed.emit()
	await _frames(3)


func grid_child(index: int) -> Control:
	return main.ui.find_children("*", "GridContainer", true, false)[0].get_child(index)


func _test_auto_merge(state: RefCounted) -> void:
	var bag: Array = state.bag.duplicate()
	state.bag.clear()
	for i in 3:
		state.bag.append({"slot": "weapon", "rarity": 0, "ilvl": 0, "affixes": [], "name": "Thử"})
	var worn: Array = state.heroes.map(func(h: Dictionary) -> Dictionary: return h.equip)
	for hero: Dictionary in state.heroes:
		hero.equip = {"weapon": state.make_item("weapon", 4, 60)}
	state.changed.emit()
	await _frames(3)
	await _point(_named("auto_merge_0"))
	check(main.ui._tip.visible and _has_text("Tự ghép Phàm: Đang tắt"), "rê vào icon phẩm cấp thì có giải thích")
	check(main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "khung giải thích nằm trong bảng")
	await _press(_named("auto_merge_0"))
	check(state.settings.auto_merge[0] and state.count_rarity(0) == 0 and state.count_rarity(1) == 1, "bấm icon thì bật tự ghép và ghép ngay")
	await _point(_named("auto_merge_0"))
	check(_has_text("Tự ghép Phàm: Đang bật"), "khung giải thích đổi theo")
	await _press(_named("auto_merge_0"))
	check(not state.settings.auto_merge[0], "bấm lần nữa thì tắt")
	check(main.ui._panel.size == Vector2(712, 276) and main.ui._panel.get_combined_minimum_size().x <= 712.0, "hàng ghép đồ vừa khung %s" % main.ui._panel.get_combined_minimum_size())
	for i in worn.size():
		state.heroes[i].equip = worn[i]
	state.bag.assign(bag)
	state.changed.emit()
	await _frames(3)


func _test_auto_sell(state: RefCounted) -> void:
	var bag: Array = state.bag.duplicate()
	var worn: Array = state.heroes.map(func(h: Dictionary) -> Dictionary: return h.equip)
	var depth: int = state.best_depth
	for hero: Dictionary in state.heroes:
		hero.equip = {}
		for slot: String in state.Data.SLOTS:
			hero.equip[slot] = state.make_item(slot, 4, state.Data.tier_level(11), 11)
	state.bag.clear()
	for i in 40:
		state.bag.append(state.make_item("armor", 0, state.Data.tier_level(i % 12), i % 12))
	state.best_depth = 1
	state.changed.emit()
	await _frames(3)
	check(_named("auto_sell_up").disabled and _named("auto_sell_down").disabled and _named("auto_sell_now") == null, "mới Bậc 1 thì chưa chọn được")
	state.best_depth = state.Data.depth(60, 1)
	state.changed.emit()
	await _frames(3)
	await _point(_named("auto_sell_down"))
	check(_has_text("Tự bán đồ: đang tắt"), "rê vào thì có giải thích")
	await _press(_named("auto_sell_down"))
	check(_named("auto_sell_value").text == "Bậc 12" and state.bag.size() == 40, "một lần bấm lùi là tới Bậc 12, chưa bán gì trong túi")
	await _point(_named("auto_sell_down"))
	check(_has_text("Đang tự bán đồ mới từ Bậc 11 trở xuống"), "giải thích nói rõ bán tới bậc nào")
	check(main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "khung giải thích nằm trong bảng")
	check(_has_button("Bán luôn 37 món"), "nút bán luôn đếm đúng số món")
	for code: String in ["EN", "VI"]:
		main.ui.set_language(code)
		await _frames(3)
		check(main.ui._panel.size == Vector2(712, 276) and main.ui._panel.get_combined_minimum_size().x <= 712.0 and main.ui._panel.get_combined_minimum_size().y <= 276.0, "%s: hàng tự bán vừa khung %s" % [code, main.ui._panel.get_combined_minimum_size()])
	await _press(_named("auto_sell_now"))
	check(state.bag.size() == 3 and _named("auto_sell_now") == null, "bấm thì chỉ còn đồ Bậc 12")
	await _press(_named("bulk"))
	check(_named("auto_sell_up") == null, "đang bán nhiều thì ẩn hàng tự bán")
	await _press(_named("bulk"))
	await _press(_named("auto_sell_up"))
	check(state.settings.auto_sell == 0 and _named("auto_sell_value").text == "Tắt", "bấm tiến thì về Tắt")
	for i in worn.size():
		state.heroes[i].equip = worn[i]
	state.bag.assign(bag)
	state.best_depth = depth
	state.changed.emit()
	await _frames(3)


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.add_child(main)
	await _frames(3)
	var state: RefCounted = main.state
	check(main.ui.size == Vector2(720, 440), "giao diện phủ kín cửa sổ %s" % main.ui.size)
	check(not _hot(Vector2(300, 100)), "vùng trống cho click xuyên")
	check(_hot(Vector2(300, 430)), "thanh dưới nhận chuột")

	await _click("Đội")
	check(_hot(Vector2(300, 100)), "bảng mở thì nhận chuột")
	state.gold = 1000.0
	await _frames(2)
	await _click("Luyện +1 · 25 linh thạch")
	check(int(state.heroes[0].train) == 1 and state.gold < 1000.0, "luyện hero")
	state.heroes[0].train = state.Data.MAX_TRAIN
	state.gold = INF
	state.changed.emit()
	await _frames(2)
	await _click("Luyện +%d · Tối đa" % state.Data.MAX_TRAIN)
	check(int(state.heroes[0].train) == state.Data.MAX_TRAIN and state.gold == state.Data.max_gold(), "luyện tới bậc cuối thì nút khóa lại")
	var ui: Script = main.ui.get_script()
	check(ui._num(1.234e17) == "123aa" and ui._num(1.23e16) == "12.3aa" and ui._num(1.234e5) == "123K", "số lớn giữ đủ đơn vị hai chữ: %s, %s" % [ui._num(1.234e17), ui._num(1.23e16)])
	state.heroes[0].train = 1
	state.gold = 0.0
	state.changed.emit()
	await _frames(2)
	var train_button: Button = main.ui.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.begins_with("Luyện +"))[0]
	await _point(train_button)
	check(main.ui._tip.visible and _has_text("Túi chứa được %s linh thạch" % state.Data.fmt(state.purse())) and _has_text("tối đa bậc %d" % state.Data.MAX_TRAIN), "rê chuột vào nút Luyện thấy mức tăng mỗi bậc và sức chứa của túi")
	check(main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "khung gợi ý của nút Luyện nằm trong bảng")
	check(main.ui._gold_label.text == "%s/%s" % [state.Data.fmt(state.gold), state.Data.fmt(state.purse())], "thanh dưới ghi linh thạch đang có trên sức chứa của túi: %s" % main.ui._gold_label.text)
	await _point(main.ui._bar)

	await _test_tree(state)
	await _test_trial(state)
	state.settings.auto_equip = false
	for i in 4:
		state.gain_item(state.make_item("weapon", 0, i))
	await _click("Túi đồ")
	await _point(_named("merge_0"))
	check(_has_text("Lúc này ghép được: 1 lần") and main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()) and _named("merge_1").disabled, "nút ghép nói luật và số lần ghép được")
	await _click("Phàm (1)")
	check(state.bag.size() == 2 and int(state.bag[1].rarity) == 1, "ghép 3 món")
	var grid: Node = main.ui.find_children("*", "GridContainer", true, false)[0]
	check(main.ui._panel.size == Vector2(712, 276), "bảng túi đồ vừa khung %s" % main.ui._panel.size)
	await _point(grid.get_child(1))
	check(_has_text("Bấm để ghim") and _has_text(_item_name(state.bag[1])), "rê chuột vào túi là thấy chỉ số")
	check(_has_text("Đang mặc") and _has_text("Sức mạnh"), "có bảng so sánh")
	check(main.ui.find_child("wear_1", true, false) == null, "chưa ghim thì chưa có nút mặc")
	await _press(grid.get_child(1))
	await _point(main.ui._bar)
	check(main.ui._shown == 1, "ghim rồi thì rời chuột vẫn còn")
	grid = main.ui.find_children("*", "GridContainer", true, false)[0]
	await _point(grid.get_child(0))
	check(main.ui._shown == 0, "rê sang món khác thì xem tạm món đó")
	await _point(main.ui._bar)
	check(main.ui._shown == 1, "rời ra thì về lại món đã ghim")
	var top_item: Dictionary = state.make_item("charm", 4, 40)
	top_item.affixes = [{"stat": "leech", "value": 3.0}, {"stat": "gold", "value": 12.0}, {"stat": "crit", "value": 6.0}, {"stat": "haste", "value": 7.0}]
	state.bag.append(top_item)
	state.changed.emit()
	await _frames(3)
	grid = main.ui.find_children("*", "GridContainer", true, false)[0]
	await _point(grid.get_child(2))
	check(_has_text("Hút máu") and main.ui._panel.size == Vector2(712, 276) and main.ui._panel.get_combined_minimum_size().x <= 712.0, "đồ nhiều dòng vẫn vừa khung %s" % main.ui._panel.size)
	state.bag.pop_back()
	state.changed.emit()
	await _frames(3)
	await _press(main.ui.find_child("wear_1", true, false))
	check(state.heroes[1].equip.size() == 1 and state.bag.size() == 1, "mặc đồ từ túi")
	await _click("Đội")
	var worn: Dictionary = state.heroes[1].equip.values()[0]
	for entry: Dictionary in main.ui._hover:
		if is_same(entry.get("item"), worn):
			await _point(entry.node)
			break
	check(main.ui._tip.visible and _has_text(_item_name(worn)), "rê chuột vào đồ đang mặc thì hiện khung thông tin")
	check(main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "khung thông tin nằm trong bảng")
	state.changed.emit()
	await _frames(3)
	check(main.ui._tip.visible, "bảng dựng lại thì khung vẫn còn")
	await _point(main.ui._bar)
	check(not main.ui._tip.visible, "rời chuột thì ẩn khung")
	check(main.ui._panel.size == Vector2(712, 276), "bảng Đội vừa khung %s" % main.ui._panel.size)
	await _test_gear(state)
	await _test_refine(state)
	await _test_innate(state)
	await _test_team(state)
	await _test_breakthrough(state)
	await _test_pen(state)
	await _click("Túi đồ")
	await _test_auto_merge(state)
	await _test_auto_sell(state)
	await _test_bulk_sell(state)
	await _click("Bán Phàm")
	check(state.bag.is_empty(), "bán đồ thô")

	state.best_depth = 5
	state.stage = 3
	await _click("Bản đồ")
	await _press(_named("scene_1"))
	check(state.night == 1 and state.stage == 1, "bấm cảnh trên bản đồ thì vào từ chặng 1")
	await _press(_named("scene_3"))
	check(state.night == 1 and _named("scene_3").disabled, "cảnh chưa mở thì không bấm được")
	check(_named("scene_10") != null and _named("scene_11") == null and _named("map_next").disabled, "một trang có đúng 10 cảnh")
	check(not _has_button("Trùm"), "không còn nút vào thẳng trùm")
	check(main.ui._panel.size == Vector2(560, 276), "bản đồ vừa khung %s" % main.ui._panel.size)
	await _click("Khi hết cảnh: Lên cảnh tiếp theo")
	check(state.settings.auto_advance == false, "chọn chơi lại cảnh")
	await _click("Lên cảnh 1-2")
	check(state.night == 2 and state.stage == 1 and state.settings.auto_advance, "nút lên cảnh bật lại tự lên cảnh")
	check(not main.ui._climb.visible, "hết lặp thì ẩn nút lên cảnh")
	state.best_depth = 67
	state.changed.emit()
	await _frames(3)
	await _press(_named("map_next"))
	check(_has_text("Màn 2 · Buổi tối") and _named("scene_11") != null and _named("scene_1") == null, "trang sau là màn 2")
	await _press(_named("scene_12"))
	check(state.night == 12 and state.stage == 1 and _has_text("Cảnh 2-2"), "đêm 12 cũ là cảnh 2-2")
	check(main.ui._panel.size == Vector2(560, 276), "trang 2 vừa khung %s" % main.ui._panel.size)
	state.best_depth = 105
	state.changed.emit()
	await _frames(3)
	await _press(_named("map_next"))
	check(_has_text("Màn 3 · Sa mạc") and _named("scene_21") != null and _has_text("Rìa Cát Bỏng") and _has_text("Long Huyệt Sa Hải") == false, "trang 3 là màn sa mạc với tên cảnh riêng")
	await _press(_named("scene_21"))
	await _frames(20)
	check(state.night == 21 and state.stage == 1 and _has_text("Cảnh 3-1"), "vào được cảnh 3-1 của sa mạc")
	check(main.ui._panel.size == Vector2(560, 276), "trang 3 vừa khung %s" % main.ui._panel.size)
	state.best_depth = 155
	state.changed.emit()
	await _frames(3)
	await _press(_named("map_next"))
	check(_has_text("Màn 4 · Đại dương") and _named("scene_31") != null and _has_text("Bãi Cạn San Hô") and _has_text("Huyền Quy Thâm Cung") == false, "trang 4 là màn đại dương với tên cảnh riêng")
	await _press(_named("scene_31"))
	await _frames(20)
	check(state.night == 31 and state.stage == 1 and _has_text("Cảnh 4-1"), "vào được cảnh 4-1 của đại dương")
	check(main.ui._panel.size == Vector2(560, 276), "trang 4 vừa khung %s" % main.ui._panel.size)
	state.best_depth = 205
	state.changed.emit()
	await _frames(3)
	await _press(_named("map_next"))
	check(_has_text("Màn 5 · Rừng già") and _named("scene_41") != null and _has_text("Bìa Rừng Sương Sớm") and _has_text("Thánh Địa Kiến Mộc") == false, "trang 5 là màn rừng già với tên cảnh riêng")
	await _press(_named("scene_41"))
	await _frames(20)
	check(state.night == 41 and state.stage == 1 and _has_text("Cảnh 5-1"), "vào được cảnh 5-1 của rừng già")
	check(main.ui._panel.size == Vector2(560, 276), "trang 5 vừa khung %s" % main.ui._panel.size)
	state.best_depth = 5
	state.go_to(2)
	await _test_tower(state)
	await _test_stele(state)
	await _test_language(state)
	# The battle keeps running while the UI is tested, so re-enter the scene from the start before any stage can be cleared.
	state.go_to(2)
	await _frames(2)
	# Keep the team walking forever, so no stage is cleared while clicking.
	main.sim.phase = main.sim.Phase.WALK
	main.sim.timer = 1000.0
	await _click("Cài đặt")
	await _click("x2")
	check(int(state.settings.speed) == 2, "bật tốc độ x2")
	var ranks: Array = state.heroes.map(func(h: Dictionary) -> int: return int(h.train))
	var purse: float = state.gold
	check(_named("auto_train").text == "Tự luyện nhân vật: Tắt", "Cài đặt có công tắc tự luyện, đang tắt")
	await _point(_named("auto_train"))
	check(main.ui._tip.visible and _has_text("người bậc thấp nhất") and main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "rê chuột vào thì có giải thích, nằm trong bảng")
	await _press(_named("auto_train"))
	check(state.settings.auto_train and _named("auto_train").text == "Tự luyện nhân vật: Bật", "bấm thì bật")
	state.gold = state.Data.train_cost(ranks.max() + 1) * 1.5
	main._process(0.01)
	check(state.heroes.map(func(h: Dictionary) -> int: return int(h.train)) != ranks, "đang bật thì game tự luyện")
	await _press(_named("auto_train"))
	check(not state.settings.auto_train, "bấm lần nữa thì tắt")
	for i in ranks.size():
		state.heroes[i].train = ranks[i]
	state.gold = purse
	state.changed.emit()
	await _frames(3)
	state.played = 59.0 * 60.0 + 58.5
	main._process(0.5)
	check(is_equal_approx(state.played, 3599.0), "thời gian chơi tính theo đồng hồ thật, x2 không chạy nhanh gấp đôi")
	main.ui._process(0.0)
	check(_named("played").text.strip_edges() == "Đã chơi 59 phút 59 giây", "Cài đặt hiện thời gian chơi thay cho số quái: %s" % _named("played").text)
	main._process(3600.0)
	main.ui._process(0.0)
	check(_named("played").text.strip_edges() == "Đã chơi 1 giờ 0 phút", "máy ngủ dậy không cộng cả tiếng, chữ tự đổi khi bảng đang mở: %s" % _named("played").text)
	check(main.ui.played_text(123456.0) == "Đã chơi 34 giờ 17 phút", "nhiều giờ")
	var before: float = main.sim.scroll
	main.sim.phase = 0
	main.sim.timer = 100.0
	main.sim.night_title = false
	main._process(0.1)
	check(is_equal_approx(main.sim.scroll - before, 70.0 * 0.2), "x2 chạy nhanh gấp đôi")
	main.sim.timer = 1000.0
	await _click("x1")
	check(int(state.settings.speed) == 1, "về tốc độ x1")
	await _click("Chơi lại từ đầu")
	check(state.best_depth == 5, "xoá tiến trình phải xác nhận (đang ở %d)" % state.best_depth)
	await _click("Bấm lần nữa")
	check(state.best_depth == 0 and state.stage == 1, "xoá tiến trình")
	await _click("Cài đặt")
	check(not _hot(Vector2(300, 100)), "đóng bảng thì click xuyên lại")
	await _click("Ẩn")
	check(not main.view.visible, "ẩn trận đánh")
	print("RESULT: ", "OK" if failures == 0 else "%d FAILED" % failures)
	DirAccess.remove_absolute(SAVE)
	quit(mini(failures, 1))


## Changes language with the Settings button, then goes through every page in both languages: no overflow, no
## leftover Vietnamese text.
func _test_language(state: RefCounted) -> void:
	var Loc: GDScript = main.ui.Loc
	var kept: Dictionary = {"best": state.best_depth, "bag": state.bag.duplicate(), "heroes": state.heroes.duplicate(true), "herbs": state.herbs.duplicate(true), "pills": state.pills.duplicate(), "recipes": state.recipes.duplicate(), "seeds": state.seeds.duplicate(), "cores": state.cores.duplicate(), "docked": state.settings.docked}
	state.stele = true
	for i in state.heroes.size():
		state.heroes[i].level = 149
		state.heroes[i].realm = 4
		state.heroes[i].train = 160
		for slot: String in ["weapon", "armor", "charm"]:
			state.heroes[i].equip[slot] = state.make_item(slot, 4, 34)
	state.heroes[state.team[1]].level = 150
	state.best_depth = 249
	state.bag.clear()
	for i in 12:
		state.bag.append(state.make_item(["weapon", "armor", "charm"][i % 3], 1 + i % 4, 29 + i * 5))
	state.herbs.assign([{"id": 0, "years": 90}, {"id": 0, "years": 9999}, {"id": 5, "years": 320}])
	state.pills.assign([2, 1, 1, 1, 1, 1, 0, 12])
	state.recipes.assign([true, true, false, true, true, true, true, true])
	state.seeds.fill(12)
	state.cores.fill(9)
	state.scrolls = 12
	state.settings.docked = false
	await _click("Cài đặt")
	check(_named("lang_EN") != null and _named("lang_VI").button_pressed, "Cài đặt có nút chọn ngôn ngữ, đang là tiếng Việt")
	for code: String in ["EN", "VI"]:
		await _press(_named("lang_%s" % code))
		check(Loc.lang == code and state.settings.lang == code and _named("lang_%s" % code).button_pressed, "chuyển sang %s" % code)
		check(main.ui._tab_buttons[1].text == ("Bag" if code == "EN" else "Túi đồ") and _has_text("Settings" if code == "EN" else "Cài đặt"), "nút ở thanh dưới và trang đang mở đổi chữ ngay")
		_check_page(code, "Cài đặt")
		main.ui.open_tab(0)
		await _frames(3)
		_check_page(code, "Đội")
		for hero in state.heroes.size():
			main.ui._tree = hero
			main.ui._skill_pick = main.ui.Data.HEROES[hero].id
			main.ui._skill_shown = main.ui.Data.HEROES[hero].id
			main.ui._dirty = true
			await _frames(2)
			for node: String in main.ui.Skills.nodes(main.ui.Data.HEROES[hero].id):
				main.ui._skill_pick = node
				main.ui._skill_shown = node
				main.ui._dirty = true
				await _frames(1)
				_check_page(code, "cây kỹ năng %s" % node, false)
		await _check_ultimates(state, code)
		main.ui._tree = -1
		main.ui._skill_pick = ""
		main.ui._skill_shown = ""
		main.ui._filling = 0
		main.ui._dirty = true
		await _frames(2)
		_check_page(code, "thay người")
		main.ui._filling = -1
		for slot: String in ["weapon", "armor", "charm"]:
			main.ui._open_gear(state.team[0], slot)
			await _frames(2)
			_check_page(code, "đổi %s" % slot)
			for choice: Node in main.ui.find_children("gear_*", "Button", true, false):
				# The text in an item slot is placed by hand, so check for ourselves that it doesn't overlap.
				var words: Array = choice.get_children().filter(func(node: Node) -> bool: return node is Label)
				for a in words.size():
					var inside := Rect2(Vector2.ZERO, choice.size).encloses(Rect2(words[a].position, words[a].get_combined_minimum_size()))
					for b in a:
						if not inside or Rect2(words[a].position, words[a].get_combined_minimum_size()).grow(-1.5).intersects(Rect2(words[b].position, words[b].get_combined_minimum_size()).grow(-1.5)):
							check(false, "%s: chữ trong ô đổi đồ đè nhau hoặc tràn: %s / %s" % [code, words[a].text, words[b].text])
		main.ui._open_gear(-1, "")
		main.ui._filling = 0
		main.ui._filling = -1
		for hero: int in [state.team[0], state.team[1]]:
			main.ui._breaking = hero
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "đột phá")
		for page in 4:
			main.ui._guide = page
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "hướng dẫn %d" % page)
		main.ui.open_tab(1)
		for pocket in 3:
			main.ui._pocket = pocket
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "ngăn túi %d" % pocket)
		for item: Dictionary in state.bag:
			main.ui._pocket = 0
			main.ui._picked = item
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "chọn đồ")
		for goods: Array in [[1, {"kind": "herb", "id": 0, "years": 9999}], [1, {"kind": "scroll", "id": 0}], [1, {"kind": "seed", "id": 7}], [1, {"kind": "seed", "id": 2}], [1, {"kind": "seed", "id": 9}], [1, {"kind": "seed", "id": 13}], [1, {"kind": "core", "id": 7}], [2, {"kind": "pill", "id": 5}], [1, {"kind": "core", "id": 3}], [1, {"kind": "core", "id": 0}], [2, {"kind": "pill", "id": 4}]]:
			main.ui._pocket = goods[0]
			main.ui._goods_pick = goods[1]
			main.ui._goods_shown = goods[1]
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "xem %s" % goods[1].kind)
		main.ui._pocket = 0
		main.ui._set_selling(true)
		main.ui._dirty = true
		await _frames(2)
		_check_page(code, "bán nhiều")
		main.ui._set_selling(false)
		main.ui.open_tab(2)
		for page: bool in [false, true]:
			main.ui._cave = main.ui.Cave.ALCHEMY if page else main.ui.Cave.GARDEN
			for pill in main.ui.Alchemy.PILLS.size() if page else 1:
				main.ui._pill = pill
				main.ui._dirty = true
				await _frames(2)
				_check_page(code, "Luyện Đan %d" % pill if page else "Dược Viên")
		main.ui._cave = main.ui.Cave.GARDEN
		for level in range(1, main.ui.Alchemy.FIELD_MAX + 1):
			state.field_level = level
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "Linh Điền cấp %d" % level)
		state.field_level = 1
		main.ui._pill = 0
		await _check_pen_words(code, state)
		main.ui._cave = main.ui.Cave.GARDEN
		main.ui.open_tab(3)
		var reached: int = state.best_depth
		state.best_depth = maxi(reached, main.ui.Data.depth(main.ui.Data.LAST_NIGHT, 1))
		for chapter in main.ui.Data.LAST_CHAPTER:
			main.ui._view_chapter = chapter + 1
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "bản đồ màn %d" % (chapter + 1))
			_check_map(code)
			await _check_boss_notes(code, chapter)
		state.best_depth = reached
		main.ui._map_secret = true
		for secret in main.ui.Alchemy.SECRETS.size():
			main.ui._view_secret = secret
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "bí cảnh %d" % secret)
			_check_map(code)
		await _check_tower_words(state, code)
		await _check_stele(state, code)
		main.ui.open_tab(4)
		await _frames(3)
	check(Loc.lang == "VI", "về lại tiếng Việt")
	# Floating freely, Settings gets an extra button to return to the taskbar, which is when this panel is tallest.
	state.settings.docked = false
	main.ui.open_tab(4)
	await _frames(1)
	main.ui.open_tab(4)
	await _frames(3)
	var need: Vector2 = main.ui._panel.get_combined_minimum_size()
	# A machine with two screens gets one more button, about 30 tall.
	check(_named("sfx_50") != null and need.x <= 560.0 and need.y + 30.0 <= 276.0, "Cài đặt đủ hai hàng âm lượng, vẫn vừa khung %s" % need)
	main.ui.open_tab(4)
	state.stele = false
	state.best_depth = kept.best
	state.scrolls = 0
	state.settings.docked = kept.docked
	for key: String in ["bag", "herbs", "pills", "recipes", "seeds", "cores"]:
		state.get(key).assign(kept[key])
	for i in state.heroes.size():
		state.heroes[i] = kept.heroes[i]
	state.changed.emit()
	await _frames(3)


## Every state of the Ultimate slot: still a mystery, locked, missing requirements, trial in progress, in enlightenment, learned.
func _check_ultimates(state: RefCounted, code: String) -> void:
	var Legacy: GDScript = main.ui.Legacy
	for hero in state.heroes.size():
		var who: Dictionary = state.heroes[hero]
		var kept: Dictionary = who.duplicate(true)
		for ult: Dictionary in Legacy.ULTIMATES[main.ui.Data.HEROES[hero].id]:
			var looks: Array = [
				{"realm": 4}, {"realm": 5},
				{"realm": 5, "trial": {"id": ult.id, "step": 2, "wit": 4, "boon": "", "tries": 0}},
				{"realm": 5, "insight": {"id": ult.id, "until": Time.get_unix_time_from_system() + 900.0}},
				{"realm": 5, "insight": {"id": "khac", "until": Time.get_unix_time_from_system() + 900.0}},
				{"realm": 5, "ults": {ult.id: 1}}, {"realm": 7, "ults": {ult.id: 2}, "ult": ult.id}, {"realm": 8, "ults": {ult.id: 4}, "ult": ult.id}]
			for look: Dictionary in looks:
				who.merge(look, true)
				main.ui._tree = hero
				main.ui._skill_pick = ult.id
				main.ui._skill_shown = ult.id
				main.ui._dirty = true
				await _frames(2)
				_check_page(code, "tuyệt kỹ %s %s" % [ult.id, look], false)
				if look.realm == 4:
					check(not _has_text(main.ui.Loc.t(ult.name)), "chưa tới Luyện Hư thì không lộ tên %s" % ult.id)
				if look.has("ult"):
					main.ui._tree = -1
					main.ui._dirty = true
					await _frames(2)
					_check_page(code, "Đội có tuyệt kỹ", false)
				who.merge(kept, true)


## The Stele page: every rank at every level fits the frame.
func _check_stele(state: RefCounted, code: String) -> void:
	main.ui._open_stele()
	for level in 3:
		state.relics = {}
		for relic: Dictionary in main.ui.Relics.RELICS:
			if level > 0 and not relic.has("sealed"):
				state.relics[relic.id] = {"level": level, "by": "trieu" if level == 2 else ""}
		for index in 12:
			main.ui._relic_pick = index
			main.ui._dirty = true
			await _frames(2)
			_check_page(code, "Thiên Bia hạng %d mức %d" % [index + 1, level], false)
	state.relics = {}
	state.stele_news = {}


## The stele has just descended: there is a reminder button and a notification dot; once opened each cell is
## clickable, with all three levels.
func _test_stele(state: RefCounted) -> void:
	var kept: Dictionary = {"best": state.best_depth, "heroes": state.heroes.duplicate(true)}
	for hero: Dictionary in state.heroes:
		hero.level = 95
		hero.realm = 3
	if main.ui._panel.visible:
		main.ui.open_tab(main.ui.tab)
	main.ui.open_tab(3)
	await _frames(3)
	check(_named("map_stele") == null and main.ui._panel.size.x == 560.0, "bia chưa giáng thế thì Bản đồ không có trang này")
	main.ui.open_tab(3)
	await _frames(2)
	state.best_depth = 100
	state.raise_stele()
	# While the scene name is showing the reminder button is temporarily hidden, so let that part pass.
	main.sim.night_title = false
	await _frames(3)
	check(_named("quest").visible and _has_button("Thiên Bia hiện chữ mới"), "bia vừa hiện thì có nút nhắc")
	await _press(_named("quest"))
	check(main.ui.tab == 3 and main.ui._on_stele() and _fits() and state.stele_news.is_empty() and not _named("quest").visible, "bấm nút nhắc thì mở thẳng trang bia, hết nhắc")
	check(_named("map_stele").button_pressed and not _named("map_main").button_pressed and not _named("map_secret").button_pressed, "chỉ nút Thiên Bia sáng")
	check(_has_text("Đã tìm 0/9 · 3 hạng phong ấn") and _has_text("Hạng 12") and _has_text("Chưa có manh mối") and not _has_text("Lậu"), "lúc đầu hạng 12 còn mờ, chưa lộ tên")
	await _press(_named("relic_1"))
	check(_has_text("Phong ấn") and _has_text("Chưa xuất thế") and _named("relic_1").button_pressed, "bấm hạng 1 thấy phong ấn")
	state.best_depth = 110
	state._reveal_clues()
	state.changed.emit()
	await _frames(3)
	check(_has_text("Có manh mối") and _has_text("Hoang Mạc Lưu Sa") and _has_text("Vọng Nhật Sa") and not _has_text("Lậu") and _named("relic_12").button_pressed and _fits(), "đang mở bia mà có manh mối thì chuyển sang món đó")
	state.settings.auto_equip = false
	state.gain_loot({"kind": "relic", "relic": "salau"})
	await _frames(3)
	check(main.ui._relic_fresh == {11: 1}, "hình rõ dần từ mức manh mối: %s" % main.ui._relic_fresh)
	check(_has_text("Vọng Nhật Sa Lậu") and _has_text("Sa Trùng Mẫu, cảnh 3-5") and _has_text("mọi kỹ năng của cả đội") and _has_text("Chủ động") and _has_text("chưa ai mang") and _has_text("Đã tìm 1/9") and _fits(), "tìm thấy thì đọc được đủ, thấy công dụng và chưa ai mang")
	await _press(_named("carry_1"))
	check(state.heroes[1].relic == "salau" and _named("carry_1").button_pressed and not _has_text("chưa ai mang") and _fits(), "bấm vào Lăng Vi thì giao pháp bảo")
	check(_has_text("từ cảnh sau"), "vừa giao thì báo từ cảnh sau mới có hiệu lực")
	await _press(_named("carry_3"))
	check(state.heroes[3].relic == "salau" and state.heroes[1].relic == "", "bấm người đang nghỉ thì chuyển sang người đó")
	await _press(_named("carry_3"))
	check(state.heroes[3].relic == "" and _has_text("chưa ai mang"), "bấm lại thì bỏ ra")
	await _press(_named("carry_0"))
	main.ui.open_tab(0)
	await _frames(3)
	check(_named("relic_of_0") != null and _fits(), "thẻ nhân vật có ô pháp bảo, trang Đội vẫn vừa khung")
	await _point(_named("relic_of_0"))
	check(main.ui._tip.visible and _has_text("Vọng Nhật Sa Lậu") and _has_text("Bấm để đổi ở Thiên Bia"), "rê chuột vào ô thấy công dụng")
	await _test_dock(state)
	await _frames(3)
	await _press(_named("relic_of_%d" % state.team.filter(func(i: int) -> bool: return i != 0)[0]))
	check(main.ui._on_stele(), "bấm ô trống thì mở Thiên Bia")
	await _point(_named("relic_12"))
	check(main.ui._tip.visible and main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "rê chuột vào ô trên bia thì hiện tên, nằm trong bảng")
	await _press(_named("map_main"))
	check(main.ui._panel.size.x == 560.0 and _named("map_stele") != null and _named("scene_1") != null, "về lại bản đồ thường thì bảng thu lại")
	await _press(_named("map_secret"))
	check(main.ui._map_secret and not main.ui._on_stele(), "sang bí cảnh vẫn như cũ")
	await _press(_named("map_stele"))
	check(main.ui._on_stele() and _fits(), "từ bí cảnh sang bia")
	state.stele = false
	state.relics = {}
	state.stele_news = {}
	state.changed.emit()
	await _frames(3)
	check(_named("map_stele") == null and main.ui._panel.size.x == 560.0, "chơi lại từ đầu khi đang mở bia thì về bản đồ")
	main.ui.open_tab(3)
	state.best_depth = kept.best
	state.heroes.assign(kept.heroes)
	state.changed.emit()
	await _frames(2)


## Treasure slots at the bottom-left of the battle: an active item can be pressed once and then goes dark, a
## passive one is view only.
func _test_dock(state: RefCounted) -> void:
	var sim: RefCounted = main.sim
	var mates: Array = state.team.filter(func(i: int) -> bool: return i != 0)
	state.find_relic("hatvi")
	state.carry_relic(mates[0], "hatvi")
	state.stage = 1
	# Stand still mid-battle with one enemy in front, so nothing changes by itself during the test.
	sim.restart_stage()
	sim.night_title = false
	sim.phase = sim.Phase.FIGHT
	var foe: RefCounted = sim._enemy({"kind": "slime", "rank": 0})
	foe.x = 450.0
	foe.max_hp = 1e30
	foe.hp = 1e30
	foe.atk = 0.0
	sim.enemies.assign([foe])
	await _frames(3)
	var mine: Button = _named("dock_0")
	var other: Button = _named("dock_%d" % mates[0])
	check(mine != null and other != null and main.ui._dock.visible, "hai người mang pháp bảo thì có hai ô")
	var strip := Rect2(0, main.ui.bar_top() - 128.0, 720, 128)
	check(strip.encloses(mine.get_global_rect()) and strip.encloses(other.get_global_rect()) and not mine.get_global_rect().intersects(other.get_global_rect()) and mine.get_global_rect().end.x < 40.0, "các ô nằm ở góc trái, trong dải trận đánh")
	# With all three slots the stack is tallest, and still must not touch the reminder button at the top-left.
	var third: int = mates[1]
	state.find_relic("tramsa")
	state.carry_relic(third, "tramsa")
	await _frames(3)
	check(_named("dock_%d" % third) == null, "giao pháp bảo giữa trận thì chưa có ô, chờ cảnh sau")
	sim._sync_relics()
	state.stele_news = {"": 0}
	await _frames(3)
	var slots: Array = main.ui._dock.get_children().filter(func(node: Node) -> bool: return node is Button)
	check(slots.size() == 3 and _named("quest").visible and slots.all(func(slot: Button) -> bool: return strip.encloses(slot.get_global_rect()) and not slot.get_global_rect().intersects(_named("quest").get_global_rect())), "ba ô không chạm nút nhắc việc: %s, %s" % [slots.map(func(slot: Button) -> Rect2: return slot.get_global_rect()), _named("quest").get_global_rect()])
	state.stele_news = {}
	state.carry_relic(third, "")
	await _point(_named("dock_%d" % third))
	check(_has_text("Cảnh sau: không mang"), "vừa bỏ ra thì ô còn đó, báo cảnh sau không mang nữa")
	sim._sync_relics()
	state.relics.erase("tramsa")
	await _frames(3)
	mine = _named("dock_0")
	other = _named("dock_%d" % mates[0])
	check(not mine.disabled and other.disabled, "chỉ món chủ động bấm được")
	await _point(other)
	check(main.ui._dock_tip.visible and _has_text("Hạt Vĩ Trâm") and _has_text("Bị động · tự có tác dụng") and strip.encloses(main.ui._dock_tip.get_global_rect()), "rê vào món bị động vẫn thấy thông tin")
	await _press(other)
	check(sim._spent_relics.is_empty(), "bấm món bị động thì không có gì xảy ra")
	await _point(mine)
	check(main.ui._dock_tip.visible and _has_text("Chủ động · bấm để dùng") and _has_text("Mỗi cảnh bấm được một lần") and strip.encloses(main.ui._dock_tip.get_global_rect()), "rê vào món chủ động thấy công dụng: %s" % main.ui._dock_tip.get_global_rect())
	await _press(mine)
	check(root.gui_get_focus_owner() == null, "bấm nút xong không giữ focus bàn phím")
	check(sim._spent_relics == ["salau"] and mine.disabled and mine.get_child(0).modulate.v < 0.5, "bấm thì dùng, ô tối đi")
	await _point(mine)
	check(_has_text("Đã dùng · sang cảnh sau"), "rê vào ô đã dùng thấy bao giờ dùng lại được")
	await _press(mine)
	check(sim._spent_relics == ["salau"], "không bấm lại được")
	# Keys 1 2 3 press the slots from the top.
	slots = main.ui._dock.get_children().filter(func(node: Node) -> bool: return node is Button)
	check(slots[0].position.y < slots[1].position.y and slots.map(func(slot: Button) -> String: return slot.get_node("key").text) == ["1", "2"], "số trên ô đếm từ trên xuống")
	var active: int = slots.find(mine)
	sim._spent_relics.clear()
	await _key([KEY_1, KEY_2][1 - active])
	await _key(KEY_3)
	check(sim._spent_relics.is_empty(), "phím của món bị động hay ô trống thì không có gì xảy ra")
	await _key([KEY_1, KEY_2][active], true)
	check(sim._spent_relics.is_empty(), "Ctrl + số thì không tính")
	await _key([KEY_1, KEY_2][active])
	check(sim._spent_relics == ["salau"] and mine.disabled, "bấm phím số thì dùng pháp bảo của ô đó")
	await _key([KEY_1, KEY_2][active])
	check(sim._spent_relics == ["salau"], "bấm phím lần nữa thì không dùng lại được")
	sim._spent_relics.clear()
	await _key([KEY_KP_1, KEY_KP_2][active])
	check(sim._spent_relics == ["salau"], "phím số bên phải bàn phím cũng được")
	sim._spent_relics.clear()
	state.settings.collapsed = true
	await _frames(2)
	check(not main.ui._dock.visible, "ẩn trận đánh thì ẩn các ô")
	await _key([KEY_1, KEY_2][active])
	check(sim._spent_relics.is_empty(), "ẩn các ô thì phím cũng không có tác dụng")
	state.settings.collapsed = false
	await _point(main.ui._bar)
	check(not main.ui._dock_tip.visible, "rời chuột thì ẩn khung thông tin")
	sim.restart_stage()
	await _frames(2)
	check(not main.ui._dock.visible, "lúc hiện tên cảnh thì tạm ẩn")
	state.carry_relic(mates[0], "")
	state.relics.erase("hatvi")


## Tie Gu's skill tree: the Blood Fury slot is the talent, readable as soon as the tree opens, and every move that
## uses it mentions it again.
func _test_innate(state: RefCounted) -> void:
	var Loc: GDScript = main.ui.Loc
	var level: int = state.heroes[5].level
	state.heroes[5].level = 100
	if main.ui.tab != 0:
		main.ui.open_tab(0)
	for code: String in ["EN", "VI"]:
		Loc.use(code)
		main.ui._open_tree(5, "")
		state.changed.emit()
		await _frames(3)
		check(_named("skill_innate") != null and _named("skill_plus") == null and _has_text(Loc.t("SKILL_QUYEN_BLOOD_NAME")) and _has_text("60%") and _fits(), "mở cây của Thiết Cốt thì đọc Huyết Khí trước, không có nút cộng điểm (%s) %s" % [code, main.ui._panel.get_combined_minimum_size()])
		for id: String in main.ui.Skills.nodes("quyen"):
			main.ui._skill_pick = id
			main.ui._skill_shown = id
			state.changed.emit()
			await _frames(1)
			var uses: bool = Loc.t(main.ui.Skills.node(id).desc).contains(Loc.t("SKILL_QUYEN_BLOOD_NAME"))
			check(_fits() and _has_text(Loc.t("SKILL_QUYEN_BLOOD_BRIEF").get_slice("{", 0)) == uses, "%s vừa khung, %s Huyết Khí (%s)" % [id, "có nhắc lại" if uses else "không nhắc", code])
	main.ui._skill_pick = "quyen_liet"
	main.ui._skill_shown = "quyen_liet"
	state.changed.emit()
	await _frames(3)
	check(_has_text("Tự sử dụng") and _named("equip_0") == null and _named("skill_plus") != null, "chiêu tự sử dụng thì không có nút mang theo, vẫn cộng điểm được")
	await _press(_named("skill_innate"))
	check(main.ui._skill_pick == "innate" and _named("skill_plus") == null, "bấm ô Huyết Khí thì đọc lại")
	main.ui._open_tree(0, "")
	await _frames(3)
	check(_named("skill_innate") == null and main.ui._skill_pick == "thuan", "người khác không có ô thiên phú")
	main.ui._close_tree()
	# Tie Gu's card has the Blood Fury bar instead of the two skill slots.
	var team: Array = state.team.duplicate()
	state.team.assign([5, 1, 2])
	state.changed.emit()
	await _frames(3)
	check(_named("blood_5") != null and _named("blood_1") == null and _fits(), "thẻ của Thiết Cốt có thanh Huyết Khí, vẫn vừa khung")
	await _point(_named("blood_5"))
	check(main.ui._tip.visible and _has_text("Không cần chọn chiêu mang theo"), "rê vào thì nói vì sao không có ô kỹ năng")
	await _press(_named("blood_5"))
	check(main.ui._tree == 5 and main.ui._skill_pick == "innate", "bấm thì mở phần giải thích")
	main.ui._close_tree()
	state.team.assign(team)
	state.heroes[5].level = level
	state.changed.emit()
	await _frames(3)


## The Refine section of the gear swap page, the level shown on item slots, the Refined Iron count and the auto-refine switch.
func _test_refine(state: RefCounted) -> void:
	var Data: GDScript = main.ui.Data
	var kept: Array = [state.heroes[0].equip.duplicate(), state.bag.duplicate(), state.best_depth, state.irons.duplicate(), state.settings.auto_refine]
	var worn: Dictionary = state.make_item("weapon", 4, Data.tier_level(11, 2), 11)
	state.heroes[0].equip = {"weapon": worn}
	state.bag.clear()
	state.bag.append(state.make_item("weapon", 3, Data.tier_level(11), 11))
	state.settings.auto_refine = false
	state.best_depth = Data.depth(59, 1)
	state.irons.fill(0)
	state.irons[11] = 9
	if main.ui.tab != 0:
		main.ui.open_tab(0)
	state.changed.emit()
	await _frames(3)
	check(_named("irons") != null and _has_text("Bậc 12") and _named("auto_refine").text == "Tự tôi luyện: Tắt" and _fits(), "trang Đội có số Tinh Thiết và công tắc, vẫn vừa khung")
	check(_named("gear_0_weapon").get_node("plus").text == "+2", "ô đồ ghi mức tôi luyện")
	await _press(_named("gear_0_weapon"))
	check(_has_text("Tôi lên +3 ·") and _has_text("nhận +2") and _fits(), "trang đổi đồ có nút Tôi luyện, đồ Thiên nhiều dòng nhất vẫn vừa khung: %s" % main.ui._panel.get_combined_minimum_size())
	await _press(_named("refine"))
	check(Data.plus_of(worn) == 3 and state.irons[11] == 5, "bấm thì lên +3, tốn 4 viên")
	await _press(_named("refine"))
	check(Data.plus_of(worn) == 4 and state.irons[11] == 0 and _named("refine").disabled and _has_text("Mở cảnh 6-10 để tôi lên +5"), "tới mức của cảnh thì nút nói phải mở cảnh nào")
	await _press(_named("refine"))
	check(Data.plus_of(worn) == 4, "nút đã khóa thì bấm không có gì")
	state.best_depth = Data.depth(60, 1)
	state.irons[11] = 2
	state.changed.emit()
	await _frames(3)
	check(_named("refine").disabled and _has_text("Tôi lên +5 · còn thiếu") and _fits(), "thiếu Tinh Thiết thì nói còn thiếu bao nhiêu")
	await _press(_named("gear_0"))
	check(int(state.heroes[0].equip.weapon.rarity) == 3 and Data.plus_of(state.heroes[0].equip.weapon) == 4 and Data.plus_of(worn) == 0 and state.irons[11] == 2, "đổi món cùng bậc thì mức chuyển theo, không tốn gì")
	await _press(_named("gear_0"))
	check(is_same(state.heroes[0].equip.weapon, worn) and Data.plus_of(worn) == 4, "bấm lại món cũ thì về như trước")
	await _press(_named("gear_back"))
	state.irons[11] = 6
	await _press(_named("auto_refine"))
	check(state.settings.auto_refine and Data.plus_of(worn) == 5 and state.irons[11] == 0, "bật tự tôi luyện thì dùng ngay")
	state.heroes[0].equip = kept[0]
	state.bag.assign(kept[1])
	state.best_depth = kept[2]
	state.irons.assign(kept[3])
	state.settings.auto_refine = kept[4]
	state.changed.emit()
	await _frames(3)


## Clicking an equipment slot on the card opens the gear swap page instead of unequipping right away.
func _test_gear(state: RefCounted) -> void:
	var kept: Array = [state.heroes[0].equip.duplicate(), state.bag.duplicate()]
	var worn: Dictionary = state.make_item("weapon", 2, 20)
	state.heroes[0].equip = {"weapon": worn}
	state.bag.clear()
	for i in 10:
		state.bag.append(state.make_item("weapon", i % 4, 14 + i))
	state.bag.append(state.make_item("armor", 3, 30))
	state.changed.emit()
	await _frames(3)
	await _press(_named("gear_0_weapon"))
	check(is_same(state.heroes[0].equip.get("weapon"), worn) and state.bag.size() == 11, "bấm vào ô trang bị không tháo món đang mặc")
	check(_named("gear_remove") != null and _has_text("Pháp khí · Bàn Thạch") and _has_text("Đang mặc") and _fits(), "mà mở trang đổi đồ")
	check(_named("gear_grid").get_child_count() == 8 and _has_text("Còn 2 món yếu hơn"), "hiện tám món cùng loại mạnh nhất, báo số còn lại")
	var best: Dictionary = state.bag[state.choices_for(0, "weapon")[0].index]
	await _point(_named("gear_0"))
	check(main.ui._tip.visible and _has_text("Bấm để mặc") and main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "rê vào thấy chỉ số của món đó")
	await _press(_named("gear_0"))
	check(is_same(state.heroes[0].equip.weapon, best) and state.bag.any(func(item: Dictionary) -> bool: return is_same(item, worn)) and state.bag.size() == 11, "bấm thì mặc món đó, món cũ vào túi")
	check(_named("gear_remove") != null, "vẫn ở trang này để đổi lại nếu nhầm")
	await _press(_named("gear_remove"))
	check(not state.heroes[0].equip.has("weapon") and state.bag.size() == 12 and _named("gear_remove") == null and _fits(), "chỉ nút Tháo ra mới tháo")
	await _press(_named("gear_back"))
	check(_named("gear_0_weapon") != null and _named("gear_grid") == null, "quay lại trang Đội")
	await _press(_named("gear_0_charm"))
	check(_named("gear_grid") == null and _has_text("Trong túi không có món nào") and _fits(), "ô trống cũng mở được, chưa có món nào thì báo")
	await _press(_named("gear_back"))
	await _press(_named("gear_0_weapon"))
	check(_named("gear_grid").get_child_count() == 8, "ô trống có món hợp thì chọn mặc luôn")
	while state.bag.size() < 40:
		state.bag.append(state.make_item("armor", 0, 1))
	await _press(_named("gear_0"))
	await _frames(2)
	state.bag.append(state.make_item("armor", 0, 1))
	state.changed.emit()
	await _frames(3)
	check(_named("gear_remove").disabled and _has_button("Túi đầy"), "túi đầy thì nút tháo tắt và nói lý do")
	await _press(_named("gear_back"))
	state.heroes[0].equip = kept[0]
	state.bag.assign(kept[1])
	state.changed.emit()
	await _frames(3)


## Enters the Grounds of Inheritance from the skill tree, choosing doors and answers with the buttons on the battle strip.
func _test_trial(state: RefCounted) -> void:
	var before: Dictionary = state.heroes[1].duplicate(true)
	var hero: Dictionary = state.heroes[1]
	hero.level = 155
	hero.realm = 5
	for id: String in ["kiem_khoai", "kiem_phan", "kiem_tran", "kiem_quy", "kiem_ha", "kiem_tan"]:
		state.learn(1, id, 99)
	state.scrolls = 2
	main.ui.open_tab(-1)
	main.ui.open_tab(0)
	await _frames(3)
	await _press(_named("tree_1"))
	await _press(_named("ultimate_kiem_vuc"))
	check(_fits() and _named("ult_enter").disabled and _has_text("Tàn Quyển: 2/3"), "thiếu Tàn Quyển thì nút vào còn khóa")
	state.scrolls = 3
	state.changed.emit()
	await _frames(3)
	await _press(_named("ult_enter"))
	check(state.trial_hero == 1 and state.scrolls == 0 and not main.ui._panel.visible, "vào truyền thừa thì đóng bảng để thấy trận đánh")
	for i in 30 * 5:
		if main.sim.phase != main.sim.Phase.CHOICE:
			main.sim.step(1.0 / 30.0)
	await _frames(3)
	var buttons: Array = main.ui._choices.get_children()
	check(buttons.size() == main.sim.choices.size() and buttons.size() >= 2, "mỗi cửa có một nút")
	for i in buttons.size():
		var door: Dictionary = main.ui.Legacy.DOORS[main.sim.choices[i].door]
		check(buttons[i].text.begins_with(main.ui.Loc.t(door.name)) and absf(buttons[i].get_global_rect().get_center().x - main.sim.choice_x(i)) < 2.0, "nút nằm đúng cửa của nó")
		check(i == 0 or buttons[i].position.x >= buttons[i - 1].position.x + buttons[i - 1].size.x, "các cửa không đè nhau")
	var foe := -1
	for i in main.sim.choices.size():
		if main.sim.choices[i].door == "foe":
			foe = i
	await _press(buttons[foe])
	check(main.sim.phase == main.sim.Phase.FIGHT and not main.sim.enemies.is_empty() and not main.ui._choices.visible, "bấm cửa Yêu Khí thì đánh quái")
	state.pass_trial(5, "")
	main.sim.restart_stage()
	for i in 30 * 5:
		if main.sim.phase != main.sim.Phase.CHOICE:
			main.sim.step(1.0 / 30.0)
	await _frames(3)
	check(main.ui._choices.get_child_count() == 3, "tàn hồn hỏi, có ba câu trả lời")
	for code: String in main.ui.Loc.languages():
		main.ui.Loc.use(code)
		for master: Dictionary in main.ui.Legacy.MASTERS.values():
			for ask: Dictionary in master.asks:
				main.sim.question = ask.ask
				for i in 3:
					main.sim.choices[i].text = ask.answers[i]
				main.ui._clear(main.ui._choices)
				await _frames(2)
				for button: Button in main.ui._choices.get_children():
					check(button.size.x <= 318.0, "%s: câu trả lời vừa nút: %s (%.0f)" % [code, button.text, button.size.x])
				var wide: float = main.view._font.get_string_size(main.ui.Loc.t(ask.ask) + " (25)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				check(wide < 460.0, "%s: câu hỏi vừa dải trận đánh (%.0f)" % [code, wide])
	main.ui.Loc.use("VI")
	await _press(main.ui._choices.get_child(0))
	check(hero.trial.boon == "guard" and int(hero.trial.step) == 3, "chọn câu đầu thì được phúc lành phòng thủ")
	check(main.ui._climb.visible and main.ui._climb.text == "Rời đi", "có nút rời truyền thừa")
	await _press(main.ui._climb)
	check(state.trial_hero == -1 and int(hero.trial.step) == 3, "rời ra thì ải đang dở vẫn còn")
	state.heroes[1] = before
	state.scrolls = 0
	state.changed.emit()
	main.ui.open_tab(-1)
	main.ui.open_tab(0)
	await _frames(3)


## The open page fits inside the panel; the English version shows no leftover Vietnamese text or Text_ID.
func _check_page(code: String, page: String, talk := true) -> void:
	var need: Vector2 = main.ui._panel.get_combined_minimum_size()
	var room := Vector2(712 if main.ui.tab <= 2 or main.ui._on_stele() else 560, 276)
	var fits := need.x <= room.x and need.y <= room.y
	if talk or not fits:
		check(fits, "%s: trang %s vừa khung, cần %s" % [code, page, need])
	var viet := RegEx.create_from_string("[ăâđêôơưĂÂĐÊÔƠƯà-ãè-ìò-õùúýạ-ỹ]|[A-Z]{2,}_[A-Z0-9_]+")
	for node: Control in main.ui.find_children("*", "Label", true, false) + main.ui.find_children("*", "Button", true, false):
		if code == "EN" and node.is_visible_in_tree() and node.name != "lang_VI" and node != main.ui._notice_label and viet.search(node.text) != null:
			check(false, "EN: trang %s còn chữ lạ: %s" % [page, node.text])
	# A label allowed to truncate text must still have room for the whole sentence.
	for label: Label in main.ui._panel.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and (label.clip_text or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING) and label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var wide := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			if wide > label.size.x + 1.0:
				check(false, "%s: trang %s cắt mất chữ: %s (%.0f > %.0f)" % [code, page, label.text, wide, label.size.x])
	for spot: Dictionary in main.ui._hover:
		for line: Array in spot.get("tip", []):
			if code == "EN" and viet.search(str(line[0])) != null:
				check(false, "EN: chú thích ở trang %s còn chữ lạ: %s" % [page, line[0]])


## The tower page closed, open and while climbing, in every land.
func _check_tower_words(state: RefCounted, code: String) -> void:
	var depth: int = state.best_depth
	main.ui._map_tower = true
	for open: bool in [false, true]:
		state.best_depth = 300 if open else 260
		for land in 6 if open else 1:
			state.tower_best = 300 + land * 10
			for page in 3 if open else 1:
				main.ui._view_floor = 301 + land * 10 - (5 if page == 1 else 0)
				state.tower = 304 + land * 10 if page == 2 else 0
				main.ui._dirty = true
				await _frames(2)
				_check_page(code, "tháp vùng %d kiểu %d" % [land, page])
	state.tower = 0
	state.tower_best = 0
	state.tower_seen = false
	state.best_depth = depth
	main.ui._map_tower = false


## Opens the tower from the reminder, enters, climbs a floor and leaves, all by clicking.
func _test_tower(state: RefCounted) -> void:
	var kept := {"depth": state.best_depth, "night": state.night, "stage": state.stage, "stele": state.stele, "news": state.stele_news.duplicate()}
	if main.ui.tab != 3:
		main.ui.open_tab(3)
	state.stele_news.clear()
	state.best_depth = 100
	state.changed.emit()
	await _frames(3)
	check(_named("map_tower") == null, "chưa tới màn 6 thì chưa thấy nút Tháp")
	state.best_depth = 260
	state.changed.emit()
	await _frames(3)
	await _press(_named("map_tower"))
	check(_named("tower_enter").disabled and _has_text("Hạ Viêm Ngục Hỏa Long"), "tới màn 6 thì xem được nhưng chưa vào được")
	main.ui.open_tab(3)
	state.best_depth = 300
	state.changed.emit()
	await _frames(3)
	check(main.ui.state.tower_open() and not state.tower_seen, "phá đảo thì tháp mở")
	main.ui._quest.pressed.emit()
	await _frames(3)
	check(main.ui._map_tower and state.tower_seen and _named("map_tower").button_pressed and not _named("map_main").button_pressed, "bấm lời nhắc thì tới trang tháp")
	check(_named("tower_back").disabled and _named("tower_next").disabled, "mới mở thì chỉ có một chặng")
	await _press(_named("tower_enter"))
	check(state.tower == 1 and _named("tower_leave") != null and _named("tower_enter") == null and _has_button("Rời tháp"), "vào tháp")
	state.on_stage_cleared()
	await _frames(3)
	check(main.ui._stage_label.text.contains("Tầng 2"), "thanh dưới ghi tầng đang leo: %s" % main.ui._stage_label.text)
	await _press(_named("tower_leave"))
	check(state.tower == 0 and state.tower_best == 1, "rời tháp giữ kỷ lục")
	state.tower_best = 12
	state.changed.emit()
	main.ui.open_tab(3)
	main.ui.open_tab(3)
	await _frames(3)
	await _press(_named("map_tower"))
	check(main.ui._view_floor == 11, "mở ra là chặng cao nhất")
	await _press(_named("tower_back"))
	check(main.ui._view_floor == 6 and not _named("tower_next").disabled, "lùi về chặng dưới")
	await _press(_named("tower_enter"))
	check(state.tower == 6, "vào từ chặng đã chọn")
	await _press(_named("map_secret"))
	check(not main.ui._map_tower and main.ui._map_secret, "từ tháp sang bí cảnh")
	main.ui._climb.pressed.emit()
	await _frames(3)
	check(state.tower == 0, "nút trên thanh dưới cũng rời tháp")
	main.ui.open_tab(3)
	state.tower_best = 0
	state.tower_seen = false
	state.best_depth = kept.depth
	state.night = kept.night
	state.stage = kept.stage
	state.stele_news = kept.news
	state.changed.emit()
	await _frames(3)


## Pointing at a scene whose boss fights in stages explains its boss; the note stays inside the panel and off the scene itself.
func _check_boss_notes(code: String, chapter: int) -> void:
	var notes: Array = main.ui._hover.filter(func(spot: Dictionary) -> bool: return str(spot.node.name).begins_with("scene_"))
	check(notes.size() == 10, "%s: màn %d có %d cảnh kể về trùm" % [code, chapter + 1, notes.size()])
	for scene in notes.size():
		var node_name := "scene_%d" % (chapter * 10 + scene + 1)
		var node := _named(node_name)
		await _point(node)
		# The panel may have been rebuilt meanwhile.
		node = _named(node_name)
		check(main.ui._tip.visible and main.ui._panel.get_global_rect().encloses(main.ui._tip.get_global_rect()), "%s: lời kể về trùm %d-%d nằm trong bảng: %s" % [code, chapter + 1, scene + 1, main.ui._tip.get_global_rect()])
		check(not main.ui._tip.get_global_rect().intersects(node.get_global_rect()), "%s: lời kể về trùm %d-%d không che ô cảnh" % [code, chapter + 1, scene + 1])
	main.ui.pointer = func() -> Vector2: return Vector2(-10, -10)
	await _frames(2)


## Scene names sit right under their slot, touching no other slot, other name or the map edge.
func _check_map(code: String) -> void:
	var titles: Array[Node] = main.ui.find_children("title_*", "Label", true, false)
	check(titles.size() >= 5, "%s: bản đồ có %d tên cảnh" % [code, titles.size()])
	var spots: Array[Rect2] = []
	for title: Label in titles:
		var field: Control = title.get_parent()
		var id := title.name.trim_prefix("title_")
		var own: Control = field.find_child(("secret_" if main.ui._map_secret else "scene_") + id, false, false)
		var wide := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		var spot := Rect2(title.position.x + (title.size.x - wide) * 0.5, title.position.y + 1.0, wide, 12.0)
		if absf(spot.get_center().x - own.get_rect().get_center().x) > 1.0:
			check(false, "%s: tên cảnh %s lệch khỏi ô của nó" % [code, title.text])
		if spot.position.x < 1.0 or spot.end.x > field.size.x - 1.0:
			check(false, "%s: tên cảnh %s tràn mép bản đồ" % [code, title.text])
		for button: Node in field.find_children("*", "Button", false, false):
			if button != own and spot.intersects(button.get_rect()):
				check(false, "%s: tên cảnh %s chạm ô %s" % [code, title.text, button.text])
		for other in spots:
			if spot.intersects(other):
				check(false, "%s: tên cảnh %s chạm tên khác" % [code, title.text])
		spots.append(spot)


## Planting at the end of the list, or the panel rebuilding itself, leaves the seed list at the scroll position it was at.
func _test_seed_scroll(state: RefCounted) -> void:
	var kept: Array = [state.seeds.duplicate(), state.garden.duplicate(true)]
	var list := func() -> ScrollContainer: return main.ui._content.find_children("*", "ScrollContainer", true, false)[0]
	state.seeds.fill(3)
	state.changed.emit()
	await _frames(3)
	check(list.call().scroll_vertical == 0, "mở ra thì danh sách ở đầu")
	list.call().scroll_vertical = 99999
	await _frames(2)
	var at: int = list.call().scroll_vertical
	var last: int = state.seeds.size() - 1
	check(at > 100, "danh sách dài hơn khung: cuộn tới %d" % at)
	var plot: int = state.empty_plot()
	await _press(_named("plant_%d" % last))
	check(state.garden[plot].id == last and list.call().scroll_vertical == at, "trồng cây cuối danh sách xong vẫn ở chỗ cũ: %d" % list.call().scroll_vertical)
	state.changed.emit()
	await process_frame
	state.changed.emit()
	await _frames(3)
	check(list.call().scroll_vertical == at, "bảng dựng lại liên tiếp cũng không nhảy")
	list.call().scroll_vertical = 40
	state.changed.emit()
	await _frames(3)
	check(list.call().scroll_vertical == 40, "cuộn chỗ khác thì nhớ chỗ mới")
	list.call().scroll_vertical = 99999
	state.seeds.fill(0)
	state.seeds[0] = 1
	state.changed.emit()
	await _frames(3)
	check(list.call().scroll_vertical == 0, "danh sách ngắn lại thì không cuộn quá")
	state.seeds.assign(kept[0])
	state.garden.assign(kept[1])
	state.changed.emit()
	await _frames(3)


func _named(id: String) -> Control:
	return main.ui.find_child(id, true, false)


## Adds, replaces and removes heroes with the buttons on the Team panel.
func _test_tree(state: RefCounted) -> void:
	state.heroes[0].level = 100
	state.heroes[0].realm = 3
	state.changed.emit()
	await _frames(3)
	check(_named("tree_0").text == "Kỹ năng · 20 điểm" and _named("tree_1").text == "Kỹ năng", "thẻ nhân vật báo số điểm chưa cộng")
	await _press(_named("tree_0"))
	check(_fits(), "bảng cây kỹ năng vừa khung %s" % main.ui._panel.get_combined_minimum_size())
	await _press(_named("skill_thuan_vung"))
	check(_named("skill_plus").disabled and _has_text("Cần 4 điểm"), "bậc sau còn khóa thì báo cần bao nhiêu điểm")
	await _press(_named("skill_thuan_kim"))
	await _press(_named("skill_plus"))
	check(state.skill_rank(0, "thuan_kim") == 1 and _has_text("6→12%"), "cộng 1 điểm và thấy mức kế tiếp")
	await _press(_named("skill_max"))
	check(state.skill_rank(0, "thuan_kim") == 5 and _named("skill_plus").disabled, "nút Tối đa")
	await _point(_named("skill_thuan_ho"))
	check(_has_text("Vạn Nhạc Hộ Thân"), "rê chuột là thấy mô tả")
	await _point(_named("skill_max"))
	check(_has_text("Kim Thân"), "rời chuột thì về ô đang chọn")
	await _press(_named("skill_thuan_vung"))
	await _press(_named("skill_plus"))
	check(state.heroes[0].loadout == ["thuan", "thuan_vung"], "chiêu mới học tự vào ô trống")
	await _press(_named("equip_0"))
	check(state.heroes[0].loadout == ["thuan_vung", "thuan"] and main.sim._roster[0].loadout == state.heroes[0].loadout, "đổi ô, trận đấu dùng ngay")
	await _press(_named("equip_0"))
	check(state.heroes[0].loadout == ["", "thuan"], "bỏ chiêu khỏi ô")
	await _press(_named("skill_minus"))
	check(state.skill_rank(0, "thuan_vung") == 0, "rút lại điểm")
	for i in state.heroes.size():
		for id: String in ["root"] + main.ui.Skills.nodes(main.ui.Data.HEROES[main.ui._tree].id).keys():
			if id != "root":
				await _point(_named("skill_" + id))
				check(_fits(), "%s vừa khung %s" % [id, main.ui._panel.get_combined_minimum_size()])
		await _press(_named("tree_next"))
	check(main.ui._tree == 0, "xem lần lượt đủ 5 người")
	await _press(_named("tree_reset"))
	check(state.free_points(0) == 20 and _named("tree_reset").disabled, "tẩy hết điểm")
	await _press(_named("tree_close"))
	check(_named("tree_0") != null, "quay lại đội hình")
	state.heroes[0].level = 1
	state.heroes[0].realm = 0
	state.changed.emit()
	await _frames(3)


## Walks the whole breakthrough path by clicking buttons: guide, secret realm, planting, brewing, taking pills.
func _test_breakthrough(state: RefCounted) -> void:
	var now := [1000000.0]
	state.clock = func() -> float: return now[0]
	await _click("Đội")
	check(not main.ui._panel.visible and not main.ui._quest.visible, "chưa ai đại viên mãn thì chưa nhắc gì")
	var who: int = state.team[0]
	state.heroes[who].level = 30
	state.changed.emit()
	main.sim.phase = 0
	main.sim.timer = 1e6
	main.sim.night_title = false
	await _frames(4)
	check(main.ui._panel.visible and _has_text("Hướng dẫn đột phá") and state.guide_seen, "lần đầu đại viên mãn thì tự mở hướng dẫn")
	for page in 4:
		check(_fits(), "trang hướng dẫn %d vừa khung" % page)
		await _press(_named("guide_next"))
	check(_named("break_use") != null and _named("break_use").disabled and _fits(), "hết hướng dẫn thì tới trang việc cần làm")
	await _click("Đội")
	await _frames(4)
	check(not main.ui._panel.visible and main.ui._quest.visible and main.ui._quest.text.contains("Tìm đan phương"), "đóng bảng thì hướng dẫn không tự mở lại, còn nút nhắc")
	await _press(main.ui._quest)
	await _press(_named("step_recipe"))
	check(main.ui.tab == 3 and _has_text("Mê Vụ Cốc"), "bấm Tới đó thì mở đúng bí cảnh")
	check(main.ui._panel.size == Vector2(560, 276), "bản đồ bí cảnh vừa khung %s" % main.ui._panel.size)
	await _press(_named("secret_next"))
	check(_named("secret_1").disabled and _has_text("Chưa vào được"), "thiếu cảnh giới thì khóa bí cảnh sau")
	await _press(_named("secret_back"))
	check(_named("secret_2").disabled, "chưa hạ trùm thì cảnh 2 khóa")
	await _press(_named("secret_1"))
	check(state.secret == 0 and state.secret_scene == 1 and _has_button("Rời bí cảnh"), "vào bí cảnh")
	await _press(_named("secret_leave"))
	check(state.secret == -1, "rời bí cảnh")
	main.sim.phase = 0
	main.sim.timer = 1e6
	main.sim.night_title = false

	await _click("Động phủ")
	check(_has_text("Chưa có hạt giống") and _fits(), "Dược Viên trống")
	await _press(_named("cave_brew"))
	check(_has_text("Chưa có đan phương") and _named("brew") == null, "chưa có đan phương thì chưa biết nguyên liệu")
	for loot: Dictionary in [{"kind": "recipe", "id": 0}, {"kind": "core", "id": 0}, {"kind": "core", "id": 0}, {"kind": "seed", "id": 0}, {"kind": "seed", "id": 1}]:
		state.gain_loot(loot)
	await _frames(3)
	check(_has_text("Thanh Vân Thảo từ 60 năm") and _named("brew").disabled, "có đan phương thì hiện nguyên liệu, thiếu thì chưa luyện được")
	await _press(_named("cave_garden"))
	await _press(_named("plant_0"))
	await _press(_named("plant_1"))
	check(state.garden[0].id == 0 and state.garden[1].id == 1 and _named("harvest_0").disabled, "trồng hai loại")
	await _test_seed_scroll(state)
	now[0] += 600.0
	await _frames(3)
	check(_has_text("60/60 năm") and _fits(), "10 phút được 60 năm")
	var spare: Dictionary = {"cores": state.cores.duplicate(), "gold": state.gold}
	state.cores.assign([4, 0, 0, 0, 0, 0, 0, 0])
	state.gold = 1e6
	await _frames(2)
	check(_named("field_up").disabled, "thiếu yêu đan thì nút nâng Linh Điền bị khóa")
	state.cores[0] = 5
	await _frames(2)
	await _point(_named("field_up"))
	check(_has_text("Linh Điền cấp 1 → 2") and _has_text("6 → 7.2 năm"), "rê chuột thấy tác dụng và giá")
	await _press(_named("field_up"))
	check(state.field_level == 2 and state.cores[0] == 0 and _has_text("60/60 năm") and _has_text("7.2 năm") and _fits(), "nâng Linh Điền, cây giữ nguyên tuổi")
	state.recipes[1] = true
	state.seeds.assign([7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	state.changed.emit()
	await _frames(3)
	await _press(_named("merge_seeds"))
	check(_has_button("Ghép hết: 6 → 2") and _fits(), "nút Ghép hạt mở đúng hạt ghép được")
	await _press(_named("goods_merge_all"))
	check(state.seeds[0] == 1 and state.seeds[2] == 2 and _named("goods_merge").disabled and _named("goods_swap").disabled, "ghép hết, còn lẻ 1 hạt")
	await _press(_named("goods_seed_2"))
	check(_has_text("Cần có đan phương Ngưng Anh Đan") and _named("goods_merge") == null, "chưa có đan phương thì báo lý do")
	await _press(_named("goods_swap"))
	check(state.seeds[2] == 0 and state.seeds[3] == 1, "đổi hạt cùng bậc")
	state.field_level = 1
	state.recipes[1] = false
	state.seeds.fill(0)
	state.cores.assign(spare.cores)
	state.gold = spare.gold
	state.changed.emit()
	await _click("Động phủ")
	await _press(_named("harvest_0"))
	await _press(_named("harvest_1"))
	check(state.herbs.size() == 2 and state.garden[0].is_empty(), "thu hoạch")
	await _press(_named("cave_brew"))
	check(_has_text("Tỉ lệ thành công 80%") and _fits(), "cây già cộng tỉ lệ")
	state.fails[0] = 9
	state.changed.emit()
	await _frames(3)
	await _press(_named("brew"))
	check(state.pills[0] == 0 and _named("brew").disabled, "đang luyện thì chưa có đan")
	main.ui._brew_time = 99.0
	await _frames(3)
	check(state.pills[0] == 1 and state.herbs.is_empty() and state.cores[0] == 0, "luyện xong có đan")

	await _click("Túi đồ")
	await _press(_named("pocket_1"))
	check(_has_text("Rê chuột vào một món") and _fits(), "ngăn nguyên liệu")
	state.herbs.assign([{"id": 0, "years": 90}, {"id": 0, "years": 300}, {"id": 0, "years": 300}, {"id": 9, "years": 9999}])
	state.gold = 0.0
	state.changed.emit()
	await _frames(3)
	await _press(_named("goods_herb_0"))
	check(_has_button("Bán 1 cây") and _has_button("Bán cả 3 cây") and _fits(), "thảo dược có nút bán, vừa khung %s" % main.ui._panel.get_combined_minimum_size())
	await _press(_named("sell_one"))
	check(state.herbs.size() == 3 and state.gold > 0.0, "bán một cây")
	await _press(_named("goods_herb_0"))
	await _press(_named("sell_kind"))
	check(state.herbs.size() == 3 and _has_button("Bấm lần nữa"), "bán cả loại phải xác nhận")
	await _press(_named("sell_kind"))
	check(state.herbs == [{"id": 9, "years": 9999}], "bán cả loại")
	await _press(_named("goods_herb_9"))
	check(_named("sell_kind") == null and _fits(), "còn một cây thì chỉ có nút bán 1 cây")
	state.herbs.clear()
	state.pills[0] = 2
	state.changed.emit()
	await _frames(3)
	await _press(_named("pocket_2"))
	await _press(_named("goods_pill_0"))
	check(_named("use_%d" % who) != null and _named("use_%d" % state.team[1]) == null and _fits(), "chỉ người đại viên mãn dùng được")
	await _press(_named("sell_one"))
	check(state.pills[0] == 2 and _has_button("Bấm lần nữa"), "bán đan phải xác nhận")
	await _press(_named("sell_one"))
	check(state.pills[0] == 1 and _named("use_%d" % who) != null, "bán một viên, còn một viên")
	var before: float = state.hero_stats(who).atk
	await _press(_named("use_%d" % who))
	check(int(state.heroes[who].realm) == 1 and int(state.heroes[who].level) == 30 and state.pills[0] == 0 and state.hero_stats(who).atk > before * 1.2, "đột phá xong vẫn cấp 30, chỉ số tăng mạnh")
	check(not main.ui._quest.visible, "không còn ai cần đột phá thì hết nhắc")
	for level: int in [60, 90, 120, 150, 180, 210, 240, 270]:
		for i in state.heroes.size():
			state.heroes[i].level = level
			state.heroes[i].realm = int(level / 30.0) - 1
			state.heroes[i].train = 130
		main.ui.open_tab(0 if main.ui.tab != 0 else 1)
		main.ui.tab = 0
		state.changed.emit()
		await _frames(3)
		check(_fits(), "thẻ nhân vật cấp %d vừa khung %s" % [level, main.ui._panel.get_combined_minimum_size()])
		main.ui.open_break(0)
		await _frames(3)
		check(_fits(), "trang đột phá cấp %d vừa khung %s" % [level, main.ui._panel.get_combined_minimum_size()])
	for i in state.heroes.size():
		state.heroes[i].level = 1
		state.heroes[i].realm = 0
		state.heroes[i].train = 0
	main.ui._pocket = 0
	main.ui.open_tab(4)
	state.changed.emit()
	await _frames(3)


## Clicks through a pet's whole life: laying the egg, warming, hatching, feeding, washing, evolving, talents, release.
func _test_pen(state: RefCounted) -> void:
	var kept: Dictionary = {"clock": state.clock, "cores": state.cores.duplicate(), "herbs": state.herbs.duplicate(true), "depth": state.best_depth, "auto": state.settings.auto_equip}
	state.settings.auto_equip = true
	var now := [2000000.0]
	state.clock = func() -> float: return now[0]
	state.cores.fill(0)
	state.herbs.clear()
	state.best_depth = 0
	state.changed.emit()
	main.ui.open_tab(2)
	await _frames(3)
	await _press(_named("cave_pen"))
	check(_has_text("Trùm cảnh 2-5 giữ quả trứng đầu tiên") and _has_text("Chưa có linh sủng nào") and _named("egg_0").disabled and _fits(), "Linh Viên trống chỉ chỗ lấy trứng")
	state.gain_loot({"kind": "egg", "id": 1, "gift": "first"})
	state.herbs.assign([{"id": 0, "years": 60}, {"id": 0, "years": 60}, {"id": 0, "years": 60}])
	await _frames(3)
	check(state.nest.kind == 1 and _named("hatch") == null and _has_text("còn 10 phút") and _named("egg_0").disabled and _fits(), "trứng tự vào ổ")
	await _point(_named("warm"))
	check(_has_text("Sẽ dùng: Thanh Vân Thảo 60 năm") and _has_text("9% → 11.5%") and _has_text("Phàm 45%"), "rê vào nút ủ thấy cây nào bị dùng")
	await _press(_named("warm"))
	check(state.nest.warmth == 1 and state.herbs.size() == 2 and _has_button("Ủ linh thảo 1/3"), "ủ một cây")
	await _point(main.ui._content.find_child("warm", true, false).get_parent().get_child(1))
	check(_has_text("Dị Chủng 5%") and _has_text("Song Nha 20%") and _has_text("Thường 75%"), "rê vào ổ thấy tỉ lệ Huyết Mạch")
	for kind: int in [2, 3]:
		state.gain_loot({"kind": "egg", "id": kind})
	await _frames(3)
	await _point(_named("egg_1"))
	check(_has_text("Trứng Thương Hải") and _has_text("Bấm để ấp quả này kế tiếp"), "rê vào trứng thấy loài")
	await _press(_named("egg_1"))
	check(state.eggs == [3, 2], "bấm thì quả đó ấp trước")
	now[0] += 601.0
	await _frames(4)
	check(_named("hatch") != null and state.companions.is_empty() and state.nest.kind == 3 and _has_text("quả sau còn 1 giờ") and _fits(), "nở rồi chờ người chơi đón, quả sau đã vào ổ")
	state.eggs.clear()
	state.nest = {}
	state.companions.clear()
	await _press(_named("hatch"))
	state.companions[0].blood = 0
	state.changed.emit()
	await _frames(3)
	check(state.companions.size() == 1 and _has_text("U Minh") and _has_text("Ấu thể · cấp 1/20") and _named("grow").disabled and _fits(), "nở ra U Minh")
	state.cores[0] = 30
	state.changed.emit()
	await _frames(3)
	check(_named("grow").disabled and _has_text("Kinh nghiệm 0/20"), "chưa đủ kinh nghiệm thì chưa cho ăn được")
	await _point(_named("pet_xp"))
	check(_has_text("Mỗi con quái hạ trên đường chính được 1") and _has_text("Chỉ con đang ra trận mới nhận"), "rê vào thanh kinh nghiệm có giải thích")
	state.companions[0].kills = 24.0
	state.changed.emit()
	await _frames(3)
	check(not _named("grow").disabled and _has_text("Đủ kinh nghiệm lên 1 cấp"), "đầy thanh thì cho ăn được")
	await _point(_named("grow"))
	check(_has_text("Ăn tiếp: Yêu Đan nhất giai (đang có 30)"), "rê vào nút cho ăn thấy sẽ tốn viên nào")
	await _press(_named("grow"))
	check(state.companions[0].level == 2 and state.cores[0] == 29 and _named("grow").disabled, "cho ăn một viên lên một cấp")
	state.companions[0].level = 20
	state.changed.emit()
	await _frames(3)
	check(_named("grow").disabled and _has_button("Tới màn 3 mới tiến hóa được"), "chưa tới màn 3 thì báo lý do")
	state.best_depth = main.ui.Data.depth(41, 1)
	state.changed.emit()
	await _frames(3)
	await _press(_named("grow"))
	check(state.companions[0].form == 1 and state.cores[0] == 21 and state.herbs.is_empty() and _has_text("Trưởng thành · cấp 21/40") and _fits(), "tiến hóa")
	state.companions[0].apt.assign([0, 4, 3])
	state.changed.emit()
	await _frames(3)
	check(_named("wash_0").disabled and _named("wash_1").text == "cao nhất", "thiếu Linh Tủy thì không tẩy được")
	state.marrow = 30
	state.companions[0].miss[0] = 9
	state.changed.emit()
	await _frames(3)
	await _press(_named("wash_0"))
	check(state.companions[0].apt[0] > 0 and state.marrow == 27 and _has_text("Lên ") and _fits(), "tẩy lần thứ 10 chắc chắn lên phẩm")
	await _press(_named("wash_2"))
	check(state.companions[0].apt[2] >= 3 and (_has_text("giữ dòng cũ") or state.companions[0].apt[2] == 4), "tẩy không khá hơn thì giữ dòng cũ")
	state.companions[0].merge({"form": 2, "level": 41}, true)
	state.changed.emit()
	await _frames(3)
	await _press(_named("talent_1"))
	check(state.companions[0].talent == 1 and _has_text("giữ lại 3 hồn") and _fits(), "chọn thiên phú")
	check(state.mate_pick == 0 and _named("release").disabled, "con đầu tiên tự theo đội, đang theo thì không thả được")
	await _point(_named("owner_%d" % state.mate_owner))
	check(_has_text("Bấm để cho nghỉ") and _has_text("Cắn và kỹ năng tính theo Công"), "rê vào chủ nhân có giải thích")
	await _press(_named("owner_%d" % state.mate_owner))
	check(state.mate_pick == -1 and state.pen_waiting() and not _named("release").disabled, "bấm lại chủ nhân thì cho nghỉ")
	await _press(_named("owner_%d" % state.team[1]))
	check(state.mate_pick == 0 and state.mate_owner == state.team[1] and _fits(), "chọn chủ nhân khác")
	main.sim._spawn_wave()
	main.sim.enemies.clear()
	await _frames(2)
	check(main.sim.mate != null and _has_text("đang ra trận"), "linh sủng ra trận")
	await _click("Đội")
	check(_named("mate_of_%d" % state.team[1]) != null and _fits(), "thẻ nhân vật có ô linh sủng, vừa khung %s" % main.ui._panel.get_combined_minimum_size())
	await _point(_named("mate_of_%d" % state.team[1]))
	check(_has_text("U Minh cấp 41") and _has_text("Bị động: cả đội"), "rê vào ô thấy linh sủng nào")
	await _press(_named("mate_of_%d" % state.team[0]))
	check(main.ui.tab == 2 and _named("talent_1") != null, "bấm ô thì mở Linh Viên")
	await _press(_named("owner_%d" % state.team[1]))
	await _press(_named("release"))
	check(state.companions.size() == 1 and _has_button("Bấm lần nữa: +"), "thả về rừng phải bấm hai lần")
	await _press(_named("talent_0"))
	check(state.companions[0].talent == 0 and _has_button("Thả về rừng"), "bấm chỗ khác thì thôi hỏi")
	await _press(_named("release"))
	await _press(_named("release"))
	check(state.companions.is_empty() and state.marrow > 27 - 3 and _fits(), "thả xong còn Linh Tủy")
	for i in 12:
		state.companions.append(main.ui.Companions.newborn(i % 6, [i % 5, 1, 2] as Array[int]))
	state.ready_eggs.assign([{"kind": 0, "warmth": 0}, {"kind": 5, "warmth": 3}])
	state.nest = {"kind": 1, "at": int(now[0]), "warmth": 0, "time": 3600}
	state.eggs.assign([0, 1, 2, 3, 4])
	state.fielded = {}
	state.changed.emit()
	await _frames(3)
	check(_named("hatch").disabled and _has_button("Linh Viên đã đầy") and _has_text("+2") and _fits(), "đầy chuồng thì trứng chờ")
	check(_named("pet_11").global_position.y < _named("pet_10").global_position.y, "con mới nở ở đầu danh sách")
	await _press(_named("pet_10"))
	check(main.ui._pet_pick == 10 and _has_text("Bị động: cả đội +7% kinh nghiệm"), "bấm vào con nào thì xem con đó")
	state.companions.clear()
	state.eggs.clear()
	state.nest = {}
	state.ready_eggs.clear()
	state.egg_gifts.clear()
	state.marrow = 0
	state.hatched = 0
	state.clock = kept.clock
	state.cores.assign(kept.cores)
	state.herbs.assign(kept.herbs)
	state.best_depth = kept.depth
	state.settings.auto_equip = kept.auto
	state.mate_pick = -1
	main.ui._cave = main.ui.Cave.GARDEN
	main.ui.open_tab(2)
	state.changed.emit()
	await _frames(3)


## Every pet, form and nest state in this language fits the panel, skill text included.
func _check_pen_words(code: String, state: RefCounted) -> void:
	var depth: int = state.best_depth
	main.ui._cave = main.ui.Cave.PEN
	main.ui._dirty = true
	await _frames(2)
	_check_page(code, "Linh Viên trống")
	state.egg_gifts.assign(["first"])
	state.best_depth = main.ui.Data.depth(60, 1)
	main.ui._dirty = true
	await _frames(2)
	_check_page(code, "Linh Viên, sáu đại trùm còn giữ trứng")
	state.nest = {"kind": 4, "at": int(state.clock.call()), "warmth": 1, "time": 3600}
	state.eggs.assign([0, 1, 2, 3])
	state.marrow = 999
	var cases := 0
	for kind in main.ui.Companions.SPECIES.size():
		for form in 3:
			for talent: int in [-1, 0, 1] if form == 2 else [-1]:
				for grade: int in [0, 4]:
					for full: bool in [false, true]:
						var pet: Dictionary = main.ui.Companions.newborn(kind, [grade, grade, grade] as Array[int])
						pet.merge({"form": form, "level": [20, 40, 60][form] if full else [1, 21, 41][form], "talent": talent}, true)
						pet.blood = [0, 1, 2][cases % 3]
						pet.kills = main.ui.Companions.kills_room(pet) * [0.0, 0.3, 1.0][cases % 3]
						state.ready_eggs.assign([{"kind": kind, "warmth": 1}, {"kind": 0, "warmth": 1}] if full else [])
						state.companions.assign([pet])
						state.mate_pick = 0 if grade == 0 else -1
						state.mate_owner = state.team[0]
						state.fielded = {"pet": pet, "owner": state.team[-1], "talent": -1} if full else {}
						main.ui._wash_note = {"line": 0, "grade": 3, "up": true} if grade == 0 else {}
						main.ui._dirty = true
						await _frames(2)
						_check_page(code, "linh sủng %d dạng %d" % [kind, form], false)
						_check_wrapped(code, kind, form)
						cases += 1
	state.mate_pick = -1
	state.fielded = {}
	check(cases == 120, "%s: đã xem %d kiểu linh sủng" % [code, cases])
	state.companions.clear()
	state.eggs.clear()
	state.nest = {}
	state.ready_eggs.clear()
	state.egg_gifts.clear()
	state.marrow = 0
	state.best_depth = depth
	main.ui._wash_note = {}


## Wrapped text must have room for all its lines.
func _check_wrapped(code: String, kind: int, form: int) -> void:
	for label: Label in main.ui._panel.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.autowrap_mode != TextServer.AUTOWRAP_OFF and label.get_minimum_size().y > label.size.y + 1.0:
			check(false, "%s: linh sủng %d dạng %d thiếu chỗ cho chữ: %s" % [code, kind, form, label.text])


func _fits() -> bool:
	return main.ui._panel.size == Vector2(712, 276) and main.ui._panel.get_combined_minimum_size().y <= 276.0 and main.ui._panel.get_combined_minimum_size().x <= 712.0


func _test_team(state: RefCounted) -> void:
	await _press(_named("swap_1"))
	check(_named("pick_3") != null and _named("pick_4") != null and _named("pick_1") == null, "bấm Thay thì hiện người đang nghỉ")
	check(main.ui._panel.size == Vector2(712, 276), "bảng chọn người vừa khung %s" % main.ui._panel.size)
	await _click("Quay lại")
	check(state.team == [0, 1, 2] and _named("swap_1") != null, "quay lại không đổi gì")
	await _press(_named("swap_1"))
	await _press(_named("pick_3"))
	check(state.team == [0, 3, 2] and _has_text("Dạ Ảnh"), "thay Lăng Vi bằng Dạ Ảnh")
	check(main.sim.heroes.any(func(u: RefCounted) -> bool: return u.kind == "anh"), "Dạ Ảnh ra trận")
	await _press(_named("drop_0"))
	await _press(_named("drop_0"))
	check(state.team == [2] and _named("drop_0").disabled, "xóa còn một người thì nút Xóa tắt")
	await _press(_named("drop_0"))
	check(state.team == [2], "bấm nữa cũng không xóa được")
	await _press(_named("add_1"))
	# Five benched heroes split into two pages. A fully geared hero with all Ultimates has the widest card and must still fit.
	var bare: Array = state.heroes.map(func(hero: Dictionary) -> Array: return [hero.level, hero.realm, hero.ults, hero.ult])
	for i in state.heroes.size():
		var ult: String = main.ui.Legacy.ULTIMATES[main.ui.Data.HEROES[i].id][0].id
		state.heroes[i].merge({"level": 270, "realm": 8, "ults": {ult: 1}, "ult": ult}, true)
	state.changed.emit()
	await _frames(3)
	check(_named("pick_0") != null and _named("pick_3") != null and _named("pick_4") == null and _fits(), "năm người nghỉ: trang đầu ba người, vừa khung %s" % main.ui._panel.get_combined_minimum_size())
	await _press(_named("bench_next"))
	check(_named("pick_0") == null and _named("pick_4") != null and _named("pick_5") != null and _fits(), "trang sau là hai người còn lại")
	await _press(_named("bench_next"))
	check(_named("pick_0") != null, "lật hết thì về trang đầu")
	for i in state.heroes.size():
		state.heroes[i].merge({"level": bare[i][0], "realm": bare[i][1], "ults": bare[i][2], "ult": bare[i][3]}, true)
	state.changed.emit()
	await _frames(3)
	await _press(_named("bench_next"))
	await _press(_named("pick_4"))
	await _click("Túi đồ")
	await _point(main.ui.find_children("*", "GridContainer", true, false)[0].get_child(0))
	check(main.ui.find_children("*", "GridContainer", true, false)[1].columns == 3, "so sánh đồ chỉ có người trong đội")
	await _click("Đội")
	await _press(_named("add_2"))
	await _press(_named("pick_0"))
	check(state.team == [2, 4, 0] and main.sim.heroes.size() == 3, "thêm đủ 3 người")


func _hot(point: Vector2) -> bool:
	return main.ui.hot_rects().any(func(rect: Rect2) -> bool: return rect.has_point(point))


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _click(prefix: String) -> void:
	for button: Button in main.ui.find_children("*", "Button", true, false):
		if button.text.begins_with(prefix) and button.is_visible_in_tree():
			await _press(button)
			return
	check(false, "không thấy nút '%s'" % prefix)


func _has_button(text: String) -> bool:
	return main.ui.find_children("*", "Button", true, false).any(
		func(button: Button) -> bool: return button.is_visible_in_tree() and button.text.contains(text))


func _has_text(text: String) -> bool:
	return main.ui.find_children("*", "Label", true, false).any(
		func(label: Label) -> bool: return label.is_visible_in_tree() and label.text.contains(text))


func _key(code: Key, ctrl := false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = ctrl
		root.push_input(event, true)
	await _frames(2)


func _point(target: Control) -> void:
	var at := target.get_global_rect().get_center()
	main.ui.pointer = func() -> Vector2: return at
	await _frames(3)


func _press(button: Control) -> void:
	var at := button.get_global_rect().get_center()
	main.ui.pointer = func() -> Vector2: return at
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		# Press and release in the same frame: a fake mouse can't keep the panel from being rebuilt in between.
		root.push_input(event, true)
	await _frames(4)
