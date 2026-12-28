extends "res://scripts/live/places/canyon.gd"
## The canyon camp on Anaxes (the story's own place, built as it is there) with
## a patch of its sand levelled for a gunship to stand on: the loading scene's
## men run on a flat deck, and the canyon's floor rolls by half a metre in ten.
##
## CineHangar.field stands it in a shot so that the middle of the patch is
## under the gunship, her nose the way the Mixoo-1's bow points.

## The middle of the patch (out from the camp on the side the men walk off
## to, clear of the nets and the stores with her port wing), how far from
## there it is flat, and where the canyon's own floor is back.
const PAD := Vector2(-16.8, 12.4)
const PAD_FLAT := 12.5
const PAD_OUT := 23.0
## Nothing grows or lies this near her middle (a bush, a boulder), and no
## stone lies where the men run.
const CLEAR := {"bush": 12.5, "branch": 12.5, "stones": 0.0}
const CLEAR_ROCKS := 9.5

var _pad_y := NAN


## How high the patch is: what its middle was.
func pad_y() -> float:
	if is_nan(_pad_y):
		_pad_y = super.land(PAD.x, PAD.y)
	return _pad_y


func land(x: float, z: float) -> float:
	var h := super(x, z)
	var d := Vector2(x, z).distance_to(PAD)
	if d >= PAD_OUT:
		return h
	return lerpf(pad_y(), h, smoothstep(PAD_FLAT, PAD_OUT, d))


func strew(what: String, n: int, tint: String, small: float, big: float, where: Callable, shadow := false) -> void:
	var keep := float(CLEAR.get(what, 0.0))
	var clear := func() -> Vector2:
		var p: Vector2 = where.call()
		return Vector2.INF if p != Vector2.INF and p.distance_to(PAD) < keep else p
	super(what, n, tint, small, big, clear, shadow)


func boulder(kind: String, x: float, z: float, high: float, tint := Color("f0a070"), hard := 0.7) -> Node3D:
	if Vector2(x, z).distance_to(PAD) < CLEAR_ROCKS:
		return null
	return super(kind, x, z, high, tint, hard)


## The dust on a hull is laid in her own space, and the place isn't where it
## will be while it is built (it is turned under the gunship afterwards):
## `stood` tells every dusted hull where she is then.
## [do bare ID] in a story: he has his helmet off here, hung at his belt. It
## is for the briefing before the first fight, where Soi puts his on as the
## gunship loads (CineHelmet.AT_CAMP; with that off, this does nothing and
## he keeps it on). Said again after he has taken up his rifle, it hangs the
## helmet on him as he is then.
func cue(what: String, args := []) -> bool:
	if what != "bare":
		return super(what, args)
	if CineHelmet.AT_CAMP and stage != null and args.size() > 0:
		var m: LiveMan = stage._man(String(args[0]))
		if m != null and m.man != null and m.man.find_children("*", "Node3D", false, false).filter(func(n): return n is CineHelmet.Hip).is_empty():
			if CineHelmet.at_hip(m.man) != null:
				m.hat = false
	return true


var _dusted: Array = []


func dusty(ship: Node3D, plate := 8.0, dirt := 1.0) -> ShaderMaterial:
	var m := CineKit.shader_mat(HULL, {"g": load(GRIME), "inv": Projection((transform * ship.transform).affine_inverse()), "plate": 0.0 if HullPaint.on(ship) else plate, "k": dirt})
	for x in ship.find_children("*", "MeshInstance3D", true, false):
		(x as MeshInstance3D).material_overlay = m
	_dusted.append([ship, m])
	return m


func stood() -> void:
	for e in _dusted:
		(e[1] as ShaderMaterial).set_shader_parameter("inv", Projection((transform * (e[0] as Node3D).transform).affine_inverse()))
