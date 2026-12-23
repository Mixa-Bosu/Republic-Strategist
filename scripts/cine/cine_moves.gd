class_name CineMoves
extends RefCounted
## What goes with the shuttle scenes' own clips (assets/anims/shuttle.res,
## made by tools/bake_moves.gd): where the helmet is while he puts it on, when
## a hand is on something. The clips carry that in their metas; this reads it.
## ("walk_to_run" and "run_to_knee" go somewhere: CineSteps.root_at.)
##
## Call these every frame after his AnimationPlayer has run (a node with a
## later process_priority, as CineLaat.DoorSeat does it): he places his rifle
## himself as he is posed, and this has the last word on it.


## What a clip says about itself: note("helmet_on", "on") = 1.42 seconds.
## (Out of another library: "title/guard".)
static func note(clip: String, what: String, otherwise: Variant = null) -> Variant:
	var lib := TrooperRig.anim_lib(_path(clip).get_slice("/", 0))
	clip = clip.get_slice("/", clip.get_slice_count("/") - 1)
	if lib == null or not lib.has_animation(clip):
		return otherwise
	var it := lib.get_animation(clip)
	return it.get_meta(what) if it.has_meta(what) else otherwise


static func _path(clip: String) -> String:
	return clip if clip.contains("/") else "shuttle/" + clip


## A line of places a clip carries, one every 1/30 s, at `t` (his own space,
## for a man 1.8 m tall).
static func _along(line: Array, t: float) -> Transform3D:
	var x := clampf(t * 30.0, 0.0, float(line.size() - 1))
	var i := int(x)
	return (line[i] as Transform3D).interpolate_with(line[mini(i + 1, line.size() - 1)], x - float(i))


## How far into `clip` he really is: his own player says it, whatever clock the
## scene runs on, so that what he holds can't get ahead of his hands or lag
## behind them. (Casper on the first film: "The syncing on putting the helmets
## on and grabbing the rifles is a bit out".) `t` only counts once he has gone
## on to another clip.
static func _now(rig: TrooperRig, clip: String, t: float) -> float:
	return rig.clip_time() if rig.playing() == _path(clip) else t


## The middle of a clone's helmet from his head bone, as he stands at rest
## (HAT in tools/bake_moves.gd: where the clip sets it down).
const HAT := Vector3(0.0, 0.09, 0.006)

## His loose helmet (rig.take_off("helmet")) in "shuttle/helmet_on": in his
## hands, then on his head. The helmet he wears is off meanwhile
## (rig.wear(false)); it can go back on once this has returned true, and the
## loose one can go.
static func helmet(rig: TrooperRig, hat: Node3D, t := 0.0) -> bool:
	var line = note("helmet_on", "helmet")
	if line == null or hat == null:
		return true
	t = _now(rig, "helmet_on", t)
	var held := _along(line, t)
	held.origin *= rig.size()
	# (It sits a little differently on its middle than the plain one the clip
	# was made with: a visor, an antenna.)
	var head := rig.bone_moved("head").affine_inverse() * rig.bone_pos("head")
	var off: Vector3 = (hat.get_meta("off") as Vector3) - head - HAT * rig.size()
	hat.global_transform = rig.global_transform * held * Transform3D(Basis.IDENTITY, off)
	# His face is too big to go into it: it draws in as the helmet comes down
	# over it. The worn one takes over just before it's home.
	var on := t >= float(note("helmet_on", "on")) - 0.05
	var above := (rig.global_transform.affine_inverse() * hat.global_transform.origin - rig.global_transform.affine_inverse() * rig.worn_at(hat, "helmet").origin).length() / rig.size()
	rig.head_size(1.0 if on else lerpf(0.78, 1.0, smoothstep(0.05, 0.17, above)))
	return on


## The middle of his closed right hand from the grip in it (the rifle's right,
## top, back).
const FIST := Vector3(0.007, -0.011, -0.019)

## His rifle in a clip that says where it lies ("rack_grab", "check_rifle",
## "check_walk"). In rack_grab it isn't his before its "grab": the one on the
## rack is shown till then (true: it's in his hand). From there on it goes
## where his right hand is. From one of these clips to another, or to any other
## of his, it goes over smoothly by itself (TrooperRig.gun_lead).
## leaves, over: from when, and over how long, it goes back to how he holds it
## himself, if that isn't as the clip has it (the title's hologram, where he
## goes back to standing before the clip is out).
static func rifle(rig: TrooperRig, clip: String, t := 0.0, leaves := -1.0, over := 0.3) -> bool:
	t = _now(rig, clip, t)
	var his := t >= float(note(clip, "grab", 0.0))
	var came := rig.gun_away and his
	rig.gun_away = not his
	var line = note(clip, "gun")
	if line == null or not his:
		return his
	var own := rig.gun_held()
	var free := leaves if leaves >= 0.0 else float(note(clip, "free", 0.0))
	var at := _along(line, t)
	var held := at_grip(rig, at)
	held.origin += rig.fist("r") - (at.origin + at.basis * FIST) * rig.size()
	rig.gun_lead(held.interpolate_with(own, TrooperRig.ease(t, free, free + over)), came)
	return his


## A rifle whose grip is at `x` (his own space, for a man of 1.8 m).
static func at_grip(rig: TrooperRig, x: Transform3D) -> Transform3D:
	return Transform3D(x.basis, x.origin * rig.size() - x.basis * rig.gun_grip())
