extends SceneTree
## Run (needs a real display): godot --path . --script res://tests/drag_test.gd -- --profile=dragtest
## Drags the real window with a fake mouse, without touching the user's cursor.

const SAVE := "user://save_dragtest.json"

var failures := 0
var main: Node
var mouse := Vector2i.ZERO
var held := false


func check(ok: bool, label: String) -> void:
	print("ok   " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func _initialize() -> void:
	DirAccess.remove_absolute(SAVE)
	_run()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	var bar: TaskbarProbe = TaskbarProbe.new(main)
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
	check(bar.foot() == area.end.y, "bắt đầu trên taskbar")
	check(bar.covers(Vector2(400, 350)), "trận đánh luôn hiện, không phụ thuộc chuột")
	check(not bar.covers(Vector2(100, 100)), "vùng trống phía trên không chặn chuột")

	# Drag from the middle of the battle to the middle of the screen, in several steps.
	main.taskbar.pointer = func() -> Array: return [mouse, held]
	var start := root.position
	mouse = start + Vector2i(400, 350)
	await _press(Vector2(400, 350))
	check(main.taskbar.dragging, "giữ chuột trên trận đánh thì bắt đầu kéo")
	var age: float = main.sim.heroes[0].age
	var followed := true
	for i in 30:
		mouse += Vector2i(5, -9)
		await _frames(1)
		followed = followed and root.position == mouse - Vector2i(400, 350)
	check(followed, "cửa sổ bám theo chuột từng khung hình")
	check(main.sim.heroes[0].age - age > 0.5, "game vẫn chạy khi đang kéo (%.2f giây)" % (main.sim.heroes[0].age - age))
	await _release()
	check(root.position == start + Vector2i(150, -270) and not main.state.settings.docked, "thả ở đâu nằm yên ở đó")
	await create_timer(2.3).timeout
	check(root.position == start + Vector2i(150, -270), "không tự nhảy về taskbar")

	# Up against the top of the screen: the panel flips below and stays on screen.
	await _drag_by(Vector2(300, 427), Vector2i(0, -2000))
	check(main.taskbar.flipped and root.position.y == area.position.y, "ở đỉnh màn hình thì lật bảng xuống dưới")
	main.ui.open_tab(3)
	await _frames(4)
	check(bar.covers(Vector2(400, 300)) and bar.covers(Vector2(400, 60)), "bảng và trận đánh đều hiện")
	await _shot("flipped")
	main.ui.open_tab(3)

	# Reloading from the save file keeps the same position.
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE)).settings
	check(saved.docked == false and int(saved.y) == int(main.state.settings.y), "nhớ vị trí trong file lưu")

	# Dragged down near the taskbar, it snaps to it.
	await _drag_by(Vector2(300, 60), Vector2i(-100, area.end.y - bar.foot() - 15))
	check(main.state.settings.docked and bar.foot() == area.end.y, "thả gần taskbar thì dính vào taskbar")
	check(not main.taskbar.flipped, "bảng trở lại phía trên")
	await _shot("docked")
	print("RESULT: ", "OK" if failures == 0 else "%d FAILED" % failures)
	DirAccess.remove_absolute(SAVE)
	quit(mini(failures, 1))


class TaskbarProbe:
	var main: Node

	func _init(node: Node) -> void:
		main = node

	func foot() -> int:
		return main.get_window().position.y + main.taskbar._foot()

	func covers(point: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(point, main.get_window().mouse_passthrough_polygon)


func _drag_by(from: Vector2, offset: Vector2i) -> void:
	mouse = root.position + Vector2i(from)
	await _press(from)
	mouse += offset
	await _frames(3)
	await _release()


func _press(at: Vector2) -> void:
	held = true
	_button(at, true)
	await _frames(1)


func _release() -> void:
	held = false
	_button(Vector2(400, 350), false)
	await _frames(4)


func _button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	root.push_input(event, true)


func _shot(label: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--out=").path_join(label + ".png"))


func _frames(count: int) -> void:
	for i in count:
		await process_frame
