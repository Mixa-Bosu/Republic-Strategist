class_name Catwalk
extends RefCounted
## You, on foot, up on the hangar's starboard catwalk (Casper, Dec 29): the
## ladder up and down, the walkway to your fighter, and the workshop's
## terminal on the balcony. command_room.gd asks it what you look at, what
## hangs there as a tag, and what E does; FlightDeck is what it is made of.
##
## Ids for command_room's _look_at: "cat:ladder", "cat:fighter", "cat:shop".


var room: Node3D
var up := false                ## you are on the catwalk
var going := 0                 ## 1 up, -1 down, 0 not on the ladder
var own: OwnClimb              ## and it is your own gloves on the rungs


func _init(r: Node3D) -> void:
	room = r
	own = OwnClimb.new(r)


func _y() -> float:
	return float(room._decks.hangar.y)


func _at(p: Vector3) -> Vector3:
	return p + Vector3.UP * _y()


# ================================================================ the ladder

func climb(way: int) -> void:
	going = way
	room._walk.vel = Vector3.ZERO
	room._lifting = true
	own.on_step = func(_p: Vector3) -> void: Sfx.play("step_deck", -8.0, 0.1, 1.3)
	own.start(way, room._walk, _at(FlightDeck.LADDER))


## Every frame while you are on it (OwnClimb has your eyes).
func tick(delta: float) -> void:
	if going == 0 or own.tick(delta, room._walk):
		return
	var way := going
	going = 0
	room._walk.pos = _at(Vector3(FlightDeck.LADDER.x + (0.78 if way > 0 else -0.72), FlightDeck.FLOOR if way > 0 else 0.0, FlightDeck.LADDER.z))
	room._lifting = false
	set_up(way > 0)
	Sfx.play("step_deck", 0.0, 0.05)


## Onto the catwalk's floor plan, or back to the deck's.
func set_up(yes: bool) -> void:
	up = yes
	var w: HubWalk = room._walk
	var h: Dictionary = room._decks.hangar
	if yes:
		var r := FlightDeck.rails()
		w.walls = r[0]
		w.boxes = r[1]
		var y := _y()
		w.floor_at = func(p: Vector2) -> float: return y + FlightDeck.floor_at(p)
	else:
		w.walls = h.walls
		w.boxes = h.boxes
		var y := _y()
		w.floor_at = func(_p: Vector2) -> float: return y
	room._walk_obstacles()


## You, all at once, up there by your ship (home from a flight).
func put() -> void:
	set_up(true)
	var w: HubWalk = room._walk
	w.pos = _at(FlightHome.MEET_YOU)
	w.yaw = deg_to_rad(58.0)
	w.pitch = -0.12
	w.vel = Vector3.ZERO


# ================================================================ what you look at

## [id, how far], or [] when there's nothing nearer than `best`.
func aim(o: Vector3, d: Vector3, best: float) -> Array:
	var out := []
	var spots := []
	if up:
		spots.append(["cat:ladder", Vector3(FlightDeck.LADDER.x + 0.1, FlightDeck.FLOOR - 0.3, FlightDeck.LADDER.z), 0.42, 1.5])
		spots.append(["cat:shop", FlightDeck.DESK, 0.62, 1.7])
		if Wings.yours():
			for b: Vector3 in FlightDeck.BERTHS:
				spots.append(["cat:fighter", Vector3(FlightDeck.SPUR_OUT - 0.5, FlightDeck.FLOOR - 0.6, b.z + 1.0), 1.25, 2.6])
	else:
		spots.append(["cat:ladder", Vector3(FlightDeck.LADDER.x, 0, FlightDeck.LADDER.z), 0.5, 3.0])
	for s in spots:
		var t := HubWalk.ray_cylinder(o, d, _at(s[1]), s[2], s[3])
		if t >= 0.0 and t < best:
			best = t
			out = [s[0], t]
	return out


func tag(look_at: String) -> Dictionary:
	match look_at:
		"cat:ladder":
			var why := Wings.wants() if not Wings.offered() else "Sgt. Hunker"
			return {"id": "ladder", "at": _at(Vector3(FlightDeck.LADDER.x, FlightDeck.FLOOR + 0.9 if up else 1.75, FlightDeck.LADDER.z)), "lift": 24.0,
				"title": "Ladder", "sub": "" if up else (why if why != "" else ("Fighters" if Wings.yours() else "Catwalk")), "amber": why != "" and not up, "keys": [["E", "Climb down" if up else ("Meet Hunker" if Wings.offered() else "Climb up")]]}
		"cat:shop":
			var out := {"id": "shop", "at": _at(FlightDeck.DESK + Vector3(0, 1.72, 0)), "lift": 20.0, "title": "Fighter workshop",
				"sub": "Credits: %d" % int(Game.credits[Game.REPUBLIC]) if Wings.yours() else "No fighter aboard"}
			if Wings.yours():
				out["keys"] = [["E", "Upgrades"]]
			return out
		"cat:fighter":
			var no := Wings.problem()
			var why := Wings.wants()
			return {"id": "fighter", "at": _at(Vector3(FlightDeck.SPUR_OUT - 0.9, FlightDeck.FLOOR + 1.5, _nearest().z + 1.3)), "lift": 20.0, "title": "V-19 Torrent",
				"sub": no if no != "" else (why if why != "" else "Ready to fly"), "amber": no == "" and why != "", "keys": [["E", "Fly"]]}
	return {}


## Which of the two you're in front of.
func _nearest() -> Vector3:
	var z: float = room._walk.pos.z
	return FlightDeck.BERTHS[0] if absf(z - FlightDeck.BERTHS[0].z - 1.3) < absf(z - FlightDeck.BERTHS[1].z - 1.3) else FlightDeck.BERTHS[1]


func use(what: String) -> void:
	match what:
		"cat:ladder":
			if Wings.offered() and not up:
				room.wings_requested.emit()       # (he is waiting for you below them: FlightHub.gift)
			else:
				climb(-1 if up else 1)
		"cat:shop":
			if Wings.yours():
				room.workshop_requested.emit()
			else:
				Sfx.play("ui_refused")
		"cat:fighter":
			room.flight_requested.emit("deck")
