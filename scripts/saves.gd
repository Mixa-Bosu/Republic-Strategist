class_name Saves
extends RefCounted
## Save slots (v0.48; Casper, Dec 21: "you can pause whenever you want and
## save and load, and there are also autosaves").
##
## Every slot is two files in user://saves/: <slot>.save (the campaign, from
## Game.save_data) and <slot>.meta (a small summary for the lists, so the
## Load page never has to read whole campaigns).
##
## Slots:
##   last      the campaign as you left it; written whenever something
##             changes (Game.queue_save). Continue picks the newest slot.
##   auto_1-3  autosaves: every few turns and at every story beat, the oldest
##             of the three is written over.
##   quick     F5 (F9 loads it).
##   save_<n>  your own saves, named, from the menu.

const DIR := "user://saves/"
const RESUME := "last"
const QUICK := "quick"
const AUTO_SLOTS := 3


static func _path(slot: String, ext: String) -> String:
	return DIR + slot + "." + ext


static func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		DirAccess.make_dir_recursive_absolute(DIR)


## Writes a campaign into a slot. name = what the lists show.
static func write(slot: String, data: Dictionary, name := "") -> bool:
	_ensure_dir()
	var f := FileAccess.open(_path(slot, "save"), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(var_to_str(data))
	f.close()
	var meta := {
		"slot": slot,
		"name": name if name != "" else _default_name(slot),
		"saved_at": Time.get_unix_time_from_system(),
		"turn": int(data.get("turn", 1)),
		"day": Game.day_text(float(data.get("clock", Game.EPOCH))),
		"chapter": chapter_text(data),
		"difficulty": String(data.get("difficulty", "warrior")),
		"tracker": bool(data.get("json_led", false)),
		"version": int(data.get("version", 0)),
	}
	# Keep a hand-given name when the same slot is written again.
	var old := read_meta(slot)
	if name == "" and not old.is_empty() and slot.begins_with("save_"):
		meta.name = old.get("name", meta.name)
	var m := FileAccess.open(_path(slot, "meta"), FileAccess.WRITE)
	if m:
		m.store_string(var_to_str(meta))
	return true


static func _default_name(slot: String) -> String:
	if slot == RESUME:
		return "Last played"
	if slot == QUICK:
		return "Quicksave"
	if slot.begins_with("auto_"):
		return "Autosave"
	return "Saved game"


## Where the story stands, for the lists.
static func chapter_text(data: Dictionary) -> String:
	if String(data.get("game_over", "")) != "":
		return "The war is over"
	var c := String(data.get("flags", {}).get("chapter_name", ""))
	if c != "":
		return c
	if not data.get("prologue", {}).is_empty():
		return "The opening"
	return "The war"


static func read(slot: String):
	var p := _path(slot, "save")
	if not FileAccess.file_exists(p):
		return null
	return str_to_var(FileAccess.get_file_as_string(p))


static func read_meta(slot: String) -> Dictionary:
	var p := _path(slot, "meta")
	if not FileAccess.file_exists(p):
		return {}
	var m = str_to_var(FileAccess.get_file_as_string(p))
	return m if typeof(m) == TYPE_DICTIONARY else {}


static func exists(slot: String) -> bool:
	return FileAccess.file_exists(_path(slot, "save"))


static func delete(slot: String) -> void:
	for ext in ["save", "meta"]:
		var p := _path(slot, ext)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Every slot with its summary, newest first. Saves from before v0.48 are
## listed too (they can't be loaded: `ok` false).
static func list() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(DIR):
		return out
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".save"):
			continue
		var slot := f.get_basename()
		var meta := read_meta(slot)
		if meta.is_empty():
			meta = {"slot": slot, "name": _default_name(slot), "saved_at": FileAccess.get_modified_time(_path(slot, "save")),
				"turn": 0, "day": "", "chapter": "", "version": 0}
		meta.slot = slot
		meta.ok = int(meta.get("version", 0)) >= Game.SAVE_VERSION
		out.append(meta)
	out.sort_custom(func(a, b): return float(a.saved_at) > float(b.saved_at))
	return out


## The newest save that can be loaded, or {}.
static func newest() -> Dictionary:
	for m in list():
		if m.ok:
			return m
	return {}


## An autosave (timed, or at a story beat): over the oldest of the three.
static func autosave(why := "") -> void:
	if Game.phase == "new" or Game.game_over != "":
		return
	var pick := "auto_1"
	var oldest := INF
	for i in AUTO_SLOTS:
		var slot := "auto_%d" % (i + 1)
		var m := read_meta(slot)
		if m.is_empty():
			pick = slot
			break
		if float(m.saved_at) < oldest:
			oldest = float(m.saved_at)
			pick = slot
	write(pick, Game.save_data(), "Autosave" + (" · " + why if why != "" else ""))


## A new named save of your own.
static func save_new(name: String) -> String:
	var n := 1
	while exists("save_%d" % n):
		n += 1
	var slot := "save_%d" % n
	write(slot, Game.save_data(), name)
	return slot


## When a slot was written, in your own time zone ("21 Dec 14:05").
static func when_text(unix: float) -> String:
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	var d := Time.get_datetime_dict_from_unix_time(int(unix) + bias * 60)
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%d %s %02d:%02d" % [d.day, months[int(d.month) - 1], d.hour, d.minute]
