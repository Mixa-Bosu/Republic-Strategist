class_name PlayerMeal
extends RefCounted
## Your own dinner in the mess hall (v0.82, Casper: "I'd like to be able to
## grab a meal and sit down"). Take a tray off the pile, hold it out to Stew,
## carry it to any free seat and eat, with whoever is at the table; then the
## tray goes in the slot at the end of the counter, like everybody's.
##
## The command room asks what you're looking at (`aim`), shows its `tag`, and
## calls `use` on E and `drink` on F; `tick` runs the rest. No hands and no
## body of your own (Casper: no player model): the tray is held in front of
## you and the spoon comes up to where your mouth is.

enum {NONE, TAKE, CARRY, SERVE, READY, SIT, EAT, UP, DROP}

const HELD := Vector3(0, -0.33, 0.5)    # the tray, from your eyes
const SAT := 1.19                       # your eyes, sitting
const SIT_TIME := 1.15
const UP_TIME := 0.85
const BITES := 9.0
const BITE := 1.55
const SIP := 1.9
const NEAR := 2.3                       # metres from the counter to be handed something

# What Stew says to you, and what the men say when you sit down with them.
# ("words|joke": somebody at the tables chuckles, CrewTalk._joke)
const POURED := ["Roger roger. It is stew.", "Sir. You are eating here. On purpose.", "I gave you the big piece, sir. I do not know what of.", "Enjoy, sir. That is a suggestion.|joke"]
const AGAIN := ["Again? ...Again. Roger roger.", "Sir. Nobody has ever asked for more."]
const ALONE := ["Table for one, sir. I will not talk to you. Much.", "Good seat, sir. You can see the pot from there."]
const EMPTY := ["The bowl is empty, sir. Are you unwell?", "You ate all of it. I will tell the others.", "Clean bowl. I have a feeling, sir. I do not know which one."]
const THANKS := ["Thank you, sir. I will wash it. I will wash all of them.", "Tray received. Roger roger."]
const LEFT := ["You did not finish, sir. It will be here tomorrow. It is always here tomorrow."]
const WITH := {
	"minks": ["Good to see you eat, sir. I was counting."],
	"vale": ["Commander. You have eleven minutes for this meal. I checked."],
	"tessek": ["Sir. Watch the grey bits.", "Sir. Best seat. You can see both doors."],
	"uro": ["Sir. Elbows in, it's a tight table."],
	"pike": ["Eat all of it, sir. Medic's orders.", "Small bites, sir. Trust me."],
	"sully": ["Commander! Did you know stew's mostly water? So are we.|joke"],
	"rook": ["Sir. Eat fast. Habit."],
	"crowe": ["Sir. It grows on you. Really. Leave some overnight.|joke"],
	"finch": ["Sir! You're eating with us? Shove up, you lot."],
	"looker": ["Commander. Mind your sleeves. It stains."],
	"starrs": ["Sir. You're braver than you look.", "Don't ask what's in it, sir. We don't."],
	"halves": ["Sir. Is it stew again? It's stew again."],
	"dumpling": ["Mmf. Sir. You going to finish that?", "Good seat, sir. Closest to seconds."],
	"torque": ["Sir. I've fixed that pot twice. It's not the pot.|joke"],
	"plasma": ["Sir. If the lights go out, I was never here."],
}

var room: Node3D
var phase := NONE
var t := 0.0
var food := 0.0
var caf := 1.0
var _line := {}
var _tray: Node3D
var _bowl: Node3D
var _mug: Node3D
var _spoon: Node3D
var _lump: Node3D              # the stew on the spoon
var _took := {}                # "bowl"/"mug" -> where it stood on the counter
var _yaw := 0.0                # the way the tray faces, a little after you
var _pull := 0.0               # how much nearer you hold it, by a wall
var _from := {}                # where you were when you sat down or got up
var _seat := {}
var _turned := 0.0
var _bite := -1.0
var _sip := -1.0
var _fed := false              # the soup's in the bowl (this helping)
var _helps := 0
var _handed := false           # it's on its way back to you from the counter


func _init(r: Node3D) -> void:
	room = r
	_line = room._dressing.get("mess_line", {})


## Sat at a table, or on your way there or up again: you can look round but
## not walk.
func sits() -> bool:
	return phase in [SIT, EAT, UP]


## Is your tray on the counter there? (The men wait their turn.)
func at_stop(what: String) -> bool:
	return what == "serve" and phase in [SERVE, READY]


# ---------------------------------------------------------------- what you're looking at

## The nearest thing of yours a look from `o` along `d` meets before `best`:
## [its id, how far], or [].
func aim(o: Vector3, d: Vector3, best: float, was: String) -> Array:
	if _line.is_empty() or room._cook == null or not room._cook.visible:
		return []
	var out := []
	match phase:
		NONE:
			var p: Vector3 = _line.tray.origin
			out = _hit(o, d, p - Vector3(0, 0.25, 0), 0.34, 0.6, "meal:take", best, out)
		CARRY:
			if food <= 0.0 and was == "stew":
				return ["meal:serve", best]
			if food <= 0.0:
				out = _hit(o, d, _line.serve.origin - Vector3(0, 0.3, 0), 0.45, 0.7, "meal:serve", best, out)
			out = _hit(o, d, _line.gone.origin - Vector3(0, 0.2, 0), 0.34, 0.7, "meal:drop", best, out)
			if food > 0.0 and out.is_empty():
				var s := _seats()
				for i in s.size():
					out = _hit(o, d, s[i].at, 0.36, 0.95, "meal:sit:%d" % i, best if out.is_empty() else float(out[1]), out)
		READY:
			out = _hit(o, d, _line.serve.origin - Vector3(0, 0.2, 0), 0.4, 0.6, "meal:back", best, out)
		EAT:
			# Your bowl, unless you're looking at somebody: and not at his
			# knees, with the table in between.
			var top := (MessHall.TABLE_Y - o.y) / d.y if d.y < 0.0 else INF
			if was == "" or top < best:
				out = ["meal:eat", 0.6]
	return out


static func _hit(o: Vector3, d: Vector3, base: Vector3, r: float, h: float, id: String, best: float, else_: Array) -> Array:
	var at := HubWalk.ray_cylinder(o, d, base, r, h)
	return [id, at] if at >= 0.0 and at < best else else_


## The free places at the tables you can get into from where you stand.
func _seats() -> Array:
	var you: Vector3 = room._walk.pos
	return room._roam.places.filter(func(p):
		if p.room != "mess" or p.kind != "eat" or room._roam.somebodys(p):
			return false
		var ahead: Vector3 = ((p.face - p.at) as Vector3) * Vector3(1, 0, 1)
		return (you - (p.at as Vector3)).dot(ahead.normalized()) < 0.1)


## Its tag, as HubTags draws them.
func tag(id: String) -> Dictionary:
	var at := Vector3.ZERO
	var out := {"id": "meal", "lift": 34.0, "title": "", "sub": "", "keys": []}
	match id.get_slice(":", 1):
		"take":
			at = _line.tray.origin + Vector3(0, 0.12, 0)
			out.title = "Trays"
			out.keys = [["E", "Grab a meal"]]
		"serve":
			at = room._cook.global_position + Vector3(0, 2.05, 0)
			out.title = "Stew"
			if _busy():
				out.sub = "He's serving somebody"
			else:
				out.keys = [["E", "Another bowl" if _helps > 0 else "Hold out your bowl"]]
		"back":
			at = _bowl.global_position + Vector3(0, 0.12, 0)
			out.title = "Your stew"
			out.keys = [["E", "Take it"]]
		"drop":
			at = _line.gone.origin + Vector3(0, 0.25, 0)
			out.title = "Used trays"
			out.keys = [["E", "Leave yours"]]
		"sit":
			var s := _seats()
			var i := int(id.get_slice(":", 2))
			if i >= s.size():
				return {}
			at = s[i].at + Vector3(0, 0.6, 0)
			out.title = "Free seat"
			out.keys = [["E", "Sit down"]]
		"eat":
			at = _bowl.global_position + Vector3(0, 0.09, 0)
			out.title = "Your stew"
			out.sub = "All gone" if food <= 0.0 else ("Still hot" if food > 0.6 else ("Half gone" if food > 0.25 else "Nearly gone"))
			out.keys = [["F", "Drink"], ["W", "Get up"]]
			if food > 0.0:
				out.keys.push_front(["E", "Eat"])
	out.at = at
	return out


# ---------------------------------------------------------------- what you do

## E, on whatever `aim` said.
func use(id: String) -> void:
	match id.get_slice(":", 1):
		"take":
			_grab()
		"serve":
			if not _busy():
				_go(SERVE)
				_fed = false
		"back":
			_handed = true
			_go(CARRY)
		"drop":
			_go(DROP)
		"sit":
			var s := _seats()
			var i := int(id.get_slice(":", 2))
			if i < s.size():
				_sit_down(s[i])
		"eat":
			_mouthful()


## F, while you sit there.
func drink() -> void:
	if phase == EAT and _bite < 0.0 and _sip < 0.0:
		_sip = 0.0


func _mouthful() -> void:
	if phase == EAT and _bite < 0.0 and _sip < 0.0 and food > 0.0:
		_bite = 0.0


func _go(p: int) -> void:
	phase = p
	t = 0.0


func _grab() -> void:
	if phase != NONE:
		return
	_tray = _put(MessHall.tray())
	_bowl = _put(MessHall.bowl())
	_spoon = _bowl.get_node("Spoon")
	_bowl.remove_child(_spoon)
	_put(_spoon)
	_mug = _put(MessHall.mug())
	_lump = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.012
	m.height = 0.013
	m.radial_segments = 10
	m.rings = 5
	(_lump as MeshInstance3D).mesh = m
	(_lump as MeshInstance3D).material_override = MessHall._food(Color("9a5a30"))
	_spoon.add_child(_lump)
	_lump.position.y = 0.004
	(_lump as MeshInstance3D).layers = (_tray.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).layers
	_lump.visible = false
	for n: Node3D in [_bowl, _mug, _spoon]:
		n.visible = false
	food = 0.0
	caf = 1.0
	_helps = 0
	_took.clear()
	_yaw = room.eyes_yaw()
	MessHall.fill(_bowl, 0.0)
	_go(TAKE)
	Sfx.play("tray", -13.0, 0.06)


func _put(n: Node3D) -> Node3D:
	(room._dressing.mess as Node3D).add_child(n)
	RoomDressing._set_layer(n, RoomDressing.ANNEX_LAYER)
	return n


## Is Stew serving somebody, or is somebody on his way into that spot?
func _busy() -> bool:
	return room._cook.serving() or room._roam.at_counter("serve")


func _sit_down(to: Dictionary) -> void:
	var w: HubWalk = room._walk
	_seat = to
	_from = {"pos": w.pos, "yaw": w.yaw, "pitch": w.pitch}
	_turned = 0.0
	w.vel = Vector3.ZERO
	_go(SIT)
	Sfx.play("armour_move", 0.0, 0.06)


func _get_up() -> void:
	var w: HubWalk = room._walk
	var ahead := _ahead()
	var out := Vector2(_seat.at.x, _seat.at.z) - Vector2(ahead.x, ahead.z) * 0.62
	room._walk_obstacles()
	var p := w.resolve(out)
	_from = {"pos": w.pos, "to": Vector3(p.x, 0.0, p.y)}
	_bite = -1.0
	_sip = -1.0
	_go(UP)


func _ahead() -> Vector3:
	return (((_seat.face - _seat.at) as Vector3) * Vector3(1, 0, 1)).normalized()


## Everything gone at once.
func clear() -> void:
	for n: Node3D in [_tray, _bowl, _mug, _spoon]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_tray = null
	phase = NONE
	food = 0.0
	_bite = -1.0
	_sip = -1.0
	_handed = false
	room._walk.tall = HubWalk.EYE


# ---------------------------------------------------------------- a frame of it

## `input`: the way you want to walk. True while you're sitting (you don't).
func tick(delta: float, input: Vector2) -> bool:
	if phase == NONE:
		return false
	var w: HubWalk = room._walk
	if not room.walking or room._deck != "hub" or (not sits() and CrewLife.room_at(w.pos) != "mess"):
		var carried: bool = phase in [TAKE, CARRY] and room.walking and not room._lifting
		clear()
		if carried:
			room.toast("Tray: leave it by the door")
		return false
	t += delta
	_yaw = lerp_angle(_yaw, room.eyes_yaw(), 1.0 - exp(-16.0 * delta))
	var near := w.resolve(Vector2(w.pos.x, w.pos.z) + Vector2(w.forward().x, w.forward().z) * 0.34)
	var gap := near.distance_to(Vector2(w.pos.x, w.pos.z) + Vector2(w.forward().x, w.forward().z) * 0.34)
	_pull = lerpf(_pull, clampf(gap, 0.0, 0.24), 1.0 - exp(-12.0 * delta))
	match phase:
		TAKE:
			if t > 1.35:
				_go(CARRY)
		SERVE:
			if not _fed and t > 0.4:
				_fed = true
				room._cook.serve((_line.serve as Transform3D) * MessHall.BOWL_AT + Vector3(0, 0.03, 0))
			var full := clampf((t - 2.15) / 0.45, 0.0, 1.0)
			if full > food:
				if food == 0.0:
					Sfx.play("ladle", -12.0, 0.06)
				food = full
				MessHall.fill(_bowl, food)
			if t > 3.3:
				_helps += 1
				room._chat.remark("stew", (POURED if _helps == 1 else AGAIN).pick_random())
				_go(READY)
		READY:
			# (into your hands, if you're still there)
			if t > 0.15 and _by_counter():
				_handed = true
				_go(CARRY)
		SIT:
			_sitting(w, clampf(t / SIT_TIME, 0.0, 1.0))
			if t >= SIT_TIME:
				_go(EAT)
				Sfx.play("tray", -15.0, 0.06)
				_welcome()
		EAT:
			w.pos = Vector3(_seat.at.x, 0.0, _seat.at.z)
			w.tall = SAT
			_eating(delta)
			if input.length() > 0.3 and t > 0.4 and _bite < 0.0 and _sip < 0.0:
				_get_up()
		UP:
			var k := TrooperRig.ease(t / UP_TIME)
			w.pos = (_from.pos as Vector3).lerp(_from.to, k)
			w.tall = lerpf(SAT, HubWalk.EYE, TrooperRig.ease(t / (UP_TIME * 0.8)))
			if t >= UP_TIME:
				w.tall = HubWalk.EYE
				w.vel = Vector3.ZERO
				_go(CARRY)
		DROP:
			if t > 1.2:
				var left := food > 0.0
				clear()
				room._chat.remark("stew", (LEFT if left else THANKS).pick_random())
				return false
	_things()
	return sits()


func _by_counter() -> bool:
	var s: Dictionary = _line.stops[1]
	var you: Vector3 = room._walk.pos
	return Vector2(you.x - s.at.x, you.z - s.at.z).length() < NEAR


## Over the bench and down, turning to the table; you can look round as you go.
func _sitting(w: HubWalk, u: float) -> void:
	var k := TrooperRig.ease(u)
	w.pos = (_from.pos as Vector3).lerp(Vector3(_seat.at.x, 0.0, _seat.at.z), TrooperRig.ease(minf(1.0, u * 1.25)))
	w.tall = lerpf(HubWalk.EYE, SAT, TrooperRig.ease(maxf(0.0, u * 1.35 - 0.35))) + 0.05 * sin(PI * minf(1.0, u * 1.6))
	var ahead := _ahead()
	var by := angle_difference(_from.yaw, atan2(-ahead.x, -ahead.z)) * k
	w.yaw += by - _turned
	w.pitch = lerpf(w.pitch, -0.4, k * 0.2)
	_turned = by


func _eating(delta: float) -> void:
	if _bite >= 0.0:
		var was := _bite
		_bite += delta
		if was < 0.42 and _bite >= 0.42:
			food = maxf(0.0, food - 1.0 / BITES)
			if food < 0.02:
				food = 0.0
			MessHall.fill(_bowl, food)
			Sfx.play("spoon_bowl", 0.0, 0.05)
		if _bite >= BITE:
			_bite = -1.0
			if food <= 0.0:
				_finished()
	elif _sip >= 0.0:
		var was := _sip
		_sip += delta
		if was < 0.85 and _sip >= 0.85:
			Sfx.play("drink_sip", 0.0, 0.04)
			caf = maxf(0.0, caf - 0.17)
		if _sip >= SIP:
			_sip = -1.0
	elif t > 0.7 and room._look_at == "meal:eat" and not room._ui_busy() and (Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_mouthful()   # (keep it held to keep eating)


## Whoever is at your table, the nearest first.
func _table_mates() -> Array:
	var out := []
	for m: CrewWalk.Man in room._roam.men.values():
		if m.rig != null and m.meal != null and m.doing == CrewWalk.STAY and m.place.room == "mess":
			# (both look at the middle of the same table)
			if (m.place.face as Vector3).distance_to(_seat.face) < 2.0:
				out.append([(m.rig.position as Vector3).distance_to(_seat.at), m.id])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(e): return e[1])


func _welcome() -> void:
	var who := _table_mates()
	for id in who:
		var says: Array = WITH.get(id, []) if not Aboard.is_man(id) else MenLines.own(id).get("meal", [])
		if not Game.cast_wounded(id) and Game.mourning() == "" and not says.is_empty() and room._chat.remark(id, says.pick_random()):
			return
	if who.is_empty():
		room._chat.remark("stew", ALONE.pick_random())


## An empty bowl: Stew sees it, and the men you ate with like you a little
## better for it, once a turn each.
func _finished() -> void:
	room._chat.remark("stew", EMPTY.pick_random())
	var had: Dictionary = Game.story.get("dinner", {})
	if int(had.get("turn", -1)) != Game.turn:
		had = {"turn": Game.turn, "who": []}
	var names := []
	for id in _table_mates():
		if not id in had.who:
			had.who.append(id)
			Game.add_rel(id, 1)
			names.append(Cast.short_of(id))
	Game.story.dinner = had
	if not names.is_empty():
		room.toast("Dinner with %s: friendship up" % (names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]))


# ---------------------------------------------------------------- where it all is

## You, as the men are measured: x to your left, y up, z ahead.
func _me(yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw + PI), room._walk.pos)


func _held() -> Transform3D:
	var eye: Vector3 = room._walk.eye().origin
	var me := _me(_yaw)
	# (looking down at a seated man you talk to, you hold it lower: it isn't in front of his hands)
	return Transform3D(me.basis, eye + me.basis * (HELD - Vector3(0, 0, _pull)).rotated(Vector3.RIGHT, room.eyes_down()))


func _laid() -> Transform3D:
	var ahead := _ahead()
	return Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), Vector3(_seat.at.x, MessHall.TABLE_Y, _seat.at.z) + ahead * CrewMeal.TRAY_OUT)


func _things() -> void:
	if _tray == null:
		return
	var at := _held()
	match phase:
		TAKE:
			at = CrewMeal._mix(_line.tray, at, CrewMeal._ease(t, 0.0, 0.55), 0.05)
		CARRY:
			if _handed:
				at = CrewMeal._mix(_line.serve, at, CrewMeal._ease(t, 0.0, 0.5))
				_handed = t < 0.5
		SERVE:
			at = CrewMeal._mix(at, _line.serve, CrewMeal._ease(t, 0.0, 0.4))
		READY:
			at = _line.serve
		SIT:
			at = CrewMeal._mix(at, _laid(), CrewMeal._ease(t, 0.45, 1.1))
		EAT:
			at = _laid()
		UP:
			at = CrewMeal._mix(_laid(), at, CrewMeal._ease(t, 0.15, 0.75))
		DROP:
			at = CrewMeal._mix(at, _line.drop, CrewMeal._ease(t, 0.0, 0.45))
			at = CrewMeal._mix(at, _line.gone, CrewMeal._ease(t, 0.5, 1.1))
	_tray.global_transform = at
	var bowl := at * Transform3D(Basis.IDENTITY, MessHall.BOWL_AT)
	var mug := at * Transform3D(Basis.IDENTITY, MessHall.MUG_AT)
	if phase == TAKE:
		bowl = _taken("bowl", _bowl, bowl, 0.35, 0.85)
		mug = _taken("mug", _mug, mug, 0.7, 1.2)
	var eye: Transform3D = room.eyes()
	if _sip >= 0.0:
		var k := CrewMeal._ease(_sip, 0.0, 0.6) - CrewMeal._ease(_sip, 1.25, 1.8)
		var tip := 0.8 * (CrewMeal._ease(_sip, 0.5, 0.9) - CrewMeal._ease(_sip, 1.1, 1.4))
		var b := Basis(Vector3.UP, room.eyes_yaw() + PI) * Basis(Vector3.RIGHT, -tip - 0.1)
		mug = CrewMeal._mix(mug, Transform3D(b, eye * Vector3(0, -0.1, -0.13) - b * Vector3(0, 0.088, -0.036)), k)
	_bowl.global_transform = bowl
	_mug.global_transform = mug
	(_mug.get_child(1) as Node3D).position.y = lerpf(0.012, 0.076, caf)
	_spoon.global_transform = _spoon_at(bowl, eye)


## A mouthful: round the bowl, up to you and back.
func _spoon_at(bowl: Transform3D, eye: Transform3D) -> Transform3D:
	var b := bowl.basis.orthonormalized()
	var rest := MessHall.SPOON_REST.normalized()
	_lump.visible = _bite > 0.4 and _bite < 1.02
	if _bite < 0.0:
		return bowl * Transform3D(Basis.looking_at(-rest, Vector3.UP), Vector3(0.012, 0.012 + 0.02 * food, 0.012))
	var round := PI * CrewMeal._ease(_bite, 0.0, 0.45)
	var in_it := bowl * Vector3(0.012 * cos(round) - 0.01, 0.012 + 0.02 * food + 0.012 * sin(round), 0.012 + 0.03 * sin(round))
	var k := CrewMeal._ease(_bite, 0.42, 0.95) - CrewMeal._ease(_bite, 1.05, 1.5)
	var tip := in_it.lerp(eye * Vector3(0.0, -0.1, -0.12), k) + Vector3(0, 0.02, 0) * sin(PI * k)
	var dir := b * rest.slerp(Vector3(-0.75, -0.1, 0.55).normalized(), k)
	return Transform3D(Basis.looking_at(-dir, Vector3.UP), tip)


## Off the counter and onto your tray, between two moments.
func _taken(key: String, thing: Node3D, home: Transform3D, a: float, b: float) -> Transform3D:
	var src: Node3D = _line[key]
	if not _took.has(key):
		_took[key] = src.global_transform
	if not thing.visible and t >= a:
		thing.visible = true
		if key == "bowl":
			_spoon.visible = true
		src.visible = false          # (Stew puts another one there in a while)
		src.set_meta("back", Time.get_ticks_msec() + 9000)
		Sfx.play("spoon_bowl", 0.0, 0.05)
	return CrewMeal._mix(_took[key], home, CrewMeal._ease(t, a, b), 0.07)
