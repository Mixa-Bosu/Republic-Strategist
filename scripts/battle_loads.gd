class_name BattleLoads
extends RefCounted
## What a ground battle reads off the disk, read ahead of time (v0.104.5).
## Casper: "Lots of stuttering before the troops land, remember you can use
## the idle time at the end of the gunship animation when its floating in the
## sky at the side view near the end to load things to make it smoother."
##
## A battle's field, rocks, props, droids and aircraft are some three hundred
## files, and reading them was one frozen frame of two or three seconds as
## the ride ended. They are read in the background while the ride plays
## instead (LaatLoader calls ahead() and tick()), a couple at a time, and
## held here until the battle has been built from them.
##
## Which files a world needs is written down nowhere: the builders pick them
## as they go. So the game listens to what a battle reads while it is built
## and landed (Listener, a loader that loads nothing) and keeps the list for
## that world in user://battle_loads/. data/battle_loads.json is the list a
## fresh install starts from, made the same way (ztest/loads_bake.gd): "all"
## is what every world's battle reads, and each world has the rest of its own.
## A world in neither is read as before, once, and known from then on.

const BAKED := "res://data/battle_loads.json"
const LEARNED := "user://battle_loads/%s.json"
const BY_ITSELF := ["landing"]      ## ... but a fight with a map of its own reads only its own (the top floor of Prism Court)
const PART := "part_"          ## ... and so does a part you play yourself: part_soi_sneak (VetPart)
const AT_ONCE := 2            ## files being read at one time
const ALL_AT_ONCE := 6        ## ... while the screen is black (whole())
const A_FRAME := 24           ## files looked at in one frame, at the most
const MOST := 1200            ## files remembered for one world

static var _baked := {}
static var _baked_read := false
static var _world := ""
static var _known := {}       # the list for _world when its ride began: path -> true
static var _queue: Array = [] # still to ask for
static var _asked: Array = [] # asked for, not in yet
static var _kept: Array = []  # in: held until the battle is built
static var _listener: Listener


## A loader that is asked about every file the game reads and takes none of
## them: it only notes the names. (A file that is in memory already is not
## read, so it is not heard of either.)
class Listener extends ResourceFormatLoader:
	var heard: PackedStringArray = []
	var _lock := Mutex.new()

	func _recognize_path(path: String, _type: StringName) -> bool:
		if not path.begins_with("res://.godot/"):
			_lock.lock()
			heard.append(path)
			_lock.unlock()
		return false

	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray()

	func _handles_type(_type: StringName) -> bool:
		return false

	func take() -> PackedStringArray:
		_lock.lock()
		var out := heard
		heard = PackedStringArray()
		_lock.unlock()
		return out


## The files a battle on `world` is known to read, in the order it reads them.
static func listed(world: String) -> Array:
	if not _baked_read:
		_baked_read = true
		_baked = _read(BAKED)
	var out := {}
	if not world in BY_ITSELF and not world.begins_with(PART):
		for p in _baked.get("all", []):
			out[String(p)] = true
	for p in _baked.get(world, []):
		out[String(p)] = true
	for p in _read(_file(world)).get("files", []):
		out[String(p)] = true
	if Operation.live.get("kind", "") == "city":
		for p in CityView.files(world):
			out[String(p)] = true
	return out.keys()


## Start reading the files of a battle on `world` behind whatever is playing.
## tick() does the reading, a frame at a time.
static func ahead(world: String) -> void:
	learn()
	drop()
	_world = world
	_known = {}
	_queue = listed(world)
	# (The list knows the sky of other days: tonight's may be another.)
	var sky := MapLook.sky_of(world) if not world in BY_ITSELF else ""
	if sky != "" and not _queue.has(sky):
		_queue.push_front(sky)
	for p in _queue:
		_known[p] = true


## How many files are still to come.
static func left() -> int:
	return _queue.size() + _asked.size()


## A frame of it: take in what has been read, ask for the next.
static func tick() -> void:
	var i := 0
	while i < _asked.size():
		var p: String = _asked[i]
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			i += 1
			continue
		if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_FAILED:
			var r := ResourceLoader.load_threaded_get(p)
			if r != null:
				_kept.append(r)
		_asked.remove_at(i)
	var looked := 0
	while _asked.size() < AT_ONCE and not _queue.is_empty() and looked < A_FRAME:
		var p: String = _queue.pop_front()
		looked += 1
		if ResourceLoader.has_cached(p):
			_kept.append(load(p))      # (in memory already: held, so it stays there)
		elif ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_asked.append(p)


## A whole list at once, while the screen is black and nothing else goes on.
## Await it, and hold on to what it gives you for as long as it's wanted.
static func whole(list: String, tree: SceneTree) -> Array:
	var queue := listed(list)
	var asked: Array = []
	var got: Array = []
	while not (queue.is_empty() and asked.is_empty()):
		for p: String in asked.duplicate():
			if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				got.append(ResourceLoader.load_threaded_get(p))
				asked.erase(p)
		while asked.size() < ALL_AT_ONCE and not queue.is_empty():
			var p: String = queue.pop_front()
			if ResourceLoader.has_cached(p):
				got.append(load(p))
			elif ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
				asked.append(p)
		if not asked.is_empty():
			await tree.process_frame
	return got


## The battle is being built now: what is not read yet, it reads itself.
static func stop() -> void:
	_queue = []


## Listen to what is read from here on (the battle being built, its landing).
static func listen() -> void:
	if _listener == null:
		_listener = Listener.new()
		ResourceLoader.add_resource_format_loader(_listener, true)


## Stop listening, and remember what this world's battle read that was not on
## its list.
static func learn() -> void:
	if _listener == null:
		return
	ResourceLoader.remove_resource_format_loader(_listener)
	var heard := _listener.take()
	_listener = null
	if _world == "":
		return
	var fresh: Array = []
	var had := {}
	for p in heard:
		if not _known.has(p) and not had.has(p) and ResourceLoader.exists(p):
			had[p] = true
			fresh.append(p)
	if fresh.is_empty():
		return
	var path := _file(_world)
	var files: Array = _read(path).get("files", [])
	for p in fresh:
		if not files.has(p):
			files.append(p)
		_known[p] = true
	if files.size() > MOST:
		files = files.slice(files.size() - MOST)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"files": files}))


## Let go of what was read ahead: the battle holds what it took.
static func drop() -> void:
	stop()
	for p in _asked:
		ResourceLoader.load_threaded_get(p)      # (waits for one still being read)
	_asked = []
	_kept = []


static func _file(world: String) -> String:
	return LEARNED % world.to_lower().validate_filename()


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}
