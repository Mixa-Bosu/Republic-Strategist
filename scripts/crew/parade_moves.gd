class_name ParadeMoves
extends RefCounted
## What a man does for an officer who comes by. Three moves, each by itself,
## for any figure wherever he stands:
##   brace()       the rifle in his hands up before him, his heels together (GunBrace)
##   helmet(true)  his helmet off and under his left arm, standing or walking (HelmetArm)
##   salute()      with it there, his right hand to his brow
##   ease()        rifle or hand down again
## He does them once he stands; if he has to go he lets the rifle or his hand
## down on the way. The rifle is a DC-15S, what everybody has aboard.
## In a story they are [brace ID], [helmet ID arm] and [salute ID] (LiveStage).
## Anywhere else one line does it: ParadeMoves.on_rig(rig).brace()

const BRACES := 1.6            # seconds he holds it at least, once he's there
const SALUTES := 1.3
const NEAR := 4.5              # metres: whoever it's for is still going by
const GOES := 0.3              # m/s: slower than that, they've stopped to talk
const MOST := 7.0              # and seconds he does it at most
const LAGS := 0.75             # seconds: some let go this much later than others, so that no two do it as one

var rig: TrooperRig
var body: CrewBody
var gun: GunBrace
var hat: HelmetArm
var stands := true             # not on his way anywhere: whoever walks him says so
var on_feet := true            # nor on a seat
var whom := Vector3.INF        # where whoever it's for is (the space he stands in): he stays like that till they're past
var _next := ""                # what he'll do once he stands
var _pace := 1.0
var _for := 0.0                # seconds he holds it still
var _held := 0.0
var _late := 0.0               # seconds until he begins
var _lag := 0.0                # ... and until he lets go, once it's time to
var _whom_was := Vector3.INF
var _whom_goes := 0.0
var _hands: SkeletonModifier3D

static var _turns := 0


func _init(r: TrooperRig, b: CrewBody) -> void:
	rig = r
	body = b


## For a figure nobody else does this for: from now on it's seen to every frame.
static func on_rig(r: TrooperRig) -> ParadeMoves:
	if r.has_meta("parade_moves"):
		var had: ParadeMoves = r.get_meta("parade_moves")
		had._finds_body()
		return had
	var p := ParadeMoves.new(r, null)
	r.set_meta("parade_moves", p)
	var runs := Runs.new()
	runs.moves = p
	r.add_child(runs)
	p._finds_body()
	return p


## What poses his body, and right behind it what has his hands for this.
func _finds_body() -> void:
	if body != null and is_instance_valid(body) and not body.is_queued_for_deletion() and _hands != null and is_instance_valid(_hands):
		return
	body = null
	for n in rig.skeleton().get_children():
		if n is CrewBody and not n.is_queued_for_deletion():
			body = n
	if body == null:
		body = CrewBody.on_rig(rig)
	if _hands == null or not is_instance_valid(_hands):
		_hands = Hands.new()
		_hands.moves = self
		rig.skeleton().add_child(_hands)
	rig.skeleton().move_child(_hands, body.get_index() + (1 if _hands.get_index() > body.get_index() else 0))


class Runs extends Node:
	const STANDS := [0.93, 0.18]     # how high his hips are at least (1: with his legs straight), and metres they're off his boots at most
	var moves: ParadeMoves

	func _process(delta: float) -> void:
		moves._finds_body()
		moves.stands = not moves.body.walking
		moves.on_feet = _on_his_feet(moves.body)
		moves.tick(delta)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DISABLED:
			moves.reset()       # (nobody sees him: he won't be in the middle of it when they do again)

	## His hips up over his boots, the way his clip has him: he doesn't sit, or lean on a wall.
	func _on_his_feet(b: CrewBody) -> bool:
		if b.legs != null or b.lying != null or b.afloor or b.still:
			return false
		var sk := moves.rig.skeleton()
		var up := sk.global_basis.inverse() * Vector3.UP
		var i: int = moves.rig._bone.pelvis
		var hips := sk.get_bone_global_pose(i).origin
		var boots := (sk.get_bone_global_pose(moves.rig._bone.l_foot).origin + sk.get_bone_global_pose(moves.rig._bone.r_foot).origin) * 0.5
		var off := hips - boots
		var high := hips.dot(up) / sk.get_bone_global_rest(i).origin.dot(up)
		return high > STANDS[0] and (off - up * off.dot(up) / up.length_squared()).length() < float(STANDS[1]) * moves.rig.size()


class Hands extends SkeletonModifier3D:
	var moves: ParadeMoves

	func _process_modification_with_delta(delta: float) -> void:
		if not moves.has_hat() and moves.rig.gun_node() != null and not (is_instance_valid(moves.body) and moves.body.after.is_valid()):
			moves.rig.gun_follow()
		if not moves.busy() and not moves.has_hat():
			return
		moves.apply(delta)


## For `secs` and until whoever it's for is past (INF: until `ease`), and not
## before `late` seconds. False: his hands aren't on a DC-15S (the other
## blasters are too long or too short for it), or he has his helmet under his arm.
func brace(secs := BRACES, pace := 1.0, late := 0.0) -> bool:
	if not _can("brace"):
		return false
	if gun == null:
		gun = GunBrace.new(rig)
	return _will("brace", secs, pace, late)


## The same with his bare hand. False: his helmet isn't under his arm, or there's a rifle in that hand.
func salute(secs := SALUTES, pace := 1.0, late := 0.0) -> bool:
	if not _can("salute"):
		return false
	return _will("salute", secs, pace, late)


func _can(what: String) -> bool:
	if what == "brace":
		return not has_hat() and _gun_ready() and rig.gun == ""
	return has_hat() and not _gun_ready()


## Under his arm with it, or back on his head. False: he has none that comes off.
func helmet(under_arm: bool) -> bool:
	_next = ""
	if gun != null and under_arm:
		gun.down()
	if not under_arm:
		if has_hat():
			hat.gone()
		return true
	if hat == null:
		hat = HelmetArm.new(rig)
	hat.body = body if is_instance_valid(body) else null
	return hat.take()


func ease(late := 0.0) -> void:
	_next = ""
	if late <= 0.0:
		_lowers()
	else:
		_for = 0.0
		_held = MOST
		_lag = late


## All of it at once: he's somewhere else, in another picture.
func reset() -> void:
	_next = ""
	_whom_was = Vector3.INF
	_whom_goes = 0.0
	if gun != null:
		gun.over()
	if hat != null:
		hat.over()


func _lowers() -> void:
	if gun != null:
		gun.down()
	if hat != null:
		hat.salute(false)


func has_hat() -> bool:
	return hat != null and hat.on


## He's doing one of them, or on his way there.
func raised() -> bool:
	return gun != null and gun.on or hat != null and hat.salutes


func busy() -> bool:
	return gun != null and gun.busy() or hat != null and hat.up > 0.0


## Seconds until he can set off.
func left() -> float:
	var secs := gun.left() if gun != null else 0.0
	return maxf(secs, 0.5 * smoothstep(0.0, 1.0, hat.up)) if hat != null else secs


func _gun_ready() -> bool:
	return rig.armed and rig.gun_node() != null and rig.gun_node().visible and rig.slung < 0.5


func _will(what: String, secs: float, pace: float, late: float) -> bool:
	_for = secs
	_held = 0.0
	_late = late
	_turns += 1
	_lag = LAGS * fposmod(_turns * 0.618, 1.0)
	_pace = pace
	_next = what
	if stands and late <= 0.0:
		_begins()
	return true


## (Still busy with the last one, he starts it a little later.)
func _begins() -> void:
	if not _can(_next):
		_next = ""         # (he's been given something else to hold since)
	elif _next == "brace":
		if gun.up(_pace):
			_next = ""
	else:
		hat.quick = _pace * randf_range(0.93, 1.06)
		hat.salute()
		_next = ""


## Each frame before he's posed.
func tick(delta: float) -> void:
	if not is_instance_valid(body):
		body = null
	_late -= delta
	if whom != Vector3.INF and _whom_was != Vector3.INF:
		var v := Vector2(whom.x - _whom_was.x, whom.z - _whom_was.z).length() / maxf(delta, 0.001)
		_whom_goes = lerpf(_whom_goes, minf(v, 4.0), 1.0 - exp(-5.0 * delta))
	_whom_was = whom
	if not stands or hat != null and hat.salutes and not _can("salute"):
		_lowers()
	if _next != "" and stands and _late <= 0.0:
		_begins()
	if gun != null:
		gun.body = body
		gun.on_feet = on_feet
		if gun.on and gun.t > GunBrace.UP and _is_done(delta):
			gun.down()
		gun.tick(delta)
	if hat != null:
		hat.body = body
		hat.on_feet = on_feet
		if hat.salutes and hat.up >= 1.0 and _is_done(delta):
			hat.salute(false)
		hat.tick(delta)


func _is_done(delta: float) -> bool:
	_for -= delta
	_held += delta
	if _for > 0.0 or _held <= MOST and _goes_by():
		return false
	_lag -= delta
	return _lag <= 0.0


func _goes_by() -> bool:
	return whom != Vector3.INF and _whom_goes > GOES and Vector2(whom.x - rig.position.x, whom.z - rig.position.z).length() < NEAR


## After everything else that poses him.
func apply(delta: float) -> void:
	if gun != null:
		gun.apply()
	if hat != null:
		hat.apply(delta)
