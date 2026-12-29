extends Node
## The game's transparent window: sits on the taskbar or anywhere the player drags it.
##
## Windows does not let clicks pass through transparent pixels, so the window is cut exactly
## to the battle strip, the bottom bar and the open panel (mouse_passthrough_polygon).
## Outside those areas, clicks go straight to the applications behind.

## Whether the panel must be below the bar (true) or above the battle (false).
signal flipped_changed(flipped: bool)

const Loc := preload("res://scripts/loc.gd")
const State := preload("res://scripts/state.gd")
const BASE_SIZE := Vector2i(720, 440)
const STRIP_HEIGHT := 128.0
const BAR_HEIGHT := 26.0
## Dropping within this distance (pixels) of the taskbar edge snaps to the taskbar.
const SNAP_DISTANCE := 28

var state: State
## Returns the areas (viewport coordinates) receiving the mouse: the bottom bar, then the panel.
var hot_rects: Callable
var embedded := false
var dragging := false
## Where the bottom edge of the bottom bar is in the viewport, depending on whether the panel is above or below.
var flipped := false
## Tests can replace this function to fake the mouse. Returns [position, whether the left button is held].
var pointer: Callable = func() -> Array:
	return [DisplayServer.mouse_get_position(), DisplayServer.mouse_get_button_state() & MOUSE_BUTTON_MASK_LEFT != 0]
var _grab := Vector2i.ZERO
var _check_timer := 0.0
var _shape := PackedVector2Array()


func setup(new_state: State, rects: Callable) -> void:
	state = new_state
	hot_rects = rects
	embedded = Engine.is_embedded_in_editor() or DisplayServer.get_name() == "headless"
	if embedded:
		return
	get_window().title = Loc.t("GAME_TITLE")
	place()


func _scale() -> float:
	return float(state.settings.scale)


## Distance from the top of the window to the bottom of the bottom bar, in screen pixels.
func _foot() -> int:
	return roundi((STRIP_HEIGHT + BAR_HEIGHT if flipped else float(BASE_SIZE.y)) * _scale())


func place() -> void:
	if embedded or dragging:
		return
	var size := Vector2i((Vector2(BASE_SIZE) * _scale()).round())
	var foot := _docked_foot(size) if state.settings.docked else _floating_foot(size)
	# Not enough room above for the panel, so flip it below.
	var screen := _screen_at(foot + Vector2i(size.x / 2, -4))
	_set_flipped(foot.y - size.y < DisplayServer.screen_get_position(screen).y)
	var at := Vector2i(foot.x, foot.y - _foot())
	var window := get_window()
	if window.size != size:
		window.size = size
	if window.position != at:
		window.position = at


## Bottom-left corner of the game when on the taskbar.
func _docked_foot(size: Vector2i) -> Vector2i:
	var screen := int(state.settings.screen)
	if screen < 0 or screen >= DisplayServer.get_screen_count():
		screen = DisplayServer.get_primary_screen()
	var area := DisplayServer.screen_get_usable_rect(screen)
	var free := maxi(0, area.size.x - size.x)
	return Vector2i(area.position.x + roundi(free * clampf(float(state.settings.pos), 0.0, 1.0)), area.end.y)


## Bottom-left corner when floating freely, always keeping the whole battle strip on screen.
func _floating_foot(size: Vector2i) -> Vector2i:
	var foot := Vector2i(int(state.settings.x), int(state.settings.y))
	var screen := _screen_at(foot + Vector2i(size.x / 2, -4))
	var area := Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen))
	var height := roundi((STRIP_HEIGHT + BAR_HEIGHT) * _scale())
	return Vector2i(
		clampi(foot.x, area.position.x, maxi(area.position.x, area.end.x - size.x)),
		clampi(foot.y, area.position.y + height, area.end.y))


## The screen containing this point, or the nearest screen.
func _screen_at(point: Vector2i) -> int:
	var best := 0
	var best_distance := INF
	for screen in DisplayServer.get_screen_count():
		var from := DisplayServer.screen_get_position(screen)
		var to := from + DisplayServer.screen_get_size(screen) - Vector2i.ONE
		var distance := Vector2(point).distance_to(Vector2(point.clamp(from, to)))
		if distance < best_distance:
			best_distance = distance
			best = screen
	return best


func _set_flipped(value: bool) -> void:
	if flipped != value:
		flipped = value
		flipped_changed.emit(value)


func start_drag() -> void:
	if embedded or dragging:
		return
	dragging = true
	_grab = pointer.call()[0] - get_window().position


## Put the game back on the taskbar of the screen it is on.
func dock() -> void:
	state.settings.docked = true
	place()


func next_screen() -> void:
	var window := get_window()
	var current := _screen_at(window.position + Vector2i(window.size.x / 2, _foot() - 4))
	state.settings.screen = (current + 1) % DisplayServer.get_screen_count()
	dock()


func _process(delta: float) -> void:
	if embedded or state == null:
		return
	if dragging:
		_drag()
	_check_timer += delta
	if _check_timer > 2.0:
		# The taskbar may be resized or a screen unplugged.
		_check_timer = 0.0
		place()
	_update_shape()


## Move the window with the mouse ourselves instead of using Windows' drag mode,
## because that mode freezes the game while dragging.
func _drag() -> void:
	var now: Array = pointer.call()
	var window := get_window()
	var at: Vector2i = now[0] - _grab
	if window.position != at:
		window.position = at
	if not now[1]:
		dragging = false
		_drop(at)


func _drop(at: Vector2i) -> void:
	var foot := at + Vector2i(0, _foot())
	var size := get_window().size
	var screen := _screen_at(foot + Vector2i(size.x / 2, -4))
	var area := DisplayServer.screen_get_usable_rect(screen)
	state.settings.screen = screen
	state.settings.docked = absi(foot.y - area.end.y) <= SNAP_DISTANCE
	state.settings.x = foot.x
	state.settings.y = foot.y
	var free := maxi(1, area.size.x - size.x)
	state.settings.pos = clampf(float(foot.x - area.position.x) / free, 0.0, 1.0)
	place()
	state.changed.emit()
	state.save()


func _update_shape() -> void:
	var rects: Array[Rect2] = hot_rects.call()
	if not state.settings.collapsed:
		rects[0] = rects[0].merge(Rect2(0, rects[0].position.y - STRIP_HEIGHT, BASE_SIZE.x, STRIP_HEIGHT))
	var shape := outline(rects)
	for i in shape.size():
		shape[i] = (shape[i] * _scale()).round()
	if shape != _shape:
		_shape = shape
		get_window().mouse_passthrough_polygon = shape


## Merge the body (and the panel, if open) into a single polygon, joined by
## a zero-width path. The panel may be above or below the body.
static func outline(rects: Array[Rect2]) -> PackedVector2Array:
	var body := rects[0]
	var points := PackedVector2Array([body.position])
	var link := PackedVector2Array()
	var above := false
	if rects.size() > 1:
		var panel := rects[1]
		above = panel.position.y < body.position.y
		var near := panel.end.y if above else panel.position.y
		var far := panel.position.y if above else panel.end.y
		var edge := body.position.y if above else body.end.y
		link = PackedVector2Array([
			Vector2(panel.position.x, edge), Vector2(panel.position.x, near), Vector2(panel.position.x, far),
			Vector2(panel.end.x, far), Vector2(panel.end.x, near),
			Vector2(panel.position.x, near), Vector2(panel.position.x, edge),
		])
	if above:
		points.append_array(link)
	points.append_array([Vector2(body.end.x, body.position.y), body.end])
	if not above:
		points.append_array(link)
	points.append(Vector2(body.position.x, body.end.y))
	return points
