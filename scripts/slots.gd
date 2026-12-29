extends RefCounted
## The main menu's three save slots, and the settings shared by all slots (language, volume, size, window position).

const State := preload("res://scripts/state.gd")
const COUNT := 3
## Settings that belong to the machine rather than to a run, kept when switching slots.
const SHARED: Array[String] = ["lang", "music", "battle_music", "sfx", "scale", "docked", "screen", "pos", "x", "y"]

## Name of the save folder used by old versions, located next to the current folder.
const OLD_FOLDER := "Lối Đom Đóm"

## Folder holding the save files. Tests point it elsewhere to avoid touching the real files.
static var folder := "user://"


## Slot 1 reuses the save file from before the menu existed, so old progress is already there.
static func path(slot: int) -> String:
	return folder.path_join("save.json" if slot == 1 else "save_slot%d.json" % slot)


## The first time a version using the new folder runs, copy the save files from the old folder. The old folder is
## left as is as a backup.
static func adopt_old() -> void:
	adopt(OS.get_user_data_dir().get_base_dir().path_join(OLD_FOLDER), folder)


## Returns the number of files copied. If the destination has ever had a save, even a just-deleted slot, it is left alone.
static func adopt(from: String, to: String) -> int:
	var files: Array[String] = ["menu.json"]
	for slot in range(1, COUNT + 1):
		files.append(path(slot).get_file())
	for file in files:
		if FileAccess.file_exists(to.path_join(file)) or FileAccess.file_exists(to.path_join(file + ".deleted")):
			return 0
	var copied: Array[String] = []
	for file in files:
		if not FileAccess.file_exists(from.path_join(file)):
			continue
		copied.append(file)
		var error := DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
		if error != OK:
			# If copying fails midway, discard everything so the next launch copies again from the start.
			push_warning("Không chép được file lưu cũ %s: %s" % [file, error_string(error)])
			for done in copied:
				DirAccess.remove_absolute(to.path_join(done))
			return 0
	return copied.size()


## Read a slot without changing anything on disk: {} is an empty slot, {broken} is a corrupted file,
## otherwise {time, state} where state already includes the rewards for the time away.
static func read(slot: int) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var data := _parse(path(slot))
	if not data.get("heroes") is Array:
		return {"broken": true}
	var state := State.new()
	state.save_path = path(slot)
	state.load_game()
	# For viewing only; must never overwrite the save file.
	state.save_path = ""
	return {"time": float(data.get("time", 0.0)), "state": state}


static func read_all() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in range(1, COUNT + 1):
		result.append(read(slot))
	return result


## Most recently played slot in the result of read_all, 0 if there is none.
static func latest(slots: Array[Dictionary]) -> int:
	var best := 0
	for i in slots.size():
		if slots[i].has("state") and (best == 0 or slots[i].time > slots[best - 1].time):
			best = i + 1
	return best


## Delete a slot. The old file is renamed to .deleted so it can still be recovered after a mistake.
static func erase(slot: int) -> bool:
	return DirAccess.rename_absolute(path(slot), path(slot) + ".deleted") == OK


static func save_shared(settings: Dictionary) -> void:
	var file := FileAccess.open(_shared_path(), FileAccess.WRITE)
	if file == null:
		push_warning("Không ghi được cài đặt chung: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(pick_shared(settings)))


## Copy the saved shared settings into settings; unknown values or wrong types are ignored.
static func load_shared(settings: Dictionary) -> void:
	if not FileAccess.file_exists(_shared_path()):
		return
	var data := _parse(_shared_path())
	for key in SHARED:
		var value: Variant = data.get(key)
		if typeof(value) == typeof(settings[key]):
			settings[key] = value
		elif value is float and settings[key] is int:
			settings[key] = int(value)


static func pick_shared(settings: Dictionary) -> Dictionary:
	var result := {}
	for key in SHARED:
		result[key] = settings[key]
	return result


static func _shared_path() -> String:
	return folder.path_join("menu.json")


static func _parse(file: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	return json.data
