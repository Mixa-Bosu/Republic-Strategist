extends RefCounted
## The two men's rifles in the lift. They stay with them: in both hands while
## they stand, leaning in the corner by the doors while their hands are wanted
## for something else, and in hand again before they go anywhere.
##
##   arms = Arms.new(place, ["first", "second"], false)     true: leaning there already
##   await arms.lean("second")         he puts his in his corner
##   await arms.fetch("second")        and takes it again
##   arms.idle("first")                the clip he stands about on, with it or without
##
## His own (TrooperRig's) is the one in his hands; a loose one takes its place
## the moment he puts it down, and gives it back to him.

const Kit := preload("res://scripts/veteran/vet_lift_kit.gd")
const POLE := Vector3(0, 0.0, -0.17)      # where he has it by the barrel, off its middle

var lift: Node3D                          # vet_lift
var at := {}                              # id -> "hands", "corner", "lap"
var loose := {}                           # id -> Kit.Thing


func _init(place: Node3D, ids: Array, put_by: bool) -> void:
	lift = place
	for id: String in ids:
		var g := Kit.rifle(lift)
		if g == null:
			continue
		var t := Kit.Thing.new(g)
		t.put(lift.global_transform * corner(corner_of(id)))
		loose[id] = t
		at[id] = "corner" if put_by else "hands"
		g.visible = put_by
		var m: VetLiftMan = lift.man[id]
		m.rig.gun_away = put_by
		m.after.append(_goes_with.bind(m))


## Which corner is his: the one on his side.
func corner_of(id: String) -> float:
	return 1.0 if id == "second" else -1.0


## In the corner by the doors, its butt on the floor.
static func corner(s: float) -> Transform3D:
	var up := Vector3(s * 0.16, 1.0, -0.13).normalized()
	return Transform3D(Basis.looking_at(up, Vector3(-s, 0, 0.6).normalized()), Vector3(s * 1.075, 0.25, -1.02))


func has(id: String) -> bool:
	return at.get(id, "") == "hands"


func idle(id: String) -> String:
	if has(id):
		return "rifle_idle" if id == "first" else "gest/idle_rifle"
	return "gest/idle_neutral" if id == "first" else "gest/weight_shift"


func tick(delta: float) -> void:
	for id in loose:
		var t: Kit.Thing = loose[id]
		if t.node.visible:
			t.step(delta)


## His arms have been laid since his clip: the rifle goes where his hands are.
## With his left hand on something else it's in the right one alone.
func _goes_with(m: VetLiftMan) -> void:
	var r := m.rig
	if r.gun_away or not r.armed or r.gun_node() == null:
		return
	var k: float = (m._hands.l as VetLiftMan.Hand).w.at.x * m._w.at.x
	r.one_hand = m.gun_way
	r.one_hand_w = TrooperRig.ease(k)
	r.gun_follow()


## A fist round it, as round a pole: his palm to his other side.
func _on_pole(m: VetLiftMan, t: Kit.Thing, s: String, along := POLE) -> Callable:
	var o := 1.0 if s == "l" else -1.0
	return func():
		var b := m.rig.global_basis.orthonormalized()
		return [t.now * along + b * Vector3(o * 0.034, 0, -0.012), b * Vector3(-o * 0.25, -0.12, 0.95), b * Vector3(-o, 0, -0.15), 0.72, Vector3(o * 0.85, -0.45, -0.3)]


func _by_corner(id: String) -> Array:
	var s := corner_of(id)
	var c := Vector3(s * 1.075, 0, -1.02)
	var spot := Vector3(s * 0.60, 0, -0.46)      # (nearer, and his helmet is in the wall as he bends)
	return [spot, rad_to_deg(atan2(c.x - spot.x, c.z - spot.z)), lift.to_global(c + Vector3(0, 0.45, 0))]


## Into his corner with it.
func lean(id: String, s := "l") -> void:
	if not has(id):
		return
	var m: VetLiftMan = lift.man[id]
	var t: Kit.Thing = loose[id]
	var by := _by_corner(id)
	m.take()
	m.look(by[2], 0.4)
	m.walk(by[0], by[1], 0.85)
	await lift._sleep(0.55)
	t.put(m.rig.global_transform * m.rig.gun_node().transform)
	t.node.visible = true
	m.rig.gun_away = true
	at[id] = "corner"
	m.hand(s, _on_pole(m, t, s), 0.16)
	m.base(idle(id), 0.55)
	t.go(func(): return lift.global_transform * corner(corner_of(id)), 0.95, Vector3(0, 0.05, 0))
	m.sink(Vector3(0, -0.23, 0.02), 0.85)
	m.turn("chest", Vector3(14, 0, 0), 0.8)
	m.turn("spine", Vector3(14, 0, 0), 0.8)
	await lift._sleep(0.93)
	Sfx.play_from("rack_grab", lift, t.now.origin, -14.0, 0.0, 0.8)
	m.let_go(s, 0.55, 0.08)
	m.sink(Vector3.ZERO, 0.7)
	m.turn("chest", Vector3.ZERO, 0.7)
	m.turn("spine", Vector3.ZERO, 0.7)
	await lift._sleep(0.40)


## And out of it again. from: whose place it stands in (his own).
func fetch(id: String, from := "", by_way := []) -> void:
	if has(id):
		return
	var whose := id if from == "" else from
	var m: VetLiftMan = lift.man[id]
	var t: Kit.Thing = loose[whose]
	var by := _by_corner(whose)
	m.take()
	m.look(by[2], 0.4)
	if by_way.is_empty():
		m.walk(by[0], by[1], 0.95)
		await lift._sleep(0.72)
	else:
		await lift._go(id, by_way, by[0], by[1])
	var s := "l"
	m.sink(Vector3(0, -0.23, 0.02), 0.6)
	m.turn("chest", Vector3(14, 0, 0), 0.6)
	m.turn("spine", Vector3(14, 0, 0), 0.6)
	m.hand(s, _on_pole(m, t, s), 0.62, Vector3(0, 0.05, 0.02))
	await lift._sleep(0.64)
	Sfx.play_from("rack_grab", lift, t.now.origin, -12.0, 0.0, 0.95)
	at[id] = "hands"
	m.base(idle(id), 0.35)
	m.sink(Vector3.ZERO, 0.8)
	m.turn("chest", Vector3.ZERO, 0.8)
	m.turn("spine", Vector3.ZERO, 0.8)
	t.go(func(): return m.rig.global_transform * m.rig.gun_held(), 0.75, Vector3(0, 0.03, 0))
	await lift._sleep(0.42)
	m.let_go(s, 0.34)
	await lift._sleep(0.36)
	t.node.visible = false
	m.rig.gun_away = false
	Sfx.play_from("rifle_check", lift, m.rig.position + Vector3(0, 1.2, 0), -18.0)
