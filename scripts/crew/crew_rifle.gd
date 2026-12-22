class_name CrewRifle
extends RefCounted
## The rifle of whoever's on watch aboard (v0.80.1, Casper: "Lcpl Cider in the
## hub doesn't need the holding rifle animation, give it to someone else, hes
## a medic"). On watch he holds it in both hands (WATCH). To walk, eat or sit
## he lets it down on its sling, and it hangs behind his right shoulder from a
## strap you can see (Casper: "not only is it floating on his back and makes
## no sense as it shouldn't just attach there but hes breaking his arm to do
## so"). His hand goes down past his hip with it and never behind him.
##
## CrewBody calls `pose` once he's posed, for this to put the rifle where it
## is and his hand on it. In his own frame: x to his left, y up, z ahead.

const WATCH := "rifle_idle"
const PUT := 0.75              # seconds from his hands to hanging
const TAKE := 0.6              # and back again
const UP := 0.12               # metres it hangs higher when he sits
const ROUND := Vector3(-0.2, 0, 0.04)   # it goes round his side, not through it

var rig: TrooperRig
var out := true                # he's holding it, or about to
var sat := false               # there's a bench under him, and under its muzzle
var k := 0.0                   # 0 in his hands, 1 on its sling


func _init(r: TrooperRig) -> void:
	rig = r
	settle(r.anim == WATCH)


## For his new rig, if his look changed: where he had it on the old one.
static func on_rig(r: TrooperRig, was: CrewRifle) -> CrewRifle:
	var me := CrewRifle.new(r)
	if was != null:
		me.out = was.out
		me.k = was.k
		r.slung = was.k
	return me


## At once, while nobody's looking.
func settle(held: bool) -> void:
	out = held
	k = 0.0 if held else 1.0
	rig.slung = k


func pose(delta: float) -> void:
	if rig == null or not rig.armed:
		return
	k = maxf(0.0, k - delta / TAKE) if out else minf(1.0, k + delta / PUT)
	rig.slung = k
	rig.slung_up = move_toward(rig.slung_up, UP if sat else 0.0, delta * 0.2)
	if k <= 0.0 or k >= 1.0:
		return
	var at := rig.gun_held()
	at.origin += ROUND * rig.size() * sin(PI * minf(1.0, k / 0.7))
	var with := smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.4, 0.75, k))
	if with > 0.0:
		var me := rig.global_transform
		var b := me.basis.orthonormalized()
		var hb := at.basis.orthonormalized()
		rig.lay_hand("r", me * (at * rig.gun_grip()), b * (hb * TrooperRig.GRIP_FINGERS), b * -hb.x, Vector3(-0.7, -0.6, -0.4), 0.7, -1.0, with)
	rig.gun_put(at)
