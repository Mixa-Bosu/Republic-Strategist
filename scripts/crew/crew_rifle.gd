class_name CrewRifle
extends RefCounted
## The rifle of whoever's on watch aboard (v0.80.1, Casper: "Lcpl Cider in the
## hub doesn't need the holding rifle animation, give it to someone else, hes
## a medic"). On watch he holds it in both hands (WATCH); to walk, eat or
## sit he swings it up over his right shoulder onto his back, and he reaches
## back for it when he's on watch again.
##
## CrewBody calls `pose` once he's posed, for this to put the rifle where it
## is and his hand on it. In his own frame: x to his left, y up, z ahead.

const WATCH := "rifle_idle"
const PUT := 1.05              # seconds from his hands to his back
const TAKE := 0.8              # and back again
const REACH := 0.45            # his empty hand up to it, or down from it
# The rifle's grip on its way, and where the barrel and the sights point: up
# in front of his shoulder, then over it.
const WAY := [
	[Vector3(-0.3, 1.36, 0.3), Vector3(-0.08, 0.95, 0.25), Vector3(0.3, 0.2, -0.9)],
	[Vector3(-0.29, 1.66, 0.02), Vector3(-0.03, 0.4, -0.9), Vector3(-0.6, -0.7, -0.3)],
]
const AT := [0.0, 0.4, 0.7, 1.0]
# On his back, from his chest.
const BACK := [Vector3(-0.13, 0.13, -0.165), Vector3(0.42, -0.9, -0.04), Vector3(-1, 0, 0)]

var rig: TrooperRig
var out := true                # he's holding it, or about to
var k := 0.0                   # 0 in his hands, 1 on his back
var w := 0.0                   # how much of his right hand is on it


func _init(r: TrooperRig) -> void:
	rig = r
	settle(r.anim == WATCH)


## For his new rig, if his look changed: where he had it on the old one.
static func on_rig(r: TrooperRig, was: CrewRifle) -> CrewRifle:
	var me := CrewRifle.new(r)
	if was != null:
		me.out = was.out
		me.k = was.k
	return me


## At once, while nobody's looking.
func settle(held: bool) -> void:
	out = held
	k = 0.0 if held else 1.0
	w = 0.0


func pose(delta: float) -> void:
	if rig == null or not rig.armed:
		return
	var held := rig.gun_held()
	if out and k <= 0.0:
		w = 0.0
		return
	var at := _on_way(k, held)
	if out:
		# (his hand gets there first)
		if k < 1.0 or w >= 1.0:
			k = maxf(0.0, k - delta / TAKE)
		w = minf(1.0, w + delta / REACH)
	elif k < 1.0:
		k = minf(1.0, k + delta / PUT)
		w = 1.0
	else:
		w = maxf(0.0, w - delta / REACH)
	if w > 0.0:
		# His hand comes to it from over his shoulder, and goes the same way.
		var hand := at if k < 1.0 else _on_way(lerpf(0.72, 1.0, TrooperRig.ease(w)), held)
		var up := smoothstep(0.1, 0.4, k)
		var over := smoothstep(0.4, 0.8, k)
		var elbow := Vector3(-0.8, -0.6, -0.1).lerp(Vector3(-0.9, -0.1, 0.3), up).lerp(Vector3(-0.55, 0.75, 0.45), over)
		var me := rig.global_transform
		var b := me.basis.orthonormalized()
		var grip := hand * rig.gun_grip()
		var hb := hand.basis.orthonormalized()
		var close := TrooperRig.ease(w) * smoothstep(0.0, 0.12, k)
		rig.lay_hand("r", me * grip, b * (hb * TrooperRig.GRIP_FINGERS), b * -hb.x, elbow, 0.7, -1.0, close)
		if k < 1.0:
			# (and it's in his fist, not just near it)
			at.origin += (rig.fist("r") - at * rig.gun_grip()) * close * (1.0 - smoothstep(0.85, 1.0, k))
	rig.gun_put(at)


## Where it is that far on its way from his hands to his back.
func _on_way(p: float, held: Transform3D) -> Transform3D:
	var e := TrooperRig.ease(p)
	var size := rig.size()
	var c := rig.chest()
	var keys := [held]
	var grip := rig.gun_grip()
	for s in WAY:
		var b := Basis.looking_at((s[1] as Vector3).normalized(), s[2])
		keys.append(Transform3D(b, (s[0] as Vector3) * size - b * grip))
	var bb := Basis.looking_at(c.basis * (BACK[1] as Vector3).normalized(), c.basis * (BACK[2] as Vector3))
	keys.append(Transform3D(bb, c.origin + c.basis * (BACK[0] as Vector3) * size - bb * grip))
	var i := 0
	while i < 2 and e > float(AT[i + 1]):
		i += 1
	var t := inverse_lerp(AT[i], AT[i + 1], e)
	var pts := []
	for x: Transform3D in keys:
		pts.append(x * grip)
	var from: Vector3 = pts[maxi(i - 1, 0)]
	var to: Vector3 = pts[mini(i + 2, 3)]
	var g := (pts[i] as Vector3).cubic_interpolate(pts[i + 1], from, to, t)
	var q := (keys[i].basis as Basis).get_rotation_quaternion().slerp((keys[i + 1].basis as Basis).get_rotation_quaternion(), t)
	var turned := Basis(q)
	return Transform3D(turned, g - turned * grip)
