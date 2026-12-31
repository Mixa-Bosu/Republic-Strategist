class_name CrewBody
extends SkeletonModifier3D
## What no clip can know about a clone who moves about a real room. It has the
## last word on his skeleton, after his clips:
##
## - a boot that's down stays where it is on the deck, however he turns or
##   slides or changes clips. When it's too far from where he now stands he
##   picks it up and takes a step, one foot at a time. So he sets off, stops
##   and gets up off a bench on his own feet;
## - he turns round the way people do: his head goes first, then his shoulders;
##   the foot on that side opens out, the other comes round the front of it, and
##   his hips follow his feet, his arms a moment behind;
## - and he stays upright over his own two boots all the way round, and when he's
##   stood still or has just said something: standing clips lean back with the
##   hips pushed out, and only a man on a seat or against a wall may do that;
## - no boot goes through the deck;
## - he looks where he's going before he turns there, and at whoever's
##   talking to him, with his eyes, neck and shoulders;
## - he bends forward to get up and to sit down.
##
## CrewWalk says what he's doing; this only needs his rig's place from it.

const FAR := 0.13             # metres his boot may be from where it belongs
const ROUND := 0.5            # and radians
const DOWN := 0.026           # a sole this near the deck is on it
const REACH := 0.997          # his leg never quite locks
const STANDS := 0.998         # how nearly straight the straighter one is as he stands
const STEPS := 0.988          # and as he steps round on the spot: his knees give first, or they'd snap forward
const NOT_STRAIGHT := 0.016    # metres short of its full length from where on it only gets there little by little
const WOUND := 0.8            # radians a boot stays behind him before it swivels on its ball
const UNWINDS := 1.2          # radians a second at which one that came down further round than that does
const TALL := [-4.0, 3.0, 2.0]   # degrees his back may lean on his feet: back, forward, to a side
const GIVES := 0.22          # ... and how much of what's past that he keeps while he stands
const NOD := [0.75, 0.16]     # a nod: seconds, and radians his head dips
const KEEPS_UP := 25.0        # 1/s: how closely the length of his strides follows his speed
const LETS_GO := 10.0         # how quickly a boot that's up is back where his clip has it (a spring's pull)
const HIPS := 18.0            # the same for his hips, to where his legs need them
const KNEE := 0.2              # radians his knee may bend off its hinge before his whole leg turns with it
const PICKS_UP := 0.05        # metres a boot is picked up for the first step of a walk
const PICKS_UP_RUN := 0.08    # and of a run
const NEARLY := 0.55          # how far through a step on the spot he waits for it before he sets off on the other
const BREAKS_OFF := 0.3       # seconds till a boot that sets off out of such a step is only as high as his walk has it
const PUSHES := 0.55          # metres from where his clip has it that the boot he pushes off with may stay
const LANDS := 0.06           # metres off the deck a boot may be to be stood on at once as he stops
const HEEL := 0.06            # metres from his ankle back to his heel, and on to his toes
const TOES := 0.17
const BALL := 0.11
const HANGS := "rifle_idle"    # the clip that has him two centimetres off the deck
const NECK := [0.8, 0.25]     # radians his face turns off his chest freely, and how much further it gives after that
const CRANE := 1.15           # radians his neck bends off his chest at most, whichever way, for a look (his clip alone may go further)
## A shake of his head that's meant to be seen, by the clip it goes with: degrees
## to a side, seconds, how many times there and back. (On their own the clips
## turn a head three to eight degrees, and once.)
const SHAKES := {"gest/annoyed_shake": [17.0, 2.1, 2.5], "gest/shake": [13.0, 1.5, 2.0], "gest/thoughtful_shake": [10.0, 2.2, 2.0]}
const CHUCKLE := [0.2, 0.06, 0.075, 0.12, 0.13]    # a chuckle: seconds a "hm", and radians: his back bows for it, and with each; his shoulders lift with each; his chin's down
const LOOKS := 7.0            # how quickly he looks round at something (a spring's pull: about half a second)
const KEEPS := Vector3(0.92, 0.5, 0.7)   # how much of the looking about in his clip (to a side, down, tipped) he leaves out while he talks to somebody
const BENDS := 16.0           # how quickly his back follows (`bow`)
const AROUND := 0.45          # radians his shoulders come round if he looks over one of them
const STOOD := 0.62           # how much his hips keep over his boots when he only stands there
const HEELS := 0.165          # metres between his ankles with his heels together
const TOES_OUT := 0.24        # radians each boot is turned out then
const SWINGS := 0.42          # seconds the one he stands on takes to come round on its heel
const EVENS := 1.6            # 1 / seconds: what's slower than that in his clip goes at attention. He still breathes
## His weight from one leg onto the other (`shift`): how much of the way from the
## middle of his boots to one of them his hips go and metres at most, radians
## the hip he stands on is higher, how far his shoulders come round with it and
## tip back the other way, and how quickly (a spring's pull: a good second).
const SHIFTS := [0.34, 0.052, 0.085, 0.14, 0.03, 4.0]
## One hand goes along with his words (`has_word`): where his palm is from his
## shoulder (out from him, up, ahead), seconds up and down again, metres and
## seconds of the little beats in it. His elbow stays at his side and it never
## comes over his chest: a word with one hand, no waving.
const WORD := [Vector3(0.045, -0.36, 0.30), 0.85, 1.05, 0.02, 1.15]
## A look away while he thinks what to say, or as he listens: radians to a side and down, seconds.
const ASIDE := [0.62, 0.1, 1.15]

var rig: TrooperRig
var walking := false          # his clip takes the steps
var in_step := true           # and it's one whose steps we know: his left heel lands at `lands`
var lands := 0.0              # (0 in tools/bake_walks.gd's walks)
var runs_on: Array = []       # running: when in his clip (0 to 1) his left boot lands and leaves the deck, and his right
var stride := 1.0             # of his clip's own
var still := false            # no steps now (his weight's on a seat)
var gaze := Vector3.INF       # what he looks at (world)
var bow := 0.0                # degrees he's to be bent forward
var upright := false          # he's on his feet with nothing to lean on
var leans := false            # he runs bent forward, and stays so
var swing := 0.0              # radians his shoulders are turned to his left (after something beside him)
var dip := 0.0                # and tipped to his left
var tilt := Vector2.ZERO      # radians his head is turned to his left, and down, over and above what he looks at
var sat := false              # he sits, and somebody talks to him: if that's behind him, he looks round over his shoulder
var afloor := false           # he's down on the deck, or jumping: his boots go where his clip has them
var lying: CrewRest           # he's in bed: that has the last word on him
var legs: RefCounted          # what has his hips and his legs instead: getting in to a mess table (CrewBench), sweeping (CrewBroom)
var loose := false            # his arms hang free, to swing as he turns
var floor_at := Callable()    # how high the floor is at an (x, z), where it isn't level: a ramp, a step
var across := 0.0             # metres: off an edge no higher than this he may stand with his heel up on it and his toes down (a plank in the mud, no stairs)
var climbs := 0.5             # metres: a floor further up or down than this is none he steps onto (a steep stair has the next one higher)
var after := Callable()       # what has his hands once he's posed: after.call(delta)
var braced := 0.0             # 0 to 1, at attention: his hips and his chest square to the way he faces, his back straight, his chin level (GunBrace)
var waits := false            # his boots stay where they are: he's about to bring his heels together
var onto_right := 0.0         # 0 to 1: his weight goes onto his right boot, for the left one to leave the deck
var proud := 0.0              # and radians his chest is out for it
var head := Transform3D.IDENTITY   # from his model at rest to where his head is now (world)
var back := Transform3D.IDENTITY   # and his chest, with what's on his back

var _feet: Array = []
var _hip := Vector3.ZERO      # how far his hips have given, for his legs to reach
var _hip_v := Vector3.ZERO
var _look := Vector2.ZERO     # yaw and pitch of his head, radians
var _look_v := Vector2.ZERO   # and how fast that's changing
var _side := 0.0              # over which shoulder that is (1: his left)
var _around := 0.0            # radians his shoulders have come round with it, and how fast
var _around_v := 0.0
var _came := 0.0              # radians he turned in this frame
var _nod := 0.0               # what's left of a nod, 1 to 0
var _chuckle := -1.0          # seconds into a chuckle, -1: he isn't
var _chuckles := 4            # how many times his shoulders go
var _shake: Array = []        # [how far, how long, how often, seconds he's been at it]
var _long := 1.0              # how long his strides are now (`stride`, eased), and how fast that's changing
var _long_v := 0.0
var _long_in := 0.0           # seconds till it follows closely
var _long_of := 0             # what he went at a frame ago: 0 he stood, 1 and 2 a walk, 3 a run
var _ran := 0.0               # seconds he still counts as fresh out of a run
var _aloft := 0.0             # metres his clip has him off the deck after it
var _hangs := 0.0             # seconds he's been in that one
var _walked := false          # his clip took the steps a frame ago
var _was := Transform3D.IDENTITY
var _vel := Vector3.ZERO
var _spin := 0.0
var _calm := 0.0
var _bent := 0.0              # how far he is by now (nobody's back is there at once), and how fast that changes
var _bent_v := 0.0
var _fresh := true
var _last_f := 0               # the frame he was last posed in
var _pelvis := -1
var _neck: Array = []         # [bone, share of the look]
var _clip_neck: Array[Quaternion] = []    # those bones as the clip has them ...
var _full_neck: Array[Quaternion] = []    # ... and with all of the look
var _back := -1
var _arms: Array = []         # [upper arm, forearm] of each
var _lead := 0.0              # radians his shoulders are ahead of his hips
var _drag := 0.0              # and his arms behind them
var _drag_v := 0.0
var _tall := 0.0              # how upright he's holding himself, 0 to 1
var _soft := 0.0              # how much his knees give for a step on the spot
var _centre := 0.0            # and how much his hips keep over his boots
var _onto := 0.0              # which leg he has his weight on: 1 his left, -1 his right, 0 both
var _opens := 0.0             # and how far his shoulders are round to his left with it (radians)
var _stance := Vector2.ZERO   # where those two are now, and how fast they change
var _stance_v := Vector2.ZERO
var _spine := -1
var _word := {}               # his hand in what he says: {s, i, t, secs, at, seed}
var _talks := CrewHands.new()
var _aside := Vector3.ZERO    # a look away: yaw, pitch, and the seconds it still lasts
var _give := 0.0              # how much of a lean his clip may keep past that (a gesture's)
var _once := 0.0              # he's in the middle of a one-off move: ducking, laughing
var _over := Vector3.ZERO     # the place over his boots (world)
var _far_out: Foot            # a boot he can't reach from where his hips are
var _turn := {}               # the turn he's in: {by, secs, t, steps}
var _heels := false           # his heels are together (`heels`)
var _second := []             # the boot that goes once the other one's down for it, and its seconds
var _held := []               # at attention: how his hips, his chest and his head are turned in his clip (his own space), evened out


class Foot:
	var thigh := -1
	var calf := -1
	var foot := -1
	var toe := -1
	var side := 1.0
	var heel := Vector3.ZERO      # under it, in the foot's own frame
	var ball := Vector3.ZERO
	var tip := Vector3.ZERO       # and in the toes'
	var hinge := Vector3.ZERO     # what his knee bends about, in his thigh's own frame
	var front := Vector3.ZERO     # and where it points
	var off := Vector3.ZERO       # what's added to the clip's, to keep it where it is
	var turn := 0.0
	var off_v := Vector3.ZERO     # how fast those two are changing: he lets go of the deck at that speed
	var turn_v := 0.0
	var wound := WOUND            # how far behind him it may be now: down it came further round than that, and swivels in
	var on := -1                  # what he's on: 0 his heel, 1 the ball, -1 in the air
	var pin := Vector3.ZERO
	var pin_yaw := 0.0
	var step := -1.0              # how far through a step, 0 to 1
	var takes := 0.35
	var high := 0.05
	var from_off := Vector3.ZERO
	var from_turn := 0.0
	var round := false            # it goes round him: from one way he faced to another
	var from_way := 0.0
	var by := 0.0
	var wide := 1.0               # how far apart he lands them
	var at := Vector3.ZERO        # where his ankle came out (world)
	var was := Vector3.ZERO       # and where the clip had it a frame ago
	var stops := false            # it's the one he had in the air as he stopped
	var goes := Vector3.ZERO      # how fast his clip moves it over the deck
	var low := 0.0                # how far off the deck his clip has it
	var down := false             # it's on the deck, whether he stands on it yet or not
	var stands := Vector3.ZERO    # where his ankle was when it came down
	var spot := Vector3.ZERO      # where he sets that one down
	var deck := 0.0               # how high the floor is under this one
	var under_him := 0.0          # and under the man
	var slope := 0.0              # and how much that has its toes up (radians)
	var stood := true             # it was on the deck as he set off, and has yet to come down again
	var up_at := -1.0             # how far through his walk it left it then
	var bends := 0.0              # radians its heel is kept back as he pushes off
	var phase := 0.0              # where in its step it was a frame ago (from landing to landing, running)
	var up := 0.0                 # metres it's held higher for that
	var steps := Vector3.ZERO     # what a step on the spot gives it: metres up, radians its heel is up, metres his hips make way
	var broke := Vector3.ZERO     # what it had of that when he set off in the middle of one ...
	var breaks := 0.0             # ... and seconds till that's gone
	var beside := Vector3.ZERO    # so far beside where his walk has it he sets it down, if it was nearly down as he set off (INF: to be seen)
	var way := 0.0                # which way it pointed a frame ago, if it stood where it belongs
	var home := Vector2.INF       # where it belongs with his heels together (his own space) ...
	var home_way := 0.0           # ... and how far its toes are to his left
	var other_way := 0.0          # radians that is off the way his clip has it
	var moved := false            # that has just changed
	var called := 0.0             # seconds it has to get there: it goes now
	var drills := false           # that's the step it's taking
	var from_deck := 0.0          # how high the floor was where that step began
	var swings := 0.0             # radians it is off that as it comes round on its heel ...
	var swung := INF              # ... and how far through that it is


static func on_rig(r: TrooperRig, old: CrewBody = null) -> CrewBody:
	var sk := r.skeleton()
	if sk == null:
		return null
	var b := CrewBody.new()
	b.rig = r
	b._learn(sk)
	if old != null and is_instance_valid(old) and old._feet.size() == b._feet.size():
		# The same man in another helmet: his boots stay where they were.
		for i in b._feet.size():
			for k in ["off", "turn", "off_v", "turn_v", "on", "pin", "pin_yaw", "step", "takes", "high", "from_off", "from_turn", "round", "from_way", "by", "wide", "at"]:
				(b._feet[i] as Foot).set(k, (old._feet[i] as Foot).get(k))
		b._was = old._was
		b._last_f = old._last_f
		b._look = old._look
		b._look_v = old._look_v
		b._bent = old._bent
		b._bent_v = old._bent_v
		b._fresh = old._fresh
		b.walking = old.walking
		b.legs = old.legs
		b._turn = old._turn
		for k in ["_onto", "_opens", "_stance", "_stance_v", "_word", "_talks", "_aside"]:
			b.set(k, old.get(k))
	for c in sk.get_children():
		if c is CrewBody:
			c.free()   # (he's worn this helmet before)
	sk.add_child(b)
	CrewFlow.on_rig(r, old.rig.flow if old != null and is_instance_valid(old) and is_instance_valid(old.rig) else null)
	return b


func _learn(sk: Skeleton3D) -> void:
	var to_rig: Transform3D = rig._to_model
	var find := func(want: String) -> int:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).ends_with("Bip01_" + want):
				return i
		return -1
	for S in ["L", "R"]:
		var f := Foot.new()
		f.thigh = find.call(S + "_Thigh")
		f.calf = find.call(S + "_Calf")
		f.foot = find.call(S + "_Foot")
		f.toe = find.call(S + "_Toe0")
		if mini(mini(f.thigh, f.calf), mini(f.foot, f.toe)) < 0:
			_feet.clear()
			return
		f.side = 1.0 if S == "L" else -1.0
		var foot := to_rig * sk.get_bone_global_rest(f.foot)
		var toe := to_rig * sk.get_bone_global_rest(f.toe)
		f.heel = foot.affine_inverse() * Vector3(foot.origin.x, 0, foot.origin.z - 0.07)
		f.ball = foot.affine_inverse() * Vector3(toe.origin.x, 0, toe.origin.z - 0.03)
		f.tip = toe.affine_inverse() * Vector3(toe.origin.x, 0, toe.origin.z + 0.05)
		var thigh := (to_rig * sk.get_bone_global_rest(f.thigh)).basis.orthonormalized().inverse()
		f.hinge = thigh * Vector3.RIGHT
		f.front = thigh * Vector3.BACK
		_feet.append(f)
		_arms.append([find.call(S + "_UpperArm"), find.call(S + "_Forearm"), find.call(S + "_Clavicle")])
	_pelvis = find.call("Pelvis")
	_back = find.call("Spine1")
	_spine = find.call("Spine")
	for e in [["Spine2", 0.12], ["Spine4", 0.13], ["Neck1", 0.3], ["Head1", 0.45]]:
		var i: int = find.call(e[0])
		if i >= 0:
			_neck.append([i, e[1]])


## He's been put somewhere else: nothing holds him where he was.
func reset() -> void:
	_fresh = true
	_look = Vector2.ZERO
	_look_v = Vector2.ZERO
	_around = 0.0
	_around_v = 0.0
	_turn = {}
	_lead = 0.0
	_drag = 0.0
	_drag_v = 0.0
	_tall = 0.0
	_once = 0.0
	_centre = 0.0
	_chuckle = -1.0
	_onto = 0.0
	_opens = 0.0
	_stance = Vector2.ZERO
	_stance_v = Vector2.ZERO
	_word = {}
	_talks = CrewHands.new()
	_aside = Vector3.ZERO
	bow = 0.0
	swing = 0.0
	dip = 0.0
	tilt = Vector2.ZERO
	legs = null
	still = false
	braced = 0.0
	onto_right = 0.0
	proud = 0.0
	waits = false
	_heels = false
	_held = []
	_second = []
	for f: Foot in _feet:
		f.home = Vector2.INF
		f.moved = false
		f.called = 0.0
		f.drills = false
		f.swung = INF


## What he stands on has moved, and he with it (somebody moved his rig as well):
## his boots go along, he didn't take a step.
func carried(by: Vector3) -> void:
	_was.origin += by
	for f: Foot in _feet:
		f.pin += by
		f.stands += by
		f.spot += by
		f.was += by
		f.at += by
		f.deck += by.y
		f.under_him += by.y


## The middle of his two feet on the deck (world), where he'd stand up.
func over_feet() -> Vector3:
	var a := rig.global_position + rig.global_basis.z.normalized() * 0.475   # (where they are when he sits)
	if not _feet.is_empty() and not _fresh:
		var b: Vector3 = (_feet[0].at + _feet[1].at) * 0.5 - rig.global_basis.z.normalized() * 0.035
		if _flat(b - rig.global_position).length() < 0.7:
			a = b
	return Vector3(a.x, rig.global_position.y, a.z)


## Which foot should go first as he sets off: the one that's further from
## where he stands now. In the middle of a step it's the one that's up, or the
## other one if that's nearly down again.
func left_first() -> bool:
	if _feet.is_empty():
		return randf() < 0.5
	var l: Foot = _feet[0]
	var r: Foot = _feet[1]
	if l.step >= 0.0 or r.step >= 0.0:
		return (l.step >= r.step) == (maxf(l.step, r.step) < NEARLY)
	var a := l.off.length() / FAR + absf(l.turn) / ROUND
	var b := r.off.length() / FAR + absf(r.turn) / ROUND
	return a > b if absf(a - b) > 0.1 else randf() < 0.5


## He's about to turn on the spot, `by` radians (left is more) in `secs`: which
## boot goes when, and which way he'll be facing when it lands.
func turn(by: float, secs: float) -> void:
	_turn = {}
	if _feet.is_empty() or absf(by) < 0.42:
		return   # (his boots sort that out themselves)
	var first := 0 if by > 0.0 else 1
	var here := _yaw(rig.global_basis)
	var steps := []
	if absf(by) < 1.9:
		steps = [[first, 0.07, 0.46, by * 1.04], [1 - first, 0.46, 0.92, by]]
	else:
		steps = [[first, 0.05, 0.36, by * 0.54], [1 - first, 0.36, 0.77, by * 0.95], [first, 0.77, 1.0, by]]
	if _vel.length() > 0.35:
		# Still walking up: the boot that's behind comes through into the turn.
		var back := rig.global_transform.affine_inverse()
		var trail := 0 if (back * (_feet[0] as Foot).at).z < (back * (_feet[1] as Foot).at).z else 1
		if trail == first:
			steps[0][1] = 0.0
			steps[0][2] = float(steps[0][2]) - 0.05
		else:
			steps = [[trail, 0.0, 0.3, by * 0.3], [first, 0.3, 0.66, by * 0.88], [trail, 0.66, 1.0, by]]
	elif (_feet[first] as Foot).step < 0.0 and (_feet[1 - first] as Foot).step >= 0.0:
		# (a boot that's in the air already goes first)
		steps = [[1 - first, 0.0, 0.4, by * (0.55 if absf(by) >= 1.9 else 0.8)], [first, 0.4, 0.74, by], [1 - first, 0.74, 0.98, by]]
	for s in steps:
		s[3] = here + float(s[3])
	_turn = {"by": by, "secs": secs, "t": 0.0, "steps": steps}


## His heels together: his left boot comes in beside his right one, in `takes`
## seconds. Or it goes back out to where his clip has it.
func heels(together: bool, takes := 0.34) -> void:
	if together == _heels or _feet.is_empty() or _fresh:
		return
	_heels = together
	_second = []
	var l: Foot = _feet[0]
	var r: Foot = _feet[1]
	var first := l
	if not together:
		l.home = Vector2.INF
		r.home = Vector2.INF
		# (the one he stands on comes round on its heel again)
		r.swings = wrapf(r.turn + r.other_way, -PI, PI)
		r.swung = 0.0
		_second = [r, takes]
	else:
		var me := rig.global_transform.orthonormalized()
		r.home_way = -TOES_OUT
		l.home_way = TOES_OUT
		# (it stays where it is, only its toes come round on the heel)
		var to := _yaw(me.basis) + r.home_way
		r.swings = angle_difference(to, r.way + r.turn)
		r.swung = 0.0
		var back := Vector3(0.0, 0.0, -0.07)
		var at := me.affine_inverse() * (r.at + back.rotated(Vector3.UP, to + r.swings) - back.rotated(Vector3.UP, to))
		r.home = Vector2(at.x, at.z)
		var aside := _on_one_level(me, r.home)
		if aside != 0.0:
			# (not with one boot up on a kerb: both go, the one that makes room first)
			r.home.x += aside
			r.swung = INF
			first = r if aside < 0.0 else l
			_second = [l if first == r else r, takes]
		l.home = r.home + Vector2(HEELS * rig.size(), 0.0)
	l.moved = true
	r.moved = true
	first.called = takes


## Metres to his left (or right: less than 0) from where he has both boots on
## the same floor with his right ankle there and his heels together.
func _on_one_level(me: Transform3D, ankle: Vector2) -> float:
	if not floor_at.is_valid():
		return 0.0
	for i in 17:
		var aside := 0.03 * ceilf(i * 0.5) * (1.0 if i % 2 else -1.0)
		var least := INF
		var most := -INF
		for x: float in [-0.045, 0.045, HEELS * rig.size() - 0.045, HEELS * rig.size() + 0.045]:
			for z: float in [-HEEL, (TOES - HEEL) * 0.5, TOES]:
				var p := me * Vector3(ankle.x + aside + x, 0.0, ankle.y + z)
				var h := float(floor_at.call(Vector2(p.x, p.z)))
				least = minf(least, h)
				most = maxf(most, h)
		if most - least < 0.02:
			return aside
	return 0.0


## Is a boot of his in the air?
func stepping() -> bool:
	return _feet.any(func(f: Foot): return f.step >= 0.0)


## ... or are his hips still coming to rest after it?
func settled() -> bool:
	return not stepping() and _hip_v.length() < 0.1


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or rig == null or _feet.is_empty() or delta <= 0.0:
		return
	if lying != null:
		_fresh = true
		lying.pose(sk, self, delta)
		return
	var me := rig.global_transform
	# (nobody saw him for a while, and nothing here ran: he starts afresh)
	if Engine.get_process_frames() - _last_f > 3:
		_fresh = true
		_chuckle = -1.0
	_last_f = Engine.get_process_frames()
	if _fresh:
		_was = me
		_vel = Vector3.ZERO
		_spin = 0.0
		_hip = Vector3.ZERO
		for f: Foot in _feet:
			f.off = Vector3.ZERO
			f.turn = 0.0
			f.off_v = Vector3.ZERO
			f.turn_v = 0.0
			f.on = -1
			f.step = -1.0
			f.breaks = 0.0
			f.beside = Vector3.ZERO
			f.moved = false
			f.called = 0.0
			f.drills = false
			f.swung = INF
	# How he's moving, for where the next step should land.
	var k := 1.0 - exp(-14.0 * delta)
	_vel = _vel.lerp((me.origin - _was.origin) / delta, k)
	_came = angle_difference(_yaw(_was.basis), _yaw(me.basis))
	_spin = lerpf(_spin, _came / delta, k)
	_was = me
	if not _turn.is_empty():
		_turn.t += delta / float(_turn.secs)
		if (float(_turn.t) >= 1.0 and (_turn.steps as Array).is_empty()) or float(_turn.t) > 1.3 or walking or still:
			_turn = {}
	_calm = _calm + delta if _vel.length() < 0.05 and absf(_spin) < 0.12 else 0.0
	# (up straight quickly, and back to how he stands in his own time)
	var turns := not still and not walking and (not _turn.is_empty() or absf(_spin) > 0.35)
	var stands := (upright or braced > 0.0) and not still and not walking
	_tall = move_toward(_tall, 1.0 if turns or walking and not leans or stands else 0.0, delta * (5.0 if turns or walking else 0.9))
	_centre = move_toward(_centre, 1.0 if turns else (lerpf(STOOD, 1.0, braced) if stands else 0.0), delta * (7.0 if turns else (3.0 if walking else 1.4)))
	_give = move_toward(_give, 0.0 if turns or walking else GIVES, delta)
	_once = move_toward(_once, 1.0 if rig._gesture_left > 0.0 else 0.0, delta * 6.0)
	if _fresh and stands:
		_tall = 1.0
		_centre = STOOD
	_bend(sk, me, delta)
	if legs != null:
		legs.pose(sk, self, delta)
		_over = _flat(sk.global_transform * sk.get_bone_global_pose(_pelvis).origin)
		_walked = false
	else:
		_legs(sk, me, delta)
	_fresh = false
	head = rig.bone_moved("head")
	back = rig.bone_moved("chest")
	if after.is_valid():
		after.call(delta)
		if not _word.is_empty():      # (his hands have something else to do now)
			_word = {}
			_talks = CrewHands.new()
	elif not _word.is_empty():
		_hand_talks(sk, me, delta)


## Where a thing off his rig (TrooperRig.take_off) is while he wears it.
func worn(thing: Node3D, part: String) -> Transform3D:
	return (head if part == "helmet" else back) * Transform3D(Basis.IDENTITY, thing.get_meta("off"))


## The same for his helmet before it's a thing by itself: the foot of it.
func worn_shape(_part: String) -> Transform3D:
	return head * Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0.0))


func chest_bone() -> int:
	return _neck[0][0] if not _neck.is_empty() else -1


static func _yaw(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


## From nothing up to 1 and back to nothing, without a jerk anywhere.
static func up_and_down(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 16.0 * u * u * (1.0 - u) * (1.0 - u)


## How far through the air a boot is, 0 on the deck to 1 (it leaves that at `leaves`).
static func _in_air(u: float, leaves: float) -> float:
	return 0.0 if u < leaves else (u - leaves) / maxf(0.001, 1.0 - leaves)


## With his head only, while his hands are full.
func nod() -> void:
	if _nod <= 0.0:
		_nod = 1.0


## He takes his weight over onto his other leg, as people do while they stand
## and talk. His boots stay where they are. Now and then he comes to stand on
## both.
func shift() -> void:
	var way := -signf(_onto) if _onto != 0.0 else (1.0 if randf() < 0.5 else -1.0)
	_onto = 0.0 if _onto != 0.0 and randf() < 0.2 else way * randf_range(0.75, 1.0)
	_opens = (-signf(_opens) if _opens != 0.0 else way) * randf_range(0.5, 1.0) * float(SHIFTS[3])


## On his way there: it gets going and comes to rest slowly.
func _shifts(delta: float) -> void:
	var stands := upright and not walking and not still and not afloor and legs == null
	if not stands or braced > 0.0:
		_onto = 0.0
		_opens = 0.0
	# (turning round he has both his feet to see to)
	var off := _stance - (Vector2(_onto, _opens) if _turn.is_empty() else Vector2.ZERO)
	var pull: float = SHIFTS[5] if stands else SHIFTS[5] * 2.0
	var goes := (_stance_v + pull * off) * delta
	var left := exp(-pull * delta)
	_stance += (off + goes) * left - off
	_stance_v = (_stance_v - pull * goes) * left


## He has the word for `secs`. With an arm hanging free, a hand goes along with
## it every other time or so; or he looks away for a moment first, or just nods.
## (Never the same thing twice running.)
func has_word(secs: float) -> void:
	var ways := ["aside", "nod"].filter(func(w): return w != _last_way)
	if _last_way != "hand" and _hand_free() and randf() < 0.85:
		ways = ["hand"]
	_last_way = ways.pick_random()
	match _last_way:
		"hand":
			var i := randi() % 2 if _word.is_empty() else int(_word.i)
			_word = {"i": i, "s": "l" if i == 0 else "r", "t": float(_word.get("t", 0.0)), "secs": float(_word.get("t", 0.0)) + clampf(secs, 1.5, 3.4),
				"at": (WORD[0] as Vector3) + Vector3(randf_range(-0.02, 0.05), randf_range(-0.05, 0.03), randf_range(-0.05, 0.02)), "seed": randf() * TAU}
		"aside":
			look_aside()
		"nod":
			nod()


## Somebody else has it: he nods to that, looks off for a moment, or does nothing.
func listens() -> void:
	var u := randf()
	if u < 0.4:
		nod()
	elif u < 0.65:
		look_aside()


func look_aside() -> void:
	if _aside.z <= 0.0:
		_aside = Vector3((1.0 if randf() < 0.5 else -1.0) * float(ASIDE[0]) * randf_range(0.7, 1.0), float(ASIDE[1]) * randf_range(-0.6, 1.4), float(ASIDE[2]) * randf_range(0.8, 1.3))


var _last_way := ""


func _hand_free() -> bool:
	return loose and upright and not walking and not afloor and legs == null and not after.is_valid() and _arms.size() == 2 \
		and rig.flow != null and rig.flow.clip != "gest/idle_sad" and rig.flow.head_only() and not rig.flow.placed()


## Up off his side as he begins, a few small beats that die away, and down again
## when he's done. (His clip still has the rest of that arm.)
func _hand_talks(sk: Skeleton3D, me: Transform3D, delta: float) -> void:
	_word.t += delta
	var t: float = _word.t
	var s: String = _word.s
	if t < float(_word.secs) and _hand_free():
		var out := 1.0 if s == "l" else -1.0
		var shoulder := me.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(_arms[_word.i][0]).origin)
		var beats := smoothstep(float(WORD[1]) * 0.6, float(WORD[1]) * 1.3, t) * (1.0 - 0.7 * smoothstep(0.8, 3.0, t))
		var u := TAU * t / float(WORD[4]) + float(_word.seed)
		var at: Vector3 = _word.at
		at += Vector3(0.5 * sin(u * 0.63 + 1.0), sin(u), 0.7 * sin(u * 0.63)) * float(WORD[3]) * beats
		var opens := 0.16 * sin(u * 0.63 + 0.4) * beats
		_talks.on(s, "word", [shoulder + Vector3(at.x * out, at.y, at.z), Vector3((-0.32 + opens) * out, 0.12 + 0.12 * sin(u) * beats, 1.0),
			Vector3((-0.75 - opens) * out, 0.62 + opens, 0.05), 0.24], float(WORD[1]))
	elif _talks.holds(s) != "":
		_talks.free_up([s])
		_talks.takes_longer(s, float(WORD[2]))
		_word.over = t + float(WORD[2]) + 0.05
	_talks.apply(rig, delta, {"word": Vector3(0.3, -0.85, -0.45)})
	if t > float(_word.get("over", INF)):
		_word = {}


## No, with his head: SHAKES has how.
func shake(clip: String) -> void:
	if SHAKES.has(clip) and _shake.is_empty():
		_shake = (SHAKES[clip] as Array).duplicate()
		_shake.append(0.0)


## Where that has his face now, radians to his left: it gets going, the second
## time is the widest, and it dies away.
func _shaken(delta: float) -> float:
	if _shake.is_empty():
		return 0.0
	_shake[3] += delta
	var u: float = _shake[3] / _shake[1]
	if u >= 1.0:
		_shake = []
		return 0.0
	var part := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.45, 1.0, u))
	return deg_to_rad(_shake[0]) * part * sin(TAU * float(_shake[2]) * u)


## A chuckle to himself: his chest and shoulders go with every "hm", his chin
## comes down for it, and it dies away. Voice's "chuckle" sounds have a "hm"
## every CHUCKLE[0] seconds.
func chuckle(times := 5) -> void:
	_chuckle = 0.0
	_chuckles = times


## Where it has him now: [how far into it he is, this "hm"], 0 to 1.
func _chuckling(delta: float) -> Vector2:
	if _chuckle < 0.0:
		return Vector2.ZERO
	_chuckle += delta
	var long := _chuckles * float(CHUCKLE[0])
	if _chuckle > long + 0.9:
		_chuckle = -1.0
		return Vector2.ZERO
	var u := _chuckle / float(CHUCKLE[0])
	var each := (0.5 - 0.5 * cos(TAU * u)) * pow(0.86, u) if u < _chuckles else 0.0
	return Vector2(smoothstep(0.0, 0.28, _chuckle) * (1.0 - smoothstep(long * 0.7, long + 0.85, _chuckle)), each)


func _chuckles_by(sk: Skeleton3D, world: Quaternion, me: Transform3D, c: Vector2) -> void:
	if c == Vector2.ZERO or _back < 0:
		return
	_twist(sk, world, _back, Quaternion(me.basis.x.normalized(), float(CHUCKLE[1]) * c.x + float(CHUCKLE[2]) * c.y))
	var ahead := me.basis.z.normalized()
	for i in _arms.size():
		if int(_arms[i][0]) >= 0 and int(_arms[i][2]) >= 0:
			var by := (float(CHUCKLE[3]) * c.y + 0.02 * c.x) * (1.0 if i == 0 else -1.0)
			_twist(sk, world, _arms[i][2], Quaternion(ahead, by))
			_twist(sk, world, _arms[i][0], Quaternion(ahead, -by))      # (his arm only hangs from it)


## Turn a bone and all it carries about an axis of the world.
static func _twist(sk: Skeleton3D, world: Quaternion, bone: int, by: Quaternion) -> void:
	var up := sk.get_bone_parent(bone)
	var pq := world * sk.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else world
	sk.set_bone_pose_rotation(bone, (pq.inverse() * by * pq * sk.get_bone_pose_rotation(bone)).normalized())


# ---------------------------------------------------------------- his back and his head

func _bend(sk: Skeleton3D, me: Transform3D, delta: float) -> void:
	var world := sk.global_transform.basis.get_rotation_quaternion()
	_straighten(sk, world, me)
	_square(sk, world, me, delta)
	_shifts(delta)
	if _fresh:
		_bent = bow
		_bent_v = 0.0
	var short := _bent - bow
	var on := (_bent_v + BENDS * short) * delta
	var left := exp(-BENDS * delta)
	_bent = bow + (short + on) * left
	_bent_v = (_bent_v - BENDS * on) * left
	if absf(_bent) > 0.1 and _back >= 0:
		_twist(sk, world, _back, Quaternion(me.basis.x.normalized(), deg_to_rad(_bent)))
	var turned := swing + _stance.y
	var tipped := dip + float(SHIFTS[4]) * _stance.x
	if absf(turned) + absf(tipped) > 0.004 and _neck.size() > 1:
		var part := Quaternion(me.basis.z.normalized(), -tipped / 3.0) * Quaternion(Vector3.UP, turned / 3.0)
		for b in [_back, _neck[0][0], _neck[1][0]]:
			if b >= 0:
				_twist(sk, world, b, part)
	_shoulders(sk, world, me, delta)
	var laughs := _chuckling(delta)
	_chuckles_by(sk, world, me, laughs)
	var dt := minf(delta, 0.05)
	var want := Vector2.ZERO
	var round := 0.0
	if not sat:
		_side = 0.0      # (each talk picks its own shoulder)
	if gaze != Vector3.INF and not _neck.is_empty():
		var head := sk.global_transform * sk.get_bone_global_pose(_neck[-1][0]).origin
		var to := me.basis.orthonormalized().inverse() * (gaze - head)
		var yaw := atan2(to.x, to.z)
		if _flat(to).length() > 0.25 and (absf(yaw) < 2.3 or sat):
			if sat:
				# (right behind him it stays the same shoulder)
				if absf(yaw) < 2.6 or absf(_around) < 0.05:
					_side = signf(yaw)
				elif yaw * _side < 0.0:
					yaw += TAU * _side
				round = _side * AROUND * smoothstep(1.1, 2.2, absf(yaw))
			var past := yaw - _lead - turned - _around
			if not _fresh:
				# (he turns under it: his eyes stay where they are, they don't swing past)
				_look.x -= _came * (1.0 - smoothstep(0.7, 1.9, absf(past)))
			want = Vector2(clampf(past, -1.25, 1.25), clampf(atan2(-to.y, _flat(to).length()), -0.4, 0.45))
	if _aside.z > 0.0:
		_aside.z -= delta
		if gaze != Vector3.INF and not walking and _turn.is_empty():
			want = Vector2(clampf(want.x + _aside.x, -1.25, 1.25), clampf(want.y + _aside.y, -0.4, 0.45))
	_around_v += ((round - _around) * 20.0 - _around_v * 9.0) * dt
	_around += _around_v * dt
	if absf(_around) > 0.004 and _neck.size() > 1:
		var share := Quaternion(Vector3.UP, _around / 3.0)
		for b in [_back, _neck[0][0], _neck[1][0]]:
			if b >= 0:
				_twist(sk, world, b, share)
	# (his head has weight: it gets going, and it comes to rest)
	_look_v += ((want - _look) * LOOKS * LOOKS - _look_v * 2.0 * LOOKS) * dt
	_look += _look_v * dt
	_nod = maxf(0.0, _nod - delta / float(NOD[0]))
	# (a clip that looks about does so round whoever he's talking to)
	var keeps := rig.flow.strays.clampf(-1.2, 1.2) * KEEPS * (1.0 - braced) if rig.flow != null else Vector3.ZERO
	var yaws := _look.x - keeps.x + _shaken(delta) + tilt.x
	var nod := _look.y + tilt.y - keeps.y - deg_to_rad(_bent) * 0.55 + float(NOD[1]) * up_and_down(_nod) + float(CHUCKLE[4]) * (laughs.x - 0.35 * laughs.y)
	if absf(yaws) + absf(nod) + absf(keeps.z) < 0.01:
		return
	yaws = _as_far(sk, world, me, yaws)
	_clip_neck.resize(_neck.size())
	_full_neck.resize(_neck.size())
	for i in _neck.size():
		_clip_neck[i] = sk.get_bone_pose_rotation(_neck[i][0])
	for e in _neck:
		_twist(sk, world, e[0], Quaternion(Vector3.UP, yaws * float(e[1])))
	# (up or down the way his face is now, or it tips him sideways)
	var h: int = _neck[-1][0]
	var ahead := world * (sk.get_bone_global_pose(h).basis.get_rotation_quaternion() * sk.get_bone_global_rest(h).basis.get_rotation_quaternion().inverse() * (world.inverse() * me.basis.z.normalized()))
	var level := smoothstep(0.1, 0.6, Vector2(ahead.x, ahead.z).length())      # (doing push-ups he has no up or down)
	if level > 0.0:
		_twist(sk, world, h, Quaternion(ahead.normalized(), keeps.z * level) * Quaternion(Vector3(ahead.z, 0, -ahead.x).normalized(), nod * level))
	_no_further(sk)


## A man bent over his knee has his neck bent back already: looking up at
## somebody on top of that would break it. He looks as far as it goes: CRANE, or
## as far as his clip alone bends it.
func _no_further(sk: Skeleton3D) -> void:
	if _neck.size() < 4 or _crane(sk) <= CRANE:
		return
	for i in _neck.size():
		_full_neck[i] = sk.get_bone_pose_rotation(_neck[i][0])
	_look_part(sk, 0.0)
	var most := maxf(CRANE, _crane(sk) + 0.01)
	_look_part(sk, 1.0)
	if _crane(sk) <= most:
		return
	var part := 0.5
	var step := 0.25
	for k in 6:
		_look_part(sk, part)
		part += step if _crane(sk) <= most else -step
		step *= 0.5


func _look_part(sk: Skeleton3D, part: float) -> void:
	for i in _neck.size():
		sk.set_bone_pose_rotation(_neck[i][0], _clip_neck[i].slerp(_full_neck[i], part))


## How far his head is bent and turned off his chest (radians).
func _crane(sk: Skeleton3D) -> float:
	var c: int = _neck[1][0]
	var h: int = _neck[-1][0]
	var rest := sk.get_bone_global_rest(c).basis.get_rotation_quaternion().inverse() * sk.get_bone_global_rest(h).basis.get_rotation_quaternion()
	return rest.angle_to(sk.get_bone_global_pose(c).basis.get_rotation_quaternion().inverse() * sk.get_bone_global_pose(h).basis.get_rotation_quaternion())


## How far he gets round to it. A man who holds his rifle ready stands with his
## chest half away already: his neck only does what is left.
func _as_far(sk: Skeleton3D, world: Quaternion, me: Transform3D, yaws: float) -> float:
	if _neck.size() < 4:
		return yaws
	var fronts: Array[Vector3] = []
	for b in [_neck[-1][0], _neck[1][0]]:
		var v := world * (sk.get_bone_global_pose(b).basis.get_rotation_quaternion() * sk.get_bone_global_rest(b).basis.get_rotation_quaternion().inverse() * (world.inverse() * me.basis.z.normalized()))
		fronts.append(_flat(v))
	# (lying down, or bent right over, there is no left or right to speak of)
	var sure := smoothstep(0.35, 0.7, minf(fronts[0].length(), fronts[1].length()))
	if sure <= 0.0:
		return yaws
	var part := float(_neck[2][1]) + float(_neck[3][1])      # (the rest of it comes out of his back)
	var off := fronts[1].signed_angle_to(fronts[0], Vector3.UP) + yaws * part
	var past := absf(off) - float(NECK[0])
	if past <= 0.0:
		return yaws
	past -= float(NECK[1]) * (1.0 - exp(-past / float(NECK[1])))
	return yaws - signf(off) * past * sure / part


## What his clip leans more than he would on the move comes out of his back,
## his head staying as level as it was.
func _straighten(sk: Skeleton3D, world: Quaternion, me: Transform3D) -> void:
	if _tall < 0.01 or _neck.size() < 4 or _back < 0:
		return
	var w := sk.global_transform
	var up := me.basis.orthonormalized().inverse() * (w * sk.get_bone_global_pose(_neck[2][0]).origin - w * sk.get_bone_global_pose(_pelvis).origin)
	var ahead := atan2(up.z, up.y)
	var aside := atan2(up.x, up.y)
	var k := smoothstep(0.0, 1.0, _tall) * 1.6   # (it bends above his hips, so a little more)
	# (a man who doubles over laughing means to, and so does one who ducks on the
	# run, to a side too: only a slouch comes out of him)
	var past := maxf(ahead - deg_to_rad(TALL[1]), (absf(aside) - deg_to_rad(TALL[2])) * _once)
	var bows := smoothstep(deg_to_rad(12.0), deg_to_rad(34.0), past) * maxf(minf(_give / GIVES, 1.0), _once)
	k *= (1.0 - _give) * (1.0 - bows)
	var by := Quaternion(me.basis.x.normalized(), (clampf(ahead, deg_to_rad(TALL[0]), deg_to_rad(TALL[1])) - ahead) * k) \
			* Quaternion(me.basis.z.normalized(), (aside - clampf(aside, -deg_to_rad(TALL[2]), deg_to_rad(TALL[2]))) * k)
	if by.get_angle() < 0.004:
		return
	var half := Quaternion.IDENTITY.slerp(by, 0.5)
	_twist(sk, world, _back, half)
	_twist(sk, world, _neck[0][0], half)
	_twist(sk, world, _neck[2][0], half.inverse())
	_twist(sk, world, _neck[3][0], half.inverse())


## At attention: his hips, his chest and his head each come round to the way he
## faces, upright. Only the slow part of what his clip has them turned by goes.
func _square(sk: Skeleton3D, world: Quaternion, me: Transform3D, delta: float) -> void:
	if braced <= 0.001 or _neck.size() < 4 or _back < 0 or _pelvis < 0:
		_held = []
		return
	var facing := me.basis.orthonormalized().get_rotation_quaternion()
	var fresh := _held.is_empty()
	var parts := [[_pelvis, [_pelvis], 0.0], [_neck[1][0], [_back, _neck[0][0], _neck[1][0]], -proud], [_neck[3][0], [_neck[2][0], _neck[3][0]], 0.0]]
	for i in parts.size():
		var bone: int = parts[i][0]
		var now := world * sk.get_bone_global_pose(bone).basis.get_rotation_quaternion() * (world * sk.get_bone_global_rest(bone).basis.get_rotation_quaternion()).inverse()
		now = (facing.inverse() * now * facing).normalized()
		if fresh:
			_held.append(now)
		_held[i] = (_held[i] as Quaternion).slerp(now, 1.0 - exp(-EVENS * delta))
	var under := Quaternion.IDENTITY       # what the part below it has brought it round by
	for i in parts.size():
		var by := (Quaternion(Vector3.RIGHT, parts[i][2]) * (_held[i] as Quaternion).inverse()).normalized()
		by = Quaternion.IDENTITY.slerp(by if by.w >= 0.0 else -by, braced)
		var own := (by * under.inverse()).normalized()
		under = by
		own = Quaternion.IDENTITY.slerp(own if own.w >= 0.0 else -own, 1.0 / (parts[i][1] as Array).size())
		own = facing * own * facing.inverse()
		for b: int in parts[i][1]:
			_twist(sk, world, b, own)


## As he turns: his shoulders ahead of his hips, his arms behind them.
func _shoulders(sk: Skeleton3D, world: Quaternion, me: Transform3D, delta: float) -> void:
	var to := clampf(_spin * 0.09, -0.16, 0.16)
	if not _turn.is_empty():
		var u := float(_turn.t)
		to = clampf(float(_turn.by) * 0.2, -0.28, 0.28) * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.5, 0.95, u))
	_lead = lerpf(_lead, to, 1.0 - exp(-9.0 * delta))
	if absf(_lead) > 0.004:
		var up := Quaternion(Vector3.UP, _lead / 3.0)
		for b in [_back, _neck[0][0], _neck[1][0]]:
			if b >= 0:
				_twist(sk, world, b, up)
	# (a pendulum hung from shoulders that swing round)
	var want := clampf(-(_spin + _lead * 2.0) * 0.05, -0.15, 0.15) if loose and not walking else 0.0
	_drag_v += (70.0 * (want - _drag) - 10.0 * _drag_v) * minf(delta, 0.04)
	_drag += _drag_v * minf(delta, 0.04)
	if absf(_drag) < 0.004:
		return
	var across := me.basis.x.normalized()
	var ahead := me.basis.z.normalized()
	for i in _arms.size():
		var side := 1.0 if i == 0 else -1.0
		if int(_arms[i][0]) < 0:
			continue
		# (behind him on the side that's coming forward, ahead on the other)
		_twist(sk, world, _arms[i][0], Quaternion(across, side * _drag) * Quaternion(ahead, side * absf(_drag) * 0.2))
		if int(_arms[i][1]) >= 0:
			_twist(sk, world, _arms[i][1], Quaternion(across, side * _drag * 0.5))


# ---------------------------------------------------------------- his legs

func _legs(sk: Skeleton3D, me: Transform3D, delta: float) -> void:
	var w := sk.global_transform
	var world := w.basis.get_rotation_quaternion()
	var deck := me.origin.y
	var dt := minf(delta, 0.05)
	var goes_on := stride if walking else 1.0
	var how := (2 if in_step else (1 if runs_on.is_empty() else 3)) if walking else 0
	if walking and not _walked and not afloor:
		# (his first step is as long as that, not as long as his clip's: his boots stay where they are)
		_long = stride
		_long_v = 0.0
		_long_in = 0.0
		for f: Foot in _feet:
			f.moved = not _fresh
			if f.step >= NEARLY:
				if f.stops:
					# (he had only just come to a stand: it comes down where it is)
					f.step = maxf(f.step, 0.7)
					f.spot = f.at
				else:
					f.beside = Vector3.INF
				f.takes = minf(f.takes, 0.14 / maxf(0.01, 1.0 - f.step))
			elif f.step >= 0.0:
				# (the one he's picking up goes on with his walk)
				f.broke = f.steps
				f.breaks = BREAKS_OFF
				f.step = -1.0
				f.drills = false
	elif how != _long_of:
		# (another way of going has strides of another length: over to those in his own time)
		_long_in = 0.5
	_long_of = how
	_long_in = maxf(0.0, _long_in - dt)
	if walking and _long_in <= 0.0:
		var by := (goes_on - _long) * (1.0 - exp(-KEEPS_UP * dt))
		_long_v = by / maxf(dt, 0.001)
		_long += by
	else:
		_long_v += ((goes_on - _long) * 100.0 - _long_v * 20.0) * dt
		_long += _long_v * dt
	if _fresh:
		_long = stride if walking else 1.0
		_long_v = 0.0
	if _heels and (walking or still or afloor):
		# (called away in the middle of it: his boots go on from where they are)
		_heels = false
		for f: Foot in _feet:
			f.home = Vector2.INF
			f.moved = not _fresh
	var goal := []
	for f: Foot in _feet:
		var foot := w * sk.get_bone_global_pose(f.foot)
		var toe := w * sk.get_bone_global_pose(f.toe)
		var at := foot.origin
		at.y -= _aloft
		if absf(_long - 1.0) > 0.001:
			var ahead := me.basis.z.dot(at - me.origin)
			at += me.basis.z * (ahead * (_long - 1.0))
		var moved := at - foot.origin
		var under := [foot * f.heel + moved, foot * f.ball + moved, toe * f.tip + moved]
		var low := minf(minf(under[0].y, under[1].y), under[2].y) - deck
		var yaw := _yaw(foot.basis * Basis(_rest_yaw(sk, f)))
		var lies := foot.basis.get_rotation_quaternion()
		f.other_way = 0.0
		if (f.home != Vector2.INF or braced > 0.0) and not walking:
			var to := yaw
			var there := at
			if f.home != Vector2.INF:
				to = _yaw(me.basis) + f.home_way
				there = me.origin + me.basis.orthonormalized() * Vector3(f.home.x, 0, f.home.y)
				there.y = at.y
				f.other_way = angle_difference(yaw, to)
			lies = Quaternion(Vector3.UP, to - yaw) * lies
			# (and flat on the deck)
			lies = lies.slerp(Quaternion(Vector3.UP, to) * _rest_yaw(sk, f).inverse(), braced)
			var goes := lies * foot.basis.get_rotation_quaternion().inverse()
			var lowest := INF
			for p in 3:
				under[p] = there + goes * (under[p] - at)
				lowest = minf(lowest, under[p].y)
			var down_by := (lowest - deck) * braced
			there.y -= down_by
			for p in 3:
				under[p].y -= down_by
			at = there
			yaw = to
		if f.moved:
			# (where it belongs is elsewhere now, it itself is where it was)
			f.off += _flat(f.was - at)
			f.from_off += _flat(f.was - at)
			f.turn += angle_difference(yaw, f.way)
			f.from_turn += angle_difference(yaw, f.way)
			f.moved = false
		if f.called > 0.0:
			if f.step < 0.0:
				_begin_step(f, f.called, 0.032)
				f.drills = true
				f.from_deck = f.deck
			f.called = 0.0
		f.way = yaw
		var on := (0 if under[0].y < under[1].y - 0.012 else 1) if low < DOWN else -1
		var clear := 0.0
		var pushes := false
		if not walking:
			f.stood = true
			f.up_at = -1.0
		if walking and in_step:
			var u := fposmod(rig.clip_phase() - lands - (0.0 if f.side > 0.0 else 0.5), 1.0)
			on = -1 if u < 0.04 or u > 0.55 else (0 if u < 0.1 else 1)
			if f.stood and on < 0 and f.step < 0.0:
				# (from standing his first steps are short, and his clip's boot
				# would hardly leave the deck: he picks it up)
				u += 1.0 if u < 0.04 else 0.0
				if f.up_at < 0.0:
					f.up_at = minf(u, 0.9)
				clear = PICKS_UP * up_and_down(pow(clampf((u - f.up_at) / (1.04 - f.up_at), 0.0, 1.0), 0.45))
				clear *= 1.0 - smoothstep(0.0, clear * 1.5 + 0.001, low)
			elif f.up_at >= 0.0 and on >= 0:
				f.stood = false
				f.up_at = -1.0
		elif walking and runs_on.size() == 4:
			var i := 0 if f.side > 0.0 else 2
			var u := fposmod(rig.clip_phase() - float(runs_on[i]), 1.0)
			var leaves := fposmod(float(runs_on[i + 1]) - float(runs_on[i]), 1.0)
			on = 1 if u < leaves and low < 0.07 else -1
			# (it comes down once the last of its swing is over, and goes as
			# soon as his clip takes it on: held longer it jerks at his hip)
			var fast := _flat(at - f.was).dot(_flat(_vel).normalized()) / delta
			if on >= 0 and f.on < 0 and (u > leaves * 0.6 or fast > maxf(0.5, _vel.length() * 0.45)):
				on = -1
			elif on >= 0 and f.on >= 0 and (f.off.length() > 0.1 or u > leaves * 0.55 and (f.off.length() > 0.07 or fast > maxf(0.4, _vel.length() * 0.25))):
				on = -1
			if f.stood:
				# (from standing his run begins with both of them in the air: the one that lands last
				# stays and pushes him off till the other's down, and each is picked up, not dragged)
				var u2 := fposmod(rig.clip_phase() - float(runs_on[2 - i]), 1.0)
				var in_air := _in_air(u, leaves)
				var its := _in_air(u2, fposmod(float(runs_on[3 - i]) - float(runs_on[2 - i]), 1.0))
				if f.up_at >= 0.0:
					on = -1
					if u < f.phase - 0.5:
						f.stood = false
						f.up_at = -1.0
				elif in_air < its and low < DOWN * 3.0 and f.off.length() < PUSHES:
					on = 1
					pushes = true
				elif on < 0:
					f.up_at = minf(u, 0.9)
				if f.up_at >= 0.0:
					clear = PICKS_UP_RUN * up_and_down(pow(clampf((u - f.up_at) / (1.0 - f.up_at), 0.0, 1.0), 0.6))
					clear *= 1.0 - smoothstep(0.0, clear * 1.5 + 0.001, low)
				f.phase = u
		elif walking and on >= 0 and (at - f.was).length() > maxf(0.5, _vel.length() * 0.45) * delta:
			on = -1   # (it's low, but it's on its way forward)
		f.up = lerpf(f.up, clear, 1.0 - exp((-40.0 if walking else -12.0) * delta))
		f.low = low
		f.goes = f.goes.lerp((_flat(at - f.was) / maxf(delta, 0.001)).limit_length(3.0), 1.0 - exp(-25.0 * delta))
		f.was = at
		if afloor:
			on = -1
			f.step = -1.0
		if f.step >= 0.0:
			_take_step(f, delta, me, at)
			if f.beside == Vector3.INF:
				f.beside = _flat(f.at - at - f.off)
			f.off += f.beside
			on = -1
			if f.step >= 1.0:
				f.step = -1.0
				f.drills = false
				on = 1
		if on < 0 and low < LANDS and f.step < 0.0 and _walked and not walking and not still and not afloor and f.low <= _other(f).low:
			# (the lower one of two that are both nearly there: he stands on that one)
			on = 0 if under[0].y < under[1].y - 0.012 else 1
		if _walked and not walking and not still and not afloor and f.on < 0 and f.step < 0.0:
			# He stops with this one in the air: on it goes, to where it belongs.
			# (the further behind him it still is, the higher he brings it up)
			var behind := maxf(0.0, -me.basis.z.dot(at - me.origin))
			_begin_step(f, 0.36, 0.035 + 0.15 * minf(behind, 0.3))
			f.stops = true
		if f.step >= 0.0 and on >= 0:
			on = -1
		if f.swung < 1.0 and not walking:
			f.swung += delta / SWINGS
			on = 0 if f.step < 0.0 else -1
		var off_was := f.off
		var turn_was := f.turn
		if on >= 0:
			var c: Vector3 = under[on]
			if f.on != on:
				# Down (or rolled from his heel to the ball): it stays here.
				f.pin = _out(f, at, c)
				if f.on < 0:
					f.pin_yaw = yaw + f.turn
			if f.swung < INF and not walking:
				f.pin_yaw = yaw + f.swings * (1.0 - TrooperRig.ease(f.swung))
				f.swung = f.swung if f.swung < 1.0 else INF
			f.turn = angle_difference(yaw, f.pin_yaw)
			f.wound = maxf(WOUND, absf(f.turn) if f.on < 0 else f.wound - UNWINDS * dt)
			if absf(f.turn) > f.wound and not walking:
				# (as far round as his hip goes: he swivels on the ball of it)
				f.turn = clampf(f.turn, -f.wound, f.wound)
				f.pin_yaw = yaw + f.turn
			f.off = Vector3.ZERO
			f.off = _flat(f.pin - _out(f, at, c))
			var most := PUSHES if pushes else 0.42
			if f.off.length() > most or absf(f.turn) > 1.5:
				f.off = f.off.limit_length(most)
				f.turn = clampf(f.turn, -1.5, 1.5)
				f.pin = _out(f, at, c)
				f.pin_yaw = yaw + f.turn
		elif f.step < 0.0:
			# (off the deck: on from the way it was moving, back to his clip)
			var pull := LETS_GO if walking else LETS_GO * 0.7
			f.off_v -= (f.off * pull * pull + f.off_v * 2.0 * pull) * dt
			f.off += f.off_v * dt
			f.turn_v -= (f.turn * pull * pull + f.turn_v * 2.0 * pull) * dt
			f.turn += f.turn_v * dt
		if on >= 0 or f.step >= 0.0:
			f.off_v = ((f.off - off_was) / delta).limit_length(3.5 if not runs_on.is_empty() else 1.5)
			f.turn_v = clampf((f.turn - turn_was) / delta, -4.0, 4.0)
		# (running, a boot is on the deck a frame or two before he stands on it)
		var down := on >= 0 or f.down and f.step < 0.0 and low < DOWN + 0.01 and not in_step and runs_on.is_empty()
		if not f.down or not down or _fresh or (at + f.off - f.stands).length() > 0.3:
			f.stands = at + f.off
		f.down = down
		f.on = on
		_floor_under(f, me, foot.basis * Basis(_rest_yaw(sk, f)), delta)
		goal.append([at, lies, under])
	# Out of a run his clip can have both of them off the deck, and one he stands by always has: down he comes.
	_ran = 0.7 if walking and not runs_on.is_empty() else maxf(0.0, _ran - dt)
	var above := _aloft + minf((_feet[0] as Foot).low, (_feet[1] as Foot).low)
	var comes := smoothstep(0.0, 0.3, _ran)
	_hangs = (1.0 if _fresh else _hangs + dt) if not walking and rig.anim == HANGS else 0.0
	comes = maxf(comes, smoothstep(0.2, 0.5, _hangs))
	if not runs_on.is_empty() or comes <= 0.0:
		above = 0.0
	_aloft = 0.0 if still or afloor else lerpf(_aloft, clampf(above, 0.0, 0.1) * comes, 1.0 if _fresh else 1.0 - exp(-14.0 * dt))
	if walking or still or afloor:
		_second = []
		for f: Foot in _feet:
			f.swung = INF
			f.drills = false
	_walked = walking
	var busy := (_feet[0] as Foot).step >= 0.0 or (_feet[1] as Foot).step >= 0.0
	if not _second.is_empty() and not busy and (_feet[0] as Foot).called + (_feet[1] as Foot).called <= 0.0:
		var f: Foot = _second[0]
		if f.home != Vector2.INF or f.off.length() > 0.03:
			f.called = _second[1]
			f.swung = INF
		_second = []
	if not walking and not still and not busy and not afloor:
		if _turn.is_empty():
			if not waits and _second.is_empty() and (_feet[0] as Foot).called + (_feet[1] as Foot).called <= 0.0:
				_next_step()
		else:
			_next_of_turn(me, goal)
	elif still and not busy and _far_out != null:
		# (sitting down, he draws the boot in that's too far out before him:
		# it would pull him off the edge)
		_begin_step(_far_out, 0.34, 0.035)
	_far_out = null

	# Where they come out, and how far his hips must give for that.
	var give := Vector3.DOWN * _aloft
	if absf(_stance.x) > 0.001 and _spine >= 0:
		# (on one leg: his hips are over that boot and higher on that side, the
		# other knee gives, and his back has none of it)
		var tip := Quaternion(me.basis.z.normalized(), float(SHIFTS[2]) * _stance.x)
		_twist(sk, world, _pelvis, tip)
		_twist(sk, world, _spine, tip.inverse())
		var across := _flat(((goal[0][0] as Vector3) + (_feet[0] as Foot).off) - ((goal[1][0] as Vector3) + (_feet[1] as Foot).off))
		give += (across * 0.5 * float(SHIFTS[0])).limit_length(float(SHIFTS[1])) * _stance.x
	var outs := []
	for i in 2:
		var f: Foot = _feet[i]
		var by := Quaternion(Vector3.UP, f.turn)
		var to: Vector3 = goal[i][0] + f.off
		f.steps = Vector3.ZERO
		if f.step >= 0.0:
			f.steps.x = up_and_down(pow(f.step, 0.85)) * f.high
			if f.stops:
				f.steps.x = smoothstep(0.0, 0.3, f.step) * (1.0 - TrooperRig.ease(f.step, 0.55, 1.0)) * f.high
			if f.round:
				# Heel up first, down on the heel again or nearly.
				f.steps.y = 0.42 * up_and_down(f.step / 0.55) - 0.14 * up_and_down((f.step - 0.5) / 0.5)
			# (his weight over the other one)
			f.steps.z = 0.022 * up_and_down(f.step) * (1.0 - _centre)
		if f.breaks > 0.0:
			f.breaks = maxf(0.0, f.breaks - dt * (2.0 if f.on >= 0 else 1.0))
			f.steps += f.broke * smoothstep(0.0, BREAKS_OFF, f.breaks)
		give -= Vector3(me.basis.x.x, 0, me.basis.x.z).normalized() * f.side * f.steps.z
		var lift := f.steps.x
		var low := INF
		for p: Vector3 in goal[i][2]:
			low = minf(low, p.y)
		if low < deck:
			lift += deck - low
		lift += f.up
		to.y += lift + f.deck - deck
		var way := by * (goal[i][1] as Quaternion)
		if absf(f.slope) > 0.001:
			var flat := (me.basis.x * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, f.turn)
			way = Quaternion(flat, -f.slope * (1.0 - smoothstep(0.04, 0.16, low - deck + lift))) * way
		if absf(f.steps.y) > 0.0001:
			var side := (me.basis.x * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, f.turn)
			way = Quaternion(side, f.steps.y) * way
			to.y += maxf(0.0, f.steps.y) * 0.07
		outs.append([to, way])
	# Turning, his hips keep to the middle of his boots, nearer the one he's on.
	var onto := 0.5
	for i in 2:
		var f: Foot = _feet[i]
		if f.step >= 0.0:
			onto += (0.2 if i == 0 else -0.2) * up_and_down(f.step)
	onto = lerpf(onto, 0.85, onto_right)
	var mid := _flat((outs[0][0] as Vector3).lerp(outs[1][0], onto)) + _flat(me.basis.z).normalized() * 0.045
	_over = mid if _fresh or _centre <= 0.0 else _over.lerp(mid, 1.0 - exp(-12.0 * delta))
	if _centre > 0.0:
		var hips := _flat(w * sk.get_bone_global_pose(_pelvis).origin)
		give += (_over - hips).limit_length(0.3) * smoothstep(0.0, 1.0, _centre)
	var drop := 0.0
	for i in 2:
		var f: Foot = _feet[i]
		var h := w * sk.get_bone_global_pose(f.thigh).origin + give
		var knee := w * sk.get_bone_global_pose(f.calf).origin + give
		var ankle := w * sk.get_bone_global_pose(f.foot).origin + give
		var long := (h.distance_to(knee) + knee.distance_to(ankle)) * REACH
		var d: Vector3 = outs[i][0] - h
		if d.length() > long:
			var side := minf(_flat(d).length(), long * 0.95)
			var less := -d.y - sqrt(long * long - side * side)
			if less > maxf(drop, 0.003) and f.step < 0.0 and f.off.length() > 0.06:
				_far_out = f
			drop = maxf(drop, less)
	give.y -= minf(drop, 0.16 if walking else (0.03 if still else 0.08))
	_soft = move_toward(_soft, 1.0 if busy or not _turn.is_empty() else 0.0, delta * (9.0 if busy or not _turn.is_empty() else 1.6))
	# Standing, up onto his legs: the clips were recorded on somebody with
	# shorter thighs, and with his hips kept over his boots on top of that he
	# stood there half seated. (A man who means to be low stays low.)
	if drop <= 0.0 and _tall > 0.0 and not walking and not still and not afloor:
		var legs_go := []
		var long := 0.0
		for i in 2:
			var f: Foot = _feet[i]
			var h := w * sk.get_bone_global_pose(f.thigh).origin + give
			var knee := w * sk.get_bone_global_pose(f.calf).origin + give
			var ankle := w * sk.get_bone_global_pose(f.foot).origin + give
			long = (h.distance_to(knee) + knee.distance_to(ankle)) * lerpf(STANDS, STEPS, _soft * (1.0 - braced))
			legs_go.append((outs[i][0] as Vector3) - h)
		# One boot ahead of the other: his weight goes to where both legs are
		# as straight, not all of the bend in one knee.
		var one: Vector3 = legs_go[0]
		var two: Vector3 = legs_go[1]
		var apart := _flat(one - two)
		var evens := smoothstep(0.05, 0.14, apart.length()) * (1.0 - absf(_stance.x))      # (unless he stands on one of them)
		if evens > 0.0 and not busy:
			var way := apart.normalized()
			var by := clampf((one.length_squared() - two.length_squared()) / (2.0 * apart.length()), -0.07, 0.07) * evens * _tall
			give += way * by
			one -= way * by
			two -= way * by
		var room := INF
		for i in 2:
			# (closing his heels he comes up or down with the step, not after it)
			if (_feet[i] as Foot).step < 0.0 or (_feet[i] as Foot).drills:
				var d := one if i == 0 else two
				room = minf(room, sqrt(maxf(long * long - _flat(d).length_squared(), 0.0)) + d.y)
		if room > 0.0 and room < INF:
			give.y += minf(room, lerpf(0.07, 0.16, braced)) * lerpf(1.0 - smoothstep(0.09, 0.16, room), 1.0, braced) * _tall
	if _fresh:
		_hip = give
		_hip_v = Vector3.ZERO
	else:
		# (down at once if a leg has to reach, else in their own time)
		# (worked out, not stepped: this quick a spring shudders at 50 frames a second)
		var drills := (_feet[0] as Foot).drills or (_feet[1] as Foot).drills
		var quick := Vector3(HIPS, HIPS * ((1.1 if drills else 2.4) if give.y < _hip.y else (0.7 if drills else 1.0)), HIPS)
		var off := _hip - give
		var goes := (_hip_v + quick * off) * dt
		var left := Vector3(exp(-quick.x * dt), exp(-quick.y * dt), exp(-quick.z * dt))
		_hip = give + (off + goes) * left
		_hip_v = (_hip_v - quick * goes) * left
	if _hip.length() > 0.0005:
		var up := sk.get_bone_parent(_pelvis)
		var pb := (w * sk.get_bone_global_pose(up)).basis if up >= 0 else w.basis
		sk.set_bone_pose_position(_pelvis, sk.get_bone_pose_position(_pelvis) + pb.inverse() * _hip)
	for i in 2:
		var f: Foot = _feet[i]
		f.at = outs[i][0]
		# (on his feet it's this way all the time, or his knees jump as he sets off)
		if not upright and _hip.length() < 0.0005 and f.off.length() < 0.0005 and absf(f.turn) < 0.002 and (outs[i][0] as Vector3).distance_to(w * sk.get_bone_global_pose(f.foot).origin) < 0.0005:
			continue
		_reach(sk, w, world, f, outs[i][0], outs[i][1])
		if f.bends > 0.001 or f.stood and f.on >= 0 and walking and not runs_on.is_empty():
			_pushes_off(sk, w, world, f, me, outs[i], dt)


## Pushing off, his boot is in line with his shin at the most: past that his
## heel stays back, round the tip of it.
func _pushes_off(sk: Skeleton3D, w: Transform3D, world: Quaternion, f: Foot, me: Transform3D, out: Array, dt: float) -> void:
	var side := (me.basis.x * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, f.turn)
	var past := 0.0
	if f.on >= 0 and f.stood and walking:
		var a := w * sk.get_bone_global_pose(f.foot).origin
		var shin := a - w * sk.get_bone_global_pose(f.calf).origin
		var ahead := (w * sk.get_bone_global_pose(f.toe)) * f.tip - a
		past = clampf((shin - side * shin.dot(side)).signed_angle_to(ahead - side * ahead.dot(side), side), 0.0, 0.9)
	f.bends = past if past > f.bends else lerpf(f.bends, past, 1.0 - exp(-15.0 * dt))
	if f.bends <= 0.001:
		return
	var by := Quaternion(side, -f.bends)
	var tip: Vector3 = (w * sk.get_bone_global_pose(f.toe)) * f.tip
	# (his knee has been turned that way already)
	var turned := f.turn
	var other := f.other_way
	f.turn = 0.0
	f.other_way = 0.0
	_reach(sk, w, world, f, tip + by * ((out[0] as Vector3) - tip), by * (out[1] as Quaternion))
	f.turn = turned
	f.other_way = other


## The way his toes point when his foot bone is at rest: its own yaw taken out.
var _rest_way := {}

func _rest_yaw(sk: Skeleton3D, f: Foot) -> Quaternion:
	if not _rest_way.has(f.foot):
		# (the bone's own axes as he stands: undone, z is ahead)
		var b := (rig._to_model * sk.get_bone_global_rest(f.foot)).basis
		_rest_way[f.foot] = b.get_rotation_quaternion().inverse()
	return _rest_way[f.foot]


func _other(f: Foot) -> Foot:
	return _feet[1] if f == _feet[0] else _feet[0]


## How high the floor is under a boot, and how it lies: up a ramp the one ahead
## is higher than he is, with its toes up.
func _floor_under(f: Foot, me: Transform3D, foot: Basis, delta: float) -> void:
	var deck := me.origin.y
	# (high over the deck it needn't mind what's under it)
	var soon := 1.0 if _fresh else 1.0 - exp(-(28.0 if f.down else lerpf(16.0, 2.0, smoothstep(0.06, 0.25, f.low))) * delta)
	if not floor_at.is_valid() or afloor or still:
		f.deck = deck + (0.0 if _fresh else (f.deck - f.under_him) * (1.0 - soon))
		f.under_him = deck
		f.slope *= 1.0 - soon
		return
	var ahead := _flat(foot.z).normalized().rotated(Vector3.UP, 0.0 if f.drills else f.turn)
	var at := f.stands
	var stands := f.down or f.drills
	if f.drills:
		# (to where it's going)
		at -= f.off
	elif not f.down and f.step < 0.0:
		# (where it'll be by the time it has got there)
		at += f.goes.limit_length(3.0) * 0.06
	var h := []
	for far: float in [-HEEL, (TOES - HEEL) * 0.5, TOES, BALL]:
		var p := at + ahead * far
		h.append(float(floor_at.call(Vector2(p.x, p.z))))
	var lie := (float(h[2]) - float(h[0])) / (HEEL + TOES)
	var y := float(h[0]) + lie * HEEL
	var off_it := float(h[0]) - float(h[2])
	if off_it > 0.02 and off_it < across and float(h[0]) - float(h[1]) > 0.02 and (stands or _flat(at - me.origin).dot(_flat(me.basis.z)) > 0.1):
		pass
	elif absf(float(h[1]) - (float(h[0]) + float(h[2])) * 0.5) > 0.02:
		# The edge of a step. Up it goes on the ball of his foot, down it's what's
		# under most of it, and while it's behind him it stays up till it's past.
		y = maxf(h[1], h[3])
		if not stands and _flat(at - me.origin).dot(_flat(me.basis.z)) < 0.1:
			y = maxf(maxf(h[0], h[1]), h[2])
		lie = 0.0
	if absf(y - deck) > climbs:
		y = deck
		lie = 0.0
	if f.drills:
		# Up onto something first and then over it, down from it once it's past the edge.
		var by := absf(y - f.from_deck)
		f.takes = maxf(f.takes, 0.34 + by * 1.6)
		f.deck = lerpf(f.from_deck, y, TrooperRig.ease(f.step, 0.0, 0.7) if y > f.from_deck else TrooperRig.ease(f.step, 0.2, 1.0))
	else:
		f.deck = lerpf(f.deck, y, soon)
	f.under_him = deck
	f.slope = lerpf(f.slope, atan(lie), soon)


## A point under his boot with the boot turned and moved as it is.
static func _out(f: Foot, ankle: Vector3, p: Vector3) -> Vector3:
	return ankle + f.off + (p - ankle).rotated(Vector3.UP, f.turn)


func _take_step(f: Foot, delta: float, me: Transform3D, at: Vector3) -> void:
	f.step = minf(1.0, f.step + delta / f.takes)
	var e := TrooperRig.ease(f.step, 0.06, 0.94)
	# (a little ahead of him if he's still moving)
	var lead := _flat(_vel).limit_length(0.8) * (0.06 if f.round else 0.17)
	if f.round:
		# Round him, not through him: where it'd be if he faced each way between.
		var way := f.from_way + f.by * e
		f.turn = angle_difference(_yaw(me.basis), way)
		var about := _flat(at - me.origin).rotated(Vector3.UP, f.turn) * (lerpf(1.0, f.wide, e) + 0.09 * sin(PI * e))
		f.off = _flat(me.origin - at) + about + f.from_off * (1.0 - e) + lead * e
		return
	if f.stops:
		# His clip still has it on the move when it comes down: he's over the
		# spot it'll be at by then, and sets it down there.
		if f.step < 0.7:
			lead = f.goes * f.takes * (1.0 - f.step) * 0.8
			f.off = f.from_off.lerp(lead, TrooperRig.ease(f.step, 0.0, 0.7))
			f.spot = at + f.off
		else:
			f.off = _flat(f.spot - at)
	else:
		f.off = f.from_off.lerp(lead, e)
	f.turn = lerpf(f.from_turn, clampf(_spin * 0.2, -0.45, 0.45), e)


## The next boot of a turn, when its time has come.
func _next_of_turn(me: Transform3D, goal: Array) -> void:
	var steps: Array = _turn.steps
	if steps.is_empty() or float(_turn.t) < float(steps[0][1]):
		return
	var s: Array = steps.pop_front()
	var f: Foot = _feet[s[0]]
	var here := _yaw(me.basis)
	f.step = 0.0
	f.beside = Vector3.ZERO
	f.round = true
	f.stops = false
	f.takes = maxf(0.24, (float(s[2]) - float(_turn.t)) * float(_turn.secs))
	f.from_way = here + f.turn
	f.by = angle_difference(f.from_way, float(s[3]))
	if signf(f.by) != signf(float(_turn.by)) and absf(f.by) > 2.0:
		f.by += TAU * signf(float(_turn.by))
	f.high = lerpf(0.03, 0.055, clampf(absf(f.by) / 1.5, 0.0, 1.0))
	var at: Vector3 = goal[s[0]][0]
	f.wide = 1.0 if steps.is_empty() else clampf(0.17 / maxf(0.05, _flat(at - me.origin).length()), 1.0, 1.7)
	f.from_off = f.off - (_flat(me.origin - at) + _flat(at - me.origin).rotated(Vector3.UP, f.turn))


## Which boot, if either, is too far from where he now stands.
func _next_step() -> void:
	var worst: Foot = null
	var most := 1.0
	for f: Foot in _feet:
		if f.on < 0:
			return   # (his clip has a foot up)
		var bad := f.off.length() / FAR + absf(f.turn) / ROUND
		if _calm > 0.25:
			bad = maxf(bad, maxf(f.off.length() / 0.065, absf(f.turn) / 0.24))
		# Turning, the foot on that side opens first.
		if signf(_spin) == f.side and absf(_spin) > 0.3:
			bad *= 1.25
		if bad > most:
			most = bad
			worst = f
	if worst == null:
		return
	var far := clampf(worst.off.length() / 0.35 + absf(worst.turn) / 1.6, 0.0, 1.0)
	_begin_step(worst, lerpf(0.3, 0.4, far), lerpf(0.025, 0.075, far))


static func _begin_step(f: Foot, takes: float, high: float) -> void:
	f.step = 0.0
	f.beside = Vector3.ZERO
	f.round = false
	f.takes = takes
	f.high = high
	f.stops = false
	f.from_off = f.off
	f.from_turn = f.turn


## Bend his leg so his ankle's at `to`, his boot turned as asked.
## knee: the way his knee points, if his clip hasn't the say in it, and how
## much it hasn't.
func _reach(sk: Skeleton3D, w: Transform3D, world: Quaternion, f: Foot, to: Vector3, way: Quaternion, knee := Vector3.ZERO, sure := 1.0) -> void:
	var h := w * sk.get_bone_global_pose(f.thigh).origin
	var k := w * sk.get_bone_global_pose(f.calf).origin
	var a := w * sk.get_bone_global_pose(f.foot).origin
	var l1 := h.distance_to(k)
	var l2 := k.distance_to(a)
	var was := (a - h).normalized()
	var pole := (k - h) - was * (k - h).dot(was)
	# (a leg that's nearly straight doesn't say which way it would bend: the way his knee points)
	var bent := smoothstep(0.03, 0.09, pole.length())
	if bent < 1.0:
		var front := world * sk.get_bone_global_pose(f.thigh).basis.get_rotation_quaternion() * f.front
		pole = ((front - was * front.dot(was)).normalized() * 0.09).lerp(pole, bent)
	var turned := f.turn + f.other_way
	pole = pole.rotated(Vector3.UP, turned * 0.55)
	if knee != Vector3.ZERO:
		pole = pole.normalized().slerp(knee, sure)
	var d := to - h
	# (nearly straight, a knee would snap the last of the way: it gets there more and more slowly)
	var short := NOT_STRAIGHT * (1.0 - 0.6 * braced)
	var easy := l1 + l2 - short
	var r := maxf(d.length(), absf(l1 - l2) + 0.02)
	if r > easy:
		r = easy + short * (1.0 - exp((easy - r) / short))
	var dir := d.normalized()
	pole = (pole - dir * pole.dot(dir)).normalized()
	var ang := acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0))
	var t1 := (dir * cos(ang) + pole * sin(ang)).normalized()
	_twist(sk, world, f.thigh, Quaternion(t1, -turned * 0.4) * Quaternion((k - h).normalized(), t1))
	k = w * sk.get_bone_global_pose(f.calf).origin
	var t2 := (h + dir * r - k).normalized()
	# (a knee is a hinge: where his calf goes, the front of his thigh goes too)
	var folds := t2 - t1 * t2.dot(t1)
	if folds.length() > 0.15:
		var on := world * sk.get_bone_global_pose(f.thigh).basis.get_rotation_quaternion() * f.hinge
		var past := (on - t1 * on.dot(t1)).signed_angle_to(t1.cross(folds), t1)
		past = signf(past) * clampf(absf(past) - KNEE, 0.0, 1.2) * smoothstep(0.15, 0.45, folds.length())
		if absf(past) > 0.001:
			_twist(sk, world, f.thigh, Quaternion(t1, past))
	a = w * sk.get_bone_global_pose(f.foot).origin
	_twist(sk, world, f.calf, Quaternion(t2, -turned * 0.35) * Quaternion((a - k).normalized(), t2))
	var pq := world * sk.get_bone_global_pose(f.calf).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(f.foot, (pq.inverse() * way).normalized())
