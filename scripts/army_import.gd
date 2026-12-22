class_name ArmyImport
extends RefCounted
## Turns a clone army tracker save into campaign armies.
##
## Accepts JSON shaped like the tracker's data:
##   { "troopers": {id: {name, num, rank, role, phase, unit}},
##     "units":    {id: {name, level, utype, phase, parent, vehicle}},
##     "vehicles": {id: {name, kind, num}} }
## Each collection may also be an array of objects with an "id" field,
## or a JSON string (as the tracker keeps it in localStorage: cat-troopers ...).
##
## Every unit that holds troopers becomes a squad. Squads are grouped into
## armies by their top-level unit. Troopers with no unit join "Reserves".


static func load_file(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return {"ok": false, "error": "Couldn't read %s" % path.get_file(), "armies": []}
	return parse(text)


static func parse(text: String) -> Dictionary:
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "That file isn't tracker JSON.", "armies": []}
	var troopers := _collection(data, "troopers")
	var units := _collection(data, "units")
	var vehicles := _collection(data, "vehicles")
	if troopers.is_empty():
		return {"ok": false, "error": "No troopers found in that file.", "armies": []}

	# Squad per unit that directly holds troopers.
	var squads := {}  # unit id -> squad
	for tid in troopers:
		var t: Dictionary = troopers[tid]
		if str(t.get("rank", "")).begins_with("jedi"):
			continue   # no Jedi in this game
		var uid := str(t.get("unit", ""))
		if not units.has(uid):
			uid = ""
		if not squads.has(uid):
			var u: Dictionary = units.get(uid, {})
			squads[uid] = {
				"name": str(u.get("name", "Reserves")),
				"phase": str(u.get("phase", "")),
				"vehicle": str(vehicles.get(str(u.get("vehicle", "")), {}).get("name", "")),
				"troopers": [],
			}
		squads[uid].troopers.append(_trooper(t, units.get(uid, {})))

	# Group squads into armies by their top-level unit.
	var armies := {}  # root unit id -> army
	for uid in squads:
		var root := _root(uid, units)
		if not armies.has(root):
			var name := str(units.get(root, {}).get("name", "Reserves"))
			armies[root] = {"name": name, "squads": []}
		armies[root].squads.append(squads[uid])

	var out := armies.values()
	for a in out:
		# Officers first inside each squad.
		for s in a.squads:
			s.troopers.sort_custom(func(x, y): return Ranks.order(x.rank) < Ranks.order(y.rank))
	out.sort_custom(func(x, y): return _count(x) > _count(y))
	return {"ok": true, "armies": out, "troopers": troopers.size()}


## Flat list of troopers from a tracker export, each tagged with its tracker id
## so the game knows which ones it has already shipped to your docks.
static func load_troopers(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return {"ok": false, "error": "Couldn't read %s" % path.get_file()}
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "That file isn't a tracker export."}
	var troopers := _collection(data, "troopers")
	var units := _collection(data, "units")
	if troopers.is_empty():
		return {"ok": false, "error": "No troopers found in that file."}
	var out := []
	for tid in troopers:
		var t: Dictionary = troopers[tid]
		if typeof(t.get("kia")) == TYPE_DICTIONARY:
			continue   # marked KIA in the tracker: he doesn't come back
		if str(t.get("rank", "")).begins_with("jedi"):
			continue   # no Jedi in this game
		var u: Dictionary = units.get(str(t.get("unit", "")), {})
		var row := _trooper(t, u)
		row.tracker_id = str(tid)
		row.unit_name = str(u.get("name", ""))
		row.unit_id = str(t.get("unit", ""))
		row.unit_level = str(u.get("level", "")).to_lower()
		row.unit_path = _path(str(t.get("unit", "")), units)
		var pic := str(t.get("pic", ""))
		if pic.begins_with("data:image/"):
			row.pic = pic
		out.append(row)
	# Officers first, then by name, so arrivals come in a sensible order.
	out.sort_custom(func(x, y): return Ranks.order(x.rank) < Ranks.order(y.rank) if x.rank != y.rank else x.name < y.name)
	return {"ok": true, "troopers": out, "units": units}


static func _trooper(t: Dictionary, unit: Dictionary) -> Dictionary:
	var name := str(t.get("name", "")).strip_edges()
	var num := str(t.get("num", "")).strip_edges()
	if name == "":
		name = num if num != "" else "Trooper"
	var phase := str(t.get("phase", ""))
	if phase == "":
		phase = str(unit.get("phase", ""))
	return {
		"name": name,
		"num": num,
		"rank": str(t.get("rank", "private")),
		"role": str(t.get("role", "")),
		"phase": phase,
	}


static func _root(uid: String, units: Dictionary) -> String:
	var seen := {}
	var cur := uid
	while units.has(cur) and not seen.has(cur):
		seen[cur] = true
		var parent := str(units[cur].get("parent", ""))
		if not units.has(parent):
			return cur
		cur = parent
	return cur


## Unit names from the top down ("327th Star Corps / Dawnbreaker / 1st Squad").
static func _path(uid: String, units: Dictionary) -> String:
	var names := []
	var seen := {}
	var cur := uid
	while units.has(cur) and not seen.has(cur):
		seen[cur] = true
		names.push_front(str(units[cur].get("name", "")))
		cur = str(units[cur].get("parent", ""))
	return " / ".join(names)


static func _count(a: Dictionary) -> int:
	var n := 0
	for s in a.squads:
		n += s.troopers.size()
	return n


## Reads one collection whatever shape it was saved in.
static func _collection(data: Dictionary, key: String) -> Dictionary:
	var v = data.get(key, data.get("cat-" + key, {}))
	if typeof(v) == TYPE_STRING:
		v = JSON.parse_string(v)
	var out := {}
	if typeof(v) == TYPE_DICTIONARY:
		for id in v:
			if typeof(v[id]) == TYPE_DICTIONARY:
				out[str(id)] = v[id]
	elif typeof(v) == TYPE_ARRAY:
		for i in v.size():
			if typeof(v[i]) == TYPE_DICTIONARY:
				out[str(v[i].get("id", i))] = v[i]
	return out
