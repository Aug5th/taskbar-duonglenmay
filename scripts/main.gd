extends Node
## Game entry point: opens the main menu, then wires up the state, battle, UI and window.
##
## Test arguments (after "--"), most of which go straight into the battle (DIRECT_ARGS):
##   --menu=N          still open the main menu, at page N (1 = save slots, 2 = settings)
##   --slot=N          go straight into save slot N
##   --saves=name      read and write save slots in this subfolder, leaving the real files untouched
##   --profile=name    use a separate save file
##   --tab=N           open a panel on start
##   --lang=EN         choose the language (column name in the localization file)
##   --skip=seconds    fast-forward through a stretch first
##   --team=anh,trieu  choose the lineup
##   --start=scene,stage,wave  jump straight to an enemy wave (scenes are numbered continuously, 11 = 2-1)
##   --tower=floor,wave  jump into the tower at any floor, opening it if needed
##   --secret=realm,scene,stage,wave  jump into a secret realm (0 to 4), ignoring requirements
##   --shot=path  capture the window then quit (waits --shotdelay seconds, default 3)

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const State := preload("res://scripts/state.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const BattleView := preload("res://scripts/battle_view.gd")
const Ui := preload("res://scripts/ui.gd")
const Menu := preload("res://scripts/menu.gd")
const Slots := preload("res://scripts/slots.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Sprites := preload("res://scripts/sprites.gd")
const TaskbarWindow := preload("res://scripts/taskbar_window.gd")

## Background music: [track, volume setting name]. Boss music follows the battle music volume.
const MUSIC := {
	"menu": [preload("res://audio/menu.wav"), "music"],
	"battle": [preload("res://audio/battle.wav"), "battle_music"],
	"boss": [preload("res://audio/boss.wav"), "battle_music"],
}
## When changing tracks, or hiding or showing the battle, the music crossfades over this many seconds.
const MUSIC_FADE := 1.2
const AUTOSAVE_SECONDS := 20.0
## With any of these arguments, go straight into the battle, skipping the main menu.
const DIRECT_ARGS: Array[String] = ["profile", "slot", "tab", "skip", "team", "start", "secret", "tower", "shot"]

var state: State
var sim: Sim
var view: BattleView
## The interface being shown: ui while playing, menu at the main menu; the other one is null.
var ui: Ui
var menu: Menu
var taskbar: TaskbarWindow
## Save slot being played, 0 at the main menu or when using a separate save file.
var slot := 0
var _args := {}
var _layer: CanvasLayer
var _players := {}
var _fades := {}
var sounds: Sounds
## Track currently playing, "" is silence.
var _song := ""
## Position of the battle music when a boss appeared, so it resumes afterwards instead of restarting.
var _battle_at := 0.0
var _save_timer := 0.0
var _tray: StatusIndicator
var _tray_menu: PopupMenu


func _ready() -> void:
	_args = _parse_args()
	Engine.max_fps = 30
	get_tree().auto_accept_quit = false
	get_viewport().transparent_bg = true
	if _args.has("saves"):
		Slots.folder = "user://%s" % str(_args.saves).validate_filename()
		DirAccess.make_dir_recursive_absolute(Slots.folder)
	else:
		Slots.adopt_old()

	_layer = CanvasLayer.new()
	add_child(_layer)
	for song: String in MUSIC:
		_players[song] = AudioStreamPlayer.new()
		_players[song].stream = MUSIC[song][0]
		add_child(_players[song])
	sounds = Sounds.new()
	add_child(sounds)
	taskbar = TaskbarWindow.new()
	add_child(taskbar)
	taskbar.flipped_changed.connect(_on_flipped)
	if not _args.has("menu") and DIRECT_ARGS.any(func(key: String) -> bool: return _args.has(key)):
		_play_direct()
	else:
		open_menu()
		if _args.has("menu"):
			menu.open(int(_args.menu))
	_add_tray_icon()
	if not taskbar.embedded:
		DisplayServer.set_icon(_app_icon())
	if _args.has("shot"):
		_take_shot(str(_args.shot), float(_args.get("shotdelay", 3.0)))


# --- Main menu and battle -----------------------------------------------------

## Main menu, with the team of the most recently played slot walking behind it.
func open_menu() -> void:
	_clear_screen()
	slot = 0
	var slots := Slots.read_all()
	var last := Slots.latest(slots)
	# A separate copy for the backdrop, so the menu does not modify the data shown on the cards.
	state = Slots.read(last).state if last > 0 else State.new()
	state.save_path = ""
	Slots.load_shared(state.settings)
	state.settings.collapsed = false
	state.settings.backdrop = true
	_use_language()
	_show_battle()
	view.hide_title()

	menu = Menu.new()
	_layer.add_child(menu)
	menu.setup(state, slots)
	_show_face(menu)
	state.changed.connect(_save)
	menu.play_requested.connect(play)
	menu.quit_requested.connect(_quit)
	menu.dock_requested.connect(_save)
	menu.screen_requested.connect(_save)
	menu.layout_changed.connect(_save)
	menu.language_changed.connect(_save)
	menu.music_changed.connect(_on_volume_picked)


## Play a save slot: load it if it exists; an empty slot starts a new run.
func play(new_slot: int) -> void:
	var shared := Slots.pick_shared(state.settings)
	slot = new_slot
	_start_game(Slots.path(new_slot), shared)
	_save()


## Go straight into the battle from command line arguments, bypassing the menu.
func _play_direct() -> void:
	var path := Slots.path(1)
	if _args.has("profile"):
		path = "user://save_%s.json" % str(_args.profile).validate_filename()
	elif _args.has("slot"):
		slot = clampi(int(_args.slot), 1, Slots.COUNT)
		path = Slots.path(slot)
	_start_game(path, {})
	if _args.has("skip"):
		for i in int(float(_args.skip) * 30.0):
			sim.step(1.0 / 30.0)
	if _args.has("start"):
		var at := str(_args.start).split(",")
		state.best_depth = maxi(state.best_depth, Data.depth(int(at[0]), int(at[1])))
		state.night = int(at[0])
		state.stage = int(at[1])
		sim.restart_stage()
		sim.wave = int(at[2])
	if _args.has("secret"):
		var at := str(_args.secret).split(",")
		state.secret = int(at[0])
		state.secret_scene = int(at[1])
		state.secret_stage = int(at[2])
		sim.restart_stage()
		sim.wave = int(at[3])
	if _args.has("tower"):
		var at := str(_args.tower).split(",")
		state.best_depth = Data.depth(Data.LAST_NIGHT + 1, 1)
		state.tower = int(at[0])
		state.tower_best = maxi(state.tower_best, state.tower - 1)
		sim.restart_stage()
		sim.wave = int(at[1])
	if _args.has("tab"):
		ui.open_tab(int(_args.tab))


## shared: the shared settings in use at the menu, overriding the older ones stored in the save file.
func _start_game(path: String, shared: Dictionary) -> void:
	_clear_screen()
	state = State.new()
	state.save_path = path
	var reward := state.load_game()
	if not shared.is_empty():
		state.settings.merge(shared, true)
		state.settings.collapsed = false
	_use_language()
	if _args.has("team"):
		state._load_team(Array(str(_args.team).split(",")))
	_show_battle()
	state.changed.connect(sim.refresh_stats)
	sounds.listen(sim, state)

	ui = Ui.new()
	_layer.add_child(ui)
	ui.setup(state, sim)
	_show_face(ui)
	ui.quit_requested.connect(_quit)
	ui.menu_requested.connect(_leave_game)
	ui.reset_requested.connect(_reset)
	ui.music_changed.connect(_on_volume_picked)
	ui.sfx_changed.connect(_on_sfx_picked)
	_save_timer = 0.0
	if not reward.is_empty():
		ui.notice(Loc.t("NOTICE_AWAY") % [reward.hours, Data.fmt(reward.gold)])
	elif Engine.is_embedded_in_editor():
		view.backdrop = true
		ui.notice(Loc.t("NOTICE_EMBED"))


func _leave_game() -> void:
	sim.claim_box()
	_save()
	open_menu()


func _clear_screen() -> void:
	sounds.hush()
	for node: Node in [view, ui, menu]:
		if node != null:
			node.queue_free()
	view = null
	ui = null
	menu = null


func _show_battle() -> void:
	sim = Sim.new(state)
	view = BattleView.new()
	add_child(view)
	view.setup(sim)


## Connect the window to the newly built interface; Ui and Menu have these signals in common.
func _show_face(face: Control) -> void:
	_battle_at = 0.0
	_on_flipped(taskbar.flipped)
	taskbar.setup(state, face.hot_rects)
	face.drag_requested.connect(taskbar.start_drag)
	face.screen_requested.connect(taskbar.next_screen)
	face.dock_requested.connect(taskbar.dock)
	face.layout_changed.connect(_apply_layout)
	face.language_changed.connect(_apply_language)
	_apply_layout()
	_apply_language()


func _on_volume_picked() -> void:
	_save()
	_update_music(0.1)


## Preview one slash at the volume just chosen.
func _on_sfx_picked() -> void:
	_save()
	sounds.play("slash")


## A boss has its own music from when it appears until it falls, or the whole team falls. Silent if the battle is hidden.
func _wanted_song() -> String:
	if menu != null:
		return "menu"
	if state.settings.collapsed:
		return ""
	return "boss" if sim.boss() != null and sim.phase != Sim.Phase.WIPED else "battle"


func _update_music(seconds: float) -> void:
	_song = _wanted_song()
	for song: String in MUSIC:
		_fade(song, state.settings[MUSIC[song][1]] if song == _song else 0.0, seconds)


## Fade a track toward a volume level (0..1); at 0 it stops completely.
func _fade(song: String, volume: float, seconds: float) -> void:
	var player: AudioStreamPlayer = _players[song]
	if _fades.has(song):
		_fades[song].kill()
		_fades.erase(song)
	if volume <= 0.0 and not player.playing:
		return
	if not player.playing:
		player.volume_linear = 0.0
		player.play(_battle_at if song == "battle" else 0.0)
		if song == "boss":
			# Start right away, without fading in, so the opening gong is heard in full.
			player.volume_linear = volume * volume
	# Hearing is logarithmic, so square it to make 50% actually sound half as loud.
	var fade := create_tween()
	_fades[song] = fade
	fade.tween_property(player, "volume_linear", volume * volume, seconds)
	if volume <= 0.0:
		fade.tween_callback(func() -> void:
			if song == "battle":
				_battle_at = player.get_playback_position()
			player.stop())


## --lang only applies when the game starts; after that the player's choice is used.
func _use_language() -> void:
	state.settings.lang = Loc.use(str(_args.get("lang", state.settings.lang)))
	_args.erase("lang")


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	if menu != null:
		# The team keeps walking and never meets enemies.
		sim.timer = 1.0
		sim.step(dt)
		view.advance(dt, dt)
		_follow_music()
		return
	# After the machine sleeps and wakes, one frame can last hours; do not count that time.
	state.played += minf(delta, 1.0)
	state.auto_train()
	state.tend_nest()
	var speed := 1 if sim.is_cinematic() else int(state.settings.speed)
	for i in speed:
		sim.step(dt)
	if view.visible:
		view.advance(dt * speed, dt)
	_follow_music()
	_save_timer += delta
	if _save_timer >= AUTOSAVE_SECONDS:
		_save_timer = 0.0
		_save()


func _follow_music() -> void:
	if _wanted_song() != _song:
		_update_music(MUSIC_FADE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


## Write the slot being played, along with the shared settings. At the menu there are only shared settings.
func _save() -> void:
	state.save()
	if slot > 0 or menu != null:
		Slots.save_shared(state.settings)


## Move the panel: above the battle, or below it when the game is close to the top of the screen.
func _on_flipped(flipped: bool) -> void:
	var face: Control = menu if menu != null else ui
	face.set_flipped(flipped)
	view.position = Vector2(0, face.bar_top() + 1.0)


func _apply_layout() -> void:
	view.visible = not state.settings.collapsed
	view.backdrop = state.settings.backdrop
	taskbar.place()


func _toggle_window() -> void:
	if ui == null:
		return
	state.settings.collapsed = not state.settings.collapsed
	ui.refresh_collapse()
	_apply_layout()


func _reset() -> void:
	state.reset()
	sim.refresh_stats()
	sim.restart_stage()
	_save()


func _quit() -> void:
	sim.claim_box()
	_save()
	get_tree().quit()


func _add_tray_icon() -> void:
	if taskbar.embedded or not DisplayServer.has_feature(DisplayServer.FEATURE_STATUS_INDICATOR):
		return
	var menu := PopupMenu.new()
	_tray_menu = menu
	menu.add_item("", 0)
	menu.add_item("", 1)
	menu.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			_toggle_window()
		else:
			_quit())
	add_child(menu)
	var tray := StatusIndicator.new()
	_tray = tray
	tray.icon = ImageTexture.create_from_image(_app_icon())
	add_child(tray)
	tray.menu = tray.get_path_to(menu)
	_apply_language()


## Text outside the game window: title, system tray menu and tooltip.
func _apply_language() -> void:
	if not taskbar.embedded:
		get_window().title = Loc.t("GAME_TITLE")
	if _tray != null:
		_tray.tooltip = Loc.t("GAME_TITLE")
		_tray_menu.set_item_text(0, Loc.t("UI_TRAY_TOGGLE"))
		_tray_menu.set_item_text(1, Loc.t("UI_QUIT"))
		_tray_menu.set_item_disabled(0, ui == null)


## Square 64x64 icon taken from Ling Wei's sprite.
func _app_icon() -> Image:
	var art := Sprites.frames("kiem")[0].get_image()
	var side := maxi(art.get_width(), art.get_height())
	var icon := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	icon.blit_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), (Vector2i(side, side) - art.get_size()) / 2)
	icon.resize(64, 64, Image.INTERPOLATE_NEAREST)
	return icon


func _take_shot(path: String, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	_quit()


func _parse_args() -> Dictionary:
	var result := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		result[parts[0]] = parts[1] if parts.size() > 1 else ""
	return result
