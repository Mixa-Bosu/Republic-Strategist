class_name BrigCells
extends RefCounted
## What the brig's cells do: a shield in each door that opens and closes, the
## lights that say how a cell is (HOT somebody in it, IDLE nobody, OPEN open),
## who stands behind it, and the gate that lets go when somebody comes near.
##
##   var c := BrigCells.new(BrigRoom.room(root, mid), boxes)
##   c.fill(Brig.held())           who sits where
##   c.open(2, true)               cell 3's shield goes down
##   c.tick(delta, near)           near(at, reach): is anybody that close?
##
## `boxes` is what you and the men can't walk through: a shut cell has one more
## (BrigRoom's row, `box`).

const OPENS := 0.55                 # seconds a shield takes
const SHUTS := 0.85
const NEAR := 2.1                   # the gate lets go this far off
const QUIET := 0.45                 # how bright an empty cell's shield is

var rows: Array
var gate: Dictionary
var boxes: Array
var wide := []                      # which stand open
var up := []                        # how far each shield has closed
var who := []                       # {} or Brig.held()'s row
var folk := []                      # the figure in there (null: nobody)
var root: Node3D
var quiet := false                  # no sounds (it is being set up)
var bright := 1.0                   # of the red lamps before the cells (a story scene's light)
var leaves: Array = []              # the cells whose man is being taken away, or waits for it (BrigWalk)
var _tint := []
var _gate := 1.0
var _hit := []
var _power := []                    # how bright a shield is with somebody behind it
var _hum := []                      # what a shield with somebody behind it sounds like


func _init(room: Dictionary, solid: Array) -> void:
	rows = room.cells
	gate = room.gate
	boxes = solid
	root = (rows[0].node as Node3D).get_parent()
	for r in rows:
		wide.append(false)
		up.append(1.0)
		who.append({})
		folk.append(null)
		_tint.append(BrigKit.IDLE)
		_hit.append(0.0)
		_hum.append(null)
		_power.append(1.0)
		if r.has("box"):      # (not upstairs in a scene: BrigSet)
			boxes.append(r.box)
	for i in rows.size():
		_show(i)


## Who sits where: Brig.held()'s rows. Whoever is there already stays as he is.
## Those who are no longer there: [{i, who, rig}], theirs to do with as you like
## (free them when you're done).
func fill(held: Array) -> Array:
	var gone := []
	for i in rows.size():
		var now := {}
		for h in held:
			if int(h.cell) == i:
				now = h
		if String(now.get("id", "")) == String((who[i] as Dictionary).get("id", "")):
			continue
		if folk[i] != null:
			gone.append({"i": i, "who": who[i], "rig": folk[i]})
			folk[i] = null
		who[i] = now
		if not now.is_empty():
			folk[i] = BrigFolk.make(rows[i].node, now, seat(i) if BrigFolk.sits(now) else stand(i))
			_light.call_deferred(folk[i])
		_show(i)
	return gone


## A figure of somebody else's sits in there (a story scene's). `power`: how
## bright his shield is.
func keep(i: int, id: String, power := 1.0) -> void:
	who[i] = {"id": id}
	_power[i] = power
	_tint[i] = _wants(i)
	_show(i)


## The lamps in here are the only ones that fall on him.
func _light(rig: Node3D) -> void:
	if is_instance_valid(rig):
		var own: int = (rows[0].shield as VisualInstance3D).layers
		for v in rig.find_children("*", "VisualInstance3D", true, false):
			(v as VisualInstance3D).layers = own


## The red lamps before the cells go down with a story scene's light.
func dim(to: float) -> void:
	bright = to
	for i in rows.size():
		(rows[i].lamp as OmniLight3D).light_energy = 0.75 * float(up[i]) * bright


## Every shield as it is with somebody behind it, for the picture's first sight
## of them (RoomWarm).
func warm(on: bool) -> void:
	for r in rows:
		((r.shield as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", 1.0 if on else QUIET)
	if not on:
		for i in rows.size():
			_show(i)


## Where a prisoner stands: behind his shield, looking out.
func stand(i: int) -> Transform3D:
	var x: Transform3D = rows[i].x
	return Transform3D(x.basis * Basis(Vector3.UP, PI), x * Vector3(0, BrigRoom.SILL, BrigRoom.STAND))


## Or where he sits, on the bunk.
func seat(i: int) -> Transform3D:
	return BrigKit.seat(rows[i].x, BrigRoom.bunk(i))


func open(i: int, on: bool, now := false) -> void:
	if bool(wide[i]) == on:
		return
	wide[i] = on
	if on:
		boxes.erase(rows[i].box)
	else:
		boxes.append(rows[i].box)
	if now:
		up[i] = 0.0 if on else 1.0
		_tint[i] = _wants(i)
	elif not quiet:
		Sfx.play_at("cell_open" if on else "cell_shut", rows[i].shield, 0.0, 0.03)
	_show(i)


## Its man is on his way out of there, or has gone.
func leave(i: int, on: bool) -> void:
	if on != (i in leaves):
		if on:
			leaves.append(i)
		else:
			leaves.erase(i)
		_show(i)


## All of them shut, at once or as they do it.
func shut(now := true) -> void:
	for i in rows.size():
		if not i in leaves:
			open(i, false, now)


func _taken(i: int) -> bool:
	return not (who[i] as Dictionary).is_empty() or i in leaves


## The colour a cell's lights go to.
func _wants(i: int) -> Color:
	if wide[i]:
		return BrigKit.OPEN
	return BrigKit.HOT if _taken(i) else BrigKit.IDLE


func tick(delta: float, near: Callable) -> void:
	for i in rows.size():
		var to := 0.0 if wide[i] else 1.0
		var want := _wants(i)
		var live := float(up[i]) != to or not (_tint[i] as Color).is_equal_approx(want) or float(_hit[i]) > 0.0
		if not live:
			continue
		up[i] = move_toward(float(up[i]), to, delta / (OPENS if wide[i] else SHUTS))
		_tint[i] = (_tint[i] as Color).lerp(want, 1.0 - exp(-7.0 * delta))
		_hit[i] = move_toward(float(_hit[i]), 0.0, delta * 1.6)
		_show(i)
	var g := move_toward(_gate, 0.0 if bool(near.call(gate.at, NEAR)) else 1.0, delta / OPENS)
	if g != _gate:
		if (_gate == 1.0 or _gate == 0.0) and not quiet:
			Sfx.play_at("cell_open" if g < _gate else "cell_shut", gate.shield, -7.0, 0.03, 1.12)
		_gate = g
		(gate.shield as MeshInstance3D).visible = g > 0.0
		((gate.shield as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("up", g)


## Somebody has put a hand on it, there (in the world).
func touch(i: int, at: Vector3) -> void:
	if wide[i] or float(up[i]) < 1.0:
		return
	var s := rows[i].shield as MeshInstance3D
	var p := s.to_local(at)
	(s.material_override as ShaderMaterial).set_shader_parameter("where", Vector2(p.x, p.y))
	_hit[i] = 1.0


func _show(i: int) -> void:
	var r: Dictionary = rows[i]
	var k := float(up[i])
	var col: Color = _tint[i]
	var taken := _taken(i)
	(r.tint as ShaderMaterial).set_shader_parameter("tint", col)
	var s := r.shield as MeshInstance3D
	s.visible = k > 0.0
	var m := s.material_override as ShaderMaterial
	m.set_shader_parameter("tint", col if wide[i] == false else BrigKit.HOT if taken else BrigKit.IDLE)
	m.set_shader_parameter("up", k)
	m.set_shader_parameter("power", _power[i] if taken else QUIET)
	m.set_shader_parameter("hit", _hit[i])
	if taken != (_hum[i] != null):
		if taken:
			_hum[i] = RoomSound.spot("cell_hum", s, Vector3(0, 1.2, 0), 1.0, 5.5, -9.0)
		else:
			(_hum[i] as Node).queue_free()
			_hum[i] = null
	var l := r.lamp as OmniLight3D
	l.visible = taken and k > 0.0
	l.light_energy = 0.75 * k * bright
	(r.keys[0] as ShaderMaterial).set_shader_parameter("power", 1.25 if wide[i] else 0.28)
	(r.keys[1] as ShaderMaterial).set_shader_parameter("power", 0.28 if wide[i] else 1.25)
	var mode := 4 if taken else 0
	for e in [r.get("screen"), r.get("over"), r.get("back")]:
		if e == null:
			continue
		var q := e as MeshInstance3D
		var sm := q.material_override as ShaderMaterial
		if sm == null:
			sm = RoomScreens.screen_material(mode, col, float(r.n) * 1.7 + (0.0 if e == r.get("screen") else 9.0), 1.7)
			q.material_override = sm
		sm.set_shader_parameter("mode", mode)
		sm.set_shader_parameter("tint", col.lerp(Color.WHITE, 0.2))
