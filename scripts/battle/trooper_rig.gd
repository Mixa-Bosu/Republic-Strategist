class_name TrooperRig
extends Node3D
## Animates a trooper in code by posing its bones, Garry's Mod style: the
## blaster is held in both hands (port arms), raised to the shoulder to aim,
## legs walk with bent knees and the body bobs and sways. Story poses too:
## arms crossed, or leaning on a table.
##
## Arms are posed by pointing each bone in a direction (in the model's own
## space: +X to its left, +Y up, +Z forward), which works for any skeleton
## with Source (ValveBiped) or Mixamo-like bone names.
## If there's no model, it builds a simple stand-in and animates that instead.

enum { IDLE, RUN, AIM, WALK, CROUCH, CROUCH_AIM }   # crouches: overwatch, a prisoner on his knees

const BONES := {
	"pelvis": ["pelvis", "hips"],
	"spine": ["spine1", "spine_01", "spine"],
	"chest": ["spine2", "spine_02", "spine4"],
	"head": ["head1", "head"],
	"l_thigh": ["l_thigh", "leftupleg", "thigh_l"],
	"r_thigh": ["r_thigh", "rightupleg", "thigh_r"],
	"l_calf": ["l_calf", "leftleg", "calf_l"],
	"r_calf": ["r_calf", "rightleg", "calf_r"],
	"l_foot": ["l_foot", "leftfoot", "foot_l"],
	"r_foot": ["r_foot", "rightfoot", "foot_r"],
	"l_upper": ["l_upperarm", "leftarm", "upperarm_l"],
	"r_upper": ["r_upperarm", "rightarm", "upperarm_r"],
	"l_fore": ["l_forearm", "leftforearm", "lowerarm_l"],
	"r_fore": ["r_forearm", "rightforearm", "lowerarm_r"],
	"l_hand": ["l_hand", "lefthand", "hand_l"],
	"r_hand": ["r_hand", "righthand", "hand_r"],
	"l_finger": ["l_finger2", "lefthandmiddle1"],
	"r_finger": ["r_finger2", "righthandmiddle1"],
	"l_toe": ["l_toe0", "lefttoebase", "ball_l"],
	"r_toe": ["r_toe0", "righttoebase", "ball_r"],
}

## Arm poses: [upper arm direction, forearm direction] for the gun arm ("g")
## and the other arm ("o"). x is "outward" (away from the body's middle on
## that arm's side), y up, z forward.
const POSES := {
	"relaxed": {"g": [Vector3(0.12, -1, 0.0), Vector3(0.06, -1, 0.15)], "o": [Vector3(0.12, -1, 0.0), Vector3(0.06, -1, 0.15)]},
	"hold": {"g": [Vector3(0.28, -1, 0.15), Vector3(-0.55, -0.15, 1)], "o": [Vector3(0.22, -1, 0.6), Vector3(-0.8, -0.05, 0.8)]},
	"aim": {"g": [Vector3(0.55, -0.35, 1), Vector3(-0.45, 0.05, 1)], "o": [Vector3(0.1, -0.5, 1), Vector3(-0.55, 0.2, 1)]},
	"crossed": {"g": [Vector3(0.22, -1, 0.5), Vector3(-1, 0.34, 0.3)], "o": [Vector3(0.22, -1, 0.4), Vector3(-1, 0.5, 0.15)]},
	"behind": {"g": [Vector3(0.08, -1, -0.5), Vector3(-0.5, 0.2, -0.75)], "o": [Vector3(0.08, -1, -0.48), Vector3(-0.5, 0.3, -0.75)]},
	"check": {"g": [Vector3(0.3, -1, 0.35), Vector3(-0.5, 0.25, 1)], "o": [Vector3(0.15, -0.8, 0.7), Vector3(-0.6, 0.35, 0.6)]},
	"console": {"g": [Vector3(0.1, -0.8, 0.5), Vector3(-0.15, -0.5, 1)], "o": [Vector3(0.12, -1, 0.05), Vector3(0.06, -1, 0.2)]},
	"lean": {"g": [Vector3(0.18, -0.7, 0.7), Vector3(0.1, -0.75, 0.65)], "o": [Vector3(0.18, -0.7, 0.7), Vector3(0.1, -0.75, 0.65)]},
	# Riding a gunship: one hand up on a strap (that arm reaches for
	# hand_targets[0]), the rifle carried low in the other.
	"strap": {"g": [Vector3(0.16, -1, 0.06), Vector3(0.04, -0.8, 0.6)], "o": [Vector3(0.35, 0.8, 0.35), Vector3(-0.1, 1, 0.1)]},
	# A cutscene drives the arms itself (see `act`); this is what an arm does
	# when the scene has nothing to say about it.
	"act": {"g": [Vector3(0.16, -1, 0.06), Vector3(0.04, -0.92, 0.4)], "o": [Vector3(0.12, -1, 0.0), Vector3(0.06, -1, 0.15)]},
}

## The animations: Mixamo clips retargeted onto the clone skeleton, baked by
## tools/bake_anims.gd into two libraries. "hub" holds the story clones' idles,
## "loco" the rifle locomotion pack for ground battles.
## With an anim_set the rig plays those instead of posing bones in code.
const ANIM_LIBS := {"hub": "res://assets/anims/hub.res", "loco": "res://assets/anims/loco.res",
	"gest": "res://assets/anims/gest.res", "hurt": "res://assets/anims/hurt.res", "pistol": "res://assets/anims/pistol.res",
	"act": "res://assets/anims/act.res", "melee": "res://assets/anims/melee.res", "walk": "res://assets/anims/walk.res",
	"fight": "res://assets/anims/fight.res", "rescue": "res://assets/anims/rescue.res", "life": "res://assets/anims/life.res",
	"stride": "res://assets/anims/stride.res", "board": "res://assets/anims/board.res",
	"shuttle": "res://assets/anims/shuttle.res", "run": "res://assets/anims/run.res", "guns": "res://assets/anims/guns.res", "title": "res://assets/anims/title.res", "limp": "res://assets/anims/limp.res",
	"brief_minks": "res://assets/anims/brief_minks.res", "brief_you": "res://assets/anims/brief_you.res", "brief_one": "res://assets/anims/brief_one.res", "brief_two": "res://assets/anims/brief_two.res"}
const LOCO_FOR := {IDLE: "idle", RUN: "run_forward", WALK: "walk_forward", AIM: "idle_aiming",
	CROUCH: "idle_crouching", CROUCH_AIM: "idle_crouching_aiming"}
const DEATHS := ["death_front", "death_back", "death_right", "death_front_head", "death_back_head"]
static var _libs := {}
## More clips, on the Mixamo skeleton and retargeted onto the clone's by
## tools/retarget_mixamo.gd. Every clone's player carries them all under their
## library names ("gest/nod", "hurt/walk", "pistol/idle", "act/hard_landing",
## "melee/react_gut"), beside his own set's clips.
## ("walk" is each hub clone's own way of walking: tools/bake_walks.gd.)
## ("rescue", "life" and "stride" are free clips from Mesh2Motion and
## Carnegie Mellon's motion capture: tools/bake_free.gd says which is what. A
## walk's speed is its meta "speed", a dive's length its meta "travel".)
## ("board" is getting aboard a gunship, for the cutscenes: the same tool.
## Its clips carry where the man goes beside them: CineSteps. "shuttle" is
## the moves hardly anybody recorded, worked out by hand for the cutscenes:
## tools/bake_moves.gd, and CineMoves for what goes with them. "guns" is every
## other gun than the carbine off the wall: tools/bake_guns.gd. "title" is the
## same for the people on the title's hologram, and only they have it: `libs`.
## So it is with "limp", PTE Epsilon's steps on a bad leg: tools/bake_limp.gd.)
const EXTRA_LIBS := ["hub", "loco", "gest", "hurt", "pistol", "act", "melee", "walk", "fight", "rescue", "life", "stride", "board", "shuttle", "run", "guns"]
## The free clips that keep a rifle in both hands. In the others it hangs.
const BOTH_HANDS := ["rescue/reload", "rescue/reload_low", "rescue/hit_chest", "rescue/hit_chest_aim", "rescue/hit_head", "rescue/hit_low", "rescue/sneak", "rescue/limp_rifle", "board/leap", "board/leap_2", "board/leap_in",
	"gest/idle_rifle", "shuttle/rack_grab", "shuttle/check_rifle", "shuttle/check_walk", "shuttle/walk_rifle", "shuttle/walk_to_run", "shuttle/run_to_knee", "title/guard", "title/shoulder",
	"board/knee_signal", "board/rise_go", "board/rise_low", "board/rise_comms", "board/direct_on", "board/direct_off", "board/direct_off_low", "board/run_off", "board/run_off_low"]
## ... and through these a man with a Z-6 doesn't let go of it either.
const KEEPS_HOLD := ["act/run", "act/walk", "gest/nod", "gest/hard_nod", "gest/weight_shift", "gest/idle_neutral", "rescue/knocked_back", "rescue/kick_door",
	"rescue/dodge_left", "rescue/dodge_right", "rescue/dodge_back"]
## ... nor does one with two pistols let them down for these.
const UP_THROUGH := ["act/run", "act/walk", "gest/nod", "gest/hard_nod", "gest/weight_shift", "gest/idle_neutral"]
## Badly hurt in a battle: he limps (hurt pack), his rifle in one hand.
const HURT_FOR := {IDLE: "hurt/idle", WALK: "hurt/walk", RUN: "hurt/run"}
## An officer with his DC-17 (pistol pack): it is always up in both hands.
const PISTOL_FOR := {IDLE: "pistol/idle", AIM: "pistol/idle", WALK: "pistol/walk", RUN: "pistol/run",
	CROUCH: "pistol/kneel", CROUCH_AIM: "pistol/kneel"}
## Where his rifle points while he gestures or limps, his other hand busy:
## down by his leg, in his gun hand alone (his own space).
const HANG := Vector3(0.05, -0.9, 0.35)

var state := IDLE
var anim_set := ""            ## "" = posed in code; "hub" or "loco" = plays that library's clips
## Only being looked at (the lockers, the class page). The rifle pack stands him
## side on, and an ARC with a pistol in each fist has his chest square to you, so
## his body hangs off his hips like somebody else's. There he stands on both legs
## instead.
var on_show := false
const SHOWS := {"twin": "gest/idle_neutral"}
var anim := ""                ## hub: the clip to loop
var anim_cycle: Array = []    ## hub: [[clip, min secs, max secs], ...] played in turn, crossfaded
var talk_turn := 0.0          ## hub: degrees he swivels round while a "...talking" clip plays
var _player: AnimationPlayer
var _cycle_i := 0
var _cycle_left := 0.0
var _loco_state := -1
var _turn := 0.0
var _dying := false
## "lean" pose: where his hands rest (world space, [left, right]); the arms
## reach for them with bent elbows (Chime's hands on the table).
var hand_targets: Array = []
var hand_dirs: Array = []       ## world directions the fingers lie along (optional)
var _toe_rest := 0.0
var pose := ""                ## story pose: "", "crossed", "behind", "lean", "console" or "strap" (overrides state)
var ride := Vector2.ZERO      ## "strap" pose: how far the deck's roll (x) and pitch (y) lean him, in degrees
## Riding, a body that gives. `ride` leans his legs from his feet; these bend the
## rest of him, each on its own clock (CineLaat.ride sets them). All in degrees,
## `bend` and `ride` the same way round: x over to his right, y forward.
var bend := Vector2.ZERO      ## his back, curved away from the line of his legs (his waist and chest share it; his head stays level)
var twist := 0.0              ## his shoulders turned against his hips (+ to his left)
var knees := Vector2.ZERO     ## how far each knee has given (x his left, y his right): his hips sink on that side, his boots stay where they stand
var stance := 0.0             ## his boots apart: how far out from where it stands at rest each one is (metres)
var heel := {}                ## a boot up on its toe: "l"/"r" -> Vector2(how far the heel is up, how far it is turned out), about the toe, which stays put
var arm_sway := Vector2.ZERO  ## the arm that hangs with his rifle in it, swung (x to his left, y forward; 0.1 is about 6 degrees)
var loose := 0.0              ## how much of all that he shows (0 = the stiff body of old: any scene that does not ask, and a close-up that was tuned on it)
var head_turn := 0.0          ## posed: degrees his head is turned (+ to his left)
var head_nod := 0.0           ## posed: degrees his head is tipped down
var strap_grip := 1.0         ## "strap" pose: how far the hand on the strap is closed (0 open, 1 a fist)
var head_tilt := 0.0          ## posed: degrees his head is tipped over to his left shoulder
var head_free := 1.0          ## how much his head wanders on its own while he stands (0 = a cutscene has it)
var chest_turn := 0.0         ## posed: degrees his shoulders are turned (+ to his left)
var chest_lean := 0.0         ## posed: degrees his chest is bent forward
## "act" pose: a cutscene moves the arms itself, frame by frame.
## Every key is optional:
##   g, o       [upper arm, forearm] directions for the gun arm and the other arm (as in POSES)
##   o_to       a point (world space) the other hand's wrist reaches for instead
##   o_fist     or a point its closed fist goes to (round a rifle's fore-end)
##   o_fingers  which way that hand's fingers lie (world space)
##   o_elbow    which way its elbow bends (the model's own space)
##   grip_o     how far that hand is closed (0 open, 1 a fist)
##   gun        the barrel's direction in the model's own space; without it
##              the rifle lies between the two fists
##   gun_roll   degrees the rifle is rolled about its barrel (+ = its top over to his left)
##   gun_hide   true: the rifle is stowed out of sight
##   g_fist     a point (world space) the gun hand's fist goes to (the rifle comes with it)
##   g_fingers, g_elbow, grip_g   as for the other hand (grip_g is 1 if left out)
##   g_tip, o_tip   a point (world space) that hand's index fingertip goes to
##   g_to       as o_to; g_along, o_along   how far the hand stays on its forearm's line (0-1)
##   g_face, o_face   a direction (world space) that forearm's comlink side is rolled round to face
##   g_lay, o_lay     a point (world space) the middle of that hand's palm is laid on
##   g_palm, o_palm   a direction (world space) that hand's palm is turned to face. (With `gun`
##              and no g_fingers, the gun hand lies on the rifle's grip by itself.)
##   point_o, point_g   how far that hand's index finger is held out straight (0-1), to press a button
var act := {}

## For a clone who plays clips and has his off hand busy (on a gunship's door
## post): which way his rifle points in his gun hand alone, in his own space,
## and how far it has gone over to that (0 = as the clip holds it).
var one_hand := Vector3.ZERO
var one_hand_w := 0.0
## His rifle is laid somewhere instead of carried (across the lap of the man
## sat in a gunship's door): where, in his own space (a Transform3D, barrel
## along -Z). null = it is in his hands.
var gun_rest = null
## Both hands are needed for something else: his rifle hangs at his side on
## its sling (0 in his hands, 1 on the sling).
var gun_away := false                              # it's somewhere else: his hands are empty
var left_full := false                             # something else is under his left arm: his rifle hangs from the other hand (HelmetArm)
var both_hands := false                            # somebody else keeps his arms round it, whatever his clip
var slung := 0.0
var slung_up := 0.0         ## how much higher than most it lies on his back (metres)
const BENDS := 1.0                                 # metres his meshes may be off where he'd stand up straight
const SLUNG_AT := Vector3(-0.05, -0.15, -0.12)     # the grip, from his right shoulder: out, down, back
const SLUNG_WAY := Vector3(0.1, -1.0, 0.04)        # where the barrel points: it hangs, however he bends
var _sling: Array[MeshInstance3D] = []             # the strap it hangs by, in three straight bits
## Ground battles: badly hurt, he limps; an officer carries a pistol.
var hurt := false
var sidearm := false
var gun := ""                 ## what he carries: "" his DC-15S, or a key of Guns.LIST (set before he's in the tree)
## How a scene has him carry it where his clip can't say ("" = as he moves).
## "port": upright before his chest in both hands. "run", "walk", "rest", "low":
## that hold whatever his clip does with his arms. "one": in his right hand
## alone. "stand": a DC-15A on its butt or a Z-6 on its muzzle on the deck, a
## hand on it; "trail": that one low at his side, on the way there. "away":
## pistols in their holsters. Not for a DC-15S.
var carry := ""
var points := false           ## he points at something with a pistol still in his left hand (he doesn't put it away for that)
var hold: GunHold             ## and how he holds that (null: a rifle, held by the rifle's own clips)
var _gesture_left := 0.0
var _gesture := ""
## How long he takes from the end of a gesture back into the way he stands
## (seconds). 0 = as quick as a fight or a talk wants it, too sudden for the
## title's hologram.
var settle := 0.0
var libs: Array = []          ## clip libraries of ANIM_LIBS he has besides EXTRA_LIBS (set before he's in the tree)
## In a battle his Fighter says which clip he plays between one-off moves, and
## how fast ("" = by `state`). `body` is what his back, head and hands do on top
## of it.
var _drive := ""
var _drive_speed := 1.0
var _drive_blend := 0.2
var _passed := Transform3D.IDENTITY   # where his gun was when it changed hands...
var _passing := 0.0                   # ...and how much of that is left (1 to 0)
var body: BodyLayer
var flow: CrewFlow            ## one of the crew aboard: how he goes from one clip to the next, and his gestures
var _cycle_clip := ""
var _hang_w := 0.0

## A pose laid over whatever he is doing (a jump out of a gunship):
## bone key -> [swing, turn, tilt] in degrees as _swing takes them, mixed in by
## over_w (0-1). A rig that plays clips has to be told when the clip has
## been applied: call apply_over() after its AnimationPlayer has run.
var over := {}
var over_w := 0.0
var armed := true             ## carries a blaster
var outfit := ""              ## the look create() dressed him in
var _height := 1.8            ## how tall create() made him (sizes his blaster)
var _model: Node3D
var _sk: Skeleton3D
var _bone := {}       # key -> bone index
var _axis := {}       # key -> side axis (pitch) in the bone's parent space
var _twist := {}      # key -> up axis (yaw) in the bone's parent space
var _rest := {}       # key -> rest rotation (after arms were relaxed)
var _side := {}       # arm key prefix "l"/"r" -> +1/-1 (which way is outward, model x)
var _to_model := Transform3D.IDENTITY
var _gun_side := "r"
var _t := randf() * 10.0
var _recoil := 0.0
var _w := {"run": 0.0, "walk": 0.0, "aim": 0.0, "pose": 0.0, "look": 0.0, "check": 0.0, "shift": 0.0}
## Idle fidgets while waiting in battle: glance around, check the rifle,
## shift weight. One at a time, every few seconds.
var _fidget := ""
var _fidget_left := 0.0
var _fidget_wait := randf_range(1.0, 5.0)
var _look_dir := 1.0
var _phase := 0.0     # walk cycle
var _ready_done := false
var _gun: Node3D
var turned := 1.0              ## behind something low: 1 = he sits turned to his left from it, -1 to his right (Fighter)
var _shots := 0               # (which of two pistols is next)
var _muzzle_z := 0.0  # how far ahead of the gun's own middle its muzzle is (-Z), measured once


## look: "clone_unassigned:" and a set of parts for a clone (Bodygroups), ""
## for a plain one, "scientist", "officer" for you.

## What he looks like, from his class, rank, regiment and Armoury choices.
static func look_for(t: Dictionary) -> String:
	var look: String = t.get("look", "")
	if t.get("scientist", false):
		return "scientist"
	# Regiment kits: every clone outside the heroes wears a kit from his
	# regiment, with his rank's gear and his Armoury choices. One model per
	# kit, parts shown and hidden (see Bodygroups). The "clone_unassigned:"
	# prefix is kept for any kit.
	if String(t.get("cast", "")) != "" or (look == "" and not t.get("hero", false)):
		return "clone_unassigned:" + Bodygroups.encode(Bodygroups.of(t))
	return look
static func create(height: float, team: Color, look: String = "", with_gun: bool = true) -> TrooperRig:
	var rig := TrooperRig.new()
	rig.armed = with_gun
	rig._height = height
	rig.outfit = LiveLooks.full(look)
	rig.gun = Guns.in_look(look)
	if VetFolk.OTHERS.has(look):
		rig._model = VetFolk.figure(rig, VetFolk.OTHERS[look])
	elif look == "" or look.begins_with("clone_unassigned") or LiveLooks.is_general(look):
		rig._model = Models.make_trooper(height, look.trim_prefix("clone_"))
	if rig._model == null:
		rig._model = Figure.build(look, height, team)
	rig.add_child(rig._model)
	return rig


## What take_off() gives for a man who looks like that, without the man: his
## paint is most of the work, and this leaves all of it out but the piece's own.
static func off_him(height: float, look: String, part: String) -> Node3D:
	if not look.begins_with("clone_unassigned:"):
		return null
	var rig := TrooperRig.new()
	rig.outfit = LiveLooks.full(look)
	rig._model = Models.make_trooper(height, look.trim_prefix("clone_"), part)
	var out: Node3D = null
	if rig._model != null:
		rig.add_child(rig._model)
		out = rig.take_off(part)
	rig.free()
	return out


func _ready() -> void:
	# The model relaxes its arms in its own ready, which runs before ours.
	var found := _model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_sk = found[0]
	for key in BONES:
		for want in BONES[key]:
			if _bone.has(key):
				break
			for i in _sk.get_bone_count():
				if _sk.get_bone_name(i).to_lower().ends_with(want):
					_bone[key] = i
					break
	_to_model = Transform3D.IDENTITY
	var node: Node = _sk
	while node != self and node is Node3D:
		_to_model = node.transform * _to_model
		node = node.get_parent()
	var inv := _to_model.basis.inverse()
	var side_axis := (inv * Vector3.RIGHT).normalized()
	var up_axis := (inv * Vector3.UP).normalized()
	for key in _bone:
		var i: int = _bone[key]
		var parent := _sk.get_bone_parent(i)
		var pb := _sk.get_bone_global_pose(parent).basis.orthonormalized() if parent != -1 else Basis.IDENTITY
		_axis[key] = (pb.inverse() * side_axis).normalized()
		_twist[key] = (pb.inverse() * up_axis).normalized()
		_rest[key] = _sk.get_bone_pose_rotation(i)
	for s in ["l", "r"]:
		if _bone.has(s + "_upper"):
			var x := (_to_model * _sk.get_bone_global_pose(_bone[s + "_upper"]).origin).x
			_side[s] = signf(x) if absf(x) > 0.0001 else (1.0 if s == "l" else -1.0)
	if _bone.has("l_toe"):
		_toe_rest = (_to_model * _sk.get_bone_global_pose(_bone["l_toe"]).origin).y
	# His legs as they stand at rest (see _stand).
	var legs_ok := true
	for key in ["l_thigh", "l_calf", "l_foot", "l_toe", "r_thigh", "r_calf", "r_foot", "r_toe"]:
		legs_ok = legs_ok and _bone.has(key)
	if legs_ok:
		for s in ["l", "r"]:
			var hip := _to_model * _sk.get_bone_global_pose(_bone[s + "_thigh"]).origin
			var knee := _to_model * _sk.get_bone_global_pose(_bone[s + "_calf"]).origin
			var ankle := _to_model * _sk.get_bone_global_pose(_bone[s + "_foot"]).origin
			var toe := _to_model * _sk.get_bone_global_pose(_bone[s + "_toe"]).origin
			_leg[s] = {"a": hip.distance_to(knee), "b": knee.distance_to(ankle), "ankle": ankle, "toe": toe, "hip": hip,
				"side": signf(hip.x) if absf(hip.x) > 0.0001 else (1.0 if s == "l" else -1.0)}
		_hip_width = ((_leg.l.hip as Vector3) - (_leg.r.hip as Vector3)).length()
	_find_fingers()                # (lay_hand needs his palms, rifle or no rifle)
	if armed:
		_add_blaster()
	_make_fists()
	if hold != null:
		hold.setup()
	if anim_set != "":
		_setup_player()
	if hold != null:
		_add_layer()
	KamaCloth.dress(self)
	PonchoCloth.dress(self)
	lies_down(0.0)
	_ready_done = true


static func anim_lib(set_name: String) -> AnimationLibrary:
	if not _libs.has(set_name):
		var path: String = ANIM_LIBS.get(set_name, "")
		_libs[set_name] = load(path) if path != "" and ResourceLoader.exists(path) else null
	return _libs[set_name]


## With a launcher up his back he has no hands behind it, they would go through
## it: under the same names his player has the same stands with one hand over the
## other before his belt.
const LOADED := {"at_ease": "at_ease_front", "parade": "parade_front"}

static func _lib_loaded() -> AnimationLibrary:
	if not _libs.has("walk+"):
		var from := anim_lib("walk")
		var lib := AnimationLibrary.new()
		for clip in from.get_animation_list():
			lib.add_animation(clip, from.get_animation(LOADED.get(String(clip), clip)))
		_libs["walk+"] = lib
	return _libs["walk+"]


## An AnimationPlayer on the skeleton itself: the baked tracks are ".:Bone".
func _setup_player() -> void:
	var lib := anim_lib(anim_set)
	if lib == null or _sk == null:
		anim_set = ""
		return
	_player = AnimationPlayer.new()
	_sk.add_child(_player)
	_player.root_node = NodePath("..")
	_player.add_animation_library("", lib)
	for extra in EXTRA_LIBS + libs:
		var more := anim_lib(extra)
		if extra == "walk" and more != null and outfit.contains("back=rocket"):
			more = _lib_loaded()
		if extra != anim_set and more != null:
			_player.add_animation_library(extra, more)
	if anim_set == "loco":
		_loco_state = -1
		_run_player(0.0)
		body = BodyLayer.new()
		_sk.add_child(body)
		body.setup(self)
		body.lowers = 2.3       # (a droid drops its gun, a man lowers it)
		if hold != null:
			body.aim_rate = 1.0 / float(Guns.LIST[gun].get("raise", 0.17))
			if Guns.LIST[gun].get("two", false):
				body.lowers = 1.5
	elif not anim_cycle.is_empty():
		_cycle_i = randi() % anim_cycle.size()
		_next_cycle(0.0)
	elif anim != "" and _player.has_animation(anim):
		_player.play(anim)
	_anywhere(true)


## Start somewhere in the clip, so two rigs never move in step.
func _anywhere(now := false) -> void:
	if _player.current_animation != "" and _player.current_animation_length > 0.1:
		_player.seek(randf() * _player.current_animation_length, now or flow != null)      # (CrewFlow asks at once where he is)


## Hold him at the first moment of his clip (for photographs).
func hold_still() -> void:
	if _player != null and _player.current_animation != "":
		_player.speed_scale = 0.0
		_player.seek(0.0, true)


## Off the hub floor (Armoury, title screen, Chime's office, portraits) each
## story clone plays his hub clip when it needs no prop (a wall, a crate, a
## table); everyone else plays the unarmed idle. No code poses there, Rook
## included, just the idle clips.
const STAGE := {
	"hunker": {"cycle": [["unarmed_idle", 24.0, 45.0], ["gest/weight_shift", 9.0, 18.0], ["bored", 10.5, 10.7]]},
}


## The clips for a story clone standing on his own (see STAGE).
func stage(cast_id: String) -> void:
	var st: Dictionary = STAGE.get(cast_id, {})
	anim_set = "hub"
	anim = String(st.get("anim", "unarmed_idle"))
	anim_cycle = (st.get("cycle", []) as Array).duplicate(true)
	pose = ""


## Take over another rig's setup (the hub rebuilds a rig when its look changes).
func copy_setup(from: TrooperRig) -> void:
	pose = from.pose
	anim_set = from.anim_set
	anim = from.anim
	anim_cycle = from.anim_cycle.duplicate(true)
	talk_turn = from.talk_turn
	hand_targets = from.hand_targets.duplicate()
	hand_dirs = from.hand_dirs.duplicate()


func skeleton() -> Skeleton3D:
	return _sk


# ---------------------------------------------------------------- what comes off

## His helmet on or off, and whatever he carries on his back, on the model he's
## already wearing (they take them off to eat). It only shows and hides what's
## there, so it costs nothing.
func wear(helmet: bool, back := true) -> void:
	if not outfit.begins_with("clone_unassigned:"):
		return
	var b := Bodygroups.decode(outfit.trim_prefix("clone_unassigned:"))
	b.helmet = helmet
	if not back:
		b.back = "none"
		b.gear = false
	Bodygroups.apply(_model, b)


## Has he anything on his back that comes off (a pack, Starrs's comm box, Bell's launcher)?
func has_pack() -> bool:
	if not outfit.begins_with("clone_unassigned:"):
		return false
	var b := Bodygroups.decode(outfit.trim_prefix("clone_unassigned:"))
	return String(b.back) != "none" or bool(b.gear)


## His helmet ("helmet", with all that sits on it) or what's on his back
## ("back") as a thing by itself, in the paint he has it in, stood on y = 0 at
## its own origin. `worn_at` says where it is while he wears it.
func take_off(part: String) -> Node3D:
	if not outfit.begins_with("clone_unassigned:"):
		return null
	var b := Bodygroups.decode(outfit.trim_prefix("clone_unassigned:"))
	var holder := Node3D.new()
	var box := AABB()
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not Bodygroups.comes_off(mi, b, part):
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m != null:
				copy.set_surface_override_material(i, m)
		# Its place in the rig, without the skeleton.
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != self:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		copy.transform = xf
		box = xf * mi.get_aabb() if holder.get_child_count() == 0 else box.merge(xf * mi.get_aabb())
		holder.add_child(copy)
	if holder.get_child_count() == 0:
		holder.free()
		return null
	var out := Node3D.new()
	out.name = "Loose" + part.capitalize()
	out.set_meta("loose_" + part, true)
	out.add_child(holder)
	var off := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	holder.position = -off
	out.set_meta("off", off)
	out.set_meta("size", box.size)
	return out


## How a thing from take_off() rests at a spot on the deck: it stands there as
## it hung on him, but a rocket launcher is laid down flat (across `at`, its
## middle on it), because nobody stands one on its end.
static func put_down(thing: Node3D, at: Transform3D) -> Transform3D:
	var size: Vector3 = thing.get_meta("size")
	if not too_long(thing):
		return at
	return at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(size.y * 0.5, size.x * 0.5, 0.0))


static func too_long(thing: Node3D) -> bool:
	return (thing.get_meta("size") as Vector3).y > 0.9


## Where a thing from take_off() is while he has it on (world), as his bones are
## right now: ask from a skeleton modifier.
func worn_at(thing: Node3D, part: String) -> Transform3D:
	return bone_moved("head" if part == "helmet" else "chest") * Transform3D(Basis.IDENTITY, thing.get_meta("off"))


## Godot looks for his meshes where they'd be if he stood up straight, and
## leaves out what isn't in the picture there: a man flat on his back loses his
## head when you look down at him, and Soi lost his sat over his dinner.
## `metres` is how far off they may be; never less than a man who bends.
## (The engine counts it in the mesh's own size, and his are a hundred times
## smaller than he is: left in metres he was ninety of them wide, and every
## lamp on the ship lit him, and drew him once more for its shadow.)
func lies_down(metres: float) -> void:
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var size := 1.0
		var n: Node = mi
		while n is Node3D and n != self:
			size *= pow(absf((n as Node3D).basis.determinant()), 1.0 / 3.0)
			n = n.get_parent()
		mi.extra_cull_margin = maxf(metres, BENDS) / maxf(size, 0.001)


## From his model as it stands at rest to where a bone has carried it (world).
func bone_moved(key: String) -> Transform3D:
	if _sk == null or not _bone.has(key):
		return global_transform
	var i: int = _bone[key]
	return _sk.global_transform * _bone_global(i) * _sk.get_bone_global_rest(i).affine_inverse() * _to_model.affine_inverse()


## His bare head, smaller than it is (1.0 as it is): it has to go into a helmet
## that he puts on before the camera.
func head_size(k: float) -> void:
	if _sk != null and _bone.has("head"):
		_sk.set_bone_pose_scale(_bone.head, Vector3.ONE * k)


## The clip he's playing now.
func playing() -> String:
	return String(_player.current_animation) if _player != null else ""


## Switch the hub clip (crossfaded), `at` so far through it (0 to 1; by
## itself somewhere in it, so no two clones move in step).
func play_anim(clip: String, blend := 0.5, at := -1.0) -> void:
	anim = clip
	anim_cycle = []
	_gesture_left = 0.0
	if _player != null and _player.has_animation(clip):
		_play_on(clip, blend)
		if at < 0.0:
			_anywhere()
		else:
			_player.seek(at * _player.current_animation_length, flow != null)


## Only the part of a clip between two moments (seconds), round and round if
## the clip does. `speed` below 0: backwards. `at`: where in it he starts.
func play_part(clip: String, from: float, to: float, blend := 0.3, speed := 1.0, at := -1.0) -> void:
	if _player == null or not _player.has_animation(clip):
		return
	anim = clip
	anim_cycle = []
	_gesture_left = 0.0
	if flow != null:
		flow.carry(clip, blend)
		blend = 0.0
	_player.speed_scale = absf(speed)
	if speed < 0.0:
		_player.play_section_backwards(clip, from, to, blend)
	else:
		_player.play_section(clip, from, to, blend)
	if at >= 0.0 or flow != null:
		_player.seek(maxf(at, from) if speed >= 0.0 else to, flow != null)      # (the same clip again: it would go on where it was)


## How far through his clip he is, 0 to 1.
func clip_phase() -> float:
	if _player == null or _player.current_animation == "":
		return 0.0
	return _player.current_animation_position / maxf(_player.current_animation_length, 0.01)


## How far into his clip he is, in seconds, and which clip that is.
func clip_time() -> float:
	if _player == null or _player.current_animation == "":
		return 0.0
	return _player.current_animation_position


func plays(clip: String) -> bool:
	return _player != null and _gesture_left > 0.0 and String(_player.current_animation) == clip


## How fast his clip goes from here on.
func pace(speed: float) -> void:
	_player.speed_scale = speed


## Seconds till his clip is over, or INF if it goes round and round.
func clip_left() -> float:
	if _player == null or _player.current_animation == "" or _player.get_animation(_player.current_animation).loop_mode != Animation.LOOP_NONE:
		return INF
	return (_player.current_animation_length - _player.current_animation_position) / maxf(_player.speed_scale, 0.01)


## How fast his clips run (a walk goes as fast as his feet do).
func clip_speed(k: float) -> void:
	if _player != null:
		_player.speed_scale = k


## Switch to a cycle of clips ([[clip, min secs, max secs], ...]), crossfaded.
func play_cycle(cycle: Array, blend := 0.6) -> void:
	anim_cycle = cycle.duplicate(true)
	if _player != null and not anim_cycle.is_empty():
		_cycle_i = randi() % anim_cycle.size()
		_next_cycle(blend)


## Straight to the first clip of his cycle.
func play_first(blend := 0.4) -> void:
	if _player != null and not anim_cycle.is_empty():
		_cycle_i = 0
		_next_cycle(blend)


func _next_cycle(blend: float) -> void:
	var e: Array = anim_cycle[_cycle_i % anim_cycle.size()]
	_cycle_i += 1
	_cycle_left = randf_range(float(e[1]), float(e[2]))
	_cycle_clip = String(e[0])
	if _gesture_left <= 0.0 and _player.has_animation(_cycle_clip):
		_play_on(_cycle_clip, blend)
		_anywhere()


## His next clip aboard: faded in, or he moves over into it by himself (CrewFlow).
func _play_on(clip: String, blend: float) -> void:
	if flow != null:
		flow.carry(clip, blend)
		blend = 0.0
	_player.play(clip, blend)


## A one-off clip, then back to whatever he was doing: a nod as he talks, a
## flinch when he's hit, a hard landing off a gunship. `clip` is "lib/name" from
## EXTRA_LIBS or one of his own set's. False if he can't.
## speed: how fast it plays; from, to: the part of it that is played (seconds
## into the clip; to 0 = its end).
func gesture(clip: String, blend := 0.3, speed := 1.0, from := 0.0, to := 0.0) -> bool:
	if flow != null and clip.begins_with("gest/"):
		return flow.gesture(clip)
	if _player == null or _dying or not _player.has_animation(clip):
		return false
	_player.speed_scale = speed
	_go(clip, blend)
	if from > 0.0:
		_player.seek(from)
	_gesture = clip
	var end := to if to > 0.0 else _player.current_animation_length - maxf(0.35, settle * 0.6)
	_gesture_left = maxf(0.25, (end - from) / speed)
	return true


static var _unknown := {}                # clips somebody asked for that aren't there (each told once)

## Which clip he plays until told otherwise (his Fighter's), how fast, and how
## long he takes to get into it. "" = by his `state` again.
func drive(clip: String, speed := 1.0, blend := 0.2) -> void:
	_drive = clip if clip == "" or (_player != null and _player.has_animation(clip)) else ""
	if _drive != clip and _player != null and not _unknown.has(clip):
		_unknown[clip] = true
		push_warning("TrooperRig: he has no clip \"%s\", he just stands" % clip)
	_drive_speed = speed
	_drive_blend = blend


## How long a driven clip takes to make up a small drift from its clock.
const CATCH_UP := 0.1

## The same, on somebody else's clock (the jump out of a gunship: a man has to
## leave the sill and meet the ground at set moments): he plays `clip` and is
## `at` seconds into it NOW. Called every frame. The clip is started there if he
## isn't in it, eased back onto it when he is a little off, and put right at once
## if he has drifted more than `slack` seconds (a dropped frame). A clip that
## loops takes any `at`.
func drive_to(clip: String, at: float, speed := 1.0, blend := 0.2, slack := 0.07) -> void:
	drive(clip, speed, blend)
	if _drive == "" or _player == null or _dying:
		return
	var a := _player.get_animation(clip)
	var loops := a.loop_mode != Animation.LOOP_NONE
	at = fposmod(at, a.length) if loops else clampf(at, 0.0, a.length - 0.001)
	if anim_set != "loco" and not _player.mixer_applied.is_connected(_gun_after):
		_player.mixer_applied.connect(_gun_after)
	if String(_player.current_animation) != clip:
		_gesture_left = 0.0
		_gesture = ""
		_loco_state = state
		_player.speed_scale = speed
		_go(clip, blend)
		_player.seek(at, true)
		_stay_in(a)
		return
	var gap := at - _player.current_animation_position
	if loops:
		gap = fposmod(gap + a.length * 0.5, a.length) - a.length * 0.5
	if absf(gap) > slack:
		_player.seek(at)
		_player.speed_scale = speed
	else:
		# (A little off: he makes it up over the next few frames. Left to
		# add up it would come back all at once, as a twitch.)
		_drive_speed = maxf(speed + gap / CATCH_UP, 0.0)
		# (A battle clone's clips take this up in _run_player. In the hub's set
		# nothing did: one who was held still first stayed still, and only
		# jumped on each time he was `slack` behind.)
		if anim_set != "loco":
			_player.speed_scale = _drive_speed
	_stay_in(a)


## His rifle goes in his hands once a driven clip has moved them, not a frame
## behind. (A battle clone's BodyLayer does that for him.)
func _gun_after() -> void:
	if _drive != "" and armed:
		_place_gun()


## A clip that doesn't go round is left in its last frame, not run out: then
## it is nobody's any more, and what comes after goes over from it too fast.
func _stay_in(a: Animation) -> void:
	if anim_set == "loco" or a.loop_mode != Animation.LOOP_NONE:
		return
	var left := maxf(0.0, a.length - 0.001 - _player.current_animation_position)
	_player.speed_scale = minf(_player.speed_scale, left / maxf(get_process_delta_time(), 0.0001))


## How tall he was made (metres): what a clip's measurements scale by.
func height() -> float:
	return _height


## Let go of a one-off move early (he has to be somewhere).
func end_gesture() -> void:
	if flow != null:
		flow.let_go()
	if _gesture_left > 0.0:
		_gesture_left = 0.0
		_gesture = ""
		_loco_state = -1


## The rifle goes over to his other hand (to throw with the right one), or
## back. It is passed across, not dropped and found again.
func swap_hands(other: bool) -> void:
	var to := "l" if other else "r"
	if not armed or _gun_side == to:
		return
	_gun_side = to
	if _gun != null:
		_passed = _gun.transform
		_passing = 1.0


func has_clip(clip: String) -> bool:
	return _player != null and _player.has_animation(clip)


func is_gesturing() -> bool:
	return _gesture_left > 0.0 or (flow != null and flow.busy())


## From one clip into another. An AnimationPlayer fades them at one flat speed,
## so that every change starts and ends with a jerk: a man in a battle goes
## over on his own momentum instead (BodyLayer.ease_over).
func _go(clip: String, blend: float, pace := 1.0) -> void:
	if body != null and blend > 0.0:
		body.ease_over(blend)
		blend = 0.0
	elif flow != null:
		flow.carry(clip, blend)
		blend = 0.0
	_player.play(clip, blend, pace)


## Out of his hands for good (he's down).
func _drop_guns() -> void:
	if _gun:
		_gun.visible = false
	for h: GunHold in [hold, tube]:
		if h != null:
			for g in h.guns:
				g.node.visible = false
	if _tube_out() or _hung:  # (with his own gun goes the strap it hung by)
		_no_strap()
	on_back = false
	across = 0.0
	slung = 0.0
	_hung = false
	if _tube_back != null:
		_tube_back.visible = true


## What a battle clone plays for his state (limping when badly hurt, the pistol
## pack for an officer).
func _loco_clip() -> String:
	if on_show and state == IDLE and SHOWS.has(gun) and _player.has_animation(SHOWS[gun]):
		return SHOWS[gun]
	if sidearm and PISTOL_FOR.has(state):
		return PISTOL_FOR[state]
	if hurt and HURT_FOR.has(state):
		return HURT_FOR[state]
	return String(LOCO_FOR.get(state, "idle"))


## Does the clip he is playing leave his rifle in one hand?
func _one_handed() -> bool:
	var c := String(_player.current_animation) if _player != null else ""
	if not armed or sidearm:
		return false
	if left_full or both_hands:
		return left_full
	return c == "fight/throw" or c.begins_with("mix/comm") or (c.get_slice("/", 0) in ["gest", "hurt", "melee", "act", "walk", "rescue", "life", "stride", "board", "shuttle", "title"] and not BOTH_HANDS.has(c))


func _run_player(delta: float) -> void:
	_hang_w = move_toward(_hang_w, 1.0 if _one_handed() else 0.0, delta * 3.0)
	var done := false
	if _gesture_left > 0.0:
		_gesture_left -= delta
		if _gesture_left > 0.0:
			return
		# The gesture is over: back to what he was doing.
		_gesture = ""
		_loco_state = -1
		done = settle > 0.0
		if anim_set != "loco":
			var back := _cycle_clip if not anim_cycle.is_empty() else anim
			if _player.has_animation(back):
				_play_on(back, settle if done else 0.45)
				_anywhere()
	if anim_set == "loco":
		if _dying:
			return
		var want := _drive if _drive != "" else _loco_clip()
		_player.speed_scale = _drive_speed if _drive != "" else 1.0
		if (_drive == "" and state != _loco_state) or String(_player.current_animation) != want:
			_loco_state = state
			_go(want, 0.0 if delta == 0.0 else settle if done else (_drive_blend if _drive != "" else 0.22))
		return
	if not anim_cycle.is_empty():
		_cycle_left -= delta
		if _cycle_left <= 0.0:
			_next_cycle(0.8)
	var talking := String(_player.current_animation).ends_with("talking")
	_turn = lerpf(_turn, talk_turn if talking else 0.0, 1.0 - exp(-1.2 * delta))
	_model.rotation.y = deg_to_rad(_turn)


## Ground battles: a death from the pack instead of a stiff topple.
## Returns false if this rig has no locomotion clips.
## way: which of DEATHS ("" = any); from: how far into it he starts (seconds).
func play_death(way := "", from := 0.0, pace := 1.0) -> bool:
	if _player == null or anim_set != "loco":
		return false
	_dying = true
	_gesture_left = 0.0
	_player.speed_scale = 1.0
	if body != null:
		body.aim_at = null
		body.look_at = null
	if way != "" and _player.has_animation(way):
		_go(way, 0.12, pace)
		if from > 0.0:
			_player.seek(from)
		_drop_guns()
		return true
	var clip: String = "death_crouching" if state in [CROUCH, CROUCH_AIM] and _player.has_animation("death_crouching") else DEATHS[randi() % DEATHS.size()]
	_go(clip, 0.12)
	_drop_guns()
	return true


## Down for good, he lies in the first frame of a clip: a man who is dragged
## (rescue/up_from_back begins flat on the back, as he was found).
func lie(clip: String, blend := 0.35) -> bool:
	if _player == null or not _player.has_animation(clip):
		return false
	_player.speed_scale = 1.0
	_go(clip, blend, 0.0001)
	return true


func is_animated() -> bool:
	return _player != null


## Swing a bone forward (negative) or back (positive), plus an optional turn.
func _swing(key: String, degrees: float, turn: float = 0.0, tilt: float = 0.0) -> void:
	if not _bone.has(key):
		return
	_sk.set_bone_pose_rotation(_bone[key], _swung(key, degrees, turn, tilt))


func _swung(key: String, degrees: float, turn: float = 0.0, tilt: float = 0.0) -> Quaternion:
	var q := Quaternion(_axis[key], deg_to_rad(degrees))
	if tilt != 0.0:
		q = Quaternion((_axis[key] as Vector3).cross(_twist[key]).normalized(), deg_to_rad(tilt)) * q
	if turn != 0.0:
		q = Quaternion(_twist[key], deg_to_rad(turn)) * q
	return q * _rest[key]


## Lay `over` on the skeleton as it stands (see `over`).
func apply_over() -> void:
	if _sk == null or over_w <= 0.001:
		return
	for key in over:
		if not _bone.has(key):
			continue
		var v: Array = over[key]
		var i: int = _bone[key]
		_sk.set_bone_pose_rotation(i, _sk.get_bone_pose_rotation(i).slerp(_swung(key, float(v[0]), float(v[1]) if v.size() > 1 else 0.0, float(v[2]) if v.size() > 2 else 0.0), clampf(over_w, 0.0, 1.0)))


## Turn a bone a little further than its clip has it (degrees: forward,
## round to his left, over to his right): for a rig that plays clips, call it
## after its AnimationPlayer has run, every frame. (If the clip has not posed
## him again since the last call, it does not add to what it added then.)
func nudge(key: String, degrees: float, turn := 0.0, tilt := 0.0) -> void:
	if _sk == null or not _bone.has(key):
		return
	var i: int = _bone[key]
	var cur := _sk.get_bone_pose_rotation(i)
	if _nudged.has(key) and cur.is_equal_approx(_nudged[key][0]):
		cur = _nudged[key][1]
	var q := Quaternion(_axis[key], deg_to_rad(degrees))
	if tilt != 0.0:
		q = Quaternion((_axis[key] as Vector3).cross(_twist[key]).normalized(), deg_to_rad(tilt)) * q
	if turn != 0.0:
		q = Quaternion(_twist[key], deg_to_rad(turn)) * q
	var out := (q * cur).normalized()
	_nudged[key] = [out, cur]
	_sk.set_bone_pose_rotation(i, out)


## Put a hand on something (world space) whatever else he is doing: for a rig
## that plays clips, call it after its AnimationPlayer has run, every frame.
## `weight` eases it on and off (0 = as the clip has his arm, 1 = on it).
func reach_hand(s: String, target_world: Vector3, fingers_world := Vector3.UP, elbow_hint := Vector3.ZERO, grip := 0.8, weight := 1.0) -> void:
	if _sk == null or not _side.has(s) or weight <= 0.001:
		return
	var keep := _arm_as_is(s) if weight < 0.999 else {}
	_reach(s, target_world, fingers_world, elbow_hint, 0.4)
	_grip(s, grip)
	for i in keep:
		_sk.set_bone_pose_rotation(i, (keep[i] as Quaternion).slerp(_sk.get_bone_pose_rotation(i), weight))


## Lay the middle of a hand's palm on a point (world space), the palm turned
## to face along `palm_world` and the fingers lying along `fingers_world`:
## a hand on a door's edge, or on a rifle in his lap. As reach_hand, for a rig
## that plays clips: call it after its AnimationPlayer has run.
## `thumb_hook` (0 to 1): the thumb out of the palm, round an edge beside it.
func lay_hand(s: String, point_world: Vector3, fingers_world: Vector3, palm_world: Vector3, elbow_hint := Vector3.ZERO, grip := 0.5, thumb_hook := -1.0, weight := 1.0) -> void:
	if _sk == null or not _side.has(s) or weight <= 0.001:
		return
	var keep := _arm_as_is(s) if weight < 0.999 else {}
	var to := point_world
	var eases: bool = wrist_most != Vector2.ZERO or _wrists.has(s) and Engine.get_process_frames() - int(_wrists[s][0]) <= 2
	for pass_i in (7 if eases else 4):
		_reach(s, to, fingers_world, elbow_hint, 0.0, palm_world)
		if eases:
			var easy := _easy_wrist(s, fingers_world, palm_world)
			fingers_world = easy[0]
			palm_world = easy[1]
			_reach(s, to, fingers_world, elbow_hint, 0.0, palm_world)
		to += point_world - palm_point(s)
	_grip(s, grip, 0.0, thumb_hook)
	for i in keep:
		_sk.set_bone_pose_rotation(i, _part_way(i, keep[i], _sk.get_bone_pose_rotation(i), weight))


## Degrees his wrist bends at most, to and from the palm, and sideways, for
## whoever lays a hand on things that turn as they go (CrewHands): the hand then
## lies as nearly the way that was asked for as a wrist allows. (Without it, the
## hand of a man loading charges folds back along his own arm.)
var wrist_most := Vector2.ZERO


const WRIST_FAST := 10.0           # radians a second, his hand turned over at most
var _wrists := {}                  # hand -> [frame, how it lay the frame before that, and how it lies now: [its turn (his own space), how it's bent]]

func _easy_wrist(s: String, fingers: Vector3, palm: Vector3) -> Array:
	var x := _sk.global_transform
	var arm := (x * _sk.get_bone_global_pose(_bone[s + "_hand"]).origin - x * _sk.get_bone_global_pose(_bone[s + "_fore"]).origin).normalized()
	var z := fingers.normalized()
	var y := (palm - z * palm.dot(z)).normalized()
	var hand := Basis(y.cross(z), y, z)
	var now := Engine.get_process_frames()
	var was: Array = _wrists.get(s, [])
	var from: Array = [] if was.is_empty() or now - int(was[0]) > 2 else (was[1] if int(was[0]) == now else was[2])
	var bent := 0.0
	if wrist_most != Vector2.ZERO:
		var in_it := hand.inverse() * arm           # the way his arm runs, as the hand sees it
		var side := asin(clampf(in_it.x, -1.0, 1.0))
		var bend := atan2(in_it.y, in_it.z)
		var most := Vector2(deg_to_rad(wrist_most.x), deg_to_rad(wrist_most.y))
		bent = clampf(bend, -most.x, most.x)
		# (asked for folded back along his arm, it could go either way: it stays on the side it is on)
		if not from.is_empty() and absf(bend) > 2.4 and float(from[1]) * bend < 0.0:
			bent = signf(from[1]) * most.x
		hand = hand * (Basis(Vector3.RIGHT, -bend) * Basis(Vector3.UP, side - clampf(side, -most.y, most.y)) * Basis(Vector3.RIGHT, bent))
	# ... and it turns over no faster than a wrist does. (It snapped, once for every charge.)
	var mine := global_transform.basis.orthonormalized().get_rotation_quaternion()
	var q := (mine.inverse() * hand.get_rotation_quaternion()).normalized()
	if not from.is_empty():
		var dt := clampf(get_process_delta_time(), 0.004, 0.05)
		var by := (from[0] as Quaternion).angle_to(q)
		if by > 0.001:
			q = (from[0] as Quaternion).slerp(q, minf(1.0 - exp(-dt * 30.0), WRIST_FAST * dt / by))
	_wrists[s] = [now, from if not from.is_empty() else [q, bent], [q, bent]]
	hand = Basis(mine * q)
	return [hand.z, hand.y]


## A joint `w` of the way from one turn to another. There are two ways round:
## it sets out on the short one and stays on it for as long as it's on its way.
## (The short one picked anew in every frame, his elbow jumped from one side of
## his arm to the other as soon as the two lay half a turn apart.)
func _part_way(i: int, from: Quaternion, to: Quaternion, w: float) -> Quaternion:
	var now := Engine.get_process_frames()
	var was: Array = _on_way.get(i, [])
	var goes_on: bool = was.size() == 3 and now - int(was[2]) < 3 and w < 0.995 and absf(from.dot(was[0])) > 0.9 and absf(to.dot(was[1])) > 0.9
	if goes_on:
		if from.dot(was[0]) < 0.0:
			from = -from
		if to.dot(was[1]) < 0.0:
			to = -to
	elif from.dot(to) < 0.0:
		to = -to
	_on_way[i] = [from, to, now]
	return from.slerpni(to, w).normalized()


## Put a boot somewhere (world space: where its ankle goes) whatever his clip
## has that leg doing: a boot that stays where it trod while he turns or his
## clips change over, a step onto something higher than the one the clip was
## recorded on. (Without it the boots of men boarding a gunship slide.) His knee
## takes it up, on the side of the leg it is on already. `lies`: how the boot is
## turned in the world (a Basis, as bone_basis gives it for "l_foot"); left out,
## it stays turned as the clip has it. As reach_hand, for a rig that plays
## clips: call it after its AnimationPlayer has run, every frame. `weight`
## eases it on and off. `knee`: which way his knee goes (a direction in the
## world); left out, it stays on the side the clip has it. Returns how far
## short of the place the leg is (metres: 0 unless it is out of reach).
func put_foot(s: String, ankle_world: Vector3, weight := 1.0, lies = null, knee = null) -> float:
	if _sk == null or not _leg.has(s) or weight <= 0.001:
		return 0.0
	var thigh: int = _bone[s + "_thigh"]
	var calf: int = _bone[s + "_calf"]
	var foot: int = _bone[s + "_foot"]
	var L: Dictionary = _leg[s]
	var a := float(L.a)
	var b := float(L.b)
	var hip := _to_model * _sk.get_bone_global_pose(thigh).origin
	var knee_now := _to_model * _sk.get_bone_global_pose(calf).origin
	var ankle_now := _to_model * _sk.get_bone_global_pose(foot).origin
	var lay := _sk.get_bone_global_pose(foot).basis.orthonormalized()
	if lies != null:
		var asked := (_sk.global_transform.basis.orthonormalized().inverse() * (lies as Basis)).orthonormalized()
		lay = Basis(lay.get_rotation_quaternion().slerp(asked.get_rotation_quaternion(), clampf(weight, 0.0, 1.0)))
	var to := ankle_now.lerp(_model.global_transform.affine_inverse() * ankle_world, clampf(weight, 0.0, 1.0))
	var d := to - hip
	var dist := clampf(d.length(), absf(a - b) + 0.01, (a + b) * 0.9985)
	var dir := d.normalized()
	var ang := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
	# (the knee: where the clip has it, off the line from hip to ankle; a
	# straight leg bends forward and a touch out)
	var line := (ankle_now - hip).normalized()
	var bent := (knee_now - hip) - line * (knee_now - hip).dot(line)
	var hint := bent * 8.0 + Vector3(float(L.side) * 0.12, 0.0, 1.0) * 0.25
	if knee != null:
		hint = hint.normalized().lerp((_model.global_basis.inverse() * (knee as Vector3)).normalized(), clampf(weight, 0.0, 1.0))
	var pole := (hint - dir * hint.dot(dir)).normalized()
	var bend := hip + (dir * cos(ang) + pole * sin(ang)) * a
	_point(s + "_thigh", s + "_calf", (bend - hip).normalized())
	_point(s + "_calf", s + "_foot", (hip + dir * dist - bend).normalized())
	_sk.set_bone_pose_rotation(foot, (_sk.get_bone_global_pose(calf).basis.orthonormalized().inverse() * lay).get_rotation_quaternion())
	return maxf(d.length() - dist, 0.0)


## His gun arm was put somewhere after his clip ran (reach_hand): the rifle
## goes with the hand.
func regrip() -> void:
	_place_gun()


## Shut a hand round what's in it, 0 (open) to 1. After his clip has run. `w`:
## how much of that, 0 (his fingers stay as the clip has them) to 1.
func close_hand(s: String, amount: float, w := 1.0) -> void:
	if _sk == null or w <= 0.0:
		return
	var was := {}
	for i in _fist_shut.get(s, {}) if w < 1.0 else {}:
		was[i] = _sk.get_bone_pose_rotation(i)
	_grip(s, amount)
	for i in was:
		_sk.set_bone_pose_rotation(i, (was[i] as Quaternion).slerp(_sk.get_bone_pose_rotation(i), w))


## His arm's and his fingers' rotations now, to ease away from.
func _arm_as_is(s: String) -> Dictionary:
	var keep := {}
	for key in [s + "_upper", s + "_fore", s + "_hand"]:
		if _bone.has(key):
			keep[_bone[key]] = _sk.get_bone_pose_rotation(_bone[key])
	for i in _fist_shut.get(s, {}):
		keep[i] = _sk.get_bone_pose_rotation(i)
	return keep


## How his arms and hands are as a clip begins: bone -> rotation.
func arms_of(clip: String) -> Dictionary:
	var out := {}
	if _sk == null or not has_clip(clip):
		return out
	var a := _player.get_animation(clip)
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := _sk.find_bone(String(a.track_get_path(i).get_concatenated_subnames()))
		if bone >= 0 and _on_an_arm(bone):
			out[bone] = a.rotation_track_interpolate(i, 0.0)
	return out


func _on_an_arm(bone: int) -> bool:
	while bone >= 0:
		if bone == _bone.get("l_upper", -1) or bone == _bone.get("r_upper", -1):
			return true
		bone = _sk.get_bone_parent(bone)
	return false


## His arms that way, `w` of it. After his clip has run.
func arms_to(arms: Dictionary, w: float) -> void:
	if w <= 0.001:
		return
	for bone in arms:
		_sk.set_bone_pose_rotation(bone, _sk.get_bone_pose_rotation(bone).slerp(arms[bone], w))


## How far his lower foot is off the ground he stands on, as he is posed now
## (0 standing straight; more when his legs are drawn up).
func foot_lift() -> float:
	if _sk == null or not _bone.has("l_toe") or not _bone.has("r_toe"):
		return 0.0
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var low := minf((to_rig * _bone_global(_bone["l_toe"]).origin).y, (to_rig * _bone_global(_bone["r_toe"]).origin).y)
	return low - _toe_rest


## The smooth start and stop of a real joint (least jerk): 0 to 1 as u goes from `from` to `to`.
static func ease(u: float, from := 0.0, to := 1.0) -> float:
	var x := clampf((u - from) / maxf(to - from, 0.0001), 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


## Point a bone (towards its child) along a direction given in model space.
func _point(key: String, child_key: String, dir_model: Vector3) -> void:
	if not _bone.has(key) or not _bone.has(child_key):
		return
	var i: int = _bone[key]
	_sk.set_bone_pose_rotation(i, _rest[key])
	var from := _sk.get_bone_global_pose(i)
	var to := _sk.get_bone_global_pose(_bone[child_key]).origin
	var cur := (to - from.origin).normalized()
	var want := (_to_model.basis.inverse() * dir_model).normalized()
	if cur.cross(want).length() < 0.0001 and cur.dot(want) > 0:
		return
	var q := Quaternion(cur, want)
	var new_global := Basis(q) * from.basis
	var parent := _sk.get_bone_parent(i)
	var parent_basis := _sk.get_bone_global_pose(parent).basis if parent != -1 else Basis.IDENTITY
	_sk.set_bone_pose_rotation(i, (parent_basis.inverse() * new_global).get_rotation_quaternion())


func recoil() -> void:
	_recoil = 1.0
	if body != null:
		body.kick(0.6 if sidearm else 1.0)
	if in_hands() != null:
		in_hands().shot(_shots, float(Guns.LIST[in_hands().what].get("kick", 16.0)))
		_shots += 1


func _blend(key: String, target: float, speed: float, delta: float) -> float:
	_w[key] = lerpf(_w[key], target, 1.0 - exp(-speed * delta))
	return _w[key]


func _process(delta: float) -> void:
	# anim_set may be set after add_child (after _ready): start the player late.
	if _player == null and anim_set != "" and _ready_done:
		_setup_player()
	_t += delta
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	_lead_left = maxf(0.0, _lead_left - delta / HAND_OVER)
	_back_left = maxf(0.0, _back_left - delta / HAND_OVER)
	var run := _blend("run", 1.0 if state == RUN else 0.0, 8.0, delta)
	var walk := _blend("walk", 1.0 if state == WALK else 0.0, 8.0, delta)
	var aim := _blend("aim", 1.0 if state == AIM else 0.0, 9.0, delta)
	var posed := _blend("pose", 1.0 if pose != "" else 0.0, 4.0, delta)
	if state == IDLE and pose == "":
		if _fidget == "":
			_fidget_wait -= delta
			if _fidget_wait <= 0.0:
				_fidget = ["look", "look", "check", "shift"][randi() % 4] if armed else ["look", "shift"][randi() % 2]
				_fidget_left = randf_range(1.6, 3.2)
				_look_dir = -1.0 if randf() < 0.5 else 1.0
		else:
			_fidget_left -= delta
			if _fidget_left <= 0.0:
				_fidget = ""
				_fidget_wait = randf_range(2.5, 7.0)
	else:
		_fidget = ""
	var look := _blend("look", 1.0 if _fidget == "look" else 0.0, 3.0, delta)
	var check := _blend("check", 1.0 if _fidget == "check" else 0.0, 3.5, delta)
	var shift := _blend("shift", 1.0 if _fidget == "shift" else 0.0, 2.0, delta)
	if _sk == null:
		_animate_stand_in()
		return
	if not _ready_done:
		return
	if _player != null:
		_run_player(delta)
		if _gun and not _dying and body == null:
			_place_gun()       # (with a body layer it is placed after the clip has run, not a frame behind)
		return
	var moving := clampf(run + walk, 0.0, 1.0)
	# Faster cadence when running.
	_phase += delta * lerpf(7.0, 11.5, run / maxf(moving, 0.001)) * (1.0 if moving > 0.01 else 0.0)
	var c := _phase
	var stride := run * 36.0 + walk * 24.0
	var sw := sin(c)
	var breathe := sin(_t * 1.8)
	var sway := sin(_t * 0.6) * (1.0 - moving) * (1.0 + shift * 2.5)   # slow weight shift when standing

	# Legs: thigh swings, knee bends most while the leg comes forward.
	var lk := maxf(0.0, sin(c - 1.2)) * (run * 70.0 + walk * 45.0) + moving * 6.0
	var rk := maxf(0.0, sin(c + PI - 1.2)) * (run * 70.0 + walk * 45.0) + moving * 6.0
	var lean_legs := posed * (12.0 if pose == "lean" else 0.0)
	var riding := pose == "strap" or pose == "act"
	var give := posed * loose if riding else 0.0      # riding a deck that moves: see `bend`
	_swing("l_thigh", -sw * stride - lean_legs * 0.3 + sway * 2.0)
	_swing("r_thigh", sw * stride - lean_legs * 0.3 - sway * 2.0)
	_swing("l_calf", lk + lean_legs * 0.4)
	_swing("r_calf", rk + lean_legs * 0.4)
	_swing("l_foot", -lk * 0.35 + sw * stride * 0.25)
	_swing("r_foot", -rk * 0.35 - sw * stride * 0.25)

	# Hips bob twice per stride; the body leans into a run and twists a little.
	_model.position.y = (absf(sin(c)) - 0.5) * (run * 0.07 + walk * 0.03) - posed * (0.04 if pose == "lean" else 0.0)
	var lean_fwd := run * 14.0 + walk * 4.0 + aim * 5.0 + posed * (34.0 if pose == "lean" else 0.0)
	_model.rotation.x = deg_to_rad(9.0 if pose == "lean" else (ride.y if riding else 0.0)) * posed
	_model.rotation.z = deg_to_rad(ride.x if riding else 0.0) * posed
	# His back takes the rest of it between his waist and his chest, and his
	# head gives most of it back, so it stays level over all that.
	var rb := bend * give
	var rt := twist * give
	# A knee that has given more than the other lets his hips down on its
	# side; his back takes that up as well.
	var hips := 0.0
	var drop := 0.0
	if give > 0.0 and not _leg.is_empty():
		var reach: float = float(_leg.l.a) + float(_leg.l.b)
		var sl := reach * (1.0 - cos(deg_to_rad(maxf(knees.x, 0.0) * give)))
		var sr := reach * (1.0 - cos(deg_to_rad(maxf(knees.y, 0.0) * give)))
		drop = (sl + sr) * 0.5
		hips = rad_to_deg(atan((sr - sl) / maxf(_hip_width, 0.05))) * float(_side.get("l", 1.0))
		_model.position.y -= drop
	_swing("pelvis", sway * shift * 2.0, sin(c) * (run * 6.0 + walk * 4.0) + sway * shift * 6.0, hips)
	_swing("spine", lean_fwd * 0.6 + breathe * 1.2 * (1.0 - moving) + rb.y * 0.5, -sin(c) * (run * 8.0 + walk * 5.0) + aim * 12.0 + rt * 0.5, rb.x * 0.5 - hips)
	_swing("chest", lean_fwd * 0.4 + breathe * 0.8 + chest_lean * posed + rb.y * 0.5, aim * 8.0 + look * _look_dir * 10.0 + chest_turn * posed + rt * 0.5, rb.x * 0.5)
	var look_down := {"lean": -6.0, "console": 8.0}.get(pose, 0.0) as float
	var wander := sin(_t * 0.37) * 10.0 * (1.0 - moving) * (1.0 - aim) * head_free
	_swing("head", -lean_fwd * 0.5 + (look_down + head_nod) * posed + check * 22.0 - rb.y * HEAD_LEVEL, wander - aim * 18.0 + look * _look_dir * 38.0 + head_turn * posed - rt * HEAD_LEVEL, head_tilt * posed - rb.x * HEAD_LEVEL)

	# Arms: blend between poses by direction.
	var base := "hold" if armed else "relaxed"
	for s in ["l", "r"]:
		if not _side.has(s):
			continue
		var g := "g" if s == _gun_side else "o"
		var up_dir := _pose_dir(base, g, 0)
		var fo_dir := _pose_dir(base, g, 1)
		if not armed and moving > 0.0:
			# Unarmed arms swing opposite the legs.
			var a := sin(c) * (1.0 if s == "l" else -1.0) * moving
			up_dir += Vector3(0, 0, a * 0.5)
			fo_dir += Vector3(0, 0.1, a * 0.6 + 0.3 * moving)
		elif armed and moving > 0.0:
			# Rifle bounces gently at the chest.
			up_dir += Vector3(0, 0, 0.15 * run) + Vector3(0, absf(sin(c)) * 0.08 * moving, 0)
		up_dir = up_dir.lerp(_pose_dir("check", g, 0), check)
		fo_dir = fo_dir.lerp(_pose_dir("check", g, 1), check)
		up_dir = up_dir.lerp(_pose_dir("aim", g, 0), aim)
		fo_dir = fo_dir.lerp(_pose_dir("aim", g, 1), aim)
		if pose != "":
			var pu := _pose_dir(pose, g, 0)
			var pf := _pose_dir(pose, g, 1)
			if pose == "act" and act.has(g):
				pu = (act[g][0] as Vector3).normalized()
				pf = (act[g][1] as Vector3).normalized()
			if pose == "console" and g == "g":
				# Idly sliding across the screen and tapping now and then.
				var slide := sin(_t * 0.9) * 0.35 + sin(_t * 2.3) * 0.08
				var tap := maxf(0.0, sin(_t * 7.0)) * 0.12 * (1.0 if sin(_t * 0.55) > 0.3 else 0.0)
				pu += Vector3(slide * 0.25, 0, 0)
				pf += Vector3(slide, -tap, tap * 0.5)
			up_dir = up_dir.lerp(pu.normalized(), posed)
			fo_dir = fo_dir.lerp(pf.normalized(), posed)
		var kick := _recoil * aim * 0.25
		up_dir += Vector3(0, kick, -kick)
		var swung := Vector3.ZERO
		if pose == "strap" and g == "g":
			# The arm his rifle hangs from swings a little with the deck.
			swung = Vector3(arm_sway.x, 0.0, arm_sway.y) * give
		_point(s + "_upper", s + "_fore", _outward(up_dir, s) + swung)
		_point(s + "_fore", s + "_hand", _outward(fo_dir, s) + swung * 1.4)
	if pose == "lean":
		_plant_feet()
		if hand_targets.size() == 2 and posed > 0.5:
			_reach("l", hand_targets[0], hand_dirs[0] if hand_dirs.size() == 2 else Vector3.ZERO)
			_reach("r", hand_targets[1], hand_dirs[1] if hand_dirs.size() == 2 else Vector3.ZERO)
	if give > 0.0:
		_stand(give)
	if pose == "strap":
		var o := "l" if _gun_side == "r" else "r"
		if not hand_targets.is_empty() and posed > 0.5 and _side.has(o):
			# Elbow out to the side and a little forward, fingers up through the handle.
			# (The wrist stays nearly straight: the strap gives, the hand doesn't cock back.)
			_reach(o, hand_targets[0], Vector3.UP, Vector3(float(_side[o]) * 0.85, 0.0, 0.5), 0.6)
		_grip(o, posed * strap_grip)
		_grip(_gun_side, posed)
	if pose == "act":
		var o := "l" if _gun_side == "r" else "r"
		_grip(o, posed * float(act.get("grip_o", 0.0)), float(act.get("point_o", 0.0)))
		_grip(_gun_side, posed * float(act.get("grip_g", 1.0)), float(act.get("point_g", 0.0)))
		if posed > 0.5:
			# A forearm rolled about its own length, to show what is on it.
			for h in [["g", _gun_side], ["o", o]]:
				if act.has(h[0] + "_face") and _side.has(h[1]):
					_face_fore(h[1], act.get(h[0] + "_face_side", Vector3(0, 0, -1)), act[h[0] + "_face"])
			# A hand sent to a point: its fist, or the tip of its index finger
			# (aim, measure, correct), or just its wrist ("_to").
			for h in [["g", _gun_side], ["o", o]]:
				var k: String = h[0]
				var hs: String = h[1]
				if not _side.has(hs):
					continue
				var fingers: Vector3 = act.get(k + "_fingers", Vector3.ZERO)
				var elbow: Vector3 = act.get(k + "_elbow", Vector3.ZERO)
				var along := float(act.get(k + "_along", 0.0))
				var palm: Vector3 = act.get(k + "_palm", Vector3.ZERO)
				if k == "g" and act.has("gun") and not act.get("gun_hide", false) and not act.has("g_fingers"):
					# The hand on the rifle's grip lies on it the way the grip
					# runs, wherever the rifle points.
					var gun := act_gun_basis()
					fingers = gun * GRIP_FINGERS
					palm = gun * Vector3(-1.0 if hs == "r" else 1.0, 0.0, 0.0)
				if act.has(k + "_fist") or act.has(k + "_tip") or act.has(k + "_lay"):
					var what := "_lay" if act.has(k + "_lay") else ("_tip" if act.has(k + "_tip") else "_fist")
					var want: Vector3 = act[k + what]
					var to := want
					for pass_i in 3:
						_reach(hs, to, fingers, elbow, along, palm)
						var got := global_transform * _fist(hs, global_transform.affine_inverse() * _sk.global_transform)
						if what == "_tip":
							got = finger_tip(hs)
						elif what == "_lay":
							got = palm_point(hs)
						to += want - got
				elif act.has(k + "_to"):
					_reach(hs, act[k + "_to"], fingers, elbow, along, palm)
	apply_over()
	_place_gun()
	if posed > 0.5 and (pose == "strap" or (pose == "act" and act.has("gun") and not act.get("gun_hide", false) and not act.has("point_g"))):
		_trigger_finger()


## Riding (see `bend`): both boots stay where they stand on the deck,
## whatever his hips are doing above them, and his knees take up the
## difference, so his legs aren't two straight sticks that tip over with the
## rest of him. A boot can be up on its toe (see `heel`).
func _stand(w: float) -> void:
	if _leg.is_empty():
		return
	for pass_i in 2:
		var inv := _model.transform.affine_inverse()      # his own space to the model's
		var over_reach := 0.0
		for s in ["l", "r"]:
			var L: Dictionary = _leg[s]
			var side := float(L.side)
			var toe: Vector3 = (L.toe as Vector3) + Vector3(side * stance * w, 0.0, 0.0)
			var up: Vector2 = (heel.get(s, Vector2.ZERO) as Vector2) * w
			var lift := Basis(Vector3.UP, deg_to_rad(-up.y * side)) * Basis(Vector3.RIGHT, deg_to_rad(up.x))
			var ankle := toe + lift * ((L.ankle as Vector3) - (L.toe as Vector3))
			var hip := _to_model * _sk.get_bone_global_pose(_bone[s + "_thigh"]).origin
			var a := float(L.a)
			var b := float(L.b)
			var d := inv * ankle - hip
			if pass_i == 0:
				# (A leg is never quite straight: a locked knee snaps.)
				over_reach = maxf(over_reach, d.length() - (a + b) * 0.9975)
				continue
			var dist := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.0005)
			var dir := d.normalized()
			var ang := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
			var ahead := Vector3(side * 0.12, 0.0, 1.0)         # his knee goes forward and a touch out
			var pole := (ahead - dir * ahead.dot(dir)).normalized()
			var knee := hip + (dir * cos(ang) + pole * sin(ang)) * a
			_point(s + "_thigh", s + "_calf", (knee - hip).normalized())
			_point(s + "_calf", s + "_foot", (hip + dir * dist - knee).normalized())
			_point(s + "_foot", s + "_toe", (inv.basis * (toe - ankle)).normalized())
		if pass_i == 0 and over_reach > 0.0:
			_model.position.y -= over_reach


## How much of his back's bend his head gives back (see `bend`).
const HEAD_LEVEL := 0.75
## Where his legs come out of his hips, and where his shoulders are, as
## parts of his height.
const HIP_AT := 0.53
const SHOULDER_AT := 0.8


## Riding (see `bend`): where his chest has got to, in his own space. Put
## something that he holds in front of him through it and it goes with him.
func chest_ride() -> Transform3D:
	var hip := Vector3(0.0, _height * HIP_AT, 0.0)
	var sunk := 0.0
	if not _leg.is_empty():
		sunk = (float(_leg.l.a) + float(_leg.l.b)) * (1.0 - (cos(deg_to_rad(maxf(knees.x, 0.0) * loose)) + cos(deg_to_rad(maxf(knees.y, 0.0) * loose))) * 0.5)
	var legs := Transform3D(Basis.from_euler(Vector3(deg_to_rad(ride.y), 0.0, deg_to_rad(ride.x))), Vector3(0.0, -sunk, 0.0))
	var back := Basis.from_euler(Vector3(deg_to_rad(bend.y), deg_to_rad(twist), deg_to_rad(bend.x)) * 0.8 * loose)
	return legs * Transform3D(back, hip - back * hip)


## Leaning on something: keep the toes on the floor (the body tips forward
## from the feet, which would push them through the deck).
func _plant_feet() -> void:
	if not _bone.has("l_toe") or not _bone.has("r_toe"):
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var low := minf((to_rig * _sk.get_bone_global_pose(_bone["l_toe"]).origin).y, (to_rig * _sk.get_bone_global_pose(_bone["r_toe"]).origin).y)
	_model.position.y += _toe_rest - low


## Two-bone reach: the hand goes to a point (world space), the elbow bends
## outward and back, the fingers lie forward onto the surface.
## `along`: how much of the forearm's own line the hand keeps (0 = the fingers
## lie exactly as asked, 1 = a straight wrist).
func _reach(s: String, target_world: Vector3, fingers_world := Vector3.ZERO, elbow_hint := Vector3.ZERO, along := 0.0, palm_world := Vector3.ZERO) -> void:
	if not _bone.has(s + "_upper") or not _bone.has(s + "_fore") or not _bone.has(s + "_hand"):
		return
	# Work in the model's own frame (_point takes its directions there; the
	# lean pitches the model, so the rig's frame would aim 9 degrees off).
	var sh := _to_model * _sk.get_bone_global_pose(_bone[s + "_upper"]).origin
	var el := _to_model * _sk.get_bone_global_pose(_bone[s + "_fore"]).origin
	var ha := _to_model * _sk.get_bone_global_pose(_bone[s + "_hand"]).origin
	var a := sh.distance_to(el)
	var b := el.distance_to(ha)
	var t := _model.global_transform.affine_inverse() * target_world
	var d := t - sh
	var dist := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.002)
	if easy_reach > 0.0 and d.length() > a + b - 0.002 - easy_reach:
		dist = a + b - 0.002 - easy_reach * exp((a + b - 0.002 - easy_reach - d.length()) / easy_reach)
	var dir := d.normalized()
	var ang := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
	var pole_hint := elbow_hint if elbow_hint != Vector3.ZERO else Vector3(float(_side.get(s, 1.0)) * 0.9, 0.1, -0.55)
	var pole := (pole_hint - dir * pole_hint.dot(dir)).normalized()
	var elbow := sh + (dir * cos(ang) + pole * sin(ang)) * a
	var hand := sh + dir * dist
	_point(s + "_upper", s + "_fore", (elbow - sh).normalized())
	if hinged.has(s):
		_hinge(s, elbow - sh, hand - elbow, float(hinged[s]))
	_point(s + "_fore", s + "_hand", (hand - elbow).normalized())
	if _bone.has(s + "_finger"):
		var fd := Vector3(-float(_side.get(s, 1.0)) * 0.15, -0.55, 1.0).normalized()
		if fingers_world != Vector3.ZERO:
			fd = (_model.global_transform.basis.orthonormalized().inverse() * fingers_world).normalized()
		if along > 0.0:
			fd = fd.lerp((hand - elbow).normalized(), along).normalized()
		_point(s + "_hand", s + "_finger", fd)
		if palm_world != Vector3.ZERO:
			_palm(s, palm_world)


## The arms ("l", "r") whose elbows a reach also turns the right way round.
## _point only aims a bone: an upper arm aimed at its elbow keeps whatever roll
## the swing from its rest left it, and the elbow's joint, its cap and the armour
## round it can lie a quarter turn off the way the arm then bends. (On the man
## sat in a gunship's door, his hand up on the door beside him, the arm looks
## bent backwards.) Off for everybody who does not ask for it. Less than 1: only
## so much of the way.
var hinged := {}
## Metres short of a straight arm from where on it only gets straighter little
## by little, for whoever moves his hands from frame to frame (CrewHands): an
## elbow that goes from bent to locked snaps the last of the way.
var easy_reach := 0.0
var _on_way := {}              # (_part_way: joint -> [from, to, the frame it was])


## Roll an upper arm about its own length until its elbow's hinge lies
## across the bend from `to_elbow` to `to_hand` (the model's own frame). At
## rest the elbow bends forward: the hinge is the arm crossed with his front.
func _hinge(s: String, to_elbow: Vector3, to_hand: Vector3, much := 1.0) -> void:
	var i: int = _bone[s + "_upper"]
	var want := _to_model.basis.inverse() * to_elbow.cross(to_hand)
	if want.length() < 0.00001:
		return
	var rest := _sk.get_bone_global_rest(i)
	var arm0 := (_sk.get_bone_global_rest(_bone[s + "_fore"]).origin - rest.origin).normalized()
	var hinge0 := arm0.cross(_to_model.basis.inverse() * Vector3(0.0, 0.0, 1.0)).normalized()
	var now := _sk.get_bone_global_pose(i).basis.orthonormalized()
	var carried := now * rest.basis.orthonormalized().inverse()
	var axis := (carried * arm0).normalized()
	var has := carried * hinge0
	has -= axis * has.dot(axis)
	want -= axis * want.dot(axis)
	if has.length() < 0.01 or want.length() < 0.00001:
		return
	var roll := has.normalized().signed_angle_to(want.normalized(), axis) * much
	var turned := Basis(axis, roll) * now
	var parent := _sk.get_bone_parent(i)
	var parent_basis := _sk.get_bone_global_pose(parent).basis.orthonormalized() if parent != -1 else Basis.IDENTITY
	_sk.set_bone_pose_rotation(i, (parent_basis.inverse() * turned).get_rotation_quaternion())
	# The plate on his shoulder does not go round with the bone under it: the
	# model has a bone of its own for it, which nothing else moves. (The one
	# for the muscle below it is left alone: turned against the arm it tears
	# the undersuit there.)
	var k := _sk.find_bone(_sk.get_bone_name(i).replace("UpperArm", "Shoulder"))
	if k != -1 and _sk.get_bone_parent(k) == i:
		var back := turned.inverse() * Basis(axis, -roll) * turned
		_sk.set_bone_pose_rotation(k, (back * _sk.get_bone_rest(k).basis.orthonormalized()).get_rotation_quaternion())


## Turn a hand about the line of its own fingers until its palm faces as
## nearly as it can along `palm_world`. (_point only aims the fingers: which
## way the palm then faces is whatever the forearm left it, and a hand round a
## rifle or at a comlink looks crooked.)
func _palm(s: String, palm_world: Vector3) -> void:
	if not _bone.has(s + "_hand") or not _fingers.has(s + "_mid1") or not _fingers.has(s + "_index"):
		return
	var low: int = _fingers.get(s + "_pinky", -1)
	if low == -1:
		return
	var hi: int = _bone[s + "_hand"]
	var hand := _bone_global(hi)
	var axis := (_bone_global(_fingers[s + "_mid1"]).origin - hand.origin).normalized()
	var k := (_bone_global(_fingers[s + "_index"]).origin - _bone_global(low).origin).normalized()
	var f := (axis - k * axis.dot(k)).normalized()
	var now := f.cross(k) * (-1.0 if s == "r" else 1.0)          # out of the palm
	var want := _sk.global_transform.basis.orthonormalized().inverse() * palm_world
	now -= axis * now.dot(axis)
	want -= axis * want.dot(axis)
	if now.length() < 0.01 or want.length() < 0.01:
		return
	var turned := Basis(axis, now.normalized().signed_angle_to(want.normalized(), axis)) * hand.basis
	var parent := _sk.get_bone_parent(hi)
	var parent_basis := _bone_global(parent).basis if parent != -1 else Basis.IDENTITY
	_sk.set_bone_pose_rotation(hi, (parent_basis.inverse() * turned).get_rotation_quaternion())


static var _palm_cache := {}      # mesh + bone -> [found, the middle of the palm's skin in the hand bone's own space]
var _palm_at := {}                # "l"/"r" -> the same, for this rig

## The middle of a hand's palm, on its skin, in world space: what touches a
## thing the hand is laid on. Read off the mesh, because the hands do not sit
## on their bones the same way (measured, ztest/hand: the left palm's skin is
## 15 mm off the bones' plane and the right's 25 mm), so a bone alone puts a
## hand in the thing or off it.
func palm_point(s: String) -> Vector3:
	if _sk == null or not _bone.has(s + "_hand"):
		return global_position
	return _sk.global_transform * (_bone_global(_bone[s + "_hand"]) * _palm_local(s))


func _palm_local(s: String) -> Vector3:
	if _palm_at.has(s):
		return _palm_at[s]
	var bone: int = _bone[s + "_hand"]
	var at := Vector3.ZERO
	var low: int = _fingers.get(s + "_pinky", -1)
	if _fingers.has(s + "_mid1") and _fingers.has(s + "_index") and low != -1:
		# The hand's own frame, from its bones at rest: along its fingers,
		# along its knuckles, and out of its palm.
		var to_mid := _sk.get_bone_rest(_fingers[s + "_mid1"]).origin
		var k := (_sk.get_bone_rest(_fingers[s + "_index"]).origin - _sk.get_bone_rest(low).origin).normalized()
		var f := (to_mid - k * to_mid.dot(k)).normalized()
		var n := f.cross(k) * (-1.0 if s == "r" else 1.0)
		var bone_name := _sk.get_bone_name(bone)
		for mi in find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null or m.skin == null or not m.visible:
				continue
			var bind := -1
			for b in m.skin.get_bind_count():
				if String(m.skin.get_bind_name(b)) == bone_name or m.skin.get_bind_bone(b) == bone:
					bind = b
			if bind == -1:
				continue
			var key := "%d/%s" % [m.mesh.get_instance_id(), bone_name]
			if not _palm_cache.has(key):
				_palm_cache[key] = _mesh_palm(m.mesh, m.skin.get_bind_pose(bind), bind, f, k, n, to_mid.dot(f))
			var got: Array = _palm_cache[key]
			if got[0]:
				at = got[1]
				break
	_palm_at[s] = at
	return at


## Something held on the flat of his hand (a datapad, a cup): it goes where the
## hand goes. The thing's own z runs along his fingers and its y out of his
## palm; `lift` is how far it sits off the palm.
func hand_prop(thing: Node3D, s := "l", lift := 0.014) -> Node3D:
	if _sk == null or not _bone.has(s + "_hand"):
		thing.free()
		return null
	_find_fingers()
	var hold := BoneAttachment3D.new()
	_sk.add_child(hold)
	hold.bone_name = _sk.get_bone_name(_bone[s + "_hand"])
	var low: int = _fingers.get(s + "_pinky", -1)
	var frame := Basis.IDENTITY
	if _fingers.has(s + "_mid1") and _fingers.has(s + "_index") and low != -1:
		var k := (_sk.get_bone_rest(_fingers[s + "_index"]).origin - _sk.get_bone_rest(low).origin).normalized()
		var to_mid := _sk.get_bone_rest(_fingers[s + "_mid1"]).origin
		var f := (to_mid - k * to_mid.dot(k)).normalized()
		var n := f.cross(k) * (-1.0 if s == "r" else 1.0)
		frame = Basis(n.cross(f), n, f)
	var big := _sk.global_transform.basis.get_scale().x if _sk.is_inside_tree() else 1.0
	hold.add_child(thing)
	thing.transform = Transform3D(frame.scaled_local(Vector3.ONE / big), _palm_local(s) + frame.y * lift / big)
	return thing


## The middle of the palm's skin among the vertices skinned to a hand bone,
## in that bone's own space: [found, point]. f, k, n: the hand's frame there;
## reach: how far the knuckles are along f.
static func _mesh_palm(mesh: Mesh, bind_pose: Transform3D, bind: int, f: Vector3, k: Vector3, n: Vector3, reach: float) -> Array:
	var out := []        # how far each vertex of the palm's middle stands out of it
	var k_lo := INF
	var k_hi := -INF
	for sf in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(sf)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var ws = arr[Mesh.ARRAY_WEIGHTS]
		if bones == null or ws == null or vs.is_empty():
			continue
		var per: int = bones.size() / vs.size()
		for v in vs.size():
			var w := 0.0
			for j in per:
				if int(bones[v * per + j]) == bind:
					w += float(ws[v * per + j])
			if w > 0.5:
				var p := bind_pose * vs[v]
				var along := p.dot(f) / reach
				if along > 0.35 and along < 0.85:
					out.append(p.dot(n))
					k_lo = minf(k_lo, p.dot(k))
					k_hi = maxf(k_hi, p.dot(k))
	if out.size() < 8:
		return [false, Vector3.ZERO]
	out.sort()
	var top := 0.0
	var from := int(out.size() * 0.8)
	for i in range(from, out.size()):
		top += float(out[i])
	top /= float(out.size() - from)
	return [true, f * reach * 0.6 + k * (k_lo + k_hi) * 0.5 + n * top]


## How a hand lies on the DC-15S's pistol grip, in the rifle's own space
## (barrel along -Z): its fingers run round the front of the grip, square to
## it (the grip is raked 17 degrees), and its palm is flat on the grip's side.
const GRIP_FINGERS := Vector3(0.0, -0.3, -0.954)

## Where a cutscene has the rifle ("act" with `gun`), in world space: its
## axes (barrel along -Z, top along +Y).
func act_gun_basis() -> Basis:
	var way: Vector3 = act.get("gun", Vector3(0.0, -0.8, 0.6))
	var low := (_model.transform.basis * way).normalized()
	var held := Basis.looking_at(low, _roll_up(low, Vector3.ZERO, 0.0))
	if act.has("gun_roll"):
		held = Basis(low, deg_to_rad(float(act.gun_roll))) * held
	return global_transform.basis.orthonormalized() * held


## ...and all of where it will be this frame (world space), once his gun
## hand's fist is at `g_fist`: for putting his other hand on it without
## being a frame behind.
func act_gun() -> Transform3D:
	var b := act_gun_basis()
	var fist: Vector3 = act.get("g_fist", global_transform * _fist(_gun_side, global_transform.affine_inverse() * _sk.global_transform))
	return Transform3D(b, fist - b * _grip_at)


func _pose_dir(name: String, arm: String, part: int) -> Vector3:
	return (POSES[name][arm][part] as Vector3).normalized()


## Pose x means "away from the body's middle": flip it for the arm's side.
func _outward(v: Vector3, s: String) -> Vector3:
	return Vector3(v.x * _side[s], v.y, v.z)


## The DC-15S blaster carbine, from the Republic weapons pack. In the file the
## barrel runs along +Z with the trigger at the origin, at the clone models' own
## scale (a clone is CLONE_NATIVE tall there).
const BLASTER := "res://assets/models/dc15s.fbx"
const BLASTER_TEX := "res://assets/models/dc15s.jpg"
const CLONE_NATIVE := 1.42
static var _blaster_scene: PackedScene
static var _blaster_mat: StandardMaterial3D
static var _blaster_checked := false


## Where the gun hand's fist sits on the DC-15S's pistol grip, and how far
## its barrel sits above that: in the file's units, after blaster_model's
## half turn (so the barrel runs along -Z and the grip is behind the trigger
## at +Z). It is the top of the grip: his middle finger lies under the
## trigger guard and his first finger is level with the trigger. (The middle of
## the grip, (0, -0.045, 0.09) and a rise of 0.075, puts his first finger two
## centimetres under the guard.)
const BLASTER_GRIP := Vector3(0, -0.022, 0.074)
const BLASTER_RISE := 0.052
## A riding man's first finger: along the side of his rifle's grip to the
## trigger guard, and in through it in front of the trigger. Where its
## middle joint, its last joint and its tip go: in the rifle's own space and
## the file's units, for a right hand (a left hand's are mirrored).
const TRIGGER_AT := [Vector3(0.0103, 0.0118, 0.0284), Vector3(-0.0087, 0.0126, 0.0229), Vector3(-0.0174, 0.0126, 0.0339)]
## The DC-17's grip, the same way.
const PISTOL_GRIP := Vector3(0, -0.045, 0.042)

var _grip_at := Vector3.ZERO      # the gun's grip in the gun's own space
var _grip_rise := 0.0             # barrel height above the grip
var _fore_at := [0.24, 0.4]       # how far ahead of the grip his other hand may be on it (metres)
var _fingers := {}                # "r_mid1"... -> bone, for the fists
var _fist_open := {}              # "l"/"r" -> {bone: rotation} as the model holds its fingers
var _fist_shut := {}              # "l"/"r" -> {bone: rotation} closed round a grip
var _index_chain := {}            # "l"/"r" -> the index finger's three bones
var _thumb_hook := {}             # "l"/"r" -> {thumb bone: its rotation when hooked round an edge}
var _finger_chains := {}          # "l"/"r" -> {0 (thumb) to 4 (little finger): its three bones}
var _leg := {}                    # "l"/"r" -> his leg as it stands at rest, in the model's space: {a, b (thigh and shin, metres), hip, ankle, toe, side}
var _hip_width := 0.2
var _nudged := {}               ## nudge(): bone key -> [what it left the bone at, what the clip had]


## The DC-15S, turned so its barrel runs along -Z, at a clone's size.
## Null when the model file isn't there.
static func blaster_model(height: float) -> Node3D:
	if not _blaster_checked:
		_blaster_checked = true
		if ResourceLoader.exists(BLASTER):
			_blaster_scene = load(BLASTER) as PackedScene
		_blaster_mat = StandardMaterial3D.new()
		_blaster_mat.albedo_color = Color(0.2, 0.21, 0.23)
		if ResourceLoader.exists(BLASTER_TEX):
			_blaster_mat.albedo_color = Color.WHITE
			_blaster_mat.albedo_texture = load(BLASTER_TEX)
		_blaster_mat.roughness = 0.55
		_blaster_mat.metallic = 0.3
	if _blaster_scene == null:
		return null
	var m: Node3D = _blaster_scene.instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _blaster_mat
	m.scale = Vector3.ONE * (height / CLONE_NATIVE)
	m.rotation.y = PI
	var holder := Node3D.new()
	holder.add_child(m)
	return holder


## A DC-15S blaster. It isn't glued to one bone: every frame its grip sits in
## the gun hand's fist and its barrel runs to the other hand, so the rifle is
## always held in both hands like in Garry's Mod. Built from boxes if the
## model is missing.
func _add_blaster() -> void:
	_find_fingers()
	if sidearm and gun == "":
		gun = "dc17"
	if Guns.LIST.has(gun) and _take_up(gun):
		return
	gun = ""
	sidearm = false
	var real := blaster_model(_height)
	if real != null:
		var k := _height / CLONE_NATIVE
		_gun = real
		_grip_at = BLASTER_GRIP * k
		_grip_rise = BLASTER_RISE * k
		add_child(_gun)
		return
	_gun = Node3D.new()
	add_child(_gun)
	_grip_at = Vector3(0, -0.04, 0)
	_grip_rise = 0.08
	var parts := [
		[Vector3(0.05, 0.07, 0.42), Vector3(0, 0.03, -0.16), "2b2e33"],     # body
		[Vector3(0.035, 0.035, 0.25), Vector3(0, 0.05, -0.48), "1c1e22"],   # barrel
		[Vector3(0.04, 0.12, 0.05), Vector3(0, -0.04, 0.0), "1c1e22"],      # grip
		[Vector3(0.03, 0.04, 0.12), Vector3(0, 0.09, -0.14), "44474d"],     # scope
		[Vector3(0.045, 0.06, 0.16), Vector3(0, 0.02, 0.13), "2b2e33"],     # stock
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		m.mesh = b
		m.position = p[1]
		m.material_override = Models.mat(Color(p[2]), 0.6, 0.4)
		_gun.add_child(m)


## Any other gun than the DC-15S (Guns): its model, and the layer that puts
## it in his hands. False if its file isn't there.
func _take_up(key: String) -> bool:
	var made: Dictionary = Guns.LIST[key]
	var sides: Array = ["r", "l"] if made.get("two", false) else ["r"]
	hold = GunHold.new(self, key)
	for s in sides:
		var model := Guns.model(key)
		if model == null:
			hold = null
			return false
		model.scale = Vector3.ONE * (_height / 1.8)
		add_child(model)
		var g := GunHold.Held.new()
		g.node = model
		g.side = s
		g.grip = made.grip
		hold.guns.append(g)
	if made.get("small", false) and outfit.begins_with("clone_unassigned:"):
		Bodygroups.open_holsters(_model, Bodygroups.decode(outfit.trim_prefix("clone_unassigned:")))
	_gun = hold.guns[0].node
	_grip_at = (made.grip as Vector3) * (_height / 1.8)
	_grip_rise = float(made.get("above", 0.0)) * (_height / 1.8)
	_fore_at = made.get("fore", _fore_at)
	return true


## The finger bones the fists are measured from (Source or Mixamo names).
func _find_fingers() -> void:
	var want := {
		"mid1": ["finger2", "handmiddle1"], "mid2": ["finger21", "handmiddle2"],
		"mid3": ["finger22", "handmiddle3"], "index": ["finger1", "handindex1"],
		"pinky": ["finger4", "handpinky1"],
	}
	for i in _sk.get_bone_count():
		var n := _sk.get_bone_name(i).to_lower()
		for s in ["l", "r"]:
			var src: String = "_" + s + "_"          # ValveBiped: ..._R_Finger2
			var mix: String = "left" if s == "l" else "right"
			for key in want:
				if _fingers.has(s + "_" + key):
					continue
				if n.ends_with(src + want[key][0]) or n.ends_with(mix + want[key][1]):
					_fingers[s + "_" + key] = i


## A bone's place in the skeleton, worked out from the bones' own poses
## (the skeleton's cached answer can lag a frame behind while posing).
## Where one of his bones is right now, in the world ("head", "l_upper"...),
## or Vector3.INF if his model hasn't got it.
func bone_at(key: String) -> Vector3:
	if _sk == null or not _bone.has(key):
		return Vector3.INF
	return _sk.global_transform * _sk.get_bone_global_pose(_bone[key]).origin


func _bone_global(i: int) -> Transform3D:
	var t := _sk.get_bone_pose(i)
	var p := _sk.get_bone_parent(i)
	while p != -1:
		t = _sk.get_bone_pose(p) * t
		p = _sk.get_bone_parent(p)
	return t


## Work out a closed hand once: each finger joint curled about the line of
## the knuckles. Kept as bone rotations, so any arm pose can use it.
func _make_fists() -> void:
	for s in ["l", "r"]:
		var src: String = "_" + s + "_finger"
		var mix: String = ("left" if s == "l" else "right") + "hand"
		var chains := []
		var by_finger := {}
		for f in [["1", "index"], ["2", "middle"], ["3", "ring"], ["4", "pinky"]]:
			var chain := []
			for j in 3:
				var a: String = src + f[0] + ("" if j == 0 else str(j))
				var b: String = mix + f[1] + str(j + 1)
				for i in _sk.get_bone_count():
					var n := _sk.get_bone_name(i).to_lower()
					if n.ends_with(a) or n.ends_with(b):
						chain.append(i)
						break
			if chain.size() == 3:
				chains.append(chain)
				by_finger[int(f[0])] = chain
		if chains.size() < 2:
			continue
		var k := (_bone_global(chains[0][0]).origin - _bone_global(chains[-1][0]).origin).normalized()
		var turn := 1.0 if s == "r" else -1.0
		var open := {}
		var shut := {}
		_index_chain[s] = chains[0]
		# The thumb closes round from the other side, or it stands up beside
		# whatever the hand holds.
		var thumb := []
		for j in 3:
			var a: String = src + "0" + ("" if j == 0 else str(j))
			var b: String = mix + "thumb" + str(j + 1)
			for i in _sk.get_bone_count():
				var n := _sk.get_bone_name(i).to_lower()
				if n.ends_with(a) or n.ends_with(b):
					thumb.append(i)
					break
		for i in thumb:
			open[i] = _sk.get_bone_pose_rotation(i)
		if thumb.size() == 3:
			by_finger[0] = thumb
		_finger_chains[s] = by_finger
		for chain in chains:
			for i in chain:
				open[i] = _sk.get_bone_pose_rotation(i)
		if thumb.size() == 3 and _bone.has(s + "_hand"):
			var mid: int = chains[mini(1, chains.size() - 1)][0]
			var f := _bone_global(mid).origin - _bone_global(_bone[s + "_hand"]).origin
			f = (f - k * f.dot(k)).normalized()
			var n := f.cross(k) * -turn          # out of the palm
			var ways := [f * 0.32 + n * 0.88 - k * 0.36, f * 0.8 + n * 0.55 - k * 0.24, f * 0.98 - n * 0.16 - k * 0.14]
			for j in 3:
				var i: int = thumb[j]
				var g := _bone_global(i).basis.orthonormalized()
				var kid: Vector3 = (_bone_global(thumb[j + 1]).origin - _bone_global(i).origin).normalized() if j < 2 else g.x
				var q := Quaternion(kid, (ways[j] as Vector3).normalized())
				var pb := _bone_global(_sk.get_bone_parent(i)).basis.orthonormalized()
				_sk.set_bone_pose_rotation(i, (pb.inverse() * (Basis(q) * g)).get_rotation_quaternion())
				shut[i] = _sk.get_bone_pose_rotation(i)
			# And hooked: straight out of the palm, to lie across the end of
			# a door or a wall the palm is flat beside.
			for i in thumb:
				_sk.set_bone_pose_rotation(i, open[i])
			var hooked := {}
			var hook_ways := [n * 0.85 + k * 0.25 - f * 0.2, n * 0.9 - k * 0.25 - f * 0.3, n * 0.7 - k * 0.6 - f * 0.3]
			for j in 3:
				var i: int = thumb[j]
				var g := _bone_global(i).basis.orthonormalized()
				var kid: Vector3 = (_bone_global(thumb[j + 1]).origin - _bone_global(i).origin).normalized() if j < 2 else g.x
				var q := Quaternion(kid, (hook_ways[j] as Vector3).normalized())
				var pb := _bone_global(_sk.get_bone_parent(i)).basis.orthonormalized()
				_sk.set_bone_pose_rotation(i, (pb.inverse() * (Basis(q) * g)).get_rotation_quaternion())
				hooked[i] = _sk.get_bone_pose_rotation(i)
			_thumb_hook[s] = hooked
		for chain in chains:
			var bend := [62.0, 84.0, 58.0]
			for j in 3:
				var i: int = chain[j]
				var g := Basis(k, deg_to_rad(bend[j]) * turn) * _bone_global(i).basis.orthonormalized()
				var pb := _bone_global(_sk.get_bone_parent(i)).basis.orthonormalized()
				_sk.set_bone_pose_rotation(i, (pb.inverse() * g).get_rotation_quaternion())
				shut[i] = _sk.get_bone_pose_rotation(i)
		for i in open:
			_sk.set_bone_pose_rotation(i, open[i])
		_fist_open[s] = open
		_fist_shut[s] = shut


## Close a hand round something: 0 = as the model holds it (a little curled),
## 1 = a fist, a little below 0 = held out flat.
## `point` holds the index finger out of it (1 = straight), to press a button.
## `hook` (0 to 1) swings the thumb out of the palm instead of closing it
## with the fingers: a hand flat on a door, its thumb round the door's edge.
func _grip(s: String, amount: float, point := 0.0, hook := -1.0) -> void:
	if not _fist_shut.has(s):
		return
	var index: Array = _index_chain.get(s, [])
	var hooked: Dictionary = _thumb_hook.get(s, {})
	for i in _fist_shut[s]:
		if hook >= 0.0 and hooked.has(i):
			_sk.set_bone_pose_rotation(i, (_fist_open[s][i] as Quaternion).slerp(hooked[i], clampf(hook, 0.0, 1.0)))
			continue
		var a := clampf(amount, -0.4, 1.0)
		if point > 0.0 and index.has(i):
			a *= 1.0 - clampf(point, 0.0, 1.0)
		_sk.set_bone_pose_rotation(i, (_fist_open[s][i] as Quaternion).slerp(_fist_shut[s][i], a))


## One finger by itself, once lay_hand or reach_hand has set the whole hand
## (a hand flat on a helmet's side, every finger on its wall by its own
## amount). `finger`: 0 = the thumb, 1 = the index ... 4 = the little finger.
## `amount` as the whole hand's: 0 = as the model holds it, 1 = shut, a little
## below 0 = held out flat. `joint` (0 = its knuckle, 1, 2): only that joint of
## it; left out, all three.
func curl_finger(s: String, finger: int, amount: float, joint := -1) -> void:
	if _sk == null or not _fist_shut.has(s):
		return
	var chain: Array = (_finger_chains.get(s, {}) as Dictionary).get(finger, [])
	var a := clampf(amount, -0.4, 1.0)
	for j in chain.size():
		var i: int = chain[j]
		if (joint == -1 or joint == j) and _fist_shut[s].has(i):
			_sk.set_bone_pose_rotation(i, (_fist_open[s][i] as Quaternion).slerp(_fist_shut[s][i], a))


## Where the part of a finger past one of its joints ends, in world space,
## read off the mesh (the fingers of these models do not lie along their
## bones): [the middle of the finger there, half its thickness]. `joint` 0:
## at its second joint, 1: at its last joint, 2: its tip (the middle of the
## fingertip, as finger_tip). Empty when his model hasn't got that finger.
func finger_skin(s: String, finger: int, joint: int) -> Array:
	var chain: Array = (_finger_chains.get(s, {}) as Dictionary).get(finger, [])
	if _sk == null or chain.size() < 3:
		return []
	if _finger_ends.is_empty():
		_read_finger_ends()
	var end: Array = ((_finger_ends.get(s, {}) as Dictionary).get(finger, []) as Array)[joint]
	var X := _sk.global_transform
	return [X * (_bone_global(chain[joint]) * (end[0] as Vector3)), float(end[1]) * X.basis.get_scale().y]


static var _ends_cache := {}      # mesh + skin -> {bind: [its vertices' box in the bone's own space: low corner, high corner]}
var _finger_ends := {}            # "l"/"r" -> {finger: [[the end of each bone's skin in its own space, half its thickness], x 3]}

## Every finger bone's skin, read off the mesh once for each model.
func _read_finger_ends() -> void:
	var want := {}
	for s in _finger_chains:
		for f in _finger_chains[s]:
			for i in _finger_chains[s][f]:
				want[i] = true
	var boxes := {}               # bone -> [low corner, high corner]
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.skin == null or not m.visible:
			continue
		var binds := {}           # bind -> bone
		for b in m.skin.get_bind_count():
			var bone := m.skin.get_bind_bone(b)
			if bone == -1:
				bone = _sk.find_bone(m.skin.get_bind_name(b))
			if want.has(bone):
				binds[b] = bone
		if binds.is_empty():
			continue
		var key := "%d/%d" % [m.mesh.get_instance_id(), m.skin.get_instance_id()]
		if not _ends_cache.has(key):
			_ends_cache[key] = _mesh_boxes(m.mesh, m.skin, binds.keys())
		var got: Dictionary = _ends_cache[key]
		for b in binds:
			if got.has(b) and not boxes.has(binds[b]):
				boxes[binds[b]] = got[b]
	for s in _finger_chains:
		var hand := {}
		for f in _finger_chains[s]:
			var chain: Array = _finger_chains[s][f]
			var row := []
			var along := Vector3.RIGHT
			for j in chain.size():
				var i: int = chain[j]
				# (which way the finger runs in this bone's own space: towards
				# the next bone; the last bone runs as the one before it)
				if j + 1 < chain.size():
					var to: Vector3 = _sk.get_bone_rest(chain[j + 1]).origin
					var axis := to.abs().max_axis_index()
					along = Vector3.ZERO
					along[axis] = signf(to[axis])
				if not boxes.has(i):
					row.append([along * (_sk.get_bone_rest(chain[mini(j + 1, chain.size() - 1)]).origin.length()), FINGER_R])
					continue
				var lo: Vector3 = boxes[i][0]
				var hi: Vector3 = boxes[i][1]
				var wide := (hi - lo) * (Vector3.ONE - along.abs())
				var r := (wide.x + wide.y + wide.z) * 0.25
				var at := (lo + hi) * 0.5 * (Vector3.ONE - along.abs())
				var far := (hi if along.x + along.y + along.z > 0.0 else lo) * along.abs()
				# (a tip: the middle of its round end; a joint: where the bone's skin ends)
				row.append([at + far - along * (r if j == chain.size() - 1 else 0.0), r])
			hand[f] = row
		_finger_ends[s] = hand


## The boxes round the vertices skinned to some bones of a mesh (by their
## binds), each in its bone's own space: {bind: [low corner, high corner]}.
static func _mesh_boxes(mesh: Mesh, skin: Skin, binds: Array) -> Dictionary:
	var slot := {}
	var poses: Array[Transform3D] = []
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	var n: Array[int] = []
	for b in binds:
		slot[int(b)] = poses.size()
		poses.append(skin.get_bind_pose(b))
		lo.append(Vector3(INF, INF, INF))
		hi.append(Vector3(-INF, -INF, -INF))
		n.append(0)
	for sf in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(sf)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var ws = arr[Mesh.ARRAY_WEIGHTS]
		if bones == null or ws == null or vs.is_empty():
			continue
		var per: int = bones.size() / vs.size()
		for v in vs.size():
			for k in per:
				if float(ws[v * per + k]) > 0.5 and slot.has(int(bones[v * per + k])):
					var i: int = slot[int(bones[v * per + k])]
					var p := poses[i] * vs[v]
					lo[i] = lo[i].min(p)
					hi[i] = hi[i].max(p)
					n[i] += 1
	var out := {}
	for b in slot:
		if n[slot[b]] >= 4:
			out[b] = [lo[slot[b]], hi[slot[b]]]
	return out


## The tip of a hand's index finger, in world space: the middle of the
## fingertip, FINGER_R behind its very end.
func finger_tip(s: String) -> Vector3:
	var index: Array = _index_chain.get(s, [])
	if _sk == null or index.size() < 3:
		return bone_pos(s + "_hand")
	return _sk.global_transform * (_bone_global(index[2]) * _tip_local(s))


## How thick a fingertip is, from its middle to its skin (metres, on a
## 1.8 m clone; measured on the model).
const FINGER_R := 0.0065

static var _tip_cache := {}       # mesh + bone -> [found, the fingertip in that bone's own space]
var _tip_at := {}                 # "l"/"r" -> the same, for this rig

## The middle of a hand's index fingertip in its last finger bone's own
## space, read off the mesh. On these models the fingers do not lie along
## their bones (the index runs about two centimetres to one side of its
## own), so the bone alone puts a "fingertip" a button's width away from the
## one you can see.
func _tip_local(s: String) -> Vector3:
	if not _tip_at.has(s):
		_tip_at[s] = tip_of((_index_chain[s] as Array)[2])
	return _tip_at[s]


## The same for the last bone of any finger.
func tip_of(bone: int) -> Vector3:
	var bone_name := _sk.get_bone_name(bone)
	var at := Vector3.ZERO
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.skin == null or not m.visible:
			continue
		var bind := -1
		for b in m.skin.get_bind_count():
			if String(m.skin.get_bind_name(b)) == bone_name or m.skin.get_bind_bone(b) == bone:
				bind = b
		if bind == -1:
			continue
		var key := "%d/%s" % [m.mesh.get_instance_id(), bone_name]
		if not _tip_cache.has(key):
			_tip_cache[key] = _mesh_tip(m.mesh, m.skin.get_bind_pose(bind), bind)
		var got: Array = _tip_cache[key]
		if got[0]:
			at = got[1]
			break
	return at


## Where the vertices skinned to one finger bone end, in that bone's own
## space (its x runs along the finger): [found, the middle of the fingertip].
static func _mesh_tip(mesh: Mesh, bind_pose: Transform3D, bind: int) -> Array:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var n := 0
	for sf in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(sf)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones = arr[Mesh.ARRAY_BONES]
		var ws = arr[Mesh.ARRAY_WEIGHTS]
		if bones == null or ws == null or vs.is_empty():
			continue
		var per: int = bones.size() / vs.size()
		for v in vs.size():
			var w := 0.0
			for k in per:
				if int(bones[v * per + k]) == bind:
					w += float(ws[v * per + k])
			if w > 0.5:
				var p := bind_pose * vs[v]
				lo = lo.min(p)
				hi = hi.max(p)
				n += 1
	if n < 4:
		return [false, Vector3.ZERO]
	var r := (hi.y - lo.y + hi.z - lo.z) * 0.25
	return [true, Vector3(hi.x - r, (lo.y + hi.y) * 0.5, (lo.z + hi.z) * 0.5)]


## Where a hand is closed round something and which way its knuckles run
## (index side first), in world space: [point, direction]. For props that
## have to sit in a hand, like a gunship's strap.
func grip_of(s: String) -> Array:
	if _sk == null or not _bone.has(s + "_hand"):
		return []
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var g := global_transform
	return [g * _fist(s, to_rig), (g.basis * _knuckles(s, to_rig)).normalized()]


## The hand that isn't on the blaster ("l" or "r").
func off_hand() -> String:
	return "l" if _gun_side == "r" else "r"


## His blaster (its barrel runs along -Z), or null: cutscenes hang lights on it.
func gun_node() -> Node3D:
	return _gun


## Roll a forearm about its own length until the side of it given in the
## bone's own space (`side`: the model's wrist comlink is on (0, 0, -1) of the
## right forearm) faces as nearly as it can along `towards` (world space).
func _face_fore(s: String, side: Vector3, towards: Vector3) -> void:
	if not _bone.has(s + "_fore"):
		return
	var i: int = _bone[s + "_fore"]
	var g := (_sk.global_transform * _sk.get_bone_global_pose(i)).basis.orthonormalized()
	var axis := g.x
	var now := g * side
	now -= axis * now.dot(axis)
	var want := towards - axis * towards.dot(axis)
	if now.length() < 0.01 or want.length() < 0.01:
		return
	var turn := now.normalized().signed_angle_to(want.normalized(), axis)
	_sk.set_bone_pose_rotation(i, _sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, turn))


## A bone's own axes in world space (x runs along an arm bone, towards the hand).
func bone_basis(key: String) -> Basis:
	if _sk == null or not _bone.has(key):
		return global_transform.basis.orthonormalized()
	return (_sk.global_transform * _sk.get_bone_global_pose(_bone[key])).basis.orthonormalized()


## Where one of his bones is, in world space (a BONES key such as "l_fore").
func bone_pos(key: String) -> Vector3:
	if _sk == null or not _bone.has(key):
		return global_position
	return _sk.global_transform * _sk.get_bone_global_pose(_bone[key]).origin


## Which way his chest faces (world space): up when he lies on his back.
func chest_faces() -> Vector3:
	return _chest_way(Vector3.BACK)


## ... and which way his neck is from there.
func chest_up() -> Vector3:
	return _chest_way(Vector3.UP)


func _chest_way(way: Vector3) -> Vector3:
	var mine := global_transform.basis.orthonormalized()
	if _sk == null or not _bone.has("chest"):
		return mine * way
	var i: int = _bone.chest
	var turn := _sk.get_bone_global_pose(i).basis.orthonormalized() * _sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	var b := _sk.global_transform.basis.orthonormalized()
	return b * (turn * (b.inverse() * mine * way))


## Be in the story pose at once (cutscenes build a scene already under way).
func snap_pose() -> void:
	_w.pose = 1.0 if pose != "" else 0.0


func _bone_at(i: int, to_rig: Transform3D) -> Vector3:
	return to_rig * _sk.get_bone_global_pose(i).origin


## The middle of a closed hand: between the palm and the curled middle finger.
func _fist(s: String, to_rig: Transform3D) -> Vector3:
	var hand := _bone_at(_bone[s + "_hand"], to_rig)
	if not _fingers.has(s + "_mid1"):
		return hand
	var knuckle := _bone_at(_fingers[s + "_mid1"], to_rig)
	var sum := (hand + knuckle) * 0.5 + knuckle
	var n := 2.0
	for key in ["_mid2", "_mid3"]:
		if _fingers.has(s + key):
			sum += _bone_at(_fingers[s + key], to_rig)
			n += 1.0
	return sum / n


## Along the knuckles from the little finger to the index: the way a pistol
## grip in that hand points up. Zero if the hand has no finger bones.
func _knuckles(s: String, to_rig: Transform3D) -> Vector3:
	if not _fingers.has(s + "_index"):
		return Vector3.ZERO
	var low: int = _fingers.get(s + "_pinky", _fingers.get(s + "_mid1", -1))
	if low == -1:
		return Vector3.ZERO
	return _bone_at(_fingers[s + "_index"], to_rig) - _bone_at(low, to_rig)


## His first finger to the trigger of the rifle he holds (a riding man's:
## see TRIGGER_AT). After the rifle is placed, every frame.
func _trigger_finger() -> void:
	var index: Array = _index_chain.get(_gun_side, [])
	if _gun == null or not _gun.visible or sidearm or gun_rest != null or index.size() < 3 or not _fist_open.has(_gun_side):
		return
	var side := 1.0 if _gun_side == "r" else -1.0
	var k := _height / CLONE_NATIVE
	var to_sk := _sk.global_transform.affine_inverse() * _gun.global_transform
	var open: Dictionary = _fist_open[_gun_side]
	for j in 3:
		var i: int = index[j]
		if open.has(i):
			_sk.set_bone_pose_rotation(i, open[i])
		var at: Vector3 = TRIGGER_AT[j] + _grip_at / k - BLASTER_GRIP
		var to := to_sk * (Vector3(at.x * side, at.y, at.z) * k)
		var g := _bone_global(i)
		var tip := _bone_global(index[j + 1]).origin if j < 2 else g * _tip_local(_gun_side)
		var cur := tip - g.origin
		var want := to - g.origin
		if cur.is_zero_approx() or want.is_zero_approx() or cur.length() < want.length() * 0.01:      # (the skeleton's own units are small: no fixed length here)
			continue
		var q := Quaternion(cur.normalized(), want.normalized())
		var parent := _sk.get_bone_parent(i)
		var pb := _bone_global(parent).basis.orthonormalized() if parent != -1 else Basis.IDENTITY
		_sk.set_bone_pose_rotation(i, (pb.inverse() * (Basis(q) * g.basis.orthonormalized())).get_rotation_quaternion())


## His rifle, as his hands have it; or on its way there, when a scene has just
## let go of it (gun_lead).
func _place_gun() -> void:
	_hold_gun()
	if _gun == null or _led_at < 0:
		return
	if Engine.get_process_frames() == _led_at:
		_gun.transform = _gun_led
	elif _back_left > 0.0:
		_gun.transform = _apart_by(_gun.transform, _back_off, _back_left)


func _hold_gun() -> void:
	if _gun == null or _held_by_layer():
		return
	var g := _gun_side
	var o := "l" if _gun_side == "r" else "r"
	if not _bone.has(g + "_hand") or not _bone.has(o + "_hand"):
		return
	var riding := pose == "strap" or pose == "act"
	_gun.visible = (_w.pose < 0.5 or riding) and not (pose == "act" and act.get("gun_hide", false)) \
			and not (sidearm and slung > 0.5) and not gun_away          # (a pistol goes in its holster)
	if gun_rest != null:
		_gun.transform = gun_rest
		return
	# (Animated rigs move their model about, so measure it live.)
	var to_rig := _to_model if _player == null and not riding else global_transform.affine_inverse() * _sk.global_transform
	var grip := _fist(g, to_rig)
	if sidearm:
		# A pistol in the gun hand: its grip runs up the knuckles, its barrel
		# along the back of the hand.
		var knuckles := _knuckles(g, to_rig)
		var p_up := knuckles.normalized() if knuckles.length() > 0.0001 else Vector3.UP
		var p_fwd := grip - _bone_at(_bone[g + "_hand"], to_rig)
		p_fwd = (p_fwd - p_up * p_fwd.dot(p_up)).normalized()
		if p_fwd.length() < 0.5:
			p_fwd = Vector3.FORWARD
		var pb := Basis.looking_at(p_fwd, p_up)
		_gun.transform = Transform3D(pb, grip - pb * _grip_at)
		return
	if pose == "strap" or (pose == "act" and act.has("gun")):
		# One hand on the strap: the rifle hangs in the other, muzzle at the
		# deck. (A cutscene's "act" says where the barrel points itself.)
		var way: Vector3 = Vector3(0.0, -0.8, 0.6) + Vector3(arm_sway.x, 0.0, arm_sway.y) * 1.2 * loose if pose == "strap" else (act.gun as Vector3)
		var low := (_model.transform.basis * way).normalized()
		if gun != "":
			low = off_deck(low, grip)
		var held := Basis.looking_at(low, _roll_up(low, Vector3.ZERO, 0.0))
		if pose == "act" and act.has("gun_roll"):
			held = Basis(low, deg_to_rad(float(act.gun_roll))) * held
		_gun.transform = Transform3D(held, grip - held * _grip_at)
		if pose == "act" and act.get("gun_hide", false):
			_gun.visible = false
		return
	var other := _fist(o, to_rig)
	var span := other - grip
	if span.length() < 0.05:
		span = Vector3(0, 0, 0.3)
	# Roll the gun to sit in the gun hand: its grip runs along the knuckles.
	var hand_up := _knuckles(g, to_rig)
	var up := Vector3.UP
	var b := span.normalized()
	if anim_set == "hub":
		# Standing about with it (Pike in the hub): the other hand closes round
		# the barrel shroud, wherever the clip puts it. The barrel sits above
		# the grip, so it runs a little below the line between the fists.
		for i in 3:
			up = _roll_up(b, hand_up, 1.0)
			b = (span - up * _grip_rise).normalized()
		up = _roll_up(b, hand_up, 1.0)
	else:
		# Mostly along the support hand, kept level-ish and pointing forward,
		# and upright when aiming.
		var ahead := Vector3(0, -0.1, 1)
		var level: float = 0.5 - 0.3 * _w.aim
		if body != null:
			# (His back to a wall, "forward" is the other way.)
			var turned := body.chest_yaw()
			ahead = ahead.rotated(Vector3.UP, turned * TrooperRig.ease(absf(turned), 0.9, 1.7))
			level *= 1.0 - TrooperRig.ease(body.aim_w)
			level = lerpf(level, 0.15, TrooperRig.ease(absf(turned), 1.6, 2.4))
		b = b.lerp(ahead.normalized(), level).normalized()
		up = _roll_up(b, hand_up, 0.5 * (1.0 - _w.aim))
	var basis := Basis.looking_at(b, up)
	if _hang_w > 0.001:
		# He's gesturing or limping: the rifle hangs in his gun hand.
		var hang := (_model.transform.basis * HANG).normalized()
		var hung := Basis.looking_at(hang, _roll_up(hang, Vector3.ZERO, 0.0))
		basis = Basis(basis.get_rotation_quaternion().slerp(hung.get_rotation_quaternion(), clampf(_hang_w, 0.0, 1.0)))
	if one_hand_w > 0.001 and one_hand != Vector3.ZERO:
		# His other hand is busy: the rifle is in this one alone.
		var low := (_model.transform.basis * one_hand).normalized()
		var held := Basis.looking_at(low, _roll_up(low, Vector3.ZERO, 0.0))
		basis = Basis(basis.get_rotation_quaternion().slerp(held.get_rotation_quaternion(), clampf(one_hand_w, 0.0, 1.0)))
	_gun.transform = Transform3D(basis, grip - basis * _grip_at)
	if _goes_back():
		_let_go_of(to_rig)
		return
	for bit in _sling:
		bit.visible = slung > 0.6 and _gun.visible
	if slung > 0.001 and _bone.has("chest") and _bone.has("r_upper"):
		var there := slung_at(to_rig)
		_gun.transform = _gun.transform.interpolate_with(there, TrooperRig.ease(slung))
		if slung > 0.6 and _gun.visible:
			_sling_up(to_rig)


## Where his rifle hangs when it's on its sling. (Only which way his chest is
## turned counts: on its strap it hangs straight down, it isn't glued to his back.)
func slung_at(to_rig: Transform3D) -> Transform3D:
	var fore := _chest_turn(to_rig) * Vector3.BACK
	var turned := Basis(Vector3.UP, atan2(fore.x, fore.z))
	var grip := to_rig * _sk.get_bone_global_pose(_bone.r_upper).origin + turned * SLUNG_AT * (_height / 1.8)
	# (Down on a knee a long one trails behind him, clear of the ground.)
	var long := absf(float((Guns.LIST[gun].muzzle as Vector3).z if gun != "" else -0.45)) * _height / 1.8 + absf(_grip_at.z)
	var way := SLUNG_WAY.normalized()
	var room := clampf((grip.y - 0.06) / long, 0.2, 1.0)
	if room < -way.y:
		way = Vector3(way.x, -room, -sqrt(1.0 - room * room)).normalized()
	var hung := Basis.looking_at(turned * way, turned * Vector3.LEFT)
	return Transform3D(hung, grip - hung * _grip_at)


func _chest_turn(to_rig: Transform3D) -> Basis:
	var i: int = _bone.chest
	return (to_rig.basis * _sk.get_bone_global_pose(i).basis).orthonormalized() * (to_rig.basis * _sk.get_bone_global_rest(i).basis).orthonormalized().inverse()


## Where his rifle would be in his hands now, for _on_sling(), and how his
## hand lies on it.
var gun_free := Transform3D.IDENTITY

func _let_go_of(to_rig: Transform3D) -> void:
	gun_free = _gun.transform
	if not _bone.has("r_hand"):
		return
	var x := to_rig * _sk.get_bone_global_pose(_bone.r_hand)
	_in_hand.r = gun_free.affine_inverse() * Transform3D(x.basis.orthonormalized(), x.origin)


func sling_seen(to_rig: Transform3D) -> void:
	if _goes_back():
		return
	for bit in _sling:
		bit.visible = slung > 0.6 and _gun.visible
	if slung > 0.6 and _gun.visible:
		_sling_up(to_rig)


## ... and the strap it hangs by.
func _sling_up(to_rig: Transform3D) -> void:
	var k := _height / 1.8
	var chest := _chest_turn(to_rig)
	var sh := to_rig * _sk.get_bone_global_pose(_bone.r_upper).origin
	var top := sh + chest * Vector3(0.065, 0.095, -0.02) * k
	_strap([_gun.transform * (_grip_at + Vector3(0, 0.05, 0.16) * k), top, sh + chest * Vector3(0.06, -0.03, 0.115) * k, _gun.transform * (_grip_at + Vector3(0, 0.03, -0.3) * k)])


# ... The same for a man who has something else in his hands for longer (the
# launcher): his rifle goes behind him on a strap that lies across his chest,
# from his left shoulder to his right hip, and hangs there slantwise over his
# back. It has a weight: it swings after him and comes to rest.
const ACROSS_AT := Vector3(0.045, -0.07, -0.168)      # the grip, from between his shoulders (his left, up, ahead)
const ACROSS_WAY := Vector3(-0.60, -0.80, 0.11)       # the way its muzzle points
const ACROSS_LONG := Vector3(0.10, 0.06, 0.0)         # (a long one hangs higher)
const ACROSS_Z6 := Vector3(0.24, 0.22, -0.10)         # (... and a Z-6 is as thick as his arm is long)
var _sway := Vector3.ZERO         # how far it trails its place there, and how fast that goes
var _sway_v := Vector3.ZERO
var _tilt := Vector3.ZERO         # ... and its lie (an axis times an angle)
var _tilt_v := Vector3.ZERO
var _hung_last := Transform3D.IDENTITY
var _hung := false                # it was on its strap last frame too
var _afoot := 0.0                 # he walks with it, or runs
var _in_hand := {}                # how his hands were on it when he let go: "l"/"r" -> the hand, in the gun's space


# ... And for a man who needs both his hands and has no launcher (SoiMan: up a
# ladder, at a charge).
var on_back := false:             ## he has it on his back, or is putting it there
	set(v):
		on_back = v
		if v and _back == null and _sk != null:
			_back = BackLayer.new()
			_back.rig = self
			_sk.add_child(_back)
var across := 0.0                 # how far it is on its way there, 0 to 1 (as GunHold.draw)
const BACK_IN := 0.62             # seconds to swing it round behind him, and to have it in his hands again
const BACK_OUT := 0.55
var _wears := ""                  # what he has on his back, in this outfit
var _wears_of := ""


## It lies on his back as that is once everybody is done with it: after his clip,
## his hips, and whatever has him bend over a case (ShipHands).
class BackLayer extends SkeletonModifier3D:
	var rig: TrooperRig

	func _process_modification_with_delta(delta: float) -> void:
		if not is_instance_valid(rig) or not rig.is_visible_in_tree() or not (rig.on_back or rig.across > 0.0):
			return
		var up := get_parent()
		for i in range(get_index() + 1, up.get_child_count()):
			if up.get_child(i) is SkeletonModifier3D:
				up.move_child.call_deferred(self, -1)
				break
		rig._to_back(minf(delta, 0.05))


var _back: BackLayer


func _to_back(dt: float) -> void:
	if not can_sling() or _dying or _tube_out():
		return
	across = move_toward(across, 1.0 if on_back else 0.0, dt / (BACK_IN if on_back else BACK_OUT))
	slung = clampf(across / 0.24, 0.0, 1.0)
	_on_sling(dt)
	if _tube_waits and across <= 0.0:
		shoulder_tube(true)


func _goes_back() -> bool:
	return _tube_out() or (on_back or across > 0.0) and can_sling()


## Is it a rifle on a strap? (Pistols go in their holsters, a Z-6 has its own.)
func can_sling() -> bool:
	return not sidearm and SLUNG_BY.has(gun) and _gun != null and _bone.has("chest")


## His rifle out of his hands (1), or back in them (0), for whoever only knows
## how far on he is: behind him on its strap if it has one, a pistol home.
func puts_away(w: float) -> void:
	if not can_sling():
		slung = w
	elif w != _put_w:
		on_back = w > _put_w
	_put_w = w


var _put_w := 0.0


func _draw_of() -> float:
	return tube.draw if _tube_out() else across


func _shoulders() -> Vector3:
	return tube._mid if tube != null else (hold._mid if hold != null and hold._mid != Vector3.ZERO else Vector3(0, 0.1, 0))


## The same for a man whose rifle has no GunHold: measured on his bones. (The
## strap goes over him there; how the rifle lies was measured from the other.)
func _between_shoulders() -> Vector3:
	if tube != null or hold != null and hold._mid != Vector3.ZERO or not _bone.has("l_upper"):
		return _shoulders()
	if _mid_of == Vector3.ZERO:
		var to_rig := global_transform.affine_inverse() * _sk.global_transform
		var at := func(bone: String) -> Vector3: return to_rig * _sk.get_bone_global_rest(_bone[bone]).origin
		_mid_of = (at.call("l_upper") + at.call("r_upper")) * 0.5 - at.call("chest")
	return _mid_of


var _mid_of := Vector3.ZERO


## What his rifle lies on: his back, or what he wears there.
func _on_his_back() -> String:
	if _wears == "" or _wears_of != outfit:
		_wears_of = outfit
		_wears = String(Bodygroups.decode(outfit.trim_prefix("clone_unassigned:")).get("back", "none")) if outfit.begins_with("clone_unassigned:") else "none"
	return _wears


# How it lies there, for what he has on his back and for each gun: how far its
# muzzle points in at him, and how far behind him it is, so that it touches
# something at both ends and nothing goes in. Measured on every vertex.
const LIES := {
	"none": {"": [0.40, -0.063], "dc15a": [0.25, 0.005], "z6": [0.10, -0.021]},
	"pack": {"": [0.35, 0.147], "dc15a": [0.20, 0.209], "z6": [0.10, 0.200]},
	"radio": {"": [0.30, 0.142], "dc15a": [0.15, 0.207], "z6": [0.10, 0.190]},
	"arc": {"": [0.15, 0.078], "dc15a": [0.05, 0.126]},
	"rocket": {"": [0.0, -0.011], "dc15a": [0.0, 0.039]},
	"cody": {"": [0.10, 0.013], "dc15a": [0.05, 0.049], "z6": [0.25, 0.109]},
	"jet": {"": [0.10, 0.024], "dc15a": [0.0, 0.062], "z6": [0.20, 0.129]}}


# The hindmost points of the plate over his hip, from his hips, and how deep
# each gun is from its grip in towards him.
const HIP_PLATE := [Vector3(-0.080, 0.060, -0.105), Vector3(-0.078, 0.119, -0.078), Vector3(-0.040, 0.004, -0.085)]
const DEEP := {"": 0.055, "dc15a": 0.048, "z6": 0.11}


## How much less steeply the rifle at `at` comes in at his hip while the hip is
## in its way. `to`: into the frame between his shoulders.
func _hip_pushes(to: Transform3D, at: Vector3, way: Vector3) -> float:
	if not _bone.has("pelvis"):
		return 0.0
	var k := size()
	var h := to * hips()
	var most := 0.0
	for p: Vector3 in HIP_PLATE:
		var q := h * (p * k) / k
		if q.y > -0.12:
			continue
		var into: float = at.z + (q.y - at.y) * way.z / way.y + float(DEEP.get(gun, DEEP[""])) - q.z
		most = maxf(most, 0.5 * (into + sqrt(into * into + 0.0001)) / -q.y)     # (eased, or it knocks)
	return minf(most, 0.8)


func _across_at() -> Transform3D:
	var c := chest()
	var k := size()
	var mid := c.origin + c.basis * _shoulders()
	var at := ACROSS_AT + (ACROSS_Z6 if gun == "z6" else (ACROSS_LONG if gun != "" else Vector3.ZERO))
	at.y += slung_up
	var way := ACROSS_WAY
	if not _tube_out():
		# (nothing else on his back: it lies along it, its muzzle in at his hip)
		var on: Dictionary = LIES.get(_on_his_back(), LIES.pack)
		var lies: Array = on.get(gun, LIES.pack.get(gun, on[""]))
		way.z = lies[0]
		at += Vector3.FORWARD * float(lies[1])
		# (a hip that comes back at a step takes the muzzle along, his shoulders don't)
		var out := _hip_pushes(Transform3D(c.basis, mid).affine_inverse(), at, way)
		at.z += at.y * out
		way.z += way.y * out
	var b := c.basis * Basis.looking_at(way.normalized(), Vector3(-0.8, 0.6, 0.0))
	return Transform3D(b, mid + c.basis * (at * k) - b * _grip_at)


# How it gets there, against his chest as in Guns.HOLDS: [how far through the
# swap (GunHold.draw), the grip, the way its muzzle points, its top]. His hand
# takes it down to his right hip and lets go of it there; it hangs till the
# launcher is out of the way, and slides round behind him under his arm.
const ROUND_BACK := [
	[0.10, Vector3(-0.235, -0.35, 0.235), Vector3(0.14, -0.70, 0.70), Vector3(0.1, 0.7, 0.7)],
	[0.18, Vector3(-0.29, -0.45, 0.11), Vector3(-0.02, -0.98, 0.20), Vector3(0.25, 0.0, 1.0)],
	[0.54, Vector3(-0.28, -0.467, 0.05), Vector3(0.04, -0.99, 0.04), Vector3(0.0, 0.0, 1.0)],
	[0.70, Vector3(-0.22, -0.30, -0.15), Vector3(-0.28, -0.95, 0.02), Vector3(-0.8, 0.15, 0.6)]]
const BEHIND := 0.86              # ... and there it is across his back
# ... And down on a knee: its muzzle ahead of him, clear of the ground and of the
# launcher as that comes round him, and behind him in under his arm sooner.
const ROUND_BACK_LOW := [
	[0.1, Vector3(-0.128, -0.191, 0.253), Vector3(0.29, -0.49, 0.82), Vector3(0.30, 0.69, 0.66)],
	[0.18, Vector3(-0.232, -0.344, 0.188), Vector3(-0.11, -0.64, 0.76), Vector3(0.18, 0.34, 0.92)],
	[0.373, Vector3(-0.285, -0.478, 0.032), Vector3(-0.29, -0.74, 0.60), Vector3(-0.13, 0.61, 0.79)],
	[0.59, Vector3(-0.178, -0.305, -0.150), Vector3(-0.39, -0.86, 0.33), Vector3(-0.99, -0.07, 0.08)]]
# ... The same two for the long rifle, which hangs slantwise, its muzzle ahead
# (but straight down as he walks: his thigh comes up there).
const ROUND_BACK_LONG := [
	[0.1, Vector3(-0.178, -0.309, 0.259), Vector3(0.29, -0.60, 0.75), Vector3(0.10, 0.69, 0.72)],
	[0.18, Vector3(-0.266, -0.462, 0.162), Vector3(0.37, -0.75, 0.55), Vector3(0.61, 0.23, 0.75)],
	[0.458, Vector3(-0.177, -0.498, 0.044), Vector3(-0.01, -0.80, 0.59), Vector3(0.09, 0.58, 0.81)],
	[0.645, Vector3(-0.211, -0.349, -0.142), Vector3(-0.32, -0.95, 0.04), Vector3(-0.99, 0.02, 0.11)]]
const ROUND_BACK_LONG_LOW := [
	[0.1, Vector3(-0.170, -0.250, 0.250), Vector3(0.20, -0.52, 0.83), Vector3(0.06, 0.71, 0.70)],
	[0.18, Vector3(-0.260, -0.330, 0.170), Vector3(0.10, -0.55, 0.83), Vector3(0.37, 0.21, 0.90)],
	[0.418, Vector3(-0.180, -0.501, 0.048), Vector3(0.01, -0.80, 0.60), Vector3(0.05, 0.58, 0.82)],
	[0.602, Vector3(-0.216, -0.351, -0.160), Vector3(-0.31, -0.95, -0.01), Vector3(-0.99, 0.02, 0.11)]]


func _no_strap() -> void:
	for bit in _sling:
		bit.visible = false


func _on_sling(dt: float) -> void:
	if _gun == null or slung <= 0.001:
		if _hung and gun != "" and not Guns.LIST[gun].get("rifle", false):
			_no_strap()          # (a Z-6 has none in his hands)
		_hung = false
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var goes := String(_player.current_animation)
	_afoot = move_toward(_afoot, 1.0 if "walk" in goes or "run" in goes else 0.0, dt * 3.0)
	# Where it belongs now: from his hands to his side, from there behind him.
	var place := _round_back()
	var w := TrooperRig.ease(_draw_of(), GunHold.LETS_GO - 0.04, GunHold.LETS_GO + 0.08)      # (in his hand it doesn't swing)
	if not _hung:
		_sway = Vector3.ZERO
		_sway_v = Vector3.ZERO
		_tilt = Vector3.ZERO
		_tilt_v = Vector3.ZERO
	else:
		_sway -= (place * _grip_at) - (_hung_last * _grip_at)
		_tilt -= GunHold._turned(_hung_last.basis.orthonormalized().get_rotation_quaternion(), place.basis.orthonormalized().get_rotation_quaternion())
	_hung_last = place
	_hung = true
	var n := maxi(1, ceili(dt / 0.009))
	var d := dt / n
	for i in n:
		_sway_v += (-_sway * 150.0 - _sway_v * 9.5) * d
		_sway += _sway_v * d
		_tilt_v += (-_tilt * 105.0 - _tilt_v * 6.6) * d
		_tilt += _tilt_v * d
	_sway = _sway.limit_length(0.12 * size())
	_tilt = _tilt.limit_length(0.5)
	var c := chest()
	var off := c.basis.inverse() * _sway * 0.55
	off.z = minf(off.z, 0.004)          # (his back is there)
	off.y = minf(off.y, off.y * 0.3)    # (it hangs on that strap: it pulls down on it, and hardly ever hops up)
	var turn := _tilt * (0.6 if _tube_out() else 0.4) * w
	var b := (Basis(turn.normalized(), turn.length()) if turn.length() > 0.0001 else Basis.IDENTITY) * place.basis
	var grip := place * _grip_at + c.basis * off * w
	b = _off_leg(to_rig, grip, b, -c.basis.x)
	_gun.transform = Transform3D(b, grip - b * _grip_at)
	_cross_strap(to_rig)


## Down at his side it lies against his right leg as he walks, and goes out
## with that, not through it. `out`: to his right.
func _off_leg(to_rig: Transform3D, grip: Vector3, b: Basis, out: Vector3) -> Basis:
	var w := TrooperRig.ease(_draw_of(), 0.03, 0.09) * (1.0 - TrooperRig.ease(_draw_of(), 0.62, 0.80))
	if w <= 0.0 or not _bone.has("r_calf"):
		return b
	var at := ["r_thigh", "r_calf", "r_foot"].map(func(e): return to_rig * _sk.get_bone_global_pose(_bone[e]).origin)
	var long := _own_long()
	var way := -b.z.normalized()
	var most := 0.0
	for i in range(3, 11):
		var far := long * i / 10.0
		var p := grip + way * far
		for leg in [[at[0], at[1], 0.115], [at[1], at[2], 0.10]]:
			var off: Vector3 = p - Geometry3D.get_closest_point_to_segment(p, leg[0], leg[1])
			var beside := off.dot(out)
			var need: float = float(leg[2]) * size()
			var past := need * need - (off - out * beside).length_squared()
			if past > 0.0:
				most = maxf(most, (sqrt(past) - beside) / far)
	return Basis(way.cross(out).normalized(), minf(most, 0.6) * w) * b if most > 0.0 else b


func _own_long() -> float:
	return absf(float((Guns.LIST[gun].muzzle as Vector3).z if gun != "" else -0.45)) * size() + absf(_grip_at.z)


func _round_back() -> Transform3D:
	var c := chest()
	var k := size()
	var mid := c.origin + c.basis * _shoulders()
	var ahead := c.basis.z
	var upright := Basis(Vector3.UP, atan2(ahead.x, ahead.z))      # (it hangs, however he bends)
	var long := _own_long()
	var low := clampf((1.15 * k - mid.y) / (0.25 * k), 0.0, 1.0)
	var ts := [0.0]
	var ps := [gun_free * _grip_at]
	var qs := [gun_free.basis.orthonormalized().get_rotation_quaternion()]
	var stood: Array = ROUND_BACK
	var knelt: Array = ROUND_BACK_LOW if gun == "" else ROUND_BACK_LONG_LOW
	if gun != "" and _afoot < 0.999:
		stood = range(stood.size()).map(func(i): return range(4).map(func(j): return lerp(ROUND_BACK_LONG[i][j], ROUND_BACK[i][j], TrooperRig.ease(_afoot))))
	for i in stood.size():
		var e: Array = stood[i]
		var d: Array = knelt[i]
		var at := mid + c.basis * ((e[1] as Vector3).lerp(d[1], low) * k)
		var way := upright * (e[2] as Vector3).normalized().slerp((d[2] as Vector3).normalized(), low)
		# (Its muzzle stays off the ground, whatever he does.)
		var room := clampf((at.y - 0.05) / long, 0.15, 1.0)
		if room < -way.y:
			var flat := (way * Vector3(1.0, 0.0, 1.0) + upright.z * 0.05).normalized()
			way = flat * sqrt(1.0 - room * room) + Vector3.DOWN * room
		ts.append(lerpf(e[0], d[0], low))
		ps.append(at)
		qs.append(Basis.looking_at(way, upright * (e[3] as Vector3).lerp(d[3], low)).get_rotation_quaternion())
	var over := _across_at()
	ts.append(BEHIND)
	ps.append(over * _grip_at)
	qs.append(over.basis.orthonormalized().get_rotation_quaternion())
	var t := clampf(_draw_of(), 0.0, BEHIND)
	var b := Basis(GunHold._way_turn(ts, qs, t))
	return Transform3D(b, GunHold._way_at(ts, ps, t) - b * _grip_at)


## For GunHold: his right hand while it is still on his own gun (or on it
## again), on its way to his side; `as_clip` is where his clip has it.
func hand_with_own(by: GunHold, facing: Basis, as_clip: Array) -> Array:
	if not _in_hand.has("r"):
		return as_clip
	var h := _gun.transform * (_in_hand.r as Transform3D)
	var hb := h.basis.orthonormalized()
	var k := (global_transform.affine_inverse() * _sk.global_transform).basis.get_scale().x
	var there := (facing * Vector3(-0.45, 0.10, -0.88)).normalized()
	return [h.origin + hb * ((by._fist_at.r as Vector3) * k), (hb * (by._hand_m.r as Basis)).get_rotation_quaternion(), (as_clip[2] as Vector3).slerp(there, TrooperRig.ease(tube.draw, 0.0, 0.14))]


## ... and his left one on the strap across his chest.
func hand_on_strap(by: GunHold) -> Array:
	var c := chest()
	return [c.origin + c.basis * (by._mid + Vector3(-0.035, -0.18, 0.205) * size()),
			(c.basis * GunHold._lies({"fingers": Vector3(-0.62, 0.62, 0.30), "palm": Vector3(-0.35, -0.10, -0.93), "side": "l"}, "l")).get_rotation_quaternion(), c.basis * Vector3(0.75, -0.65, 0.0)]


## The strap across his chest: from the butt of it round behind him, over his
## left shoulder, down his front to his right hip and on to its front end.
func _cross_strap(to_rig: Transform3D) -> void:
	if not _gun.visible:
		for bit in _sling:
			bit.visible = false
		return
	var c := chest()
	var k := size()
	var o := c.origin + c.basis * _between_shoulders()
	var on: Array = SLUNG_BY.get(gun, SLUNG_BY[""])
	var butt := _gun.transform * ((on[0] as Vector3) * k)
	var front := _gun.transform * ((on[1] as Vector3) * k)
	var by := [butt]
	# (Down at his side it goes round his back, not through it; across his back
	# it is all there is of it.)
	var side := 1.0 - TrooperRig.ease(_draw_of(), 0.57, BEHIND)
	var first := o + c.basis * ((CROSS[0] as Vector3) * k)
	for i in ROUND.size():
		by.append(butt.lerp(first, (i + 1.0) / (ROUND.size() + 1.0)).lerp(o + c.basis * ((ROUND[i] as Vector3) * k), side))
	for p in CROSS:
		by.append(o + c.basis * ((p as Vector3) * k))
	if not _tube_out():
		# (and round his hip to where that is behind him)
		# (straight on, as high there as the ring it runs to: it's pulled tight)
		var ends: float = clampf((c.basis.inverse() * (front - o)).y / k, -0.42, -0.30)
		for p: Vector3 in HIP:
			by.append((o + c.basis * (Vector3(p.x, lerpf((CROSS[-1] as Vector3).y, ends, p.y), p.z) * k)).lerp(front, side))
	by.append(front)
	_strap(by, o + Vector3(0, -0.2, 0) * k, TrooperRig.ease(_draw_of(), 0.0, 0.09))


const SLUNG_BY := {"": [Vector3(0.0, 0.045, 0.205), Vector3(0.0, 0.022, -0.34)], "dc15a": [Vector3(0.0, 0.04, 0.35), Vector3(0.0, 0.0, -0.41)], "z6": [Vector3(0.0, 0.05, 0.40), Vector3(0.0, 0.12, -0.12)]}      # its two rings
const ROUND := [Vector3(-0.14, -0.17, -0.095), Vector3(-0.02, -0.065, -0.147)]
const CROSS := [Vector3(0.095, 0.041, -0.130), Vector3(0.098, 0.097, -0.043), Vector3(0.096, 0.095, 0.028), Vector3(0.079, 0.019, 0.104),
	Vector3(0.031, -0.09, 0.196), Vector3(-0.062, -0.21, 0.185), Vector3(-0.15, -0.32, 0.135)]

const HIP := [Vector3(-0.185, 0.45, 0.05), Vector3(-0.185, 0.85, -0.05)]     # (y: how far on it is, from the front of him to the ring)


## The strap over his shoulder, through these points (his own space).
## `round`: the middle of what it goes round, for it to lie flat on that;
## `wide`: how much of its width there is of it yet.
func _strap(by: Array, round = null, wide := 1.0) -> void:
	for i in range(by.size() - 1, _sling.size()):
		_sling[i].visible = false
	while _sling.size() < by.size() - 1:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.032, 0.006, 1.0)
		bit.mesh = box
		bit.material_override = Models.mat(Color(0.07, 0.07, 0.075), 0.0, 0.9)
		add_child(bit)
		_sling.append(bit)
	for i in by.size() - 1:
		var a: Vector3 = by[i]
		var b: Vector3 = by[i + 1]
		var way := b - a
		if way.length() < 0.0005:
			_sling[i].visible = false
			continue
		var up := Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.BACK
		if round != null:
			up = (a + b) * 0.5 - (round as Vector3)
		_sling[i].transform = Transform3D(Basis.looking_at(way, up) * Basis.from_scale(Vector3(maxf(wide, 0.01), 1, way.length() + 0.012)), (a + b) * 0.5)
		_sling[i].visible = wide > 0.02


## Where his rifle would be in his hands, as he's posed now (his own space),
## and where its grip is in the rifle's.
func gun_held() -> Transform3D:
	_hold_gun()
	return _gun.transform if _gun != null else Transform3D.IDENTITY


## The same once somebody else (CrewBody) has moved his back, his hips or his
## arms after his clip: it goes where his hands are now, and his other hand onto
## its barrel.
func gun_follow() -> void:
	_place_gun()
	if _gun == null or not _gun.visible or gun_rest != null or sidearm or _held_by_layer() or _one_handed():
		return
	_fore_hand((1.0 - _hang_w) * (1.0 - one_hand_w) * (1.0 - TrooperRig.ease(slung, 0.0, 0.4)))


## His chest has moved by `by` (his own space) since his rifle was put in his
## hands (ShipHands: he bends, or comes down for somebody): it goes along, and
## the strap it hangs by.
func gun_goes_with(by: Transform3D) -> void:
	if _gun == null or not armed or not _gun.visible or gun_rest != null or sidearm or _goes_back():
		return
	if _gun.transform.is_equal_approx(_gun_went):
		return                   # (nobody has put it back in between: it has gone already)
	_gun.transform = by * _gun.transform
	_gun_went = _gun.transform
	for bit in _sling:
		if bit.visible:
			bit.transform = by * bit.transform


var _gun_went := Transform3D.IDENTITY


func gun_grip() -> Vector3:
	return _grip_at


## How big he is next to a man of 1.8 m.
func size() -> float:
	return _height / 1.8


## Somewhere else instead (his own space), until he's next posed.
func gun_put(at: Transform3D) -> void:
	if _gun != null:
		_gun.transform = at


## A scene has his rifle for a while: `at` (his own space), every frame after
## he is posed. It goes over to that from how he had it, and back into his own
## hold once the scene stops calling, over HAND_OVER seconds, so that neither
## end shows as a jump. `at_once`: it came from somewhere else (off a rack),
## there is nothing to go over from.
func gun_lead(at: Transform3D, at_once := false) -> void:
	if _gun == null:
		return
	var n := Engine.get_process_frames()
	if at_once:
		_lead_left = 0.0
	elif _led_at < n - 1:
		_lead_off = _apart(_gun.transform, at)
		_lead_left = 1.0
	_led_at = n
	_gun_led = _apart_by(at, _lead_off, _lead_left) if _lead_left > 0.0 else at
	_hold_gun()
	_back_off = _apart(_gun_led, _gun.transform)
	_back_left = 1.0
	_gun.transform = _gun_led


const HAND_OVER := 0.3
var _led_at := -1                                  # the frame a scene last had his rifle in
var _gun_led := Transform3D.IDENTITY               # where it had it
var _lead_off := Transform3D.IDENTITY              # how far off his own hold was as the scene took it ...
var _lead_left := 0.0                              # ... and how much of that is left, 1 to 0
var _back_off := Transform3D.IDENTITY              # the same on the way back
var _back_left := 0.0


## How `a` differs from `b`: how it is turned, and where its grip is.
func _apart(a: Transform3D, b: Transform3D) -> Transform3D:
	return Transform3D(a.basis.orthonormalized() * b.basis.orthonormalized().inverse(), a * _grip_at - b * _grip_at)


func _apart_by(b: Transform3D, off: Transform3D, left_over: float) -> Transform3D:
	var w := TrooperRig.ease(left_over)
	var turned := Basis(Quaternion.IDENTITY.slerp(off.basis.get_rotation_quaternion(), w)) * b.basis
	return Transform3D(turned, b * _grip_at + off.origin * w - turned * _grip_at)


## The middle of a closed hand, in his own space.
func fist(s: String) -> Vector3:
	return _fist(s, global_transform.affine_inverse() * _sk.global_transform)


## His chest, in his own space: where it is, and how it's turned from the
## way it stands at rest.
func chest() -> Transform3D:
	return _turned("chest")


## ... and his hips.
func hips() -> Transform3D:
	return _turned("pelvis")


func _turned(bone: String) -> Transform3D:
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var i: int = _bone[bone]
	var now := _sk.get_bone_global_pose(i)
	var turned := (to_rig.basis * now.basis).orthonormalized() * (to_rig.basis * _sk.get_bone_global_rest(i).basis).orthonormalized().inverse()
	return Transform3D(turned, to_rig * now.origin)


## Is it GunHold that has his gun and his arms (he plays clips), or the old
## ways here (a rifle; a rider posed bone by bone)?
## (And a rider with something no rider's pose knows how to hold.)
func _held_by_layer() -> bool:
	if hold == null or gun_rest != null:
		return false
	if _player != null and pose == "":
		return true
	if not pose in ["strap", "act"]:
		return false
	# (a scene that has put it somewhere itself, or out of sight)
	return hold.guns.size() > 1 or gun == "dc17" or pose == "strap" or not (act.get("gun_hide", false) or gun == "dc15a" and act.has("g_fist"))


var _layer: GunHold.Layer

func _add_layer() -> void:
	if body == null and _layer == null:
		_layer = GunHold.Layer.new()
		_layer.rig = self
		_sk.add_child(_layer)


## GunHold.Layer calls this once his clip, or his pose, has run.
func weapon_layer(sk: Skeleton3D, dt: float) -> void:
	if _gun == null or _dying:
		return
	if in_hands() != null:
		in_hands().back(sk, dt)
	if tube_done() != null:
		tube_done().back(sk, dt)
	_weapons(dt, 0.0, Vector3.BACK)


## The way a long gun hangs from a fist at `fist` (his own space) without its
## muzzle in the deck.
func off_deck(way: Vector3, fist: Vector3) -> Vector3:
	var long := absf((Guns.LIST[gun].muzzle as Vector3).z - (Guns.LIST[gun].grip as Vector3).z) * size() if gun != "" else 0.47 * size()
	var room := clampf((fist.y - 0.05) / long, 0.1, 1.0)
	if way.y >= -room:
		return way
	var flat := Vector3(way.x, 0.0, way.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.BACK
	return flat * sqrt(1.0 - room * room) + Vector3.DOWN * room


## The barrels of his Z-6 start to turn, and keep it up for so long.
func wind_up(seconds: float) -> void:
	if hold != null:
		for g in hold.guns:
			g.hot = seconds


## What is in his hands and held by a GunHold just now: the launcher off his
## back before his own gun. Null: a rifle, held by the rifle's clips.
func in_hands() -> GunHold:
	if _tube_out():
		return tube
	return hold if _held_by_layer() else null


## How long until the launcher is back in its clamp and his own gun is in his
## hands (seconds; 0: it is). Or his pistol out of its holster.
func stowing() -> float:
	var out := hold.drawing() if hold != null and Guns.LIST[hold.what].get("small", false) else 0.0
	return maxf(out, _stow_time() if tube != null and not tube_up else 0.0)


## The launcher, just back in its clamp, while his back still straightens.
func tube_done() -> GunHold:
	return tube if tube != null and not _tube_out() and tube.leaning() else null


var muzzle_up := false            ## Fighter: there is an edge in the way of a long barrel just now
var muzzle_high := false          ## ... and he swings it right round over that (a Z-6: "past" in Guns.HOLDS)

## For GunHold: which of its holds he is in, by what he is doing.
func gun_stance(what: String, w: float) -> String:
	# (Two pistols go straight up beside his head as he lets them down again.)
	if w > 0.02 and body != null and body.aim_at == null and Guns.LIST[what].get("two", false):
		w = 0.0
	if carry != "" and w < 0.02 and (Guns.HOLDS[what] as Dictionary).has(carry):
		return carry
	if muzzle_up and (Guns.HOLDS[what] as Dictionary).has("over"):
		return "past" if muzzle_high and (Guns.HOLDS[what] as Dictionary).has("past") else "over"
	if _player == null:
		return "stand" if (Guns.HOLDS[what] as Dictionary).has("stand") else "rest"
	var s := Guns.stance_of(String(_player.current_animation) if _player.current_animation != "" else _drive)
	if w > 0.02:
		return "aim_low" if s == "low" and (Guns.HOLDS[what] as Dictionary).has("aim_low") else "aim"
	return "low_r" if s == "low" and turned < 0.0 and (Guns.HOLDS[what] as Dictionary).has("low_r") else s


## ... which hand he has it in (the other one while he throws something)...
func gun_side() -> String:
	return _gun_side


## ... whether somebody has put that hand to work...
func hand_busy(s: String) -> bool:
	return body != null and body.hands.has(s) and float(body.hands[s][1]) > 0.01


## ... and which of his arms are free for it (a gesture wants them itself).
func gun_hands(what: String) -> Dictionary:
	if _dying or carry == "away" or gun_away and what == gun:
		return {"l": 0.0, "r": 0.0}
	if carry == "one":
		return {"l": 0.0, "r": 1.0 if (Guns.HOLDS[what] as Dictionary).has("one") else 0.0}
	if carry != "":
		return {"l": 0.0 if carry in ["stand", "trail"] or one_hand_w > 0.3 or hand_busy("l") else 1.0, "r": 1.0}
	if _player == null:
		return {"l": 0.0, "r": 0.0 if gun in ["twin", "dc17"] else 1.0}
	var c := String(_player.current_animation)
	var busy: bool = c.get_slice("/", 0) in ["gest", "hurt", "melee", "act", "walk", "rescue", "life", "stride", "board", "shuttle", "title"] and not BOTH_HANDS.has(c)
	# (A man with two pistols has both of them up through these.)
	if c in UP_THROUGH and Guns.LIST[what].get("two", false):
		return {"l": 0.0 if hand_busy("l") else 1.0, "r": 0.0 if hand_busy("r") else 1.0}
	if busy and slung <= 0.4 and Guns.LIST[what].get("strapped", false):
		# (A Z-6 can't hang from one fist: he keeps hold of it through whatever
		# his arms aren't needed for, and through a wave with his right hand.)
		if c.get_slice("/", 0) in ["hurt", "melee", "walk"] or c in KEEPS_HOLD:
			return {"l": 0.0 if hand_busy("l") else 1.0, "r": 1.0}
		if c.get_slice("/", 0) in ["gest", "act", "life"]:
			return {"l": 0.0, "r": 0.0 if hand_busy("r") else 1.0}
	if busy or c == "fight/throw" or slung > 0.4 or _dying:
		return {"l": 0.0, "r": 0.0}
	# (Changing his power pack, his left hand does what the clip says.)
	return {"l": 0.0 if one_hand_w > 0.3 or hand_busy("l") or c.begins_with("rescue/reload") else 1.0, "r": 0.0 if hand_busy("r") else 1.0}


# ---------------------------------------------------------------- the launcher on his back

const TUBE_OUT := 2.25            # seconds from his back onto his shoulder
const TUBE_IN := 2.1             # ... and back again (less haste once it hangs, and his own gun is in his hand)
var tube: GunHold                 ## the RPS-6 off his back, once he has had it in his hands
var tube_up := false
var tube_away := false            ## it isn't on him at all yet (it hangs on a wall)
var tube_alone := false           ## his own gun isn't on him meanwhile: it hangs on that wall too
var tube_quick := 1.0             ## how much faster than that he does it
var _tube_back: Node3D            # the one that hangs there

## Has he an RPS-6 on his back?
func has_tube() -> bool:
	return outfit.contains("back=rocket") and _player != null and _bone.has("chest")


## Off his back and onto his shoulder, his own gun on its sling meanwhile; or
## back again. Returns how long that takes.
var _tube_waits := false          # it is wanted, and his rifle isn't back yet

func shoulder_tube(on: bool) -> float:
	if not has_tube() or _dying:
		return 0.0
	if tube == null:
		_make_tube()
		if tube == null:
			return 0.0
	_tube_waits = on and across > 0.0
	if _tube_waits:
		# (his rifle is on its way back to his hands: that first)
		on_back = false
		return across * BACK_OUT + TUBE_OUT * (1.0 - tube.draw)
	tube_up = on
	if on:
		tube.ends = 1.0
		tube_alone = false
	if body != null:
		body.aim_rate = 1.0 / float(Guns.LIST[tube.what if on else gun].get("raise", 0.17)) if on or gun != "" else 6.0
	return TUBE_OUT * (1.0 - tube.draw) if on else _stow_time()


## It is heavy: he is slowest where he has it farthest out from him, and that arm
## goes round under it. (It takes him as long all in all.)
static func _tube_pace(draw: float) -> float:
	return 1.05 * (1.0 - 0.35 * exp(-pow((draw - 0.5) / 0.06, 2.0)))


## Off a wall he has it home on his back a little sooner, and that hand has as
## much longer to get to the gun that still hangs there.
static func _tube_haste(draw: float) -> float:
	return lerpf(0.88, lerpf(1.20, 1.0, TrooperRig.ease(draw, 0.44, 0.52)), TrooperRig.ease(draw, 0.24, 0.32))


func _stow_time() -> float:
	return TUBE_IN / tube_quick * (tube.draw + (0.0 if tube_alone else 0.4 * minf(tube.draw, GunHold.LETS_GO)))


## Onto his back from in front of him, where he has just taken it off a wall:
## round his right side, never up to his shoulder first. His own gun is still
## to come, so nothing hangs on its sling.
func sling_tube() -> void:
	if tube == null or not tube_up or _dying:
		return
	tube.ends = GunHold.IN_FRONT
	tube.draw = GunHold.IN_FRONT
	tube_up = false
	tube_alone = true


## A scene where he hasn't got it yet: it is on a wall, and he'll take it from
## there (CineMoves.take).
func tube_on_wall() -> void:
	if not has_tube():
		return
	if tube == null:
		_make_tube()
	if tube != null:
		tube.draw = 1.0
		tube_up = true
		tube_away = true
		tube_alone = true


func _tube_out() -> bool:
	return tube != null and (tube_up or tube.draw > 0.0)


## Whose paint is on it.
func tube_paint() -> String:
	var back := _model.find_child("rps6_launcher", true, false)
	if back is MeshInstance3D:
		var mat := (back as MeshInstance3D).get_active_material(0)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
			return (mat as BaseMaterial3D).albedo_texture.resource_path.get_file().get_basename()
	return ""


func _make_tube() -> void:
	_tube_back = _model.find_child("rps6_launcher", true, false)
	var model := Guns.model("rps6", tube_paint())
	if model == null:
		return
	model.scale = Vector3.ONE * (_height / 1.8)
	model.visible = false
	add_child(model)
	tube = GunHold.new(self, "rps6")
	var g := GunHold.Held.new()
	g.node = model
	g.grip = Guns.LIST.rps6.grip
	tube.guns.append(g)
	tube.draw = 0.0
	tube.from_back = _tube_hangs
	tube.setup()
	_add_layer()


## Where the launcher in his hands would be if it hung on his back (his own
## space, turned as Guns has it: barrel along -Z).
func _tube_hangs() -> Transform3D:
	var i: int = _bone.chest
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var x := to_rig * _sk.get_bone_global_pose(i) * _sk.get_bone_global_rest(i).affine_inverse() * TUBE_AT
	return Transform3D((x.basis * Basis(Vector3.UP, PI)).orthonormalized(), x.origin)


## (tools/bake_rps6.gd: from the launcher's own space to the skeleton's.)
const TUBE_AT := Transform3D(Vector3(0.000098730, 0.009902681, -0.001388224), Vector3(0.009974806, 0.0, 0.000709404),
	Vector3(0.000702500, -0.001391730, -0.009877732), Vector3(-0.001236991, 0.001253015, 0.009344704))


## For his BodyLayer: where his weapon's grip is and which way this clip
## points it, in his own space.
func barrel(to_rig: Transform3D) -> Array:
	if in_hands() != null:
		return in_hands().sights()
	var g := _gun_side
	var o := "l" if g == "r" else "r"
	if not _bone.has(g + "_hand") or not _bone.has(o + "_hand"):
		return [Vector3(0, 1.4, 0), Vector3(0, 0, 1)]
	var grip := _fist(g, to_rig)
	var way := grip - _bone_at(_bone[g + "_hand"], to_rig) if sidearm else _fist(o, to_rig) - grip
	return [grip, way.normalized() if way.length() > 0.02 else Vector3(0, 0, 1)]


## For his BodyLayer, last of all: the weapon goes in his hands. Aiming (w up
## to 1) its barrel lies exactly along `aim`, with the kick of the shot; and
## whenever he has both hands for it his other hand is on the fore-end, not
## beside it.
func hold_weapon(layer: BodyLayer, w: float, aim: Vector3) -> void:
	if _gun == null or _dying:
		return
	_weapons(layer.dt, w, aim)


func _weapons(dt: float, w: float, aim: Vector3) -> void:
	if _tube_out():
		# His own gun goes on its sling first, and comes off it last.
		tube.draw = move_toward(tube.draw, 1.0 if tube_up else 0.0, dt * tube_quick * _tube_pace(tube.draw) * (_tube_haste(tube.draw) if tube_alone else 1.0) / (TUBE_OUT if tube_up else TUBE_IN if tube_alone or tube.draw > GunHold.LETS_GO else TUBE_IN * 1.4))
		slung = clampf(tube.draw / 0.24, 0.0, 1.0) if not tube_alone else 0.0
		if _tube_back != null:
			_tube_back.visible = tube.draw <= GunHold.LEAVES - 0.02
		if hold != null and _held_by_layer():
			hold.step(_sk, dt, 0.0, aim)
			_let_go_of(global_transform.affine_inverse() * _sk.global_transform)
		elif body != null:
			_hold_rifle(0.0, aim)
		else:
			_place_gun()
		if tube_alone:
			_hung = false
		else:
			_on_sling(dt)
		tube.step(_sk, dt, w, aim)
		return
	if tube != null and tube.looking():
		tube.look_up(_sk, dt)
	if (on_back or across > 0.0) and can_sling():
		# (where it goes from there: BackLayer)
		if hold != null and _held_by_layer():
			hold.step(_sk, dt, 0.0, aim)
			_let_go_of(global_transform.affine_inverse() * _sk.global_transform)
		elif body != null:
			_hold_rifle(0.0, aim)
		else:
			_place_gun()
		return
	if _held_by_layer():
		hold.step(_sk, dt, w, aim)
		return
	if body == null:
		_place_gun()
		return
	_hold_rifle(w, aim)


func _hold_rifle(w: float, aim: Vector3) -> void:
	_place_gun()
	if gun_rest != null or not _gun.visible or slung > 0.4:
		return
	if _passing > 0.0:
		_passing = maxf(0.0, _passing - get_process_delta_time() * 5.0)
		_gun.transform = _gun.transform.interpolate_with(_passed, TrooperRig.ease(_passing))
	if _gun_side != "r":
		return
	var k := body.kicked()
	if w > 0.001 or k > 0.004:
		var t := _gun.transform
		var grip := t * _grip_at
		var b := t.basis.orthonormalized()
		var up := Vector3.UP - aim * aim.y
		if up.length() > 0.05:
			b = Basis(b.get_rotation_quaternion().slerp(Basis.looking_at(aim, up).get_rotation_quaternion(), w))
		b = Basis(b.x.normalized(), deg_to_rad((9.0 if sidearm else 4.0) * k)) * b
		_gun.transform = Transform3D(b.scaled_local(t.basis.get_scale()), grip - b * (_grip_at) + b.z * 0.045 * k)
	if sidearm or _hang_w >= 1.0 or one_hand_w > 0.5 or not armed:
		return
	_fore_hand((1.0 - _hang_w) * (1.0 - one_hand_w) * (1.0 - TrooperRig.ease(slung, 0.0, 0.4)))


## His other hand closes round it in front of the trigger, wherever his clip
## has that hand.
var _fore_near := 1.0
var _fore_when := -9

func _fore_hand(w: float) -> void:
	var o := "l" if _gun_side == "r" else "r"
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var fist := _fist(o, to_rig)
	var g := _gun.transform
	var grip2 := g * _grip_at
	var ahead := -g.basis.z.normalized()
	var along := clampf((fist - grip2).dot(ahead), float(_fore_at[0]), float(_fore_at[1]))
	var want := grip2 + ahead * along + g.basis.y.normalized() * (_grip_rise - 0.03)
	# (Too far off, and he leaves it. Near enough again, his hand goes there, it isn't there.)
	var shift := want - fist
	var near := 0.0 if shift.length() > 0.45 else 1.0
	var now := Engine.get_process_frames()
	if now - _fore_when > 2:
		_fore_near = near
	elif now != _fore_when:
		_fore_near = move_toward(_fore_near, near, get_process_delta_time() * 5.0)
	_fore_when = now
	shift *= w * TrooperRig.ease(_fore_near)
	if shift.length() < 0.004:
		return
	var hand := to_rig * _sk.get_bone_global_pose(_bone[o + "_hand"]).origin
	BodyLayer.arm_to(_sk, _bone[o + "_upper"], _bone[o + "_fore"], _bone[o + "_hand"], to_rig.affine_inverse() * (hand + shift))


## Where his weapon's muzzle is, in world space.
func muzzle() -> Vector3:
	if _gun == null or not _gun.visible:
		return bone_pos("r_hand")
	if _muzzle_z == 0.0:
		for mi in _gun.find_children("*", "MeshInstance3D", true, false):
			var x := (mi as Node3D).transform
			var p := mi.get_parent()
			while p != null and p != _gun:
				x = (p as Node3D).transform * x
				p = p.get_parent()
			_muzzle_z = minf(_muzzle_z, (x * (mi as MeshInstance3D).get_aabb()).position.z)
	var made := in_hands()
	if made != null and not made.guns.is_empty():
		var g: GunHold.Held = made.guns[maxi(0, _shots - 1) % made.guns.size()]
		return g.node.global_transform * (Guns.LIST[made.what].muzzle as Vector3)
	return _gun.global_transform * Vector3(0.0, _grip_at.y + _grip_rise, _muzzle_z)


## The gun's up, square to its barrel: the gun hand's knuckles mixed with
## straight up by `hand` (0 upright, 1 all the hand's).
static func _roll_up(barrel: Vector3, knuckles: Vector3, hand: float) -> Vector3:
	var upright := Vector3.UP - barrel * Vector3.UP.dot(barrel)
	var want := upright.normalized()
	var k := knuckles - barrel * knuckles.dot(barrel)
	if k.length() > 0.004 and hand > 0.0:
		want = want.lerp(k.normalized(), hand).normalized()
	if want.length() < 0.1:
		want = Vector3.FORWARD.cross(barrel).normalized() if absf(barrel.y) < 0.99 else Vector3.BACK
	return want


# ---------------------------------------------------------------- no model

func _animate_stand_in() -> void:
	Figure.animate(_model, _t, _w.run + _w.walk * 0.6, _w.aim, _recoil)
