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
static func note(clip: String, what: String, otherwise: Variant = null) -> Variant:
	var lib := TrooperRig.anim_lib("shuttle")
	if lib == null or not lib.has_animation(clip):
		return otherwise
	return lib.get_animation(clip).get_meta(what, otherwise)


## A line of places a clip carries, one every 1/30 s, at `t` (his own space,
## for a man 1.8 m tall).
static func _along(line: Array, t: float) -> Transform3D:
	var x := clampf(t * 30.0, 0.0, float(line.size() - 1))
	var i := int(x)
	return (line[i] as Transform3D).interpolate_with(line[mini(i + 1, line.size() - 1)], x - float(i))


## His loose helmet (rig.take_off("helmet")), `t` seconds into
## "shuttle/helmet_on": in his hands, then on his head. The helmet he wears is
## off meanwhile (rig.wear(false)); it can go back on once this has returned
## true, and the loose one can go.
static func helmet(rig: TrooperRig, hat: Node3D, t: float) -> bool:
	var line = note("helmet_on", "helmet")
	if line == null or hat == null:
		return true
	var on := float(note("helmet_on", "on"))
	var worn := rig.worn_at(hat, "helmet")
	# (from the middle of it, which is what the clip moves)
	var mid := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5 * (hat.get_meta("size") as Vector3).y, 0.0))
	var held := _along(line, t)
	held.origin *= rig.height() / 1.8
	hat.global_transform = (rig.global_transform * held * mid.affine_inverse()).interpolate_with(worn, TrooperRig.ease(t, on - 0.3, on))
	# (his hair is a little big for it: the worn one takes over just before)
	return t >= on - 0.05


## His rifle, `t` seconds into a clip that says where it lies ("rack_grab",
## "check_rifle", "check_walk"). In rack_grab it isn't his before its "grab":
## the one on the rack is shown till then (true: it's in his hand).
static func rifle(rig: TrooperRig, clip: String, t: float) -> bool:
	var his := t >= float(note(clip, "grab", 0.0))
	rig.gun_away = not his
	var line = note(clip, "gun")
	if line == null or not his:
		return his
	var own := rig.gun_held()
	var free := float(note(clip, "free", 0.0))
	var at := _along(line, t)
	at = at_grip(rig, at)
	rig.gun_put(at.interpolate_with(own, TrooperRig.ease(t, free, free + 0.3)))
	return his


## A rifle whose grip is at `x` (his own space, for a man of 1.8 m).
static func at_grip(rig: TrooperRig, x: Transform3D) -> Transform3D:
	return Transform3D(x.basis, x.origin * rig.size() - x.basis * rig.gun_grip())
