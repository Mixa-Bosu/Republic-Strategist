class_name CineShuttle
extends RefCounted
## The attack shuttle's scenes.
##
##   embark    the alarm in the hangar, the men taking their weapons off the
##             wall and running aboard, their leader in last to shut the hatch,
##             the pilot at his switches, the leader's helmet and his hand on
##             the handle, and her leaving the hangar: one shot with its own
##             cuts, so that it is one shuttle, one cockpit and the same men
##             from the alarm to the mouth
##   transit   her side on in space, for as long as the fight takes to load
##   land      she sets them down in the prize's hangar
##
## She stands in the ship's own hangar (CineHangar.stage without the
## gunship), nose to the mouth. Everything the men do is planned in HER
## space (AttackShuttle: nose -z, starboard +x, the deck at 0), and they are
## her children: when she trembles and lifts, they go with her.

## Where she stands in the hangar.
const PARK := Vector3(0.0, 0.0, -1.6)
const MOST := 8                ## of a party, its leader with them, that we see board
const CLONE := CineLaat.CLONE

## ---- the cuts (seconds; the ones after "ramp" move with the party)
const T_RACK := 2.3            ## from the alarm to the rack
const RACK_CLOSE := 1.3        ## ... to the close-up of a carbine leaving its pegs
const RACK_T := 2.05           ## ... and on to the ramp
## The rack: when each of its men starts on his carbine (seconds from the
## cut; the first is at it as we cut), and the turn he comes away with. (No two
## of them a whole stride apart, 0.55 s: they ran in the same step.)
const GRABS := [-0.32, 0.15, 0.6, 1.16]
## Who of them has which slot, by how many there are: whoever is last has the
## near one, which the close-up is on, and the last of those times, so that a
## team of four doesn't leave it an empty board.
const RACK_FILE := [[], [3], [1, 3], [0, 2, 3], [0, 1, 2, 3]]
## A man with a launcher to sling is first to the board, and seen from his
## reaching up for it: he starts on it this much later than the first man
## starts on a carbine (who has his hand on it as we cut). The close-up
## begins this long into his taking his carbine after it.
const SWAP_LATE := 0.27
const SWAP_CLOSE := 0.1
## With one such man there: when he and the three others start (each at a moment
## of his own: as he heaves the tube off its pegs one is off past us with his
## carbine, one has his hand on his, and one is still coming in).
const SWAP_GRABS := [0.10, -0.15, 0.30, 1.12]
const SWAP_FOV := 50.0
const SWAP_SLOTS := [3, 1, 2, 0]   ## where the men with launchers stand, the first of them furthest along the board
const SWAP_CLEAR := 0.3        ## how much later a man comes who stands between two of them
const LOWERS := [1.2, 0.35]    ## a long gun comes down this long before he is at his place (a Z-6 while he still faces along the bay: it is as long as she is wide), and is stood on the deck
const HEAVY := 0.86            ## the pace of a man with a Z-6 in his arms
## He comes to the board at a run, and takes two steps to stop at it: slid
## along at a run's end, he would stand in a run's pose until his hand went up.
const RACK_WALK := "stride/stern"
const RACK_WAYS := [{"steps": 1, "v": 2.0}, {"steps": 2, "v": 2.15}, {"steps": 2, "v": 2.05, "walk": "act/walk"}, {"steps": 1, "v": 1.9}]
const RACK_BRAKE := 1.8        ## the two short strides he brakes over (metres)
const RACK_STEP := 0.72        ## a step of his out of the run
## The grab stands on its left boot 0.2 m ahead of where it has him, and the
## stride puts that boot down 0.45 m ahead of him: so the stride ends this
## far short, and he comes in over that boot in the grab's first moments
## (it has the carbine at 0.30 s).
const RACK_SHORT := 0.25
const RACK_COMES := 0.36
const RACK_IN := [3.0, 0.9]    ## his pace as he begins to brake, and as the grab takes him over (m/s)
## ... and is off with it in one go, without coming to attention first: his
## left boot, in at the board, is the one he pushes off from, his right goes
## out and round to where he is bound, and the turn is in those first strides.
## How far round he sets off (degrees to his right), how long he takes to come
## round to that, the pace he is off at, and his first strides: the moment of
## the run they begin at (his left boot down, his right coming through) and how
## much of it goes to a metre at first and at the end of them (seconds). The man
## nearest her nose comes round RACK_NOSE further: the ramp is behind him, not
## off to his side.
const RACK_ROUND := 138.0
const RACK_NOSE := 18.0
const RACK_PIVOT := 0.50
const RACK_OFF := 1.0
const RACK_STRIDE := [0.23, 1.0 / 1.35, 1.0 / 2.7]
## Up the ramp: the first man's boots are on it this long after the cut, the
## next every so often (no two gaps alike).
const FOOT_FIRST := 1.2
const EVERY := 0.5
const GAPS := [0.0, 0.07, -0.05, 0.09, -0.06, 0.04, 0.0]
## How they run (CineHangar.RUNS, for a clone whose clips are the hub's):
## the pace over the deck, and round onto the ramp.
const RUNS := {
	"port": {"clip": "loco/sprint_forward", "pace": 4.9, "turn": 4.1, "v": 6.75},
	"trail": {"clip": "act/run", "pace": 3.9, "turn": 3.5, "v": 4.0},
}
const CARRY := ["port", "trail", "port", "port", "trail", "port", "trail"]
## Where their way comes round to the ramp (her space): they come along the
## deck from the rack, and curve up onto the ramp over its port edge.
const BEND := Vector2(-2.7, -12.45)
const RAMP_ON := Vector2(-0.05, -11.2)
const RAMP_TOP := -9.15
## In her bay: down the middle of it in single file, at a jog, to a few
## steps short of his place, those steps out to it, and round to face
## inboard (the turns are recordings: CineHangar.TURNS). The aisle between
## her seats is 1.4 m wide: two abreast, their shoulders are in the seat
## backs.
## BAY_FILE: how far off her middle line each man runs (to his own side), and
## BAY_WAYS how he comes off his jog at the end of it. BAY_TURN_AT: how far
## off her middle he turns (his place is further out: the turn backs him
## into it). BAY_LOOKS: where his head goes on the way, by man: "handle" up
## at the handle he is making for, "place" down at the deck by his seat,
## "back" over his shoulder at the hatch and the men behind, "deck" at his
## feet over the sill; degrees [down, to his own side] and how long before
## he is at his place it begins and ends.
const JOG := "act/run"
const JOG_PER := 1.0 / 3.3
const BAY_FILE := [0.1, 0.14, 0.06, 0.12, 0.08, 0.13, 0.05]
## How each comes off his jog: the walk, how many steps of it, how long
## they are (of the walk's own: he is braking), and the pace he comes off
## the jog at (of the walk's own: a walk played much faster than it was
## walked is a scurry).
const BAY_WAYS := [
	{"walk": "act/walk", "steps": 2, "step": 0.85, "v": 1.15},
	{"walk": "walk/plain", "steps": 3, "step": 1.0, "v": 1.25},
	{"walk": "stride/stern", "steps": 2, "step": 0.8, "v": 1.05},
	{"walk": "walk/plain", "steps": 2, "step": 0.95, "v": 1.2},
	{"walk": "act/walk", "steps": 3, "step": 0.8, "v": 1.1},
	{"walk": "stride/stern", "steps": 1, "step": 0.85, "v": 1.0},
	{"walk": "walk/plain", "steps": 3, "step": 1.0, "v": 1.3},
]
const BAY_FRONT := 0.8         ## how far ahead of him the last boot of those comes down, of the walk's own
## Seconds of the clip a metre as he comes off the ramp and as he comes off
## the jog (the plain run: strides of 1.05 m and 0.65 m; the soldier's jog,
## whose feet go faster: 0.8 m and 0.5 m).
const BAY_JOG := [1.0 / 3.0, 1.0 / 1.85]
const BAY_JOG_PORT := [1.0 / 3.2, 1.0 / 2.0]
const BAY_COMES_V := 0.8       ## the pace his last step ends at: he is still coming in as he begins to turn
const BAY_COMES := 0.4         ## ... and he is there this long into the turn
const BAY_TURN_AT := 0.4
const BAY_TURN_RATE := 1.55    ## how fast the turn into his place is played
const BAY_TURN_CUT := 0.3      ## ... and how much of its end (he has done turning, he settles) his hand is already going up in
const INSIDE_AFTER := 0.2      ## we go inside this long after the second man is in over the sill
const BAY_LOOKS := [
	{"nod": -15.0, "side": -8.0, "from": 1.7, "to": 0.15},
	{"nod": 13.0, "side": 22.0, "from": 2.2, "to": 0.6},
	{"nod": 2.0, "side": -58.0, "from": 2.6, "to": 1.5},
	{"nod": 16.0, "side": 4.0, "from": 3.0, "to": 1.6},
	{"nod": -12.0, "side": -12.0, "from": 1.4, "to": 0.1},
	{"nod": 9.0, "side": 30.0, "from": 1.9, "to": 0.4},
	{"nod": 4.0, "side": -40.0, "from": 2.4, "to": 1.3},
]
const BAY_FROM := 3            ## the first place they fill (1 and 2 are left for the camera)
const BOSS_PLACE := 12
## Their leader, by the foot of the ramp on its starboard side, facing the
## men as they come (CineHangar's "go, go, go!": the same move).
const BOSS_AT := Vector2(1.55, -12.75)
const BOSS_YAW := -84.0
const BOSS_GO := 0.9           ## he goes himself this long after the last man's boots are on the ramp
## He walks up her ramp (a run that becomes a walk at its top is too sudden):
## the pace he gets up to.
const BOSS_WALK := "stride/stern"
const BOSS_WALKS := 1.55
const BOSS_STEP := 0.72        ## about how long a step he takes (the stride's own are 0.85: he is going up a ramp)
const BOSS_TURN_RATE := 1.3    ## how fast his turn to the box is played
const BOSS_LANDS := 0.34       ## this long into it (seconds) his other boot is round and down
const BOSS_VEER := 34.0        ## how far round to the box his way in has brought him before that turn (degrees), and over
const BOSS_VEERS := 1.5        ## ... how long a bend (metres)
const BOSS_FINDS := 1.15       ## his eyes go to the box this long before he is in over the sill
## The hatch: he presses its button as he comes round to it ("board/
## press_hatch", one move of all of him; it begins this far into the turn
## that brings him to it), it takes this long to shut, and we stay this
## long after.
const PRESS := "board/press_hatch"
const PRESS_FROM := 0.86
const PRESS_SKIPS := 0.04      ## of the move's beginning, where he only settles: he is still coming round
const HATCH_T := 2.3
const HATCH_SEEN := 1.8         ## we watch it come up this long, and go to the pilot as it shuts
const HATCH_BEFORE := 0.8      ## we are at the hatch this long before their leader tops the ramp
## The pilot, the helmet, the handle, the pilot again, the bay as she lifts,
## and the hangar as she goes: how long each is on.
const PILOT_1 := 3.7
## (He wears his helmet from the first, and only secures it here. We cut to
## him with his hands already coming up to it: "board/helmet_seat" from
## HELMET_FROM seconds into it; we leave as his second hand comes off it,
## on its way to his handle.)
const HELMET := 1.7
const SEAT := "board/helmet_seat"
const HELMET_FROM := 0.2
const HANDLE := 1.6
const TAKE := "board/handle_take"
const HOLD := "board/handle_hold"
const HOLD_LOOP := 8.0
const PILOT_2 := 4.55
const PILOT_2_WIDE := 2.15     ## ... of which his finger close up
const LIFT_AT := 4.9           ## she comes off the deck this far into his second shot: we are in her bay by then, and see them take it
const SWAY := 3.1
const LEAVE := 5.85
const LEAVE_FRONT := 3.35      ## of it from before her nose, till she is over us; the rest from behind her, as she goes
const HOVERS := 1.6            ## she hangs this long in that view before she moves
## The alarm: one turn of a beacon, seconds.
const BEACON_T := 1.5
const RED := Color(1.0, 0.10, 0.05)


static func E(t: float, a: float, b: float) -> float:
	return TrooperRig.ease(t, a, b)


## How high what a boot stands on is, under a point of her space: the deck,
## her ramp (it rises from its edges, so that a man coming onto it from the
## side steps up and not through it), her bay floor.
static func ground(x: float, z: float) -> float:
	if z > -9.3:
		return AttackShuttle.FLOOR if absf(x) < 1.12 else 0.0
	if z < -12.5:
		return 0.0
	return AttackShuttle.floor_at(z) * clampf((0.82 - absf(x)) / 0.22, 0.0, 1.0)


## The same for a man's body, not his boots: the ramp's line rounded into
## the deck at its foot and into her floor at its top (her sill is a step of
## 6 cm: taken as it is, he went over it with a jolt at a run).
static func rise(x: float, z: float) -> float:
	if z > -8.6 or z < -13.2:
		return ground(x, z)
	var line := (z + 12.47) * 0.94 / 3.18
	var k := 0.12
	var low := maxf(k - absf(line), 0.0) / k
	line = maxf(line, 0.0) + low * low * k * 0.25
	var high := maxf(k - absf(line - AttackShuttle.FLOOR), 0.0) / k
	line = minf(line, AttackShuttle.FLOOR) - high * high * k * 0.25
	if z >= -9.3:
		return line if absf(x) < 1.12 else 0.0
	return line * clampf((0.82 - absf(x)) / 0.22, 0.0, 1.0)


## How what a boot stands on lies there: along her ramp, level everywhere else.
static func slope(x: float, z: float) -> Basis:
	var on := smoothstep(-12.6, -12.4, z) * (1.0 - smoothstep(-9.42, -9.2, z)) * (1.0 - smoothstep(0.62, 0.82, absf(x)))
	return Basis(Vector3.RIGHT, -atan2(0.94, 3.18) * on) if on > 0.0 else Basis.IDENTITY


static func _at(x: float, z: float, yaw: float, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


## A place of hers as a man's own space there (he faces inboard).
static func place(ship: Node3D, n: int) -> Transform3D:
	var p := AttackShuttle.spot(ship, "Place%d" % n)
	return _at(p.origin.x, p.origin.z, atan2(p.basis.z.x, p.basis.z.z), AttackShuttle.FLOOR)


# ================================================================ the scene's clock

## Everything the men do comes off it (her space).
class Scene extends Node3D:
	var ship: Node3D
	var t := 0.0
	var cut := {}             ## the cuts by name -> second
	var men: Array = []       ## the troopers, in the order they board
	var boss := {}            ## their leader
	var wall_rifle: Node3D    ## the leader's, in its clip by the hatch
	var sway := 0.0           ## how much the men aboard are thrown about (0 parked, 1 flying)
	var flown := 0.0          ## the clock of that
	var landing := false      ## the scene in the prize's bay: `pad` is where she stands there, the men are its children
	var quiet := false        ## nobody has sounded the alarm: she leaves on an ordinary watch
	var pad: Node3D
	var under: MultiMesh      ## the dark under their boots and knees
	var _was := -1.0
	var _set := false

	func _init() -> void:
		process_priority = 9      # after the men's clips

	func _process(_delta: float) -> void:
		var dt := t - _was if _was >= 0.0 else 0.0
		_was = t
		if landing:
			CineShuttle._land_frame(self, dt)
			CineShuttle._under_frame(self)
			return
		if not _set:
			_set = true
			CineShuttle._late(self)
		CineShuttle._frame(self, dt)


const UNDER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float k = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = k * k * (3.0 - 2.0 * k) * COLOR.a;
}
"
const UNDER_AT := [["l_foot", "l_toe"], ["r_foot", "r_toe"], ["l_calf", "l_calf"], ["r_calf", "r_calf"]]      ## from bone to bone: boots, knees

## A soft dark patch on the deck under each boot and each knee of every man in
## the bay: where he touches it, no lamp gets in.
static func _under(sc: Scene, root: Node3D) -> void:
	var men := sc.men.size() + (0 if sc.boss.is_empty() else 1)
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	sc.under = MultiMesh.new()
	sc.under.transform_format = MultiMesh.TRANSFORM_3D
	sc.under.use_colors = true
	sc.under.mesh = q
	sc.under.instance_count = men * UNDER_AT.size()
	sc.under.custom_aabb = AABB(Vector3(-30, -1, -35), Vector3(60, 3, 70))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = sc.under
	mi.material_override = CineKit.shader_mat(UNDER)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _under_frame(sc: Scene) -> void:
	var to_deck := (sc.pad.get_parent() as Node3D).global_transform.affine_inverse()
	for i in sc.under.instance_count:
		var j := i / UNDER_AT.size()
		var rig: TrooperRig = (sc.men[j] if j < sc.men.size() else sc.boss).rig
		var two: Array = UNDER_AT[i % UNDER_AT.size()]
		var a := to_deck * rig.bone_pos(two[0])
		var b := to_deck * rig.bone_pos(two[1])
		var boot: bool = i % UNDER_AT.size() < 2
		var way := Vector3(b.x - a.x, 0.0, b.z - a.z)
		way = way.normalized() if way.length() > 0.01 else Vector3.BACK
		# (an ankle is 0.1 over the deck, a knee on it 0.07)
		var over := clampf((minf(a.y, b.y) - 0.07) / 0.3, 0.0, 1.0)
		var size := Vector3(0.36 if boot else 0.44, 1.0, 0.62 if boot else 0.44) * (1.0 + 0.5 * over)
		var at := (a + b) * 0.5
		sc.under.set_instance_transform(i, Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way).scaled_local(size), Vector3(at.x, 0.012, at.z)))
		sc.under.set_instance_color(i, Color(0, 0, 0, 0.72 * (1.0 - over) * (1.0 - over) if rig.visible else 0.0))


## What can only be done once the men are in the tree: what they carry, on the
## rack (each where its man's hand will find it).
static func _late(sc: Scene) -> void:
	for m in sc.men:
		if m.has("rack"):
			(m.rack as CineMoves.Rack).hang(sc.ship)


## A clone for the deck: he plays clips (the hub's set, as the shuttle's own
## clips were made on it), his boots held to what he treads on.
static func _actor(t: Dictionary, ship: Node3D, armed := true) -> Dictionary:
	var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t), armed)
	rig.anim_set = "hub"
	rig.head_free = 0.0
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	ship.add_child(rig)
	var feet := CineSteps.Feet.new(rig, ship)
	feet.ground = Callable(CineShuttle, "ground")
	feet.lies_as = Callable(CineShuttle, "slope")
	feet.whole = true
	feet.soft = 0.05
	return {"rig": rig, "feet": feet, "legs": [], "leg": 0, "feet_from": -1.0, "slot": -1, "calm": 0.3}


## The same man as he rides: posed, a hand on his handle (CineLaat's riders).
static func _rider(t: Dictionary, ship: Node3D, n: int, armed := true) -> TrooperRig:
	var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t), armed)
	rig.transform = place(ship, n).translated(Vector3(0.0, 0.014, 0.0))      # (his soles on her deck: posed, they are that much lower than walking)
	rig.pose = "strap"
	rig.snap_pose()
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	rig.visible = false
	ship.add_child(rig)
	return rig


## A stretch at a run along a curve (CineHangar's "path"), on whatever is
## under him there. Its stride goes on from the stretch before (`c_was`: the
## moment of the clip that one ended on).
static func _run_leg(clip: String, per: float, pts: Array, v0: float, v1: float, c_was: float, slow := -1.0) -> Dictionary:
	var leg := {"kind": "path", "clip": clip, "pts": pts, "v0": v0, "v1": v1, "per": per, "y": 0.0, "blend": 0.2, "run": true,
		"slope": Callable(CineShuttle, "rise")}
	if slow >= 0.0:
		leg["slow"] = slow
	CineHangar._measure(leg)
	leg["c1"] = c_was + float(leg.len) * per
	leg["takes"] = CineHangar._takes(leg)
	return leg


## Plan the scene: who does what when. Returns the cuts.
static func _plan(sc: Scene, party: Array, aboard := false) -> Dictionary:
	var ship := sc.ship
	var troopers: Array = party.slice(1, MOST)
	if aboard:
		return _plan_aboard(sc, party)
	# (A leader by himself: nobody is at the rack, so we go from the alarm to her ramp.)
	var racks := 0.0 if troopers.is_empty() else 1.0
	var cut := {"alarm": 0.0, "rack": T_RACK, "rack2": T_RACK + RACK_CLOSE * racks, "ramp": T_RACK + RACK_T * racks}
	var n := troopers.size()
	# The first four have a gun to take down; any more of them come from
	# further aft with theirs, behind those four. A man with a launcher to
	# sling is one of the four whoever he is in the party: it is the most
	# there is to see at the board.
	var order := []
	var file: Array = RACK_FILE[mini(n, 4)]
	var at_board := []
	for i in n:
		if at_board.size() < file.size() and TrooperRig.look_for(troopers[i]).contains("back=rocket"):
			at_board.append(i)
	for i in n:
		if at_board.size() < file.size() and not at_board.has(i):
			at_board.append(i)
	for i in n:
		var m := _actor(troopers[i], ship)
		if at_board.has(i):
			m["rack"] = CineMoves.Rack.new(m.rig, Transform3D.IDENTITY)
		m["last"] = Vector2((m.rack as CineMoves.Rack).takes() if m.has("rack") else 99.0, float(i))
		m["ride"] = _rider(troopers[i], ship, BAY_FROM)
		order.append(m)
	# Whoever has the most to take down goes up her ramp last of the four.
	order.sort_custom(func(a, b): return a.last < b.last)
	# ---- who is at the board when. As a rule that is the order they leave it
	# in, the last of them at its near end, which the close-up is on. A man with
	# a launcher is the other way about, so that it is on his back before we
	# leave: he is the first at it, at its far end, right before us, the others
	# come in behind him for theirs and are off, and the close-up is on his
	# carbine as he takes that. We go to the ramp as he turns from the board.
	var comes := []
	for j in order.size():
		if order[j].has("rack") and (order[j].rack as CineMoves.Rack).grabs.size() > 1:
			comes.append(j)
	var swaps := comes.size()
	for j in order.size():
		if order[j].has("rack") and not comes.has(j):
			comes.append(j)
	var free := [0, 1, 2, 3]
	var gun_at := -1.0
	for a in comes.size():
		var m: Dictionary = order[comes[a]]
		# (the men with launchers the first times and the far slots, however
		# few they all are: a man by himself is not at the near end, the
		# furthest from us, with an empty board before him. Two of them are
		# not side by side: the tube comes round a man's right at arm's
		# length, into whoever stood at the next slot. Whoever does stand
		# between them comes last, when both are on their backs.)
		var when := a if a < swaps else int(file[a])
		var slot := int(SWAP_SLOTS[a]) if a < swaps else 3 - when
		if not free.has(slot):
			slot = int(free[0])
		free.erase(slot)
		m["slot"] = slot
		m["grab_at"] = float(GRABS[when]) + (SWAP_LATE if a < swaps else (SWAP_CLEAR if swaps > 1 and slot == 2 else 0.0))
		if swaps == 1:
			m["grab_at"] = float(SWAP_GRABS[when])
		if a < swaps:
			var rack: CineMoves.Rack = m.rack
			var at := float(cut.rack) + float(m.grab_at) + rack.takes() - float(rack.grabs[-1][1])
			if at > gun_at:
				gun_at = at
				cut["close"] = float(ShipDecks.RACK_SLOTS[slot]) - float(ShipDecks.RACK_SLOTS[0])
	if swaps > 0:
		cut["rack2"] = gun_at + SWAP_CLOSE
		cut["ramp"] = float(cut.rack2) + RACK_T - RACK_CLOSE
		cut["swaps"] = swaps
	var t_foot := float(cut.ramp) + FOOT_FIRST
	var last_foot := t_foot
	var in_slot := Transform3D(Basis.IDENTITY, -PARK)
	for j in order.size():
		var m: Dictionary = order[j]
		m["k"] = j
		m["place"] = BAY_FROM + j
		m["carry"] = {"z6": "port", "dc15a": "port", "twin": "trail"}.get((m.rig as TrooperRig).gun, CARRY[j % CARRY.size()])
		(m.ride as Node3D).transform = place(ship, int(m.place))
		if m.has("rack"):
			m["slot_at"] = in_slot * ShipDecks.rack_slot(int(m.slot))
			(m.rack as CineMoves.Rack).slot = m.slot_at
		t_foot = _trooper(sc, m, cut, t_foot)
		sc.men.append(m)
		last_foot = t_foot
		t_foot += EVERY + float(GAPS[j % GAPS.size()])
	# ---- their leader
	if not party.is_empty():
		var b := _actor(party[0], ship, Guns.carried(party[0]) == "twin")     # (an ARC wears his)
		CineMoves.carry(b.rig, "stand")
		b["ride"] = _rider(party[0], ship, BOSS_PLACE)
		sc.boss = b
		_boss(sc, b, cut, last_foot, not sc.men.is_empty())
	else:
		cut["inside"] = float(cut.ramp) + 2.0
		cut["hatch"] = float(cut.inside) + 1.0
		cut["pilot"] = float(cut.inside) + 2.0
	return _plan_on(sc, cut)


## ... and from the hatch shut on: the pilot, their leader at his place, and
## she goes.
static func _plan_on(sc: Scene, cut: Dictionary) -> Dictionary:
	# (Somebody with no helmet on has none to seat: you, since the lab.)
	var bare: bool = not sc.boss.is_empty() and LiveLooks.is_general((sc.boss.rig as TrooperRig).outfit)
	cut["helmet"] = float(cut.pilot) + PILOT_1
	cut["handle"] = float(cut.helmet) + (0.0 if bare else HELMET)
	cut["pilot2"] = float(cut.handle) + HANDLE
	cut["lift"] = float(cut.pilot2) + LIFT_AT
	cut["sway"] = float(cut.pilot2) + PILOT_2
	cut["leave"] = float(cut.sway) + SWAY
	cut["end"] = float(cut.leave) + LEAVE
	cut["men"] = sc.men.map(func(m): return m.times)
	if not sc.boss.is_empty():
		_boss_aboard(sc, sc.boss, cut)
	return cut


## She leaves with nobody running for her: the men stand in her bay already,
## each on his handle, and their leader comes up her ramp to them and shuts
## her hatch. We begin by the foot of the ramp.
const ABOARD_LOOKS := 1.4      ## he stands looking back down the hangar this long before he goes
const ABOARD_INSIDE := 1.25    ## we are in her bay this long after he sets off: the men waiting, him coming up to them
const ABOARD_BEFORE := 0.55    ## ... and at the hatch this long before he is in over its sill
const ABOARD_EYES := [38.0, -4.0]   ## where the men's heads go as he comes in: round to the hatch, and up from what they were looking at (degrees)
static func _plan_aboard(sc: Scene, party: Array) -> Dictionary:
	var ship := sc.ship
	var cut := {"alarm": 0.0, "rack": 0.0, "rack2": 0.0, "ramp": 0.0, "aboard": true}
	var troopers: Array = party.slice(1, MOST)
	for j in troopers.size():
		sc.men.append({"ride": _rider(troopers[j], ship, BAY_FROM + j), "k": j, "place": BAY_FROM + j, "times": [], "aboard": true})
	if party.is_empty():
		cut["inside"] = 1.0
		cut["hatch"] = 2.0
		cut["pilot"] = 3.0
		return _plan_on(sc, cut)
	var b := _actor(party[0], ship, Guns.carried(party[0]) == "twin")
	CineMoves.carry(b.rig, "stand")
	b["ride"] = _rider(party[0], ship, BOSS_PLACE)
	sc.boss = b
	_boss(sc, b, cut, ABOARD_LOOKS - 1.0, false)
	cut["inside"] = float(b.t_go) + ABOARD_INSIDE
	cut["hatch"] = maxf(float(b.t_top) - ABOARD_BEFORE, float(cut.inside) + 0.9)
	return _plan_on(sc, cut)


## The walks a man is slid along a line with here: CineHangar's own
## ("act/walk": a soldier's long stride, his rifle hanging in one hand), an
## easy upright one, an officer's, and a brisk stride with the arms
## swinging, which is how a man comes out of a run. `half`: how long one
## step of the clip takes; `on`: the moment each boot comes down (measured a
## thirtieth of a second at a time); `step`: how long a step of it is at its
## own pace; `front`: how far ahead of him the boot comes down (metres).
const WALKS := {
	"act/walk": {"half": 0.51, "on": {"l": 0.22, "r": 0.73}, "step": 0.82, "front": 0.42, "pace": 1.61,
		"treads": {"len": 1.02, "l": [0.25, 0.77], "r": [0.76, 1.28]}},
	"walk/plain": {"half": 0.55, "on": {"l": 1.04, "r": 0.50}, "step": 0.62, "front": 0.34, "pace": 1.12,
		"treads": {"len": 1.10, "l": [1.06, 1.66], "r": [0.52, 1.10]}},
	"walk/officer": {"half": 0.58, "on": {"l": 1.10, "r": 0.52}, "step": 0.61, "front": 0.34, "pace": 1.05,
		"treads": {"len": 1.16, "l": [1.12, 1.75], "r": [0.54, 1.16]}},
	"stride/stern": {"half": 0.465, "on": {"l": 0.27, "r": 0.72}, "step": 0.85, "front": 0.43, "pace": 1.84,
		"treads": {"len": 0.93, "l": [0.29, 0.78], "r": [0.74, 1.24]}},
}
## The runs: how long a stride of the clip takes, the moment each boot
## comes down, and when each is on the deck.
const JOGS := {
	"act/run": {"half": 0.35, "on": {"l": 0.19, "r": 0.52}, "treads": {"len": 0.70, "l": [0.21, 0.40], "r": [0.54, 0.76]}},
	"loco/run_forward": {"half": 0.25, "on": {"l": 0.16, "r": 0.41}, "treads": {"len": 0.50, "l": [0.18, 0.36], "r": [0.43, 0.61]}},
	"loco/sprint_forward": {"half": 0.25, "on": {"l": 0.16, "r": 0.41}, "treads": {"len": 0.50, "l": [0.17, 0.30], "r": [0.42, 0.55]}},
}
## One clip goes over to the next in about this long, however fast the new
## one is played (the player counts a blend in the clip's own seconds: a
## walk played at twice its pace was over from the run in a tenth of a
## second, a jolt).
const BLEND_T := 0.26
## ... and this long after a boot has come down, one walk hands over to another
const LANDED := 0.03


## A stretch at a walk along a curve, whole steps of `clip` (CineHangar.
## _walk_leg's, for any of WALKS and any curve): from the boot he is on (`on`)
## to end on `want` ("" = either), about `step` metres to a step. With a
## `peak`, he gets up to that pace and comes down from it.
static func _stride(clip: String, t0: float, pts: Array, on: String, want: String, v0: float, v1: float, y: float, step := -1.0, peak := -1.0) -> Dictionary:
	var w: Dictionary = WALKS[clip]
	var leg := {"kind": "path", "clip": clip, "t0": t0, "v0": v0, "v1": v1, "y": y, "pts": pts}
	CineHangar._measure(leg)
	var long := float(w.step) if step < 0.0 else step
	var n := maxi(roundi(float(leg.len) / long), 1)
	if want != "" and (n % 2 == 0) != (on == want):
		n += 1 if float(leg.len) / long > float(n) else -1
	n = maxi(n, 1 if (want == "" or on != want) else 2)
	leg["steps"] = n
	leg["per"] = float(n) * float(w.half) / float(leg.len)
	leg["c1"] = float(w.on[on]) + float(n) * float(w.half) + CineHangar.WALK_LATE
	leg["blend"] = BLEND_T * maxf(v0 * float(leg.per), 1.0)
	leg["treads"] = w.treads
	if peak > 0.0:
		leg["peak"] = peak
		leg["rise"] = 0.7
		leg["slow"] = 0.6
	leg["t1"] = t0 + CineHangar._takes(leg)
	return leg


## `n` whole steps of a walk along a curve, beginning as his `first` boot
## comes down (out of a run that has just put that boot down) and ending as
## a boot comes down too (`on`). Not timed yet: `takes`.
static func _steps(clip: String, pts: Array, first: String, n: int, v0: float, v1: float, y: float) -> Dictionary:
	var w: Dictionary = WALKS[clip]
	var leg := {"kind": "path", "clip": clip, "t0": 0.0, "v0": v0, "v1": v1, "y": y, "pts": pts, "steps": n}
	CineHangar._measure(leg)
	leg["per"] = float(n) * float(w.half) / float(leg.len)
	leg["c1"] = float(w.on[first]) + LANDED + float(n) * float(w.half)
	leg["blend"] = BLEND_T * maxf(v0 * float(leg.per), 1.0)
	leg["treads"] = w.treads
	leg["takes"] = CineHangar._takes(leg)
	leg["on"] = first if n % 2 == 0 else ("r" if first == "l" else "l")
	return leg


## A run along a curve that ends as a boot comes down (`on`): its strides
## are made a little longer or shorter for that. `c0`: the moment of the
## clip it goes on from. `per1`: his strides at its end (seconds of the clip
## a metre; `per` at its beginning): slowing, he keeps his feet going and
## covers less ground a stride.
static func _jog_leg(clip: String, per: float, per1: float, pts: Array, v0: float, v1: float, c0: float, slow := -1.0) -> Dictionary:
	var leg := _run_leg(clip, per, pts, v0, v1, c0, slow)
	var j: Dictionary = JOGS[clip]
	var whole := 2.0 * float(j.half)
	var c1 := c0 + float(leg.len) * 0.5 * (per + per1)
	var ends := c1
	var off := 1e9
	leg["on"] = _boot(clip, c1)
	for s in ["l", "r"]:
		var land := float(j.on[s]) + LANDED
		var c := land + roundf((c1 - land) / whole) * whole
		if absf(c - c1) < off and c > c0 + 0.5 * float(j.half):
			off = absf(c - c1)
			leg["on"] = s
			ends = c
	var by := (ends - c0) / (c1 - c0)
	leg["per"] = per * by
	leg["per1"] = per1 * by
	leg["c1"] = ends
	leg["treads"] = j.treads
	return leg


## The four points of a walk's curve from a place to a place, each the way
## its man faces there.
static func _between(from: Transform3D, to: Transform3D) -> Array:
	var a := CineHangar._flat(from)
	var d := CineHangar._flat(to)
	var reach := a.distance_to(d)
	return [a, a + CineHangar._ahead(from) * reach * 0.35, d - CineHangar._ahead(to) * reach * 0.35, d]


## A curve cut in two at `u` (0..1): [the first part, the rest], each a
## curve of its own that goes the same way.
static func _split(pts: Array, u: float) -> Array:
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	var c: Vector2 = pts[2]
	var d: Vector2 = pts[3]
	var ab := a.lerp(b, u)
	var bc := b.lerp(c, u)
	var cd := c.lerp(d, u)
	var abc := ab.lerp(bc, u)
	var bcd := bc.lerp(cd, u)
	var at := abc.lerp(bcd, u)
	return [[a, ab, abc, at], [at, bcd, cd, d]]


## What a turn's `ends` has to be for it to leave him at `target` (the
## stretch's own space) when it is cut short at `c1` seconds of the recording.
static func _ends_at(clip: String, c1: float, target: Transform3D) -> Transform3D:
	var there := CineSteps.root_at(clip, c1)
	var end := CineSteps.root_end(clip)
	var yaw := target.basis.get_euler().y - there.basis.get_euler().y + end.basis.get_euler().y
	return Transform3D(Basis(Vector3.UP, yaw), target.origin - there.origin + end.origin)


## Which boot a man comes off a run on (`c`: the moment of the clip it ends on).
static func _boot(clip: String, c: float) -> String:
	var tr: Dictionary = CineHangar.TREADS[clip]
	var ph := fposmod(c, float(tr.len))
	return "l" if absf(ph - float(tr.l[0])) < absf(ph - float(tr.r[0])) else "r"


## The moment of one run's clip that goes on from another's (the same boot
## coming down).
static func _stride_on(from_clip: String, c: float, to_clip: String) -> float:
	var a: Dictionary = CineHangar.TREADS[from_clip]
	var b: Dictionary = CineHangar.TREADS[to_clip]
	var since := fposmod(c - float(a.l[0]), float(a.len)) / float(a.len)
	return float(b.l[0]) + since * float(b.len)


## One trooper's way: across the deck to the rack as the alarm goes, his
## carbine off the wall, round the nose and up the ramp at a run, down her
## bay and round to face inboard, a hand up to his handle.
static func _trooper(sc: Scene, m: Dictionary, cut: Dictionary, t_foot: float) -> float:
	var ship := sc.ship
	var legs: Array = m.legs
	var run: Dictionary = RUNS[m.carry]
	var k := int(m.k)
	var to := place(ship, int(m.place))
	var port := to.origin.x < 0.0
	var clip := String(run.clip)
	var pace := float(run.pace)
	var turn := float(run.turn)
	var per := 1.0 / float(run.v)
	if (m.rig as TrooperRig).gun == "z6":
		pace *= HEAVY
		turn *= HEAVY
	var bend := BEND + Vector2(0.0, 0.3 * (float((k * 2) % 3) - 1.0))
	# ---- the alarm: across the deck from aft, down her port side, his hands
	# empty, to his slot at the rack (the first of them to the far one)
	var racks := int(m.slot) >= 0
	var start := Vector2(-7.4 - 0.5 * float(k % 2), 1.0 + 0.9 * float(k))
	m["grab_t0"] = -99.0
	m["t_rack_done"] = -99.0
	var along := {}
	var off := {}
	if racks:
		var S: Transform3D = m.slot_at
		var slot := Vector2(S.origin.x, S.origin.z)
		var grab_t0 := float(cut.rack) + float(m.grab_at)
		# (down the lane between her and the cargo by the wall, and in at a
		# run. He brakes over two short strides of it, comes out of the run
		# into a brisk step or two, his arms still swinging, and his last
		# step in is the grab's own: his left boot comes down where the
		# grab stands on it, and he is still coming in over it as his hand
		# goes up. No man runs on the spot at the board, and none stops
		# dead at it and then reaches.)
		var way: Dictionary = RACK_WAYS[k % RACK_WAYS.size()]
		var walk := String(way.get("walk", RACK_WALK))
		var n := int(way.steps)
		var first := "l" if n % 2 == 0 else "r"
		var ahead := -CineHangar._ahead(S)
		var ends_at := slot + ahead * RACK_SHORT
		var short := ends_at + ahead * (float(n) * RACK_STEP)
		var brakes := short + ahead * RACK_BRAKE
		var far := Vector2(-7.3, slot.y + 3.9 * (grab_t0 + 0.7) - 2.0)
		var per_b := 0.70 / RACK_BRAKE
		var brake := _run_leg("act/run", per_b, [brakes, brakes.lerp(short, 0.33), brakes.lerp(short, 0.67), short], float(RACK_IN[0]), float(way.v), 0.0)
		brake.erase("slope")
		brake["c1"] = 7.0 + float(JOGS["act/run"].on[first]) + LANDED
		var come := _run_leg("act/run", 1.0 / 4.0, [far, Vector2(-7.3, slot.y + 2.6), brakes + Vector2(1.7, 0.0), brakes], 3.9, float(RACK_IN[0]), 0.0, 0.5)
		come["c1"] = float(brake.c1) - float(brake.len) * per_b
		var steps := _steps(walk, [short, short.lerp(ends_at, 0.33), short.lerp(ends_at, 0.67), ends_at], first, n, float(way.v), float(RACK_IN[1]), 0.0)
		steps["t0"] = grab_t0 - float(steps.takes)
		steps["t1"] = grab_t0
		brake["t0"] = float(steps.t0) - float(brake.takes)
		brake["t1"] = float(steps.t0)
		come["t0"] = -1.0
		come["t1"] = float(brake.t0)
		come["began"] = float(come.t1) - float(come.takes)
		legs.append(come)
		legs.append(brake)
		legs.append(steps)
		# ---- what he carries off the wall, a launcher before his carbine
		var grab := {}
		m["takes_t0"] = {}
		for g in (m.rack as CineMoves.Rack).grabs:
			var at := float(grab.get("t1", grab_t0))
			var first_of := grab.is_empty()
			grab = CineHangar._clip_leg(g[0], at, 1.0, 0.0, float(g[1]), S, BLEND_T)
			if first_of:
				grab["comes"] = [RACK_SHORT, float(RACK_IN[1]), RACK_COMES]
				grab["down"] = {"l": 0.45}
			legs.append(grab)
			m.takes_t0[g[0]] = at
		m["grab_t0"] = grab_t0
		# ... and straight off with it, round to his right and away from the wall
		var board := CineHangar._clip_at(grab, float(grab.c1))
		m["t_rack_done"] = float(grab.t1)
		start = Vector2(board.origin.x, board.origin.z)
		# ---- off at a run, the way he faces, and round to the bend. His first
		# strides are short ones (the plain run's, whatever he carries his
		# carbine like after), getting longer. He goes as soon as he has his
		# carbine: a man who would tread on the one before him runs a little
		# slower, he does not stand at the board waiting.
		var heads := board.basis.get_euler().y - deg_to_rad(RACK_ROUND + RACK_NOSE * clampf((-12.2 - start.y) / 1.4, 0.0, 1.0))
		var reach := start.distance_to(bend)
		var whole := {"pts": [start, start + Vector2(sin(heads), cos(heads)) * minf(1.3, reach * 0.3), bend - Vector2(reach * 0.32, 0.0), bend]}
		CineHangar._measure(whole)
		var table: PackedFloat32Array = whole.table
		var short_run := 2.2
		var i := 0
		while i < 31 and table[i + 1] < short_run:
			i += 1
		var parts := _split(whole.pts, (float(i) + (short_run - table[i]) / maxf(table[i + 1] - table[i], 0.0001)) / 32.0)
		var lane0 := 0.16 * (float(k % 3) - 1.0)
		var on0 := RAMP_ON + Vector2(lane0, 0.0)
		var eases := 1.0
		for go in 5:
			off = _run_leg("act/run", float(RACK_STRIDE[1]), parts[0], RACK_OFF, pace * eases * 0.8, 0.0)
			off["per1"] = float(RACK_STRIDE[2])
			off["c1"] = float(RACK_STRIDE[0]) + float(off.len) * 0.5 * (float(off.per) + float(off.per1))
			off["head"] = board.basis.get_euler().y
			off["head_t"] = RACK_PIVOT
			along = _run_leg(clip, per, parts[1], pace * eases * 0.8, turn * eases, _stride_on("act/run", float(off.c1), clip), 0.5)
			along["peak"] = pace * eases
			along["rise"] = 0.35
			along["takes"] = CineHangar._takes(along)
			var round_on := _run_leg(clip, per, [bend, bend + Vector2(1.5, 0.0), on0 + Vector2(-0.25, -1.3), on0], turn * eases, turn * eases, float(along.c1))
			var takes := float(off.takes) + float(along.takes) + float(round_on.takes)
			var has := t_foot - float(m.t_rack_done)
			if takes >= has - 0.02 or eases < 0.72:
				break
			eases = maxf(eases * takes / has, 0.7)
		pace *= eases
		turn *= eases
	else:
		var reach := start.distance_to(bend)
		along = _run_leg(clip, per, [start, start.lerp(bend, 0.35), bend - Vector2(reach * 0.3, 0.0), bend], pace, turn, 0.13 * float(k), 0.5)
	# ---- round and up onto the ramp, up it into her bay. He is on the ramp
	# at t_foot, so each stretch begins that much before.
	var lane := 0.16 * (float(k % 3) - 1.0)
	var on := RAMP_ON + Vector2(lane, 0.0)
	var side := -1.0 if port else 1.0
	var top := Vector2(side * float(BAY_FILE[k % BAY_FILE.size()]), RAMP_TOP)
	var up_on := _run_leg(clip, per, [bend, bend + Vector2(1.5, 0.0), on + Vector2(-0.25, -1.3), on], turn, turn, float(along.c1))
	var up := _run_leg(clip, per, [on, on + Vector2(0.03, 0.7), top - Vector2(0.0, 0.7), top], turn, turn * 0.82, float(up_on.c1), 0.3)
	if racks:
		# (as soon as he has his carbine: nobody waits at the board for his
		# turn at the ramp unless he would tread on the man before him)
		t_foot = maxf(t_foot, float(m.t_rack_done) + float(off.takes) + float(along.takes) + float(up_on.takes))
	up_on["t1"] = t_foot
	up_on["t0"] = t_foot - float(up_on.takes)
	along["t1"] = float(up_on.t0)
	along["began"] = float(along.t1) - float(along.takes)
	if racks:
		along["t0"] = float(along.began)
		off["t1"] = float(along.t0)
		off["t0"] = float(off.t1) - float(off.takes)
		m["from"] = -1.0
		m["times"] = [float(m.grab_t0), float(m.t_rack_done), float(off.t0), float(along.t0), float(up_on.t0), t_foot]
		legs.append(off)
		legs.append(along)
		legs.append(up_on)
	else:
		along["t0"] = maxf(float(along.began), float(cut.ramp))
		m["from"] = float(along.t0)     # (a man from aft is not seen before the ramp)
		m["times"] = [float(m.grab_t0), float(m.t_rack_done), float(along.began), float(along.t0), float(up_on.t0), t_foot]
		if float(along.began) < float(along.t0):
			along["cut"] = true
		else:
			along["head"] = atan2((bend - start).x, (bend - start).y)
		if float(up_on.t0) < float(along.t0):
			# (he is past the bend as we cut to the ramp)
			up_on["began"] = float(up_on.t0)
			up_on["t0"] = float(along.t0)
			up_on["cut"] = true
			legs.append(up_on)
		else:
			legs.append(along)
			legs.append(up_on)
	up["t0"] = t_foot
	up["t1"] = t_foot + float(up.takes)
	legs.append(up)
	m["t_foot"] = t_foot
	m["t_top"] = float(up.t1)
	# ---- her bay. Nobody sprints in it: he comes off the ramp into a jog
	# down the middle (the men with their carbines across them a soldier's
	# jog, both hands still on it; the others the plain run, shorter in the
	# stride), out of that into a few steps of a walk out to his side, each
	# man's his own, and the last of those steps is the first of his turn:
	# its boot comes down where the turn stands, and he comes in over it
	# as he begins to come round.
	var turn_clip := "board/turn_left" if port else "board/turn_right"
	var end := CineSteps.root_end(turn_clip)
	var begin := to * end.affine_inverse()
	begin = Transform3D(Basis.IDENTITY, Vector3(side * BAY_TURN_AT, AttackShuttle.FLOOR, begin.origin.z))
	var way_in: Dictionary = BAY_WAYS[k % BAY_WAYS.size()]
	var w_in: Dictionary = WALKS[way_in.walk]
	var n_in := int(way_in.steps)
	var ends_at := Vector2(begin.origin.x, begin.origin.z - float(w_in.front) * BAY_FRONT)
	var steps_from := Vector2(top.x, ends_at.y - float(n_in) * float(w_in.step) * float(way_in.step))
	var jog_clip := "loco/run_forward" if String(m.carry) == "port" else "act/run"
	var jog_per: Array = BAY_JOG_PORT if String(m.carry) == "port" else BAY_JOG
	var v_walk := float(w_in.pace) * float(way_in.v)
	var t := float(up.t1)
	var jog := _jog_leg(jog_clip, float(jog_per[0]), float(jog_per[1]), [top, top + Vector2(0.0, 0.5), steps_from - Vector2(0.0, 0.5), steps_from], turn * 0.82, v_walk, float(up.c1))
	jog["blend"] = BLEND_T
	jog["t0"] = t
	jog["t1"] = t + float(jog.takes)
	legs.append(jog)
	t = float(jog.t1)
	var walk := _steps(String(way_in.walk), [steps_from, steps_from + Vector2(0.0, 0.35), ends_at - Vector2(0.0, 0.3), ends_at], String(jog.on), n_in, v_walk, BAY_COMES_V, AttackShuttle.FLOOR)
	walk["t0"] = t
	walk["t1"] = t + float(walk.takes)
	legs.append(walk)
	m["t_walks"] = t
	t = float(walk.t1)
	var round2 := CineHangar._clip_leg(turn_clip, t, BAY_TURN_RATE, 0.0, CineSteps.length(turn_clip) - BAY_TURN_CUT, begin, BLEND_T)
	round2["ends"] = _ends_at(turn_clip, CineSteps.length(turn_clip) - BAY_TURN_CUT, begin.affine_inverse() * to)
	round2["warp"] = [0.25, CineSteps.length(turn_clip) - BAY_TURN_CUT - 0.05]
	round2["comes"] = [float(w_in.front) * BAY_FRONT, BAY_COMES_V, BAY_COMES]
	# (his other boot comes round and down, and stays: he swivels on them)
	round2["down"] = {String(walk.on): 0.3, ("r" if walk.on == "l" else "l"): [BOSS_LANDS * BOSS_TURN_RATE / BAY_TURN_RATE, 9.0]}
	m["t_round"] = t
	legs.append(round2)
	t = float(round2.t1)
	# ---- a hand up to his handle as he comes round (he does not finish
	# his turn and then think of it), and he stands under it: each man in
	# his own time from here on
	var take := CineHangar._clip_leg(TAKE, t, 1.0, 0.0, CineSteps.length(TAKE), to, 0.42)
	legs.append(take)
	var pace_of := 0.86 + 0.07 * float((k * 3) % 5)
	legs.append({"kind": "stand", "clip": HOLD, "t0": float(take.t1), "at": to, "rate": pace_of, "phase": -float(take.t1) * pace_of, "blend": 0.3})
	m["t_set"] = t
	(m.times as Array).append_array([float(m.t_top), t])
	m["t_in"] = -1.0
	m["port"] = port
	return t_foot


## Their leader's: he sends them round and up until the last is on the ramp,
## then goes himself: round onto it and up it at a walk, to the box by the
## hatch, and shuts it.
static func _boss(sc: Scene, m: Dictionary, cut: Dictionary, last_foot: float, waves: bool) -> void:
	var legs: Array = m.legs
	var here := _at(BOSS_AT.x, BOSS_AT.y, deg_to_rad(BOSS_YAW))
	var t := 0.0
	var t_go := last_foot + BOSS_GO
	if waves:
		legs.append_array(CineHangar.directs(here, t_go, float(cut.ramp), false))
	else:
		legs.append({"kind": "stand", "clip": "unarmed_idle", "t0": 0.0, "at": here, "phase": 1.3, "blend": 0.3})
		t_go = float(cut.ramp) + 1.0 + maxf(last_foot, 0.0) * float(cut.has("aboard"))
	here.origin.y = 0.0
	# Where he stands to press it: the button is where the move has it.
	var button: Vector3 = CineMoves.note(PRESS, "button")
	var b := AttackShuttle.spot(sc.ship, "Press_Hatch")
	var faces := atan2(-b.basis.y.x, -b.basis.y.z)
	var at_box := _at(0.0, 0.0, faces, AttackShuttle.FLOOR)
	at_box.origin = Vector3(b.origin.x, AttackShuttle.FLOOR, b.origin.z) - at_box.basis * Vector3(button.x, 0.0, button.z)
	# ---- one walk: off his spot, round onto the ramp, up it and in over the
	# sill to the box (it is to his left). Whole steps of a brisk stride, and
	# the last of them is the first of his turn: its boot comes down where the
	# turn stands, and he comes in over it as he comes round (as his men do
	# at their places).
	# (He does not come in square and then turn to it. His way in over the sill
	# bends towards the box, so that he is part of the way round as he gets to
	# it; his eyes are on it from the ramp, in `_boss_frame`.)
	var turn_clip := "board/turn_left"
	var end := CineSteps.root_end(turn_clip)
	var veer := deg_to_rad(BOSS_VEER) * signf(angle_difference(0.0, faces))
	var begin := Transform3D(Basis(Vector3.UP, veer), Vector3(at_box.origin.x, AttackShuttle.FLOOR, (at_box * end.affine_inverse()).origin.z))
	var w: Dictionary = WALKS[BOSS_WALK]
	var front := float(w.front) * BAY_FRONT
	var comes := Vector2(sin(veer), cos(veer))
	var ends_at := Vector2(begin.origin.x, begin.origin.z) - comes * front
	var p := Vector2(here.origin.x, here.origin.z)
	var walk := _stride(BOSS_WALK, t_go, [p, Vector2(0.45, -12.65), ends_at - comes * BOSS_VEERS, ends_at], "l", "", 0.4, BAY_COMES_V, 0.0, BOSS_STEP, BOSS_WALKS)
	walk["slope"] = Callable(CineShuttle, "rise")
	walk["head"] = here.basis.get_euler().y
	walk["on"] = "l" if int(walk.steps) % 2 == 0 else "r"
	legs.append(walk)
	t = float(walk.t1)
	m["t_go"] = t_go
	# (when he is in over her sill: the top of the ramp)
	var t_top := t_go
	while t_top < t and (CineHangar._along(walk, float(CineHangar._gone(walk, t_top - t_go)[0]))[0] as Vector2).y < RAMP_TOP:
		t_top += 0.05
	m["t_top"] = t_top
	# round to face the box, and his hand is on its way to the button before
	# he has done turning
	var round := CineHangar._clip_leg(turn_clip, t, BOSS_TURN_RATE, 0.0, PRESS_FROM, begin, BLEND_T)
	round["ends"] = _ends_at(turn_clip, PRESS_FROM, begin.affine_inverse() * at_box)
	round["warp"] = [0.25, PRESS_FROM]
	round["comes"] = [front, BAY_COMES_V, BAY_COMES]
	# (his other boot comes round and down, and stays: he swivels on it)
	round["down"] = {String(walk.on): 0.3, ("r" if walk.on == "l" else "l"): [BOSS_LANDS, 9.0]}
	legs.append(round)
	m["t_round"] = t
	t = float(round.t1)
	var press := CineHangar._clip_leg(PRESS, t, 1.0, PRESS_SKIPS, CineSteps.length(PRESS), at_box, 0.24)
	legs.append(press)
	legs.append({"kind": "stand", "clip": "unarmed_idle", "t0": float(press.t1), "at": at_box, "phase": 0.4, "blend": 0.5})
	m["t_box"] = t
	m["t_press"] = t + float(CineMoves.note(PRESS, "press")) - PRESS_SKIPS
	m["t_shut"] = float(m.t_press) + 0.2 + HATCH_T
	m["at_box"] = at_box
	# We go inside as the second of them comes in over the sill: the first
	# is nearly at his place, the rest are still to come.
	cut["inside"] = float(cut.ramp) + 2.0
	if not sc.men.is_empty() and not cut.has("aboard"):
		cut["inside"] = maxf(float(sc.men[mini(1, sc.men.size() - 1)].t_top) + INSIDE_AFTER, float(cut.ramp) + 2.0)
	# ... and to the hatch as their leader comes in over its sill.
	cut["hatch"] = float(m.t_top) - HATCH_BEFORE
	cut["pilot"] = float(m.t_press) + HATCH_SEEN
	cut["boss"] = [t_go, float(m.t_top), float(m.t_box), float(m.t_press), float(m.t_shut)]


## ... and once the hatch is shut: at his place, his hands on his helmet to
## seat it, and one of them up to his handle.
static func _boss_aboard(sc: Scene, m: Dictionary, cut: Dictionary) -> void:
	var to := place(sc.ship, BOSS_PLACE)
	var legs: Array = m.legs
	var seats: bool = float(cut.handle) > float(cut.helmet)
	if seats:
		var hat := CineHangar._clip_leg(SEAT, float(cut.helmet), 1.0, HELMET_FROM, CineSteps.length(SEAT), to, 0.0)
		hat["cut"] = true
		legs.append(hat)
	var up := CineHangar._clip_leg(TAKE, float(cut.handle) - 0.12, 1.0, 0.0, CineSteps.length(TAKE), to, 0.25 if seats else 0.0)
	if not seats:
		up["cut"] = true
	legs.append(up)
	legs.append({"kind": "stand", "clip": HOLD, "t0": float(up.t1), "at": to, "rate": 1.0, "phase": -float(up.t1), "blend": 0.3})


# ================================================================ a frame of the men

static func _step(sc: Scene, m: Dictionary, dt: float) -> Dictionary:
	var legs: Array = m.legs
	var i := int(m.leg)
	while i + 1 < legs.size() and sc.t >= float(legs[i + 1].t0):
		i += 1
	if i != int(m.leg) and legs[i].get("cut", false):
		# (a cut: he is somewhere else at a stroke)
		m.erase("y")
		m.erase("y_t0")
		m.erase("vy")
		(m.feet as CineSteps.Feet).let_go()
	return CineHangar.move_at(sc.t, m, dt)


static func _frame(sc: Scene, dt: float) -> void:
	var t := sc.t
	var cut := sc.cut
	var aboard: bool = t >= float(cut.pilot) or cut.has("aboard")      # the men are riders from the first cut to the pilot on
	var X := sc.ship.global_transform
	for m in sc.men:
		if m.get("aboard", false):
			(m.ride as Node3D).visible = true
			continue
		var rig: TrooperRig = m.rig
		rig.visible = not aboard and t >= float(m.get("from", -1.0))
		(m.ride as Node3D).visible = aboard
		if aboard:
			continue
		(m.feet as CineSteps.Feet).swivels = t >= float(m.t_round)
		var leg := _step(sc, m, dt)
		var clip := String(leg.clip)
		# ---- what he carries
		var rack: CineMoves.Rack = m.get("rack")
		if rack != null and (t < float(m.grab_t0) or m.takes_t0.has(clip)):
			rack.step(clip, t - float(m.takes_t0.get(clip, 0.0)))
		else:
			if rack != null:
				rack.done()
			var how := "run"
			if t >= float(m.t_set) - float(LOWERS[1]):
				how = "stand"
			elif t >= float(m.t_set) - float(LOWERS[0]):
				how = "down"
			elif t >= float(m.t_top) - 0.4 or rack != null and t < float(m.t_rack_done):
				how = "close"
			CineMoves.carry(rig, how)
		# In her bay his eyes are where he is bound, each man's his own way.
		var looks: Dictionary = BAY_LOOKS[int(m.k) % BAY_LOOKS.size()]
		var until := float(m.t_set) - t
		var seen := E(t, float(m.t_top) - 0.1, float(m.t_top) + 0.3) * E(-until, -float(looks.from), -float(looks.from) + 0.4) * (1.0 - E(-until, -float(looks.to), -float(looks.to) + 0.45))
		if seen > 0.001:
			rig.nudge("head", float(looks.nod) * seen, float(looks.side) * seen * (-1.0 if m.port else 1.0))
		if rig.gun != "":
			continue
		# A carbine: in one hand at his side on a plain run, and in her bay.
		var hang := E(t, float(m.t_top) - 0.1, float(m.t_top) + 0.45)
		if String(m.carry) == "port":
			# (a man with his carbine across him keeps both hands on it
			# down her bay at his jog, and lets it down as he falls into a walk)
			hang = E(t, float(m.t_walks) - 0.15, float(m.t_walks) + 0.4)
		if String(m.carry) == "trail" and t >= float(cut.ramp):
			var reach := rig.global_transform.basis.inverse() * (rig.bone_pos("r_hand") - rig.bone_pos("r_upper"))
			rig.one_hand = (DropOff.TRAIL + Vector3(0.0, 0.0, DropOff.TRAIL_SWING * reach.z)).lerp(DropOff.LOW_WAY, hang)
			rig.one_hand_w = 1.0
		else:
			rig.one_hand = DropOff.LOW_WAY
			rig.one_hand_w = hang
	if not sc.boss.is_empty():
		_boss_frame(sc, dt)
	if aboard:
		_riders(sc, dt)


## Their leader at the scene's moment.
static func _boss_frame(sc: Scene, dt: float) -> void:
	var t := sc.t
	var cut := sc.cut
	var m := sc.boss
	var rig: TrooperRig = m.rig
	var ride: TrooperRig = m.ride
	var acting: bool = t < float(cut.pilot) or (t >= float(cut.helmet) and t < float(cut.pilot2))
	rig.visible = acting
	ride.visible = t >= float(cut.pilot2)
	if sc.wall_rifle != null:
		sc.wall_rifle.visible = t < float(cut.pilot2)
	if not acting:
		return
	(m.feet as CineSteps.Feet).swivels = t >= float(m.t_round)
	_step(sc, m, dt)
	var B := rig.global_transform.basis.orthonormalized()
	var X := sc.ship.global_transform
	if t < float(cut.pilot):
		# (what turns his head, for the one nudge it gets a frame: down, to his left)
		var head_to := Vector2.ZERO
		if t < float(m.t_go) + WATCH_ON and not sc.men.is_empty() and not cut.has("aboard"):
			# His eyes on the man coming, and on the last of them still as he
			# sets off after him: his head is round to the ramp before his
			# body is, and what it is turned by is used up as he comes round
			# to it. (They came back square as his hand came down, before he
			# had moved: his head went 50 degrees in a third of a second.)
			var seen := _watched(sc, t) - Vector2(rig.position.x, rig.position.z)
			var on := E(t, 0.0, 0.5) * (1.0 - E(t, float(m.t_go) - 0.1, float(m.t_go) + WATCH_ON))
			var look := rad_to_deg(angle_difference(rig.rotation.y, atan2(seen.x, seen.y)))
			head_to.y += clampf(look, -60.0, 60.0) * CineHangar.BOSS_LOOKS * on
		# ---- the box by the hatch. The move is all his own; here its button
		# goes in under his hand, and his palm is kept on it to the millimetre
		# while it is there (the move was made for a button where it should be,
		# and he may be standing a finger's width off).
		var t_press := float(m.t_press)
		var into := E(t, t_press - 0.06, t_press + 0.04) * (1.0 - E(t, t_press + 0.12, t_press + 0.24))
		AttackShuttle.hatch_button(sc.ship, into, E(t, t_press, t_press + 0.1))
		var pin := E(t, t_press - 0.2, t_press - 0.04) * (1.0 - E(t, t_press + 0.16, t_press + 0.3))
		if pin > 0.0:
			var b := AttackShuttle.spot(sc.ship, "Press_Hatch")
			var at := X * (b.origin - b.basis.y.normalized() * 0.010 * into)
			# (his fingers along the box's face, not into it)
			var face := X.basis * -b.basis.y.normalized()
			var fingers := (B * Vector3(-0.2, 0.93, 0.32)).slide(face).normalized() - face * 0.08
			rig.lay_hand("l", at, fingers.normalized(), face, B * Vector3(0.7, -0.68, -0.2), 0.12, -1.0, pin * 0.85)
		# ---- his eyes find the box from the ramp, and his chest starts round
		# after them: his body is still coming up square as his head goes. It
		# is the way to the box from the way he faces, so it is used up as he
		# comes round, and the press takes his head over from there.
		var finds := E(t, float(m.t_top) - BOSS_FINDS, float(m.t_top) - BOSS_FINDS + 0.6) * (1.0 - E(t, float(m.t_box) - 0.2, float(m.t_box) + 0.25))
		if finds > 0.001:
			var box := AttackShuttle.spot(sc.ship, "Press_Hatch").origin
			var way := Vector2(box.x - rig.position.x, box.z - rig.position.z)
			var round := clampf(rad_to_deg(angle_difference(rig.rotation.y, atan2(way.x, way.y))), -56.0, 56.0)
			var down := rad_to_deg(atan2(rig.bone_pos("head").y - (X * box).y, maxf(way.length(), 0.3)))
			rig.nudge("chest", 0.0, round * 0.2 * finds)
			head_to += Vector2(clampf(down, 0.0, 18.0), round * 0.8) * finds
		# (He goes on watching her hatch come up, as the move left him. Eased
		# in with the idle that takes over from the move, which has his head
		# square again: put on at a stroke it turns his head twice as far for
		# a moment, a glitch just before the scene ends.)
		var after := clampf((t - (float(m.t_box) + CineSteps.length(PRESS) - PRESS_SKIPS)) / 0.5, 0.0, 1.0)
		head_to += Vector2(2.0, 44.0) * after
		if head_to != Vector2.ZERO:
			rig.nudge("head", head_to.x, head_to.y)
		return
	# His fingers go shut round the bar as his palm gets there. (The move has
	# them as a trooper's glove needs them; a bare hand would stay half open.)
	rig.close_hand("l", BAR_SHUT, E(t, float(cut.handle) + 0.36, float(cut.handle) + 0.62))


const BAR_SHUT := 0.86        ## how far a hand is shut on a handle's bar (1 is a fist)


static func waves_at(m: Dictionary, t: float) -> bool:
	return t < float(m.t_go)


## Where the man their leader is waving on is (her space). Each of them has
## his eyes until he is on the ramp, and they go over to the next man in
## WATCH_OVER seconds; the last of them keeps them, up the ramp, until he
## goes himself. (Let go of after the last man, with his hand still out at the
## hatch, his head snaps back the other way in a tenth of a second.)
const WATCH_OVER := 0.6
## ... and how long after he has set off himself his eyes are still on the
## last of them.
const WATCH_ON := 1.1
static func _watched(sc: Scene, t: float) -> Vector2:
	var to := Vector2.ZERO
	var all := 0.0
	var order := sc.men.duplicate()
	order.sort_custom(func(a, b): return float(a.t_foot) < float(b.t_foot))
	for i in order.size():
		var m: Dictionary = order[i]
		var mine := E(t, float(order[i - 1].t_foot) + 0.5 - WATCH_OVER, float(order[i - 1].t_foot) + 0.5) if i > 0 else 1.0
		var gone := E(t, float(m.t_foot) + 0.5 - WATCH_OVER, float(m.t_foot) + 0.5) if i < order.size() - 1 else 0.0
		var w := mine * (1.0 - gone)
		to += Vector2((m.rig as Node3D).position.x, (m.rig as Node3D).position.z) * w
		all += w
	return to / all if all > 0.0001 else Vector2(-6.0, -12.0)


## How each of them stands under his handle, none of them bolt upright: his
## shoulders turned against his hips (degrees, + to his left), his back folded
## forward and over to his right, his legs' lean to his right (his weight over
## that boot), a knee given (left, right), his head turned to his left, down,
## and over to his left shoulder. A port man's left is the hatch, a starboard
## man's the head of the bay: the turns are mirrored for a starboard man, so
## that "left" here is always towards the hatch.
## "glances": what his head does as she comes off the deck, each [seconds
## after we are in her bay for it, how long he holds it, round to his left,
## down (degrees)]. Not every man has any: the others go on staring.
const STANDS := [
	{"twist": -9.0, "fold": 7.0, "over": -1.0, "legs": -1.2, "knees": [7.0, 3.0], "head": [-14.0, 20.0, -3.0],   # his head down over his carbine, a little round to the man beside him
		"glances": [[0.55, 1.25, 30.0, -22.0]]},                                                                # ... and up and round to the hatch as she lifts
	{"twist": 10.0, "fold": 3.0, "over": 2.5, "legs": 2.0, "knees": [1.0, 9.0], "head": [36.0, 3.0, 2.0]},      # hangs on it, his weight on one leg, watching the hatch
	{"twist": 13.0, "fold": 2.0, "over": 3.0, "legs": 2.6, "knees": [0.5, 11.0], "head": [18.0, -10.0, 1.0],    # looks up along the handles
		"glances": [[0.2, 0.85, -12.0, 19.0], [1.85, 1.6, -38.0, 7.0]]},                                        # ... down at the deck as it knocks, then over at the men across from him
	{"twist": -12.0, "fold": 1.5, "over": -2.0, "legs": -2.2, "knees": [8.0, 1.0], "head": [-33.0, -2.0, -2.0], # half round to the men behind him
		"glances": [[1.5, 1.7, 31.0, 5.0]]},                                                                    # ... and to his front again
	{"twist": 5.0, "fold": 5.0, "over": 1.5, "legs": 1.2, "knees": [3.0, 7.0], "head": [12.0, 9.0, 4.0],        # at ease, eyes on the deck ahead of him
		"glances": [[1.15, 1.4, -26.0, -11.0]]},                                                                # ... up at the man opposite
	{"twist": -7.0, "fold": 6.0, "over": -2.5, "legs": -1.8, "knees": [9.0, 2.0], "head": [-16.0, 13.0, -4.0]},  # slouched, looking at the boots opposite
	{"twist": 3.0, "fold": 3.5, "over": 0.5, "legs": 0.6, "knees": [4.0, 4.0], "head": [5.0, 5.0, 0.0]},
]
const GLANCE := [0.5, 0.75]    ## how long his head takes to get there, and to come back
const BOSS_STAND := {"twist": 8.0, "fold": 2.0, "over": 1.0, "legs": 1.0, "knees": [2.0, 6.0], "head": [-24.0, 2.0, 0.0]}   # their leader looks down the line of them
const LIFT_KNOCK := 1.35       ## how hard her coming off the deck is felt (one of the gunship's jolts is 1)
const FEELS := 2.2             ## how much of her own roll and pitch they lean against


## The men aboard, each with a hand on his handle and standing his own way.
## What she does is what they feel (CineLaat.ride works out how each man
## takes it, in his own time): her coming off the deck is a knock up
## through their boots, and they lean against her roll and her nose
## coming up.
static func _riders(sc: Scene, _dt: float) -> void:
	var ship := sc.ship
	var straps: CineLaat.Straps = ship.get_meta("straps")
	var keep := ship.transform
	var since := sc.t - float(sc.cut.lift)
	var knocks := []
	if since > 0.0 and since <= 4.5:
		knocks.append([since, LIFT_KNOCK, 0.35, -1.0, 77.0])
	var turned := keep.basis.get_euler()
	CineLaat.ride(ship, sc.flown, Vector3.ZERO, rad_to_deg(turned.z) * FEELS, rad_to_deg(turned.x) * FEELS, knocks)
	var rode := ship.global_transform        # (where ride() had her as it put their hands)
	ship.transform = keep
	var X := ship.global_transform
	var k := sc.sway
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		rig.ride *= k
		rig.bend = rig.bend * lerpf(0.35, 1.0, k)
		rig.twist *= lerpf(0.4, 1.0, k)
		rig.arm_sway *= k
		# ---- his own way of standing
		var st: Dictionary = h.stand
		var me := float(h.side)
		rig.twist += float(st.twist) * me
		rig.bend += Vector2(float(st.over) * me, float(st.fold))
		rig.ride += Vector2(float(st.legs) * me, 0.0)
		rig.knees += Vector2(float(st.knees[0]), float(st.knees[1])) if me > 0.0 else Vector2(float(st.knees[1]), float(st.knees[0]))
		# Some of them look about as she comes off the deck, and those are
		# never quite still before it either.
		var seen := sc.t - float(sc.cut.get("sway", 0.0))
		var round := 0.0
		var nods := 0.0
		for gl in st.get("glances", []):
			var a := E(seen, float(gl[0]), float(gl[0]) + GLANCE[0]) * (1.0 - E(seen, float(gl[0]) + float(gl[1]), float(gl[0]) + float(gl[1]) + GLANCE[1]))
			round += float(gl[2]) * a
			nods += float(gl[3]) * a
		if st.has("glances"):
			var own := rig.position.x * 5.0 + rig.position.z * 3.0
			round += 3.5 * sin(sc.t * 0.9 + own) + 1.5 * sin(sc.t * 2.1 + own * 1.7)
			nods += 2.0 * sin(sc.t * 0.7 + own * 2.3)
		# Men who were aboard before their leader look round to the hatch as
		# he comes up to it, one a moment after the other, and back to
		# whatever they were looking at once it is shut.
		if sc.cut.has("aboard") and not sc.boss.is_empty() and h.rig != sc.boss.ride:
			var late := 0.28 * float(int(h.n) % 3)
			var his := E(sc.t, float(sc.boss.t_go) + 0.5 + late, float(sc.boss.t_go) + 1.3 + late) * (1.0 - E(sc.t, float(sc.boss.t_shut) - 0.6 + late, float(sc.boss.t_shut) + 0.5 + late))
			round += (float(ABOARD_EYES[0]) - float(st.head[0])) * his
			nods += (float(ABOARD_EYES[1]) - float(st.head[1])) * his
		rig.head_turn += round * me
		rig.head_nod = float(st.head[1]) + float(h.get("nod", 0.0)) + nods
		rig.head_tilt = float(st.head[2]) * me
		rig.head_free = 0.0
		# His fist stays round his handle: what it is off by is put right
		# on the hand he is asked for, a little a frame. The handle hangs
		# from its ring and goes with him (Handles): where his shoulders take
		# his hand (what CineLaat.ride asked for), as far as it swings.
		var grip: Vector3 = AttackShuttle.spot(ship, "Loop%d" % int(h.n)).origin
		if straps is Handles and not (straps as Handles).hung.is_empty() and not rig.hand_targets.is_empty():
			var ring := grip + Vector3(0.0, Handles.DROP, 0.0)
			var asked: Vector3 = (rode.affine_inverse() * (rig.hand_targets[0] as Vector3) - (h.hand as Vector3)) * lerpf(0.4, 1.0, k)
			var pull := Vector2(asked.x, asked.z).limit_length(Handles.DROP * sin(deg_to_rad(Handles.SWINGS * 0.8)))
			grip = ring + Vector3(pull.x, -sqrt(Handles.DROP * Handles.DROP - pull.length_squared()), pull.y)
		var loop: Vector3 = X * grip
		var g: Array = rig.grip_of(rig.off_hand())
		var want: Vector3 = X * (h.hand as Vector3)
		if not g.is_empty() and rig.visible:
			var miss: Vector3 = loop - (g[0] as Vector3)
			h["hand"] = (h.hand as Vector3) + X.basis.inverse() * miss.limit_length(0.2) * 0.8
			want = X * (h.hand as Vector3)
		rig.hand_targets = [want]


# ================================================================ the stage

## Who rides on which of her handles. They hang from the two rails over her
## bay, each by a ring; in her model the twelve are part of the bay's one
## mesh, and would hang dead still in fists that shake. `hang()` cuts them out
## of that mesh, each into a part of its own that turns about its ring. A held
## one goes where its man's fist is, so his hand is on its bar whatever his
## body does under it; the others hang plumb as she tilts, and swing when she
## is knocked.
class Handles extends CineLaat.Straps:
	const DROP := 0.23         ## from the rail down to the middle of a handle's bar
	const SWINGS := 15.0       ## how far one swings out from under its ring (degrees)
	const GIVES := 0.025       ## how far its webbing lets a held one's bar come up or down to the fist round it
	var hung := {}             ## the loop's number -> its part (at its ring, its bar straight down from there)
	var _rings := {}           ## the loop's number -> where its ring is on the rail (her space)
	var _loose := {}           ## the loop's number -> [the way it hangs (x, z of a unit way down), how fast that changes]
	var _was := Vector3.ZERO
	var _went := Vector3.ZERO
	var _seen := false
	static var _cut := {}      ## a bay's mesh -> [what is left of it, {loop: its handle's mesh}]

	func hang() -> void:
		var bay := AttackShuttle.part(ship, "Bay") as MeshInstance3D
		if bay == null or bay.mesh == null or not hung.is_empty():
			return
		var whole := bay.mesh
		if not _cut.has(whole):
			_cut[whole] = _cut_out(bay)
		var made: Array = _cut[whole]
		if made.is_empty():
			return
		bay.mesh = made[0]
		for n in made[1]:
			var part := MeshInstance3D.new()
			part.name = "Handle%d" % int(n)
			part.mesh = made[1][n]
			part.position = AttackShuttle.spot(ship, "Loop%d" % int(n)).origin + Vector3(0.0, DROP, 0.0)
			add_child(part)
			hung[int(n)] = part
			_rings[int(n)] = part.position

	## The bay's mesh in pieces (what a triangle joins is one piece): the
	## pieces that lie wholly under a loop's ring are that loop's handle (its
	## ring, its webbing, the two sides and the bar).
	func _cut_out(bay: MeshInstance3D) -> Array:
		var whole := bay.mesh
		if whole.get_surface_count() != 1:
			return []
		var T := AttackShuttle.spot(ship, "Bay")
		var arr := whole.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var up := PackedInt32Array()
		up.resize(vs.size())
		var first := {}
		for i in vs.size():
			var key := Vector3i((vs[i] * 2000.0).round())
			if not first.has(key):
				first[key] = i
			up[i] = first[key]
		var root := func(i: int) -> int:
			while up[i] != i:
				up[i] = up[up[i]]
				i = up[i]
			return i
		for t in range(0, idx.size(), 3):
			var a: int = root.call(idx[t])
			up[root.call(idx[t + 1])] = a
			up[root.call(idx[t + 2])] = a
		var lo := {}
		var hi := {}
		for i in vs.size():
			var r: int = root.call(i)
			var v := T * vs[i]
			lo[r] = (lo[r] as Vector3).min(v) if lo.has(r) else v
			hi[r] = (hi[r] as Vector3).max(v) if hi.has(r) else v
		var whose := {}
		var rings := {}
		for n in range(1, 13):
			rings[n] = AttackShuttle.spot(ship, "Loop%d" % n).origin + Vector3(0.0, DROP, 0.0)
		for r in lo:
			var mid: Vector3 = ((lo[r] as Vector3) + (hi[r] as Vector3)) * 0.5
			var size: Vector3 = (hi[r] as Vector3) - (lo[r] as Vector3)
			for n in rings:
				var ring: Vector3 = rings[n]
				if absf(mid.x - ring.x) < 0.02 and absf(mid.z - ring.z) < 0.05 and (lo[r] as Vector3).y > ring.y - DROP - 0.02 and (hi[r] as Vector3).y < ring.y + 0.03 and size.z < 0.2 and size.x < 0.07:
					whose[r] = n
		if whose.is_empty():
			return []
		var keep := PackedInt32Array()
		var taken := {}
		for t in range(0, idx.size(), 3):
			var r: int = root.call(idx[t])
			if whose.has(r):
				var its: PackedInt32Array = taken.get(whose[r], PackedInt32Array())
				its.append_array(idx.slice(t, t + 3))
				taken[whose[r]] = its
			else:
				keep.append_array(idx.slice(t, t + 3))
		var left := ArrayMesh.new()
		var rest := arr.duplicate()
		rest[Mesh.ARRAY_INDEX] = keep
		left.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rest)
		left.surface_set_material(0, whole.surface_get_material(0))
		var handles := {}
		for n in taken:
			var tris: PackedInt32Array = taken[n]
			var at := {}
			var order := PackedInt32Array()
			var again := PackedInt32Array()
			for i in tris:
				if not at.has(i):
					at[i] = order.size()
					order.append(i)
				again.append(at[i])
			var mine := []
			mine.resize(Mesh.ARRAY_MAX)
			var v3 := PackedVector3Array()
			for i in order:
				v3.append(T * vs[i] - (rings[n] as Vector3))
			mine[Mesh.ARRAY_VERTEX] = v3
			if arr[Mesh.ARRAY_NORMAL] != null:
				var from: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var to := PackedVector3Array()
				for i in order:
					to.append((T.basis * from[i]).normalized())
				mine[Mesh.ARRAY_NORMAL] = to
			if arr[Mesh.ARRAY_TANGENT] != null:
				var from: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
				var to := PackedFloat32Array()
				for i in order:
					var tan := (T.basis * Vector3(from[i * 4], from[i * 4 + 1], from[i * 4 + 2])).normalized()
					to.append_array([tan.x, tan.y, tan.z, from[i * 4 + 3]])
				mine[Mesh.ARRAY_TANGENT] = to
			for kind in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if arr[kind] != null:
					var from: PackedVector2Array = arr[kind]
					var to := PackedVector2Array()
					for i in order:
						to.append(from[i])
					mine[kind] = to
			if arr[Mesh.ARRAY_COLOR] != null:
				var from: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				var to := PackedColorArray()
				for i in order:
					to.append(from[i])
				mine[Mesh.ARRAY_COLOR] = to
			mine[Mesh.ARRAY_INDEX] = again
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mine)
			one.surface_set_material(0, whole.surface_get_material(0))
			handles[n] = one
		return [left, handles]

	func _process(delta: float) -> void:
		if hung.is_empty():
			return
		var dt := clampf(delta, 0.001, 0.05)
		var inv := ship.global_transform.affine_inverse()
		# What a loose one feels: which way is down in her, and how she is thrown.
		var down := (inv.basis * Vector3.DOWN).normalized()
		var now := ship.global_position
		var goes := (now - _was) / dt if _seen else Vector3.ZERO
		var thrown := inv.basis * ((goes - _went) / dt) if _seen else Vector3.ZERO
		_was = now
		_went = goes
		_seen = true
		var held := {}
		for h in holds:
			var rig: TrooperRig = h.rig
			var n := int(h.get("n", 0))
			if not hung.has(n) or not rig.is_visible_in_tree():
				continue
			var g: Array = rig.grip_of(rig.off_hand())
			if g.is_empty():
				continue
			var way: Vector3 = inv * (g[0] as Vector3) - (_rings[n] as Vector3)
			if way.y > -0.1 or way.length() > DROP + 0.1:
				continue                 # (his hand is not on it)
			held[n] = true
			var to := _hangs(n, way)
			(hung[n] as Node3D).position = (_rings[n] as Vector3) + to * clampf(way.dot(to) - DROP, -GIVES, GIVES)
			_loose[n] = [Vector2(to.x, to.z), Vector2.ZERO]
		for n in hung:
			if held.has(n):
				continue
			# A pendulum: towards plumb, thrown against her, slow to stop.
			var s: Array = _loose.get(n, [Vector2(down.x, down.z), Vector2.ZERO])
			var plumb := Vector2(down.x, down.z) - Vector2(thrown.x, thrown.z).limit_length(6.0) * 0.03
			var at: Vector2 = s[0]
			var v: Vector2 = s[1]
			var w := TAU * 1.5
			var seed := float(n) * 2.4
			v += Vector2(cos(seed), sin(seed)) * clampf(thrown.y, -8.0, 8.0) * 0.012
			v += ((plumb - at) * w * w - v * 0.4 * w) * dt
			at += v * dt
			var out := _hangs(n, Vector3(at.x, -sqrt(maxf(1.0 - at.length_squared(), 0.5)), at.y))
			(hung[n] as Node3D).position = _rings[n]
			_loose[n] = [Vector2(out.x, out.z), v]

	## Hang one the way `way` (from its ring to where it is held), no further
	## out than it swings. Returns the way it hangs, a metre long.
	func _hangs(n: int, way: Vector3) -> Vector3:
		var to := way.normalized()
		var flat := Vector2(to.x, to.z)
		var most := sin(deg_to_rad(SWINGS))
		if flat.length() > most:
			flat = flat.normalized() * most
			to = Vector3(flat.x, -sqrt(1.0 - most * most), flat.y)
		var y := -to
		var z := (Vector3(0.0, 0.0, 1.0) - y * y.z).normalized()
		(hung[n] as Node3D).basis = Basis(y.cross(z), y, z)
		return to


## What a cut wants lit: the hangar's six roof lamps (the pair by the mouth,
## the pair over her nose, the pair aft), the mouth's blue, the two beacons,
## her bay's four lamps and the lamp over the rack. (The renderer takes eight
## lamps an object: no cut has more than that reaching any one thing.)
## The roof lamps are turned well down for the alarm: they are strong, and much
## higher shares make the scramble as bright as an ordinary watch. These give
## the dark room the red beams are made for.
const MIX := {
	"alarm": {"far": 0.27, "fore": 0.27, "aft": 0.27, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 0.0, 1.0], "rack": 1.0},
	"rack": {"far": 0.27, "fore": 0.27, "aft": 0.0, "mouth": 1.0, "red": 0.35, "bay": [0.0, 0.0, 0.0, 0.0], "rack": 1.0},
	"ramp": {"far": 0.27, "fore": 0.27, "aft": 0.0, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 1.0, 1.0], "rack": 0.0},
	"inside": {"far": 0.22, "fore": 0.22, "aft": 0.0, "mouth": 1.0, "red": 1.0, "bay": [1.0, 1.0, 1.0, 1.0], "rack": 0.0},
	"pilot": {"far": 0.22, "fore": 0.22, "aft": 0.0, "mouth": 1.0, "red": 0.55, "bay": [0.0, 0.0, 0.0, 0.0], "rack": 0.0},
	"bay": {"far": 0.0, "fore": 0.0, "aft": 0.0, "mouth": 0.0, "red": 0.0, "bay": [1.0, 1.0, 1.0, 1.0], "rack": 0.0},
	"leave": {"far": 0.3, "fore": 0.27, "aft": 0.27, "mouth": 1.0, "red": 1.0, "bay": [0.0, 0.0, 0.0, 0.0], "rack": 0.0},
}


const CALM_LAMPS := 3.0        ## how much more the roof lamps give on an ordinary watch than under the alarm

## The hangar with her standing in it: {root, ship, lights}.
static func stage(s: CineShot, outside := "space", opts := {}) -> Dictionary:
	var st := CineHangar.stage(s, [], outside, opts, false)
	var root: Node3D = st.root
	# (the little ship over the craft terminal is the one she stands in for)
	ShipDecks.craft_shown(st.info, true)
	# The gunship's pad goes, and the rack's own carbines (the men's are put
	# there, each where its man's hand will find it; `rack_full`: nobody
	# arms from it in this scene, it stays as it is).
	for n in root.get_children():
		if String(n.name).begins_with("PadLine") or String(n.name).begins_with("PadBlock"):
			n.queue_free()
	var rack: Node3D = root.find_child("ArmsRack", false, false)
	if rack != null and not bool(opts.get("rack_full", false)):
		for n in rack.get_children():
			if String(n.name).begins_with("RackRifle"):
				n.queue_free()
	var cart: Node3D = root.find_child("FuelCart", false, false)
	if cart != null:
		cart.position = ShipDecks.CART_ASIDE
		cart.rotation.y = ShipDecks.CART_TURN
	s.env.ambient_light_energy = 0.62
	# ---- the room's lamps, by what they are
	var lights := {"far": [], "fore": [], "aft": [], "mouth": [], "red": [], "bay": [], "rack": [], "glow": []}
	for n in root.get_children():
		if not (n is OmniLight3D):
			continue
		var l := n as OmniLight3D
		l.set_meta("full", l.light_energy)
		if l.position.y > ShipDecks.LAMP_Y - 1.0:
			(lights.far if l.position.z < -16.0 else (lights.fore if l.position.z < -5.0 else lights.aft)).append(l)
		elif l.position.z < ShipDecks.HG_FRONT + 3.0:
			lights.mouth.append(l)
		else:
			l.visible = false
	# ---- her
	var ship := AttackShuttle.create()
	ship.name = "shuttle"
	ship.position = PARK
	s.add_child(ship)
	AttackShuttle.wings(ship, 1.0)     # folded up, as she stands on a deck
	# (the soft dark under her lies on the deck, not on her: she tilts as she lifts)
	var under := Node3D.new()
	under.name = "UnderHer"
	under.position = PARK
	root.add_child(under)
	ShipDecks.shuttle_shade(under)
	var engines := []
	for i in 6:
		var e := CineKit.engine(AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		ship.add_child(e)
		engines.append(e)
	for i in 4:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.93, 0.82)
		o.light_energy = 0.55
		o.omni_range = 3.2
		o.position = AttackShuttle.spot(ship, "Lamp%d" % (i + 1)).origin
		o.set_meta("full", 0.55)
		ship.add_child(o)
		lights.bay.append(o)
	# ---- the alarm: a beacon on the mast either side of her, a red beam going round
	var beacons := []
	for e in [[HangarBay.BEACONS[0], 0.0], [HangarBay.BEACONS[1], 2.4]]:
		var hub := Node3D.new()
		hub.position = e[0]
		root.add_child(hub)
		var beam := SpotLight3D.new()
		beam.light_color = RED
		beam.light_energy = 11.0
		beam.spot_range = 30.0      # (the far wall is 28.5 m from a mast now: at 22 m the red never got there)
		beam.spot_angle = 36.0
		beam.spot_angle_attenuation = 0.8
		beam.spot_attenuation = 0.6
		beam.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		beam.set_meta("full", 11.0)
		hub.add_child(beam)
		var lens := CineKit.glow(0.9, RED, 1.0, 1.0)
		lens.position = Vector3(0.0, 0.0, -0.25)
		hub.add_child(lens)
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.13
		cm.bottom_radius = 0.16
		cm.height = 0.24
		cap.mesh = cm
		cap.material_override = RoomDressing._emit(RED, 1.6)
		hub.add_child(cap)
		lights.red.append(beam)
		lights.glow.append(lens)
		beacons.append([hub, float(e[1])])
	# ... and a lamp over the rack
	var over := SpotLight3D.new()
	over.light_color = Color("e4ecff")
	over.light_energy = 3.0
	over.spot_range = 4.2
	over.spot_angle = 48.0
	var from := ShipDecks.RACK_AT + Vector3(1.5, 3.3, 0.0)
	over.transform = Transform3D(Basis.looking_at(ShipDecks.RACK_AT + Vector3(0.2, 1.2, 0.0) - from, Vector3.UP), from)
	over.set_meta("full", 3.0)
	root.add_child(over)
	lights.rack.append(over)
	# The handles the men ride on are hers (CineLaat.ride moves the men).
	var straps := Handles.new()
	straps.ship = ship
	ship.add_child(straps)
	ship.set_meta("straps", straps)
	return {"root": root, "ship": ship, "lights": lights, "engines": engines, "beacons": beacons, "under": under}


static func _mix(lights: Dictionary, called: String, alarm := 1.0) -> void:
	var mix: Dictionary = MIX[called]
	# (`calm`: nobody has sounded the alarm. The roof lamps are as on any
	# watch, and nothing is red.)
	var calm: bool = lights.get("calm", false)
	if calm:
		alarm = 0.0
	for key in ["far", "fore", "aft", "mouth", "red", "rack"]:
		for l in lights[key]:
			var k := float(mix[key]) * (alarm if key == "red" else 1.0)
			if calm and key in ["far", "fore", "aft"]:
				k = minf(k * CALM_LAMPS, 1.0)
			(l as Light3D).visible = k > 0.001
			(l as Light3D).light_energy = float((l as Light3D).get_meta("full")) * k
	for i in (lights.bay as Array).size():
		var l: Light3D = lights.bay[i]
		l.visible = float(mix.bay[i]) > 0.001
		l.light_energy = float(l.get_meta("full")) * float(mix.bay[i])
	for g in lights.glow:
		(g as Node3D).visible = float(mix.red) * alarm > 0.001


static func _engines(engines: Array, power: float) -> void:
	for e in engines:
		(e as Node3D).visible = power > 0.001
		for part in (e as Node).get_children():
			var mat := (part as MeshInstance3D).material_override as ShaderMaterial
			if mat:
				mat.set_shader_parameter("power", power)


# ================================================================ the boarding

## The boarding sequence. opts: party (troopers, their leader first),
## outside ("space" or "canyon"); aboard (true: the men stand in her bay
## already and we begin at the foot of her ramp, their leader on his way up
## to shut the hatch), alarm (false: an ordinary watch, no beacons and no
## klaxon), pilot (a look for whoever flies her).
static func embark(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var party: Array = opts.get("party", [])
	var st := stage(s, String(opts.get("outside", "space")), opts)
	var ship: Node3D = st.ship
	var lights: Dictionary = st.lights
	var engines: Array = st.engines
	var sc := Scene.new()
	sc.ship = ship
	sc.quiet = not bool(opts.get("alarm", true))
	if sc.quiet:
		lights["calm"] = true
		for b in st.beacons:
			(b[0] as Node3D).visible = false
	var cut := _plan(sc, party, bool(opts.get("aboard", false)))
	sc.cut = cut
	ship.add_child(sc)
	s.length = float(cut.end)
	s.set_meta("cuts", cut)
	# Their handles, as they ride: each hangs from its ring from here on.
	var straps: CineLaat.Straps = ship.get_meta("straps")
	(straps as Handles).hang()
	for m in sc.men + ([sc.boss] if not sc.boss.is_empty() else []):
		var n := int(m.get("place", BOSS_PLACE))
		var stand: Dictionary = STANDS[int(m.k) % STANDS.size()] if m.has("k") else BOSS_STAND
		# (an odd place is to port: he faces starboard, and his left is the hatch)
		var side := 1.0 if n % 2 == 1 else -1.0
		straps.holds.append({"rig": m.ride, "n": n, "hand": AttackShuttle.spot(ship, "Loop%d" % n).origin, "head": float(stand.head[0]) * side, "stand": stand, "side": side})
	# The leader's own gun waits in its clip on the wall by the hatch (his
	# pistols, if he is an ARC, are in their holsters).
	var his := "" if sc.boss.is_empty() else String((sc.boss.rig as TrooperRig).gun)
	var gun: Node3D = TrooperRig.blaster_model(CLONE) if his == "" else (null if his in ["twin", "dc17"] else Guns.model(his))
	# (you carry none)
	if gun != null and not sc.boss.is_empty() and not LiveLooks.is_general((sc.boss.rig as TrooperRig).outfit):
		gun.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(0.99, 2.25, -7.75))
		ship.add_child(gun)
		sc.wall_rifle = gun
	# ---- the pilot
	var cab := ShuttleCockpit.on(ship)
	var flies := String(opts.get("pilot", ""))
	var flier := TrooperRig.create(CLONE, Color.WHITE, flies if flies != "" else TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}     # (he is sat once she is in the picture)
	var taps_1 := ["Over4", "Over5", "Over6"]
	var taps_2 := ["Dash2", "Dash3"]
	_sounds(s, sc)
	var P := PARK
	s.cam.near = 0.05
	s.step(func(t: float, dt: float):
		sc.t = t
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		var X := ship.global_transform
		var p1 := float(cut.pilot)
		var p2 := float(cut.pilot2)
		var lift := float(cut.lift)
		var leave := float(cut.leave)
		# ---- the hatch
		var shut := 0.0
		if not sc.boss.is_empty():
			shut = E(t, float(sc.boss.t_press) + 0.2, float(sc.boss.t_shut))
		elif t >= p1:
			shut = 1.0
		AttackShuttle.hatch(ship, 1.0 - shut)
		# ---- her engines run up, she comes off the deck, her legs go up, and out
		var run_up := 0.25 * E(t, p1 - 0.4, p1 + 0.6) + 0.35 * E(t, p1 + 1.0, p1 + 4.0) + 0.9 * E(t, lift - 1.1, lift + 0.2) - 0.6 * E(t, lift + 1.2, lift + 2.6)
		var up := 0.42 * E(t, lift, lift + 1.7) + 0.58 * E(t, leave - 0.3, leave + 1.5)
		var jolt := CineLaat._ring(t - lift + 0.05, 0.8, 0.3) if t > lift - 0.05 else 0.0
		var go := maxf(t - leave - HOVERS, 0.0)
		var out := (2.0 + 0.2 * go) * go * go * E(go, 0.0, 0.9)      # (50 m: right out of the mouth before the cut)
		var hover := up * (1.0 - E(go, 0.3, 1.6))
		ship.position = P + Vector3(0.03 * sin(t * 1.9) * hover, 0.55 * up + run_up * 0.0016 * sin(t * 41.0) - 0.02 * jolt + 0.03 * sin(t * 2.6 + 1.0) * hover, -out)
		ship.rotation = Vector3(deg_to_rad(0.05 * run_up * sin(t * 33.0) + 0.9 * jolt - 1.3 * up * (1.0 - E(go, 0.0, 1.0)) - 2.4 * E(go, 0.0, 1.2)),
			0.0, deg_to_rad(run_up * (0.10 * sin(t * 5.3) + 0.07 * sin(t * 29.0)) + 1.4 * hover * sin((t - lift) * 1.1)))
		AttackShuttle.legs(ship, 1.0 - E(t, leave - 0.2, leave + 1.5))
		(st.under as Node3D).position.z = P.z - out
		ShipDecks.shade_of(st.under, clampf(1.0 - 0.6 * up - E(go, 0.8, 3.0), 0.0, 1.0))
		_engines(engines, 0.5 * E(t, p1 + 0.3, p1 + 2.0) + 0.35 * E(t, lift - 1.0, lift + 0.3) + 0.4 * E(go, 0.0, 1.2))
		sc.sway = 0.16 + 0.84 * E(t, lift - 0.15, lift + 0.5)
		sc.flown += dt * CineLaat.PACE
		X = ship.global_transform
		# ---- the alarm
		for b in st.beacons:
			(b[0] as Node3D).rotation.y = t * TAU / BEACON_T + float(b[1])
		# ---- the cockpit
		cab.power(E(t, p1 + 0.3, p1 + 2.0) if t < p1 + 2.0 else 1.0)
		seat.sway = Vector2.ZERO
		cab.tap("l", taps_1, t - (p1 + 0.5), 0.6)
		cab.tap("r", taps_2, t - (p2 + 0.15), 0.6)
		var bends := seat.sway.y        # (over to the buttons, or his arm is too short for them)
		cab.to_throttle(clampf((t - (p2 + 2.45)) / 0.75, 0.0, 1.0))
		cab.throttle(float(CineLaat._track(t - p2, [[3.2, 0.0], [3.5, 0.12], [3.75, 0.12], [4.5, 1.0]])))
		cab.stick(0.12 * CineLaat._drift(t * 0.9, 3.0) * E(t, lift - 0.8, lift + 0.6), float(CineLaat._track(t - lift, [[-0.2, 0.0], [0.8, 0.9], [2.2, 0.6]])))
		var d1 := CineLaat._drift(t * 0.45, 1.0)
		var d2 := CineLaat._drift(t * 0.4, 2.0)
		var d3 := CineLaat._drift(t * 0.5, 4.0)
		var a1 := t - p1
		var a2 := t - p2
		var lean := 5.0 * E(t, lift - 1.0, lift - 0.1) * (1.0 - E(t, lift, lift + 0.4)) - 4.0 * E(t, lift, lift + 0.4) * (1.0 - 0.5 * E(t, lift + 1.2, lift + 2.6))
		seat.sway = Vector2(0.9 * d1 - 3.0 * E(a1, 0.55, 1.05) * (1.0 - E(a1, 2.55, 3.15)) - 3.0 * E(a2, 2.45, 3.1), 0.9 * d2 + lean + bends)
		seat.sway += Vector2(-0.35 * rad_to_deg(ship.rotation.z), 1.2 * CineLaat._took(t - lift - 0.03, 0.16, 0.2))
		flier.chest_turn = 1.5 * d3 - 6.0 * E(a1, 0.55, 1.05) * (1.0 - E(a1, 2.65, 3.25))
		if t < p2:
			flier.head_nod = 1.2 * d2 + float(CineLaat._track(a1, [[0.0, 13.0], [0.7, 13.0], [1.2, -13.0], [2.5, -14.0], [3.15, 6.0]]))
			flier.head_turn = 1.5 * d1 + float(CineLaat._track(a1, [[0.0, -4.0], [0.75, -4.0], [1.25, 3.0], [1.75, 5.0], [2.45, 9.0], [3.15, -2.0]]))
		else:
			flier.head_nod = 1.2 * d2 + float(CineLaat._track(a2, [[0.0, 8.0], [0.3, 8.0], [0.8, 15.0], [2.2, 15.0], [2.6, 13.0], [3.2, 17.0], [3.7, 6.0], [4.0, 0.0], [4.25, 11.0], [4.6, -1.0], [5.5, -4.0]]))
			flier.head_turn = 1.5 * d1 + float(CineLaat._track(a2, [[0.0, -4.0], [2.2, -5.0], [2.85, 22.0], [3.5, 22.0], [4.1, 0.0], [5.0, 0.0]]))
		flier.head_tilt = 1.0 * d3 + 0.25 * rad_to_deg(ship.rotation.z)
		# ---- the cut we are on: its light and its camera
		s.shake = 0.0
		s.cam.near = 0.05
		var bob := Vector3(0.002 * sin(t * 0.9), 0.004 * sin(t * 1.1), 0.0)
		var alarm := 1.0
		if t < float(cut.rack):
			# The hangar from high on its starboard side, forward: the beacons
			# going round, her standing with her hatch down, the men running
			# for the rack on the far wall.
			_mix(lights, "alarm")
			var u := t / float(cut.rack)
			s.cam.fov = lerpf(54.0, 50.0, u)
			s.look(Vector3(9.3, 5.6, -13.6).lerp(Vector3(8.7, 5.2, -13.8), u), Vector3(-3.0, 1.8, -7.1))
		elif t < float(cut.rack2):
			# The rack, from forward of it: the men in at a run, hands on
			# carbines.
			_mix(lights, "rack")
			var u := (t - float(cut.rack)) / (float(cut.rack2) - float(cut.rack))
			# (a little wider on a man with a launcher: it is as long as he is tall, and it comes right round him)
			s.cam.fov = 45.0 if not cut.has("swaps") else SWAP_FOV
			# (the first of them has his and is off past us before we cut)
			s.look(Vector3(-8.65, 1.72, -15.0).lerp(Vector3(-8.8, 1.7, -14.85), u), Vector3(-10.6, 1.33, -12.3))
		elif t < float(cut.ramp):
			# Close, along the board from its other end: the last carbine
			# comes off its pegs.
			_mix(lights, "rack")
			var u := (t - float(cut.rack2)) / (RACK_T - RACK_CLOSE)
			s.cam.fov = 50.0
			# (we go with it a little as it comes off the board to him)
			# (at whichever slot the last carbine hangs: "close" is how far along the board from the near one)
			var along := Vector3(0.0, 0.0, float(cut.get("close", 0.0)))
			s.look(along + Vector3(-10.5, 1.5, -10.75).lerp(Vector3(-10.49, 1.49, -10.8), u), along + Vector3(-10.68, 1.4, -11.26).lerp(Vector3(-10.5, 1.36, -11.26), E(u, 0.35, 0.95)))
		elif t < float(cut.inside):
			# By the foot of the ramp: their leader waving them round and up.
			_mix(lights, "ramp")
			var u := (t - float(cut.ramp)) / (float(cut.inside) - float(cut.ramp))
			s.cam.fov = 46.0
			s.look(X * Vector3(-3.9, 1.3, -13.75).lerp(Vector3(-3.5, 1.4, -13.9), u), X * Vector3(0.35, 1.3, -11.3))
		elif t < float(cut.hatch):
			# From up in a corner at the head of her bay, down the length of
			# it to the hatch: they come in at a jog one behind another, each
			# to his own place, round, and a hand up to his handle.
			_mix(lights, "inside")
			var u := (t - float(cut.inside)) / (float(cut.hatch) - float(cut.inside))
			s.cam.fov = 60.0
			s.look(X * (Vector3(-0.6, 2.8, -2.8).lerp(Vector3(-0.56, 2.77, -2.95), u) + bob), X * Vector3(0.15, 1.9, -6.5).lerp(Vector3(0.12, 1.92, -6.2), u))
		elif t < p1:
			# By the hatch: their leader in over the sill, the flat of his
			# hand on the button, and the hatch comes up behind him.
			_mix(lights, "inside")
			var u := (t - float(cut.hatch)) / (p1 - float(cut.hatch))
			s.cam.fov = 44.0
			s.look(X * (Vector3(0.02, 2.72, -7.5).lerp(Vector3(0.08, 2.74, -7.62), u) + bob), X * Vector3(0.62, 2.28, -8.95))
		elif t < float(cut.helmet):
			# The pilot: buttons over his head, their light in his visor.
			_mix(lights, "pilot")
			var u := (t - p1) / PILOT_1
			s.cam.fov = 35.0
			s.shake = 0.05
			s.look(X * (Vector3(0.40, 4.675, -8.20).lerp(Vector3(0.355, 4.68, -8.145), u) + bob), X * Vector3(-0.035, 4.80, -7.67).lerp(Vector3(-0.03, 4.797, -7.67), u), -3.0 + 0.4 * sin(t * 0.7))
		elif t < float(cut.handle):
			# Their leader seats his helmet.
			_mix(lights, "bay")
			var u := (t - float(cut.helmet)) / HELMET
			s.cam.fov = 36.0
			s.shake = 0.04
			s.look(X * (Vector3(-0.62, 2.63, -7.52).lerp(Vector3(-0.56, 2.64, -7.46), u) + bob), X * Vector3(0.40, 2.6, -7.05))
		elif t < p2:
			# ... and his hand closes on his handle.
			_mix(lights, "bay")
			var u := (t - float(cut.handle)) / HANDLE
			s.cam.fov = 32.0
			s.shake = 0.04
			s.look(X * (Vector3(-0.38, 2.42, -7.38).lerp(Vector3(-0.34, 2.44, -7.34), u) + bob), X * Vector3(0.2, 2.68, -6.8))
		elif t < p2 + PILOT_2_WIDE:
			# The pilot's finger on the buttons under his screens.
			_mix(lights, "pilot")
			var u := (t - p2) / PILOT_2_WIDE
			s.cam.fov = 33.0
			s.shake = 0.06
			s.look(X * (Vector3(-0.305, 4.365, -8.0).lerp(Vector3(-0.29, 4.365, -8.0), u) + bob), X * Vector3(-0.035, 4.355, -8.05), -2.0)
		elif t < float(cut.sway):
			# Over his shoulder: his hand to the throttle, and she lifts.
			_mix(lights, "pilot")
			var u := (t - p2 - PILOT_2_WIDE) / (PILOT_2 - PILOT_2_WIDE)
			s.cam.fov = 35.0
			s.shake = 0.06 + 0.10 * clampf(run_up - 0.6, 0.0, 1.0)
			s.look(X * (Vector3(-0.43, 4.98, -7.27).lerp(Vector3(-0.385, 4.96, -7.33), u) + bob), X * Vector3(-0.12, 4.29, -7.99).lerp(Vector3(-0.18, 4.22, -7.92), E(u, 0.0, 0.5)), 2.0 + rad_to_deg(ship.rotation.z) * 0.7)
		elif t < leave:
			# Her bay as she comes off the deck: the men on their handles.
			_mix(lights, "bay")
			var u := (t - float(cut.sway)) / SWAY
			s.cam.fov = 60.0
			s.shake = 0.03 + 0.11 * E(t, lift - 0.1, lift + 0.25)
			# (from the head of the bay, over their shoulders: both rows of
			# them down to their leader by the hatch)
			s.look(X * (Vector3(0.0, 2.66, -2.82).lerp(Vector3(0.0, 2.63, -2.95), u) + bob), X * Vector3(0.0, 2.28, -8.5), rad_to_deg(ship.rotation.z) * 0.6)
		elif t < leave + LEAVE_FRONT:
			# The hangar, low before her nose: she hangs over the deck, her
			# legs going up.
			_mix(lights, "leave")
			var u := (t - leave) / LEAVE_FRONT
			s.cam.fov = 65.0
			s.shake = 0.1 + 0.25 * E(go, 0.9, 1.7)
			s.look(Vector3(4.6, 0.6, -15.0).lerp(Vector3(4.5, 0.62, -14.9), u), ship.position + Vector3(0.0, 3.1, -7.9))
		else:
			# ... and from behind her, as she goes out through the mouth.
			_mix(lights, "leave")
			var u := (t - leave - LEAVE_FRONT) / (LEAVE - LEAVE_FRONT)
			s.cam.fov = 50.0
			s.shake = 0.1 * (1.0 - E(go, 0.6, 2.4))
			var aim := (ship.position + Vector3(0.0, 3.2, 2.0)).lerp(Vector3(0.0, 3.6, ShipDecks.HG_FRONT - 8.0), E(u, 0.25, 1.0))
			s.look(Vector3(6.6, 2.0, 7.6).lerp(Vector3(6.0, 2.2, 6.6), u), aim)
		if alarm < 1.0:
			_mix(lights, "pilot", alarm))
	return s


## What is heard: the alarm, boots, carbines off their pegs, the hatch, her
## engines.
static func _sounds(s: CineShot, sc: Scene) -> void:
	var cut := sc.cut
	for m in sc.men:
		if m.get("aboard", false):
			continue
		if m.has("rack"):
			for clip in m.takes_t0:
				s.sounds.append([float(m.takes_t0[clip]) + float(CineMoves.note(clip, "grab", 0.3)), "rack_grab", 0.0])
		for k in 5:
			s.sounds.append([float(m.t_foot) - 0.5 + 0.21 * float(k), "step_deck", 2.0 - 0.8 * float(k)])
		# (his jog and his last steps down her bay)
		for k in 4:
			s.sounds.append([float(m.t_top) + 0.2 + 0.31 * float(k), "step_deck", -2.0 - 1.6 * float(k)])
	if not sc.boss.is_empty():
		# (their leader's stride up her ramp)
		var at := float(sc.boss.t_go) + 0.55
		while at < float(sc.boss.t_top) + 0.4:
			s.sounds.append([at, "step_deck", 0.0])
			at += 0.47
		s.sounds.append([float(sc.boss.t_press), "switches", 4.0])
		s.sounds.append([float(sc.boss.t_press) + 0.2, "ramp_move", 0.0])
		s.sounds.append([float(sc.boss.t_shut) - 0.05, "ramp_thud", 0.0])
	s.sounds.append([float(cut.pilot) + 0.45, "cockpit_on", 0.0])
	for k in 3:      # (the caps he taps: see ShuttleCockpit.tap)
		s.sounds.append([float(cut.pilot) + 1.05 + 0.6 * float(k), "switches", 0.0])
	for k in 2:
		s.sounds.append([float(cut.pilot2) + 0.7 + 0.6 * float(k), "switches", 0.0])
	# (his helmet is on already: he seats it, which is less to hear than putting it on)
	if float(cut.handle) > float(cut.helmet):
		s.sounds.append([float(cut.helmet) + float(CineMoves.note(SEAT, "on")) - HELMET_FROM + 0.14, "helmet_on", -4.0])
	s.sounds.append([float(cut.handle) + 0.5, "armour_move", 14.0])
	# (Its loudest is where she comes off the deck, and the other one's where she is over us.)
	s.sounds.append([float(cut.lift) - 4.6, "shuttle_start", 0.0])
	s.sounds.append([float(cut.leave) + 1.3, "shuttle_leave", 0.0])
	s.beds = [[0.0, float(cut.pilot) + 0.2, "room_hangar", -3.0, 0.8, 0.4], [float(cut.leave), -1.0, "room_hangar", -3.0, 0.4], [float(cut.pilot), float(cut.leave) + 0.2, "shuttle_in", 0.0, 2.5, 0.4]]
	# The alarm blows once every four turns of the beacons (klaxon.ogg is as long
	# as that), one alarm the whole time: on the deck, from inside her bay,
	# through her hull once the hatch is shut, and on the deck again as she goes.
	if sc.quiet:
		return
	s.beds.append_array([[0.0, float(cut.inside) + 0.1, "klaxon", 0.0, 0.01, 0.2, 0.0], [float(cut.inside) - 0.1, float(cut.pilot) + 0.2, "klaxon", -4.0, 0.2, 0.4, 0.0],
		[float(cut.pilot), float(cut.leave) + 0.1, "klaxon", -17.0, 0.2, 0.2, 0.0], [float(cut.leave) - 0.1, float(cut.end), "klaxon", -6.0, 0.2, 1.2, 0.0]])


# ================================================================ the crossing

const TRANSIT := 6.0           ## seconds of the crossing, at the least (the fight is read behind it: it stays as long as that takes)
const DUST := 90               ## streaks going by her
const DUST_BOX := Vector3(70.0, 44.0, 260.0)


## The crossing: her side, wings coming down, the prize burning far beyond
## her. It goes on as long as it is left on screen. opts: kind (the prize's
## model), planet, sky.
static func transit(opts := {}) -> CineShot:
	var o := opts.duplicate()
	var s := CineShots._space(o, Vector3(-24, 128, 0))
	s.length = TRANSIT
	s.cam.near = 0.3
	var rng := RandomNumberGenerator.new()
	rng.seed = 414
	# ---- where she is bound, and the world under it all
	var kind := String(o.get("kind", "munificent"))
	var W := float(CineKit.info(kind).metres)
	var big := CineKit.ship(kind, W, false)
	s.add_child(big)
	CineBreach._dead(big, -10.0)
	var burn := CineBreach._burn(big, W, rng, CineBreach._hull(big), 1.0, 9, 60)
	for i in 5:
		CineBreach._pop(burn, rng, 1.2 + 2.3 * i + rng.randf(), rng.randf_range(0.04, 0.08))
	big.rotation_degrees = Vector3(-5, 38, 9)
	CineShots._planet(s, o, Vector3(-W * 3.2, -W * 4.3, -W * 2.2), W * 3.8)
	# ---- her
	var ship := AttackShuttle.create()
	ship.name = "shuttle"
	s.add_child(ship)
	AttackShuttle.hatch(ship, 0.0)
	AttackShuttle.legs(ship, 0.0)
	var engines := []
	var tails := []
	for i in 6:
		var at := AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin
		var e := CineKit.engine(at, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		ship.add_child(e)
		engines.append(e)
		var tail := CineKit.glow(1.5, Color(0.62, 0.84, 1.0), 1.1, 0.8)
		tail.position = at + Vector3(0, 0, 0.35)
		ship.add_child(tail)
		tails.append(tail)
	var cab := ShuttleCockpit.on(ship)
	var flier := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}
	# ---- what goes by her: the only thing out here that says how fast
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 1.0)
	mm.mesh = bm
	mm.instance_count = DUST
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = mm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.albedo_color = Color(0.72, 0.82, 1.0, 0.32)
	dust.material_override = dm
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.extra_cull_margin = 400.0
	s.add_child(dust)
	var motes := []
	for i in DUST:
		motes.append([Vector3(rng.randf_range(-0.5, 0.5) * DUST_BOX.x + 8.0, rng.randf_range(-0.5, 0.5) * DUST_BOX.y, rng.randf() * DUST_BOX.z), rng.randf_range(0.7, 1.5), rng.randf_range(1.6, 4.5)])
	# (servo_turn: her wings folding down)
	s.sounds = [[0.5, "servo_turn", -9.0], [2.6, "boom_far", -20.0]]
	s.beds = [[0.0, -1.0, "shuttle_in", 0.0, 0.8]]
	s.step(func(t: float, _dt: float):
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		CineBreach._burn_frame(burn, t)
		# Her wings come down as she clears the ship, and she settles on her way.
		AttackShuttle.wings(ship, 1.0 - E(t, 0.5, 3.1))
		_engines(engines, 1.15 + 0.08 * sin(t * 7.0))
		for tail in tails:
			CineKit.set_power(tail, 1.0 + 0.12 * sin(t * 9.0 + 1.0))
		ship.position = Vector3(0.0, 0.22 * sin(t * 0.7) + 0.1 * sin(t * 1.9 + 1.0), 0.0)
		ship.rotation = Vector3(deg_to_rad(0.5 * sin(t * 0.6 + 0.5)), deg_to_rad(0.4 * sin(t * 0.43)), deg_to_rad(1.6 * sin(t * 0.52 + 0.8) + 2.2 * (1.0 - E(t, 0.0, 3.5))))
		cab.power(1.0)
		cab.to_throttle(1.0)
		cab.throttle(1.0)
		cab.stick(0.1 * CineLaat._drift(t * 0.8, 3.0), 0.5)
		seat.sway = Vector2(0.8 * CineLaat._drift(t * 0.45, 1.0), 0.8 * CineLaat._drift(t * 0.4, 2.0))
		flier.head_turn = 3.0 * CineLaat._drift(t * 0.3, 5.0)
		# The prize comes round her bow, ever slower: we are never past it.
		var near := 1.0 - exp(-t / 9.0)
		big.position = Vector3(-W * 1.75, W * 0.34, -W * (1.45 - 0.5 * near))
		big.rotation_degrees = Vector3(-5, 38.0 - 9.0 * near, 9)
		for i in DUST:
			var m: Array = motes[i]
			var p: Vector3 = m[0]
			var z := fposmod(p.z + 95.0 * float(m[1]) * t, DUST_BOX.z) - DUST_BOX.z * 0.5
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, float(m[2]))), Vector3(p.x, p.y, z)))
		# From off her starboard side: she comes up into the middle of the
		# picture and stays there.
		var come := E(t, 0.0, 5.0)
		var back := 1.0 - exp(-t / 14.0)
		var eye := Vector3(lerpf(50.0, 45.0, back), lerpf(3.4, 5.6, back) + 0.15 * sin(t * 0.33), lerpf(3.0, 9.5, back))
		s.cam.fov = lerpf(31.0, 29.0, back)
		s.shake = 0.05
		s.look(eye, Vector3(0.0, 0.9, lerpf(-9.0, -0.6, come)), 1.2 * sin(t * 0.27)))
	return s


# ================================================================ the landing

## She lands in the prize's bay: the pilot presses a button, her nose ramp
## comes down, the clones rush out to defensive positions, and their leader
## walks out after them, looks his weapon over close up, picks up the pace to
## his squad and presses his comms. Then the fight.
##
## She comes in through the prize's torn blast doors (CineBreach's bay) and
## stands nose down the bay. The men are planned in the space of where she
## stands (`pad`: the same as her own while she is down), so that she can
## leave without them.
const LAND_AT := Vector3(1.0, 0.0, -4.0)
const L_IN := 5.0              ## she comes in and sets down: her legs are on the deck at L_DOWN
const L_DOWN := 4.2
## With her wings spread she is 14.5 m from wing tip to fin and 32 m across,
## and the prize's doorway is 12 m by 34: she would come in through its lintel,
## and fold her wings up through the roof. So her wings are up before she is at
## the doorway (9.7 m then, as she stands on a deck), and she comes in this high
## over the deck: a metre under the lintel, with as much under her belly.
const L_LOW := 1.3
const L_PILOT := 1.75          ## the pilot's button
const L_HATCH := 1.6           ## her hatch comes down in this
const L_FIRST := 0.1           ## the first man is at its sill this long after it is down
## The ride's music stays up through the landing and goes down as the squad
## moves off into the ship (from the first boot on the hatch would be too
## soon), so that it is at the level it would have under a fight as the scene
## ends; what is left goes in the fight's first seconds (main._board_prize:
## Sfx.let_go) while the deck's own song comes up. Only where the scene is told
## to (`music_sinks`): the fight that follows has other music.
const L_MUSIC := -16.0         ## where it has sunk to as the scene ends, dB
const L_ROOM_OUT := 2.6        ## the bay's own sound takes this long to go, under the first moments of the fight: no hard edge there either
const L_RUNS := 4.14           ## the pace "run_to_knee" is entered at
const L_BOSS := 0.9            ## their leader is on his way this long after the last man is at the sill
const L_WALKS := 2.4           ## ... at a walk this long before he looks his carbine over
## Once on his knee he looks to his left and gives the others a hand signal.
## Then they move again, and he gets up and walks on as he uses his comms.
const SIGNAL := "board/knee_signal"
const RISE := "board/rise_comms"
const L_KNEELS := 0.45         ## on his knee this long before he looks round at them
const L_SIGNAL := 2.92         ## the signal, until his hand is back on his carbine and he gets up
const L_UP := 0.55             ## into his getting up, we cut to him close
const L_WORD := 2.7            ## ... for this long: his fingers on his comlink as he walks
const L_ON := 2.3              ## and from beside her, after them all: she stays where she is
## His word is to her pilot, and she shuts up behind them. Her hatch starts up
## this long after his fingers are on his comlink, and is up in this: just
## before we leave him, so that it is all seen over his shoulder, and what we
## see next is her standing shut with her lamps on.
const L_SHUT_AFTER := 0.35
const L_SHUTS := 1.5
## Where they go down on a knee: an arc before her ramp (degrees off her
## nose, metres from the ramp's foot). Its middle is their leader's.
## Where each goes down: degrees off her nose from the foot of her ramp, and
## metres out from it. A fan before her, wide enough to hold the deck, that a
## man can run out to off the FOOT of her ramp: on a ring right round her
## they left the ramp over its sides near the top of it, and dropped half a
## metre in one frame as they did. The way he faces there is the way his run
## brings him (_comes_round): one even bend from the foot of the ramp.
const COVER := [[-22.0, 9.8], [13.0, 9.2], [-38.0, 9.6], [33.0, 10.0], [-11.0, 6.4], [40.0, 9.4], [-44.0, 9.0]]
## How far past the foot of her ramp each runs straight before he turns for
## his place (her space, z).
const OFF_RAMP := -12.95
const KNEE := "shuttle/run_to_knee"
## No two of them come out of her alike: the run each comes out at and how fast
## (m/s, and the metres a second of its clip covers), where across her ramp,
## how long after the man before him, how he waits on his knee (carbine
## across him, or up to his eye) and where his eyes go meanwhile (degrees
## from side to side, how slowly, and round to which side he mostly looks),
## how long after his leader's hand goes out he is on his way again, and how
## he gets up (UPS). And what he does as he moves up the bay (_prowls), in
## seconds from when we see them all from ahead (the cut "on"): "scan" = where
## he looks, each [from, held for, round to his left, down (degrees)]; "body"
## = how much of that his chest and his carbine turn with his head; "eye" =
## his carbine up toward his eye, each [from, held for, how far (0 to 1)].
## The men with it up look where it points: most of their turn is the body's.
const OUTS := [
	{"run": "loco/sprint_forward", "pace": 4.1, "v": 4.6, "lane": -0.3, "gap": 0.0, "low": "loco/idle_crouching", "eyes": [16.0, 0.21, -14.0], "after": 0.45, "up": "go", "scan": [[-1.3, 1.2, 36.0, 2.0], [0.75, 1.3, -30.0, 0.0]], "body": 0.3},
	{"run": "loco/run_forward", "pace": 4.5, "v": 4.25, "lane": 0.3, "gap": 0.36, "low": "loco/idle_crouching_aiming", "eyes": [7.0, 0.16, 5.0], "after": 1.25, "up": "low", "scan": [[0.3, 1.6, -22.0, 0.0]], "body": 0.85, "eye": [[-0.5, 3.5, 0.7]]},
	{"run": "act/run", "pace": 4.0, "v": 3.9, "lane": -0.14, "gap": 0.54, "low": "loco/idle_crouching", "eyes": [20.0, 0.17, -20.0], "after": 0.8, "up": "go", "scan": [[0.1, 0.9, -34.0, -3.0], [1.45, 1.2, 24.0, -6.0]], "body": 0.3, "eye": [[1.2, 2.0, 0.55]]},
	{"run": "loco/sprint_forward", "pace": 4.1, "v": 4.75, "lane": 0.34, "gap": 0.33, "low": "loco/idle_crouching", "eyes": [18.0, 0.24, 16.0], "after": 1.7, "up": "go", "scan": [[-1.0, 1.9, 22.0, 0.0]], "body": 0.8, "eye": [[-1.2, 2.2, 0.9]]},
	{"run": "loco/run_forward", "pace": 4.5, "v": 4.3, "lane": -0.26, "gap": 0.5, "low": "loco/idle_crouching_aiming", "eyes": [6.0, 0.19, -4.0], "after": 0.2, "up": "low", "scan": [[-0.4, 1.1, -32.0, 3.0], [1.2, 1.3, 26.0, 0.0]], "body": 0.35},
	{"run": "act/run", "pace": 4.0, "v": 4.0, "lane": 0.16, "gap": 0.41, "low": "loco/idle_crouching", "eyes": [22.0, 0.15, 24.0], "after": 2.05, "up": "go", "scan": [[0.25, 0.8, 62.0, 0.0]], "body": 0.3},
	{"run": "loco/sprint_forward", "pace": 4.1, "v": 4.45, "lane": -0.05, "gap": 0.46, "low": "loco/idle_crouching_aiming", "eyes": [8.0, 0.2, -8.0], "after": 1.45, "up": "low", "scan": [[0.6, 1.5, 16.0, 0.0]], "body": 0.9, "eye": [[0.4, 3.0, 0.65]]},
]
## Up off his knee and on down the bay: the move, the walk it goes over into
## (from the move's note "leave"), the pace that walk is made for and the
## pace he goes at (m/s), and when the walk's boots are down.
const UPS := {
	"go": {"clip": "board/rise_go", "walk": "loco/walk_forward", "pace": 1.65, "v": 1.5, "treads": {"len": 1.0, "l": [0.29, 0.8], "r": [0.79, 1.36]}},
	"low": {"clip": "board/rise_low", "walk": "loco/walk_crouching_forward", "pace": 1.9, "v": 1.55, "treads": {"len": 1.0, "l": [0.28, 0.82], "r": [0.79, 1.4]}},
}
## How a man runs out who has no carbine, so that he doesn't run as if he held
## one: the run, the pace it is made for, and how much slower he is with it.
## Two pistols: the plain run, shoulders square, and GunHold has them up beside
## his head. A Z-6: never the sprint, and a little behind the others' pace (not
## the boarding's HEAVY: the man behind him would be on his heels by the knee).
const L_RUN_AS := {
	"twin": {"run": "act/run", "pace": 4.0},
	"z6": {"run": "loco/run_forward", "pace": 4.5, "slower": 0.92},
}
const SCANS := [0.6, 0.75]     ## how long his eyes take to get somewhere, and to come back
const ON_AHEAD := 11.0         ## how far down the bay each is bound: further than he gets before we leave them (metres)


## The way a man is heading (radians off her nose) as he comes to the last
## `straight` metres before `spot`, having set off down her nose line from
## `off` and come round in one even bend: the bend of a circle turns twice as
## far as the line across it lies off the way he set out.
static func _comes_round(off: Vector2, spot: Vector2, straight: float) -> float:
	var lo := -1.4
	var hi := 1.4
	for i in 24:
		var h := (lo + hi) * 0.5
		var q := spot - Vector2(sin(h), -cos(h)) * straight
		if atan2(q.x - off.x, off.y - q.y) > h * 0.5:
			lo = h
		else:
			hi = h
	return (lo + hi) * 0.5


static func _land_plan(sc: Scene, party: Array) -> Dictionary:
	var pad := sc.pad
	var cut := {"in": 0.0, "pilot": L_IN, "ramp": L_IN + L_PILOT}
	var t_open := float(cut.ramp) + 0.15
	cut["open"] = t_open
	var foot3 := AttackShuttle.spot(sc.ship, "RampFoot").origin
	var foot := Vector2(foot3.x, foot3.z)
	var sprint := "loco/sprint_forward"
	var stride := float(CineHangar.TREADS[sprint].len)
	var enter := float(CineMoves.note("run_to_knee", "enter"))
	var knee_len := CineSteps.length(KNEE)
	var knee_to := CineSteps.root_end(KNEE)
	var t_top := t_open + L_HATCH + L_FIRST
	var last := t_top
	var troopers: Array = party.slice(1, MOST)
	for j in troopers.size():
		var m := _actor(troopers[j], pad)
		var o: Dictionary = OUTS[j % OUTS.size()]
		# (what he has in his hands says how he runs, not his place in the file)
		var gun := (m.rig as TrooperRig).gun
		if L_RUN_AS.has(gun):
			var as_he: Dictionary = L_RUN_AS[gun]
			o = o.duplicate()
			o["run"] = as_he.run
			o["pace"] = as_he.pace
			o["v"] = float(o.v) * float(as_he.get("slower", 1.0))
		if gun == "twin":
			(m.rig as TrooperRig).carry = "run"
		var clip := String(o.run)
		var cover: Array = COVER[j % COVER.size()]
		var a := deg_to_rad(float(cover[0]))
		var spot := foot + Vector2(sin(a), -cos(a)) * float(cover[1])
		var lane := float(o.lane)
		var from := Vector2(lane, -4.6)
		var off := Vector2(lane, OFF_RAMP)
		# Down her bay and her ramp at a run, straight to the foot of it,
		# and round in one even bend to where the stop takes him over (at
		# the stop's own pace) and sets him down on his place.
		var h := _comes_round(off, spot, knee_to.origin.z)
		var dir := Vector2(sin(h), -cos(h))
		var q := spot - dir * knee_to.origin.z
		var arm := off.distance_to(q) * 0.34
		var run := _run_leg(clip, 1.0 / float(o.pace), [from, from.lerp(off, 0.33), from.lerp(off, 0.67), off, off + Vector2(0.0, -arm), q - dir * arm, q], float(o.v), L_RUNS, 0.0)
		# (his stride comes out where the stop begins: on the same boot)
		var whole := float(CineHangar.TREADS[clip].len)
		var ends := _stride_on(sprint, enter, clip)
		run["c1"] = ends + ceilf((float(run.len) * float(run.per) - ends) / whole) * whole
		run["blend"] = 0.0
		run["treads"] = JOGS[clip].treads
		last += float(o.gap)
		run["t0"] = last - (RAMP_TOP - from.y) / -float(o.v)
		run["t1"] = float(run.t0) + float(run.takes)
		m.legs.append(run)
		var base := _at(q.x, q.y, atan2(dir.x, dir.y))
		var knee := CineHangar._clip_leg(KNEE, float(run.t1), 1.0, 0.0, knee_len, base, 0.05 if clip == sprint else 0.14)
		m.legs.append(knee)
		var down := base * knee_to
		var there := _at(down.origin.x, down.origin.z, atan2(dir.x, dir.y))
		m.legs.append({"kind": "stand", "clip": String(o.low), "t0": float(knee.t1), "at": there, "phase": 0.37 * float(j), "blend": 0.3})
		m["from"] = float(run.t0)
		m["t_knee"] = float(knee.t0)
		m["t_low"] = float(knee.t1)
		m["there"] = there
		m["out"] = o
		m["dir"] = dir
		sc.men.append(m)
	# ---- their leader: down the ramp at a walk, his carbine looked over,
	# then at a run out to them, and down on a knee among them
	var t_go := last + 6.0
	if party.is_empty():
		cut["check"] = last + 2.0
		cut["run"] = float(cut.check) + 0.1
		cut["signal"] = float(cut.run) + 2.0
		cut["word"] = float(cut.signal) + 1.0
	else:
		var m := _actor(party[0], pad)
		var easy := float(CineMoves.note("walk_rifle", "speed"))
		var t := last + L_BOSS
		var p0 := Vector2(0.05, -7.5)
		var p1 := p0 + Vector2(0.0, -easy * L_WALKS)
		var walk := _run_leg("shuttle/walk_rifle", 1.0 / easy, [p0, p0.lerp(p1, 0.33), p0.lerp(p1, 0.67), p1], easy, easy, 0.0)
		walk["run"] = false
		walk["blend"] = 0.0
		walk["t0"] = t
		walk["t1"] = t + L_WALKS
		m.legs.append(walk)
		m["from"] = t
		t += L_WALKS
		var looks := CineSteps.length("shuttle/check_walk")
		var p2 := p1 + Vector2(0.0, -easy * looks)
		var check := _run_leg("shuttle/check_walk", 1.0 / easy, [p1, p1.lerp(p2, 0.33), p1.lerp(p2, 0.67), p2], easy, easy, 0.0)
		check["run"] = false
		check["blend"] = 0.05
		check["c1"] = looks
		check["t0"] = t
		check["t1"] = t + looks
		m.legs.append(check)
		m["t_check"] = t
		cut["check"] = t - 0.15
		t += looks
		cut["run"] = t - 0.3
		var w2r := "shuttle/walk_to_run"
		var base := _at(p2.x, p2.y, PI)
		var off := CineHangar._clip_leg(w2r, t, 1.0, 0.0, CineSteps.length(w2r), base, 0.0)
		m.legs.append(off)
		t = float(off.t1)
		var p3 := (base * CineSteps.root_end(w2r)).origin
		var leave := float(CineMoves.note("walk_to_run", "leave"))
		var strides := fposmod(enter - leave, stride)
		var per := 1.0 / 4.1
		var p4 := Vector2(p3.x, p3.z - strides / per)
		var run := _run_leg(sprint, per, [Vector2(p3.x, p3.z), Vector2(p3.x, p3.z).lerp(p4, 0.33), Vector2(p3.x, p3.z).lerp(p4, 0.67), p4], 4.1, 4.1, leave)
		run["blend"] = 0.0
		run["t0"] = t
		run["t1"] = t + float(run.takes)
		m.legs.append(run)
		t = float(run.t1)
		var kb := _at(p4.x, p4.y, PI)
		var knee := CineHangar._clip_leg(KNEE, t, 1.0, 0.0, knee_len, kb, 0.05)
		m.legs.append(knee)
		t = float(knee.t1)
		var down := kb * knee_to
		var there := _at(down.origin.x, down.origin.z, PI)
		m.legs.append({"kind": "stand", "clip": "loco/idle_crouching", "t0": t, "at": there, "phase": 0.0, "blend": 0.2})
		cut["signal"] = t + 0.1
		# On his knee among them: he looks round to his left at them, and
		# his hand sends them on.
		t += L_KNEELS
		var sig := CineHangar._clip_leg(SIGNAL, t, 1.0, 0.0, L_SIGNAL, there, 0.25)
		m.legs.append(sig)
		m["t_signal"] = t
		t_go = t + float((CineMoves.note(SIGNAL, "go") as Array)[0])
		# ... and he is up after them, his fingers to his comlink as he walks.
		t += L_SIGNAL
		var up := CineHangar._clip_leg(RISE, t, 1.0, 0.0, CineSteps.length(RISE), there, 0.22)
		m.legs.append(up)
		m["t_up"] = t
		cut["word"] = t + L_UP
		var p5 := (there * CineSteps.root_end(RISE)).origin
		var on := _run_leg("shuttle/walk_rifle", 1.0 / easy, [Vector2(p5.x, p5.z), Vector2(p5.x, p5.z - 1.5), Vector2(p5.x, p5.z - 3.0), Vector2(p5.x, p5.z - 4.5)], easy, easy, float(CineMoves.note(RISE, "leave")))
		on["run"] = false
		on["blend"] = 0.0
		on["t0"] = float(up.t1)
		on["t1"] = float(up.t1) + float(on.takes)
		m.legs.append(on)
		m["at"] = there
		sc.boss = m
	cut["go"] = t_go
	cut["on"] = float(cut.word) + L_WORD
	cut["end"] = float(cut.on) + L_ON
	# ---- and his men, each in his own time: up off his knee and on down
	# the bay, carbine up
	for m in sc.men:
		var o: Dictionary = m.out
		var u: Dictionary = UPS[String(o.up)]
		var there: Transform3D = m.there
		var dir: Vector2 = m.dir
		var t := t_go + float(o.after)
		var rise := CineHangar._clip_leg(String(u.clip), t, 1.0, 0.0, CineSteps.length(String(u.clip)), there, 0.22)
		m.legs.append(rise)
		m["t_up"] = t
		var a3 := (there * CineSteps.root_end(String(u.clip))).origin
		var a := Vector2(a3.x, a3.z)
		var b := Vector2(a.x * 0.85 + dir.x * 1.2, a.y - ON_AHEAD)
		var on := _run_leg(String(u.walk), 1.0 / float(u.pace), [a, a + dir * 1.7, b + Vector2(0.0, 2.4), b], float(CineMoves.note(String(u.clip), "speed")), float(u.v), float(CineMoves.note(String(u.clip), "leave")))
		on["run"] = false
		on["blend"] = 0.0
		on["treads"] = u.treads
		on["t0"] = float(rise.t1)
		on["t1"] = float(rise.t1) + float(on.takes)
		m.legs.append(on)
	return cut


## The men of the landing at the scene's moment.
static func _land_frame(sc: Scene, dt: float) -> void:
	var t := sc.t
	var boss := sc.boss
	var inv := sc.pad.global_transform.affine_inverse()
	var t_go := float(sc.cut.get("go", 1e9))
	for m in sc.men:
		var rig: TrooperRig = m.rig
		rig.visible = t >= float(m.from)
		if not rig.visible:
			continue
		var leg := _step(sc, m, dt)
		# (a long gun comes down her bay and her ramp as it went up them)
		CineMoves.carry(rig, "close" if t < float(m.from) + 0.55 else "")
		if rig.gun == "twin":
			# (his pistols are out before he is down her ramp, up beside his
			# head as he has them wherever he runs, and they stay there on
			# his knee and as he moves on. With them in their holsters his
			# empty hands would run as the men with carbines do.)
			rig.carry = "run" if t <= float(m.t_knee) + 0.15 else ("low" if t < float(m.t_up) + 0.5 else "walk")
		if String((m.out as Dictionary).run) == JOG:
			# (in one hand on that run, until both have it again as he stops)
			_runs_with(rig, 1.0 - E(t, float(m.t_knee) + 0.04, float(m.t_knee) + 0.4))
		if String(leg.kind) != "stand" and t < float(m.t_up):
			continue
		# On his knee he watches his own arc of the bay, in his own time;
		# and when his leader's hand goes out he looks round at it, and has
		# his eyes ahead again as he gets up.
		var o: Dictionary = m.out
		var eyes: Array = o.eyes
		var low := TrooperRig.ease(t, float(m.t_low) + 0.2, float(m.t_low) + 1.1) * (1.0 - TrooperRig.ease(t, float(m.t_up) - 0.1, float(m.t_up) + 0.5))
		var turn := float(eyes[2]) + float(eyes[0]) * CineLaat._drift(t * float(eyes[1]), 3.1 * float(m.t_low))
		var nod := 2.0 * CineLaat._drift(t * 0.13, 1.7 * float(m.t_low))
		if not boss.is_empty():
			var to: Vector3 = inv * (boss.rig as TrooperRig).global_transform.origin - (m.there as Transform3D).origin
			var round := rad_to_deg(angle_difference(atan2((m.dir as Vector2).x, (m.dir as Vector2).y), atan2(to.x, to.z)))
			var heard := TrooperRig.ease(t, t_go - 0.55 + 0.4 * float(o.after), t_go + 0.1 + 0.4 * float(o.after)) * (1.0 - TrooperRig.ease(t, float(m.t_up) - 0.3, float(m.t_up) + 0.25))
			turn = lerpf(turn, clampf(round, -62.0, 62.0), heard)
			nod = lerpf(nod, 3.0, heard)
		# Up and moving, nobody stares ahead: every man's eyes wander a
		# little, some look about them, and some have the carbine up.
		var moving := E(t, float(m.t_up) + 0.7, float(m.t_up) + 1.5)
		var on := t - float(sc.cut.get("on", 1e9))
		var about := float(eyes[0]) * 0.45 * CineLaat._drift(t * float(eyes[1]) * 1.4, 5.3 * float(m.t_low))
		var down := 0.0
		for g in o.get("scan", []):
			var a := E(on, float(g[0]), float(g[0]) + float(SCANS[0])) * (1.0 - E(on, float(g[0]) + float(g[1]), float(g[0]) + float(g[1]) + float(SCANS[1])))
			about += float(g[2]) * a
			down += float(g[3]) * a
		var eye := 0.0
		for g in o.get("eye", []):
			eye += float(g[2]) * E(on, float(g[0]), float(g[0]) + 0.55) * (1.0 - E(on, float(g[0]) + float(g[1]), float(g[0]) + float(g[1]) + 0.7))
		_prowls(rig, turn * low + about * moving, nod * low + down * moving, float(o.get("body", 0.3)) * moving, eye * moving)
	var m := boss
	if m.is_empty():
		return
	var rig: TrooperRig = m.rig
	rig.visible = t >= float(m.from)
	if not rig.visible:
		return
	var leg := _step(sc, m, dt)
	var clip := String(leg.clip)
	var a := t - float(leg.t0)
	rig.one_hand_w = 0.0
	if rig.gun != "":
		_leads_with(rig, m, clip, a)
		return
	if clip == "shuttle/check_walk":
		CineMoves.rifle(rig, "check_walk", a)
	elif clip == SIGNAL or (clip == RISE and a < 0.3):
		# His carbine is in his right hand alone while his left is up: it
		# stays as it lay in both, its muzzle a little lower.
		var since := t - float(m.t_signal)
		var off: Array = CineMoves.note(SIGNAL, "off")
		if not m.has("lay") or since < float(off[0]) - 0.28:
			m["lay"] = -rig.gun_held().basis.z.normalized()
		var alone := TrooperRig.ease(since, float(off[0]) - 0.26, float(off[0]) - 0.02) * (1.0 - TrooperRig.ease(since, float(off[1]) - 0.05, float(off[1]) + 0.22))
		var sags := TrooperRig.ease(since, float(off[0]), float(off[0]) + 0.5) * (1.0 - TrooperRig.ease(since, float(off[1]) - 0.5, float(off[1])))
		rig.one_hand = ((m.lay as Vector3) + Vector3(0.0, -0.07 * sags, 0.0)).normalized()
		rig.one_hand_w = alone
	elif clip == RISE and a >= float(CineMoves.note(RISE, "arms")):
		CineMoves.rifle(rig, RISE, a)


## A carbine in his right hand alone as he runs with his arms going (the
## hub's run). Left to hang it points straight at the deck however his fist
## goes. A man with three kilos in one hand doesn't pump that arm as he does
## the other: it swings less than half as far, close in by his hip, and the
## carbine lies along his forearm, its muzzle ahead of him and down, rising as
## his hand comes forward and dipping as it goes back. `w`: how much of this
## (0 = as the clip has him). After his clip has run, every frame.
const PUMPS := Vector3(-0.07, -0.33, -0.02)     ## the middle of his right fist's swing in that run (from his shoulder: x his left, z ahead)
const CARRIES_AT := Vector3(-0.075, -0.355, 0.07)
const CARRY_SWINGS := Vector3(0.3, 0.4, 0.45)
const CARRY_WAY := Vector3(-0.03, -0.62, 0.78)

static func _runs_with(rig: TrooperRig, w: float) -> void:
	rig.one_hand_w = 0.0
	if w <= 0.001 or rig.gun != "":
		return
	var B := rig.global_transform.basis.orthonormalized()
	var shoulder := rig.bone_pos("r_upper")
	var pumps := B.inverse() * (rig.bone_pos("r_hand") - shoulder) - PUMPS
	var s := clampf(pumps.z / 0.23, -1.2, 1.2)
	var way := (CARRY_WAY + Vector3(0.0, 0.14 * s, 0.06 * s)).normalized()
	rig.reach_hand("r", shoulder + B * (CARRIES_AT + pumps * CARRY_SWINGS), B * way, Vector3(-0.3, -0.25, -0.92), 1.0, w)
	rig.one_hand = way
	rig.one_hand_w = w
	rig.regrip()


## A man moving up with his eyes open. His head goes `round` to his left
## and `down` (degrees); his chest takes `body` of that turn, and his carbine
## goes where his chest does. `eye`: his carbine brought up out of the walk's
## hold toward his eye, 0 to 1, his head down to it. After his clip has run,
## every frame; it is the only thing that may nudge his chest, neck and head.
const EYE_LIFT := Vector3(0.012, 0.115, -0.03)   ## his own space: x his left, z ahead

static func _prowls(rig: TrooperRig, round: float, down: float, body: float, eye: float) -> void:
	eye = clampf(eye, 0.0, 1.0)
	var rest := round * (1.0 - body)
	rig.nudge("chest", 0.0, round * body)
	rig.nudge("neck", down * 0.35 + 2.0 * eye, rest * 0.4)
	rig.nudge("head", down * 0.65 + 4.0 * eye, rest * 0.6, 3.0 * eye)
	if eye <= 0.001 or rig.gun != "":
		return
	# (Both hands go up as one, each as its clip has it turned; the reach
	# comes on over the first of the way, so that his arms don't start.)
	var B := rig.global_transform.basis.orthonormalized()
	for s in ["r", "l"]:
		var hand := rig.bone_pos(s + "_hand")
		rig.reach_hand(s, hand + B * EYE_LIFT * eye, rig.bone_pos(s + "_finger") - hand, B.inverse() * (rig.bone_pos(s + "_fore") - rig.bone_pos(s + "_upper")), 1.0 if s == "r" else 0.8, E(eye, 0.0, 0.2))
	rig.regrip()


## Their leader's part of it with anything but a carbine: his clips know no
## other gun, so it is in the hold that goes with what he does (GunHold). He
## looks it over upright before him (an ARC spins his pistols), has it low in
## his right hand while his left sends them on, and at his side as he calls it in.
static func _leads_with(rig: TrooperRig, m: Dictionary, clip: String, a: float) -> void:
	rig.carry = ""
	if clip == "shuttle/check_walk":
		if rig.gun == "twin":
			if a > 0.35 and not m.has("spun"):
				m["spun"] = true
				rig.hold.twirl(2)
		elif a > 0.1 and a < CineSteps.length(clip) - 0.45:
			rig.carry = "check" if rig.gun == "dc15a" else "reload"
	elif rig.gun == "twin" and (clip == KNEE or clip == "loco/idle_crouching"):
		# (An ARC's left hand is empty before he calls with it: that pistol
		# goes home as he comes down on his knee, and it stays there until he
		# has made his call too.)
		rig.one_hand_w = 1.0 if clip != KNEE or a > CineSteps.length(KNEE) - 1.25 else 0.0
		rig.hold.haste = 0.65 if clip == KNEE else 1.0      # (nobody waits for that hand yet)
		_on_his_knee(rig, 1.0 if clip != KNEE else E(a, CineSteps.length(KNEE) - 0.45, CineSteps.length(KNEE) - 0.1))
	elif clip == SIGNAL:
		var off: Array = CineMoves.note(SIGNAL, "off")
		rig.carry = "low"
		rig.one_hand_w = 1.0 if rig.gun == "twin" or (a > float(off[0]) - 0.22 and a < float(off[1]) - 0.05) else 0.0
		if rig.gun == "twin":
			_on_his_knee(rig, 1.0 - E(a, float(off[0]) - 0.05, float(off[0]) + 0.4) + E(a, float(off[1]) - 0.5, float(off[1]) - 0.1))
	elif clip == RISE:
		if a < float(CineMoves.note(RISE, "arms")):
			rig.carry = "low"
			rig.one_hand_w = 1.0 if rig.gun == "twin" else 0.0
			if rig.gun == "twin":
				_on_his_knee(rig, 1.0 - E(a, 0.12, 0.5))      # (and he pushes himself up off it)
		else:
			rig.carry = "one" if rig.gun == "dc15a" else "walk"
			rig.one_hand_w = 1.0


## An empty left hand has no gun to be on as he kneels: it lies on his knee.
static func _on_his_knee(rig: TrooperRig, w: float) -> void:
	var B := rig.global_transform.basis.orthonormalized()
	var hip := rig.bone_pos("l_thigh")
	var knee := rig.bone_pos("l_calf")
	var along := (knee - hip).normalized()
	var up := (B.y - along * B.y.dot(along)).normalized()
	rig.lay_hand("l", knee - along * 0.03 + up * 0.095 * rig.size(), (along * 0.8 - B.y * 0.35 - B.x * 0.3).normalized(), -up, B * Vector3(0.85, -0.5, -0.2), 0.45, -1.0, w)


## The landing in the prize's hangar. opts: party (their leader first), kind,
## ship (ours, far off through the doorway), planet, sky.
static func land(opts := {}) -> CineShot:
	var o := opts.duplicate()
	var s := CineShots._space(o, Vector3(-24, 128, 0))
	s.holds = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	var bay := CineBreach._hangar(s, rng)
	var root: Node3D = bay.root
	var zf := -CineBreach.BAY.z * 0.5
	s.sun.light_energy = 0.0
	s.fill.light_energy = 0.04
	s.env.ambient_light_energy = 0.22
	# One lamp still burns under the roof, over where his men kneel: it puts
	# their shadows on the deck, which the bay's own lamps don't.
	for d: OmniLight3D in bay.dims:
		d.light_energy *= 0.7
	var work_lamp := SpotLight3D.new()
	work_lamp.position = Vector3(3.5, CineBreach.BAY.y - 1.1, 3.5)
	work_lamp.basis = Basis.looking_at(Vector3(0.8, 0.0, 15.5) - work_lamp.position, Vector3.UP)
	work_lamp.light_color = Color(0.8, 0.89, 1.0)
	work_lamp.light_energy = 6.5
	work_lamp.spot_range = 34.0
	work_lamp.spot_angle = 46.0
	work_lamp.spot_attenuation = 0.8
	work_lamp.spot_angle_attenuation = 0.7
	work_lamp.shadow_enabled = true
	work_lamp.shadow_bias = 0.03
	work_lamp.shadow_normal_bias = 1.0
	work_lamp.shadow_blur = 1.4
	root.add_child(work_lamp)
	CineBreach._slab(root, Vector3(1.6, 0.1, 0.5), work_lamp.position + Vector3(0, 0.16, 0), Vector3.ZERO, CineBreach._lit(Color(0.8, 0.89, 1.0), 2.4))
	var ours_kind := String(o.get("ship", "mixoo"))
	var ours := CineKit.ship(ours_kind, float(CineKit.info(ours_kind).metres))
	ours.position = CineBreach.SET_AT + Vector3(-190.0, 95.0, zf - 1500.0)
	ours.rotation_degrees = Vector3(0, 62, 0)
	s.add_child(ours)
	# What the blast threw down the bay is cleared from where she sets down
	# and where they run.
	for c in root.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh):
			continue
		var size := (mi.mesh as BoxMesh).size
		if maxf(size.x, size.z) < 2.0 and size.y > 0.045 and mi.position.y < 1.0 and absf(mi.position.x - LAND_AT.x) < 8.5 \
				and mi.position.z > LAND_AT.z - 11.5 and mi.position.z < LAND_AT.z + 30.0:
			mi.visible = false
	# ---- her, and where she stands
	var pad := Node3D.new()
	pad.name = "pad"
	pad.transform = Transform3D(Basis(Vector3.UP, PI), LAND_AT)
	root.add_child(pad)
	var ship := AttackShuttle.create()
	ship.name = "shuttle"
	root.add_child(ship)
	var engines := []
	for i in 6:
		var e := CineKit.engine(AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		ship.add_child(e)
		engines.append(e)
	var lamps := []
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.93, 0.82)
		l.light_energy = 0.55
		l.omni_range = 3.2
		l.position = AttackShuttle.spot(ship, "Lamp%d" % (i + 1)).origin
		ship.add_child(l)
		lamps.append(l)
	# Her landing lights, and what falls out of her hatch onto the deck.
	var beams := []
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(1.9 * side, 1.5, -8.6)
		beam.rotation_degrees = Vector3(-8.0, -5.0 * side, 0.0)
		beam.spot_range = 34.0
		beam.spot_angle = 22.0
		beam.spot_attenuation = 1.1
		beam.light_color = Color(0.85, 0.93, 1.0)
		ship.add_child(beam)
		var lens := CineKit.glow(0.7, Color(0.85, 0.93, 1.0), 1.4, 1.0)
		lens.position = beam.position + Vector3(0, 0, -0.12)
		ship.add_child(lens)
		beams.append([beam, lens])
	var spill := SpotLight3D.new()
	spill.position = Vector3(0.0, 2.75, -6.6)
	spill.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	spill.spot_range = 20.0
	spill.spot_angle = 34.0
	spill.light_color = Color(1.0, 0.92, 0.8)
	spill.light_energy = 0.0
	ship.add_child(spill)
	# A little light on their leader's front for his two close shots: all the
	# light in the bay is her lamps, behind him, and his hand and his helmet
	# were dark against them.
	var face := OmniLight3D.new()
	face.light_color = Color(0.78, 0.87, 1.0)
	face.light_energy = 0.0
	face.omni_range = 4.2
	face.omni_attenuation = 1.3
	face.shadow_enabled = false
	ship.add_child(face)
	var sc := Scene.new()
	sc.ship = ship
	sc.landing = true
	sc.pad = pad
	pad.add_child(sc)
	var cut := _land_plan(sc, o.get("party", []))
	sc.cut = cut
	_under(sc, root)
	s.length = float(cut.end)
	s.set_meta("cuts", cut)
	var cab := ShuttleCockpit.on(ship)
	var flier := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for({"role": "Pilot", "rank": "private", "reg": "77", "name": "CT-7712", "uid": 912}), false)
	var crew := {"seat": null}
	var down := Transform3D(Basis(Vector3.UP, PI), LAND_AT)
	# ---- what is heard
	# (She stays: no engines winding up again. Her hatch comes up behind their
	# leader as he calls it in: heard from where he is, a way down the bay.)
	s.sounds = [[0.0, "shuttle_land", 0.0], [L_DOWN - 0.05, "ramp_thud", 3.0], [float(cut.pilot) + 0.85, "switches", 2.0],
		[float(cut.open) - 0.25, "ramp_move", 0.0], [float(cut.open) + L_HATCH - 0.05, "ramp_thud", 0.0]]
	s.beds = [[0.0, -1.0, "room_hangar", -5.0, 0.8], [0.0, -1.0, "fire_loop", -10.0, 0.8]]
	s.beds_out = L_ROOM_OUT
	if bool(o.get("music_sinks", false)):
		var off := float(cut.go)
		s.music = [[off, L_MUSIC, float(cut.end) - off]]
	var t_shut := 1.0e9
	for m in sc.men:
		for k in 6:
			s.sounds.append([float(m.from) + 1.0 + 0.2 * float(k), "step_deck", 3.0 - float(k)])
		s.sounds.append([float(m.t_knee) + 1.2, "armour_move", 13.0])
		for k in 4:
			s.sounds.append([float(m.t_up) + 0.95 + 0.5 * float(k), "step_deck", -9.0 - float(k)])
	if not sc.boss.is_empty():
		s.sounds.append([float(sc.boss.t_check) + float(CineMoves.note("check_walk", "tug")), "rifle_check", 0.0])
		s.sounds.append([float(sc.boss.t_up) + float(CineMoves.note(RISE, "press")) - 0.05, "radio_open", -9.0])
		for k in 5:
			s.sounds.append([float(sc.boss.t_up) + 1.05 + 0.6 * float(k), "step_deck", -6.0])
		t_shut = float(sc.boss.t_up) + float(CineMoves.note(RISE, "press")) + L_SHUT_AFTER
		s.sounds.append([t_shut - 0.2, "ramp_move", -8.0])
		s.sounds.append([t_shut + L_SHUTS - 0.05, "ramp_thud", -9.0])
	s.cam.near = 0.05
	s.step(func(t: float, _dt: float):
		sc.t = t
		if crew.seat == null:
			crew.seat = cab.seat(flier)
		var seat: PilotSeat = crew.seat
		# ---- the bay: its fires, its failing lamps, sparks off the door frame
		CineBreach._bay_frame(bay, t)
		CineKit.throttle(ours, 0.4)
		# ---- her: her wings up as she comes to the doorway, in under its
		# lintel low over the deck, and down. She stays: they are not
		# stranded here.
		var far := 95.0 * pow(1.0 - clampf(t / 3.5, 0.0, 1.0), 2.2)
		var high := L_LOW + 2.4 * (1.0 - E(t, 0.0, 1.25)) - L_LOW * E(t, 2.5, L_DOWN)
		var jolt := CineLaat._ring(t - L_DOWN, 0.7, 0.28) if t > L_DOWN else 0.0
		var hang := E(t, 2.2, 3.2) * (1.0 - E(t, L_DOWN - 0.4, L_DOWN))
		var at := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-2.5 * (1.0 - E(t, 0.6, 3.0)) + 1.6 * hang - 0.7 * jolt)) * Basis(Vector3.BACK, deg_to_rad(1.2 * hang * sin(t * 1.7))),
			LAND_AT + Vector3(0.1 * hang * sin(t * 1.3), high - 0.035 * jolt, -far))
		AttackShuttle.wings(ship, 0.35 + 0.65 * E(t, 0.0, 1.15))
		AttackShuttle.legs(ship, E(t, 1.6, 3.3))
		var power := 1.15 - 0.55 * E(t, 1.0, 3.2) - 0.48 * E(t, L_DOWN, L_DOWN + 1.6)
		ship.transform = at
		_engines(engines, power)
		var open := E(t, float(cut.open), float(cut.open) + L_HATCH) * (1.0 - E(t, t_shut, t_shut + L_SHUTS))
		AttackShuttle.hatch(ship, open)
		spill.light_energy = 5.0 * open
		for b in beams:
			(b[0] as SpotLight3D).light_energy = 2.0
		# ---- her pilot: his eyes on the deck coming up, a button, his hands off
		cab.power(1.0)
		var a2 := t - float(cut.pilot)
		cab.tap("r", ["Dash3"], a2 - 0.3, 0.6)
		var flies := 1.0 - E(t, L_DOWN + 0.2, L_DOWN + 0.7)
		cab.to_throttle(clampf(flies, 0.0, 1.0))
		cab.throttle(clampf(power - 0.3, 0.0, 1.0))
		cab.stick(0.1 * CineLaat._drift(t * 0.9, 3.0) * flies, 0.3 * flies)
		seat.sway = Vector2(0.9 * CineLaat._drift(t * 0.45, 1.0), 0.9 * CineLaat._drift(t * 0.4, 2.0) + seat.sway.y)
		flier.head_nod = 1.2 * CineLaat._drift(t * 0.4, 2.0) + float(CineLaat._track(a2, [[0.0, 2.0], [0.25, 12.0], [1.2, 14.0], [1.7, 4.0]]))
		flier.head_turn = 1.5 * CineLaat._drift(t * 0.45, 1.0) + float(CineLaat._track(a2, [[0.0, 0.0], [0.3, -5.0], [1.2, -5.0], [1.7, 0.0]]))
		# ---- the cut we are on
		var X := ship.global_transform
		var D := pad.global_transform
		var R := root.global_transform
		var inside := t >= float(cut.ramp) or t < float(cut.pilot)
		for l in lamps:
			(l as Light3D).visible = t >= float(cut.ramp)
		s.shake = 0.0
		s.cam.near = 0.05
		face.light_energy = 0.0
		if t < float(cut.pilot):
			# Low on the prize's deck: the torn doors, and her coming in
			# through them and down.
			var u := t / L_IN
			s.cam.fov = lerpf(50.0, 56.0, u)
			s.shake = 0.25 * E(t, 1.4, 3.0) * (1.0 - E(t, L_DOWN, L_DOWN + 0.6)) + 0.5 * CineLaat._took(t - L_DOWN, 0.1, 0.5)
			var aim := (R * Vector3(0.0, 6.0, zf)).lerp(X * Vector3(0.0, 3.0, -4.0), E(t, 0.2, 2.6))
			s.look(R * Vector3(-12.5, 1.25, 17.0).lerp(Vector3(-12.0, 1.3, 16.4), u), aim, 2.0 * (1.0 - u))
		elif t < float(cut.ramp):
			# The pilot's finger on the button under his screens.
			var u := a2 / L_PILOT
			s.cam.fov = 33.0
			s.shake = 0.03
			s.look(X * Vector3(-0.305, 4.365, -8.0).lerp(Vector3(-0.29, 4.365, -8.0), u), X * Vector3(-0.035, 4.355, -8.05), -2.0)
		elif t < float(cut.check):
			# Out on the deck before her nose: her hatch comes down with the
			# light behind it, and as they come out of it at a run we give
			# ground before them, so that each man's own way of running is
			# there to see, until they go down on their knees round us.
			var u := (t - float(cut.ramp)) / (float(cut.check) - float(cut.ramp))
			var back := E(t, float(cut.open) + L_HATCH + 0.25, float(cut.open) + L_HATCH + 3.3)
			s.cam.fov = lerpf(44.0, 43.0, back)
			s.shake = 0.05 * sin(PI * back)
			s.look(D * Vector3(3.3, 1.3, -17.4).lerp(Vector3(8.5, 0.95, -24.3), back) + D.basis * Vector3(0.3 * u, 0.0, -0.3 * u), D * Vector3(0.1, 1.55, -11.0).lerp(Vector3(1.4, 1.2, -16.2), back))
		elif t < float(cut.run):
			# Close: their leader down the ramp at a walk, his carbine
			# looked over as he comes.
			var B: Transform3D = sc.boss.rig.global_transform
			var u := (t - float(cut.check)) / (float(cut.run) - float(cut.check))
			s.cam.fov = 36.0
			s.look(B * Vector3(lerpf(0.62, 0.5, u), 1.38, lerpf(1.95, 1.75, u)), B * Vector3(0.02, 1.27, 0.25), -1.5)
		elif t < float(cut.signal):
			# From out beyond his men, down at their height: he comes out to
			# them at a run, straight at us, and goes down among them.
			var u := (t - float(cut.run)) / (float(cut.signal) - float(cut.run))
			var he: Vector3 = sc.boss.rig.global_transform.origin if not sc.boss.is_empty() else D * Vector3(0.0, 0.0, -18.0)
			s.cam.fov = lerpf(45.0, 44.0, u)
			# (Far enough back, and looking down her nose line and not round
			# after him, that the men on their knees either side of his way
			# are whole in the frame: with a team of four as with eight.)
			var his := D.affine_inverse() * he
			s.look(D * Vector3(-1.7, 0.8, -27.9).lerp(Vector3(-1.6, 0.83, -27.7), u), D * Vector3(-1.3, lerpf(1.15, 0.9, E(u, 0.55, 0.95)), his.z))
		elif t < float(cut.word):
			# Low before him, off his right shoulder: he looks round to his
			# left at his men, and his hand sends them on; beyond him they
			# get up one after another, and she stands behind them all with
			# her hatch down.
			var B: Transform3D = sc.boss.rig.global_transform
			var u := (t - float(cut.signal)) / (float(cut.word) - float(cut.signal))
			face.global_position = B * Vector3(-0.5, 1.55, 1.7)
			face.light_energy = 0.55
			s.cam.fov = 40.0
			s.look(B * Vector3(lerpf(-1.3, -1.12, u), lerpf(0.62, 0.7, u), lerpf(2.0, 1.86, u)), B * Vector3(0.3, 0.84, 0.0), -1.0)
		elif t < float(cut.on):
			# Close on him as he comes up onto his feet and walks: two
			# fingers to the side of his helmet, and over his shoulder her
			# hatch comes up at his word.
			var B: Transform3D = sc.boss.rig.global_transform
			var H: Vector3 = sc.boss.rig.bone_pos("head")
			var u := (t - float(cut.word)) / L_WORD
			var mid := Vector3(B.origin.x, H.y, B.origin.z)
			face.global_position = mid + B.basis * Vector3(0.95, 0.35, 1.5)
			face.light_energy = 0.5
			s.cam.fov = 34.0
			s.shake = 0.02
			s.look(mid + B.basis * Vector3(lerpf(0.56, 0.46, u), -0.02, lerpf(1.42, 1.3, u)), mid + B.basis * Vector3(-0.02, 0.07, 0.04), 1.5)
		else:
			# From the far corner of the bay, low: they come on down it in a
			# loose line, their leader after them, and behind them all she
			# stands where she set them down, shut up again and her lamps
			# on. She is there to take them home. (Head on from the far wall,
			# a spread line of four went out of both sides of the frame.)
			var u := (t - float(cut.on)) / L_ON
			s.cam.fov = lerpf(36.0, 35.0, u)
			s.look(D * Vector3(-10.3, 0.95, -33.3).lerp(Vector3(-10.0, 1.05, -33.4), u), D * Vector3(1.6, 1.5, -21.0)))
	return s
