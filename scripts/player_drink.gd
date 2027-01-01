class_name PlayerDrink
extends RefCounted
## A drink out of the machine in the mess hall: it grinds, drops a beaker of
## blue slush behind its flap, and you walk off with it. F drinks; the last sip
## and the empty one is gone.
##
## Called by the command room the way PlayerMeal is. No hands: the beaker floats
## low in the corner of your eye and comes up to where your mouth is.

enum {NONE, GRIND, TAKE, HOLD}

const HELD := Vector3(0.235, -0.27, 0.47)       # from your eyes: right, up, ahead
const SIP := 2.0
const SIPS := 5
const POURS := 1.75             # seconds until it drops into the slot
const TAKES := 1.15
const FAR := 2.2                # you've walked off: nobody's there to take it
const KEY := 7.0                # seconds its tag stays by it

## Somebody near the machine, now and then.
const SAYS := ["What flavour, sir? ...Blue. It's always blue.", "Careful, sir. Colder than it looks.", "Don't kick it, sir. It remembers.",
	"Small sips, sir. Or your head goes.", "Blue today, sir? Bold."]

var room: Node3D
var phase := NONE
var t := 0.0
var left := 0                   # sips
var _sip := -1.0
var _level := 1.0
var _cup: Node3D
var _yaw := 0.0
var _seen := 0.0                # how far up it's held (0 out of sight)
var _lit := 0
var _first := true
var _said := -1


func _init(r: Node3D) -> void:
	room = r


func machine() -> Node3D:
	return room._dressing.get("mess_vend")


## What a look from `o` along `d` meets before `best`: "drink:get" or "".
func aim(o: Vector3, d: Vector3, best: float) -> String:
	var m := machine()
	if m == null or phase != NONE or not m.is_visible_in_tree() or room._dinner.phase != PlayerMeal.NONE:
		return ""
	var at := HubWalk.ray_cylinder(o, d, m.global_position, 0.62, 1.95)
	return "drink:get" if at >= 0.0 and at < minf(best, 2.3) else ""


func tag() -> Dictionary:
	return {"id": "drink", "at": machine().global_transform * Vector3(0, 1.62, 0.62), "lift": 20.0, "title": "Drinks machine", "sub": "Flavour: blue", "keys": [["E", "Get a drink"]]}


## By the beaker itself, until you know.
func own_tag() -> Dictionary:
	if phase != HOLD or not _first or _sip >= 0.0 or t > KEY or _seen < 0.9:
		return {}
	return {"id": "drink_own", "at": _cup.global_position + Vector3(0, 0.14, 0), "lift": 4.0, "title": "Blue slush", "sub": "", "keys": [["F", "Drink"]]}


func use() -> void:
	if phase != NONE:
		return
	phase = GRIND
	t = 0.0
	Sfx.play_from("vend", room, machine().global_transform * Vector3(0.3, 0.9, 0.5), -7.0, 0.03)


func holds() -> bool:
	return phase == HOLD


## F. False: there's nothing to drink from.
func drink() -> bool:
	if phase != HOLD or _seen < 0.6:
		return false
	if _sip < 0.0:
		_sip = 0.0
		_first = false
	return true


## Everything gone at once.
func clear() -> void:
	if _cup != null and is_instance_valid(_cup):
		_cup.queue_free()
	_cup = null
	phase = NONE
	_sip = -1.0
	_seen = 0.0
	_swing(0.0)


func tick(delta: float) -> void:
	if phase == NONE:
		return
	t += delta
	_yaw = lerp_angle(_yaw, room.eyes_yaw(), 1.0 - exp(-15.0 * delta))
	match phase:
		GRIND:
			if t >= POURS:
				var m := machine()
				if m == null or not m.is_visible_in_tree() or Vector3(m.global_position - room._walk.pos).length() > FAR:
					clear()
					return
				phase = TAKE
				t = 0.0
				left = SIPS
				_level = 1.0
				_cup = beaker()
				room.add_child(_cup)
				_cup.visible = false
				_lit = 0
				_layers()
				_yaw = room.eyes_yaw()
		TAKE:
			_swing(CrewMeal._ease(t, 0.0, 0.28) - CrewMeal._ease(t, 0.72, 1.0))
			_cup.visible = t > 0.06
			_seen = 1.0
			if t >= TAKES:
				phase = HOLD
				t = 0.0
				_remark()
		HOLD:
			# (out of the way while you talk, read or sit down)
			var up: bool = room.walking and not room._ui_busy() and not room._lifting and room._dinner.phase == PlayerMeal.NONE and not room._cards.sits() and not room.at_range() and not room._copilot.sits()
			_seen = move_toward(_seen, 1.0 if up and left > 0 else 0.0, delta * 2.6)
			if room._dinner.phase != PlayerMeal.NONE and _seen <= 0.0 or left <= 0 and _seen <= 0.0:
				clear()
				return
			_sipping(delta)
			_cup.visible = _seen > 0.0
			_layers()
	_put()


func _sipping(delta: float) -> void:
	if _sip < 0.0:
		return
	var was := _sip
	_sip += delta
	if was < 0.8 and _sip >= 0.8:
		Sfx.play("drink_sip", 0.0, 0.05)
	if _sip >= 0.8 and _sip < 1.4:
		_level = move_toward(_level, float(left - 1) / SIPS, delta * 0.4)
	if _sip >= SIP:
		_sip = -1.0
		left -= 1
		if left <= 0:
			Sfx.play("cup_crush", -14.0, 0.05)


## Out of the slot, round the flap and up to you; and to your mouth and back.
func _put() -> void:
	if _cup == null:
		return
	var eye: Transform3D = room.eyes()
	var me := Basis(Vector3.UP, _yaw + PI)
	var down := CrewMeal._ease(1.0 - _seen, 0.0, 1.0) * 0.34
	var hold := HELD * Vector3(-1, 1, 1) - Vector3(0, down, 0)
	var at := Transform3D(me * Basis(Vector3.FORWARD, -0.05), eye.origin + me * hold.rotated(Vector3.RIGHT, room.eyes_down()))
	if phase == TAKE:
		var m := machine().global_transform
		var slot := Transform3D(m.basis.orthonormalized(), m * Vector3(0.418, 0.416, 0.50))
		var out := Transform3D(slot.basis, m * Vector3(0.418, 0.424, 0.73))
		at = CrewMeal._mix(slot.interpolate_with(out, CrewMeal._ease(t, 0.18, 0.55)), at, CrewMeal._ease(t, 0.46, TAKES), 0.04)
	elif _sip >= 0.0:
		var k := CrewMeal._ease(_sip, 0.0, 0.62) - CrewMeal._ease(_sip, 1.4, 1.95)
		var tip := 0.62 * (CrewMeal._ease(_sip, 0.5, 0.95) - CrewMeal._ease(_sip, 1.2, 1.55)) * (1.2 - 0.4 * _level)
		var b := Basis(Vector3.UP, room.eyes_yaw() + PI) * Basis(Vector3.RIGHT, -tip - 0.08)
		at = CrewMeal._mix(at, Transform3D(b, eye * Vector3(0, -0.105, -0.13) - b * Vector3(0, 0.108, -0.035)), k)
	_cup.global_transform = at
	(_cup.get_node("Slush") as Node3D).position.y = lerpf(0.014, 0.096, _level)
	var r := lerpf(0.0268, 0.0352, _level)
	(_cup.get_node("Slush") as Node3D).scale = Vector3(r, 0.01, r)


## The light of whatever room you carry it through.
func _layers() -> void:
	var lit: int = CrewWalk.LIT.get(CrewLife.room_at(room._walk.pos), 1)
	if lit == _lit:
		return
	_lit = lit
	for v: VisualInstance3D in _cup.find_children("*", "VisualInstance3D", true, false):
		v.layers = lit


func _swing(k: float) -> void:
	var m := machine()
	var f: Node3D = m.get_node_or_null("Flap") if m != null else null
	if f != null:
		f.rotation.x = -1.35 * k


func _remark() -> void:
	if Game.mourning() != "" or randf() > 0.5:
		return
	var you: Vector3 = room._walk.pos
	var best := 3.4
	var who := ""
	for m: CrewWalk.Man in room._roam.men.values():
		if m.rig == null or not m.rig.visible or Game.cast_wounded(m.id) or CrewLife.room_at(m.rig.position) != "mess":
			continue
		var far := (m.rig.position as Vector3).distance_to(you)
		if far < best:
			best = far
			who = m.id
	if who == "":
		return
	var i := randi() % SAYS.size()
	if i == _said:
		i = (i + 1) % SAYS.size()
	if room._chat.remark(who, SAYS[i]):
		_said = i


# ---------------------------------------------------------------- the beaker

static func beaker() -> Node3D:
	var h := Node3D.new()
	h.name = "Beaker"
	var card := _close(Models.mat(Color("d9d5ca"), 0.0, 0.75))
	var blue := _close(Models.mat(Color("2a62b8"), 0.0, 0.6))
	h.add_child(MessHall._turned("beaker", [[0.0, 0.004], [0.0245, 0.004], [0.025, 0.0], [0.027, 0.0], [0.0285, 0.018], [0.0362, 0.108], [0.0378, 0.1085], [0.0384, 0.111], [0.0374, 0.113], [0.0356, 0.1115], [0.0352, 0.106], [0.0266, 0.012], [0.0, 0.012]], card, 36))
	# two blue bands round it
	h.add_child(MessHall._turned("beaker_band", [[0.03065, 0.040], [0.03105, 0.0402], [0.03305, 0.0636], [0.03265, 0.0638]], blue, 36))
	h.add_child(MessHall._turned("beaker_line", [[0.0331, 0.0686], [0.0335, 0.0688], [0.0339, 0.0734], [0.0335, 0.0736]], blue, 36))
	var s := MeshInstance3D.new()
	s.name = "Slush"
	s.mesh = _slush()
	var ice := _close(StandardMaterial3D.new())
	ice.vertex_color_use_as_albedo = true
	ice.roughness = 0.32
	ice.metallic_specular = 0.7
	s.material_override = ice
	h.add_child(s)
	RoomDressing._no_shadow(h)
	return h


## For something this near the eye: drawn after the soft shadows, and no lamp's
## shadow on it, whose steps would show.
static func _close(m: StandardMaterial3D) -> StandardMaterial3D:
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	m.render_priority = -100
	m.disable_receive_shadows = true
	return m


static var _ice: Mesh

## Crushed ice, heaped a little in the middle: a disc of 1 m, scaled to fit
## (its height is in cm: _put).
static func _slush() -> Mesh:
	if _ice != null:
		return _ice
	var lumps := FastNoiseLite.new()
	lumps.noise_type = FastNoiseLite.TYPE_CELLULAR
	lumps.frequency = 3.4
	lumps.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 14
	const SIDES := 40
	for i in RINGS + 1:
		for j in SIDES + 1:
			var r := float(i) / RINGS
			var a := TAU * (j % SIDES) / SIDES
			var p := Vector2(cos(a), sin(a)) * r
			var n := lumps.get_noise_2d(p.x, p.y) + 0.5 * lumps.get_noise_2d(p.x * 2.3 + 7.0, p.y * 2.3)
			st.set_smooth_group(0)
			st.set_color(Color("1b57c4").lerp(Color("8cc4ff"), clampf(0.42 + n * 0.75, 0.0, 1.0)))
			st.add_vertex(Vector3(p.x, (n * 0.3 + 0.55 * (1.0 - r * r)) * (1.0 - pow(r, 8.0)), p.y))
	for i in RINGS:
		for j in SIDES:
			var q := i * (SIDES + 1) + j
			for v in [q, q + SIDES + 1, q + 1, q + 1, q + SIDES + 1, q + SIDES + 2]:
				st.add_index(v)
	st.generate_normals()
	_ice = st.commit()
	return _ice
