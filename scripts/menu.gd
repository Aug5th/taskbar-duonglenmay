extends Control
## Main menu: the game title and buttons sit over the battle strip; the save slot picker and settings open like
## the in-game panels.

signal play_requested(slot: int)
signal quit_requested
signal drag_requested
signal screen_requested
signal dock_requested
signal layout_changed
signal language_changed
signal music_changed

const Data := preload("res://scripts/data.gd")
const Loc := preload("res://scripts/loc.gd")
const State := preload("res://scripts/state.gd")
const Slots := preload("res://scripts/slots.gd")
const Alchemy := preload("res://scripts/alchemy.gd")
const Ui := preload("res://scripts/ui.gd")
const TaskbarWindow := preload("res://scripts/taskbar_window.gd")
const BAR_HEIGHT := TaskbarWindow.BAR_HEIGHT
const STRIP_HEIGHT := TaskbarWindow.STRIP_HEIGHT
## The game title and buttons sit on the right, leaving the left for the walking team.
const TITLE_AREA := Rect2(290, 10, 426, 108)
enum Page { NONE, SLOTS, SETTINGS }

var state: State
var slots: Array[Dictionary] = []
var page := Page.NONE
## Slot waiting for a second click to be deleted, 0 if none.
var _confirm_delete := 0
var _flipped := false
var _bar: Panel
var _grab_area: Control
var _title_box: VBoxContainer
var _panel: PanelContainer
var _content: VBoxContainer


func setup(new_state: State, new_slots: Array[Dictionary]) -> void:
	state = new_state
	slots = new_slots
	theme = Ui._make_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grab_area = Control.new()
	_grab_area.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_grab_area.gui_input.connect(_on_grab_input)
	add_child(_grab_area)
	_bar = Panel.new()
	_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_bar.gui_input.connect(_on_grab_input)
	_bar.add_theme_stylebox_override("panel", Ui._bar_box())
	add_child(_bar)
	_title_box = VBoxContainer.new()
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_theme_constant_override("separation", 6)
	add_child(_title_box)
	_panel = PanelContainer.new()
	add_child(_panel)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 6)
	_panel.add_child(_content)
	refresh()


## Areas that must receive the mouse, like Ui.hot_rects.
func hot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [_bar.get_global_rect()]
	if _panel.visible:
		rects.append(_panel.get_global_rect())
	return rects


func bar_top() -> float:
	return STRIP_HEIGHT if _flipped else TaskbarWindow.BASE_SIZE.y - BAR_HEIGHT


func set_flipped(flipped: bool) -> void:
	_flipped = flipped
	_place()


func open(new_page: Page) -> void:
	page = Page.NONE if page == new_page else new_page
	_confirm_delete = 0
	refresh()


func refresh() -> void:
	_build_title()
	_clear(_bar)
	var last := Slots.latest(slots)
	if last > 0:
		var note := Ui._label(Loc.t("UI_MENU_LATEST") % [last, _place_name(slots[last - 1].state)], 11, Ui.DIM)
		note.position = Vector2(10, 7)
		_bar.add_child(note)
	_clear(_content)
	_panel.visible = page != Page.NONE
	_place()
	match page:
		Page.SLOTS:
			_build_slots()
		Page.SETTINGS:
			_build_settings()


func _place() -> void:
	var width := float(TaskbarWindow.BASE_SIZE.x)
	var top := bar_top()
	_bar.position = Vector2(0, top)
	_bar.size = Vector2(width, BAR_HEIGHT)
	_grab_area.position = Vector2(0, top - STRIP_HEIGHT)
	_grab_area.size = Vector2(width, STRIP_HEIGHT)
	_title_box.position = TITLE_AREA.position + Vector2(0, top - STRIP_HEIGHT)
	_title_box.size = TITLE_AREA.size
	var wide := Ui.WIDE if page == Page.SLOTS else Ui.PANEL_SIZE.x
	_panel.size = Vector2(wide, Ui.PANEL_SIZE.y)
	_panel.position = Vector2(width - wide - 4.0, top + BAR_HEIGHT + 4.0 if _flipped else 4.0)


func _on_grab_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		drag_requested.emit()


func _clear(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


# --- Game title and buttons ---------------------------------------------------

func _build_title() -> void:
	_clear(_title_box)
	var title := Ui._label(Loc.t("GAME_TITLE"), 38, Ui.GOLD)
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.7
	title.add_theme_font_override("font", font)
	title.add_theme_color_override("font_outline_color", Color("1b1826"))
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_box.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	_title_box.add_child(row)
	row.add_child(_menu_button("play", "UI_MENU_PLAY", page == Page.SLOTS, open.bind(Page.SLOTS)))
	row.add_child(_menu_button("settings", "UI_TAB_SETTINGS", page == Page.SETTINGS, open.bind(Page.SETTINGS)))
	row.add_child(_menu_button("quit", "UI_MENU_QUIT", false, quit_requested.emit))


func _menu_button(id: String, text: String, on: bool, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = Loc.t(text)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(104, 30)
	button.add_theme_font_size_override("font_size", 14)
	button.toggle_mode = on
	button.set_pressed_no_signal(on)
	button.pressed.connect(action)
	return button


# --- Save slots -----------------------------------------------------------------

func _build_slots() -> void:
	_header("UI_MENU_SLOTS", "UI_MENU_SLOTS_HINT")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_content.add_child(row)
	for i in slots.size():
		row.add_child(_slot_card(i + 1, slots[i]))


func _header(title: String, hint: String) -> void:
	var row := HBoxContainer.new()
	row.add_child(Ui._label(Loc.t(title), 15, Color.WHITE))
	var note := Ui._label("  " + Loc.t(hint) if hint != "" else "", 11, Ui.DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.clip_text = true
	row.add_child(note)
	var back := Ui._small_button(Loc.t("UI_BACK"), "")
	back.name = "back"
	back.custom_minimum_size.y = 22
	back.pressed.connect(open.bind(Page.NONE))
	row.add_child(back)
	_content.add_child(row)


func _slot_card(slot: int, about: Dictionary) -> Control:
	var last := Slots.latest(slots) == slot
	var card := PanelContainer.new()
	card.name = "slot_%d" % slot
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The three cards are always equally wide; long text is clipped instead of pushing the neighboring card.
	card.custom_minimum_size.x = 100
	card.add_theme_stylebox_override("panel", Ui._box(Color("272433"), Color("c9a25a") if last else Color("4a4258"), 6, 10.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(Ui._label(Loc.t("UI_SAVE") % slot, 14, Color.WHITE))
	box.add_child(head)
	if about.has("state"):
		var when := Ui._label(_date(about.time), 10, Ui.DIM)
		when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		head.add_child(when)
		_fill_progress(box, about.state)
	else:
		var broken := about.has("broken")
		var note := Ui._label(Loc.t("UI_SAVE_BROKEN" if broken else "UI_SAVE_EMPTY"), 12 if broken else 15, Ui.BAD if broken else Ui.DIM)
		note.size_flags_vertical = Control.SIZE_EXPAND_FILL
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	box.add_child(buttons)
	var play := Button.new()
	play.name = "play_%d" % slot
	play.text = Loc.t("UI_SAVE_LOAD" if about.has("state") else "UI_SAVE_NEW")
	play.focus_mode = Control.FOCUS_NONE
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.custom_minimum_size.y = 28
	play.pressed.connect(func() -> void: play_requested.emit(slot))
	buttons.add_child(play)
	if about.has("state"):
		var sure := _confirm_delete == slot
		var erase := Ui._small_button(Loc.t("UI_SAVE_DELETE_CONFIRM" if sure else "UI_SAVE_DELETE"), "")
		erase.name = "delete_%d" % slot
		erase.custom_minimum_size.y = 28
		if sure:
			erase.add_theme_color_override("font_color", Ui.BAD)
			erase.add_theme_color_override("font_hover_color", Ui.BAD)
		erase.pressed.connect(_delete.bind(slot))
		buttons.add_child(erase)
	return card


## A slot's lineup, current location, strongest hero and spirit stones.
func _fill_progress(box: VBoxContainer, saved: State) -> void:
	var team := HBoxContainer.new()
	team.alignment = BoxContainer.ALIGNMENT_CENTER
	team.size_flags_vertical = Control.SIZE_EXPAND_FILL
	team.add_theme_constant_override("separation", 10)
	for index in saved.team:
		team.add_child(Ui._icon(Data.HEROES[index].id, 48))
	box.add_child(team)
	box.add_child(_line(_place_name(saved), 12, Ui.INK))
	var best := saved.team[0]
	for index in saved.team:
		if int(saved.heroes[index].level) > int(saved.heroes[best].level):
			best = index
	box.add_child(_line(Loc.t("UI_NAME_LEVEL") % [Loc.t(Data.HEROES[best].name), int(saved.heroes[best].level)], 11, Ui.DIM))
	box.add_child(_line(saved.realm_text(best), 11, Ui.GOLD))
	var purse := HBoxContainer.new()
	purse.add_child(Ui._icon("coin", 14))
	purse.add_child(Ui._label(Data.fmt(saved.gold), 12, Ui.GOLD))
	box.add_child(purse)


func _line(text: String, size_px: int, color: Color) -> Label:
	var label := Ui._label(text, size_px, color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


static func _place_name(saved: State) -> String:
	if saved.tower > 0:
		return "%s · %s" % [Loc.t("UI_TOWER"), Loc.t("UI_TOWER_FLOOR") % saved.tower]
	if saved.secret >= 0:
		return "%s %d" % [Loc.t(Alchemy.SECRETS[saved.secret].name), saved.secret_scene]
	return "%s · %s" % [Data.scene_label(saved.night), Data.night_name(saved.night)]


## Local machine time, formatted like 2026-12-27 09:32.
static func _date(unix: float) -> String:
	if unix <= 0.0:
		return ""
	var shift := int(Time.get_time_zone_from_system().bias) * 60
	return Time.get_datetime_string_from_unix_time(int(unix) + shift, true).left(16)


func _delete(slot: int) -> void:
	if _confirm_delete != slot:
		_confirm_delete = slot
	else:
		_confirm_delete = 0
		Slots.erase(slot)
		slots[slot - 1] = Slots.read(slot)
	refresh()


# --- Settings ---------------------------------------------------------------------

## Only the settings shared by all slots; the rest are in each run's own Settings.
func _build_settings() -> void:
	_header("UI_TAB_SETTINGS", "")
	_content.add_child(Ui.size_row(state.settings, func() -> void:
		layout_changed.emit()
		refresh()))
	var languages := HBoxContainer.new()
	languages.add_theme_constant_override("separation", 4)
	Ui.add_languages(languages, func(code: String) -> void:
		state.settings.lang = Loc.use(code)
		language_changed.emit()
		refresh())
	_content.add_child(languages)
	_content.add_child(Ui.volume_row(state.settings, "music", "UI_SET_MUSIC", func() -> void:
		music_changed.emit()
		refresh()))
	if not state.settings.docked:
		_content.add_child(_action("UI_SET_DOCK", dock_requested))
	if DisplayServer.get_screen_count() > 1:
		_content.add_child(_action("UI_SET_SCREEN", screen_requested))


func _action(text: String, wanted: Signal) -> Button:
	var button := Button.new()
	button.text = Loc.t(text)
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(func() -> void:
		wanted.emit()
		refresh())
	return button
