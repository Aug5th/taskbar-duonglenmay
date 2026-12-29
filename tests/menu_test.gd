extends SceneTree
## Run: godot --headless --path . --script res://tests/menu_test.gd -- --saves=menutest
## Really clicks the main menu and the three save slots, on a separate save folder.

const FOLDER := "user://menutest"

var failures := 0
var main: Node
var Slots: GDScript


func check(ok: bool, label: String) -> void:
	print("ok   " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func _initialize() -> void:
	if not "--saves=menutest" in OS.get_cmdline_user_args():
		printerr("Thiếu -- --saves=menutest, dừng lại để không đụng vào file lưu thật.")
		quit(1)
		return
	_clean()
	_run()


func _clean() -> void:
	for file in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		DirAccess.remove_absolute(FOLDER.path_join(file))


## The renamed build carries the old files over from the old save folder by itself, exactly once.
func _test_adopt() -> void:
	var from := "user://adopt_old"
	var to := "user://adopt_new"
	for dir: String in [from, to]:
		DirAccess.make_dir_recursive_absolute(dir)
		for file in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(file))
	var write := func(file: String, text: String) -> void: FileAccess.open(file, FileAccess.WRITE).store_string(text)
	check(Slots.adopt("user://adopt_none", to) == 0 and Slots.adopt(from, to) == 0, "không có file cũ thì thôi")
	for file: String in ["save.json", "save_slot2.json", "menu.json", "camp_0.json"]:
		write.call(from.path_join(file), "cũ " + file)
	check(Slots.adopt(from, to) == 3 and FileAccess.get_file_as_string(to.path_join("save_slot2.json")) == "cũ save_slot2.json", "chép các ô lưu và cài đặt sang thư mục mới")
	check(not FileAccess.file_exists(to.path_join("camp_0.json")) and FileAccess.file_exists(from.path_join("save.json")), "không chép file lạ, bản cũ còn nguyên")
	write.call(to.path_join("save.json"), "mới")
	check(Slots.adopt(from, to) == 0 and FileAccess.get_file_as_string(to.path_join("save.json")) == "mới", "đã có file lưu thì không chép đè")
	DirAccess.remove_absolute(to.path_join("menu.json"))
	DirAccess.remove_absolute(to.path_join("save_slot2.json"))
	DirAccess.rename_absolute(to.path_join("save.json"), to.path_join("save.json.deleted"))
	check(Slots.adopt(from, to) == 0, "ô đã xoá thì không sống lại")


## Battle sounds have their own volume, and are silent when turned off or when the battle is hidden.
func _test_sfx() -> void:
	var sounds: Node = main.sounds
	var busy := func() -> bool: return sounds._voices.any(func(voice: Array) -> bool: return voice[0].playing)
	check(_named("sfx_50").button_pressed, "Cài đặt có hàng chỉnh tiếng đánh nhau, mặc định 50%")
	await _press("sfx_100")
	check(busy.call() and is_equal_approx(main.state.settings.sfx, 1.0) and is_equal_approx(main.state.settings.battle_music, 0.75), "đổi mức thì nghe thử một tiếng, không đụng tới nhạc")
	var hero: RefCounted = main.sim.heroes[0]
	sounds._last.clear()
	sounds._on_event("skill", {"unit": hero, "name": "", "id": "thuan"})
	check(sounds._last.has("quake"), "kỹ năng của đội có tiếng")
	for voice: Array in sounds._voices:
		voice[0].stop()
	await _press("sfx_0")
	sounds._on_event("wipe", {})
	check(not busy.call(), "tắt thì im hẳn")
	await _press("sfx_25")
	main.state.settings.collapsed = true
	sounds._on_event("sever", {})
	check(not sounds._last.has("sever"), "ẩn trận đánh thì im")
	main.state.settings.collapsed = false


## Boss music starts as soon as the boss appears, and ends when the boss falls or the whole team falls.
func _test_boss_music(battle: AudioStreamPlayer, fierce: AudioStreamPlayer) -> void:
	var Data: GDScript = load("res://scripts/data.gd")
	check(battle.playing and not fierce.playing and main.sim.boss() == null, "quái thường thì không có nhạc boss")
	await _meet_boss(Data)
	check(main.sim.phase == main.sim.Phase.INTRO and fierce.playing and is_equal_approx(fierce.volume_linear, 0.5625) and fierce.get_playback_position() < 0.5, "boss vừa xuất hiện là có nhạc boss từ đầu bài, theo âm lượng nhạc trận")
	await _frames(45)
	check(not battle.playing and main._battle_at > 0.0, "nhạc trận lui đi và nhớ chỗ đang dở")
	var paused_at: float = main._battle_at
	main.sim.boss().hp = 0.0
	main.sim.boss().dead = true
	main.sim.phase = main.sim.Phase.FIGHT
	await _frames(3)
	check(battle.playing and battle.get_playback_position() >= paused_at - 0.05, "boss gục thì nhạc trận chơi tiếp từ chỗ cũ")
	await _frames(45)
	check(not fierce.playing and is_equal_approx(battle.volume_linear, 0.5625), "nhạc boss dừng hẳn")
	await _meet_boss(Data)
	main.sim._wiped()
	await _frames(45)
	check(not fierce.playing and battle.playing, "cả đội gục thì cũng về nhạc trận")
	main.sim.restart_stage()
	main.state.stage = 1
	await _frames(3)


## Drag the size slider with a real mouse: while dragging only the number changes, releasing resizes and saves.
func _test_size(where: String) -> void:
	var state: RefCounted = main.state
	state.settings.scale = 1.0
	if main.menu != null:
		main.menu.refresh()
	else:
		state.changed.emit()
	await _frames(3)
	var slider: HSlider = _named("size_slider")
	check(is_equal_approx(slider.value, 1.0) and _named("size_now").text.strip_edges() == "100%", "%s: thanh kích thước đứng ở cỡ đang dùng" % where)
	var rect := slider.get_global_rect()
	var spot := func(value: float) -> Vector2: return Vector2(rect.position.x + 5.0 + (rect.size.x - 10.0) * (value - 0.75) / 1.25, rect.get_center().y)
	_mouse(spot.call(1.0), true)
	for value: float in [1.1, 1.2, 1.3]:
		_slide(spot.call(value))
		await _frames(2)
	check(_named("size_now").text.strip_edges() == "130%" and is_equal_approx(state.settings.scale, 1.0) and is_same(_named("size_slider"), slider), "%s: đang kéo thì hiện 130%%, cửa sổ chưa đổi" % where)
	_mouse(spot.call(1.3), false)
	await _frames(3)
	check(is_equal_approx(state.settings.scale, 1.3) and is_equal_approx(_named("size_slider").value, 1.3), "%s: thả ra thì thành 130%%" % where)
	for step: Array in [[0.8, 0.8], [0.2, 0.75], [3.0, 2.0]]:
		_mouse(spot.call(state.settings.scale), true)
		_slide(spot.call(step[0]))
		_mouse(spot.call(step[0]), false)
		await _frames(3)
		check(is_equal_approx(state.settings.scale, step[1]) and _named("size_now").text.strip_edges() == "%d%%" % roundi(step[1] * 100.0), "%s: kéo tới %d%%" % [where, roundi(step[1] * 100.0)])


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	root.push_input(event, true)


func _slide(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)


func _meet_boss(Data: GDScript) -> void:
	main.state.stage = Data.STAGES_PER_NIGHT
	main.sim.restart_stage()
	main.sim.wave = Data.WAVES_PER_STAGE
	main.sim.night_title = false
	main.sim.timer = 0.0
	await _frames(2)


func _run() -> void:
	Slots = load("res://scripts/slots.gd")
	check(Slots.folder == "user://" and Slots.path(1) == "user://save.json", "ô 1 là file lưu cũ, tiến trình cũ còn nguyên")
	await _boot()
	check(main.menu != null and main.ui == null and main.slot == 0, "mở game thì vào menu chính")
	check(Slots.path(1).begins_with(FOLDER), "kiểm thử dùng thư mục lưu riêng")
	check(not main.menu._panel.visible and _hot(Vector2(300, 430)) and not _hot(Vector2(300, 100)), "chưa mở bảng thì phía trên cho click xuyên")
	var walked: float = main.sim.scroll
	await _frames(40)
	check(main.sim.scroll > walked and main.sim.enemies.is_empty(), "cả đội đi phía sau menu, không gặp quái")

	await _press("play")
	check(_hot(Vector2(300, 100)) and _fits(), "bấm Chơi thì hiện bảng ô lưu %s" % main.menu._panel.get_combined_minimum_size())
	check(_texts("Chơi mới") == 3 and _named("delete_1") == null, "ba ô đều trống")
	check(not FileAccess.file_exists(Slots.path(1)), "mới xem menu thì chưa tạo file lưu")

	# Slot 2: new game, has progress, back to menu.
	await _press("play_2")
	check(main.menu == null and main.ui != null and main.slot == 2 and main.state.gold == 0.0, "ô trống thì bắt đầu lượt chơi mới")
	check(FileAccess.file_exists(Slots.path(2)) and not FileAccess.file_exists(Slots.path(1)), "chỉ tạo file của ô đã chọn")
	main.state.heroes[0].level = 50
	main.state.heroes[0].realm = 1
	main.state.best_depth = 60
	main.state.go_to(12)
	main.state.gold = 321.0
	main.state.played = 7200.0
	main.state.settings.scale = 1.25
	main.ui.open_tab(4)
	await _frames(4)
	check(main.ui._panel.size == Vector2(560, 276), "bảng Cài đặt có nút mới vẫn vừa khung %s" % main.ui._panel.size)
	await _test_size("trong trận")
	main.state.settings.scale = 1.25
	await _press("main_menu")
	check(main.menu != null and main.ui == null and main.slot == 0, "nút Về menu chính")
	check(is_equal_approx(main.state.settings.scale, 1.25), "kích thước game giữ nguyên khi về menu")
	await _press("play")
	check(_texts("2-2 · ") >= 1 and _named("delete_2") != null and _named("delete_1") == null, "thẻ ô 2 hiện nơi đang chơi")
	check(_fits(), "bảng có ô lưu vẫn vừa khung %s" % main.menu._panel.get_combined_minimum_size())

	# Slot 3 is separate from slot 2.
	await _press("play_3")
	check(main.slot == 3 and main.state.night == 1 and int(main.state.heroes[0].level) == 1, "ô 3 bắt đầu từ đầu, không dính ô 2")
	check(main.state.played < 60.0, "ô mới đếm thời gian từ 0")
	check(is_equal_approx(main.state.settings.scale, 1.25), "ô mới dùng chung kích thước game")
	main._leave_game()
	await _frames(3)
	await _press("play")
	await _press("play_2")
	check(main.slot == 2 and main.state.night == 12 and int(main.state.heroes[0].level) == 50 and main.state.gold >= 321.0, "nạp lại đúng ô 2")
	check(main.state.played >= 7200.0 and main.state.played < 7260.0, "mỗi ô nhớ thời gian chơi riêng, ở menu thì không tính")
	main._leave_game()
	await _frames(3)

	# Background music: the menu and the battle each have their own piece, adjusted separately, and the chosen level is remembered.
	var music: AudioStreamPlayer = main._players.menu
	var battle: AudioStreamPlayer = main._players.battle
	var fierce: AudioStreamPlayer = main._players.boss
	check(music.stream.resource_path.ends_with("menu.wav") and battle.stream.resource_path.ends_with("battle.wav") and fierce.stream.resource_path.ends_with("boss.wav"), "ba bài nhạc khác nhau")
	for player: AudioStreamPlayer in [music, battle, fierce]:
		var tune: AudioStreamWAV = player.stream
		check(tune.loop_mode == AudioStreamWAV.LOOP_FORWARD and tune.loop_begin == 0 and is_equal_approx(tune.loop_end / float(tune.mix_rate), tune.get_length()), "nhạc lặp trọn bài, dài %.1f giây" % tune.get_length())
	await _frames(45)
	check(music.playing and is_equal_approx(music.volume_linear, 0.25) and not battle.playing, "menu chỉ có nhạc menu, ở mức mặc định 50%")
	await _press("settings")
	check(_named("music_50").button_pressed, "nút âm lượng hiện mức đang dùng")
	await _test_size("menu")
	await _press("music_100")
	await _frames(8)
	check(is_equal_approx(music.volume_linear, 1.0) and _named("music_100").button_pressed and not _named("music_50").button_pressed, "tăng âm lượng lên 100%")
	await _press("music_0")
	await _frames(8)
	check(not music.playing, "tắt nhạc thì dừng hẳn")
	await _press("music_25")
	await _frames(8)
	check(music.playing and is_equal_approx(music.volume_linear, 0.0625), "bật lại ở mức 25%")
	await _press("play")
	await _press("play_3")
	await _frames(10)
	check(music.playing and battle.playing, "vào trận thì hai bài chuyển dần sang nhau")
	await _frames(35)
	check(main.ui != null and not music.playing and is_equal_approx(main.state.settings.music, 0.25), "vào trận thì nhạc menu nhỏ dần rồi dừng")
	check(battle.playing and is_equal_approx(battle.volume_linear, 0.25), "trong trận có nhạc riêng ở mức mặc định 50%")
	main.ui.open_tab(4)
	await _frames(4)
	check(_named("music_50").button_pressed, "Cài đặt trong trận hiện mức của nhạc trận, không phải nhạc menu")
	await _press("music_0")
	await _frames(8)
	check(not battle.playing, "tắt nhạc trong trận")
	await _press("music_75")
	await _frames(8)
	check(battle.playing and is_equal_approx(battle.volume_linear, 0.5625) and is_equal_approx(main.state.settings.music, 0.25), "chỉnh nhạc trận không đổi nhạc menu")
	await _test_sfx()
	await _test_boss_music(battle, fierce)
	main._toggle_window()
	await _frames(45)
	check(not battle.playing, "ẩn trận đánh thì nhạc dừng")
	main._toggle_window()
	await _frames(45)
	check(battle.playing and is_equal_approx(battle.volume_linear, 0.5625), "hiện lại thì nhạc trở lại đúng mức")
	main._leave_game()
	await _frames(45)
	check(main.sounds.sim == null, "về menu thì không nghe trận đánh nữa")
	check(music.playing and is_equal_approx(music.volume_linear, 0.0625) and not battle.playing, "về menu thì đổi lại nhạc menu, đúng mức")

	# Settings in the menu: change language, and it persists after reopening the game.
	await _press("settings")
	check(_fits(), "bảng cài đặt vừa khung")
	await _press("lang_EN")
	check(_named("play").text == "Play" and main.state.settings.lang == "EN", "đổi sang tiếng Anh ngay trong menu")
	main.free()
	await _boot()
	check(_named("play").text == "Play", "mở lại game thì nhớ ngôn ngữ đã chọn trong menu")
	check(is_equal_approx(main.state.settings.music, 0.25) and is_equal_approx(main.state.settings.battle_music, 0.75) and is_equal_approx(main.state.settings.sfx, 0.25), "mở lại game thì nhớ cả ba mức âm lượng")
	await _press("play")
	check(_fits(), "ô lưu bằng tiếng Anh vừa khung")
	await _press("play_2")
	check(main.state.settings.lang == "EN" and main.state.night == 12, "vào ô có sẵn vẫn giữ ngôn ngữ vừa chọn")
	check(is_equal_approx(main.state.settings.battle_music, 0.75), "mức nhạc trận dùng chung cho mọi ô")
	main._leave_game()
	await _frames(3)
	await _press("settings")
	await _press("lang_VI")

	# The panel flips below when the game is near the top of the screen.
	main._on_flipped(true)
	await _press("play")
	check(main.menu._panel.position.y > main.menu._bar.position.y and main.view.position.y == 129.0, "lật bảng xuống dưới")
	main._on_flipped(false)

	# Delete must be pressed twice, and deletes only that slot.
	await _press("delete_2")
	check(FileAccess.file_exists(Slots.path(2)) and _named("delete_2").text == "Bấm lại để xoá" and _fits(), "xoá ô phải xác nhận")
	await _press("delete_2")
	check(not FileAccess.file_exists(Slots.path(2)) and FileAccess.file_exists(Slots.path(2) + ".deleted"), "xoá ô 2, còn bản dự phòng")
	check(FileAccess.file_exists(Slots.path(3)) and _named("delete_2") == null and _named("delete_3") != null, "ô 3 không bị ảnh hưởng")

	# Corrupt file: just viewing leaves it alone, a new game keeps it as a .bad copy.
	var file := FileAccess.open(Slots.path(1), FileAccess.WRITE)
	file.store_string("{hỏng")
	file.close()
	main.open_menu()
	await _frames(3)
	await _press("play")
	check(_texts("Không đọc được") == 1 and FileAccess.file_exists(Slots.path(1)) and _fits(), "file hỏng thì báo trên thẻ, không đụng vào file")
	await _press("play_1")
	check(main.slot == 1 and FileAccess.file_exists(Slots.path(1) + ".bad"), "chơi mới trên ô hỏng thì giữ bản .bad")

	_test_adopt()
	print("RESULT: ", "OK" if failures == 0 else "%d FAILED" % failures)
	main.free()
	_clean()
	DirAccess.remove_absolute(FOLDER)
	quit(mini(failures, 1))


func _boot() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.add_child(main)
	await _frames(3)


func _face() -> Control:
	return main.menu if main.menu != null else main.ui


func _named(id: String) -> Control:
	return _face().find_child(id, true, false)


func _texts(text: String) -> int:
	return _face().find_children("*", "", true, false).filter(
		func(node: Node) -> bool: return (node is Label or node is Button) and node.is_visible_in_tree() and node.text.contains(text)).size()


func _hot(point: Vector2) -> bool:
	return _face().hot_rects().any(func(rect: Rect2) -> bool: return rect.has_point(point))


## The content doesn't push the panel beyond the frame.
func _fits() -> bool:
	var need: Vector2 = main.menu._panel.get_combined_minimum_size()
	return need.x <= main.menu._panel.size.x and need.y <= 276.0 and main.menu._panel.size.y == 276.0


func _press(id: String) -> void:
	var button := _named(id)
	if button == null:
		check(false, "không thấy nút '%s'" % id)
		return
	var at := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		root.push_input(event, true)
		await _frames(1)
	await _frames(3)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
