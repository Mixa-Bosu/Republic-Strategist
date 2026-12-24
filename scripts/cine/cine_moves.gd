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
## goes back to standing before the clip is out). at_once: it is there as the
## scene opens, it does not go over to it from anywhere.
static func rifle(rig: TrooperRig, clip: String, t := 0.0, leaves := -1.0, over := 0.3, at_once := false) -> bool:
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
	rig.gun_lead(held.interpolate_with(own, TrooperRig.ease(t, free, free + over)), came or at_once)
	return his


## --- Off the wall, whatever he carries (v0.150) ---------------------------------

## The clip that takes his gun off a rack. (A carbine's is "shuttle/rack_grab".)
const GRABS := {"dc15a": "guns/grab_dc15a", "z6": "guns/grab_z6", "twin": "guns/grab_twin"}
const LEAVES := 0.52           ## how far into "rack_grab" a man can turn away (the others say it themselves)


## A man's own guns as they hang on a rack for him until he has them, and his
## moves there: a launcher first, then what goes in his hands.
class Rack extends RefCounted:
	var rig: TrooperRig
	var slot := Transform3D.IDENTITY   ## where he stands to it (his parent's space)
	var own: Array[Node3D] = []        ## his gun (two of them, if they are pistols)
	var tube: Node3D                   ## the launcher that goes on his back
	var grabs := []                    ## [[clip, how far into it he goes on], ...]

	func _init(of: TrooperRig, at: Transform3D) -> void:
		rig = of
		slot = at
		if rig.outfit.contains("back=rocket"):
			grabs.append([LAUNCHER, SLUNG])
		var clip := String(GRABS.get(rig.gun, "shuttle/rack_grab"))
		grabs.append([clip, float(CineMoves.note(clip, "leaves", LEAVES))])

	## Seconds until he can turn away from it.
	func takes() -> float:
		var t := 0.0
		for g in grabs:
			t += float(g[1])
		return t

	## The guns themselves (once he is in the tree).
	func hang(parent: Node3D) -> void:
		var clip := String(grabs[-1][0])
		for which in ["rack", "rack_l"]:
			var there = CineMoves.note(clip, which)
			if there == null:
				continue
			var g := TrooperRig.blaster_model(rig.size() * 1.8) if rig.gun == "" else Guns.model(rig.gun)
			if g == null:
				continue
			parent.add_child(g)
			g.transform = slot * (CineMoves.at_grip(rig, there) if rig.gun == "" else CineMoves._lying(rig, rig.gun, there))
			own.append(g)
			if rig.gun == "twin":      # (a pistol is on a rod up its barrel, its butt to him)
				var x := there as Transform3D
				_peg(parent, x * ((Guns.LIST.twin.muzzle as Vector3) - (Guns.LIST.twin.grip as Vector3) + Vector3(0.0, 0.0, 0.05)), 0.014, 0.014)
		if grabs.size() > 1:
			tube = Guns.model("rps6", rig.tube_paint())
			if tube != null:
				var there: Transform3D = CineMoves.note(LAUNCHER, "rack")
				parent.add_child(tube)
				tube.transform = slot * CineMoves._lying(rig, "rps6", there)
				for up in [-0.22, 0.30]:
					_peg(parent, there * Vector3(0.0, 0.082, -up), 0.13)      # (under its tube)
		rig.tube_on_wall()

	func _peg(parent: Node3D, at: Vector3, wide: float, high := 0.02) -> void:
		var it := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(wide, high, ShipDecks.RACK_OUT + 0.02 - at.z)
		it.mesh = box
		it.material_override = Models.mat(RoomDressing.TRIM, 0.65, 0.4)
		parent.add_child(it)
		it.transform = slot * Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, at.z + box.size.z * 0.5))

	## One frame of him there: `clip` is what he plays, `t` how far into it he is.
	func step(clip: String, t: float) -> void:
		if clip == LAUNCHER:
			var has := CineMoves.take(rig, clip, t, [tube])
			if tube != null:
				tube.visible = not has
			return
		var his := false
		if clip == String(grabs[-1][0]):
			his = CineMoves.take(rig, clip, t, own)
		else:
			rig.gun_away = true
		for g in own:
			g.visible = not his

	## He has been: everything is his.
	func done() -> void:
		rig.gun_away = false
		for g in own:
			g.visible = false
		if tube != null:
			tube.visible = false


const LAUNCHER := "guns/grab_rps6"
const SLUNG := 1.9             ## seconds until it is on his back and his hand is free for the next


## Where a gun is whose grip is at `x` (his own space, for a man of 1.8 m).
static func _lying(rig: TrooperRig, gun: String, x: Transform3D) -> Transform3D:
	return Transform3D(x.basis, (x.origin - x.basis * (Guns.LIST[gun].grip as Vector3)) * rig.size())


## How each gun is carried where a clip only knows a carbine (TrooperRig.carry).
## "run" over open ground, "close" where there are people and walls round him,
## "down" as he comes to his place, and "stand" at it, his other hand on a
## handle; "direct" as he waves the others in.
const CARRIES := {
	"z6": {"run": "run", "close": "port", "down": "trail", "stand": "stand", "direct": "stand"},
	"dc15a": {"run": "run", "close": "port", "down": "trail", "stand": "stand", "direct": "stand"},
}

static func carry(rig: TrooperRig, how: String) -> void:
	if rig.gun in ["twin", "dc17"]:
		rig.carry = "away"
	else:
		rig.carry = String((CARRIES.get(rig.gun, {}) as Dictionary).get(how, ""))


## A line of [[seconds, value], ...] (the clips' note "hands").
static func _line(line: Array, t: float) -> float:
	if t <= float(line[0][0]):
		return float(line[0][1])
	for i in line.size() - 1:
		if t < float(line[i + 1][0]):
			return lerpf(float(line[i][1]), float(line[i + 1][1]), TrooperRig.ease(t, float(line[i][0]), float(line[i + 1][0])))
	return float(line[-1][1])


## One frame of any of the grabs, `t` seconds into it. `hung`: what hangs
## there for it (he takes it from where that is, not from where the clip
## thinks). True once it is in his hands: whatever showed it on the rack can go.
static func take(rig: TrooperRig, clip: String, t: float, hung: Array) -> bool:
	if clip == "shuttle/rack_grab":
		rig.carry = ""
		return rifle(rig, "rack_grab", t)
	t = _now(rig, clip, t)
	var launcher := clip == LAUNCHER
	var hold := rig.tube if launcher else rig.hold
	var his := t >= float(note(clip, "grab"))
	if launcher:
		rig.tube_away = not his
		rig.gun_away = true
	else:
		rig.gun_away = not his
	if hold == null:
		return his
	if t < maxf(float(note(clip, "free")), float(note(clip, "free_l", 0.0))):
		var hands := {}
		var says: Dictionary = note(clip, "hands")
		for s in says:
			hands[s] = _line(says[s], t)
		for n in hold.guns.size():
			var which := "_l" if n == 1 else ""
			if t >= float(note(clip, "free" + which, note(clip, "free"))):
				continue
			var from := float(note(clip, "grab" + which, note(clip, "grab")))
			var at := _lying(rig, hold.what, _along(note(clip, "gun" + which), t))
			if n < hung.size() and hung[n] != null:
				var there := rig.global_transform.affine_inverse() * (hung[n] as Node3D).global_transform.orthonormalized()
				at = at.interpolate_with(there, 1.0 - TrooperRig.ease(t, from, from + 0.22))
			hold.lead(n, at, hands if hold.guns.size() == 1 else {hold.guns[n].side: hands[hold.guns[n].side]})
	# What goes on in his hands meanwhile.
	if note(clip, "spin") != null and t >= float(note(clip, "spin")) and not rig.has_meta("spun"):
		rig.set_meta("spun", true)
		hold.twirl(1, 0.38, float(note(clip, "spin_l", note(clip, "spin"))) - float(note(clip, "spin")))
	if launcher:
		if t >= float(note(clip, "sling")):
			rig.tube_quick = 1.3
			rig.sling_tube()
		rig.carry = "port"
	elif note(clip, "away") != null:
		# (from there on it's GunHold that puts them in his holsters, whatever
		# he does meanwhile: he is off before they are home)
		rig.carry = "away" if t >= float(note(clip, "away")) else ""
		hold.haste = float(note(clip, "haste", 1.0))
	else:
		rig.carry = "port"
	return his


## A rifle whose grip is at `x` (his own space, for a man of 1.8 m).
static func at_grip(rig: TrooperRig, x: Transform3D) -> Transform3D:
	return Transform3D(x.basis, x.origin * rig.size() - x.basis * rig.gun_grip())
