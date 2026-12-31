extends Control
## Control bar under the heroes' feet and the Team / Bag / Map / Settings panel.

signal drag_requested
signal screen_requested
signal dock_requested
signal layout_changed
signal reset_requested
signal quit_requested
signal menu_requested
signal language_changed
signal music_changed
signal sfx_changed

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const State := preload("res://scripts/state.gd")
const Sim := preload("res://scripts/battle_sim.gd")
const Sprites := preload("res://scripts/sprites.gd")
const Skills := preload("res://scripts/skills.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Legacy := preload("res://scripts/legacy.gd")
const Tower := preload("res://scripts/tower.gd")
const Relics := preload("res://scripts/relics.gd")
const RelicArt := preload("res://scripts/relic_art.gd")
const Companions := preload("res://scripts/companions.gd")
const Gems := preload("res://scripts/gems.gd")
const GemArt := preload("res://scripts/gem_art.gd")

const TaskbarWindow := preload("res://scripts/taskbar_window.gd")
const BAR_HEIGHT := TaskbarWindow.BAR_HEIGHT
const STRIP_HEIGHT := TaskbarWindow.STRIP_HEIGHT
const PANEL_SIZE := Vector2(560, 276)
## Team, Bag and Cave Abode need more room.
const WIDE := 712.0
const ICON_SIZE := 32
const INK := Color("e9efe2")
const DIM := Color("93a59f")
const GOLD := Color("ffd75e")
const GOOD := Color("8fe07a")
const BAD := Color("f08a7a")
const TABS: Array[String] = ["UI_TAB_TEAM", "UI_TAB_BAG", "UI_TAB_CAVE", "UI_TAB_MAP", "UI_TAB_SETTINGS"]
enum Tab { TEAM, BAG, CAVE, MAP, SETTINGS }
## The pages of the Cave Abode.
enum Cave { GARDEN, ALCHEMY, PEN }
## The bag's three compartments.
enum Pocket { GEAR, GOODS, PILLS }
## Width of the text area to the right of the stele, and how long a treasure takes to become clear (seconds).
const RELIC_WIDTH := 440.0
const RELIC_CLEAR := 1.4
## Size of a gem slot, and the frame of the chosen one.
const GEM_CELL := Vector2(34, 38)
const CHOSEN := Color("6fe0ff")
## Side of a treasure slot next to the battle, and the distance to the edge.
const DOCK_SIDE := 30.0
const DOCK_GAP := 3.0
## Hotkeys for the treasure slots on PC, from top to bottom.
const DOCK_KEYS: Array[Array] = [[KEY_1, KEY_KP_1], [KEY_2, KEY_KP_2], [KEY_3, KEY_KP_3]]
## How long until the furnace lid opens (seconds).
const BREW_TIME := 2.4
## Guide pages shown the first time someone reaches Peak: [title, picture, colour, content].
const GUIDE: Array[Array] = [
	["GUIDE_PEAK_TITLE", "pill", "7fe0a0", "GUIDE_PEAK_TEXT"],
	["UI_SECRET", "core", "8fe0c0", "GUIDE_SECRET_TEXT"],
	["UI_GARDEN", "seed", "6fd88a", "GUIDE_GARDEN_TEXT"],
	["UI_ALCHEMY", "furnace", "ffb06a", "GUIDE_ALCHEMY_TEXT"],
]

## Behind a pet in the Spirit Pen: top and bottom of the sky, and the ground, by species.
const PEN_LANDS: Array[Array] = [
	["6fa8b8", "bfe0d0", "5f9f6a"], ["1c2347", "3a4a7a", "3a5a62"], ["e8b878", "f8e4b8", "c89a5a"],
	["1f5f88", "5fb4d0", "4a7f8a"], ["2f5a48", "8fbf7a", "4f7a3f"], ["4a2030", "c8603a", "5a3034"],
]

static var _shared_theme: Theme

var state: State
var sim: Sim
var tab := -1
## Gem pinned in the bag, empty if none is pinned.
var _picked: Dictionary = {}
## Filters of the bag: a set ("" is any), a slot (0 is any), only gems that make someone stronger, and the hero it is
## judging for (-1 is the first of the team).
var _bag_set := ""
var _bag_slot := 0
var _only_better := false
var _aim := -1
## Merging in the bag, and the gems picked for it.
var _fusing := false
var _fuse: Array = []
## Buttons that break up gems and wait for a second click: all spare ones, and the pinned one.
var _scrap_sure := false
var _scrap_one := false
## Set being considered for a gem from the tower.
var _wild_pick := ""
## Gem shown on the right of the bag: the one under the mouse, or the pinned one.
var _shown := -1
var _side: VBoxContainer
## Things that can be hovered: {node, index (in bag, or -1), and tip (lines) or gem and note}. side: it belongs to
## the right of the bag.
var _hover: Array[Dictionary] = []
var _tip: PanelContainer
var _tip_node: Control
var _mouse_inside := true
## Tests can replace this function to fake the mouse position.
var pointer: Callable = get_global_mouse_position
## Team slot for which a hero is being picked, -1 if none.
var _filling := -1
## Page of the benched list: a fully geared card is up to 219 pixels wide, so each page fits only three heroes.
var _bench_page := 0
const BENCH_SHOWN := 3
## Hero whose ring of gems is open, -1 if not open, and the chosen slot.
var _ring_who := -1
var _ring_slot := 1
## When a gem was last enhanced (milliseconds) and the sub-stat that changed (-1 is none), so they flash.
var _forged := -1000
var _ring_flash := -1
## Hero whose skill tree is open, -1 if not open.
var _tree := -1
## Selected skill slot, and the slot shown in the description area (the one under the mouse or the selected one).
var _skill_pick := ""
var _skill_shown := ""
## The talent slot on the skill tree: available from the start, takes no points.
const INNATE := "innate"
## Chapter and scene being viewed on the map, and the gem being looked for ("" is any set, 0 is any slot).
var _view_chapter := 1
var _view_scene := 1
var _seek_set := ""
var _seek_slot := 0
## The Map is open on the Stele page, the index of the treasure being viewed, the items that just became clearer
## ({index: old level}) and the time they started becoming clear (seconds).
var _map_stele := false
var _relic_pick := -1
var _relic_fresh: Dictionary = {}
var _relic_since := 0.0
## The Map is open on the secret realm section, and the secret realm being viewed.
var _map_secret := false
## The Map is open on the tower page, and the floor picked to enter from.
var _map_tower := false
var _view_floor := 1
var _view_secret := 0
## Open bag compartment, and the item pinned in the materials or pills compartment.
var _pocket := Pocket.GEAR
var _goods_pick: Dictionary = {}
var _goods_shown: Dictionary = {}
## Sell button waiting for a second click to confirm: "pill" or "kind", "" if none.
var _goods_confirm := ""
## Page of the Cave Abode being shown, and the pill type being viewed.
var _cave := Cave.GARDEN
var _pill := 0
## Pet being viewed in the Spirit Pen, and the one waiting for a second click to be released (-1 is none).
var _pet_pick := 0
var _pen_sure := -1
## When a pet last hatched or evolved (milliseconds), so it flashes.
var _pen_shine := -10000
## Result of the latest aptitude re-roll: {line, grade, up}.
var _wash_note: Dictionary = {}
## Pill type in the furnace (-1 is an empty furnace), time spent brewing, and the last result.
var _brewing := -1
var _brew_time := 0.0
var _brew_result := ""
var _brew_ok := false
## Hero whose breakthrough page is open, and the guide page being read (-1 if not open).
var _breaking := -1
var _guide := -1
var _quest: Button
## The choices in the Grounds of Inheritance, laid over the battle strip.
var _choices: Control
## The team's treasure slots at the bottom-left of the battle strip, their info box, and the hovered slot (-1 is none).
var _dock: Control
var _dock_tip: PanelContainer
var _dock_seen := ""
## Team and treasures at the time the slots were built; rebuild when they change.
var _dock_key := ""
var _confirm_reset := false
var _dirty := true
## Scroll positions of the lists just before the latest panel rebuild, by list name.
var _scrolls: Dictionary = {}
var _bar: Panel
var _grab_area: Control
var _flipped := false
var _stage_label: Label
var _gold_label: Label
var _notice_label: Label
var _dots: Control
var _tab_buttons: Array[Button] = []
var _collapse: Button
var _climb: Button
## The spirit stone purse is full.
var _brim := false
var _panel: PanelContainer
var _content: VBoxContainer
var _notice_time := 0.0
var _live: Array[Callable] = []


func setup(new_state: State, new_sim: Sim) -> void:
	state = new_state
	sim = new_sim
	theme = _make_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The window takes keyboard input, so don't let Space or Enter press the just-clicked button again (train, sell, start over).
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_bar()
	_build_panel()
	get_window().mouse_entered.connect(func() -> void: _mouse_inside = true)
	get_window().mouse_exited.connect(func() -> void: _mouse_inside = false)
	state.changed.connect(func() -> void: _dirty = true)
	state.notice.connect(notice)


func notice(text: String) -> void:
	_notice_label.text = text
	_notice_time = 4.0


## The areas that must receive the mouse; elsewhere clicks pass through to the application underneath.
func hot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [_bar.get_global_rect()]
	if _panel.visible:
		rects.append(_panel.get_global_rect())
	return rects


## Top of the bottom bar, which is also the ground of the battle.
func bar_top() -> float:
	return STRIP_HEIGHT if _flipped else TaskbarWindow.BASE_SIZE.y - BAR_HEIGHT


func set_flipped(flipped: bool) -> void:
	_flipped = flipped
	var width := float(TaskbarWindow.BASE_SIZE.x)
	_place_panel()
	_bar.position = Vector2(0, bar_top())
	_bar.size = Vector2(width, BAR_HEIGHT)
	_grab_area.position = Vector2(0, bar_top() - STRIP_HEIGHT)
	_grab_area.size = Vector2(width, STRIP_HEIGHT)
	_quest.position = Vector2(4, bar_top() - STRIP_HEIGHT + 4.0)
	_choices.position = Vector2(0, bar_top() - STRIP_HEIGHT)
	_dock.position = Vector2(0, bar_top() - STRIP_HEIGHT)


func _place_panel() -> void:
	var width := WIDE if tab <= Tab.CAVE or _on_stele() or _on_road_map() else PANEL_SIZE.x
	_panel.size = Vector2(width, PANEL_SIZE.y)
	_panel.position = Vector2(TaskbarWindow.BASE_SIZE.x - width - 4.0, bar_top() + BAR_HEIGHT + 4.0 if _flipped else 4.0)


## Hold the left mouse button anywhere outside a button to drag the whole game.
func _on_grab_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		drag_requested.emit()


func open_tab(index: int) -> void:
	tab = -1 if tab == index else index
	_confirm_reset = false
	_picked = {}
	_shown = -1
	_bag_set = ""
	_bag_slot = 0
	_only_better = false
	_aim = -1
	_fusing = false
	_fuse = []
	_scrap_sure = false
	_scrap_one = false
	_wild_pick = ""
	_filling = -1
	_ring_who = -1
	_tree = -1
	_breaking = -1
	_guide = -1
	_goods_pick = {}
	_goods_shown = {}
	_brew_result = ""
	_pen_sure = -1
	_wash_note = {}
	_view_chapter = Data.chapter(state.night)
	_view_scene = Data.scene_of(state.night)
	_seek_set = ""
	_seek_slot = 0
	_map_stele = false
	_map_secret = state.secret >= 0
	_map_tower = state.tower > 0
	_view_floor = Tower.flight_start(state.tower) if state.tower > 0 else state.tower_door()
	_view_secret = maxi(0, state.secret)
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == tab)
	_panel.visible = tab >= 0
	_dirty = true


func _process(delta: float) -> void:
	if state == null:
		return
	_notice_time = maxf(0.0, _notice_time - delta)
	_notice_label.modulate.a = minf(1.0, _notice_time)
	var repeat := "" if state.settings.auto_advance else " " + Loc.t("UI_STAGE_REPEAT")
	if state.trial_hero >= 0:
		_stage_label.text = Loc.t("UI_TRIAL_LABEL") % int(state.heroes[state.trial_hero].trial.step)
		_climb.visible = true
		_climb.text = Loc.t("UI_TRIAL_LEAVE")
	elif state.tower > 0:
		_stage_label.text = "%s · %s" % [Loc.t("UI_TOWER_TAB"), Loc.t("UI_TOWER_FLOOR") % state.tower]
		_climb.visible = true
		_climb.text = Loc.t("UI_TOWER_LEAVE")
	elif state.secret >= 0:
		_stage_label.text = "%s %d · %d/%d" % [Loc.t(Alchemy.SECRETS[state.secret].name), state.secret_scene, state.secret_stage, Alchemy.STAGES]
		_climb.visible = true
		_climb.text = Loc.t("UI_SECRET_LEAVE")
	else:
		_stage_label.text = Loc.t("UI_STAGE_LABEL") % [Data.scene_label(state.night), repeat, state.stage, Data.STAGES_PER_NIGHT]
		_climb.visible = not state.settings.auto_advance and state.can_climb()
		_climb.text = Loc.t("UI_CLIMB") % Data.scene_label(state.night + 1)
	_step_brew(delta)
	_update_quest()
	_update_choices()
	_update_dock()
	var purse := state.purse()
	var brim := state.gold >= purse
	_gold_label.text = "%s/%s" % [Data.fmt(state.gold), Data.fmt(purse)]
	if brim != _brim:
		_brim = brim
		_gold_label.add_theme_color_override("font_color", BAD if brim else GOLD)
	_dots.queue_redraw()
	_tab_buttons[Tab.TEAM].queue_redraw()
	_tab_buttons[Tab.CAVE].queue_redraw()
	_tab_buttons[Tab.MAP].queue_redraw()
	# Don't rebuild the panel while the mouse is held down, or the click would be lost.
	if _dirty and _panel.visible and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dirty = false
		_rebuild()
	else:
		_update_hover()
	if _panel.visible:
		for update in _live:
			update.call()


# --- Theme ------------------------------------------------------------------

static func _box(color: Color, border := Color.TRANSPARENT, radius := 5, margin := 6.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = margin * 0.5
	box.content_margin_bottom = margin * 0.5
	return box


static func _make_theme() -> Theme:
	if _shared_theme != null:
		return _shared_theme
	var t := Theme.new()
	_shared_theme = t
	t.default_font_size = 12
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", _box(Color("1c1a26", 0.97), Color("8a6d3a"), 8, 10.0))
	t.set_stylebox("normal", "Button", _box(Color("302c3e"), Color("564c62")))
	t.set_stylebox("hover", "Button", _box(Color("3f3a52"), Color("c9a25a")))
	t.set_stylebox("pressed", "Button", _box(Color("d99a3a"), Color("ffd98a")))
	t.set_stylebox("hover_pressed", "Button", _box(Color("e6aa4a"), Color("ffe6ae")))
	t.set_stylebox("disabled", "Button", _box(Color("211f2c"), Color("35313f")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color("1b1a14"))
	t.set_color("font_hover_pressed_color", "Button", Color("1b1a14"))
	t.set_color("font_disabled_color", "Button", Color("647680"))
	t.set_stylebox("background", "ProgressBar", _box(Color("0f161d"), Color.TRANSPARENT, 2, 0.0))
	t.set_stylebox("fill", "ProgressBar", _box(Color("5fb8d9"), Color.TRANSPARENT, 2, 0.0))
	return t


# --- Bottom bar -------------------------------------------------------------

static func _bar_box() -> StyleBoxFlat:
	var box := _box(Color("24202e"), Color.TRANSPARENT, 0, 0.0)
	box.border_color = Color("4f9c7a")
	box.border_width_top = 4
	return box


func _build_bar() -> void:
	_bar = Panel.new()
	_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_bar.gui_input.connect(_on_grab_input)
	_bar.add_theme_stylebox_override("panel", _bar_box())
	add_child(_bar)
	_grab_area = Control.new()
	_grab_area.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_grab_area.gui_input.connect(_on_grab_input)
	add_child(_grab_area)
	_quest = _small_button("", "")
	_quest.name = "quest"
	_quest.add_theme_color_override("font_color", GOLD)
	_quest.pressed.connect(func() -> void:
		if state.next_breaker() >= 0:
			open_break(state.next_breaker())
		elif not state.stele_news.is_empty():
			_open_stele()
		else:
			_open_tower())
	add_child(_quest)
	_choices = Control.new()
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choices)
	_dock = Control.new()
	_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dock)
	_dock_tip = PanelContainer.new()
	_dock_tip.visible = false
	_dock_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dock_tip.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_dock_tip.add_theme_stylebox_override("panel", _box(Color("100f18", 0.95), Color("c9a25a"), 6, 9.0))
	_dock.add_child(_dock_tip)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_top = 5.0
	row.offset_left = 4.0
	row.offset_right = -4.0
	row.add_theme_constant_override("separation", 6)
	_bar.add_child(row)

	var grip := _small_button("↔", "")
	grip.mouse_default_cursor_shape = Control.CURSOR_MOVE
	grip.button_down.connect(func() -> void: drag_requested.emit())
	row.add_child(grip)
	_stage_label = _label("", 12, INK)
	row.add_child(_stage_label)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(4 + Data.WAVES_PER_STAGE * 12, 16)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	row.add_child(_dots)
	row.add_child(_icon("coin", 14))
	_gold_label = _label("0", 12, GOLD)
	_gold_label.custom_minimum_size.x = 96
	row.add_child(_gold_label)
	_notice_label = _label("", 11, Color("bfe3a8"))
	_notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice_label.clip_text = true
	row.add_child(_notice_label)
	_climb = _small_button("", "")
	_climb.add_theme_color_override("font_color", GOLD)
	_climb.pressed.connect(func() -> void:
		if state.trial_hero >= 0:
			state.leave_trial()
		elif state.tower > 0:
			state.leave_tower()
		elif state.secret >= 0:
			state.leave_secret()
		else:
			state.climb())
	row.add_child(_climb)
	for i in TABS.size():
		var button := _small_button(Loc.t(TABS[i]), "")
		button.toggle_mode = true
		button.pressed.connect(open_tab.bind(i))
		_tab_buttons.append(button)
		if i == Tab.TEAM:
			button.draw.connect(_draw_point_mark.bind(button))
		elif i == Tab.MAP:
			button.draw.connect(_draw_stele_mark.bind(button))
		elif i == Tab.CAVE:
			button.draw.connect(_draw_pen_mark.bind(button))
		row.add_child(button)
	_collapse = _small_button("", "")
	_collapse.pressed.connect(func() -> void:
		state.settings.collapsed = not state.settings.collapsed
		refresh_collapse()
		layout_changed.emit())
	row.add_child(_collapse)
	refresh_collapse()


## Yellow dot on the Team button when someone in the team has unspent skill points, or can learn an Ultimate.
func _draw_point_mark(button: Button) -> void:
	if state.team.any(func(i: int) -> bool: return state.free_points(i) > 0 or state.legacy_waiting(i)):
		button.draw_circle(Vector2(button.size.x - 4, 5), 3.5, Color("1b1a14"))
		button.draw_circle(Vector2(button.size.x - 4, 5), 2.5, GOLD)


## Yellow dot on the Map button when the Stele has something new not yet seen.
func _draw_stele_mark(button: Button) -> void:
	if not state.stele_news.is_empty():
		button.draw_circle(Vector2(button.size.x - 4, 5), 3.5, Color("1b1a14"))
		button.draw_circle(Vector2(button.size.x - 4, 5), 2.5, GOLD)


## Yellow dot on the Cave and Spirit Pen buttons when State.pen_waiting.
func _draw_pen_mark(button: Button) -> void:
	if state.pen_waiting():
		button.draw_circle(Vector2(button.size.x - 4, 5), 3.5, Color("1b1a14"))
		button.draw_circle(Vector2(button.size.x - 4, 5), 2.5, GOLD)


## Switches language: rewrites the fixed buttons of the bottom bar, the rest is rebuilt on the next frame.
func set_language(code: String) -> void:
	state.settings.lang = Loc.use(code)
	for i in TABS.size():
		_tab_buttons[i].text = Loc.t(TABS[i])
	refresh_collapse()
	_notice_time = 0.0
	_dirty = true
	language_changed.emit()
	state.save()


func refresh_collapse() -> void:
	_collapse.text = Loc.t("UI_SHOW") if state.settings.collapsed else Loc.t("UI_HIDE")


func _draw_dots() -> void:
	for i in Data.WAVES_PER_STAGE:
		var center := Vector2(6 + i * 12, 8)
		var boss := i == Data.WAVES_PER_STAGE - 1
		var color := Color("4b5450")
		if i + 1 < sim.wave:
			color = Color("8fd14f")
		elif i + 1 == sim.wave:
			color = GOLD
		_dots.draw_circle(center, 5.0 if boss else 3.5, color)


# --- Panel ------------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.size = PANEL_SIZE
	add_child(_panel)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 6)
	_panel.add_child(_content)
	_tip = PanelContainer.new()
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var box := _box(Color("100f18", 0.98), Color("c9a25a"), 6, 10.0)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 5
	_tip.add_theme_stylebox_override("panel", box)
	add_child(_tip)


func _rebuild() -> void:
	_live.clear()
	_hover.clear()
	var kept := {}
	for scroll: ScrollContainer in _content.find_children("*", "ScrollContainer", true, false):
		# With two rebuilds in a row, the previous list has not yet had time to scroll back to its old position.
		kept[scroll.name] = _scrolls.get(scroll.name, 0) if scroll.has_meta("restoring") else scroll.scroll_vertical
	_scrolls = kept
	_clear(_content)
	# Set the size while the panel is empty: wrapping text that doesn't know its width yet would make the panel balloon in height.
	_place_panel()
	match tab:
		Tab.TEAM:
			_build_team()
		Tab.BAG:
			_build_bag()
		Tab.CAVE:
			_build_cave()
		Tab.MAP:
			_build_map()
		Tab.SETTINGS:
			_build_settings()


## Vertical scroll list. If the panel is rebuilt and still has a list of the same name, it keeps its scroll position.
func _scroll_list(id: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = id
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var at := int(_scrolls.get(id, 0))
	if at > 0:
		# Scrolling only works once the list length is known, that is after layout, just before drawing.
		scroll.set_meta("restoring", true)
		var bar := scroll.get_v_scroll_bar()
		var restore := func() -> void: bar.value = at
		bar.changed.connect(restore)
		get_tree().process_frame.connect(func() -> void:
			if is_instance_valid(scroll):
				bar.changed.disconnect(restore)
				scroll.remove_meta("restoring"), CONNECT_ONE_SHOT)
	return scroll


func _clear(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _header(title: String, extra: String, parent: Control = _content) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_child(_label(title, 15, Color.WHITE))
	var note := _label(extra, 11, DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.clip_text = true
	row.add_child(note)
	parent.add_child(row)
	return row


func _build_team() -> void:
	if _guide >= 0:
		_build_guide()
		return
	if _breaking >= 0:
		_build_break()
		return
	if _tree >= 0:
		_build_tree()
		return
	if _ring_who >= 0:
		_build_ring()
		return
	if _filling >= 0:
		_build_bench()
		return
	var head := _header(Loc.t("UI_TEAM_TITLE"), "  " + Loc.t("UI_TEAM_HINT") % [state.team.size(), Data.TEAM_MAX])
	head.add_child(_dust_badge())
	var auto := _small_button("%s: %s" % [Loc.t("UI_AUTO_RAISE"), Loc.t("UI_ON") if state.settings.auto_raise else Loc.t("UI_OFF")], "")
	auto.name = "auto_raise"
	auto.custom_minimum_size.y = 22
	auto.toggle_mode = true
	auto.button_pressed = state.settings.auto_raise
	auto.pressed.connect(func() -> void:
		state.set_auto_raise(not state.settings.auto_raise)
		state.save())
	_hover.append({"node": auto, "index": -1, "tip": [[Loc.t("UI_AUTO_RAISE"), GOLD]] + _wrap(Loc.t("UI_AUTO_RAISE_TIP"))})
	head.add_child(auto)
	_add_form_buttons(head, state.team, Loc.t("UI_GEM_FORM_ALL"))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_content.add_child(row)
	for slot in Data.TEAM_MAX:
		row.add_child(_hero_card(state.team[slot], slot) if slot < state.team.size() else _empty_card(slot))


# --- Gems: shared pieces --------------------------------------------------------

## A gem as a button: stone, stars along the bottom, level in the corner, frame in the color of its rarity.
## up: green arrow in the corner. chosen: bright frame.
func _gem_button(gem: Dictionary, size := GEM_CELL, up := false, chosen := false) -> Button:
	var button := Button.new()
	button.custom_minimum_size = size
	button.focus_mode = Control.FOCUS_NONE
	var icon := _texture_icon(GemArt.icon(gem.suit, int(gem.slot)), 28)
	icon.size = Vector2(28, 28)
	icon.position = Vector2((size.x - 28.0) * 0.5, 1).floor()
	button.add_child(icon)
	var color := Gems.rarity_color(int(gem.rarity))
	for style: Array in [["normal", 0.72], ["hover", 0.55], ["disabled", 0.72]]:
		var frame := _box(color.darkened(style[1]), CHOSEN if chosen else color)
		frame.set_border_width_all(2 if chosen else 1)
		button.add_theme_stylebox_override(style[0], frame)
	var over := Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_gem_marks.bind(over, int(gem.star), int(gem.plus), up))
	button.add_child(over)
	return button


func _draw_gem_marks(over: Control, star: int, plus: int, up: bool) -> void:
	var x := floorf((over.size.x - star * 5.0 + 1.0) * 0.5)
	for i in star:
		var at := Vector2(x + i * 5.0, over.size.y - 7.0)
		over.draw_rect(Rect2(at + Vector2(1, 0), Vector2(2, 4)), GOLD)
		over.draw_rect(Rect2(at + Vector2(0, 1), Vector2(4, 2)), GOLD)
	if plus > 0:
		var font := get_theme_default_font()
		var text := "+%d" % plus
		var at := Vector2(over.size.x - 2.0 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, over.size.y - 9.0)
		over.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color("100f18"))
		over.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GOLD)
	if up:
		over.draw_colored_polygon([Vector2(2, 11), Vector2(12, 11), Vector2(7, 3)], Color("0f1a10"))
		over.draw_colored_polygon([Vector2(4, 10), Vector2(10, 10), Vector2(7, 5)], GOOD)


## An empty slot of the ring: its number, green when the bag has a gem for it.
func _empty_gem(slot: int, size := GEM_CELL, chosen := false) -> Button:
	var ready := state.bag.any(func(gem: Dictionary) -> bool: return int(gem.slot) == slot and not Gems.is_wild(gem))
	var button := _small_button(str(slot), "")
	button.custom_minimum_size = size
	button.add_theme_color_override("font_color", GOOD if ready else DIM)
	for style: String in ["normal", "hover"]:
		var frame := _box(Color("201d2a") if style == "normal" else Color("2b2738"), CHOSEN if chosen else GOOD.darkened(0.25) if ready else Color("564c62"), 5, 2.0)
		frame.set_border_width_all(2 if chosen else 1)
		button.add_theme_stylebox_override(style, frame)
	return button


## Dust held. Hovering says what it is for.
func _dust_badge() -> HBoxContainer:
	var badge := HBoxContainer.new()
	badge.name = "dust"
	badge.add_theme_constant_override("separation", 3)
	badge.add_child(_texture_icon(_dust_icon(), 14))
	badge.add_child(_label(Data.fmt(state.dust), 12, Alchemy.DUST))
	_hover.append({"node": badge, "index": -1, "tip": [[Loc.t("LOOT_DUST"), Alchemy.DUST]] + _wrap(Loc.t("UI_DUST_TIP"))})
	return badge


static func _dust_icon() -> Texture2D:
	return Sprites.goods_icon("dust", Alchemy.DUST.to_html(false))


## Icon, name, stars, rarity and slot of a gem.
func _gem_head(gem: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_texture_icon(GemArt.icon(gem.suit, int(gem.slot)), 28))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 5)
	title.add_child(_label(Gems.title(gem), 13, Gems.rarity_color(int(gem.rarity))))
	if int(gem.plus) > 0:
		title.add_child(_label("+%d" % int(gem.plus), 13, GOLD))
	names.add_child(title)
	names.add_child(_label(Loc.t("GEM_CARD") % [int(gem.star), Gems.rarity_name(int(gem.rarity)), int(gem.slot)], 10, DIM))
	row.add_child(names)
	return row


## [text, color, times raised] of the main stat, then of each sub-stat.
static func _gem_lines(gem: Dictionary) -> Array[Array]:
	var lines: Array[Array] = [[_stat_line(gem.main, Gems.main_value(gem)), Color.WHITE, 0]]
	for sub: Dictionary in gem.subs:
		lines.append([_stat_line(sub.stat, float(sub.value)), Color("bfe3a8"), int(sub.get("ups", 0))])
	return lines


## One line of _gem_lines, with a triangle for every time enhancing raised it.
static func _gem_line(line: Array, font_size: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(_label(line[0], font_size, line[1]))
	if line[2] > 0:
		var marks := Control.new()
		marks.name = "ups_%d" % line[2]
		marks.custom_minimum_size = Vector2(line[2] * 8 - 1, 7)
		marks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.draw.connect(func() -> void:
			for i: int in line[2]:
				marks.draw_colored_polygon([Vector2(i * 8, 7), Vector2(i * 8 + 7, 7), Vector2(i * 8 + 3.5, 0)], GOLD))
		row.add_child(marks)
	return row


static func _stat_line(stat: String, value: float, short := false) -> String:
	return "%s +%s%%" % [_stat_name(stat, short), _trim("%.1f" % value)]


## short: for narrow places, the two long names are cut.
static func _stat_name(stat: String, short := false) -> String:
	if short and stat in ["guard", "crit_dmg"]:
		return Loc.t("UI_STAT_GUARD" if stat == "guard" else "UI_STAT_CRIT_DMG")
	return Loc.t(Gems.STATS[stat].name)


## Sub-stats close together, to save height. A gem without a set was never raised, so it has no triangles and its
## lines fit two in a row, leaving room for the choice of a set.
func _sub_grid(gem: Dictionary) -> GridContainer:
	var wild := Gems.is_wild(gem)
	var grid := GridContainer.new()
	grid.columns = 2 if wild else 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", -3)
	for sub: Dictionary in gem.subs:
		var line := _gem_line([_stat_line(sub.stat, float(sub.value), wild), Color("bfe3a8"), int(sub.get("ups", 0))], 11)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(line)
	return grid


## Scenes that drop gems like this one, e.g. "5-1, 5-5".
static func _gem_places(gem: Dictionary) -> String:
	if Gems.is_wild(gem):
		return Loc.t("UI_GEM_FROM_TOWER")
	var places: Array = Gems.scenes(int(gem.star), gem.suit, int(gem.slot))
	if places.is_empty():
		return Loc.t("UI_GEM_FROM_NEXT") % (int(gem.star) + 1)
	return Loc.t("UI_GEM_FROM") % ", ".join(places.map(func(scene: int) -> String: return "%d-%d" % [int(gem.star), scene]))


## Position of this exact gem in the bag (not one just like it), or -1.
func _bag_index(gem: Dictionary) -> int:
	for i in state.bag.size():
		if is_same(state.bag[i], gem):
			return i
	return -1


## Power gained or lost, e.g. "+12.3% power". From ten times stronger up, write it as a multiplier to keep it short.
static func _gain_text(gain: float) -> String:
	return Loc.t("UI_GEAR_GAIN") % ("%+.1f%%" % (gain * 100.0) if gain < 9.0 else "×" + Data.fmt(gain + 1.0))


static func _gain_color(gain: float) -> Color:
	return GOOD if gain > 0.0005 else BAD if gain < -0.0005 else DIM


## Buttons to form up these heroes and to take it back. The answer goes to the bottom bar.
func _add_form_buttons(row: HBoxContainer, who: Array, text: String) -> void:
	if state.can_undo():
		var undo := _small_button(Loc.t("UI_GEM_UNDO"), "")
		undo.name = "form_undo"
		undo.custom_minimum_size.y = 22
		undo.pressed.connect(func() -> void:
			state.undo_form()
			notice(Loc.t("NOTICE_FORM_UNDONE"))
			state.save())
		row.add_child(undo)
	var form := _small_button(text, "")
	form.name = "form_up"
	form.custom_minimum_size.y = 22
	form.add_theme_color_override("font_color", GOLD)
	form.pressed.connect(func() -> void:
		var gain := state.form_up(who)
		notice(Loc.t("NOTICE_FORMED") % ("%+.1f%%" % (gain * 100.0)) if gain > 0.0 else Loc.t("NOTICE_FORM_BEST"))
		state.save())
	_hover.append({"node": form, "index": -1, "tip": [[text, GOLD]] + _wrap(Loc.t("UI_GEM_FORM_TIP"))})
	row.add_child(form)


# --- The ring of six ------------------------------------------------------------

func _open_ring(who: int, slot := 1) -> void:
	_ring_who = who
	_ring_slot = slot
	_ring_flash = -1
	_dirty = true


## A hero's six gems around them, the sets they make, and the chosen gem. Clicking a gem only shows it: taking it off
## has its own button.
func _build_ring() -> void:
	var gems: Array = state.heroes[_ring_who].gems
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	_content.add_child(head)
	head.add_child(_label(Loc.t("UI_GEM_RING"), 14, Color.WHITE))
	for i: int in state.team + state.bench():
		var face := _small_button("", "")
		face.name = "face_%d" % i
		face.custom_minimum_size = Vector2(28, 22)
		face.toggle_mode = true
		face.button_pressed = i == _ring_who
		var icon := _icon(Data.HEROES[i].id, 20)
		icon.size = Vector2(20, 20)
		icon.position = Vector2(4, 1)
		face.add_child(icon)
		face.pressed.connect(_open_ring.bind(i, _ring_slot))
		_hover.append({"node": face, "index": -1, "tip": [[Loc.t(Data.HEROES[i].name), Color.WHITE]]})
		head.add_child(face)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(_dust_badge())
	_add_form_buttons(head, [_ring_who], Loc.t("UI_GEM_FORM"))
	var back := _small_button(Loc.t("UI_BACK"), "")
	back.name = "ring_back"
	back.custom_minimum_size.y = 22
	back.pressed.connect(_open_ring.bind(-1))
	head.add_child(back)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_content.add_child(row)
	row.add_child(_ring_field(gems))

	var middle := PanelContainer.new()
	middle.custom_minimum_size.x = 218
	middle.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 8.0))
	row.add_child(middle)
	var about := VBoxContainer.new()
	about.add_theme_constant_override("separation", 3)
	middle.add_child(about)
	for entry in Gems.sets_of(gems).slice(0, 4):
		about.add_child(_set_row(entry))
	if gems.all(func(gem: Dictionary) -> bool: return gem.is_empty()):
		about.add_child(_paragraph(Loc.t("UI_GEM_NO_SET"), 11))
	about.add_child(_ring_stats())

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 8.0))
	row.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	_fill_ring_gem(box, gems[_ring_slot - 1])


## The ring itself: gems of one set are joined, with a full line once the set is complete.
func _ring_field(gems: Array) -> Control:
	var field := PanelContainer.new()
	field.custom_minimum_size = Vector2(208, 0)
	field.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 0.0))
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(ring)
	var spots: Array[Vector2] = []
	for i in Gems.SLOTS:
		var angle := i * PI / 3.0
		spots.append(Vector2(103 + 76.0 * sin(angle), 115 - 87.0 * cos(angle)).round())
	ring.draw.connect(func() -> void:
		for entry in Gems.sets_of(gems):
			var all := PackedVector2Array()
			for i in Gems.SLOTS:
				if gems[i].get("suit", "") == entry.suit:
					all.append(spots[i])
			var color := GemArt.color(entry.suit)
			var need := int(Gems.SETS[entry.suit].need)
			# Each complete set is a figure of its own, so two pairs do not look like one set of four.
			for start in range(0, all.size(), need):
				var points := all.slice(start, start + need)
				if points.size() < 2:
					continue
				var full := points.size() == need
				if full and need > 2:
					ring.draw_colored_polygon(points, Color(color, 0.13))
				points.append(points[0])
				for i in points.size() - 1:
					if full:
						ring.draw_line(points[i], points[i + 1], color, 2.5, true)
					else:
						ring.draw_dashed_line(points[i], points[i + 1], Color(color, 0.7), 1.0, 4.0))
	var hero := _icon(Data.HEROES[_ring_who].id, 44)
	hero.position = Vector2(81, 84)
	hero.size = Vector2(44, 44)
	ring.add_child(hero)
	var title := _label(Loc.t(Data.HEROES[_ring_who].name), 11, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ring.add_child(title)
	title.size = Vector2(110, 14)
	title.position = Vector2(48, 128)
	for i in Gems.SLOTS:
		var gem: Dictionary = gems[i]
		var button := _empty_gem(i + 1, GEM_CELL, _ring_slot == i + 1) if gem.is_empty() else _gem_button(gem, GEM_CELL, false, _ring_slot == i + 1)
		button.name = "ring_%d" % (i + 1)
		button.size = GEM_CELL
		button.position = spots[i] - (GEM_CELL * 0.5).round()
		button.pressed.connect(_open_ring.bind(_ring_who, i + 1))
		ring.add_child(button)
	return field


## What a set does, for hovering over its sign.
static func _suit_tip(kind: String) -> Array:
	var need := int(Gems.SETS[kind].need)
	var tip: Array = [["%s · %d" % [Gems.suit_name(kind), need], GemArt.color(kind).lightened(0.3)]] + _wrap(Gems.suit_text(kind))
	return tip + _wrap(Loc.t("UI_GEM_STACKS"), DIM) if need * 2 <= Gems.SLOTS else tip


## One set the hero has gems of: how many, and what it does when complete. A set worn several times says so and shows
## the sum.
func _set_row(entry: Dictionary) -> HBoxContainer:
	var need := int(Gems.SETS[entry.suit].need)
	var full: bool = entry.times > 0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var icon := _texture_icon(GemArt.icon(entry.suit), 28)
	icon.modulate.a = 1.0 if full else 0.45
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -3)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 5)
	title.add_child(_label(Gems.suit_name(entry.suit), 12, INK if full else DIM))
	title.add_child(_label("%d/%d" % [need if full else entry.count, need], 12, GOOD if full else DIM))
	if entry.times > 1:
		title.add_child(_label("×%d" % entry.times, 12, GOLD))
	words.add_child(title)
	var text := _paragraph(Gems.suit_text(entry.suit, maxi(1, entry.times)), 10, Color("b9c6bf") if full else DIM)
	text.max_lines_visible = 3
	words.add_child(text)
	row.add_child(words)
	return row


func _ring_stats() -> GridContainer:
	var stats := state.hero_stats(_ring_who)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", -3)
	for line: Array in [
		["UI_STAT_ATK", _num(stats.atk)], ["UI_STAT_HP", _num(stats.hp)],
		["UI_STAT_CRIT", "%d%%" % roundi(stats.crit * 100.0)], ["UI_STAT_CRIT_DMG", "+%d%%" % roundi(stats.crit_dmg * 100.0)],
		["UI_STAT_SPEED", "%.2f" % (1.0 / stats.interval)], ["UI_STAT_LEECH", _trim("%.1f" % (stats.leech * 100.0)) + "%"],
		["UI_STAT_GUARD", "%d%%" % roundi(stats.guard * 100.0)], ["UI_COMPARE_POWER", _num(state.hero_power(_ring_who))],
	]:
		grid.add_child(_label(Loc.t(line[0]), 10, DIM))
		var value := _label(line[1], 11, INK)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(value)
	return grid


## The gem in the chosen slot: stats, level bar, enhance, change, where to farm, take off.
func _fill_ring_gem(box: VBoxContainer, gem: Dictionary) -> void:
	var find := _small_button(Loc.t("UI_GEM_FIND"), "")
	find.name = "ring_find"
	find.pressed.connect(_find_gem.bind(gem.get("suit", ""), _ring_slot))
	var change := _small_button(Loc.t("UI_GEM_CHANGE"), "")
	change.name = "ring_change"
	change.pressed.connect(_aim_bag.bind(_ring_who, _ring_slot))
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 4)
	if gem.is_empty():
		box.add_child(_label(Loc.t("UI_GEM_SLOT_EMPTY") % _ring_slot, 13, INK))
		var text := _paragraph(Loc.t("UI_GEM_SLOT_MAINS") % ", ".join(Gems.MAINS[_ring_slot - 1].map(func(stat: String) -> String: return _stat_name(stat))), 11)
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(text)
	else:
		box.add_child(_gem_head(gem))
		var lines := _gem_lines(gem)
		for i in lines.size():
			var line := _gem_line(lines[i], 12 if i == 0 else 11)
			line.custom_minimum_size.y = 16
			if i > 0 and i - 1 == _ring_flash:
				_live.append(func() -> void: line.modulate = Color.WHITE.lerp(Color(2.2, 1.9, 1.0), clampf(1.0 - (Time.get_ticks_msec() - _forged) / 700.0, 0.0, 1.0)))
			box.add_child(line)
		_add_raise(box, gem)
		var off := _small_button(Loc.t("UI_GEAR_FULL") if not state.can_unequip(_ring_who, _ring_slot) else Loc.t("UI_GEM_OFF"), "")
		off.name = "ring_off"
		off.disabled = not state.can_unequip(_ring_who, _ring_slot)
		off.pressed.connect(func() -> void:
			state.unequip(_ring_who, _ring_slot)
			state.save())
		acts.add_child(change)
		acts.add_child(find)
		acts.add_child(off)
	if gem.is_empty():
		acts.add_child(change)
		acts.add_child(find)
	box.add_child(acts)
	for button: Button in acts.get_children():
		_squeeze(button)
		button.custom_minimum_size.y = 22
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _add_raise(box: VBoxContainer, gem: Dictionary) -> void:
	var plus := int(gem.plus)
	var top := plus >= Gems.MAX_PLUS
	var pips := Control.new()
	pips.name = "raise_pips"
	pips.custom_minimum_size.y = 14
	pips.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(_draw_pips.bind(pips, plus))
	_live.append(pips.queue_redraw)
	box.add_child(pips)
	var next := Loc.t("UI_GEM_TOP") if top else Loc.t("UI_GEM_NEXT_NEW" if gem.subs.size() < Gems.MAX_SUBS else "UI_GEM_NEXT_UP") % Gems.next_stop(gem)
	box.add_child(_label(next, 10, DIM))
	var cost := Gems.raise_cost(gem, plus + 1)
	var button := _small_button("", "")
	button.name = "raise"
	button.custom_minimum_size.y = 26
	button.disabled = not state.can_raise(gem)
	button.text = Loc.t("UI_GEM_TOP") if top else Loc.t("UI_GEM_RAISE") % [plus + 1, cost] if state.dust >= cost else Loc.t("UI_GEM_SHORT") % (cost - state.dust)
	if not button.disabled:
		button.add_theme_color_override("font_color", GOLD)
		button.add_theme_stylebox_override("normal", _box(Color("3a3020"), Color("c9a25a")))
	button.pressed.connect(func() -> void:
		var sub := state.raise(_ring_who, _ring_slot)
		if sub > -2:
			_forged = Time.get_ticks_msec()
			_ring_flash = sub)
	box.add_child(button)


## Levels: owned ones are yellow, the next one blinks, those that bring a sub-stat are taller.
func _draw_pips(field: Control, plus: int) -> void:
	var gap := 2.0
	var width := (field.size.x - gap * (Gems.MAX_PLUS - 1)) / Gems.MAX_PLUS
	var now := Time.get_ticks_msec()
	for i in Gems.MAX_PLUS:
		var tall := (i + 1) % Gems.SUB_EVERY == 0
		var rect := Rect2(i * (width + gap), 1 if tall else 3, width, 12 if tall else 8)
		if i < plus:
			field.draw_rect(rect, Color("e8b84a").lerp(Color.WHITE, clampf(1.0 - (now - _forged) / 450.0, 0.0, 1.0) if i == plus - 1 else 0.0))
			field.draw_rect(Rect2(rect.position, Vector2(width, 3)), Color(1, 1, 1, 0.3))
			continue
		field.draw_rect(rect, Color("5a4720", 0.5 + 0.5 * sin(now / 260.0)) if i == plus else Color("14121c"))
		field.draw_rect(rect, GOLD if i == plus else Color("8a7a4a") if tall else Color("4a4258"), false, 1.0)


## The map with the search set to this gem, on a scene already open that drops it.
func _find_gem(kind: String, slot: int) -> void:
	if tab != Tab.MAP:
		open_tab(Tab.MAP)
	_map_secret = false
	_map_tower = false
	_map_stele = false
	_seek_set = kind
	_seek_slot = slot
	_view_chapter = state.top_chapter()
	var places: Array = Gems.scenes(_view_chapter, kind, slot).filter(func(scene: int) -> bool: return state.is_open(_night_of(scene)))
	if places.is_empty() and _view_chapter > 1:
		_view_chapter -= 1
		places = Gems.scenes(_view_chapter, kind, slot)
	# The scene that drops the fewest other kinds, the latest one among equals.
	places.sort_custom(func(a: int, b: int) -> bool:
		var one := Gems.boxes_for(_view_chapter, a, "son", 1)
		var two := Gems.boxes_for(_view_chapter, b, "son", 1)
		return one < two if one != two else a > b)
	_view_scene = places[0] if not places.is_empty() else 1
	_dirty = true


func _night_of(scene: int) -> int:
	return (_view_chapter - 1) * Data.SCENES_PER_CHAPTER + scene


## Benched heroes; press Choose to put one into the open slot.
func _build_bench() -> void:
	var leaving := "" if _filling >= state.team.size() else str(Loc.t(Data.HEROES[state.team[_filling]].name))
	var head := _header(Loc.t("UI_TEAM_REPLACE") % leaving if leaving != "" else Loc.t("UI_TEAM_ADD_WHO"), "  " + Loc.t("UI_TEAM_BENCH_XP") % roundi(Data.BENCH_XP * 100.0))
	var resting := state.bench()
	@warning_ignore("integer_division")
	var pages := (resting.size() + BENCH_SHOWN - 1) / BENCH_SHOWN
	_bench_page = posmod(_bench_page, maxi(1, pages))
	if pages > 1:
		for step: int in [-1, 1]:
			var turn := _small_button("‹" if step < 0 else "›", "")
			turn.name = "bench_back" if step < 0 else "bench_next"
			turn.custom_minimum_size.y = 22
			turn.pressed.connect(func() -> void:
				_bench_page += step
				_dirty = true)
			head.add_child(turn)
	var back := _small_button(Loc.t("UI_BACK"), "")
	back.custom_minimum_size.y = 22
	back.pressed.connect(_fill_slot.bind(-1))
	head.add_child(back)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_content.add_child(row)
	for i in resting.slice(_bench_page * BENCH_SHOWN, (_bench_page + 1) * BENCH_SHOWN):
		row.add_child(_hero_card(i, -1))


func _fill_slot(slot: int) -> void:
	_filling = slot
	_bench_page = 0
	_dirty = true


func _empty_card(slot: int) -> Control:
	var button := Button.new()
	button.name = "add_%d" % slot
	button.text = "+\n" + Loc.t("UI_TEAM_ADD")
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = 1.0
	button.custom_minimum_size.x = 200
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", DIM)
	button.add_theme_stylebox_override("normal", _box(Color("201d2a"), Color("4a4258"), 6, 8.0))
	button.pressed.connect(_fill_slot.bind(slot))
	return button


## slot: team slot, or -1 for the card of a benched hero to be picked into the team.
func _hero_card(index: int, slot: int) -> Control:
	var base: Dictionary = Data.HEROES[index]
	var hero: Dictionary = state.heroes[index]
	var stats := state.hero_stats(index)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 8.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)

	var top := HBoxContainer.new()
	top.add_child(_icon(base.id, 40))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	var title := HBoxContainer.new()
	title.add_child(_label(Loc.t(base.name), 14, Color.WHITE))
	title.add_child(_label(Loc.t("UI_LEVEL") % int(hero.level), 10, DIM))
	names.add_child(title)
	names.add_child(_label(state.realm_text(index), 10, GOLD))
	names.add_child(_label(Loc.t(base.role), 10, DIM))
	top.add_child(names)
	if slot >= 0:
		var buttons := VBoxContainer.new()
		buttons.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		buttons.add_theme_constant_override("separation", 3)
		var swap := _small_button(Loc.t("UI_TEAM_SWAP"), "")
		swap.name = "swap_%d" % slot
		swap.pressed.connect(_fill_slot.bind(slot))
		buttons.add_child(swap)
		var drop := _small_button(Loc.t("UI_TEAM_REMOVE"), "")
		drop.name = "drop_%d" % slot
		# The team must keep at least one hero.
		drop.disabled = state.team.size() <= 1
		drop.pressed.connect(state.drop_from_team.bind(slot))
		buttons.add_child(drop)
		for button: Button in [swap, drop]:
			_squeeze(button)
			button.custom_minimum_size.y = 20
		top.add_child(buttons)
	box.add_child(top)

	var xp := ProgressBar.new()
	xp.show_percentage = false
	xp.custom_minimum_size.y = 5
	xp.max_value = 1.0
	xp.step = 0.0
	box.add_child(xp)
	var full := state.at_cap(index)
	if full:
		xp.add_theme_stylebox_override("fill", _box(GOLD, Color.TRANSPARENT, 2, 0.0))
	_live.append(func() -> void: xp.value = 1.0 if full else float(hero.xp) / Data.xp_need(int(hero.level)))

	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 3)
	box.add_child(middle)
	var numbers := VBoxContainer.new()
	numbers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numbers.add_theme_constant_override("separation", -2)
	middle.add_child(numbers)
	for line: Array in [[Loc.t("UI_ATK_HP") % [Data.fmt(stats.atk), Data.fmt(stats.hp)], 11, INK], [Loc.t("UI_CRIT_SPEED") % [roundi(stats.crit * 100.0), 1.0 / stats.interval], 10, DIM]]:
		var text := _label(line[0], line[1], line[2])
		text.clip_text = true
		numbers.add_child(text)
	var extras: Array[Button] = []
	if state.stele:
		extras.append(_relic_button(index))
	if slot >= 0 and not state.companions.is_empty():
		extras.append(_mate_slot(index))
	for button in extras:
		# A little narrower than elsewhere, so the numbers beside them fit.
		button.custom_minimum_size.x = 32
		button.get_child(0).position.x -= 2
		middle.add_child(button)
	var skills := HBoxContainer.new()
	skills.add_theme_constant_override("separation", 4)
	skills.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not Skills.is_active(base.id):
		# The body cultivator carries no moves: the two skill slots are replaced by the Blood Fury bar.
		skills.add_child(_blood_gauge(index))
	for at in Skills.SLOTS if Skills.is_active(base.id) else 0:
		var worn: String = hero.loadout[at]
		var mark := _skill_button(worn, 34, worn != "")
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.pressed.connect(_open_tree.bind(index, worn))
		_hover.append({"node": mark, "index": -1, "tip": _skill_tip(index, worn)})
		skills.add_child(mark)
	if hero.ult != "":
		var power := _ult_button(hero.ult, 34, true)
		power.name = "ult_%d" % index
		power.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		power.pressed.connect(_open_tree.bind(index, hero.ult))
		_hover.append({"node": power, "index": -1, "tip": _ult_tip(index, hero.ult)})
		skills.add_child(power)
	var free := state.free_points(index)
	var open := _small_button(Loc.t("UI_SKILLS") if free <= 0 else Loc.t("UI_SKILLS_POINTS") % free, "")
	open.name = "tree_%d" % index
	open.custom_minimum_size.y = 30
	open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if hero.ult != "":
		_squeeze(open)
	if free > 0 or state.legacy_waiting(index):
		open.add_theme_color_override("font_color", GOLD)
	open.pressed.connect(_open_tree.bind(index, ""))
	skills.add_child(open)
	box.add_child(skills)

	box.add_child(_gem_row(index))

	if slot < 0:
		var pick := Button.new()
		pick.name = "pick_%d" % index
		pick.text = Loc.t("UI_TEAM_PICK") % Loc.t(base.name)
		pick.add_theme_font_size_override("font_size", 11)
		pick.add_theme_color_override("font_color", GOLD)
		pick.pressed.connect(func() -> void:
			state.put_in_team(_filling, index)
			_fill_slot(-1))
		box.add_child(pick)
		return card

	var cost := Data.train_cost(int(hero.train))
	var maxed := int(hero.train) >= Data.MAX_TRAIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var train := Button.new()
	if maxed:
		train.text = Loc.t("UI_TRAIN") % [Data.MAX_TRAIN, Loc.t("UI_SKILL_MAX"), ""]
	else:
		train.text = Loc.t("UI_TRAIN") % [int(hero.train) + 1, Data.fmt(cost), "" if state.at_bottleneck(index) else " " + Loc.t("UI_TRAIN_UNIT")]
	train.add_theme_font_size_override("font_size", 11)
	train.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	train.pressed.connect(state.train.bind(index))
	row.add_child(train)
	_live.append(func() -> void: train.disabled = maxed or state.gold < cost)
	# Hovering the Train button: what each rank gives, and how much the spirit stone purse holds.
	_hover.append({"node": train, "index": -1, "tip": [
		[Loc.t("UI_TRAIN_TIP") % [_trim("%.1f" % (Data.TRAIN_GAIN * 100.0)), Data.MAX_TRAIN], Color.WHITE],
		[Loc.t("UI_PURSE_TIP") % [Data.fmt(state.purse()), int(Data.PURSE_TRAINS)], DIM],
		[Loc.t("UI_PURSE_LOST"), DIM]]})
	if state.at_bottleneck(index):
		var rise := Button.new()
		rise.name = "break_%d" % index
		rise.text = Loc.t("UI_BREAK")
		rise.add_theme_font_size_override("font_size", 11)
		rise.add_theme_color_override("font_color", GOLD)
		rise.pressed.connect(open_break.bind(index))
		_glow(rise)
		row.add_child(rise)
	return card


## The six gems on a hero card. Under each a bar in the color of the set it completes, and below them the names of
## the complete sets. Clicking a gem opens the ring, so a misclick loses nothing.
func _gem_row(index: int) -> VBoxContainer:
	var gems: Array = state.heroes[index].gems
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	box.add_child(row)
	var next := state.next_raise([index])
	var ready := not next.is_empty() and Gems.raise_cost(next, Gems.next_stop(next)) <= state.dust
	var cell := Vector2(32, 38)
	for i in Gems.SLOTS:
		var gem: Dictionary = gems[i]
		var button := _empty_gem(i + 1, cell) if gem.is_empty() else _gem_button(gem, cell, ready and is_same(gem, next))
		button.name = "gem_%d_%d" % [index, i + 1]
		button.pressed.connect(_open_ring.bind(index, i + 1))
		if gem.is_empty():
			_hover.append({"node": button, "index": -1, "tip": [[Loc.t("UI_GEM_SLOT_EMPTY") % (i + 1), Color.WHITE], [Loc.t("UI_GEM_OPEN_RING"), DIM]]})
		else:
			_hover.append({"node": button, "gem": gem, "index": -1, "note": Loc.t("UI_GEM_OPEN_RING")})
		row.add_child(button)
	var working := Gems.working(gems)
	var bars := Control.new()
	bars.custom_minimum_size.y = 5
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(func() -> void:
		for i in Gems.SLOTS:
			bars.draw_rect(Rect2(i * (cell.x + 3.0), 1, cell.x, 3), GemArt.color(gems[i].suit) if working[i] else Color("3a3548")))
	box.add_child(bars)
	var names := HBoxContainer.new()
	names.add_theme_constant_override("separation", 7)
	names.clip_contents = true
	for entry in Gems.sets_of(gems):
		if entry.times > 0:
			names.add_child(_label("%s %d%s" % [Gems.suit_name(entry.suit), int(Gems.SETS[entry.suit].need), " ×%d" % entry.times if entry.times > 1 else ""], 10, GemArt.color(entry.suit).lightened(0.35)))
	if names.get_child_count() == 0:
		names.add_child(_label(Loc.t("UI_GEM_NO_SET_SHORT"), 10, DIM))
	box.add_child(names)
	return box


# --- Skill tree ---------------------------------------------------------------

func _open_tree(index: int, id: String) -> void:
	_tree = index
	var kind: String = Data.HEROES[maxi(index, 0)].id
	# Those with a talent read it first, because many moves refer to it.
	_skill_pick = id if id != "" else INNATE if Skills.TREES[kind].has("innate") else kind
	_skill_shown = _skill_pick
	_dirty = true


## Switches to the next hero's tree: team members first, then benched ones.
func _next_tree(step: int) -> void:
	var order := state.team + state.bench()
	_open_tree(order[posmod(order.find(_tree) + step, order.size())], "")


## Skill slot: actives have a thick square frame, passives are rounded. lit = learned.
func _skill_button(id: String, side: int, lit: bool) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(side, side)
	button.focus_mode = Control.FOCUS_NONE
	var node := Skills.node(id)
	var color := Color("564c62") if node.is_empty() else Color(node.color)
	var active := node.has("cd") or node.has("auto")
	for style: String in ["normal", "hover", "pressed"]:
		var fill := color.darkened(0.7) if lit else Color("1d1a26")
		var frame := _box(fill if style == "normal" else fill.lightened(0.12), color if lit else Color("4a4258"), 3 if active or node.is_empty() else 12, 0.0)
		frame.set_border_width_all(2 if active else 1)
		button.add_theme_stylebox_override(style, frame)
	if not node.is_empty():
		var icon := _texture_icon(Sprites.skill_icon(id), 28)
		icon.size = Vector2(28, 28)
		icon.position = Vector2(side - 28, side - 28) * 0.5
		icon.modulate = Color.WHITE if lit else Color(0.6, 0.6, 0.65, 0.55)
		button.add_child(icon)
	return button


func _skill_tip(index: int, id: String) -> Array:
	if id == "":
		return [[Loc.t("UI_SKILL_EMPTY"), Color.WHITE], [Loc.t("UI_SKILL_EMPTY_HINT"), DIM]]
	var rank := state.skill_rank(index, id)
	var lines := [[Loc.t("UI_NAME_LEVEL") % [Loc.t(Skills.node(id).name), rank], Color(Skills.node(id).color).lightened(0.2)]]
	lines.append_array(_wrap(Skills.describe(id, rank)))
	lines.append([Loc.t("UI_SKILL_COOLDOWN") % _trim("%.1f" % _cooldown(index, id, rank)), DIM])
	return lines


## The info box doesn't wrap text by itself, so split long sentences into several lines.
static func _wrap(text: String, color := INK, width := 46) -> Array:
	var lines := []
	var line := ""
	for word in text.split(" "):
		if line.length() + word.length() > width:
			lines.append([line, color])
			line = ""
		line += word + " "
	lines.append([line, color])
	return lines


func _ult_tip(index: int, id: String) -> Array:
	var ult := Legacy.info(id)
	var rank := state.ult_rank(index, id)
	var lines := [[Loc.t(ult.name), Color(ult.color).lightened(0.2)], [Loc.t("UI_ULT_RANK") % [rank, Legacy.MAX_RANK], DIM]]
	lines.append_array(_wrap(Legacy.describe(id, rank)))
	lines.append_array(_wrap(Loc.t("UI_ULT_TIP"), DIM))
	return lines


func _cooldown(index: int, id: String, rank: int) -> float:
	return Skills.cooldown(id, rank) * (1.0 - float(state.hero_mods(index).get("cdr", 0.0)) / 100.0)


func _build_tree() -> void:
	var kind: String = Data.HEROES[_tree].id
	var tree: Dictionary = Skills.TREES[kind]
	var head := _header(Loc.t(Data.HEROES[_tree].name), "  " + Loc.t("UI_TREE_POINTS") % [state.free_points(_tree), state.skill_points(_tree), Skills.LEVELS_PER_POINT])
	if state.free_points(_tree) > 0:
		head.get_child(1).add_theme_color_override("font_color", GOLD)
	for entry: Array in [["tree_back", "‹", _next_tree.bind(-1)], ["tree_next", "›", _next_tree.bind(1)], ["tree_reset", Loc.t("UI_TREE_RESET"), state.reset_skills.bind(_tree)], ["tree_close", Loc.t("UI_BACK"), _close_tree]]:
		var button := _small_button(entry[1], "")
		button.name = entry[0]
		button.custom_minimum_size.y = 22
		button.pressed.connect(entry[2])
		if entry[0] == "tree_reset":
			button.disabled = state.heroes[_tree].skills.is_empty()
		head.add_child(button)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	var field := Control.new()
	field.custom_minimum_size = Vector2(440, 0)
	columns.add_child(field)
	var spots := {kind: Vector2(28, 116)}
	for i in tree.branches.size():
		var middle: float = 57.0 + i * 118.0
		var title := _label("%s  " % Loc.t(tree.branches[i].name), 12, Color(tree.branches[i].color))
		title.position = Vector2(150, middle - 57.0)
		field.add_child(title)
		var hint := _label(Loc.t(tree.branches[i].hint), 10, DIM)
		hint.position = Vector2(150 + title.get_combined_minimum_size().x, middle - 55.0)
		field.add_child(hint)
		var seen := 0
		for node: Dictionary in tree.branches[i].nodes:
			var y: float = middle
			if node.tier == 0:
				# The two slots at the start of a branch are stacked on each other.
				y += -25.0 if seen == 0 else 25.0
				seen += 1
			spots[node.id] = Vector2(98 + int(node.tier) * 65, y)
	field.draw.connect(_draw_tree.bind(field, spots, kind))
	for id: String in spots:
		var rank := state.skill_rank(_tree, id)
		var node := Skills.node(id)
		var side := 34
		var button := _skill_button(id, side, rank > 0)
		button.name = "skill_" + id
		button.size = Vector2(side, side)
		button.position = spots[id] - Vector2(side, side) * 0.5
		button.pressed.connect(func() -> void:
			_skill_pick = id
			_skill_shown = id
			_dirty = true)
		button.draw.connect(_draw_skill_mark.bind(button, id))
		field.add_child(button)
		_hover.append({"node": button, "index": -1, "skill": id})
		var count := _label("%d/%d" % [rank, node.max], 9, GOLD if rank >= int(node.max) else INK if state.skill_open(_tree, id) else Color("6a6076"))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.size = Vector2(40, 11)
		count.position = spots[id] + Vector2(-20, 16)
		field.add_child(count)

	if tree.has("innate"):
		var gift: Dictionary = tree.innate
		var spot := Vector2(28, 188)
		var button := _innate_button(gift, 34)
		button.position = spot - Vector2(17, 17)
		button.pressed.connect(func() -> void:
			_skill_pick = INNATE
			_skill_shown = INNATE
			_dirty = true)
		button.draw.connect(_draw_skill_mark.bind(button, INNATE))
		field.add_child(button)
		_hover.append({"node": button, "index": -1, "skill": INNATE})
		var name_tag := _label(Loc.t(gift.name), 9, Color(gift.color).lightened(0.25))
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_tag.size = Vector2(60, 11)
		name_tag.position = spot + Vector2(-30, 16)
		field.add_child(name_tag)

	for ult: Dictionary in Legacy.ULTIMATES[kind]:
		var known := state.ult_rank(_tree, ult.id) > 0
		var spot := _ult_spot(ult.id)
		var button := _ult_button(ult.id, 40, known, state.legacy_revealed(_tree))
		button.name = "ultimate_" + str(ult.id)
		button.size = Vector2(40, 40)
		button.position = spot - Vector2(20, 20)
		button.pressed.connect(func() -> void:
			_skill_pick = ult.id
			_skill_shown = ult.id
			_dirty = true)
		button.draw.connect(_draw_skill_mark.bind(button, ult.id))
		field.add_child(button)
		if state.can_enter_trial(_tree, ult.id) or state.can_upgrade_ult(_tree, ult.id):
			_glow(button)
		_hover.append({"node": button, "index": -1, "skill": ult.id})
		var note := _label("%d/%d" % [state.ult_rank(_tree, ult.id), Legacy.MAX_RANK] if known else "?", 9, GOLD if known else Color("6a6076"))
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.size = Vector2(40, 11)
		note.position = spot + Vector2(-20, 20)
		field.add_child(note)

	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 3)
	columns.add_child(_side)
	_fill_skill_side()


## Blood Fury bar on the hero card, following the ongoing battle. Clicking it opens the explanation.
func _blood_gauge(index: int) -> Button:
	var gift: Dictionary = Skills.TREES[Data.HEROES[index].id].innate
	var button := _small_button("", "")
	button.name = "blood_%d" % index
	button.custom_minimum_size = Vector2(72, 34)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := _label(Loc.t(gift.name), 10, Color(gift.color).lightened(0.35))
	title.position = Vector2(5, 3)
	button.add_child(title)
	button.draw.connect(func() -> void:
		var blood: float = sim.blood_of(index)
		var area := Rect2(5, 21, button.size.x - 10.0, 7)
		button.draw_rect(area.grow(1.0), Color("0f0d14"))
		button.draw_rect(Rect2(area.position, Vector2(area.size.x * blood / 100.0, area.size.y)), GOLD if blood >= 90.0 else Color(gift.color)))
	_live.append(button.queue_redraw)
	button.pressed.connect(_open_tree.bind(index, INNATE))
	_hover.append({"node": button, "index": -1, "tip": [[Loc.t(gift.name), Color(gift.color).lightened(0.35)]] + _wrap(_blood_text(gift.brief)) + _wrap(Loc.t("UI_BLOOD_NO_SLOTS"), DIM)})
	return button


## Talent slot: always lit, bordered in its own colour.
func _innate_button(gift: Dictionary, side: int) -> Button:
	var button := Button.new()
	button.name = "skill_innate"
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(side, side)
	var color := Color(gift.color)
	for style: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(style, _box(color.darkened(0.72 if style == "normal" else 0.6), color, 12, 0.0))
	var icon := _texture_icon(Sprites.ult_icon(gift.icon, color), 28)
	icon.size = Vector2(28, 28)
	icon.position = Vector2(side - 28, side - 28) * 0.5
	button.add_child(icon)
	return button


## The Blood Fury numbers, filled into the text.
static func _blood_text(id: String) -> String:
	return Loc.t(id).format({"power": _trim("%.1f" % Data.BLOOD_POWER), "hurt": _trim("%.1f" % Data.BLOOD_HURT), "hit": _trim("%.1f" % Data.BLOOD_HIT), "rest": _trim("%.1f" % Data.BLOOD_REST)})


func _fill_innate_side(gift: Dictionary) -> void:
	_side.add_child(_label(Loc.t(gift.name), 14, Color(gift.color).lightened(0.2)))
	_side.add_child(_label(Loc.t("UI_SKILL_INNATE"), 10, DIM))
	_side.add_child(_paragraph(_blood_text(gift.desc), 11, INK))
	for line: Array in [[gift.gain, GOOD], [gift.loss, BAD], [gift.keep, GOLD]]:
		_side.add_child(_paragraph(_blood_text(line[0]), 10, line[1]))


## Position of the Ultimate slot, at the end of its branch.
func _ult_spot(id: String) -> Vector2:
	return Vector2(418, 57 + int(Legacy.info(id).branch) * 118)


## Ultimate slot: yellow frame; below the required realm only a question mark in the mist is visible.
func _ult_button(id: String, side: int, lit: bool, revealed := true) -> Button:
	var ult := Legacy.info(id)
	var button := Button.new()
	button.custom_minimum_size = Vector2(side, side)
	button.focus_mode = Control.FOCUS_NONE
	var color := Color(ult.color) if revealed else Color("8a7ab0")
	for style: String in ["normal", "hover", "pressed"]:
		var fill := color.darkened(0.72 if lit else 0.84)
		var frame := _box(fill if style == "normal" else fill.lightened(0.12), GOLD if lit else color.darkened(0.25), 8, 0.0)
		frame.set_border_width_all(2)
		button.add_theme_stylebox_override(style, frame)
	var icon := _texture_icon(Sprites.ult_icon(ult.icon if revealed else "veil", color), 28)
	icon.size = Vector2(28, 28)
	icon.position = Vector2(side - 28, side - 28) * 0.5
	icon.modulate = Color.WHITE if lit else Color(0.85, 0.85, 0.9, 0.75)
	button.add_child(icon)
	return button


## Description area of an Ultimate slot: mystery, requirements to learn, in enlightenment, or learned.
func _fill_ult_side(id: String) -> void:
	var ult := Legacy.info(id)
	var hero := state.heroes[_tree]
	var color := Color(ult.color).lightened(0.2)
	if not state.legacy_revealed(_tree):
		_side.add_child(_label(Loc.t("UI_ULT_UNKNOWN"), 14, Color("b8a8e0")))
		_side.add_child(_paragraph(Loc.t(ult.hint), 12, INK))
		_side.add_child(_paragraph(Loc.t("UI_ULT_VEIL") % Loc.t(Data.REALMS[Legacy.REALM]), 11, DIM))
		return
	var rank := state.ult_rank(_tree, id)
	var next := state.ult_upgrade(_tree, id)
	_side.add_child(_label(Loc.t(ult.name), 14, color))
	if rank > 0:
		_side.add_child(_label(Loc.t("UI_ULT_RANK") % [rank, Legacy.MAX_RANK], 10, DIM))
	var text := _paragraph(Legacy.describe(id, maxi(rank, 1), not next.is_empty()), 11, INK)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(text)
	if rank > 0:
		_fill_ult_owned(id, next)
		return
	if not hero.insight.is_empty() and hero.insight.id == id:
		var wait := _label("", 12, GOLD)
		wait.name = "ult_wait"
		_side.add_child(wait)
		_live.append(func() -> void:
			if is_instance_valid(wait):
				var left := state.insight_left(_tree) if _tree >= 0 else 0
				@warning_ignore("integer_division")
				wait.text = Loc.t("UI_ULT_INSIGHT") % ("%d:%02d" % [left / 60, left % 60]))
		return
	if not hero.insight.is_empty() or (not hero.trial.is_empty() and hero.trial.id != id):
		_side.add_child(_paragraph(Loc.t("UI_ULT_BUSY"), 11, DIM))
		return
	var label := Loc.t("UI_ULT_ENTER")
	if hero.trial.is_empty():
		_side.add_child(_label(Loc.t("UI_ULT_NEEDS"), 11, DIM))
		for need in state.trial_needs(_tree):
			_side.add_child(_label(("✓ " if need.done else "• ") + str(need.text), 11, GOOD if need.done else BAD))
	else:
		label = (Loc.t("UI_ULT_INSIDE") if state.trial_hero == _tree else Loc.t("UI_ULT_RESUME")) % int(hero.trial.step)
	var enter := _go_button(label, func() -> void:
		if state.enter_trial(_tree, id):
			state.save()
			open_tab(tab))
	enter.name = "ult_enter"
	enter.size_flags_horizontal = Control.SIZE_FILL
	enter.disabled = state.trial_hero == _tree or not state.can_enter_trial(_tree, id)
	if not enter.disabled:
		_glow(enter)
	_side.add_child(enter)


## A learned Ultimate: carried or not, and raising its layer.
func _fill_ult_owned(id: String, next: Dictionary) -> void:
	var held: bool = state.heroes[_tree].ult == id
	_side.add_child(_paragraph(Loc.t("UI_ULT_SWAP_NOTE"), 10, DIM))
	var hold := _go_button(Loc.t("UI_ULT_HELD") if held else Loc.t("UI_ULT_HOLD"), func() -> void: state.set_ult(_tree, "" if held else id))
	hold.name = "ult_hold"
	hold.size_flags_horizontal = Control.SIZE_FILL
	if held:
		hold.add_theme_color_override("font_color", GOLD)
	_side.add_child(hold)
	if next.is_empty():
		return
	var rank := state.ult_rank(_tree, id) + 1
	if int(state.heroes[_tree].realm) < int(next.realm):
		_side.add_child(_label(Loc.t("UI_ULT_UPGRADE_REALM") % [rank, Loc.t(Data.REALMS[int(next.realm)])], 11, DIM))
		return
	var up := _go_button(Loc.t("UI_ULT_UPGRADE") % [rank, next.cost, state.scrolls], func() -> void:
		if state.upgrade_ult(_tree, id):
			state.save())
	up.name = "ult_up"
	up.size_flags_horizontal = Control.SIZE_FILL
	up.disabled = not state.can_upgrade_ult(_tree, id)
	_side.add_child(up)


# --- Choices in the Grounds of Inheritance --------------------------------------

## Places buttons over each door or each answer; rebuilt when the choices change.
func _update_choices() -> void:
	var open: bool = sim.phase == Sim.Phase.CHOICE and not state.settings.collapsed
	_choices.visible = open
	if not open:
		if _choices.get_child_count() > 0:
			_clear(_choices)
		return
	if _choices.get_child_count() > 0:
		return
	_clear(_choices)
	for i in sim.choices.size():
		var pick := sim.choices[i]
		var button := Button.new()
		button.name = "choice_%d" % i
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 11)
		button.add_theme_color_override("font_outline_color", Color("141824"))
		button.add_theme_constant_override("outline_size", 4)
		if pick.has("door"):
			# The whole gate is clickable, with the text above it.
			var door: Dictionary = Legacy.DOORS[pick.door]
			button.text = "%s\n%s" % [Loc.t(door.name), Loc.t(door.note)]
			button.add_theme_color_override("font_color", Color(door.color).lightened(0.35))
			for style: String in ["normal", "hover", "pressed"]:
				var frame := _box(Color(Color(door.color), 0.0 if style == "normal" else 0.16), Color.TRANSPARENT if style == "normal" else Color(door.color), 6, 2.0)
				frame.content_margin_bottom = 74.0
				button.add_theme_stylebox_override(style, frame)
			_choices.add_child(button)
			button.size = Vector2(144, 108)
			button.position = Vector2(sim.choice_x(i) - 72.0, 20)
		else:
			var boon: Dictionary = Legacy.BOONS[pick.boon]
			button.text = "%s  (%s)" % [Loc.t(pick.text), Loc.t(boon.name)]
			button.add_theme_color_override("font_color", Color(boon.color).lightened(0.35))
			for style: String in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(style, _box(Color("1c1a26", 0.92) if style == "normal" else Color("3f3a52"), Color(boon.color), 5, 4.0))
			_choices.add_child(button)
			button.size = Vector2(318, 26)
			button.position = Vector2(280, 24 + i * 31)
		button.pressed.connect(func() -> void:
			sim.choose(i)
			_clear(_choices))


# --- Treasure slots next to the battle -------------------------------------------

## On PC, keys 1 2 3 press the first, second and third slot from the top. The window must be focused to receive keys.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not OS.has_feature("pc"):
		return
	if key.pressed and not key.echo and not (key.ctrl_pressed or key.alt_pressed or key.meta_pressed):
		# By key position, because a Vietnamese keyboard types letters on the number row.
		var slot := DOCK_KEYS.find_custom(func(keys: Array) -> bool: return key.physical_keycode in keys)
		if slot >= 0:
			get_viewport().set_input_as_handled()
			_press_dock(slot)


func _press_dock(slot: int) -> void:
	var slots := _dock.get_children().filter(func(node: Node) -> bool: return node is Button)
	if _dock.visible and slot < slots.size():
		sim.use_relic(slots[slot].get_meta("who"))


## Each team member carrying a treasure gets a slot, stacked up from the bottom-left corner, behind the team.
## An active item can be pressed once per scene and goes dark after use. A passive item is only for viewing.
func _update_dock() -> void:
	_dock.visible = state.trial_hero < 0 and not state.settings.collapsed and not sim.is_cinematic()
	var key := ""
	for who in state.team:
		key += "%d:%s " % [who, sim.relic_of(who)]
	if key != _dock_key:
		_dock_key = key
		_build_dock()
	var seen := ""
	for button: Node in _dock.get_children():
		if button is Button:
			var look := sim.relic_use(button.get_meta("who"))
			if button.get_meta("look") != look:
				button.set_meta("look", look)
				_dress_dock(button, look)
			button.queue_redraw()
			if _dock.visible and _mouse_inside and button.get_global_rect().has_point(pointer.call()):
				seen = "%d/%d/%s" % [button.get_meta("who"), look, state.heroes[button.get_meta("who")].relic]
				if seen != _dock_seen:
					_show_dock_tip(button, look)
	_dock_seen = seen
	_dock_tip.visible = seen != ""


func _build_dock() -> void:
	for child in _dock.get_children():
		if child is Button:
			_dock.remove_child(child)
			child.queue_free()
	_dock_seen = ""
	# Follows the item currently in effect in battle, not the one just chosen for the next scene.
	var bearers := state.team.filter(func(who: int) -> bool: return sim.relic_of(who) != "")
	for i in bearers.size():
		var who: int = bearers[i]
		var button := Button.new()
		button.name = "dock_%d" % who
		button.focus_mode = Control.FOCUS_NONE
		button.set_meta("who", who)
		button.set_meta("look", -1)
		button.size = Vector2(DOCK_SIDE, DOCK_SIDE)
		button.position = Vector2(DOCK_GAP, STRIP_HEIGHT - (bearers.size() - i) * (DOCK_SIDE + DOCK_GAP))
		var icon := _texture_icon(RelicArt.picture(Relics.find(sim.relic_of(who)), Relics.Level.FOUND), 24)
		icon.size = Vector2(24, 24)
		icon.position = Vector2(3, 3)
		button.add_child(icon)
		if OS.has_feature("pc"):
			var number := _label(str(i + 1), 9, INK)
			number.name = "key"
			number.add_theme_color_override("font_outline_color", Color("100f18"))
			number.add_theme_constant_override("outline_size", 4)
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			number.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			number.size = Vector2(DOCK_SIDE - 3.0, DOCK_SIDE)
			button.add_child(number)
		button.pressed.connect(func() -> void: sim.use_relic(who))
		button.draw.connect(_draw_dock.bind(button))
		_dock.add_child(button)


## Border and brightness of a slot according to the treasure's state.
func _dress_dock(button: Button, look: Sim.RelicUse) -> void:
	var ready := look == Sim.RelicUse.READY
	button.disabled = not ready
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW
	var edge := Color("6a7a80")
	if look in [Sim.RelicUse.READY, Sim.RelicUse.WAIT, Sim.RelicUse.DOWN]:
		edge = Color("c9a25a")
	elif look == Sim.RelicUse.SPENT:
		edge = Color("35313f")
	for style: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(style, _box(Color("3a3020", 0.95) if style == "hover" else Color("14121c", 0.8), Color.WHITE if style == "hover" else edge, 5, 0.0))
	button.get_child(0).modulate = {Sim.RelicUse.SPENT: Color(0.28, 0.28, 0.34), Sim.RelicUse.DOWN: Color(0.6, 0.6, 0.65)}.get(look, Color.WHITE)


## An item that can be pressed has a blinking yellow border.
func _draw_dock(button: Button) -> void:
	if button.get_meta("look") == Sim.RelicUse.READY:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
		button.draw_rect(Rect2(Vector2.ONE, button.size - Vector2.ONE * 2.0), Color(GOLD, 0.2 + 0.8 * pulse), false, 2.0)


## The info box sits to the right of the slot, within the battle strip, because the window above it is clipped.
func _show_dock_tip(button: Button, look: Sim.RelicUse) -> void:
	var who: int = button.get_meta("who")
	var index := Relics.find(sim.relic_of(who))
	_clear(_dock_tip)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	_dock_tip.add_child(box)
	var state_line: Array = {
		Sim.RelicUse.READY: [Loc.t("UI_RELIC_READY"), GOLD],
		Sim.RelicUse.WAIT: [Loc.t("UI_RELIC_WAIT"), DIM],
		Sim.RelicUse.DOWN: [Loc.t("UI_RELIC_DOWN"), BAD],
		Sim.RelicUse.SPENT: [Loc.t("UI_RELIC_SPENT"), BAD],
	}.get(look, [Loc.t("UI_RELIC_ALWAYS"), RelicArt.RUNE])
	box.add_child(_label(Relics.title(index), 13, GOLD))
	box.add_child(_label(state_line[0], 10, state_line[1]))
	for line: Array in _wrap(Relics.describe(index)):
		box.add_child(_label(line[0], 11, line[1]))
	box.add_child(_label("%s: %s" % [Loc.t("UI_STELE_CARRIER"), Loc.t(Data.HEROES[who].name)], 10, DIM))
	var chosen := Relics.find(state.heroes[who].relic)
	if chosen != index:
		box.add_child(_label(Loc.t("UI_RELIC_NEXT") % Relics.title(chosen) if chosen >= 0 else Loc.t("UI_RELIC_NEXT_NONE"), 10, GOLD))
	_dock_tip.size = Vector2.ZERO
	var size := _dock_tip.get_combined_minimum_size()
	_dock_tip.position = Vector2(button.position.x + button.size.x + 6.0, clampf(button.position.y + button.size.y * 0.5 - size.y * 0.5, 2.0, maxf(2.0, STRIP_HEIGHT - size.y - 2.0))).round()


func _close_tree() -> void:
	_tree = -1
	_dirty = true


## Lines connecting the slots, lit once the slot behind is unlocked.
func _draw_tree(field: Control, spots: Dictionary, kind: String) -> void:
	for branch: Dictionary in Skills.TREES[kind].branches:
		var before: Array[Vector2] = [spots[kind]]
		var here: Array[Vector2] = []
		var tier := 0
		for node: Dictionary in branch.nodes:
			if node.tier != tier:
				before = here
				here = []
				tier = node.tier
			here.append(spots[node.id])
			var open := state.skill_open(_tree, node.id)
			for from in before:
				field.draw_line(from, spots[node.id], Color("141824"), 5.0)
				field.draw_line(from, spots[node.id], Color(branch.color) if open else Color("4a4258"), 2.0)
	# Ultimates stand in their own column, linked to no branch: points in any branch can learn both.
	field.draw_line(Vector2(388, 14), Vector2(388, 218), Color("4a4258"), 1.0)


## White frame around the selected slot, number 1 or 2 on a carried move.
func _draw_skill_mark(button: Button, id: String) -> void:
	if id == _skill_pick:
		button.draw_rect(Rect2(Vector2(-2, -2), button.size + Vector2(4, 4)), Color.WHITE, false, 1.0)
	if id == state.heroes[_tree].ult:
		button.draw_circle(Vector2(button.size.x - 2, 2), 6.0, Color("1b1a14"))
		button.draw_circle(Vector2(button.size.x - 2, 2), 4.5, GOLD)
	var slot: int = state.heroes[_tree].loadout.find(id)
	if slot >= 0:
		button.draw_circle(Vector2(button.size.x - 2, 2), 7.0, Color("1b1a14"))
		button.draw_circle(Vector2(button.size.x - 2, 2), 6.0, GOLD)
		button.draw_string(theme.default_font if theme.default_font != null else ThemeDB.fallback_font, Vector2(button.size.x - 5, 6), str(slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("1b1a14"))


## Right side: the two carried moves, description of the slot being viewed, plus and minus point buttons.
func _fill_skill_side() -> void:
	_clear(_side)
	var gift: Dictionary = Skills.TREES[Data.HEROES[_tree].id].get("innate", {})
	if _skill_shown == INNATE and not gift.is_empty():
		# Long reading, so use the whole column and don't keep the two carried moves at the top.
		_fill_innate_side(gift)
		return
	var hero := state.heroes[_tree]
	var worn := HBoxContainer.new()
	worn.add_theme_constant_override("separation", 4)
	# The body cultivator carries no moves, so there is no such row.
	worn.visible = Skills.is_active(Data.HEROES[_tree].id)
	_side.add_child(worn)
	worn.add_child(_label(Loc.t("UI_TREE_CARRY"), 10, DIM))
	for slot in Skills.SLOTS:
		var held: String = hero.loadout[slot]
		var button := _skill_button(held, 30, held != "")
		button.name = "held_%d" % slot
		button.pressed.connect(func() -> void:
			if held != "":
				_skill_pick = held
				_skill_shown = held
			_dirty = true)
		worn.add_child(button)

	var id := _skill_shown
	if not Legacy.info(id).is_empty():
		_fill_ult_side(id)
		return
	var node := Skills.node(id)
	var rank := state.skill_rank(_tree, id)
	_side.add_child(_label(Loc.t(node.name), 14, Color(node.color).lightened(0.2)))
	var about := Loc.t("UI_SKILL_PASSIVE")
	if node.has("auto"):
		about = Loc.t("UI_SKILL_AUTO")
	if Skills.is_active(id):
		about = Loc.t("UI_SKILL_ACTIVE") % _trim("%.1f" % _cooldown(_tree, id, maxi(rank, 1)))
	_side.add_child(_label(Loc.t("UI_SKILL_RANK") % [about, rank, node.max], 10, DIM))
	var text := _label(Skills.describe(id, maxi(rank, 1), rank > 0 and rank < int(node.max)), 11, INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(text)
	if not gift.is_empty() and Loc.t(node.desc).contains(Loc.t(gift.name)):
		# If this move uses the talent, remind what it is.
		_side.add_child(_paragraph(_blood_text(gift.brief), 10, Color(gift.color).lightened(0.35)))
	if not state.skill_open(_tree, id):
		var need: int = Skills.TIER_NEED[node.tier]
		_side.add_child(_label(Loc.t("UI_SKILL_NEED") % [need, state.branch_points(_tree, node.branch, node.tier)], 10, BAD))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_side.add_child(row)
	for entry: Array in [
		["skill_minus", "−", state.can_forget(_tree, id), func() -> void: state.forget(_tree, id)],
		["skill_plus", "+", state.can_learn(_tree, id), func() -> void: state.learn(_tree, id)],
		["skill_max", Loc.t("UI_SKILL_MAX"), state.can_learn(_tree, id), func() -> void: state.learn(_tree, id, 99)],
	]:
		var button := _small_button(entry[1], "")
		button.name = entry[0]
		button.custom_minimum_size.y = 24
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not entry[2]
		button.pressed.connect(entry[3])
		row.add_child(button)
	if not Skills.is_active(id):
		return
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 4)
	_side.add_child(slots)
	for slot in Skills.SLOTS:
		var here: bool = hero.loadout[slot] == id
		var button := _small_button(Loc.t("UI_SKILL_DROP") % (slot + 1) if here else Loc.t("UI_SKILL_PUT") % (slot + 1), "")
		button.name = "equip_%d" % slot
		button.custom_minimum_size.y = 24
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = rank == 0
		if here:
			button.add_theme_color_override("font_color", GOLD)
		button.pressed.connect(func() -> void: state.set_loadout(_tree, slot, "" if here else id))
		slots.add_child(button)


# --- Bag ------------------------------------------------------------------------

## The bag, showing only gems for one slot of one hero, best first.
func _aim_bag(who: int, slot: int) -> void:
	if tab != Tab.BAG:
		open_tab(Tab.BAG)
	_pocket = Pocket.GEAR
	_aim = who
	_bag_slot = slot
	_bag_set = ""
	_fusing = false
	_picked = {}
	_dirty = true


## Who the bag is judging gems for: the hero aimed at, or the first of the team.
func _judge() -> int:
	return _aim if _aim >= 0 else state.team[0]


func _build_bag() -> void:
	if _pocket != Pocket.GEAR:
		_build_goods()
		return
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 8)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 452
	left.add_theme_constant_override("separation", 5)
	columns.add_child(left)

	var head := _pocket_row(left)
	var count := _label("%d/%d" % [state.bag.size(), Gems.BAG_SIZE], 11, BAD if state.bag.size() >= Gems.BAG_SIZE else DIM)
	head.add_child(count)
	head.move_child(count, 3)
	if _aim >= 0:
		var aim := _small_button("%s · %s ×" % [Loc.t("UI_GEM_SLOT") % _bag_slot if _bag_slot > 0 else Loc.t("UI_GEM_ANY_SLOT"), Loc.t(Data.HEROES[_aim].name)], "")
		aim.name = "bag_aim"
		aim.add_theme_color_override("font_color", GOLD)
		aim.pressed.connect(func() -> void:
			_aim = -1
			_bag_slot = 0
			_dirty = true)
		_hover.append({"node": aim, "index": -1, "tip": [[Loc.t("UI_GEM_AIM_TIP"), INK]]})
		head.add_child(aim)
	var fuse := _small_button(Loc.t("UI_GEM_FUSE"), "")
	fuse.name = "fuse"
	fuse.toggle_mode = true
	fuse.button_pressed = _fusing
	fuse.pressed.connect(func() -> void:
		_fusing = not _fusing
		_fuse = []
		_dirty = true)
	head.add_child(fuse)
	var better := _small_button(Loc.t("UI_GEM_BETTER"), "")
	better.name = "bag_better"
	better.toggle_mode = true
	better.button_pressed = _only_better
	better.pressed.connect(func() -> void:
		_only_better = not _only_better
		_dirty = true)
	_hover.append({"node": better, "index": -1, "tip": [[Loc.t("UI_GEM_BETTER"), GOLD]] + _wrap(Loc.t("UI_GEM_BETTER_TIP") % Loc.t(Data.HEROES[_judge()].name))})
	head.add_child(better)
	for button: Button in head.get_children().filter(func(node: Node) -> bool: return node is Button):
		_squeeze(button)

	left.add_child(_gem_filters())
	# A gem that has just been merged away by itself drops out of the selection.
	_fuse = _fuse.filter(func(gem: Dictionary) -> bool: return _bag_index(gem) >= 0)
	var gains := {}
	var shown := state.bag.filter(func(gem: Dictionary) -> bool:
		return (_bag_set == "" or gem.suit == _bag_set) and (_bag_slot == 0 or int(gem.slot) == _bag_slot) \
			and (not _fusing or _fuse_fits(gem)))
	if _aim >= 0 or _only_better:
		for gem: Dictionary in shown:
			gains[_bag_index(gem)] = -INF if Gems.is_wild(gem) else state.fair_gain(_judge(), gem)
	if _only_better:
		shown = shown.filter(func(gem: Dictionary) -> bool: return gains[_bag_index(gem)] > 0.0005)
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var one: float = gains.get(_bag_index(a), Gems.rank(a))
		var two: float = gains.get(_bag_index(b), Gems.rank(b))
		return one > two if one != two else _bag_index(a) < _bag_index(b))
	var list := _scroll_list("gems")
	left.add_child(list)
	var grid := GridContainer.new()
	grid.name = "gem_grid"
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 3)
	list.add_child(grid)
	for gem: Dictionary in shown:
		var index := _bag_index(gem)
		var chosen := _in_fuse(gem) if _fusing else is_same(gem, _picked)
		var button := _gem_button(gem, GEM_CELL, gains.get(index, 0.0) > 0.0005, chosen)
		button.name = "gem_%d" % index
		if _scrap_sure and state.is_spare(gem) or _fusing and _fuse.size() == Gems.MERGE_COUNT and not chosen:
			button.modulate.a = 0.35
		button.pressed.connect(_pick_gem.bind(gem))
		_hover.append({"node": button, "gem": gem, "index": -1 if _fusing else index, "note": ""})
		grid.add_child(button)
	if shown.is_empty():
		var none := _paragraph(Loc.t("UI_BAG_EMPTY") if state.bag.is_empty() else Loc.t("UI_GEM_NONE"))
		none.custom_minimum_size.x = 420
		grid.columns = 1
		grid.add_child(none)
	left.add_child(_scrap_row())

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 8.0))
	columns.add_child(card)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 1)
	card.add_child(_side)
	# Keep the viewed gem when the panel is rebuilt; the next frame updates it to the mouse.
	_shown = _shown if _shown < state.bag.size() and _shown >= 0 else _bag_index(_picked)
	_fill_side()


func _in_fuse(gem: Dictionary) -> bool:
	return _fuse.any(func(other: Dictionary) -> bool: return is_same(other, gem))


func _fuse_fits(gem: Dictionary) -> bool:
	return Gems.fits_merge(gem, gem if _fuse.is_empty() else _fuse[0])


func _pick_gem(gem: Dictionary) -> void:
	_dirty = true
	_scrap_one = false
	if not _fusing:
		_picked = gem
		_wild_pick = ""
	elif _in_fuse(gem):
		_fuse = _fuse.filter(func(other: Dictionary) -> bool: return not is_same(other, gem))
	elif _fuse.size() < Gems.MERGE_COUNT:
		_fuse.append(gem)


## Two rows of choices in one: which set, which slot.
func _gem_filters() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	for kind: String in [""] + Gems.SETS.keys():
		row.add_child(_set_filter("bag_set_", kind, _bag_set, func() -> void: _bag_set = "" if _bag_set == kind else kind))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	for slot in Gems.SLOTS + 1:
		row.add_child(_slot_filter("bag_slot_", slot, _bag_slot, func() -> void: _bag_slot = 0 if _bag_slot == slot else slot))
	return row


func _set_filter(id: String, kind: String, now: String, act: Callable) -> Button:
	var button := _small_button(Loc.t("UI_GEM_ANY_SET") if kind == "" else "", "")
	button.name = id + kind
	_squeeze(button)
	button.custom_minimum_size = Vector2(24, 24)
	button.toggle_mode = true
	button.button_pressed = kind == now
	if kind != "":
		var icon := _texture_icon(GemArt.icon(kind), 14)
		icon.size = Vector2(14, 14)
		icon.position = Vector2(5, 5)
		button.add_child(icon)
		_hover.append({"node": button, "index": -1, "tip": _suit_tip(kind)})
	button.pressed.connect(func() -> void:
		act.call()
		_dirty = true)
	return button


func _slot_filter(id: String, slot: int, now: int, act: Callable) -> Button:
	var button := _small_button(str(slot) if slot > 0 else Loc.t("UI_GEM_ANY_SLOT"), "")
	button.name = "%s%d" % [id, slot]
	_squeeze(button)
	button.custom_minimum_size = Vector2(20, 24)
	button.toggle_mode = true
	button.button_pressed = slot == now
	button.pressed.connect(func() -> void:
		act.call()
		_dirty = true)
	return button


## The rule for spare gems: how many stars, which rarity, whether it works by itself, and a button that breaks up what
## the bag holds now. The button asks twice.
func _scrap_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "scrap_row"
	row.add_theme_constant_override("separation", 3)
	var star := int(state.settings.scrap_star)
	var rarity := int(state.settings.scrap_rarity)
	var tip: Array[Array] = [[Loc.t("UI_GEM_SCRAP"), GOLD]]
	tip.append_array(_wrap(Loc.t("UI_GEM_SCRAP_RULE")) + _wrap(Loc.t("UI_GEM_SCRAP_KEEP"), DIM))
	var title := _label(Loc.t("UI_GEM_SCRAP"), 11, DIM)
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	_hover.append({"node": title, "index": -1, "tip": tip})
	row.add_child(title)
	var stars := _small_button(Loc.t("UI_GEM_SCRAP_ANY") if star >= State.SCRAP_ALL else Loc.t("UI_GEM_SCRAP_STAR") % star, "")
	stars.name = "scrap_star"
	stars.pressed.connect(state.turn_scrap_star)
	var kinds := _small_button(Loc.t("UI_GEM_SCRAP_RARITY") % Gems.rarity_name(rarity), "")
	kinds.name = "scrap_rarity"
	kinds.add_theme_color_override("font_color", Gems.rarity_color(rarity))
	kinds.pressed.connect(state.turn_scrap_rarity)
	var auto := _small_button("%s: %s" % [Loc.t("UI_GEM_SCRAP_AUTO"), Loc.t("UI_ON") if state.settings.auto_scrap else Loc.t("UI_OFF")], "")
	auto.name = "scrap_auto"
	auto.toggle_mode = true
	auto.button_pressed = state.settings.auto_scrap
	auto.pressed.connect(func() -> void:
		state.settings.auto_scrap = not state.settings.auto_scrap
		_dirty = true)
	var spare := state.spare_gems()
	var all := _small_button(Loc.t("UI_GEM_SURE") if _scrap_sure else Loc.t("UI_GEM_SCRAP_NOW") % spare.size(), "")
	all.name = "scrap_all"
	all.disabled = spare.is_empty()
	all.pressed.connect(func() -> void:
		if _scrap_sure:
			state.scrap(state.spare_gems())
			state.save()
		_scrap_sure = not _scrap_sure
		_dirty = true)
	if spare.is_empty():
		_scrap_sure = false
	if _scrap_sure:
		all.add_theme_color_override("font_color", BAD)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for node: Control in [stars, kinds, auto, gap, all]:
		row.add_child(node)
		if node is Button:
			_squeeze(node)
			node.custom_minimum_size.y = 20
	for button: Button in [stars, kinds, auto]:
		_hover.append({"node": button, "index": -1, "tip": tip})
		button.pressed.connect(func() -> void:
			_scrap_sure = false
			state.save())
	return row


## Right side of the bag: the gem being viewed, or the three being merged.
func _fill_side() -> void:
	_hover = _hover.filter(func(entry: Dictionary) -> bool: return not entry.get("side", false))
	var before := _hover.size()
	_clear(_side)
	if _fusing:
		_fill_fuse()
	elif _shown < 0:
		var hint := _paragraph(Loc.t("UI_BAG_HELP") if not state.bag.is_empty() else Loc.t("UI_BAG_EMPTY"), 12)
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_side.add_child(hint)
	elif Gems.is_wild(state.bag[_shown]):
		_fill_wild(state.bag[_shown])
	else:
		_fill_gem(state.bag[_shown])
	for entry in _hover.slice(before):
		entry.side = true


## Everything about a gem. Returns the last row, where it drops, which has room for a button.
func _add_gem_text(gem: Dictionary) -> HBoxContainer:
	_side.add_child(_gem_head(gem))
	var main: Array = _gem_lines(gem)[0]
	_side.add_child(_label(main[0], 12, main[1]))
	_side.add_child(_sub_grid(gem))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_side.add_child(row)
	var places := _label(_gem_places(gem), 10, DIM)
	places.clip_text = true
	places.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(places)
	return row


func _fill_gem(gem: Dictionary) -> void:
	var pinned := is_same(gem, _picked)
	var row := _add_gem_text(gem)
	if pinned:
		var gone := _small_button(Loc.t("UI_GEM_SURE") if _scrap_one else Loc.t("UI_GEM_SCRAP_ONE") % Gems.scrap_value(gem), "")
		gone.name = "scrap_one"
		_squeeze(gone)
		if _scrap_one:
			gone.add_theme_color_override("font_color", BAD)
		gone.pressed.connect(func() -> void:
			if _scrap_one:
				state.scrap([gem])
				state.save()
			_scrap_one = not _scrap_one
			_dirty = true)
		_hover.append({"node": gone, "index": -1, "tip": [[Loc.t("UI_GEM_SCRAP_ONE_TIP"), INK]]})
		row.add_child(gone)
	var rows := VBoxContainer.new()
	rows.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	rows.add_theme_constant_override("separation", 2)
	_side.add_child(rows)
	var who: Array = state.team if _aim < 0 or _aim in state.team else ([_aim] + state.team).slice(0, 3)
	for i: int in who:
		rows.add_child(_fit_row(i, gem, pinned))


## How a gem would suit one hero, compared at the level of the one worn, and the sets it breaks or completes.
func _fit_row(index: int, gem: Dictionary, pinned: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 32
	row.add_theme_constant_override("separation", 6)
	row.add_child(_icon(Data.HEROES[index].id, 24))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -4)
	var gain := state.fair_gain(index, gem)
	var plus := state.fair_plus(index, gem)
	var power := _label((_gain_text(gain) if absf(gain) > 0.0005 else Loc.t("UI_GEAR_SAME")) + (" " + Loc.t("UI_GEM_AT") % plus if plus > int(gem.plus) else ""), 11, _gain_color(gain))
	power.clip_text = true
	words.add_child(power)
	var change := state.set_change(index, gem)
	var names := func(kinds: Array) -> String: return ", ".join(kinds.map(Gems.suit_name))
	var note := _label(
		Loc.t("UI_GEM_BREAKS") % names.call(change.lost) if not change.lost.is_empty()
		else Loc.t("UI_GEM_COMPLETES") % names.call(change.won) if not change.won.is_empty()
		else Loc.t("UI_GEM_FILLS") if state.heroes[index].gems[gem.slot - 1].is_empty() else Loc.t("UI_GEM_SETS_SAME"),
		10, BAD if not change.lost.is_empty() else GOOD if not change.won.is_empty() else DIM)
	note.clip_text = true
	words.add_child(note)
	row.add_child(words)
	if pinned:
		var wear := _small_button(Loc.t("UI_WEAR"), "")
		wear.name = "wear_%d" % index
		wear.custom_minimum_size.y = 24
		wear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_squeeze(wear)
		wear.pressed.connect(func() -> void:
			# The gem taken off takes this one's place and is selected, so one more click swaps back.
			var old: Dictionary = state.heroes[index].gems[gem.slot - 1]
			state.equip_from_bag(index, _bag_index(gem))
			_picked = old
			state.save())
		row.add_child(wear)
	return row


## A gem from the tower: everything is known but the set, which the player chooses once and for all.
func _fill_wild(gem: Dictionary) -> void:
	if not is_same(gem, _picked):
		_wild_pick = ""
	_add_gem_text(gem)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 3)
	_side.add_child(grid)
	for kind: String in Gems.SETS:
		var button := _small_button("", "")
		button.name = "wild_%s" % kind
		button.custom_minimum_size = Vector2(48, 30)
		button.toggle_mode = true
		button.button_pressed = _wild_pick == kind
		var icon := _texture_icon(GemArt.icon(kind, int(gem.slot)), 28)
		icon.size = Vector2(28, 28)
		icon.position = Vector2(10, 1)
		button.add_child(icon)
		button.pressed.connect(func() -> void:
			_picked = gem
			_wild_pick = kind
			_dirty = true)
		_hover.append({"node": button, "index": -1, "tip": _suit_tip(kind)})
		grid.add_child(button)
	var about := _paragraph(Loc.t("UI_GEM_WILD") if _wild_pick == "" else "%s: %s" % [Gems.suit_name(_wild_pick), Gems.suit_text(_wild_pick)], 11)
	about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	about.max_lines_visible = 3
	_side.add_child(about)
	var seal := _small_button(Loc.t("UI_GEM_WILD_NONE") if _wild_pick == "" else Loc.t("UI_GEM_WILD_SEAL") % Gems.suit_name(_wild_pick), "")
	seal.name = "wild_seal"
	seal.custom_minimum_size.y = 24
	seal.disabled = _wild_pick == ""
	_squeeze(seal)
	seal.pressed.connect(func() -> void:
		state.choose_set(gem, _wild_pick)
		_wild_pick = ""
		state.save())
	_side.add_child(seal)


## Merging: the three gems, what the new one keeps, and the switches that do it by themselves.
func _fill_fuse() -> void:
	var full := _fuse.size() == Gems.MERGE_COUNT
	_side.add_child(_label(Loc.t("UI_GEM_FUSE_TITLE"), 12, Color.WHITE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_side.add_child(row)
	for i in Gems.MERGE_COUNT:
		if i >= _fuse.size():
			row.add_child(_blank_gem())
			continue
		var button := _gem_button(_fuse[i])
		button.name = "fuse_%d" % i
		button.pressed.connect(_pick_gem.bind(_fuse[i]))
		row.add_child(button)
	row.add_child(_label("→", 16, GOLD))
	if full:
		var kind: String = _fuse[0].suit if Gems.shared(_fuse, "suit") else ""
		var result := _gem_button({"suit": kind, "slot": _fuse[0].slot if Gems.shared(_fuse, "slot") else 0, "star": _fuse[0].star, "rarity": int(_fuse[0].rarity) + 1, "plus": 0})
		result.disabled = true
		row.add_child(result)
	else:
		row.add_child(_blank_gem())
	var keeps := GridContainer.new()
	keeps.columns = 2
	keeps.add_theme_constant_override("h_separation", 6)
	keeps.add_theme_constant_override("v_separation", -3)
	_side.add_child(keeps)
	for line: Array in [["UI_GEM_WORD_SET", "suit", Gems.suit_name], ["UI_GEM_WORD_SLOT", "slot", func(slot: Variant) -> String: return str(int(slot))], ["UI_GEM_WORD_MAIN", "main", func(stat: String) -> String: return _stat_name(stat, true)]]:
		keeps.add_child(_label(Loc.t(line[0]), 10, DIM))
		var names: Array = []
		for gem in _fuse:
			var word: String = line[2].call(gem[line[1]])
			if not word in names:
				names.append(word)
		var text := _paragraph(Loc.t("UI_GEM_KEEP_RULE") if names.is_empty() else Loc.t("UI_GEM_KEEPS") % names[0] if names.size() == 1 else Loc.t("UI_GEM_RANDOM") % " / ".join(names), 10, DIM if names.is_empty() else GOOD if names.size() == 1 else GOLD)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keeps.add_child(text)
	var back := 0
	for gem in _fuse:
		back += Gems.refund(gem)
	if full:
		_side.add_child(_label(Loc.t("UI_GEM_FUSE_GIVES") % [Gems.rarity_name(int(_fuse[0].rarity) + 1), int(_fuse[0].rarity) + 1], 11, Gems.rarity_color(int(_fuse[0].rarity) + 1)))
	if back > 0:
		_side.add_child(_label(Loc.t("UI_GEM_REFUND") % back, 11, Alchemy.DUST))
	var autos := HBoxContainer.new()
	autos.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	autos.add_theme_constant_override("separation", 4)
	autos.add_child(_label(Loc.t("UI_GEM_AUTO_FUSE"), 11, DIM))
	for rarity in state.settings.auto_merge.size():
		autos.add_child(_auto_merge_button(rarity))
	_side.add_child(autos)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 4)
	_side.add_child(acts)
	var help := _small_button(Loc.t("UI_GEM_SUGGEST"), "")
	help.name = "fuse_suggest"
	help.pressed.connect(func() -> void:
		_fuse = state.suggest_merge()
		_bag_set = ""
		_bag_slot = 0
		if _fuse.is_empty():
			notice(Loc.t("NOTICE_NO_MERGE"))
		_dirty = true)
	var go := _small_button(Loc.t("UI_GEM_FUSE") if full else Loc.t("UI_GEM_FUSE_SHORT") % (Gems.MERGE_COUNT - _fuse.size()), "")
	go.name = "fuse_go"
	go.disabled = not full
	go.add_theme_color_override("font_color", GOLD)
	go.pressed.connect(func() -> void:
		var made := state.merge(_fuse)
		_fuse = []
		if not made.is_empty():
			_fusing = false
			_picked = made
			_shown = -1
			state.save()
		_dirty = true)
	for button: Button in [help, go]:
		_squeeze(button)
		button.custom_minimum_size.y = 24
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(button)


func _blank_gem() -> Button:
	var button := _small_button("?", "")
	button.custom_minimum_size = GEM_CELL
	button.disabled = true
	return button


## Rarity icon; click to toggle auto-merge. When on, a light runs around its border.
func _auto_merge_button(rarity: int) -> Button:
	var on: bool = state.settings.auto_merge[rarity]
	var color := Gems.rarity_color(rarity)
	var button := Button.new()
	button.name = "auto_merge_%d" % rarity
	button.custom_minimum_size = Vector2(24, 24)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _box(color.darkened(0.6 if on else 0.78), color.darkened(0.5), 3))
	button.add_theme_stylebox_override("hover", _box(color.darkened(0.45), color.darkened(0.2), 3))
	button.draw.connect(_draw_auto_merge.bind(button, color, on))
	if on:
		_live.append(button.queue_redraw)
	button.pressed.connect(func() -> void:
		state.set_auto_merge(rarity, not state.settings.auto_merge[rarity])
		state.save())
	_hover.append({"node": button, "index": -1, "tip": [
		[Loc.t("UI_AUTO_MERGE") % [Gems.rarity_name(rarity), Loc.t("UI_AUTO_MERGE_ON") if on else Loc.t("UI_AUTO_MERGE_OFF")], color.lightened(0.15)]]
		+ _wrap(Loc.t("UI_AUTO_MERGE_RULE") % [Gems.rarity_name(rarity), Gems.rarity_name(rarity + 1)])
		+ _wrap(Loc.t("UI_AUTO_MERGE_KEEP"), DIM)
		+ [[Loc.t("UI_AUTO_MERGE_CLICK") % (Loc.t("UI_WORD_OFF") if on else Loc.t("UI_WORD_ON")), DIM]]})
	return button


func _draw_auto_merge(button: Button, color: Color, on: bool) -> void:
	var middle := (button.size * 0.5).floor()
	var gem := color if on else color.darkened(0.3)
	# The gem: row by row, narrow at both ends.
	var rows: Array[int] = [2, 4, 5, 5, 4, 3, 2, 1]
	for i in rows.size():
		var y := middle.y - rows.size() + i * 2.0
		button.draw_rect(Rect2(middle.x - rows[i] - 1, y, rows[i] * 2 + 2, 2), Color("141824"))
		button.draw_rect(Rect2(middle.x - rows[i], y, rows[i], 2), gem.lightened(0.35))
		button.draw_rect(Rect2(middle.x, y, rows[i], 2), gem.darkened(0.15))
	if not on:
		return
	# Two light streaks chasing each other around the border, tails fading.
	var side := button.size - Vector2(2, 2)
	var total := (side.x + side.y) * 2.0
	var head := fmod(Time.get_ticks_msec() / 1000.0 * 60.0, total)
	var tail := total * 0.36
	for start: float in [0.0, total * 0.5]:
		var step := tail
		while step >= 0.0:
			var at := fposmod(head + start - step, total)
			var pos := Vector2(at, 0)
			if at >= side.x * 2.0 + side.y:
				pos = Vector2(0, total - at)
			elif at >= side.x + side.y:
				pos = Vector2(side.x * 2.0 + side.y - at, side.y)
			elif at >= side.x:
				pos = Vector2(side.x, at - side.x)
			var glow := 1.0 - step / tail
			button.draw_rect(Rect2(pos.round(), Vector2(2, 2)), color.lerp(Color.WHITE, glow * 0.8).lightened(0.2) * Color(1, 1, 1, glow))
			step -= 1.0


## Compact numbers that still show small differences: 4.5, 128, 1.24K, 12.3K, 128K.
static func _num(value: float) -> String:
	if value < 10.0:
		return _trim("%.1f" % value)
	if value < 1000.0:
		return str(roundi(value))
	if value < 9995.0:
		return "%.2fK" % (value / 1000.0)
	var text := Data.fmt(value)
	var dot := text.find(".")
	return text.substr(0, dot) + text.substr(dot + 2) if dot >= 3 else text


static func _trim(text: String) -> String:
	return text.trim_suffix(".0")


# --- Hovering ---------------------------------------------------------------

## Tracks the item slot under the mouse: in the bag it changes the comparison, elsewhere it shows the info box.
func _update_hover() -> void:
	# While a click is in progress keep things as they are, or the button under the mouse might be replaced.
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var hit := {}
	if _panel.visible and _mouse_inside:
		var at: Vector2 = pointer.call()
		for entry in _hover:
			if entry.node.get_global_rect().has_point(at):
				hit = entry
				break
	if _panel.visible and tab == Tab.BAG and _pocket != Pocket.GEAR:
		var goods: Dictionary = hit.get("goods", _goods_pick)
		if not (goods.is_empty() and _goods_shown.is_empty()) and not _same_goods(goods, _goods_shown):
			_goods_shown = goods
			_goods_confirm = ""
			_fill_goods_side()
			return
	if _panel.visible and tab == Tab.BAG and _pocket == Pocket.GEAR:
		var want: int = hit.index if hit.get("index", -1) >= 0 else _bag_index(_picked)
		if want != _shown:
			_shown = want
			_fill_side()
			return
	if _panel.visible and tab == Tab.TEAM and _tree >= 0:
		var seen: String = hit.get("skill", _skill_pick)
		if seen != _skill_shown:
			_skill_shown = seen
			_fill_skill_side()
	if hit.is_empty() or hit.index >= 0 or hit.has("skill") or hit.has("goods"):
		_tip.visible = false
		_tip_node = null
	elif hit.node != _tip_node:
		_tip_node = hit.node
		_show_tip(hit)


func _show_tip(entry: Dictionary) -> void:
	_clear(_tip)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	if entry.has("tip"):
		for line: Array in entry.tip:
			box.add_child(_label(line[0], 13 if line == entry.tip[0] else 11, line[1]))
	else:
		box.add_child(_gem_head(entry.gem))
		for line in _gem_lines(entry.gem):
			box.add_child(_gem_line(line, 12))
		if entry.note != "":
			box.add_child(_label(entry.note, 10, DIM))
	_tip.add_child(box)
	_tip.visible = true
	_tip.size = Vector2.ZERO
	# Stay entirely inside the panel, because the window outside it is clipped. Prefer above the item slot.
	var size := _tip.get_combined_minimum_size()
	var spot: Rect2 = entry.node.get_global_rect()
	var area := _panel.get_global_rect().grow(-4.0)
	var y := spot.position.y - size.y - 4.0
	if y < area.position.y:
		y = spot.end.y + 4.0
	var x := spot.get_center().x - size.x * 0.5
	if y + size.y > area.end.y:
		# Fits neither above nor below: beside it, if there is room.
		if spot.position.x - size.x - 4.0 >= area.position.x:
			x = spot.position.x - size.x - 4.0
		elif spot.end.x + size.x + 4.0 <= area.end.x:
			x = spot.end.x + 4.0
		y = spot.get_center().y - size.y * 0.5
	_tip.position = Vector2(x, y).clamp(area.position, area.end - size).round()


# --- Materials and pills --------------------------------------------------------

## The bag's three compartments, placed on the first row.
func _pocket_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.custom_minimum_size.y = 24
	parent.add_child(row)
	var notes: Array[String] = [Loc.t("UI_BAG_COUNT") % [state.bag.size(), Gems.BAG_SIZE], Loc.t("UI_GOODS_ABOUT"), Loc.t("UI_PILLS_ABOUT")]
	for i in 3:
		var button := _small_button([Loc.t("UI_POCKET_GEAR"), Loc.t("UI_POCKET_GOODS"), Loc.t("UI_POCKET_PILLS")][i], "")
		button.name = "pocket_%d" % i
		button.toggle_mode = true
		button.button_pressed = _pocket == i
		button.pressed.connect(func() -> void:
			_picked = {}
			_shown = -1
			_fusing = false
			_pocket = i as Pocket
			_goods_pick = {}
			_goods_shown = {}
			_dirty = true)
		_squeeze(button)
		_hover.append({"node": button, "index": -1, "tip": [[[Loc.t("UI_POCKET_GEAR"), Loc.t("UI_POCKET_GOODS"), Loc.t("UI_POCKET_PILLS")][i], Color.WHITE], [notes[i], DIM]]})
		row.add_child(button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	return row


## Everything in the open compartment: {kind, id, count}, plus years for herbs.
func _goods() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _pocket == Pocket.PILLS:
		for i in state.pills.size():
			if state.pills[i] > 0:
				result.append({"kind": "pill", "id": i, "count": state.pills[i]})
		return result
	for i in state.cores.size():
		if state.cores[i] > 0:
			result.append({"kind": "core", "id": i, "count": state.cores[i]})
	if state.scrolls > 0:
		result.append({"kind": "scroll", "id": 0, "count": state.scrolls})
	for i in state.seeds.size():
		if state.seeds[i] > 0:
			result.append({"kind": "seed", "id": i, "count": state.seeds[i]})
	# Plants of the same kind and age share one slot, older ones first.
	var piles := {}
	for herb in state.herbs:
		var key := Vector2i(herb.id, -int(herb.years))
		piles[key] = int(piles.get(key, 0)) + 1
	var keys := piles.keys()
	keys.sort()
	for key: Vector2i in keys:
		result.append({"kind": "herb", "id": key.x, "years": -key.y, "count": piles[key]})
	return result


func _build_goods() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 8)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size.x = 293
	columns.add_child(left)
	_pocket_row(left)
	var scroll := _scroll_list("goods_%d" % _pocket)
	left.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	var goods := _goods()
	for i in maxi(35, ceili(goods.size() / 7.0) * 7):
		var loot: Dictionary = goods[i] if i < goods.size() else {}
		var button := Button.new()
		button.custom_minimum_size = Vector2(36, 36)
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = loot.is_empty()
		grid.add_child(button)
		if loot.is_empty():
			continue
		button.name = "goods_%s_%d" % [loot.kind, loot.id]
		var color: Color = Alchemy.describe(loot).color
		var chosen := _same_goods(loot, _goods_pick)
		button.add_theme_stylebox_override("normal", _box(color.darkened(0.7), Color.WHITE if chosen else color.darkened(0.2)))
		button.add_theme_stylebox_override("hover", _box(color.darkened(0.5), color))
		var icon := _goods_picture(loot, 28)
		icon.position = Vector2(4, 2)
		icon.size = Vector2(28, 28)
		button.add_child(icon)
		var count := _label(Loc.t("UI_YEARS_SHORT") % loot.years if loot.kind == "herb" else "×%d" % loot.count, 9, Color.WHITE)
		count.add_theme_color_override("font_outline_color", Color("141824"))
		count.add_theme_constant_override("outline_size", 4)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		# Align to the slot's right edge, so four-digit numbers don't spill into the next slot.
		count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BEGIN
		button.add_child(count)
		button.pressed.connect(func() -> void:
			_goods_pick = loot
			_goods_shown = loot
			_goods_confirm = ""
			_dirty = true)
		_hover.append({"node": button, "index": -1, "goods": loot})
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 4)
	columns.add_child(_side)
	# The count may have just changed, so fetch the pinned item again; unpin it if used up.
	for held: String in ["_goods_pick", "_goods_shown"]:
		var now := goods.filter(_same_goods.bind(get(held)))
		set(held, now[0] if not now.is_empty() else {})
	_fill_goods_side()


static func _same_goods(a: Dictionary, b: Dictionary) -> bool:
	return not b.is_empty() and a.kind == b.kind and a.id == b.id and a.get("years", 0) == b.get("years", 0)


func _fill_goods_side() -> void:
	_clear(_side)
	if _goods_shown.is_empty():
		var text := Loc.t("UI_GOODS_EMPTY")
		if _pocket == Pocket.PILLS:
			text = Loc.t("UI_PILLS_PICK") if not _goods().is_empty() else Loc.t("UI_PILLS_EMPTY")
		_side.add_child(_paragraph(text))
		return
	var loot := _goods_shown
	var about := Alchemy.describe(loot)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_goods_picture(loot, 36))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.add_child(_label(about.name, 14, about.color))
	names.add_child(_label(Loc.t("UI_GOODS_OWNED") % [about.foot, loot.count], 11, DIM))
	head.add_child(names)
	_side.add_child(head)
	var id := int(loot.id)
	match str(loot.kind):
		"scroll":
			_side.add_child(_paragraph(Loc.t("UI_SCROLL_ABOUT") % Loc.t(Alchemy.SECRETS[Legacy.SCROLL_SECRET].name)))
			_side.add_child(_go_button(Loc.t("UI_GO_SKILLS"), func() -> void:
				open_tab(Tab.TEAM)
				var who := state.heroes.find_custom(func(one: Dictionary) -> bool: return state.legacy_waiting(state.heroes.find(one)))
				_open_tree(who if who >= 0 else 1, "")))
		"core":
			_side.add_child(_paragraph(Loc.t("UI_CORE_FROM") % [Loc.t(Alchemy.SECRETS[id].name), Loc.t(Alchemy.PILLS[id].name)]))
			var field := state.field_cost()
			if not field.is_empty() and int(field.core) == id:
				_side.add_child(_label(Loc.t("UI_CORE_FIELD") % [field.cores, state.field_level + 1], 11, GOLD))
			_side.add_child(_go_button(Loc.t("UI_GO_ALCHEMY"), _open_cave.bind(Cave.ALCHEMY, id)))
			_fill_merge(loot)
		"seed":
			_side.add_child(_paragraph(Loc.t("UI_SEED_ABOUT") % _years_per_minute()))
			_side.add_child(_go_button(Loc.t("UI_GO_GARDEN"), _open_cave.bind(Cave.GARDEN, 0)))
			_fill_merge(loot)
		"herb":
			var pill := Alchemy.herb_pill(id)
			var use := Loc.t("UI_HERB_UNKNOWN")
			if state.recipes[pill]:
				use = Loc.t("UI_HERB_USE") % [Loc.t(Alchemy.PILLS[pill].name), Alchemy.herb_need(id), Loc.t("UI_HERB_READY") if int(loot.years) >= Alchemy.herb_need(id) else Loc.t("UI_HERB_YOUNG")]
			_side.add_child(_paragraph(use))
			_side.add_child(_go_button(Loc.t("UI_GO_ALCHEMY"), _open_cave.bind(Cave.ALCHEMY, pill)))
			_side.add_child(_label(Loc.t("UI_HERB_PRICE"), 11, DIM))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			_side.add_child(row)
			row.add_child(_sell_button("sell_one", Loc.t("UI_SELL_HERB") % Data.fmt(Alchemy.sell_price(loot)), "", state.sell_goods.bind(loot)))
			var worth := state.herb_worth(id)
			if worth.count > 1:
				row.add_child(_sell_button("sell_kind", Loc.t("UI_SELL_HERBS") % [worth.count, Data.fmt(worth.total)], "kind", state.sell_herbs.bind(id)))
		"pill":
			_side.add_child(_label(Loc.t("UI_PILL_ABOUT") % [Loc.t(Data.REALMS[id]), Loc.t(Data.REALMS[id + 1])], 11, INK))
			for i in state.team + state.bench():
				var row := HBoxContainer.new()
				row.add_child(_icon(Data.HEROES[i].id, 24))
				var text := _label("%s · %s" % [Loc.t(Data.HEROES[i].name), state.realm_text(i)], 11, INK)
				text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(text)
				var ready := state.can_break(i) and int(state.heroes[i].realm) == id
				if ready:
					var use := _small_button(Loc.t("UI_USE"), "")
					use.name = "use_%d" % i
					use.custom_minimum_size = Vector2(60, 24)
					use.add_theme_color_override("font_color", GOLD)
					use.pressed.connect(_use_pill.bind(i))
					row.add_child(use)
				else:
					row.add_child(_label(Loc.t("UI_PILL_PAST") if int(state.heroes[i].realm) > id else Loc.t("UI_PILL_EARLY"), 11, DIM))
				_side.add_child(row)
			_side.add_child(_sell_button("sell_one", Loc.t("UI_SELL_PILL") % Data.fmt(Alchemy.sell_price(loot)), "pill", state.sell_goods.bind(loot)))


## Buttons for merging up a tier and swapping seeds of the same tier.
func _fill_merge(loot: Dictionary) -> void:
	var count := int(loot.count)
	var result := Alchemy.merge_result(loot)
	if not result.is_empty():
		_side.add_child(_label(Loc.t("UI_MERGE_UP") % [Alchemy.MERGE_COUNT, Alchemy.describe(result).name], 11, INK))
		if not state.recipes[result.tier]:
			_side.add_child(_label(Loc.t("UI_MERGE_LOCKED") % Loc.t(Alchemy.PILLS[result.tier].name), 11, DIM))
		else:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			_side.add_child(row)
			var times := state.merge_times(loot)
			row.add_child(_trade_button("goods_merge", Loc.t("UI_MERGE_ONE"), times > 0, state.merge_goods.bind(loot, 1)))
			if times > 1:
				row.add_child(_trade_button("goods_merge_all", Loc.t("UI_MERGE_ALL") % [times * Alchemy.MERGE_COUNT, times], true, state.merge_goods.bind(loot, times)))
	if loot.kind == "seed":
		var other := {"kind": "seed", "id": Alchemy.other_herb(int(loot.id))}
		_side.add_child(_label(Loc.t("UI_SWAP_SEED") % [Alchemy.SWAP_COUNT, Alchemy.describe(other).name], 11, INK))
		_side.add_child(_trade_button("goods_swap", Loc.t("UI_SWAP"), count >= Alchemy.SWAP_COUNT, state.swap_seed.bind(int(loot.id))))


func _trade_button(id: String, text: String, ready: bool, action: Callable) -> Button:
	var button := _go_button(text, func() -> void:
		if action.call():
			state.save()
		_dirty = true)
	button.name = id
	button.disabled = not ready
	return button


## Sell button. If confirm is not "", it must be pressed twice, for things that took much effort to get.
func _sell_button(id: String, text: String, confirm: String, action: Callable) -> Button:
	var asking := confirm != "" and _goods_confirm == confirm
	var button := _go_button(Loc.t("UI_SELL_CONFIRM") if asking else text, func() -> void:
		if confirm != "" and _goods_confirm != confirm:
			_goods_confirm = confirm
		else:
			_goods_confirm = ""
			action.call()
			state.save()
		_dirty = true)
	button.name = id
	button.add_theme_color_override("font_color", BAD if asking else GOLD)
	return button


func _paragraph(text: String, size := 12, color := DIM) -> Label:
	var label := _label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label


func _go_button(text: String, action: Callable) -> Button:
	var button := _small_button(text, "")
	button.custom_minimum_size.y = 24
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(action)
	return button


func _use_pill(index: int) -> void:
	if state.break_through(index):
		state.save()


# --- Cave Abode: Herb Garden and Alchemy ----------------------------------------

func _open_cave(page: Cave, pill: int) -> void:
	if tab != Tab.CAVE:
		open_tab(Tab.CAVE)
	_cave = page
	_pill = pill
	_dirty = true


func _build_cave() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_content.add_child(row)
	for page: Cave in [Cave.GARDEN, Cave.ALCHEMY, Cave.PEN]:
		var button := _small_button(Loc.t(["UI_GARDEN", "UI_ALCHEMY", "UI_PEN"][page]), "")
		button.name = ["cave_garden", "cave_brew", "cave_pen"][page]
		button.toggle_mode = true
		button.button_pressed = _cave == page
		button.custom_minimum_size = Vector2(72, 24)
		button.pressed.connect(func() -> void:
			_cave = page
			_brew_result = ""
			_pen_sure = -1
			_wash_note = {}
			_dirty = true)
		if page == Cave.PEN:
			button.draw.connect(_draw_pen_mark.bind(button))
			_live.append(button.queue_redraw)
		row.add_child(button)
	var hint := Loc.t("UI_GARDEN_HINT") % _years_per_minute()
	if _cave == Cave.ALCHEMY:
		hint = Loc.t("UI_ALCHEMY_HINT")
	elif _cave == Cave.PEN:
		hint = Loc.t("UI_PEN_COUNT") % [state.companions.size(), Companions.PEN_SIZE]
	row.add_child(_label("  " + hint, 11, DIM))
	if _cave == Cave.GARDEN:
		_field_bar(row)
	elif _cave == Cave.PEN:
		_pen_stock(row)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	match _cave:
		Cave.GARDEN:
			_build_garden(columns)
		Cave.ALCHEMY:
			_build_alchemy(columns)
		Cave.PEN:
			_build_pen(columns)


## The plants' current growth speed, without decimals if round: "6", "7.2".
func _years_per_minute(level := state.field_level) -> String:
	return String.num(Alchemy.field_speed(level), 1).trim_suffix(".0")


## Spirit Field level, price and upgrade button, on the right of the Herb Garden's first row.
func _field_bar(row: HBoxContainer) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var level := state.field_level
	var cost := state.field_cost()
	if cost.is_empty():
		row.add_child(_label(Loc.t("UI_FIELD_MAX") % level, 11, GOLD))
		return
	var core := _label("", 11, INK)
	var stones := _label(Data.fmt(cost.gold), 11, INK)
	row.add_child(_goods_picture({"kind": "core", "id": cost.core}, 18))
	row.add_child(core)
	row.add_child(_goods_picture({"kind": "gold"}, 18))
	row.add_child(stones)
	var button := _small_button(Loc.t("UI_FIELD_UP") % (level + 1), "")
	button.name = "field_up"
	button.custom_minimum_size.y = 24
	button.add_theme_color_override("font_color", GOLD)
	button.pressed.connect(func() -> void:
		if state.upgrade_field():
			state.save())
	row.add_child(button)
	# Spirit stones keep rising during battle, so this must be rechecked every frame.
	_live.append(func() -> void:
		core.text = "%d/%d" % [state.cores[cost.core], cost.cores]
		core.add_theme_color_override("font_color", GOOD if state.cores[cost.core] >= int(cost.cores) else BAD)
		stones.add_theme_color_override("font_color", GOOD if state.gold >= float(cost.gold) else BAD)
		button.disabled = not state.can_upgrade_field())
	_hover.append({"node": button, "index": -1, "tip": [
		[Loc.t("UI_FIELD_TIP") % [level, level + 1], Color.WHITE],
		[Loc.t("UI_FIELD_SPEED") % [_years_per_minute(), _years_per_minute(level + 1)], GOOD],
		[Loc.t("UI_FIELD_COST") % [cost.cores, Loc.t(Alchemy.CORE_NAMES[cost.core]), state.cores[cost.core], Data.fmt(cost.gold)], INK],
		[Loc.t("UI_FIELD_KEEP"), DIM]]})


## Opens the Bag at the first seed that can be merged or swapped.
func _open_merge() -> void:
	open_tab(Tab.BAG)
	_pocket = Pocket.GOODS
	_goods_pick = {}
	for herb in state.seeds.size():
		var loot := {"kind": "seed", "id": herb, "count": state.seeds[herb]}
		if state.merge_times(loot) > 0 or (_goods_pick.is_empty() and state.seeds[herb] >= Alchemy.SWAP_COUNT):
			_goods_pick = loot
			if state.merge_times(loot) > 0:
				break
	_goods_shown = _goods_pick
	_goods_confirm = ""
	_dirty = true


func _build_garden(columns: HBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	columns.add_child(grid)
	for plot in state.garden.size():
		grid.add_child(_plot_card(plot))

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 4)
	columns.add_child(side)
	var head := HBoxContainer.new()
	side.add_child(head)
	var title := _label(Loc.t("UI_SEEDS"), 13, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if state.seeds.max() > 0:
		var merge := _small_button(Loc.t("UI_MERGE_SEEDS"), "")
		merge.name = "merge_seeds"
		merge.custom_minimum_size.y = 20
		merge.pressed.connect(_open_merge)
		head.add_child(merge)
	if state.seeds.max() == 0:
		side.add_child(_paragraph(Loc.t("UI_SEEDS_EMPTY")))
		side.add_child(_go_button(Loc.t("UI_GO_SECRET"), _open_secret_map.bind(-1)))
		return
	var scroll := _scroll_list("seeds")
	side.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	for herb in state.seeds.size():
		if state.seeds[herb] == 0:
			continue
		var row := HBoxContainer.new()
		row.add_child(_goods_picture({"kind": "seed", "id": herb}, 28))
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", -3)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_child(_label("%s ×%d" % [Loc.t(Alchemy.HERBS[herb].name), state.seeds[herb]], 11, Color(Alchemy.HERBS[herb].color)))
		names.add_child(_label(Loc.t("UI_HERB_NEED") % Alchemy.herb_need(herb) if state.recipes[Alchemy.herb_pill(herb)] else Loc.t("UI_HERB_NO_USE"), 10, DIM))
		row.add_child(names)
		var button := _small_button(Loc.t("UI_PLANT"), "")
		button.name = "plant_%d" % herb
		button.custom_minimum_size = Vector2(52, 24)
		button.disabled = state.empty_plot() < 0
		button.pressed.connect(func() -> void:
			if state.plant(state.empty_plot(), herb):
				state.save())
		row.add_child(button)
		list.add_child(row)


func _plot_card(plot: int) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(142, 104)
	card.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 6.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	var soil := Control.new()
	soil.custom_minimum_size.y = 40
	soil.draw.connect(_draw_plot.bind(soil, plot))
	box.add_child(soil)
	if state.garden[plot].is_empty():
		var empty := _label(Loc.t("UI_PLOT_EMPTY"), 11, DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(empty)
		return card
	_live.append(soil.queue_redraw)
	var herb := int(state.garden[plot].id)
	var name := _label(Loc.t(Alchemy.HERBS[herb].name), 11, Color(Alchemy.HERBS[herb].color))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	var age := _label("", 10, INK)
	age.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(age)
	var pick := _small_button(Loc.t("UI_HARVEST"), "")
	pick.name = "harvest_%d" % plot
	pick.custom_minimum_size.y = 20
	pick.pressed.connect(func() -> void:
		if state.harvest(plot):
			state.save())
	box.add_child(pick)
	var known: bool = state.recipes[Alchemy.herb_pill(herb)]
	var need := Alchemy.herb_need(herb)
	_live.append(func() -> void:
		var years := state.plot_years(plot)
		age.text = Loc.t("UI_PLOT_YEARS") % [years, need] if known else Loc.t("UI_YEARS") % years
		age.add_theme_color_override("font_color", GOOD if known and years >= need else INK)
		pick.disabled = years < 1)
	return card


## Soil bed and plant: sprout, sapling, then its real appearance once grown.
func _draw_plot(soil: Control, plot: int) -> void:
	var middle := roundf(soil.size.x * 0.5)
	soil.draw_rect(Rect2(middle - 44, 30, 88, 10), Color("1a1f2b"))
	soil.draw_rect(Rect2(middle - 42, 32, 84, 7), Color("5a3d2c"))
	for i in 6:
		soil.draw_rect(Rect2(middle - 36 + i * 13, 33 + i % 2 * 2, 6, 2), Color("7a5640"))
	if state.garden[plot].is_empty():
		return
	var herb := int(state.garden[plot].id)
	var growth := float(state.plot_years(plot)) / Alchemy.herb_need(herb)
	var icon: String = "sprout" if growth < 0.2 else "young" if growth < 0.6 else Alchemy.HERBS[herb].icon
	var side := 28.0 if growth < 0.6 else minf(28.0 + growth * 4.0, 36.0)
	if growth >= 1.0:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0 + plot)
		soil.draw_circle(Vector2(middle, 20), 20.0, Color(Color(Alchemy.HERBS[herb].color), 0.12 + 0.12 * pulse))
	soil.draw_set_transform(Vector2(middle, 35), sin(Time.get_ticks_msec() / 700.0 + plot) * 0.04)
	soil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	soil.draw_texture_rect(Sprites.goods_icon(icon, Alchemy.HERBS[herb].color), Rect2(-side * 0.5, -side, side, side), false)
	soil.draw_set_transform(Vector2.ZERO)


func _build_alchemy(columns: HBoxContainer) -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	columns.add_child(list)
	for i in Alchemy.PILLS.size():
		var known := state.recipes[i]
		var button := _small_button("", "")
		button.name = "pill_%d" % i
		button.toggle_mode = true
		button.button_pressed = _pill == i
		button.custom_minimum_size = Vector2(178, 24)
		button.pressed.connect(func() -> void:
			if _brewing < 0:
				_pill = i
				_brew_result = ""
			_dirty = true)
		var row := HBoxContainer.new()
		row.position = Vector2(5, 1)
		row.size = Vector2(167, 22)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		var icon := _goods_picture({"kind": "pill", "id": i}, 22)
		icon.modulate = Color.WHITE if known else Color(0.45, 0.45, 0.5, 0.6)
		row.add_child(icon)
		var ink := Color("1b1a14") if _pill == i else INK
		var title := _label(Loc.t(Alchemy.PILLS[i].name), 11, ink if known else Color("7c7a88") if _pill != i else Color("4a4436"))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		if known:
			row.add_child(_label("×%d" % state.pills[i], 10, Color("4a4436") if _pill == i else DIM))
		_hover.append({"node": button, "index": -1, "tip": [
			[Loc.t(Alchemy.PILLS[i].name), Color(Alchemy.PILLS[i].color)],
			[Loc.t("UI_PILL_ABOUT") % [Loc.t(Data.REALMS[i]), Loc.t(Data.REALMS[i + 1])], INK],
			[Loc.t("UI_PILL_OWNED") % state.pills[i] if known else Loc.t("UI_RECIPE_NONE"), DIM]]})
		list.add_child(button)

	var furnace := Control.new()
	furnace.custom_minimum_size.x = 150
	furnace.draw.connect(_draw_furnace.bind(furnace))
	_live.append(furnace.queue_redraw)
	columns.add_child(furnace)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 5)
	columns.add_child(side)
	_fill_recipe(side)


func _fill_recipe(side: VBoxContainer) -> void:
	var info := Alchemy.PILLS[_pill]
	side.add_child(_label(Loc.t(info.name), 15, Color(info.color)))
	side.add_child(_label("%s → %s" % [Loc.t(Data.REALMS[_pill]), Loc.t(Data.REALMS[_pill + 1])], 11, DIM))
	if not state.recipes[_pill]:
		side.add_child(_paragraph(Loc.t("UI_RECIPE_HELP") % [Loc.t(Alchemy.SECRETS[_pill].name), Loc.t(Data.REALMS[_pill])]))
		side.add_child(_go_button(Loc.t("UI_GO_TO") % Loc.t(Alchemy.SECRETS[_pill].name), _open_secret_map.bind(_pill)))
		return
	for part in 2:
		var herb := _pill * 2 + part
		var need := Alchemy.herb_need(herb)
		var best := state.best_years(herb)
		var text := Loc.t("UI_BEST_HERB") % best if best > 0 else Loc.t("UI_COMPARE_NONE")
		side.add_child(_need_row({"kind": "herb", "id": herb, "years": need}, Loc.t("UI_NEED_HERB") % [Loc.t(Alchemy.HERBS[herb].name), need], text, best >= need))
	side.add_child(_need_row({"kind": "core", "id": _pill}, "%s ×%d" % [Loc.t(Alchemy.CORE_NAMES[_pill]), info.cores], Loc.t("UI_OWN") % state.cores[_pill], state.cores[_pill] >= int(info.cores)))
	var chance := state.brew_chance(_pill)
	var parts: Array[String] = [Loc.t("UI_CHANCE_BASE") % chance.base]
	if chance.age > 0:
		parts.append(Loc.t("UI_CHANCE_AGE") % chance.age)
	if chance.luck > 0:
		parts.append(Loc.t("UI_CHANCE_LUCK") % chance.luck)
	side.add_child(_label(Loc.t("UI_CHANCE") % chance.total, 12, GOLD))
	side.add_child(_label(" · ".join(parts), 10, DIM))
	var brew := Button.new()
	brew.name = "brew"
	brew.text = Loc.t("UI_BREW")
	brew.add_theme_font_size_override("font_size", 13)
	brew.disabled = not state.can_brew(_pill) or _brewing >= 0
	brew.pressed.connect(func() -> void:
		_brewing = _pill
		_brew_time = 0.0
		_brew_result = ""
		_dirty = true)
	if not brew.disabled:
		_glow(brew)
	side.add_child(brew)


## One ingredient of a recipe, green when there is enough.
func _need_row(loot: Dictionary, text: String, note: String, ok: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_child(_goods_picture(loot, 28))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	names.add_child(_label(text, 12, INK))
	names.add_child(_label(note, 10, GOOD if ok else BAD))
	row.add_child(names)
	return row


func _step_brew(delta: float) -> void:
	if _brewing < 0:
		return
	_brew_time += delta
	if _brew_time < BREW_TIME:
		return
	var pill := _brewing
	_brewing = -1
	_brew_time = 0.0
	if not state.can_brew(pill):
		return
	_brew_ok = state.brew(pill)
	_brew_result = Loc.t("UI_BREW_OK") if _brew_ok else Loc.t("UI_BREW_FAIL")
	state.save()
	_dirty = true


## Pill furnace: shakes and spouts fire while brewing, with the result below.
func _draw_furnace(field: Control) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var middle := Vector2(roundf(field.size.x * 0.5), 96)
	var fire := _brewing >= 0
	var shake := Vector2(sin(now * 60.0) * 2.0, 0) if fire else Vector2.ZERO
	field.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	field.draw_circle(middle + Vector2(0, 4), 56.0, Color("ff9a4a", (0.16 + 0.08 * sin(now * 9.0)) if fire else 0.05))
	for i in 9 if fire else 3:
		var rise := fposmod(now * (1.4 if fire else 0.5) + i * 0.21, 1.0)
		var at := middle + Vector2(sin(i * 2.4 + now * 3.0) * 18.0, 46.0 - rise * 24.0)
		field.draw_circle(at, 7.0 * (1.0 - rise), Color("ffb04a").lerp(Color("ff4a2a"), rise))
	field.draw_texture_rect(Sprites.goods_icon("furnace", "a0524a"), Rect2(middle - Vector2(42, 42) + shake, Vector2(84, 84)), false)
	if fire:
		var width := 100.0
		field.draw_rect(Rect2(middle.x - width * 0.5, 160, width, 6), Color("0f161d"))
		field.draw_rect(Rect2(middle.x - width * 0.5, 160, width * _brew_time / BREW_TIME, 6), GOLD)
	elif _brew_result != "":
		var color := GOOD if _brew_ok else BAD
		if _brew_ok:
			var lift := sin(now * 3.0) * 3.0
			field.draw_circle(middle + Vector2(0, -58 + lift), 22.0, Color(Color(Alchemy.PILLS[_pill].color), 0.2))
			field.draw_texture_rect(Sprites.goods_icon("pill", Alchemy.PILLS[_pill].color), Rect2(middle + Vector2(-16, -74 + lift), Vector2(32, 32)), false)
		var font := get_theme_default_font()
		var size := font.get_string_size(_brew_result, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
		field.draw_string_outline(font, Vector2(middle.x - size.x * 0.5, 172), _brew_result, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("141824"))
		field.draw_string(font, Vector2(middle.x - size.x * 0.5, 172), _brew_result, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)


# --- Cave Abode: Spirit Pen -----------------------------------------------------

## Demon cores, mature herbs and marrow, on the right of the Spirit Pen's first row.
func _pen_stock(row: HBoxContainer) -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	for entry: Array in [
		["core", "8fe0c0", state.core_count(), "UI_PEN_CORES", "UI_PEN_CORES_TIP"],
		["grass", "6fd88a", state.ripe_herbs().size(), "UI_PEN_HERBS", "UI_PEN_HERBS_TIP"],
		["marrow", "5fc8f0", state.marrow, "UI_PEN_MARROW", "UI_PEN_MARROW_TIP"],
	]:
		var part := HBoxContainer.new()
		part.add_theme_constant_override("separation", 2)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.add_child(_texture_icon(Sprites.goods_icon(entry[0], entry[1]), 18))
		part.add_child(_label(str(entry[2]), 11, INK))
		row.add_child(part)
		_hover.append({"node": part, "index": -1, "tip": [[Loc.t(entry[3]), Color.WHITE], [Loc.t(entry[4]), DIM]]})


func _build_pen(columns: HBoxContainer) -> void:
	columns.add_theme_constant_override("separation", 8)
	_pet_pick = clampi(_pet_pick, 0, maxi(0, state.companions.size() - 1))
	_build_nest(_pen_card(columns, 158.0))
	var scroll := _scroll_list("pets")
	scroll.custom_minimum_size.x = 170.0
	columns.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	# Newest first, so a pet that just hatched is in sight.
	for i in range(state.companions.size() - 1, -1, -1):
		list.add_child(_pet_button(i))
	var side := _pen_card(columns, 0.0)
	if state.companions.is_empty():
		var empty := _paragraph(Loc.t("UI_PEN_EMPTY"))
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(empty)
	else:
		_fill_pet(side, _pet_pick)


## width 0 takes the rest of the row.
func _pen_card(columns: HBoxContainer, width: float) -> VBoxContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size.x = width
	if width <= 0.0:
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 8.0))
	columns.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)
	return box


## Runs an action of the Spirit Pen, then saves.
func _pen_do(action: Callable) -> void:
	_pen_sure = -1
	_wash_note = {}
	action.call()
	state.save()
	_dirty = true


func _build_nest(box: VBoxContainer) -> void:
	var egg := state.shown_egg()
	var title := _label(Loc.t("UI_NEST_EMPTY") if egg.is_empty() else Loc.t("LOOT_EGG") % Loc.t(Companions.SPECIES[egg.kind].name), 12, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var field := Control.new()
	field.custom_minimum_size.y = 74
	field.draw.connect(_draw_nest.bind(field))
	_live.append(field.queue_redraw)
	box.add_child(field)
	if egg.is_empty():
		var text := Loc.t("UI_EGG_FIRST") % Data.scene_label(Companions.FIRST_NIGHT)
		if "first" in state.egg_gifts:
			var held := state.egg_chapters().map(func(chapter: int) -> String: return Data.scene_label(chapter * Data.SCENES_PER_CHAPTER))
			text = Loc.t("UI_EGG_FROM") % [Companions.EGG_RATES[0], Companions.EGG_RATES[1]] if held.is_empty() else Loc.t("UI_EGG_HELD") % ", ".join(held)
		var note := _paragraph(text, 10)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(note)
	else:
		_hover.append({"node": field, "index": -1, "tip": _blood_odds()})
		_fill_nest(box, egg)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	box.add_child(row)
	for i in Companions.EGG_SLOTS:
		row.add_child(_egg_button(i))
	if state.eggs.size() > Companions.EGG_SLOTS:
		row.add_theme_constant_override("separation", 2)
		row.add_child(_label("+%d" % (state.eggs.size() - Companions.EGG_SLOTS), 10, GOLD))


## The bloodlines an egg may hatch into, for its hover box.
static func _blood_odds() -> Array[Array]:
	var tip: Array[Array] = [[Loc.t("UI_BLOOD_TITLE"), Color.WHITE]]
	for blood: int in [Companions.Blood.RARE, Companions.Blood.TWIN, Companions.Blood.NONE]:
		tip.append(["%s %s%%: %s" % [Loc.t(Companions.BLOODS[blood]), _trim("%.1f" % Companions.BLOOD_ODDS[blood]), Companions.blood_text(blood)], Color(Companions.BLOOD_COLORS[blood])])
	return tip


## Button to welcome the pet, or the time left; chances, and the button to add a herb.
func _fill_nest(box: VBoxContainer, egg: Dictionary) -> void:
	var left := _label("", 10, INK)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ready := not state.ready_eggs.is_empty()
	if ready:
		var full := state.companions.size() >= Companions.PEN_SIZE
		var count := state.ready_eggs.size()
		var open := _small_button(Loc.t("UI_PEN_FULL") if full else Loc.t("UI_NEST_HATCH") if count == 1 else Loc.t("UI_NEST_HATCH_MORE") % count, "")
		open.name = "hatch"
		open.custom_minimum_size.y = 24
		open.disabled = full
		open.pressed.connect(func() -> void:
			_pen_do(func() -> void:
				var index := state.hatch()
				if index >= 0:
					_pet_pick = index
					_pen_shine = Time.get_ticks_msec()))
		if not full:
			open.add_theme_color_override("font_color", GOLD)
			_glow(open)
		box.add_child(open)
	if not ready or not state.nest.is_empty():
		box.add_child(left)
		var words := "UI_NEST_NEXT" if ready else "UI_NEST_LEFT"
		_live.append(func() -> void: left.text = Loc.t(words) % _wait_text(state.hatch_left()))
	var warmth := int(egg.warmth)
	var warm := _small_button(Loc.t("UI_NEST_WARM") % [warmth, Companions.WARM_MAX], "")
	warm.name = "warm"
	warm.custom_minimum_size.y = 22
	warm.disabled = not state.can_warm()
	warm.pressed.connect(func() -> void: _pen_do(state.warm_egg))
	box.add_child(warm)
	var tip: Array[Array] = [[Loc.t("UI_NEST_WARM_TIP"), Color.WHITE]]
	if warmth < Companions.WARM_MAX:
		tip.append([Loc.t("UI_NEST_WARM_GAIN") % [_trim("%.1f" % Companions.top_odds(warmth)), _trim("%.1f" % Companions.top_odds(warmth + 1))], GOOD])
		tip.append(_herb_cost(1))
	var odds := Companions.odds(warmth)
	tip.append([" · ".join(range(odds.size()).map(func(grade: int) -> String: return "%s %s%%" % [Loc.t(Data.RARITY_NAMES[grade]), _trim("%.1f" % odds[grade])])), DIM])
	_hover.append({"node": warm, "index": -1, "tip": tip})


## Which herbs an action would use up, for its hover box.
func _herb_cost(count: int) -> Array:
	var picks := state.spare_herbs(count)
	if picks.is_empty():
		return [Loc.t("UI_PEN_NO_HERB") % count, BAD]
	var names := picks.map(func(i: int) -> String: return "%s %s" % [Loc.t(Alchemy.HERBS[int(state.herbs[i].id)].name), Loc.t("UI_YEARS") % int(state.herbs[i].years)])
	return [Loc.t("UI_PEN_USES") % ", ".join(names), INK]


static func _wait_text(seconds: float) -> String:
	var minutes := ceili(seconds / 60.0)
	@warning_ignore("integer_division")
	return Loc.t("UI_WAIT_HOURS") % [minutes / 60, minutes % 60] if minutes >= 60 else Loc.t("UI_WAIT_MINUTES") % minutes


func _egg_button(slot: int) -> Button:
	var button := _small_button("", "")
	button.name = "egg_%d" % slot
	button.custom_minimum_size = Vector2(38, 40)
	button.disabled = slot == 0 or slot >= state.eggs.size()
	if slot >= state.eggs.size():
		return button
	var kind := state.eggs[slot]
	var icon := _goods_picture({"kind": "egg", "id": kind}, 34)
	icon.position = Vector2(2, 3)
	icon.size = Vector2(34, 34)
	button.add_child(icon)
	button.pressed.connect(func() -> void: _pen_do(state.hurry_egg.bind(slot)))
	_hover.append({"node": button, "index": -1, "tip": [
		[Loc.t("LOOT_EGG") % Loc.t(Companions.SPECIES[kind].name), Color(Companions.SPECIES[kind].color)],
		[Loc.t("UI_EGG_NEXT") if slot == 0 else Loc.t("UI_EGG_HURRY"), INK],
		[Loc.t("UI_EGG_QUEUE") % _wait_text(Companions.HATCH_TIME), DIM]]})
	return button


## The egg in its nest: rocks now and then while warm, cracks when it is about to hatch.
func _draw_nest(field: Control) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var middle := Vector2(roundf(field.size.x * 0.5), field.size.y)
	field.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var egg := state.shown_egg()
	var ready := not state.ready_eggs.is_empty()
	if not egg.is_empty():
		if ready:
			field.draw_circle(middle - Vector2(0, 34), 34.0, Color(GOLD, 0.14 + 0.08 * sin(now * 5.0)))
		var frames := Sprites.frames("egg_" + Companions.SPECIES[egg.kind].id)
		var art := frames[1 if ready or state.hatch_left() < float(state.nest.time) * 0.12 else 0]
		var size := art.get_size() * 2.8
		var rock := sin(now * 14.0) * 0.1 if ready or fposmod(now, 2.4) < 0.45 else 0.0
		field.draw_set_transform(middle - Vector2(0, 15), rock)
		field.draw_texture_rect(art, Rect2(-size.x * 0.5, -size.y, size.x, size.y), false)
		field.draw_set_transform(Vector2.ZERO)
	var nest := Sprites.frames("nest")[0]
	var base := nest.get_size() * 3.0
	field.draw_texture_rect(nest, Rect2(middle.x - base.x * 0.5, field.size.y - base.y + 3.0, base.x, base.y), false)
	if not state.nest.is_empty():
		var width := field.size.x - 8.0
		field.draw_rect(Rect2(4, field.size.y - 3.0, width, 4), Color("0f161d"))
		field.draw_rect(Rect2(4, field.size.y - 3.0, width * (1.0 - state.hatch_left() / float(state.nest.time)), 4), GOLD)


func _pet_button(index: int) -> Button:
	var pet := state.companions[index]
	var chosen := index == _pet_pick
	var button := _small_button("", "")
	button.name = "pet_%d" % index
	button.custom_minimum_size = Vector2(158, 42)
	for style: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(style, _box(Color("3a3020") if chosen else Color("272433"), GOLD if chosen else Color("c9a25a") if style == "hover" else Color("4a4258")))
	button.pressed.connect(func() -> void:
		_pet_pick = index
		_pen_sure = -1
		_wash_note = {}
		_dirty = true)
	var icon := _texture_icon(Sprites.frames(Companions.art(pet))[0], 36)
	icon.position = Vector2(5, 3)
	icon.size = Vector2(38, 36)
	button.add_child(icon)
	var title := _label("%s %s" % [Loc.t(Companions.SPECIES[pet.kind].name), Loc.t("UI_LEVEL") % int(pet.level)], 11, INK)
	title.position = Vector2(49, 5)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title)
	var gems := Control.new()
	gems.position = Vector2(49, 25)
	gems.size = Vector2(60, 12)
	gems.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gems.draw.connect(func() -> void:
		for line in pet.apt.size():
			var at := Vector2(6 + line * 14, 5)
			gems.draw_colored_polygon([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)], Data.RARITY_COLORS[pet.apt[line]]))
	button.add_child(gems)
	gems.draw.connect(func() -> void: _draw_feed_mark(gems, index, Vector2(62, 0)))
	if pet.blood != Companions.Blood.NONE:
		# A star after the aptitudes tells a bloodline apart at a glance.
		var star := Control.new()
		star.position = Vector2(100, 30)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.draw.connect(func() -> void:
			var points := PackedVector2Array()
			for i in 8:
				points.append(Vector2.from_angle(i * TAU / 8.0) * (6.0 if i % 2 == 0 else 2.4))
			star.draw_colored_polygon(points, Color(Companions.BLOOD_COLORS[pet.blood])))
		button.add_child(star)
	if state.mate_pick == index:
		var owner := _icon(Data.HEROES[state.mate_owner].id, 22)
		owner.position = Vector2(132, 17)
		owner.size = Vector2(22, 22)
		button.add_child(owner)
	return button


## Everything about one pet: growth, aptitudes, skill, talents.
func _fill_pet(side: VBoxContainer, index: int) -> void:
	var pet := state.companions[index]
	var info := Companions.SPECIES[pet.kind]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	side.add_child(top)
	var yard := Control.new()
	yard.custom_minimum_size = Vector2(96, 72)
	yard.clip_contents = true
	yard.draw.connect(_draw_yard.bind(yard, pet))
	_live.append(yard.queue_redraw)
	top.add_child(yard)
	var blood: int = pet.blood
	var tint := Color(Companions.BLOOD_COLORS[blood])
	if blood != Companions.Blood.NONE:
		var badge := _label(Loc.t(Companions.BLOODS[blood]), 10, tint)
		badge.name = "blood"
		badge.position = Vector2(5, 2)
		badge.add_theme_color_override("font_outline_color", Color("100f18"))
		badge.add_theme_constant_override("outline_size", 5)
		yard.add_child(badge)
	_hover.append({"node": yard, "index": -1, "tip": [
		[Loc.t(Companions.BLOODS[blood]), tint],
		[Companions.blood_text(blood), INK], [Loc.t("UI_BLOOD_FIXED"), DIM]]})
	var about := VBoxContainer.new()
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.add_theme_constant_override("separation", 1)
	top.add_child(about)
	var title := HBoxContainer.new()
	title.add_child(_label(Loc.t(info.name), 14, Color(info.color)))
	title.add_child(_label("%s · %s" % [Loc.t(Companions.FORMS[pet.form]), Loc.t("UI_PET_LEVEL") % [pet.level, Companions.CAPS[pet.form]]], 11, GOLD))
	about.add_child(title)
	about.add_child(_label(Loc.t("UI_PET_AURA") % Companions.aura_text(pet), 10, Color("8fe8ff")))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	about.add_child(gap)
	about.add_child(_pet_xp_bar(pet))
	about.add_child(_growth_button(index))

	var apts := VBoxContainer.new()
	apts.add_theme_constant_override("separation", 1)
	side.add_child(apts)
	for line in Companions.LINES.size():
		apts.add_child(_apt_row(index, line))

	var skill: String = Companions.skill_text(pet)
	if pet.form == 0:
		skill = Loc.t("UI_PET_SKILL_LATER") % [Loc.t(info.skill), skill]
	elif pet.talent >= 0:
		skill = "%s. %s %s" % [Loc.t(info.skill), skill, Companions.talent_text(pet, pet.talent)]
	else:
		skill = "%s. %s" % [Loc.t(info.skill), skill]
	var words := _paragraph(skill, 10, INK if pet.form > 0 else DIM)
	words.add_theme_constant_override("line_spacing", -1)
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(words)
	if pet.form == Companions.FORMS.size() - 1:
		side.add_child(_talent_row(index))
	side.add_child(_owner_row(index))


## One button per hero of the team: the pet follows the one picked, clicking them again lets it rest.
func _owner_row(index: int) -> HBoxContainer:
	var pet := state.companions[index]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(_label(Loc.t("UI_PET_OWNER"), 10, DIM))
	var picked := state.mate_pick == index
	for who in state.team:
		var chosen := picked and state.mate_owner == who
		var button := _small_button("", "")
		button.name = "owner_%d" % who
		button.custom_minimum_size = Vector2(28, 24)
		if chosen:
			button.add_theme_stylebox_override("normal", _box(Color("3a3020"), GOLD))
		var icon := _icon(Data.HEROES[who].id, 22)
		icon.position = Vector2(3, 1)
		icon.size = Vector2(22, 22)
		button.add_child(icon)
		button.pressed.connect(func() -> void: _pen_do(state.rest_mate if chosen else state.set_mate.bind(index, who)))
		if state.mate_pick < 0:
			_glow(button)
		var hero: String = Loc.t(Data.HEROES[who].name)
		var tip: Array[Array] = [[Loc.t("UI_PET_REST_TIP") if chosen else Loc.t("UI_PET_FOLLOW_TIP") % hero, Color.WHITE],
			[Loc.t("UI_PET_OWNER_TIP") % Data.fmt(state.hero_stats(who).atk), INK]]
		if Companions.SPECIES[pet.kind].id == "moclinh" and Data.HEROES[who].id == "quyen":
			tip.append([Loc.t("UI_PET_OWNER_BAD") % hero, BAD])
		tip.append([Loc.t("UI_PET_ONE"), DIM])
		_hover.append({"node": button, "index": -1, "tip": tip})
		row.add_child(button)
	var news := _label("", 10, DIM)
	news.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	news.clip_text = true
	row.add_child(news)
	_live.append(func() -> void:
		var out: bool = not state.fielded.is_empty() and is_same(state.fielded.pet, pet)
		var same: bool = out and picked and state.fielded.owner == state.mate_owner
		news.text = Loc.t("UI_PET_OUT") if same else Loc.t("UI_PET_NEXT") if picked else Loc.t("UI_PET_LEAVING") if out else Loc.t("UI_PET_RESTING")
		news.add_theme_color_override("font_color", GOOD if same else GOLD if picked or out else DIM))
	row.add_child(_release_button(index))
	return row


## The pet's place on a hero card, next to the treasure. Opens the Spirit Pen.
func _mate_slot(who: int) -> Button:
	var held := state.mate_pick if state.mate_owner == who else -1
	var button := Button.new()
	button.name = "mate_of_%d" % who
	button.custom_minimum_size = Vector2(36, 34)
	button.focus_mode = Control.FOCUS_NONE
	var pet := state.companions[maxi(held, 0)]
	var icon := _texture_icon(Sprites.frames(Companions.art(pet))[0], 30)
	icon.size = Vector2(32, 30)
	icon.position = Vector2(2, 2)
	var tip: Array[Array] = [[Loc.t("UI_PET_SLOT_EMPTY"), Color.WHITE], [Loc.t("UI_PET_ONE"), DIM]]
	if held < 0:
		icon.modulate = Color(0, 0, 0, 0.35)
	else:
		var info: Dictionary = Companions.SPECIES[pet.kind]
		button.add_theme_stylebox_override("normal", _box(Color("1f1a14"), Color(info.color).darkened(0.3)))
		button.add_theme_stylebox_override("hover", _box(Color("2a2318"), Color(info.color)))
		tip = [["%s %s" % [Loc.t(info.name), Loc.t("UI_LEVEL") % int(pet.level)], Color(info.color)], [Loc.t("UI_PET_AURA") % Companions.aura_text(pet), Color("8fe8ff")]]
		if pet.form > 0:
			tip.append_array(_wrap("%s. %s" % [Loc.t(info.skill), Companions.skill_text(pet)]))
		if state.fielded.is_empty() or not is_same(state.fielded.pet, pet) or state.fielded.owner != who:
			tip.append([Loc.t("UI_PET_NEXT"), GOLD])
		tip.append([Loc.t("UI_PET_SLOT_OPEN"), DIM])
	button.add_child(icon)
	icon.draw.connect(func() -> void: _draw_feed_mark(icon, held, Vector2(0, 0)))
	button.pressed.connect(func() -> void:
		if state.mate_pick >= 0:
			_pet_pick = state.mate_pick
		_open_cave(Cave.PEN, _pill))
	_hover.append({"node": button, "index": -1, "tip": tip})
	return button


## Experience toward the next level, or how many levels are ready to be fed.
func _pet_xp_bar(pet: Dictionary) -> Control:
	var bar := ProgressBar.new()
	bar.name = "pet_xp"
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.max_value = 1.0
	bar.step = 0.0
	var words := _label("", 9, INK)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_top = -2.0
	words.offset_bottom = -2.0
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_color_override("font_outline_color", Color("100f18"))
	words.add_theme_constant_override("outline_size", 3)
	bar.add_child(words)
	var calm := _box(Color("4a8fb0"), Color.TRANSPARENT, 2, 0.0)
	var full := _box(Color("b8862a"), Color.TRANSPARENT, 2, 0.0)
	_live.append(func() -> void:
		var ready := Companions.levels_ready(pet)
		var capped: bool = pet.level >= Companions.CAPS[pet.form]
		var part := minf(1.0, float(pet.kills) / Companions.kills_need(pet.level)) if not capped else 1.0
		bar.value = part
		bar.add_theme_stylebox_override("fill", full if ready > 0 or capped else calm)
		words.text = Loc.t("UI_PET_XP_CAP") if capped else Loc.t("UI_PET_XP_READY") % ready if ready > 0 else Loc.t("UI_PET_XP") % [int(pet.kills), Companions.kills_need(pet.level)])
	_hover.append({"node": bar, "index": -1, "tip": [
		[Loc.t("UI_PET_XP_TIP"), Color.WHITE], [Loc.t("UI_PET_XP_REST"), INK], [Loc.t("UI_PET_XP_STORE") % Companions.LEVEL_STORE, DIM]]})
	return bar


## Green arrow on a pet that can be fed a level right now, like the one on a gem to enhance.
func _draw_feed_mark(control: Control, index: int, at: Vector2) -> void:
	if index >= 0 and index < state.companions.size() and state.can_feed(index):
		control.draw_colored_polygon([at + Vector2(0, 8), at + Vector2(10, 8), at + Vector2(5, 0)], Color("0f1a10"))
		control.draw_colored_polygon([at + Vector2(2, 7), at + Vector2(8, 7), at + Vector2(5, 2)], GOOD)


## Feed, evolve, or nothing left to do.
func _growth_button(index: int) -> Button:
	var pet := state.companions[index]
	var button := _small_button("", "")
	button.name = "grow"
	button.custom_minimum_size.y = 22
	if not state.at_form_cap(index):
		var core := state.food_core()
		button.text = Loc.t("UI_PET_FEED")
		# Experience keeps coming in during battle, so this must be rechecked every frame.
		_live.append(func() -> void:
			button.disabled = not state.can_feed(index)
			button.add_theme_color_override("font_color", GOLD))
		button.pressed.connect(func() -> void: _pen_do(state.feed.bind(index)))
		var tip: Array[Array] = [[Loc.t("UI_PET_FEED_TIP"), Color.WHITE]]
		if pet.form == Companions.FORMS.size() - 1:
			tip.append([_late_text(), GOOD])
		if core < 0:
			tip.append([Loc.t("UI_PET_FEED_NONE"), BAD])
		else:
			tip.append([Loc.t("UI_PET_FEED_USES") % [Loc.t(Alchemy.CORE_NAMES[core]), state.cores[core]], INK])
			if core == int(state.team.map(func(i: int) -> int: return int(state.heroes[i].realm)).min()):
				tip.append([Loc.t("UI_PET_FEED_WARN") % Loc.t(Alchemy.PILLS[core].name), GOLD])
		_hover.append({"node": button, "index": -1, "tip": tip})
		return button
	if pet.form == Companions.FORMS.size() - 1:
		button.text = Loc.t("UI_PET_MAX")
		button.disabled = true
		return button
	if not state.form_open(index):
		button.text = Loc.t("UI_PET_EVOLVE_LOCKED") % Companions.FORM_CHAPTERS[int(pet.form) + 1]
		button.disabled = true
		return button
	button.text = Loc.t("UI_PET_EVOLVE") % [Companions.EVOLVE_CORES, Companions.EVOLVE_HERBS]
	button.disabled = not state.can_evolve(index)
	button.pressed.connect(func() -> void:
		_pen_do(func() -> void:
			if state.evolve(index):
				_pen_shine = Time.get_ticks_msec()))
	if not button.disabled:
		button.add_theme_color_override("font_color", GOLD)
		_glow(button)
	var tip: Array[Array] = [
		[Loc.t("UI_PET_EVOLVE_TIP") % Loc.t(Companions.FORMS[int(pet.form) + 1]), Color.WHITE],
		[Loc.t("UI_PET_EVOLVE_SKILL") if pet.form == 0 else Loc.t("UI_PET_EVOLVE_TALENT"), GOOD]]
	if pet.form == Companions.FORMS.size() - 2:
		tip.append([_late_text(), GOOD])
	tip.append_array([
		[Loc.t("UI_PET_EVOLVE_CORES") % [state.core_count(), Companions.EVOLVE_CORES], INK if state.core_count() >= Companions.EVOLVE_CORES else BAD],
		_herb_cost(Companions.EVOLVE_HERBS)])
	_hover.append({"node": button, "index": -1, "tip": tip})
	return button


## What levels give in the last form.
func _late_text() -> String:
	return Loc.t("UI_PET_LATE") % [roundi(Companions.LATE_GROWTH * 100.0), Companions.CAPS[-1]]


func _apt_row(index: int, line: int) -> Control:
	var pet := state.companions[index]
	var grade := int(pet.apt[line])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name := _label(Loc.t(Companions.LINES[line]), 11, INK)
	name.custom_minimum_size.x = 36
	row.add_child(name)
	var rank := _label(Loc.t(Data.RARITY_NAMES[grade]), 11, Data.RARITY_COLORS[grade])
	rank.custom_minimum_size.x = 44
	row.add_child(rank)
	var power := String.num(Companions.GRADES[grade], 2).trim_suffix(".0")
	var effect := _label([Loc.t("UI_PET_BITE") % roundi(Companions.bite(pet)), Loc.t("UI_PET_POWER") % power, Loc.t("UI_PET_HASTE") % power][line], 10, DIM)
	if _wash_note.get("line", -1) == line:
		effect.text = Loc.t("UI_WASH_UP" if _wash_note.up else "UI_WASH_SAME") % Loc.t(Data.RARITY_NAMES[_wash_note.grade])
		effect.add_theme_color_override("font_color", GOLD if _wash_note.up else INK)
	effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effect.clip_text = true
	row.add_child(effect)
	var best := grade == Companions.GRADES.size() - 1
	var button := _small_button(Loc.t("UI_WASH_BEST") if best else Loc.t("UI_WASH") % Companions.WASH_COST, "")
	button.name = "wash_%d" % line
	button.custom_minimum_size = Vector2(66, 18)
	button.disabled = not state.can_wash(index, line)
	button.pressed.connect(func() -> void:
		_pen_do(func() -> void:
			var rolled := state.wash(index, line)
			if rolled >= 0:
				_wash_note = {"line": line, "grade": rolled, "up": int(state.companions[index].apt[line]) != grade}))
	row.add_child(button)
	if not best:
		_hover.append({"node": button, "index": -1, "tip": [
			[Loc.t("UI_WASH_TIP") % [Companions.WASH_COST, state.marrow], Color.WHITE],
			[Loc.t("UI_WASH_KEEP"), GOOD],
			[Loc.t("UI_WASH_PITY") % [Companions.WASH_PITY, pet.miss[line], Companions.WASH_PITY], DIM]]})
	return row


func _talent_row(index: int) -> Control:
	var pet := state.companions[index]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	for which in 2:
		var talent: Array = Companions.SPECIES[pet.kind].talents[which]
		var button := _small_button(Loc.t(talent[0]), "")
		button.name = "talent_%d" % which
		button.toggle_mode = true
		button.button_pressed = pet.talent == which or Companions.is_rare(pet)
		button.disabled = Companions.is_rare(pet)
		if button.disabled:
			button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("pressed"))
			button.add_theme_color_override("font_disabled_color", Color("1b1a14"))
		button.custom_minimum_size.y = 20
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: _pen_do(state.set_talent.bind(index, which)))
		if pet.talent < 0 and not button.disabled:
			_glow(button)
		row.add_child(button)
		_hover.append({"node": button, "index": -1, "tip": [
			[Loc.t(talent[0]), Color.WHITE], [Companions.talent_text(pet, which), INK], [Loc.t("UI_PET_TALENT_BOTH" if button.disabled else "UI_PET_TALENT_TIP"), DIM]]})
	return row


## A pet set free is gone for good, so this takes two clicks.
func _release_button(index: int) -> Button:
	var asking := _pen_sure == index
	var gain := Companions.worth(state.companions[index])
	var back: int = state.refund(index).reduce(func(sum: int, count: int) -> int: return sum + count, 0)
	var button := _small_button(Loc.t("UI_PET_RELEASE_SURE") % gain if asking and state.mate_pick != index else Loc.t("UI_PET_RELEASE"), "")
	button.name = "release"
	button.custom_minimum_size.y = 20
	button.disabled = state.mate_pick == index
	button.add_theme_color_override("font_color", BAD if asking else DIM)
	button.pressed.connect(func() -> void:
		if not asking:
			_pen_sure = index
			_dirty = true
			return
		_pen_do(func() -> void:
			state.release(index)
			_pet_pick = maxi(0, index - 1)))
	_hover.append({"node": button, "index": -1, "tip": [[Loc.t("UI_PET_RELEASE_TIP") % [gain, back], Color.WHITE], [Loc.t("UI_PET_RELEASE_CORES") % roundi(Companions.CORE_REFUND * 100.0), INK], [Loc.t("UI_PET_RELEASE_BUSY" if button.disabled else "UI_PET_RELEASE_NOTE"), DIM]]})
	return button


## The pet in the land it comes from; flashes white when it hatches or evolves.
func _draw_yard(yard: Control, pet: Dictionary) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var look: Array = PEN_LANDS[pet.kind]
	var size := yard.size
	yard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	yard.draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(look[0]), Color(look[0]), Color(look[1]), Color(look[1])])
	for i in 3:
		yard.draw_circle(Vector2(8 + i * 44, size.y + 8), 30.0 - i % 2 * 8.0, Color(look[2]).darkened(0.15))
	yard.draw_rect(Rect2(0, size.y - 8, size.x, 8), Color(look[2]))
	yard.draw_rect(Rect2(0, size.y - 8, size.x, 2), Color(look[2]).lightened(0.25))
	var art := Sprites.frames(Companions.art(pet))[0]
	var since := (Time.get_ticks_msec() - _pen_shine) / 1100.0
	var white := since < 0.6
	if white:
		art = Sprites.frames(Companions.art(pet), true)[0]
	var zoom := minf([2.6, 2.0, 1.8][pet.form], minf(60.0 / art.get_height(), 96.0 / art.get_width()))
	if since < 1.0:
		zoom *= 0.7 + 0.45 * minf(since / 0.6, 1.0) - 0.15 * clampf((since - 0.6) / 0.4, 0.0, 1.0)
		yard.draw_circle(Vector2(size.x * 0.5, size.y - 28.0), 20.0 + since * 40.0, Color("fffbe0", 0.5 * (1.0 - since)))
	var lift := 8.0 + sin(now * 2.6) * 2.0 if Companions.SPECIES[pet.kind].id == "ca" else 0.0
	var body := art.get_size() * zoom * Vector2(1.0, 1.0 + 0.02 * sin(now * 3.6))
	yard.draw_texture_rect(art, Rect2((size.x - body.x) * 0.5, size.y - 4.0 - lift - body.y, body.x, body.y), false)


# --- Breakthrough and guide -----------------------------------------------------

func open_break(index: int) -> void:
	if index < 0:
		return
	if tab != Tab.TEAM:
		open_tab(Tab.TEAM)
	_tree = -1
	_filling = -1
	_guide = -1
	_breaking = index
	_dirty = true


func _open_secret_map(index: int) -> void:
	if tab != Tab.MAP:
		open_tab(Tab.MAP)
	_map_secret = true
	_map_tower = false
	if index >= 0:
		_view_secret = index
	_dirty = true


## What should be done next for this hero to break through.
func _next_step(index: int) -> Dictionary:
	for step in state.pill_steps(int(state.heroes[index].realm)):
		if not step.done:
			return step
	return {"id": "use", "text": Loc.t("UI_USE_PILL") % Loc.t(Alchemy.PILLS[int(state.heroes[index].realm)].name)}


## Reminder button in the corner of the battle, and opens the guide by itself the first time someone reaches Peak.
func _update_quest() -> void:
	var index := state.next_breaker()
	# When nobody needs a breakthrough, remind to look at the newly revealed words on the Stele, then at the tower.
	var fresh := state.tower_open() and not state.tower_seen
	_quest.visible = (index >= 0 or not state.stele_news.is_empty() or fresh) and state.trial_hero < 0 and not state.settings.collapsed and not sim.is_cinematic()
	if index < 0:
		_quest.text = Loc.t("UI_TOWER_QUEST" if state.stele_news.is_empty() else "UI_STELE_QUEST")
		return
	_quest.text = Loc.t("UI_QUEST") % [Loc.t(Data.HEROES[index].name), _next_step(index).text]
	if not state.guide_seen and not _panel.visible and _quest.visible:
		state.guide_seen = true
		open_break(index)
		_guide = 0


func _follow_step(id: String, pill: int) -> void:
	match id:
		"recipe", "core", "seed":
			_open_secret_map(pill)
		"herb":
			_open_cave(Cave.GARDEN, pill)
		"brew":
			_open_cave(Cave.ALCHEMY, pill)


func _build_break() -> void:
	var index := _breaking
	var hero := state.heroes[index]
	var realm := int(hero.realm)
	var last := realm >= Data.REALMS.size() - 1
	var head := _header(Loc.t("UI_BREAK_TITLE") % Loc.t(Data.HEROES[index].name), "")
	var order := state.team + state.bench()
	for entry: Array in [
		["break_back", "‹", open_break.bind(order[posmod(order.find(index) - 1, order.size())])],
		["break_next", "›", open_break.bind(order[posmod(order.find(index) + 1, order.size())])],
		["break_guide", Loc.t("UI_BREAK_GUIDE"), func() -> void:
			_guide = 0
			_dirty = true],
		["break_close", Loc.t("UI_BACK"), func() -> void:
			_breaking = -1
			_dirty = true],
	]:
		var button := _small_button(entry[1], "")
		button.name = entry[0]
		button.custom_minimum_size.y = 22
		button.pressed.connect(entry[2])
		head.add_child(button)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 260
	left.add_theme_constant_override("separation", 4)
	columns.add_child(left)
	var face := HBoxContainer.new()
	face.add_theme_constant_override("separation", 10)
	face.add_child(_icon(Data.HEROES[index].id, 64))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_child(_label(state.realm_text(index), 14, GOLD))
	names.add_child(_label(Loc.t("UI_LEVEL") % int(hero.level), 11, DIM))
	face.add_child(names)
	left.add_child(face)
	if last:
		left.add_child(_paragraph(Loc.t("UI_BREAK_TOP")))
		return
	var now := state.hero_stats(index)
	var after := state.stats_after_break(index)
	left.add_child(_label(Loc.t("UI_BREAK_GAIN") % Loc.t(Data.REALMS[realm + 1]), 12, INK))
	for row: Array in [[Loc.t("UI_STAT_ATK"), "atk"], [Loc.t("UI_STAT_HP"), "hp"]]:
		var line := HBoxContainer.new()
		line.add_child(_label("%s  %s → %s" % [row[0], _num(now[row[1]]), _num(after[row[1]])], 13, Color.WHITE))
		line.add_child(_label("+%d%%" % roundi((after[row[1]] / now[row[1]] - 1.0) * 100.0), 13, GOOD))
		left.add_child(line)
	var pill: String = Loc.t(Alchemy.PILLS[realm].name)
	var stock := HBoxContainer.new()
	stock.add_child(_goods_picture({"kind": "pill", "id": realm}, 28))
	stock.add_child(_label(Loc.t("UI_PILL_STOCK") % [pill, state.pills[realm]], 12, GOOD if state.pills[realm] > 0 else DIM))
	left.add_child(stock)
	var use := Button.new()
	use.name = "break_use"
	use.text = Loc.t("UI_USE_PILL") % pill
	use.disabled = not state.can_break(index)
	use.pressed.connect(_use_pill.bind(index))
	if not use.disabled:
		_glow(use)
	left.add_child(use)
	if not state.at_cap(index):
		left.add_child(_label(Loc.t("UI_BREAK_LEVEL") % Data.level_cap(realm), 11, BAD))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	columns.add_child(right)
	right.add_child(_label(Loc.t("UI_BREAK_STEPS") % pill, 13, Color.WHITE))
	var next: String = _next_step(index).id
	var number := 0
	for step in state.pill_steps(realm):
		number += 1
		right.add_child(_step_row(step, number, step.id == next, realm))


func _step_row(step: Dictionary, number: int, current: bool, pill: int) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color("332d3f") if current else Color("24212e"), GOLD.darkened(0.3) if current else Color("3a3548"), 5, 6.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var mark := _label("✓" if step.done else str(number), 14, GOOD if step.done else GOLD if current else DIM)
	mark.custom_minimum_size.x = 14
	row.add_child(mark)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -3)
	names.add_child(_label(step.text, 12, DIM if step.done else INK))
	var note := _label(Loc.t("UI_STEP_DONE") if step.done else step.note, 10, DIM)
	note.clip_text = true
	names.add_child(note)
	row.add_child(names)
	if not step.done:
		var go := _small_button(Loc.t("UI_STEP_GO"), "")
		go.name = "step_%s" % step.id
		go.custom_minimum_size = Vector2(54, 22)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go.pressed.connect(_follow_step.bind(step.id, pill))
		if current:
			_glow(go)
		row.add_child(go)
	return card


func _build_guide() -> void:
	var page: Array = GUIDE[_guide]
	var head := _header(Loc.t("UI_GUIDE_TITLE"), "  %d/%d" % [_guide + 1, GUIDE.size()])
	var skip := _small_button(Loc.t("UI_GUIDE_SKIP"), "")
	skip.name = "guide_skip"
	skip.custom_minimum_size.y = 22
	skip.pressed.connect(_turn_guide.bind(GUIDE.size()))
	head.add_child(skip)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	var picture := _texture_icon(Sprites.goods_icon(page[1], page[2]), 140)
	picture.custom_minimum_size.x = 190
	columns.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 8)
	columns.add_child(texts)
	texts.add_child(_label(Loc.t(page[0]), 20, GOLD))
	texts.add_child(_paragraph(Loc.t(page[3]), 13, INK))
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	_content.add_child(foot)
	if _guide > 0:
		var back := Button.new()
		back.text = Loc.t("UI_GUIDE_BACK")
		back.name = "guide_back"
		back.pressed.connect(_turn_guide.bind(_guide - 1))
		foot.add_child(back)
	var next := Button.new()
	next.name = "guide_next"
	next.text = Loc.t("UI_GUIDE_NEXT") if _guide < GUIDE.size() - 1 else Loc.t("UI_GUIDE_END")
	next.pressed.connect(_turn_guide.bind(_guide + 1))
	_glow(next)
	foot.add_child(next)


## After the guide, go to the breakthrough page of the hero who is stuck.
func _turn_guide(page: int) -> void:
	_guide = page if page < GUIDE.size() else -1
	if _guide < 0 and _breaking < 0:
		_breaking = maxi(state.next_breaker(), 0)
	_dirty = true


## Each page is a chapter with 10 scenes, laid out in two rows. Clicking a scene plays it from stage 1.
func _build_map() -> void:
	if _on_stele():
		_build_stele()
		return
	if _map_tower:
		_build_tower()
		return
	if _map_secret:
		_build_secret_map()
		return
	# Once the Stele exists the player knows the map, so drop the hint to make room.
	var row := _map_header("" if state.stele else Loc.t("UI_MAP_HINT"))
	@warning_ignore("integer_division")
	var top := mini(Data.LAST_CHAPTER, Data.chapter(state.best_depth / Data.STAGES_PER_NIGHT + 1))
	_view_chapter = clampi(_view_chapter, 1, top)
	var first := (_view_chapter - 1) * Data.SCENES_PER_CHAPTER + 1
	var day := Data.is_day(first)
	var back := _small_button("‹", "")
	back.name = "map_back"
	back.disabled = _view_chapter <= 1
	back.pressed.connect(_change_chapter.bind(-1))
	row.add_child(back)
	row.add_child(_label(Loc.t("UI_CHAPTER_THEME") % [_view_chapter, Data.theme_name(first)], 13, GOLD))
	var next := _small_button("›", "")
	next.name = "map_next"
	next.disabled = _view_chapter >= top
	next.pressed.connect(_change_chapter.bind(1))
	row.add_child(next)

	_content.add_child(_seek_row())
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 8)
	_content.add_child(middle)
	var field := Control.new()
	field.custom_minimum_size.x = 536
	middle.add_child(field)
	var points: Array[Vector2] = []
	for i in Data.SCENES_PER_CHAPTER:
		# The top row goes left to right, the bottom row loops back.
		var column := i if i < 5 else 9 - i
		points.append(Vector2(56 + column * 106, (43 if i < 5 else 126) + (-6 if column % 2 == 0 else 6)))
	field.draw.connect(_draw_map.bind(field, points, first, day))
	for i in Data.SCENES_PER_CHAPTER:
		_add_scene(field, i + 1, points[i])
	middle.add_child(_scene_card())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	_content.add_child(foot)
	foot.add_child(_toggle(Loc.t("UI_AUTO_ADVANCE"), "auto_advance", Loc.t("UI_AUTO_ADVANCE_ON"), Loc.t("UI_AUTO_ADVANCE_OFF")))


## Looking for a gem: scenes that do not drop the chosen set and slot go dim.
func _seek_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "seek_row"
	row.add_theme_constant_override("separation", 2)
	row.add_child(_label(Loc.t("UI_GEM_SEEK") + " ", 11, DIM))
	for kind: String in Gems.SETS:
		row.add_child(_set_filter("seek_set_", kind, _seek_set, func() -> void: _seek_set = "" if _seek_set == kind else kind))
	row.add_child(_label("   " + Loc.t("UI_GEM_WORD_SLOT") + " ", 11, DIM))
	for slot in range(1, Gems.SLOTS + 1):
		row.add_child(_slot_filter("seek_slot_", slot, _seek_slot, func() -> void: _seek_slot = 0 if _seek_slot == slot else slot))
	if _seeking():
		var clear := _small_button(Loc.t("UI_GEM_SEEK_CLEAR"), "")
		clear.name = "seek_clear"
		clear.custom_minimum_size.y = 24
		_squeeze(clear)
		clear.pressed.connect(func() -> void:
			_seek_set = ""
			_seek_slot = 0
			_dirty = true)
		row.add_child(clear)
	return row


func _seeking() -> bool:
	return _seek_set != "" or _seek_slot > 0


## A scene on the map: what gems it drops, its button and its name. Clicking only shows it; going there has its own
## button.
func _add_scene(field: Control, scene: int, at: Vector2) -> void:
	var night := _night_of(scene)
	var giant := Data.is_finale(night)
	var open := state.is_open(night)
	var here := state.night == night and state.on_road()
	var hit := Gems.gives(_view_chapter, scene, _seek_set, _seek_slot)
	var fade := 1.0 if hit else 0.3
	var button := Button.new()
	button.name = "scene_%d" % night
	button.text = Data.scene_label(night)
	button.toggle_mode = true
	button.button_pressed = scene == _view_scene
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(56, 26) if giant else Vector2(46, 24)
	button.position = at - (button.size * 0.5).floor()
	button.modulate.a = fade
	button.add_theme_font_size_override("font_size", 14 if giant else 12)
	if not open:
		button.add_theme_color_override("font_color", Color("647680"))
		button.add_theme_stylebox_override("normal", _box(Color("211f2c"), Color("35313f")))
	elif giant:
		button.add_theme_stylebox_override("normal", _box(Color("6b2230"), Color("f0a63c")))
		button.add_theme_stylebox_override("hover", _box(Color("8a3040"), Color("ffd98a")))
	button.pressed.connect(func() -> void:
		_view_scene = scene
		_dirty = true)
	field.add_child(button)
	if here:
		var ring := Control.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		ring.draw.connect(func() -> void: ring.draw_rect(Rect2(Vector2(-2, -2), ring.size + Vector2(4, 4)), CHOSEN, false, 2.0))
		button.add_child(ring)
	if open and not Data.boss_acts(night).is_empty():
		_hover.append({"node": button, "index": -1, "tip": _boss_tip(night)})
	var title := _label(Loc.t("UI_GIANT") if giant else Data.night_name(night), 10, DIM if not open else Color("ffb08a") if giant else INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("141824"))
	title.add_theme_constant_override("outline_size", 4)
	title.name = "title_%d" % night
	title.modulate.a = fade
	field.add_child(title)
	# Add to the panel before setting the size, or the label measures with the default font size and shifts right.
	title.size = Vector2(130, 14)
	title.position = at + Vector2(title.size.x * -0.5, 13 if giant else 12)

	var info := Gems.drops(_view_chapter, scene)
	var icons: Array = info.sets if info.sets.size() < Gems.SETS.size() else []
	var text := Loc.t("UI_GEM_ANY_BOTH") if icons.is_empty() else "1-%d" % Gems.SLOTS if info.slots.size() == Gems.SLOTS else " ".join(info.slots.map(func(slot: int) -> String: return str(slot)))
	var tag := Control.new()
	tag.name = "drops_%d" % night
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.modulate.a = fade
	var font := get_theme_default_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + icons.size() * 14.0 + 10.0 + (2.0 if not icons.is_empty() else 0.0)
	tag.size = Vector2(wide, 16)
	tag.position = (at + Vector2(-wide * 0.5, -button.size.y * 0.5 - 18.0)).round()
	var seeking := _seeking() and hit
	tag.draw.connect(func() -> void:
		tag.draw_style_box(_box(Color("4a3a1c") if seeking else Color("141824", 0.86), GOLD if seeking else Color.TRANSPARENT, 7), Rect2(Vector2.ZERO, tag.size))
		for i in icons.size():
			tag.draw_texture(GemArt.icon(icons[i]), Vector2(4 + i * 14, 1))
		tag.draw_string(font, Vector2(wide - 5.0 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffe9a0")))
	field.add_child(tag)


## The chosen scene: sets, slots and stars it drops, how long a search takes there, and the button to go.
func _scene_card() -> PanelContainer:
	var night := _night_of(_view_scene)
	var info := Gems.drops(_view_chapter, _view_scene)
	var card := PanelContainer.new()
	card.name = "scene_card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(Color("272433"), Color("4a4258"), 6, 7.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	card.add_child(box)
	var place := Data.night_name(night)
	var font := get_theme_default_font()
	box.add_child(_label(place, 11 if font.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x < 130.0 else 10, Color.WHITE))
	var sets := GridContainer.new()
	# The scenes that drop in every slot drop many sets too: only their signs fit.
	var all: bool = info.slots.size() == Gems.SLOTS
	sets.columns = 4 if all else 1
	sets.add_theme_constant_override("h_separation", 6)
	sets.add_theme_constant_override("v_separation", 3 if all else -2)
	for kind: String in info.sets:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		var icon := _texture_icon(GemArt.icon(kind), 14)
		line.add_child(icon)
		if not all:
			line.add_child(_label(Gems.suit_name(kind), 11, GemArt.color(kind).lightened(0.4)))
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		_hover.append({"node": line, "index": -1, "tip": _suit_tip(kind)})
		sets.add_child(line)
	box.add_child(sets)
	var slots := Control.new()
	slots.name = "scene_slots"
	slots.custom_minimum_size.y = 18
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots.draw.connect(func() -> void:
		for i in Gems.SLOTS:
			var on: bool = i + 1 in info.slots
			slots.draw_rect(Rect2(i * 21, 2, 18, 14), Color("5a4720") if on else Color("1d1a26"))
			slots.draw_string(font, Vector2(i * 21 + 6, 13), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffe9a0") if on else Color("5f6b74")))
	box.add_child(slots)
	box.add_child(_label(" · ".join(info.stars.map(func(star: Array) -> String: return Loc.t("UI_GEM_STAR_RATE") % star)), 11, GOLD))
	var note := Loc.t("UI_GEM_DROP_GREAT") if Data.is_finale(night) else Loc.t("UI_GEM_DROP")
	var color := DIM
	if _seeking():
		var hit := Gems.gives(_view_chapter, _view_scene, _seek_set, _seek_slot)
		note = Loc.t("UI_GEM_BOXES") % _trim("%.1f" % Gems.boxes_for(_view_chapter, _view_scene, _seek_set, _seek_slot)) if hit else Loc.t("UI_GEM_NOT_HERE")
		color = GOOD if hit else BAD
	var words := _paragraph(note, 10, color)
	words.name = "scene_note"
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(words)
	var here := state.night == night and state.on_road()
	var go := _small_button(Loc.t("UI_GEM_HERE") if here else Loc.t("UI_GEM_GO") if state.is_open(night) else Loc.t("UI_GEM_LOCKED"), "")
	go.name = "map_go"
	go.custom_minimum_size.y = 24
	go.disabled = here or not state.is_open(night)
	if not go.disabled:
		go.add_theme_color_override("font_color", GOLD)
	go.pressed.connect(func() -> void:
		state.go_to(night)
		_dirty = true)
	box.add_child(go)
	return card


## Letters per line of the note about a scene's boss. A long note takes wider lines instead of more of them, so it
## does not cover the scene it is about.
const BOSS_TIP_WIDTH := 62
const BOSS_TIP_WIDE := 84
const BOSS_TIP_LINES := 7


## What the boss of a scene does.
func _boss_tip(night: int, width := BOSS_TIP_WIDTH) -> Array:
	var tip: Array = [[Loc.t("UI_SECRET_BOSS") % Loc.t(Data.ENEMIES[Data.boss_kind(night)].name), GOLD]]
	if Data.is_finale(night):
		# The first two great bosses know every skill met so far, the later ones only those of their own chapter.
		tip.append([Loc.t("UI_BOSS_GIANT_ALL") if Data.chapter(night) == 2 else Loc.t("UI_BOSS_GIANT_SKILLS"), INK])
	else:
		for id in Data.boss_skills(night):
			tip.append_array(_wrap("%s: %s" % [Loc.t(Data.BOSS_SKILLS[id].name), Loc.t(Data.BOSS_SKILLS[id].text)], INK, width))
	var told: Array[String] = []
	for act in Data.boss_acts(night):
		if act.id in told:
			continue
		told.append(act.id)
		var marks := Data.boss_acts(night).filter(func(other: Dictionary) -> bool: return other.id == act.id).map(func(other: Dictionary) -> String: return "%d%%" % int(other.at))
		var when := Loc.t("UI_BOSS_ACT_DEAD") if act.at <= 0.0 else Loc.t("UI_BOSS_ACT_AT") % ", ".join(marks)
		var head := "%s · %s" % [Loc.t(Data.BOSS_ACTS[act.id].name), when]
		if act.id == "cuongno":
			# Short enough for one line.
			tip.append(["%s: %s" % [head, Loc.t(Data.BOSS_ACTS[act.id].text)], Color("ffb08a")])
			continue
		tip.append([head, Color("ffb08a")])
		tip.append_array(_wrap(Loc.t(Data.BOSS_ACTS[act.id].text), INK, width))
	if tip.size() > BOSS_TIP_LINES and width < BOSS_TIP_WIDE and not Data.is_finale(night):
		return _boss_tip(night, BOSS_TIP_WIDE)
	return tip


func _draw_map(field: Control, points: Array[Vector2], first: int, day: bool) -> void:
	var desert := Data.is_desert(first)
	var land := Color("4f8f9c") if day else Color("1d2440")
	var edge := Color("a8d8c0") if day else Color("4a5488")
	var hill := Color("5fa88a") if day else Color("28345c")
	if desert:
		land = Color("b9823e")
		edge = Color("f0d090")
		hill = Color("d2a056")
	elif Data.is_ocean(first):
		land = Color("1f6f94")
		edge = Color("9fe8e8")
		hill = Color("2f8fb0")
	elif Data.is_forest(first):
		land = Color("2f6a3a")
		edge = Color("b8e890")
		hill = Color("3f8a4a")
	elif Data.is_volcano(first):
		land = Color("4a2a30")
		edge = Color("ff9a5a")
		hill = Color("6a3a3c")
	field.draw_style_box(_box(land, edge, 8), Rect2(Vector2.ZERO, field.size))
	var star := Vector2(field.size.x - 26, 20)
	field.draw_circle(star, 11.0, Color("ffe07a") if day else Color("e8ecff"))
	if not day:
		field.draw_circle(star + Vector2(-5, -3), 9.5, land)
	for i in 9:
		var at := Vector2(24 + i * 61, 92 + (i * 53) % 14 + sin(i * 2.3) * 6.0)
		field.draw_circle(at, 9 + i % 3 * 4, hill)
	if Data.is_volcano(first):
		# A few small volcanoes instead of grassy hills.
		for i in 5:
			var foot := Vector2(46 + i * 108, 112 + (i * 37) % 16)
			field.draw_colored_polygon([foot + Vector2(-26, 0), foot + Vector2(-6, -30), foot + Vector2(6, -30), foot + Vector2(26, 0)], Color("7a4644"))
			field.draw_line(foot + Vector2(-6, -30), foot + Vector2(6, -30), Color("ffc04a"), 3.0)
			field.draw_line(foot + Vector2(1, -28), foot + Vector2(5, -12), Color("ff7a2a"), 2.0)
	for i in points.size() - 1:
		var open := state.is_open(first + i + 1)
		field.draw_line(points[i], points[i + 1], Color("141824"), 6.0)
		field.draw_line(points[i], points[i + 1], GOLD if open else Color("6f8590"), 3.0)


## The main road page of the map, which also shows what each scene drops.
func _on_road_map() -> bool:
	return tab == Tab.MAP and not _map_secret and not _map_tower and not _on_stele()


## First row of the map: switches between the main road, secret realms, the tower from the last chapter on, and
## the Stele once it has descended.
func _map_header(note: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_content.add_child(row)
	var tower := state.tower_open() or state.is_open(Data.LAST_NIGHT - Data.SCENES_PER_CHAPTER + 1)
	var shown := "map_stele" if _on_stele() else "map_tower" if _map_tower else "map_secret" if _map_secret else "map_main"
	for page: Array in [["map_main", Loc.t(Data.MAP_NAME), true], ["map_secret", Loc.t("UI_SECRET"), true], ["map_tower", Loc.t("UI_TOWER_TAB"), tower], ["map_stele", Loc.t("UI_STELE"), state.stele]]:
		if not page[2]:
			continue
		var button := _small_button(page[1], "")
		button.name = page[0]
		button.toggle_mode = true
		button.button_pressed = page[0] == shown
		button.custom_minimum_size.y = 24
		button.pressed.connect(func() -> void:
			_map_secret = page[0] == "map_secret"
			_map_tower = page[0] == "map_tower"
			_map_stele = page[0] == "map_stele"
			_dirty = true)
		if state.stele or tower:
			# With a third button added this row gets tight.
			_squeeze(button)
		if page[0] == "map_stele" and not state.stele_news.is_empty() or page[0] == "map_tower" and state.tower_open() and not state.tower_seen:
			_glow(button)
		row.add_child(button)
	var text := _label("  " + note if note != "" else "", 11, DIM)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.clip_text = true
	row.add_child(text)
	return row


# --- The Stele ------------------------------------------------------------------

func _on_stele() -> bool:
	return tab == Tab.MAP and _map_stele and state.stele


func _open_stele() -> void:
	if tab != Tab.MAP:
		open_tab(Tab.MAP)
	_map_secret = false
	_map_tower = false
	_map_stele = true
	_dirty = true


## On the left the stele with 12 clickable cells, on the right what can be read about the selected item.
func _build_stele() -> void:
	if not state.stele_news.is_empty():
		# The new words become clear right before the player's eyes.
		var news := state.read_stele_news()
		_relic_fresh = {}
		_relic_since = Time.get_ticks_msec() / 1000.0
		for id: String in news:
			if Relics.find(id) >= 0:
				_relic_pick = Relics.find(id)
				_relic_fresh[_relic_pick] = int(news[id])
	if _relic_pick < 0:
		_relic_pick = Relics.RELICS.size() - 1
	var row := _map_header(Loc.t("UI_STELE_HINT"))
	var levels := state.relic_levels()
	var sealed := range(levels.size()).filter(Relics.is_sealed).size()
	row.add_child(_label(Loc.t("UI_STELE_COUNT") % [levels.count(Relics.Level.FOUND), levels.size() - sealed, sealed], 11, GOLD))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(columns)
	var stone := Control.new()
	stone.name = "stele"
	stone.custom_minimum_size = Vector2(RelicArt.STONE) * 2.0
	stone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stone.draw.connect(func() -> void: RelicArt.draw(stone, Vector2.ZERO, 2.0, levels, Time.get_ticks_msec() / 1000.0, 1.0, RelicArt.LAYOUT.size(), _relic_fresh, _relic_ratio()))
	_live.append(stone.queue_redraw)
	columns.add_child(stone)
	for index in levels.size():
		stone.add_child(_relic_slot(index, levels[index]))
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = RELIC_WIDTH
	info.add_theme_constant_override("separation", 3)
	columns.add_child(info)
	_fill_relic(info, _relic_pick, levels[_relic_pick])


## How far the item with new information has become clear, from 0 to 1.
func _relic_ratio() -> float:
	return clampf((Time.get_ticks_msec() / 1000.0 - _relic_since) / RELIC_CLEAR, 0.0, 1.0)


## A transparent slot laid over an engraved cell on the stele, showing the rank number and border only when hovered or selected.
func _relic_slot(index: int, level: int) -> Button:
	var button := Button.new()
	button.name = "relic_%d" % (index + 1)
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.button_pressed = index == _relic_pick
	button.position = RelicArt.cell_at(index) * 2.0
	button.size = Vector2(RelicArt.CELL, RelicArt.CELL) * 2.0
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", _box(Color.TRANSPARENT, Color("c9a25a"), 0, 0.0))
	for style: String in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(style, _box(Color.TRANSPARENT, Color.WHITE, 0, 0.0))
	button.pressed.connect(func() -> void:
		_relic_pick = index
		_dirty = true)
	var number := _label(str(index + 1), 10, GOLD if level == Relics.Level.FOUND else Color("a9c0c0"))
	number.add_theme_color_override("font_outline_color", Color("10181c"))
	number.add_theme_constant_override("outline_size", 4)
	number.position = Vector2(2, -3)
	button.add_child(number)
	var look := _relic_look(index, level)
	_hover.append({"node": button, "index": -1, "tip": [
		[Relics.title(index) if level == Relics.Level.FOUND else Loc.t("UI_STELE_RANK") % (index + 1), look.color], [look.text, DIM]]})
	return button


## Text and colour for the known level: {text, color, back}.
static func _relic_look(index: int, level: int) -> Dictionary:
	if Relics.is_sealed(index):
		return {"text": Loc.t("UI_STELE_SEALED"), "color": Color("ffb0a0"), "back": Color("4a2026")}
	match level:
		Relics.Level.FOUND:
			return {"text": Loc.t("UI_STELE_FOUND"), "color": GOLD, "back": Color("4a3a14")}
		Relics.Level.CLUE:
			return {"text": Loc.t("UI_STELE_CLUED"), "color": RelicArt.RUNE, "back": Color("1f4048")}
	return {"text": Loc.t("UI_STELE_VEILED"), "color": Color("a9c0c0"), "back": Color("2b3340")}


func _fill_relic(box: VBoxContainer, index: int, level: int) -> void:
	var relic := Relics.RELICS[index]
	var sealed := Relics.is_sealed(index)
	var look := _relic_look(index, level)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(80, 80)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_theme_stylebox_override("panel", _box(Color("12141d"), Color("c9a25a") if level == Relics.Level.FOUND else Color("4a4258"), 5, 0.0))
	top.add_child(frame)
	var picture := Control.new()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.draw.connect(func() -> void:
		var image := RelicArt.blend(index, _relic_fresh.get(index, level), level, _relic_ratio(), Time.get_ticks_msec() / 1000.0)
		picture.draw_texture_rect(image, Rect2(8, 8, 64, 64), false))
	_live.append(picture.queue_redraw)
	frame.add_child(picture)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 1)
	top.add_child(names)
	var status := HBoxContainer.new()
	status.add_child(_label(Loc.t("UI_STELE_RANK") % (index + 1), 11, DIM))
	var badge := _label(look.text, 11, look.color)
	badge.add_theme_stylebox_override("normal", _box(look.back, Color.TRANSPARENT, 8, 6.0))
	status.add_child(badge)
	names.add_child(status)
	var name_width := RELIC_WIDTH - 90.0
	names.add_child(_carved(Relics.blank(relic.blank) if sealed else Relics.carve(Loc.t(relic.name), level), name_width, 17, look.color))
	names.add_child(_carved(Relics.carve("“%s”" % Loc.t(relic.omen), Relics.Level.FOUND), name_width, 12, Color("c9d4cc")))
	if level == Relics.Level.FOUND:
		names.add_child(_carrier_row(index))

	var rows: Array[Array] = []
	if sealed:
		rows.append([Loc.t("UI_STELE_KEEPER"), Loc.t("UI_STELE_UNBORN"), INK])
	elif level == Relics.Level.VEILED:
		rows.append([Loc.t("UI_STELE_KEEPER"), Relics.blank([5, 3, 4, 2]), INK])
		rows.append([Loc.t("UI_STELE_STORY"), Relics.blank([4, 2, 3, 5, 3, 2, 4]), INK])
	elif level == Relics.Level.CLUE:
		rows.append([Loc.t("UI_STELE_LAND"), Data.map_name(int(relic.night)), INK])
		rows.append([Loc.t("UI_STELE_RIDDLE"), Loc.t(relic.clue), RelicArt.RUNE])
		rows.append([Loc.t("UI_STELE_STORY"), Relics.half_worn(Loc.t(relic.story)), INK])
	else:
		var night := int(relic.night)
		var finder := Data.HEROES.find_custom(func(hero: Dictionary) -> bool: return hero.id == state.relics[relic.id].by)
		rows.append([Loc.t("UI_RELIC_ACTIVE") if Relics.is_active(index) else Loc.t("UI_RELIC_PASSIVE"), Relics.describe(index), GOOD])
		rows.append([Loc.t("UI_STELE_STORY"), Loc.t(relic.story), INK])
		rows.append([Loc.t("UI_STELE_KEPT"), Loc.t("UI_STELE_KEPT_AT") % [Loc.t(Data.ENEMIES[Data.boss_kind(night)].name), Data.scene_label(night), Loc.t(Data.HEROES[maxi(finder, 0)].name)], DIM])
	for entry in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var head := _label(entry[0], 11, DIM)
		head.custom_minimum_size.x = 86
		head.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(head)
		row.add_child(_carved(Relics.carve(entry[1], Relics.Level.FOUND) if entry[1] is String else entry[1], RELIC_WIDTH - 94.0, 11, entry[2]))

	var quote := PanelContainer.new()
	var paper := _box(Color("24202e"), Color("6a5a86"), 0, 9.0)
	paper.set_border_width_all(0)
	paper.border_width_left = 2
	quote.add_theme_stylebox_override("panel", paper)
	box.add_child(quote)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	quote.add_child(lines)
	lines.add_child(_carved(Relics.blank([5, 3, 4, 5]) if sealed else Relics.carve(Loc.t(relic.say), level), RELIC_WIDTH - 20.0, 11, Color("cfc4e6")))
	lines.add_child(_label(Loc.t("UI_STELE_SAY"), 10, DIM))


## A passage engraved on the stele, wrapped at this width. words comes from Relics.carve; worn syllables are
## only a streak of stone.
func _carved(words: Array[Dictionary], width: float, font_size: int, color: Color) -> Control:
	var box := Control.new()
	var font := get_theme_default_font()
	var height := font.get_height(font_size)
	var measure := func(text: String) -> float: return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var gap: float = measure.call(" ")
	var worn: Array[Rect2] = []
	var at := Vector2.ZERO
	# Still-readable syllables next to each other on one line are merged into one label.
	var run: Label = null
	for word in words:
		var wide: float = measure.call(word.text)
		var space := 0.0 if word.glued or at.x == 0.0 else gap
		if at.x + space + wide > width and not word.glued:
			at = Vector2(0, at.y + height)
			space = 0.0
			run = null
		at.x += space
		if word.worn:
			worn.append(Rect2(at + Vector2(0, height * 0.36), Vector2(wide, height * 0.42)))
			run = null
		elif run == null:
			run = _label(word.text, font_size, color)
			run.position = at
			box.add_child(run)
		else:
			run.text += (" " if space > 0.0 else "") + word.text
		at.x += wide
	box.custom_minimum_size = Vector2(width, at.y + height)
	box.draw.connect(func() -> void:
		for spot in worn:
			RelicArt.draw_worn(box, spot))
	return box


## Treasure slot on the hero card. Clicking opens the Stele at the carried item, or, if none, at an item nobody holds yet.
func _relic_button(who: int) -> Button:
	var held := Relics.find(state.heroes[who].relic)
	var button := Button.new()
	button.name = "relic_of_%d" % who
	button.custom_minimum_size = Vector2(36, 34)
	button.focus_mode = Control.FOCUS_NONE
	var icon := _texture_icon(RelicArt.picture(maxi(held, 0), Relics.Level.FOUND if held >= 0 else Relics.Level.VEILED), 32)
	icon.size = Vector2(32, 32)
	icon.position = Vector2(2, 1)
	if held < 0:
		icon.modulate = Color(1, 1, 1, 0.35)
	else:
		button.add_theme_stylebox_override("normal", _box(Color("1f1a14"), RelicArt.RUNE.darkened(0.3)))
		button.add_theme_stylebox_override("hover", _box(Color("2a2318"), RelicArt.RUNE))
	button.add_child(icon)
	button.pressed.connect(func() -> void:
		var spare := range(Relics.RELICS.size() - 1, -1, -1).filter(func(index: int) -> bool:
			var id: String = Relics.RELICS[index].id
			return state.relic_level(id) == Relics.Level.FOUND and state.relic_holder(id) < 0)
		_open_stele()
		_relic_pick = held if held >= 0 else spare[0] if not spare.is_empty() else _relic_pick)
	_hover.append({"node": button, "index": -1, "tip": _relic_tip(held, sim.relic_of(who) != state.heroes[who].relic)})
	return button


## Info box about the carried treasure, held is -1 if empty-handed. later: just changed, takes effect from the next scene.
func _relic_tip(held: int, later: bool) -> Array:
	var lines := [[Relics.title(held), GOLD]] if held >= 0 else [[Loc.t("UI_STELE_EMPTY"), Color.WHITE]]
	if held >= 0:
		lines.append([Loc.t("UI_RELIC_ACTIVE") if Relics.is_active(held) else Loc.t("UI_RELIC_PASSIVE"), DIM])
		lines.append_array(_wrap(Relics.describe(held)))
	if later:
		lines.append([Loc.t("UI_RELIC_LATER").strip_edges(), GOLD])
	lines.append([Loc.t("UI_STELE_CHANGE"), DIM])
	return lines


## Row for choosing the bearer: one slot per hero, the battle team first. Clicking the current bearer removes it.
func _carrier_row(index: int) -> HBoxContainer:
	var id: String = Relics.RELICS[index].id
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.add_child(_label(Loc.t("UI_STELE_CARRIER") + " ", 11, DIM))
	for who: int in state.team + state.bench():
		var holds: bool = state.heroes[who].relic == id
		var button := Button.new()
		button.name = "carry_%d" % who
		button.custom_minimum_size = Vector2(28, 24)
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.button_pressed = holds
		var icon := _icon(Data.HEROES[who].id, 22)
		icon.size = Vector2(22, 22)
		icon.position = Vector2(3, 1)
		if not who in state.team:
			icon.modulate.a = 0.45
		button.add_child(icon)
		button.pressed.connect(func() -> void:
			state.carry_relic(who, "" if holds else id)
			state.save())
		var other := Relics.find(state.heroes[who].relic)
		_hover.append({"node": button, "index": -1, "tip": [
			[Loc.t(Data.HEROES[who].name), GOLD if holds else Color.WHITE],
			[Loc.t("UI_STELE_CARRYING") % Relics.title(other) if other >= 0 else Loc.t("UI_STELE_EMPTY"), DIM]] + ([[Loc.t("UI_RELIC_NO_COOLDOWN") % Loc.t(Data.HEROES[who].name), BAD]] if id == "salau" and not Skills.is_active(Data.HEROES[who].id) else [])})
		row.add_child(button)
	var holder := state.relic_holder(id)
	if holder < 0:
		row.add_child(_label(Loc.t("UI_STELE_NOBODY"), 11, GOLD))
	elif sim.relic_of(holder) != id:
		row.add_child(_label(Loc.t("UI_RELIC_LATER"), 11, GOLD))
	return row


## Each page is a secret realm with 5 linked scenes.
func _build_secret_map() -> void:
	var info := Alchemy.SECRETS[_view_secret]
	var low := state.too_low(_view_secret)
	var row := _map_header("")
	for step: int in [-1, 1]:
		var turn := _small_button("‹" if step < 0 else "›", "")
		turn.name = "secret_back" if step < 0 else "secret_next"
		turn.disabled = _view_secret + step < 0 or _view_secret + step >= Alchemy.SECRETS.size()
		turn.pressed.connect(func() -> void:
			_view_secret += step
			_dirty = true)
		row.add_child(turn)
		if step < 0:
			row.add_child(_label("%s · %s" % [Loc.t(info.name), Loc.t(Data.REALMS[_view_secret])], 13, Color(info.tint)))

	var field := Control.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(field)
	var points: Array[Vector2] = []
	for i in Alchemy.SCENES:
		points.append(Vector2(56 + i * 107, 46 + (0 if i % 2 == 0 else 34)))
	field.draw.connect(_draw_secret_map.bind(field, points))
	for i in Alchemy.SCENES:
		var scene := i + 1
		var open := state.can_enter(_view_secret, scene)
		var button := Button.new()
		button.name = "secret_%d" % scene
		button.text = Loc.t("UI_SCENE") % scene
		button.toggle_mode = true
		button.button_pressed = state.secret == _view_secret and state.secret_scene == scene
		button.disabled = not open
		button.focus_mode = Control.FOCUS_NONE
		button.size = Vector2(64, 28)
		button.position = points[i] - button.size * 0.5
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(func() -> void:
			state.enter_secret(_view_secret, scene)
			_dirty = true)
		field.add_child(button)
		var title := _label(Loc.t(info.scenes[i]), 10, INK if open else DIM)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_outline_color", Color("141824"))
		title.add_theme_constant_override("outline_size", 4)
		title.name = "title_%d" % scene
		field.add_child(title)
		title.size = Vector2(130, 14)
		title.position = points[i] + Vector2(title.size.x * -0.5, 14)
		var rates := Alchemy.rates(scene)
		var tip := [[Loc.t("UI_SCENE_NAME") % [scene, Loc.t(info.scenes[i])], Color(info.tint)], [Loc.t("UI_SECRET_BOSS") % Loc.t(info.bosses[i][1]), INK]]
		if not state.recipes[_view_secret]:
			tip.append([Loc.t("UI_SECRET_RATES") % [rates.recipe, rates.core, rates.seed], INK])
		else:
			tip.append([Loc.t("UI_SECRET_RATES_KNOWN") % [rates.core + rates.recipe, rates.seed], INK])
		if Legacy.scroll_rate(_view_secret, scene) > 0:
			tip.append([Loc.t("UI_SCROLL_RATE") % [Legacy.scroll_rate(_view_secret, scene), Legacy.SCROLL_PITY], INK])
		tip.append([Loc.t("UI_SECRET_LEVEL") % (int(info.level) + i * 3), DIM])
		if not low.is_empty():
			tip.append([Loc.t("UI_SECRET_REALM") % Loc.t(Data.REALMS[_view_secret]), BAD])
		elif not open:
			tip.append([Loc.t("UI_SECRET_LOCKED") % i, BAD])
		_hover.append({"node": button, "index": -1, "tip": tip})

	var drops := HBoxContainer.new()
	drops.add_theme_constant_override("separation", 6)
	drops.position = Vector2(12, 150)
	field.add_child(drops)
	drops.add_child(_label(Loc.t("UI_SECRET_DROPS"), 11, INK))
	var finds: Array[Dictionary] = [{"kind": "core", "id": _view_secret}, {"kind": "seed", "id": _view_secret * 2}, {"kind": "seed", "id": _view_secret * 2 + 1}, {"kind": "recipe", "id": _view_secret}]
	if _view_secret >= Legacy.SCROLL_SECRET:
		finds.append({"kind": "scroll", "id": 0})
	for loot in finds:
		var about := Alchemy.describe(loot)
		var learned: bool = loot.kind == "recipe" and state.recipes[_view_secret]
		var icon := _texture_icon(Sprites.goods_icon(about.icon, about.tint), 28)
		icon.modulate.a = 0.4 if learned else 1.0
		drops.add_child(icon)
		_hover.append({"node": icon, "index": -1, "tip": [[about.name, about.color], [Loc.t("UI_RECIPE_OWNED") if learned else about.foot, DIM]]})
	drops.add_child(_label(Loc.t("UI_RECIPE_YES") if state.recipes[_view_secret] else Loc.t("UI_RECIPE_NONE"), 11, GOOD if state.recipes[_view_secret] else GOLD))
	var text := Loc.t("UI_SECRET_HELP")
	var color := DIM
	if not low.is_empty():
		text = Loc.t("UI_SECRET_LOW") % [", ".join(low.map(func(i: int) -> String: return Loc.t(Data.HEROES[i].name))), Loc.t(Data.REALMS[_view_secret])]
		color = BAD
	elif state.secret >= 0:
		text = Loc.t("UI_SECRET_NOW") % [Loc.t(Alchemy.SECRETS[state.secret].name), state.secret_scene]
		color = GOOD
	var foot := HBoxContainer.new()
	_content.add_child(foot)
	var note := _label(text, 11, color)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)
	if state.secret >= 0:
		var leave := _small_button(Loc.t("UI_SECRET_LEAVE"), "")
		leave.name = "secret_leave"
		leave.custom_minimum_size.y = 24
		leave.pressed.connect(state.leave_secret)
		foot.add_child(leave)


func _draw_secret_map(field: Control, points: Array[Vector2]) -> void:
	var tint := Color(Alchemy.SECRETS[_view_secret].tint)
	field.draw_style_box(_box(tint.darkened(0.72), tint.darkened(0.3), 8), Rect2(Vector2.ZERO, field.size))
	for i in 11:
		var at := Vector2(24 + i * 50, 112 + (i * 53) % 20 + sin(i * 2.3) * 8.0)
		field.draw_circle(at, 12 + i % 3 * 6, Color(tint, 0.07))
	for i in points.size() - 1:
		field.draw_line(points[i], points[i + 1], Color("141824"), 6.0)
		field.draw_line(points[i], points[i + 1], tint if state.can_enter(_view_secret, i + 2) else Color("5c6070"), 3.0)


# --- Heavenreach Tower ----------------------------------------------------------

func _open_tower() -> void:
	if tab != Tab.MAP:
		open_tab(Tab.MAP)
	_map_secret = false
	_map_stele = false
	_map_tower = true
	_dirty = true


## On the left the tower itself, on the right the flight to enter from, its law, its box and the way in.
func _build_tower() -> void:
	var open := state.tower_open()
	if open:
		state.tower_seen = true
	_view_floor = clampi(_view_floor, 1, state.tower_door())
	var inside := state.tower > 0
	if inside:
		_view_floor = Tower.flight_start(state.tower)
	var boss := Tower.boss_floor(_view_floor)
	_map_header(Loc.t("UI_TOWER") + (" · " + Loc.t("UI_TOWER_BEST") % state.tower_best if state.tower_best > 0 else ""))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	_content.add_child(body)
	var picture := Control.new()
	picture.name = "tower_picture"
	picture.custom_minimum_size = Vector2(150, 0)
	picture.clip_contents = true
	picture.draw.connect(_draw_tower.bind(picture))
	_live.append(picture.queue_redraw)
	body.add_child(picture)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 5)
	body.add_child(side)

	var turn := HBoxContainer.new()
	turn.add_theme_constant_override("separation", 6)
	side.add_child(turn)
	for step: int in [-1, 1]:
		var button := _small_button("‹" if step < 0 else "›", "")
		button.name = "tower_back" if step < 0 else "tower_next"
		button.disabled = inside or _view_floor + step * Tower.FLIGHT < 1 or _view_floor + step * Tower.FLIGHT > state.tower_door()
		button.pressed.connect(func() -> void:
			_view_floor += step * Tower.FLIGHT
			_dirty = true)
		turn.add_child(button)
		if step < 0:
			turn.add_child(_label(Loc.t("UI_TOWER_FLOORS") % [_view_floor, boss], 14, GOLD))
	turn.add_child(_label(Data.map_name(Tower.scene(_view_floor)), 11, DIM))

	var law := Tower.law(_view_floor)
	side.add_child(_label(Loc.t("UI_TOWER_LAW") % Loc.t(law.name), 13, Color(law.color)))
	var rule := _paragraph(Tower.law_text(_view_floor), 12, INK)
	rule.name = "tower_law"
	side.add_child(rule)

	var chest := HBoxContainer.new()
	chest.name = "tower_box"
	chest.add_theme_constant_override("separation", 6)
	side.add_child(chest)
	var opened := boss <= state.tower_best
	chest.add_child(_label(Loc.t("UI_TOWER_BOX") % boss, 11, INK))
	for loot in state.tower_goods(boss):
		var icon: TextureRect
		var about: Dictionary
		if loot.kind == "heaven":
			icon = _texture_icon(GemArt.icon(""), 28)
			about = {"name": Loc.t("UI_TOWER_HEAVEN"), "foot": Loc.t("UI_GEM_CHOOSE_SET"), "color": Data.RARITY_COLORS[-1]}
		else:
			icon = _goods_picture(loot, 28)
			about = Alchemy.describe(loot)
		icon.modulate.a = 0.35 if opened else 1.0
		chest.add_child(icon)
		_hover.append({"node": icon, "index": -1, "tip": [[about.name, about.color], [about.foot, DIM]]})
	if opened:
		chest.add_child(_label(Loc.t("UI_TOWER_BOX_OPENED"), 11, GOOD))
	var help := _paragraph(Loc.t("UI_TOWER_HELP") % int(Tower.FURY_AFTER), 11, DIM)
	help.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(help)

	var foot := HBoxContainer.new()
	_content.add_child(foot)
	var text := Loc.t("UI_TOWER_READY")
	var color := DIM
	if not open:
		text = Loc.t("UI_TOWER_LOCKED")
		color = BAD
	elif inside:
		text = Loc.t("UI_TOWER_NOW") % state.tower
		color = GOOD
	var note := _label(text, 11, color)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(note)
	if inside:
		var leave := _go_button(Loc.t("UI_TOWER_LEAVE"), state.leave_tower)
		leave.name = "tower_leave"
		foot.add_child(leave)
	else:
		var enter := _go_button(Loc.t("UI_TOWER_ENTER") % _view_floor, func() -> void:
			state.enter_tower(_view_floor)
			_dirty = true)
		enter.name = "tower_enter"
		enter.disabled = not open
		foot.add_child(enter)


## The tower rises out of the clouds and vanishes into them again. Each storey is one flight, lit once it has been
## cleared; the picked one is framed.
func _draw_tower(field: Control) -> void:
	var size := field.size
	var now := Time.get_ticks_msec() / 1000.0
	field.draw_style_box(_box(Color("1a2038"), Color("4a5488"), 8), Rect2(Vector2.ZERO, size))
	for i in 16:
		var star := Vector2(fposmod(i * 47.0, size.x - 12.0) + 6.0, fposmod(i * 31.0, size.y - 12.0) + 6.0)
		field.draw_rect(Rect2(star, Vector2(2, 2)), Color(1, 1, 1, 0.25 + 0.25 * sin(now * 1.5 + i * 2.0)))
	var font := ThemeDB.fallback_font
	var tall := 31.0
	var rows := int(size.y / tall) + 1
	@warning_ignore("integer_division")
	var picked := (_view_floor - 1) / Tower.FLIGHT
	var lowest := maxi(0, picked - 2)
	var middle := size.x * 0.5
	for row in range(rows - 1, -1, -1):
		var flight := lowest + row
		var from := flight * Tower.FLIGHT + 1
		var last := from + Tower.FLIGHT - 1
		var base := size.y - 10.0 - row * tall
		var half := 44.0 - row * 3.0
		var cleared := last <= state.tower_best
		var reached := state.tower_open() and from <= state.tower_door()
		var tint := Color(Tower.law(from).color)
		var stone := Color("5a5474") if reached else Color("363450")
		# Curved eaves, then the wall under them.
		field.draw_colored_polygon([Vector2(middle - half - 14, base - tall + 13), Vector2(middle - half + 4, base - tall + 2), Vector2(middle + half - 4, base - tall + 2), Vector2(middle + half + 14, base - tall + 13)], tint.darkened(0.35 if reached else 0.7))
		field.draw_line(Vector2(middle - half - 14, base - tall + 13), Vector2(middle + half + 14, base - tall + 13), tint.darkened(0.0 if reached else 0.55), 2.0)
		field.draw_rect(Rect2(middle - half, base - tall + 14, half * 2.0, tall - 14), stone)
		for side: float in [-1.0, 1.0]:
			var window := Rect2(middle + side * (half - 9.0) - 4.0, base - 13.0, 8, 9)
			field.draw_rect(window, Color("ffd98a") if cleared else Color("201e30"))
		if flight == picked:
			field.draw_rect(Rect2(middle - half, base - tall + 14, half * 2.0, tall - 14), Color(GOLD, 0.6 + 0.4 * sin(now * 4.0)), false, 2.0)
		var words := "%d-%d" % [from, last]
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		field.draw_string(font, Vector2(middle - wide * 0.5, base - 5.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE if reached else Color("8a86a0"))
	for i in 7:
		var drift := sin(now * 0.4 + i * 1.7) * 6.0
		field.draw_circle(Vector2(i * 27.0 - 6.0 + drift, 2.0), 13.0 + i % 3 * 3.0, Color("c8d4f4", 0.30))
		if lowest > 0:
			field.draw_circle(Vector2(i * 27.0 - 6.0 - drift, size.y), 11.0 + i % 3 * 3.0, Color("c8d4f4", 0.30))


func _change_chapter(step: int) -> void:
	_view_chapter += step
	_view_scene = 1
	_dirty = true


func _build_settings() -> void:
	var time: Label = _header(Loc.t("UI_TAB_SETTINGS"), "").get_child(1)
	time.name = "played"
	_live.append(func() -> void: time.text = "  " + played_text(state.played))
	var autos := HBoxContainer.new()
	autos.add_theme_constant_override("separation", 6)
	autos.add_child(_toggle(Loc.t("UI_SET_AUTO_EQUIP"), "auto_equip"))
	var training := _toggle(Loc.t("UI_SET_AUTO_TRAIN"), "auto_train")
	training.name = "auto_train"
	autos.add_child(training)
	_hover.append({"node": training, "index": -1, "tip": [[Loc.t("UI_SET_AUTO_TRAIN"), GOLD]] + _wrap(Loc.t("UI_AUTO_TRAIN_TIP"))})
	_content.add_child(autos)
	_content.add_child(_toggle(Loc.t("UI_SET_BACKDROP"), "backdrop"))
	_content.add_child(size_row(state.settings, func() -> void:
		_dirty = true
		layout_changed.emit()))
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 4)
	speeds.add_child(_label(Loc.t("UI_SET_SPEED") + "  ", 12, INK))
	for value: int in [1, 2]:
		var button := _small_button("x%d" % value, "")
		button.toggle_mode = true
		button.button_pressed = int(state.settings.speed) == value
		button.pressed.connect(func() -> void:
			state.settings.speed = value
			_dirty = true
			state.save())
		speeds.add_child(button)
	speeds.add_child(_label("    ", 12, INK))
	add_languages(speeds, set_language)
	_content.add_child(speeds)
	_content.add_child(volume_row(state.settings, "battle_music", "UI_SET_BATTLE_MUSIC", func() -> void:
		_dirty = true
		music_changed.emit()))
	_content.add_child(volume_row(state.settings, "sfx", "UI_SET_SFX", func() -> void:
		_dirty = true
		sfx_changed.emit()))
	if not state.settings.docked:
		var dock := Button.new()
		dock.text = Loc.t("UI_SET_DOCK")
		dock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		dock.pressed.connect(func() -> void:
			dock_requested.emit()
			_dirty = true)
		_content.add_child(dock)
	if DisplayServer.get_screen_count() > 1:
		var move := Button.new()
		move.text = Loc.t("UI_SET_SCREEN")
		move.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		move.pressed.connect(func() -> void:
			screen_requested.emit()
			_dirty = true)
		_content.add_child(move)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(gap)
	var row := HBoxContainer.new()
	_content.add_child(row)
	var reset := Button.new()
	reset.text = Loc.t("UI_SET_RESET_CONFIRM") if _confirm_reset else Loc.t("UI_SET_RESET")
	reset.pressed.connect(func() -> void:
		if _confirm_reset:
			reset_requested.emit()
		_confirm_reset = not _confirm_reset
		_dirty = true)
	row.add_child(reset)
	var spread := Control.new()
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spread)
	var menu := Button.new()
	menu.name = "main_menu"
	menu.text = Loc.t("UI_MENU_BACK")
	menu.pressed.connect(func() -> void: menu_requested.emit())
	row.add_child(menu)
	var quit := Button.new()
	quit.text = Loc.t("UI_QUIT")
	quit.pressed.connect(func() -> void: quit_requested.emit())
	row.add_child(quit)


## Play time as text: under one hour it also counts seconds.
static func played_text(seconds: float) -> String:
	var total := int(seconds)
	@warning_ignore("integer_division")
	var minutes := total / 60
	if minutes < 60:
		return Loc.t("UI_PLAYED_MINUTES") % [minutes, total % 60]
	@warning_ignore("integer_division")
	return Loc.t("UI_PLAYED_HOURS") % [minutes / 60, minutes % 60]


# --- Small building blocks ----------------------------------------------------

## Slider for choosing the game size, also used in the main menu. While dragging only the number changes; the
## window resizes on release: resizing during the drag makes the slider run away from the cursor and the size jumps around.
static func size_row(settings: Dictionary, picked: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_label(Loc.t("UI_SET_SIZE") + "  ", 12, INK))
	var percent := func(value: float) -> String: return "%d%%" % roundi(value * 100.0)
	row.add_child(_label(percent.call(Data.SCALE_MIN), 11, DIM))
	var slider := HSlider.new()
	slider.name = "size_slider"
	slider.min_value = Data.SCALE_MIN
	slider.max_value = Data.SCALE_MAX
	slider.step = Data.SCALE_STEP
	slider.value = float(settings.scale)
	slider.custom_minimum_size = Vector2(220, 16)
	slider.focus_mode = Control.FOCUS_NONE
	# Scrolling the wheel over it doesn't change the size.
	slider.scrollable = false
	var rail := _box(Color("0f161d"), Color("564c62"), 3, 0.0)
	var filled := _box(Color("d99a3a"), Color.TRANSPARENT, 3, 0.0)
	for style: StyleBoxFlat in [rail, filled]:
		style.content_margin_top = 3.0
		style.content_margin_bottom = 3.0
	slider.add_theme_stylebox_override("slider", rail)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	slider.add_theme_icon_override("grabber", _grabber(Color("ffd98a")))
	slider.add_theme_icon_override("grabber_highlight", _grabber(Color.WHITE))
	row.add_child(slider)
	row.add_child(_label(percent.call(Data.SCALE_MAX), 11, DIM))
	var now := _label("  " + percent.call(slider.value), 12, GOLD)
	now.name = "size_now"
	row.add_child(now)
	slider.value_changed.connect(func(value: float) -> void: now.text = "  " + percent.call(value))
	slider.drag_ended.connect(func(_moved: bool) -> void:
		if not is_equal_approx(slider.value, float(settings.scale)):
			settings.scale = slider.value
			picked.call())
	return row


## The slider's knob.
static func _grabber(color: Color) -> ImageTexture:
	var image := Image.create_empty(10, 16, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 0, 8, 16), Color("141824"))
	image.fill_rect(Rect2i(0, 1, 10, 14), Color("141824"))
	image.fill_rect(Rect2i(1, 1, 8, 14), color)
	image.fill_rect(Rect2i(3, 5, 1, 6), color.darkened(0.5))
	image.fill_rect(Rect2i(6, 5, 1, 6), color.darkened(0.5))
	return ImageTexture.create_from_image(image)


## Row of volume buttons: key is the name of the setting to change, also used in the main menu.
static func volume_row(settings: Dictionary, key: String, label: String, picked: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(_label(Loc.t(label) + "  ", 12, INK))
	for value: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var button := _small_button("%d%%" % roundi(value * 100.0) if value > 0.0 else Loc.t("UI_OFF"), "")
		button.name = "%s_%d" % [key.trim_prefix("battle_"), roundi(value * 100.0)]
		button.toggle_mode = true
		button.button_pressed = is_equal_approx(float(settings[key]), value)
		button.pressed.connect(func() -> void:
			settings[key] = value
			picked.call())
		row.add_child(button)
	return row


## Each language column in the Excel file is one button, named in that language itself.
static func add_languages(row: HBoxContainer, picked: Callable) -> void:
	row.add_child(_label(Loc.t("UI_SET_LANGUAGE") + "  ", 12, INK))
	for code: String in Loc.languages():
		var button := _small_button(Loc.language_name(code), "")
		button.name = "lang_%s" % code
		button.toggle_mode = true
		button.button_pressed = Loc.lang == code
		button.pressed.connect(picked.bind(code))
		row.add_child(button)


func _toggle(text: String, key: String, on := Loc.t("UI_ON"), off := Loc.t("UI_OFF")) -> Button:
	var button := Button.new()
	button.text = "%s: %s" % [text, on if state.settings[key] else off]
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(func() -> void:
		state.settings[key] = not state.settings[key]
		_dirty = true
		layout_changed.emit())
	return button


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func _small_button(text: String, _hint: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	for style: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box: StyleBoxFlat = _make_theme().get_stylebox(style, "Button").duplicate()
		box.content_margin_top = 0.0
		box.content_margin_bottom = 0.0
		button.add_theme_stylebox_override(style, box)
	return button


## Small text button with narrow margins, for crowded rows.
func _squeeze(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 10)
	for style: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.get_theme_stylebox(style).content_margin_left = 2.0
		button.get_theme_stylebox(style).content_margin_right = 2.0


## Blinking yellow border, to show the player where to click.
func _glow(control: Control) -> void:
	control.draw.connect(func() -> void:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
		control.draw_rect(Rect2(Vector2.ZERO, control.size), Color(GOLD, 0.25 + 0.75 * pulse), false, 2.0))
	_live.append(control.queue_redraw)


func _goods_picture(loot: Dictionary, size: int) -> TextureRect:
	var about := Alchemy.describe(loot)
	return _texture_icon(Sprites.goods_icon(about.icon, about.tint), size)


static func _icon(id: String, size: int) -> TextureRect:
	return _texture_icon(Sprites.frames(id)[0], size)


static func _texture_icon(texture: Texture2D, size: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size, size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
