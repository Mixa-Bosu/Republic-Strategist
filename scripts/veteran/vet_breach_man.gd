class_name VetBreachMan
extends VetFieldsMan
## One of the two as they leave the flat with rifles. At the wall by the door
## he has his up close before him, its muzzle at the ceiling and out of the
## way of the door; as he goes it comes down into his shoulder, and he walks
## with it there as the men do who come off the shuttle (CineShuttle): his
## chest, his muzzle and his eyes go round together, and he watches what it
## points at. His boots are VetFieldsMan's.
##
##   m.go([places], yaw)      he walks there (rifle up)
##   m.ready = 1              rifle up close, muzzle high (0: as his clips have it)
##   m.aims(40)               his rifle and his eyes go that far round to his left (degrees)
##   m.looks(-30, 12)         only his head, round and down
##   m.nod()                  that's a yes
##   m.free_hand(true)        his left hand is wanted: his right has the rifle

const STANDS := "loco/idle"
const AIMING := "loco/idle_aiming"
const GOES := "breach/walk"
const MADE_FOR := 1.65        # metres a second his boots cover in that clip
const LANDS := 0.29           # and how far into it his left one comes down
const EASY := 1.2             # what VetFieldsMan takes a walk it doesn't know for

## Rifle up close: where its grip is from the middle of his chest (x his left,
## y up, z ahead), and which way it points.
const HIGH_AT := Vector3(-0.105, -0.10, 0.245)
const HIGH_WAY := Vector3(0.16, 0.86, 0.48)
const FORE := 0.30            # from the grip to where his left hand has it
const ONE_WAY := Vector3(0.05, 0.90, 0.44)

var ready := 0.0
var eye := 0.0                # 0 to 1: his rifle up to his eye
var clock := 0.0
var _ready_is := 0.0
var _ready_v := 0.0
var _eye_is := 0.0
var _eye_v := 0.0
var _aim := 0.0
var _aim_is := 0.0
var _aim_v := 0.0
var _head := Vector2.ZERO
var _head_is := Vector2.ZERO
var _head_v := Vector2.ZERO
var _nods := -9.0
var _one := 0.0
var _one_to := 0.0
var _drift := 0.0
var _fore := []               # where his left hand has it (point, fingers, palm, elbow, grip)


func _init(r: TrooperRig, ground := Callable()) -> void:
	super(r, ground)
	r.both_hands = true
	gait = "breach"
	pace = 1.45
	stand = STANDS
	step_db = -9.0
	careful = true
	_drift = randf() * 20.0
	_make_walk()
	over = _carries


## The battle's walk with a rifle in the shoulder, with his left boot coming
## down at 0 and as fast as VetFieldsMan takes a strange walk to be.
func _make_walk() -> void:
	if rig._player == null or rig._player.has_animation(GOES) or not rig._player.has_animation("loco/walk_forward"):
		return
	var a := rig._player.get_animation("loco/walk_forward")
	var k := MADE_FOR / EASY
	var b := a.duplicate(true) as Animation
	b.length = a.length * k
	var n := maxi(8, roundi(b.length * 30.0))
	for i in a.get_track_count():
		while b.track_get_key_count(i) > 0:
			b.track_remove_key(i, 0)
		for j in n + 1:
			var t := b.length * j / n
			var from := fposmod(t / k + LANDS * a.length, a.length)
			match a.track_get_type(i):
				Animation.TYPE_ROTATION_3D: b.rotation_track_insert_key(i, t, a.rotation_track_interpolate(i, from))
				Animation.TYPE_POSITION_3D: b.position_track_insert_key(i, t, a.position_track_interpolate(i, from))
				Animation.TYPE_SCALE_3D: b.scale_track_insert_key(i, t, a.scale_track_interpolate(i, from))
	b.loop_mode = Animation.LOOP_LINEAR
	var lib := AnimationLibrary.new()
	lib.add_animation("walk", b)
	rig._player.add_animation_library("breach", lib)


func play(clip: String, blend := 0.5, from := -1.0, k := 1.0) -> void:
	super(GOES if clip == "walk/breach" else clip, blend, from, k)
	rig.anim = clip


func aims(round: float) -> void:
	_aim = round


func looks(round: float, down := 0.0) -> void:
	_head = Vector2(round, down)


func nod() -> void:
	_nods = clock


func free_hand(yes: bool) -> void:
	_one_to = 1.0 if yes else 0.0


## His left hand comes back to it from whatever it was at.
func takes_it(secs := 0.6) -> void:
	free_hand(false)
	hand("l", func(): return _fore, secs, Vector3(0.04, -0.12, 0.20))


func tick(delta: float) -> void:
	clock += delta
	var dt := minf(delta, 0.05)
	_ready_v += ((ready - _ready_is) * 49.0 - _ready_v * 14.0) * dt
	_ready_is += _ready_v * dt
	_eye_v += ((eye - _eye_is) * 36.0 - _eye_v * 12.0) * dt
	_eye_is += _eye_v * dt
	_aim_v += ((_aim - _aim_is) * 25.0 - _aim_v * 10.0) * dt
	_aim_is += _aim_v * dt
	_head_v += ((_head - _head_is) * 64.0 - _head_v * 16.0) * dt
	_head_is += _head_v * dt
	_one = move_toward(_one, _one_to, dt * 2.0)
	super(delta)


## After his clip has posed him.
func _carries(_delta: float) -> void:
	var t := clock + _drift
	# (nobody holds one dead still)
	var round := _aim_is + 1.6 * sin(t * 0.9) + 0.8 * sin(t * 1.7 + 1.0)
	var n := clock - _nods
	var down := 15.0 * sin(PI * clampf(n / 0.42, 0.0, 1.0)) if n < 0.42 else 0.0
	CineShuttle._prowls(rig, round + _head_is.x, down + _head_is.y + 0.6 * sin(t * 1.3), clampf(round / (round + _head_is.x), 0.0, 1.0) * 0.85 if absf(round + _head_is.x) > 0.5 else 0.0, _eye_is)
	_holds_high()


## Both hands up with it before his chest; or his right alone.
func _holds_high() -> void:
	var w := clampf(_ready_is, 0.0, 1.0)
	rig.one_hand_w = 0.0
	if w <= 0.002 or rig.gun != "":
		return
	var b := rig.global_transform.basis.orthonormalized()
	var chest := (rig.bone_pos("l_upper") + rig.bone_pos("r_upper")) * 0.5
	var one := TrooperRig.ease(_one)
	var way := (b * HIGH_WAY.lerp(ONE_WAY, one)).normalized()
	var gun := Basis.looking_at(way, b * Vector3(0.1, 0.35, -0.9))
	var grip := chest + b * (HIGH_AT + Vector3(0, 0.004 * sin((clock + _drift) * 1.4), 0))
	rig.lay_hand("r", grip, gun * TrooperRig.GRIP_FINGERS, gun * Vector3(-1, 0, 0), Vector3(-0.75, -0.62, -0.2), 0.95, -1.0, w)
	var fore := grip + way * FORE + gun * Vector3(0, -0.02, 0)
	_fore = [fore, gun * Vector3(0.80, 0.0, -0.6), gun * Vector3(0.25, 0.97, 0), Vector3(0.75, -0.62, 0.1), 0.8]
	if one < 0.999:
		rig.lay_hand("l", fore, gun * Vector3(0.80, 0.0, -0.6), gun * Vector3(0.25, 0.97, 0), Vector3(0.75, -0.62, 0.1), 0.8, -1.0, w * (1.0 - one))
	rig.one_hand = b.inverse() * way
	rig.one_hand_w = w * one
	rig.regrip()
