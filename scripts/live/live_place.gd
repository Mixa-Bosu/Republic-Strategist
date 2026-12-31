class_name LivePlace
extends Node3D
## A place a scene can play in, in real time.
##
## It builds itself and hands over plain data. Whoever plays the scene (the
## scene player, the pilot's run, a test) reads that and never has to know how
## the place is made:
##
##   [place vet_lift red]     loads scripts/live/places/vet_lift.gd and calls
##                            build(["red"]) once
##   p.start                  the mark where you begin
##   p.marks["door"]          where a man stands and which way he looks
##   p.cams["corner"]         a camera of its own: {at, look, fov, room}
##   p.walls / boxes / circles / floor_at      for HubWalk, as they are
##   p.movers                                  circles that move (a town's own people)
##   [do gas on]              cue("gas", ["on"]): something the place does
##   [wait_cue gas]           holds the story until the place emits done("gas")
##
## Metres. y is up, the floor is y = 0 unless floor_at says otherwise. A mark
## looks along its own +z, as a TrooperRig does. You (HubWalk) look along -z,
## so use mark_yaw() to stand on one.

signal done(what: String)              # a cue has run its course, for [wait_cue]

var marks := {}                        # name -> Transform3D, in this node's space
var start := ""                        # the mark where you begin
var men := {}                          # id -> the figure standing here (TrooperRig, DroidRig ...)
var cams := {}                         # name -> {at, look: Vector3 or a man's id, fov, room: AABB, a list of them, or null}
var walls: Array = []                  # [Vector2 outward normal, float distance]
var boxes: Array = []                  # [Transform2D, Vector2 half size]
var circles: Array = []                # [Vector2 middle, float radius]
var movers: Array = []                 # the same, for people of its own who walk about: you bump into them, but nobody's way is planned anew for each step they take
var floor_at := Callable()             # floor height at (x, z), or empty: flat
var tread_at := Callable()             # the same for a boot, where the floor has edges floor_at makes a slope of (kerbs, steps), or empty: floor_at
var env: Environment                   # its sky, light and haze
var light: Node3D                      # its lamps, if whoever shows it wants them off
var on_air := []                       # ids of whoever is here as a hologram: they sound like a comlink
var sound := ""                        # what you hear of it (a loop of Sfx's), and how loud
var sound_db := -10.0
var stage: LiveStage                   # who shows it (null: nobody does, a test has it)
var you_low := false                   # you're down low ([sneak on], C)
var rim := 0.7                         # how much the men stand out of the dark (a light only they get), and its colour
var rim_col := Color("bcd0ff")


## Build it, once. args: the words after the place's name, for a place that can
## be in more than one state.
func build(_args: Array) -> void:
	pass


## Its own life: lamps that flicker, a sign, rain. The player calls it.
func tick(_delta: float) -> void:
	pass


## Is he on a seat or a bed of this place's, or on his way down or up?
## (Then your own eyes are where his head is: LiveStage._hold.)
func holds(_id: String) -> bool:
	return false


## Something of its own that a man can fire at, by name ([charge ID MARK at droid]).
func target(_name: String) -> Node3D:
	return null


## Where somebody who's sent to a mark (`at`) walks to: before a seat, not into it.
func up_to(_m: LiveMan, _called: String, at: Transform3D) -> Transform3D:
	return at


## What it has of its own in the top left corner of the screen (a goal), if anything.
func corner() -> Rect2:
	return Rect2()


## Something this place does when a scene says so. True if it knows the word.
func cue(_what: String, _args := []) -> bool:
	return false


## The same word, some time before it's said: right after the place is built,
## behind the black. What would hold the picture up is made here.
func get_ready(_what: String, _args: Array) -> void:
	pass


## A few small pictures of something from close by, that nobody sees: the first
## time a thing is drawn takes long, and this is when it may.
func warm(from: Vector3, to: Vector3, then := Callable()) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		if then.is_valid():
			then.call()
		return
	var v := SubViewport.new()
	v.size = Vector2i(96, 96)
	v.world_3d = get_world_3d()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Camera3D.new()
	c.fov = 60.0
	c.cull_mask = 0xFFFFF
	v.add_child(c)
	add_child(v)
	c.look_at_from_position(from, to)
	c.current = true
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	v.queue_free()
	if then.is_valid():
		then.call()


func mark(called: String, at: Vector3, yaw := 0.0) -> Transform3D:
	marks[called] = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	return marks[called]


## The heading HubWalk needs to look the way a mark looks.
func mark_yaw(called: String) -> float:
	var z: Vector3 = (marks[called] as Transform3D).basis.z
	return atan2(-z.x, -z.z)


## A fixed camera. look: a point, or a man's id to turn after him. room: the
## space it belongs to. The corner cameras cut to the one whose room the man
## they follow is in, as the old games did.
## (cams[NAME].thing = true: a close look at a thing. Whoever talks meanwhile
## does it along the bottom.)
func camera(called: String, at: Vector3, look: Variant, fov := 60.0, room: Variant = null) -> void:
	cams[called] = {"at": at, "look": look, "fov": fov, "room": room}


## Something solid for the walker: a box by its middle, its full size and how
## far it is turned.
func solid(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	boxes.append(HubWalk.box_from(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), size))


const BEATS := {"l": [0.37, 0.0], "r": [0.41, 5.3]}      # seconds a key, and where in it that hand starts

## A hand at work on a panel: where a man's palm is (CrewHands.on, but in the
## place's own space). `top`: the panel's face, y out of it and z towards him, its middle under his two hands. He
## presses a few keys, reads what it says with his fingers on them, goes on.
## `t`: how long he has been at it. Only on_key() of it, and he rests on the key he's on.
static func keys(top: Transform3D, side: String, t: float) -> Array:
	var way := -1.0 if side == "l" else 1.0
	var at := t / float(BEATS[side][0]) + float(BEATS[side][1])
	var i := floori(at)
	var spot := func(j: int) -> Vector3:
		# (every so often he stays on the key he's on)
		var h := hash([side, j / 9])
		var k := j if (j % 9) < 3 + h % 5 else (j / 9) * 9 + 3 + h % 5
		var r := hash([side, k])
		return Vector3(way * (0.115 + 0.045 * (r % 4)), 0.0, 0.05 * ((r / 7) % 3) - 0.045)
	var a: Vector3 = spot.call(i)
	var b: Vector3 = spot.call(i + 1)
	var u := at - i
	var on := a.lerp(b, smoothstep(0.3, 0.9, u))
	var up := 0.034 + (0.026 * sin(PI * smoothstep(0.15, 1.0, u)) if a != b else 0.0)
	var f := top.basis.orthonormalized()
	return [top.origin + f * (on + Vector3(0, up, 0.06)), f * Vector3(-0.16 * way, -0.30, -1.0).normalized(), f * Vector3(0, -1.0, 0.30).normalized(), 0.24]


## His finger goes down on the key it's on its way to, and stays there.
static func on_key(side: String, t: float, delta: float) -> float:
	var at := t / float(BEATS[side][0]) + float(BEATS[side][1])
	return minf(t + delta, (ceilf(at - 0.001) - 0.0005 - float(BEATS[side][1])) * float(BEATS[side][0]))


## The floor between two corners is this high (a ledge, a deck laid over the
## kit's own). Where two of them lie on each other the last one counts.
func level(a: Vector2, b: Vector2, y: float) -> void:
	_levels.append([Rect2(a, Vector2.ZERO).expand(b), y])
	floor_at = _level_at


var _levels: Array = []

func _level_at(p: Vector2) -> float:
	var y := 0.0
	for g in _levels:
		if (g[0] as Rect2).has_point(p):
			y = g[1]
	return y


func post(at: Vector3, r: float) -> void:
	circles.append([Vector2(at.x, at.z), r])


## A long wall between two points on the floor: a box as thick as `thick`.
func wall_between(a: Vector2, b: Vector2, thick := 0.3) -> void:
	var mid := (a + b) * 0.5
	var way := b - a
	boxes.append([Transform2D(way.angle(), mid), Vector2(way.length() * 0.5, thick * 0.5)])
