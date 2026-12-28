class_name LiveDrag
extends Node
## One man pulls another out of somewhere, in a story scene: under the arms,
## backwards, in heaves. The bodies are the battle's own (BodyLayer: `limp` and
## `hands`, battle_view.drag), the way is the scene's. Until somebody comes for
## him he lies there and tries to get up by himself. Both are this one's to move
## from then on; when it's over they stay as they are until finish().
##
## His legs: he squats, takes hold, stands up with him and squats again to put
## him down, all of it one clip ("rescue/grab_man") that is wound to and fro
## here. His boots are his own (Boots): each stays where it is on the deck until
## he steps back with it, so they only go when he does (Casper, Dec 28: "he
## walks in place for a bit, and continues walking once putting him down").
## And he looks: at the man in his arms, and over his shoulder at the way he
## goes ("his head stays straight forward while he walks").

signal over

const PACE := 1.1            # metres a second: he's in a hurry
const REACH := 0.82          # from the hips of the one to the heels of the other
const CLEAR := 1.13          # ... with the other's head flat on the deck, clear of his boots
const LIFT := 1.08           # how far he has his back up off the deck on the way (radians)
const PROPS := 0.6           # ... and while he only has hold of him
const HEAVE := 1.75          # a second
const GRIP := 1.15           # seconds till he has him
const RISE := 0.55           # ... till he's up with him
const LOWER := 0.8           # ... and till he's down again
const CLIP := "rescue/grab_man"
const LEFT := 0.055          # that clip has him standing so far to his left of where he is
const TWIST := 6.0           # ... and his left shoulder so far ahead of the other (degrees)
const STANDS := 0.12         # seconds into that clip: he begins to bend
const SQUATS := 1.2          # ... he's down, his hands at the deck
const PULLS := 2.15          # ... he's half up, his back bent, his knees too
const LOOKS := 2.3           # every so many seconds he looks where he's going
const GLANCE := 0.85         # ... for so long
const NECK := 66.0           # ... and that's how far his neck goes (degrees)
# Where his hips are while he pulls, and while he squats at his head: how high,
# how far behind his boots, how far tipped forward (metres, degrees). The clip
# has his legs nearly straight and his back flat over them, so his backside was
# the highest thing about him (Casper, Dec 28: "so his ass doesnt stick out as
# much"): he sits into it now, knees bent, his back up.
const SITS := Vector3(0.65, -0.03, 20.0)
const DOWN := Vector3(0.42, 0.04, 28.0)
const GRIPS := Vector3(-0.02, 0.16, 0.08)     # where his hands are, from the man's armpits (out, up his back, forward): the straps on his shoulders
const ARMS := 0.97           # how straight his arms may come out before his back goes down with them (1: locked)

var his: LiveMan             # who pulls
var him: LiveMan             # who is pulled
var way := Curve3D.new()
var waits := false
var _mine: Puller
var _theirs: BodyLayer
var _limp := {}
var _t := 0.0
var _stop := 0.0
var _from := Transform3D.IDENTITY
var _a0 := 0.0
var _scrape: DragSound       # him over the deck
var _breath := 0.0
var _was := 0.0              # how far up he had got by himself
var _done := false
var _gone := 0.0             # how far he has pulled him, and how fast it goes
var _phase := 0.0
var _low := 0.0              # 0 to 1: how far he has put him down again


## A man whose boots are where he puts them, whatever he does over them.
class Puller:
	extends BodyLayer
	var stands := ""         # which clip his feet are out of; "": his own
	# What he looks at (world), or null. Not BodyLayer's `look_at`: that turns
	# his face round the upright, and with his back bent right over his face
	# points at the deck, where there is no left or right: it screwed his helmet
	# round to his shoulder blades. From where the clip has it his face goes the
	# shortest way there, as far as a neck goes.
	var eyes_on = null
	var hips = null                  # where his hips go (see SITS), or null: where the clip has them
	var hips_w := 0.0
	var _turned := Vector3.ZERO      # how far it is turned now (an axis times the angle, his own space)
	var _turned_v := Vector3.ZERO

	func _boots_step(sk: Skeleton3D) -> void:
		if boots == null:
			boots = Boots.new(rig as TrooperRig)
		if hips != null and hips_w > 0.0:
			_sit(sk, hips)
		boots.step(sk, dt, stands, false, stands != "", stand_at)

	func _sit(sk: Skeleton3D, to: Vector3) -> void:
		var i := sk.find_bone(VB + "Pelvis")
		if i == -1:
			return
		var own := rig.global_transform.affine_inverse() * sk.global_transform
		var b := own.basis.orthonormalized()
		var x := sk.get_bone_global_pose(i)
		var up := b * (x.basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * (b.inverse() * Vector3.UP))
		var at := own * x.origin
		at = at.lerp(Vector3(LEFT - 0.015, to.x, to.y), hips_w)
		# (his legs go round with his hips, and Boots only sees to where a boot
		# is: they'd tip up on their heels)
		var soles := {}
		for s in ["L_Foot", "R_Foot"]:
			var f := sk.find_bone(VB + s)
			if f != -1:
				soles[f] = sk.get_bone_global_pose(f).basis.get_rotation_quaternion()
		var pa := sk.get_bone_parent(i)
		var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
		sk.set_bone_pose_position(i, px.affine_inverse() * (own.affine_inverse() * at))
		_turn(sk, i, Quaternion((b.inverse() * Vector3.UP).normalized(), deg_to_rad(TWIST) * hips_w) * Quaternion((b.inverse() * Vector3.RIGHT).normalized(), (deg_to_rad(to.z) - atan2(up.z, up.y)) * hips_w))
		for f in soles:
			_set_global(sk, f, soles[f])

	func _process_modification_with_delta(delta: float) -> void:
		super(delta)
		var sk := get_skeleton()
		if sk != null and not hands.is_empty():
			for s in ["L", "R"]:
				_reached = maxf(_reached, _straight(sk, sk.find_bone(VB + s + "_UpperArm"), sk.find_bone(VB + s + "_Forearm"), sk.find_bone(VB + s + "_Hand")) + ARM_BENT - ARMS)
		if sk == null or not is_instance_valid(rig) or _head == -1 or _neck == -1:
			return
		var own := (rig.global_transform.affine_inverse() * sk.global_transform)
		var b := own.basis.orthonormalized()
		var to := Vector3.ZERO
		if eyes_on != null:
			var h := sk.get_bone_global_pose(_head)
			var turn := h.basis.orthonormalized() * sk.get_bone_global_rest(_head).basis.orthonormalized().inverse()
			var face := (b * (turn * (b.inverse() * Vector3(0, 0, 1)))).normalized()
			var want := (rig.global_transform.affine_inverse() * (eyes_on as Vector3) - own * h.origin).normalized()
			var x := face.cross(want)
			if x.length() > 0.001:
				to = x.normalized() * face.angle_to(want)
				# (the clip has his head turned a little already: what counts is
				# how far it ends up off his chest)
				var c := sk.find_bone(VB + "Spine4")
				var chest := b * (sk.get_bone_global_pose(c).basis.orthonormalized() * sk.get_bone_global_rest(c).basis.orthonormalized().inverse()) * b.inverse()
				var now := b * turn * b.inverse()
				var k := 1.0
				while k > 0.05 and (chest.inverse() * (Basis(to.normalized(), to.length() * k) * now)).get_rotation_quaternion().get_angle() > deg_to_rad(NECK):
					k -= 0.05
				to *= k
		var n := maxi(1, ceili(dt / 0.012))
		for i in n:
			_turned_v += ((to - _turned) * 56.0 - _turned_v * 15.0) * (dt / n)
			_turned += _turned_v * (dt / n)
		if _turned.length() > 0.001:
			var q := Quaternion((b.inverse() * _turned).normalized(), _turned.length())
			_turn(sk, _neck, Quaternion.IDENTITY.slerp(q, 0.4))
			_turn(sk, _head, Quaternion.IDENTITY.slerp(q, 0.6))


## `pts`: where the hips of the one who lies there go, from where he lies.
static func lay(up: Node, pulled: LiveMan, pts: Array) -> LiveDrag:
	var d := LiveDrag.new()
	d.him = pulled
	for p in pts:
		d.way.add_point(p)
	up.add_child(d)
	return d


## Somebody has come for him. `waits`: he only takes hold, until it's false.
func by(puller: LiveMan) -> void:
	if his == puller:
		return
	his = puller
	_ours(his)
	_mine = _layer(his, Puller.new())
	_mine.lean_in = 0.5
	_mine.stands = "%s@%s" % [CLIP, PULLS]
	_from = his.rig.transform
	_t = 0.0
	if his.man.flow != null:
		his.man.flow.full = true       # (what he says goes with his head: his hands are taken)
	his.man.play_anim(CLIP, 0.35, 0.0)
	his.man.clip_speed(0.0)


func _ours(m: LiveMan) -> void:
	m.free = true
	m.pose = ""
	if m.body != null:
		m.body.active = false
	if m.running != null:
		m.running.active = false


static func _layer(m: LiveMan, b: BodyLayer) -> BodyLayer:
	m.man.skeleton().add_child(b)
	b.setup(m.man)
	return b


func _ready() -> void:
	_ours(him)
	_theirs = _layer(him, BodyLayer.new())
	_stop = way.get_baked_length()
	var hips := way.sample_baked(0.0)
	var on := way.sample_baked(REACH) - hips
	_a0 = atan2(on.x, on.z)
	_limp = {"at": hips, "head": _a0, "w": 1.0, "lift": 0.0, "slope": 0.0, "sway": 0.0}
	_theirs.limp = _limp
	him.rig.position = hips


func step(delta: float) -> void:
	if his == null:
		# He gets his shoulders off the deck, and that's all he gets.
		_t += delta
		var c := fmod(_t, 3.4)
		_was = 0.2 * smoothstep(0.5, 1.5, c) * (1.0 - smoothstep(1.7, 2.3, c))
		_limp.lift = _was
		_limp.sway = 0.5 * sin(_t * 2.1)
		return
	if not is_instance_valid(his.rig) or not is_instance_valid(_mine):
		return
	_t = _t + delta if not waits else minf(_t + delta, GRIP)
	_breath += delta * 3.0
	var grip := clampf(_t / GRIP, 0.0, 1.0)
	var up := TrooperRig.ease(clampf((_t - GRIP) / RISE, 0.0, 1.0))
	# In heaves: one each step he takes, slower at both ends of the way.
	var left := _stop - _gone
	var before := _gone
	if _t > GRIP + RISE * 0.6 and left > 0.002:
		_phase += delta * HEAVE * TAU
		var fast := PACE * smoothstep(GRIP + RISE * 0.6, GRIP + RISE + 0.5, _t) * smoothstep(-0.05, 0.45, left)
		_gone = minf(_stop, _gone + maxf(0.03, fast * (1.0 - 0.55 * cos(_phase))) * delta)
	elif left <= 0.002:
		_low = minf(1.0, _low + delta / LOWER)
	var end := TrooperRig.ease(_low)
	var held := up * (1.0 - end)
	var a := _way_at(_gone)
	_limp.at = to_place(way.sample_baked(_gone))
	_limp.head = a
	_limp.sway = sin(_phase * 0.5) * held
	_was = lerpf(_was, (PROPS + 0.02 * sin(_breath)) * smoothstep(0.7, 1.0, grip), 1.0 - exp(-5.0 * delta))
	_limp.lift = _was * (1.0 - held) + (LIFT - 0.05 * cos(_phase)) * held
	him.rig.position = way.sample_baked(_gone)

	var q := _at(_gone, lerpf(CLEAR, REACH, held))
	var k := smoothstep(0.0, 0.8, grip)
	his.yaw = lerp_angle(CrewBody._yaw(_from.basis), q.basis.get_euler().y, k)
	his.rig.transform = Transform3D(Basis(Vector3.UP, his.yaw), _from.origin.lerp(q.origin, k))
	# Where his boots go next: a third of a second on from here.
	var goal = null
	if grip < 0.8:
		goal = q
	elif held > 0.05 or _low > 0.0:
		goal = _at(minf(_stop, _gone + PACE * 0.33 * up), lerpf(CLEAR, REACH, held if _low <= 0.0 else 0.0))
	_mine.stand_at = (get_parent() as Node3D).global_transform * (goal as Transform3D) if goal != null else null

	# Down to him, up with him, down again; and with every heave his back goes too.
	var clip := lerpf(STANDS, SQUATS, TrooperRig.ease(clampf(_t / (GRIP * 0.85), 0.0, 1.0)))
	clip += (PULLS - SQUATS) * held + 0.13 * sin(_phase - 0.6) * held + 0.05 * sin(_breath) * (1.0 - held) * grip
	if his.man.playing() != CLIP:
		his.man.play_anim(CLIP, 0.35, 0.0)
		his.man.clip_speed(0.0)
	his.man._player.seek(clip, true)
	_mine.hips = DOWN.lerp(SITS, held) + Vector3(0.03 * sin(_phase - 0.6), 0.0, 3.0 * sin(_phase - 0.6)) * held
	_mine.hips_w = smoothstep(0.1, 0.8, grip)
	_look(held, grip)
	var w := smoothstep(0.35, 0.95, grip)
	var p := _holds()
	if p.size() == 2:
		_mine.hands["l"] = [p[0], w, 0.0]
		_mine.hands["r"] = [p[1], w, 0.0]
	# (The last hand's breadth he only creeps: he has stopped by then.)
	if _scrape == null:
		_scrape = DragSound.new(him.rig)
	if _stop - _gone > 0.08:
		_scrape.slide((_gone - before) / maxf(delta, 0.001), delta)
	else:
		_scrape.stop()
	if _low >= 1.0 and not _done:
		_done = true
		over.emit()


## Where he has him: by the straps on the shoulders of his armour.
func _holds() -> Array:
	var p: Array = _theirs.pits()
	if p.size() < 2:
		return []
	var back := Basis(Vector3.UP, float(_limp.head) + PI) * Basis(Vector3.RIGHT, float(_limp.lift) - PI * 0.5)
	return [p[0] + back * GRIPS, p[1] + back * (GRIPS * Vector3(-1, 1, 1))]


## Which way his head lies, that far along.
func _way_at(s: float) -> float:
	var from := way.sample_baked(s)
	var on := way.sample_baked(minf(_stop, s + REACH)) - from
	if on.length() < 0.35:       # (the last of it: straight on)
		on = way.sample_baked(_stop) - way.sample_baked(_stop - 0.35)
	return lerp_angle(_a0, atan2(on.x, on.z), smoothstep(0.0, 1.1, s))


## Where he stands then, `far` from the other's hips, facing him.
func _at(s: float, far: float) -> Transform3D:
	var a := _way_at(s)
	return Transform3D(Basis(Vector3.UP, a + PI), way.sample_baked(s) + Vector3(sin(a), 0, cos(a)) * far).translated_local(Vector3(-LEFT, 0, 0))


## At the man he has hold of; and, on the move, now and then over his shoulder.
func _look(held: float, grip: float) -> void:
	var c := fmod(maxf(0.0, _t - GRIP - RISE * 0.5), LOOKS)
	if held > 0.5 and c < GLANCE and _t > GRIP and _stop - _gone > 0.5:
		# (the shoulder on the side he turns to)
		var on := _at(minf(_stop, _gone + 1.6), REACH).origin
		var side := (his.rig.transform.affine_inverse() * on).x
		_mine.eyes_on = his.rig.global_transform * Vector3(2.0 if side >= 0.0 else -2.0, 1.15, -0.9)
		return
	var p: Array = _theirs.pits()
	if p.size() == 2 and grip > 0.1:
		_mine.eyes_on = ((p[0] as Vector3) + p[1]) * 0.5 + Vector3(0, 0.05, 0)


## The water gets to him.
func wet(from: Vector3) -> void:
	if is_instance_valid(_mine) and his != null:
		_mine.rock(his.rig.global_position - from, 1.1)


## Where in the world a point of the place is.
func to_place(p: Vector3) -> Vector3:
	return (get_parent() as Node3D).to_global(p)


## Where the chest and the hips of the man on the floor are, in the world
## ([] for anybody else).
func laid(m: LiveMan) -> Array:
	if m != him or not is_instance_valid(_theirs) or not _limp.has("at"):
		return []
	var p: Array = _theirs.pits()
	if p.size() < 2:
		return []
	return [((p[0] as Vector3) + p[1]) * 0.5, _limp.at + Vector3(0, BodyLayer.HIPS_UP, 0)]


## Both are their own men again.
func finish() -> void:
	if _scrape != null:
		_scrape.stop()
	for l: BodyLayer in [_mine, _theirs]:
		if is_instance_valid(l):
			l.queue_free()
	if his != null and his.man != null and his.man.flow != null:
		his.man.flow.full = false
	for m: LiveMan in [his, him]:
		if m == null:
			continue
		if m.man != null:
			m.man.clip_speed(1.0)
		if m.body != null:
			m.body.active = true
		if m.running != null:
			m.running.active = true
	_done = true
	queue_free()
