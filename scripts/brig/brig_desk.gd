class_name BrigDesk
extends RefCounted
## You in the brig. From the platform every console opens and shuts its cell; at
## a cell with somebody in it you decide what becomes of him; the evidence boxes
## hold the droid admirals' memory cores; and at the door in the hangar you put a
## detachment on guard (BrigPost). BrigRoom is the room, BrigCells what the cells
## do, Brig the rules.
##
## The command room asks what you're looking at (`aim`, `tag`), calls `use` on E
## and runs `tick`. The door only opens once there is a guard, or somebody in
## there.

const EVERY := 0.5              # seconds between two looks at who sits in there
const DESK_REACH := 2.2
const CELL_REACH := 2.7
const BUMP := 0.40              # this near a shut shield it feels you

var room: Node3D
var info: Dictionary
var cells: BrigCells
var post: BrigPost
var console: BrigBoard          # yours, by the platform's steps
var _back := false              # when that's shut the console is up again
var walked: BrigWalk            # somebody on his way out of there
var home := []                  # guards who took somebody away and go back to their posts: [who, in how many seconds]
var tour: BrigTour              # one of them shows you round
var _asked := ""                # and he's about to
var _line := []                 # and those who go next (BrigCells.fill)
var _wait := 0.0
var _in := false
var _late: Array = []           # cells that shut once you're out of them
var _buzz := 0.0
var _ask := 0.0
var _lent: Array = []


func _init(r: Node3D) -> void:
	room = r
	info = room._decks.get("hangar", {})
	if not info.has("brig"):
		return
	cells = BrigCells.new(info.brig_cells, info.boxes)


func _base() -> Vector3:
	return (info.root as Node3D).position


func _down() -> bool:
	return cells != null and room._deck == "hangar"


## Are you in there?
func here() -> bool:
	return _down() and room.walking and BrigRoom.has(room._walk.pos)


## Does its door open for you?
static func opens() -> bool:
	return Brig.lent() or not Brig.squad().is_empty() or not Brig.held().is_empty() or not Brig.cores().is_empty()


# ---------------------------------------------------------------- as time goes by

func tick(delta: float) -> void:
	if walked != null and not walked.tick(delta):
		walked = null
	_send_home(delta)
	if tour != null and not tour.tick(delta):
		tour = null
	if not _down():
		return
	if _asked != "" and not room._ui_busy():
		if shows_round(_asked):
			tour = BrigTour.begin(self, room._roam.men[_asked])
		_asked = ""
	_wait -= delta
	if _wait <= 0.0:
		refresh()
	var now := here()
	if _in and not now:
		cells.shut(false)       # (nobody leaves them open behind him)
	elif now and not _in and room._walk.pos.z < _base().z + BrigRoom.Z0 + 1.0:
		Sfx.play("brig_scan", -4.0, 0.0)
	_in = now
	if not (info.brig as Node3D).visible:
		return
	cells.tick(delta, _near)
	for i in _late.duplicate():
		if not _inside(i):
			_late.erase(i)
			cells.open(i, false)
	_ask -= delta
	if now and _ask <= 0.0:
		_ask = 0.3
		_makes_way()
	_buzz -= delta
	if now and _buzz <= 0.0 and Vector2(room._walk.vel.x, room._walk.vel.z).length() > 0.2:
		_bump()


## Whoever took a prisoner away goes back on duty.
func _send_home(delta: float) -> void:
	for e in home.duplicate():
		var m: CrewWalk.Man = e[0]
		if m.rig == null or m.busy or not room._roam.on:
			home.erase(e)
		elif m.doing == CrewWalk.STAY and not m.held:
			e[1] -= delta
			if e[1] <= 0.0:
				home.erase(e)
				# (one of the crew who has the watch has his own post elsewhere: he stays in here)
				var to: Dictionary = m.post
				if m.life.has("duty") and not to.has("guard"):
					to = room._roam.free_near(m, "brig", m.rig.position, 0.0)
				if not to.is_empty() and m.place != to:
					room._roam.go(m, to)


## Is he the one who can show you round, and are you both in there?
func shows_round(id: String) -> bool:
	if not here() or tour != null or walked != null or not BrigTour.open():
		return false
	var m: CrewWalk.Man = room._roam.men.get(id)
	return m != null and not m.busy and id == BrigTour.guide(_inside_it)


func _inside_it(id: String) -> bool:
	var m: CrewWalk.Man = room._roam.men.get(id)
	return m != null and m.rig != null and m.deck == "hangar" and BrigRoom.has(m.rig.position - _base())


## You've asked him to: as soon as your talk with him is over.
func lead_round(id: String) -> void:
	_asked = id


## E on him while he does it, or F: the next stop, or enough of it.
func go_on(enough := false) -> void:
	Sfx.play("ui_click")
	if enough:
		tour.stop()
		tour = null
	elif not tour.on():
		tour = null


## Is he doing it now?
func guides(id: String) -> bool:
	return tour != null and tour.him.id == id


## Shut that cell: at once, or as soon as you've left it.
func close(i: int) -> void:
	if not _inside(i):
		cells.open(i, false)
	elif not i in _late:
		_late.append(i)


## Do you stand in it, or in its doorway?
func _inside(i: int) -> bool:
	var l: Vector3 = (cells.rows[i].x as Transform3D).affine_inverse() * (room._walk.pos - _base())
	return here() and l.z > -0.45 and l.z < 3.2 and absf(l.x) < 1.5


## Is anybody on his feet that near to a spot of the hangar's?
func _near(at: Vector3, reach: float) -> bool:
	var p := Vector2(at.x + _base().x, at.z + _base().z)
	if here() and Vector2(room._walk.pos.x, room._walk.pos.z).distance_to(p) < reach:
		return true
	if walked != null and walked.near(p, reach):
		return true
	return (room._roam.men as Dictionary).values().any(func(m) -> bool:
		return m.rig != null and m.deck == "hangar" and m.doing in [CrewWalk.WALK, CrewWalk.RUN] and m.pos().distance_to(p) < reach)


## On the platform?
func _up() -> bool:
	var p: Vector3 = room._walk.pos - _base()
	return p.y > BrigRoom.HIGH - 0.02


## Their commander makes way for you up there: off the middle as you come up, and
## to the other side when you turn to the console he stands at.
func _makes_way() -> void:
	var at: Vector3 = room._walk.pos - _base()
	if Vector2(at.x - BrigRoom.MID.x, at.z - BrigRoom.MID.z).length() > BrigRoom.DECK_R + 0.8:
		return
	for m in (room._roam.men as Dictionary).values():
		if m.rig == null or m.doing != CrewWalk.STAY or m.held or m.busy or not m.place.has("guard") or m.rig.position.y < _base().y + BrigRoom.HIGH - 0.05:
			continue
		var his := (m.rig.position as Vector3) - (room._walk.pos as Vector3)
		var faces: Vector3 = room._walk.forward()
		var side := Vector2(his.x, his.z)
		if m.place != m.post and (not _up() or side.normalized().dot(Vector2(faces.x, faces.z)) < 0.75 or room._look_at == String(m.id)):
			continue
		var best := {}
		var least := INF
		for s in info.brig_stops:
			if s.kind != "console" or (s.at as Vector3).distance_to(m.rig.position) < 0.3 or room._roam.somebodys(s, m):
				continue
			var d := (s.at as Vector3) - (room._walk.pos as Vector3)
			var k := Vector2(d.x, d.z).normalized().dot(Vector2(faces.x, faces.z))
			if k < least:
				least = k
				best = s
		if not best.is_empty():
			room._roam.go(m, best)


## You've walked into a shut one: it ripples there.
func _bump() -> void:
	for i in cells.rows.size():
		if cells.wide[i]:
			continue
		var l: Vector3 = (cells.rows[i].x as Transform3D).affine_inverse() * (room._walk.pos - _base())
		if absf(l.z + 0.05) < BUMP and absf(l.x) < BrigKit.OW / 2.0:
			_buzz = 0.8
			cells.touch(i, _base() + (cells.rows[i].x as Transform3D) * Vector3(l.x, 1.25, 0))
			Sfx.play_near("cell_touch", cells.rows[i].shield, -4.0, 1.5, 8.0)


## Who sits where, the lamps and the board at the door, and whether it opens. At
## once, so that everything is there before you see it.
func refresh() -> void:
	_wait = EVERY
	if cells == null:
		return
	var held := Brig.held()
	var gone := cells.fill(held)
	if here():
		_line.append_array(gone)
		for g in gone:
			cells.leave(g.i, true)
	else:
		_line.append_array(gone)
		_send_off()
	if walked == null and not _line.is_empty():
		walked = BrigWalk.begin(self, _line.pop_front())
	var cores: Array = info.brig_cores
	var there := Brig.cores().size()
	for i in cores.size():
		(cores[i] as Node3D).visible = i < there
	for id in info.brig_fits:
		(info.brig_fits[id] as Node3D).visible = Brig.has(id)
	board(info)
	var box: Array = info.brig_door.box
	var wide := opens() or here()
	if wide == (box in info.boxes):
		if wide:
			(info.boxes as Array).erase(box)
		else:
			(info.boxes as Array).append(box)
	info.brig_door.shut = not wide
	_stand_ins()


## The lamps and the board beside its door.
static func board(info: Dictionary) -> void:
	var n := Brig.watch()
	var held := Brig.held().size()
	var front: Dictionary = info.brig_front
	(front.police as Label3D).text = "%d / %d" % [n, Brig.LEAST] if n < Brig.LEAST else str(n)
	(front.police as Label3D).modulate = Color(0.62, 0.84, 1.0) if n >= Brig.LEAST else BrigKit.AMBER.lightened(0.2)
	(front.cells as Label3D).text = "%d / %d" % [held, Brig.CELLS]
	var lamp: Color = BrigKit.HOT if held > 0 else (BrigKit.OPEN if n >= Brig.LEAST else BrigKit.IDLE)
	(front.tint as ShaderMaterial).set_shader_parameter("tint", lamp)
	(front.tint as ShaderMaterial).set_shader_parameter("power", 1.3 if n >= Brig.LEAST or held > 0 else 0.45)


## Those who still wait for their guards are gone, unseen.
func _send_off() -> void:
	for g in _line:
		(g.rig as Node3D).queue_free()
		cells.leave(g.i, false)
	_line = []


## With no police of your own at all, two of the Coruscant Guard have the watch.
func _stand_ins() -> void:
	var want := Brig.lent()
	if want == not _lent.is_empty():
		return
	for r in _lent:
		(r as Node3D).queue_free()
	_lent = []
	if not want:
		return
	# (one policeman of yours on duty has the first post)
	var first := 1 if Brig.squad().is_empty() else 3
	for k in [first, first + 1]:
		var s: Dictionary = info.brig_stops[k]
		var rig := BrigFolk.coruscant(info.brig, k)
		rig.position = (s.at as Vector3) - _base()
		rig.look_at_from_position(rig.position, (s.face as Vector3) - _base(), Vector3.UP, true)
		RoomDressing._set_layer.call_deferred(rig, BrigRoom.LAYER)
		_lent.append(rig)


## While the ship gets ready (RoomWarm): somebody in there, every shield as it is
## with somebody behind it.
func warm(on: bool) -> void:
	if cells != null:
		cells.warm(on)


## You were away for a while, and the crew are all somewhere else (CrewWalk.scatter):
## whoever was being taken away has gone.
func scattered() -> void:
	_asked = ""
	if tour != null:
		tour.stop()
		tour = null
	if walked != null:
		walked.stop()
		walked = null
	_send_off()
	home = []


## Another campaign, or you're somewhere else at once.
func clear() -> void:
	scattered()
	_late = []
	if cells != null:
		cells.shut()
	_back = false
	for p in [post, console]:
		if p != null and is_instance_valid(p):
			p.close()


## Where those stand who aren't of the crew, for you to walk round: the two who
## stand in, a man in an open cell, and one on his way out.
func bodies() -> Array:
	var some := _lent.duplicate()
	if cells != null:
		for i in cells.rows.size():
			if cells.wide[i] and cells.folk[i] != null:
				some.append(cells.folk[i])
	if walked != null and is_instance_valid(walked.rig):
		some.append(walked.rig)
	return some.map(func(r: Node3D): return Vector2(r.global_position.x, r.global_position.z))


## Is its panel up? Then the mouse is for that.
func busy() -> bool:
	return post != null and is_instance_valid(post) and post.visible or console != null and is_instance_valid(console) and console.visible


# ---------------------------------------------------------------- what you look at

func aim(o: Vector3, d: Vector3, best: float, was: String) -> String:
	if not _down():
		return ""
	if was != "":
		# (up there with their commander: down at the console, or at him)
		if not (here() and _up() and d.y < -0.3 and room._crew.has(was)):
			return ""
		best = DESK_REACH
	var from := o - _base()
	var out := ""
	if not here():
		# The board by the door, or the door itself while it's shut to you.
		var at := Vector3(BrigRoom.DOOR_X, 0, ShipDecks.HG_BACK - 0.3)
		var t := HubWalk.ray_cylinder(from, d, at + Vector3(-1.76, 1.0, -0.2), 0.42, 1.4)
		if t < 0.0 and bool(info.brig_door.get("shut", true)):
			t = HubWalk.ray_cylinder(from, d, at + Vector3(0, 0, 0.35), 0.9, 2.7)
		return "brig_post" if t >= 0.0 and t < minf(best, 3.0) else ""
	var me := Vector2(from.x - BrigRoom.MID.x, from.z - BrigRoom.MID.z)
	if me.length() < BrigRoom.INSIDE + 0.25:
		for r in cells.rows:
			var t := HubWalk.ray_cylinder(from, d, (r.desk as Vector3) - Vector3(0, 0.62, 0), 0.36, 1.27)
			if t >= 0.0 and t < minf(best, DESK_REACH):
				best = t
				out = "brig_desk:%d" % (int(r.n) - 1)
		return out
	var tc := HubWalk.ray_cylinder(from, d, BrigRoom.command().origin, 0.46, 1.62)
	if tc >= 0.0 and tc < minf(best, CELL_REACH):
		best = tc
		out = "brig_board"
	for i in cells.rows.size():
		if (cells.who[i] as Dictionary).is_empty():
			continue
		var x := (cells.rows[i].x as Transform3D).affine_inverse()
		var a := x * from
		var b := x.basis * d
		if b.z < 0.05:
			continue
		var t := (BrigRoom.STAND * float(cells.wide[i]) - a.z) / b.z       # (at his shield, or at him)
		var hit := a + b * t
		if t >= 0.0 and t < minf(best, CELL_REACH) and absf(hit.x) < BrigKit.OW / 2.0 and hit.y > 0.0 and hit.y < BrigKit.OH:
			best = t
			out = "brig_cell:%d" % i
	if not Brig.cores().is_empty():
		var at := (info.brig_cores[0] as Node3D).position + Vector3(0, -0.4, 0.3)
		var t := HubWalk.ray_cylinder(from, d, at - Vector3(0, 0.8, 0), 0.6, 1.7)
		if t >= 0.0 and t < minf(best, CELL_REACH):
			out = "brig_cores"
	return out


func tag(what: String) -> Dictionary:
	var out := {"id": what, "lift": 26.0}
	if what == "brig_post":
		out.merge({"at": _base() + Vector3(BrigRoom.DOOR_X - (0.0 if bool(info.brig_door.get("shut", true)) else 1.76), 2.55, ShipDecks.HG_BACK - 0.5), "title": "Brig",
			"sub": Brig.counted(), "amber": Brig.wanted()})
		if Brig.lent():
			out.sub = "On guard: Coruscant Guard"
		elif Game.phase == "campaign" and not Prologue.active() and Handbooks.known("mp"):
			out["keys"] = [["E", "Detachment on guard"]]
		elif Game.phase == "campaign" and not Prologue.active():
			out.sub = "Military Police: locked"
		return out
	if what == "brig_cores":
		out.merge({"at": _base() + (info.brig_cores[0] as Node3D).position + Vector3(0, 0.45, 0.3), "title": "Evidence",
			"sub": "Memory cores: %d" % Brig.cores().size(), "keys": [["E", "Decide"]]})
		return out
	if what == "brig_board":
		out.merge({"at": _base() + BrigRoom.command() * Vector3(0, 1.62, 0.2), "title": "Your console", "sub": "Guard, cells, upgrades", "keys": [["E", "Use"]]})
		return out
	var i := int(what.get_slice(":", 1))
	var who: Dictionary = cells.who[i]
	var r: Dictionary = cells.rows[i]
	if what.begins_with("brig_desk:"):
		out.merge({"at": _base() + (r.desk as Vector3) + Vector3(0, 0.42, 0), "title": "Cell %d" % r.n, "sub": String(who.get("name", "Empty"))})
		if i in cells.leaves:
			out.sub = "Handed over"
		elif _locked(i):
			out.sub = Brig.problem()
		else:
			out["keys"] = [["E", "Shut" if cells.wide[i] else "Open"]]
		return out
	out.merge({"at": _base() + (r.x as Transform3D) * Vector3(0, 2.12, 0.1), "title": String(who.name), "sub": "Cell %d: %s" % [r.n, who.who]})
	var todo := decides(who)
	if todo != "":
		out["keys"] = [["E", todo]]
		out["amber"] = who.kind == "general"
	return out


## With fewer than two police on their feet nobody opens a cell with somebody in it.
func _locked(i: int) -> bool:
	return not (cells.who[i] as Dictionary).is_empty() and not Brig.working()


## What there is to do at his cell, "" = nothing.
static func decides(who: Dictionary) -> String:
	if who.kind == "admiral":
		return "Decide"
	return "Question him" if who.kind == "general" and Cold.step() == "brig" else ""


func use(what: String) -> void:
	if what == "brig_post":
		if Brig.lent() or Game.phase != "campaign" or Prologue.active() or not Handbooks.known("mp"):
			Sfx.play("ui_refused")
			return
		_open_post()
		return
	if what == "brig_board":
		_open_board()
		return
	if what == "brig_cores":
		room.brig_requested.emit(String(Brig.cores()[0]))
		return
	var i := int(what.get_slice(":", 1))
	var who: Dictionary = cells.who[i]
	if what.begins_with("brig_desk:"):
		if i in cells.leaves or _locked(i):
			Sfx.play("ui_refused")
			return
		Sfx.play_near("cell_key", cells.rows[i].screen, 0.0, 1.0, 6.0)
		_late.erase(i)
		cells.open(i, not cells.wide[i])
	elif decides(who) == "Decide":
		room.brig_requested.emit(String(who.id))
	elif decides(who) != "":
		room.cold_requested.emit("cold_brig")


# ---------------------------------------------------------------- the panels

func _open_post() -> void:
	if post == null or not is_instance_valid(post):
		post = BrigPost.new()
		room._hud.get_parent().add_child(post)
		Sfx.screen(post)
		post.changed.connect(refresh)
		post.teams_requested.connect(func():
			console_shut()
			room.army_requested.emit())
		post.done.connect(func():
			if _back:
				_back = false
				_open_board())
	post.open()


func _open_board() -> void:
	if Game.phase != "campaign" or Prologue.active():
		Sfx.play("ui_refused")
		return
	if console == null or not is_instance_valid(console):
		console = BrigBoard.new()
		room._hud.get_parent().add_child(console)
		Sfx.screen(console)
		console.changed.connect(refresh)
		console.guard_wanted.connect(func():
			if not Handbooks.known("mp"):
				Sfx.play("ui_refused")
				return
			console.close()
			_back = true
			_open_post())
		console.prisoner_wanted.connect(func(id: String):
			if id == "renn":
				room.cold_requested.emit("cold_brig")
			elif id != "core":
				room.brig_requested.emit(id)
			elif not Brig.cores().is_empty():
				room.brig_requested.emit(String(Brig.cores()[0])))
	console.open()


func console_shut() -> void:
	_back = false
	if console != null and is_instance_valid(console):
		console.close()


## You're off somewhere else: neither stays open behind you.
func panels_shut() -> void:
	console_shut()
	if post != null and is_instance_valid(post) and post.visible:
		post.close()
