class_name HoldHand
extends RefCounted
## A hand round something flat: a book, a datapad, a few cards. The clips' own
## hands curl, and curled fingers come up through a cover. (Casper, Dec 25:
## "he clips it through his body"; the fingers did too.)
##
##   HoldHand.ways("under", high, s)    it lies on his palm and his fingers, his thumb over the edge on top of it
##   HoldHand.ways("hang", high, s)     his arm hangs, it hangs from his hand: fingers down the outside, his thumb round the top edge
##   HoldHand.ways("flat", 0, s)        pressed against something: every finger along it, his thumb beside them
##   HoldHand.lies("under", size, s)    how the middle of it lies in his palm then
##
## A way is in his palm's frame, as in ShipHands.palm(): z along the fingers, y
## out of the palm. x is towards his little finger on the right hand (WAYS are
## that hand's; the left one's are the mirror). `high`: how thick the thing is.

const SKIN := 0.007            # its near side, from the middle of his palm (his glove is thicker round it)
const WEB := -0.040            # as close as an edge comes to the root of his thumb
const FINGERS := {
	"index": [Vector3(-0.06, 0.16, 0.98), Vector3(-0.02, 0.16, 0.99), Vector3(0.0, 0.10, 1.0)],
	"mid": [Vector3(-0.02, 0.16, 0.99), Vector3(0.0, 0.16, 0.99), Vector3(0.0, 0.10, 1.0)],
	"ring": [Vector3(0.03, 0.20, 0.98), Vector3(0.03, 0.18, 0.98), Vector3(0.02, 0.10, 1.0)],
	"pinky": [Vector3(0.10, 0.18, 0.97), Vector3(0.10, 0.14, 0.98), Vector3(0.08, 0.08, 0.99)],
}


static func ways(shape: String, high: float, s := "r") -> Dictionary:
	var out := FINGERS.duplicate(true)
	# (how far his thumb has to climb: from its root to over the top of the thing, in two of its three bones)
	var up := clampf((SKIN + high + 0.010 + 0.014 - 0.004) / 0.069, 0.12, 0.95)
	var rest := sqrt(1.0 - up * up)
	match shape:
		"hang":
			out.thumb = [Vector3(0.15, up, 0.25 * rest), Vector3(0.10, up, 0.30 * rest), Vector3(0.10, 0.10, 0.99)]
		"flat":
			out.thumb = [Vector3(-0.62, 0.30, 0.72), Vector3(-0.30, 0.18, 0.94), Vector3(-0.05, 0.10, 0.99)]
		"beside":
			out.thumb = [Vector3(-0.45, 0.86, 0.25), Vector3(-0.02, 0.88, 0.47), Vector3(0.05, 0.62, 0.78)]
		_:
			out.thumb = [Vector3(-0.42 * maxf(rest, 0.6), up, rest * 0.9), Vector3(-0.06, up, rest), Vector3(0.80, 0.12, 0.58)]
	if s == "l":
		for f in out:
			for i in 3:
				out[f][i] = (out[f][i] as Vector3) * Vector3(-1, 1, 1)
	return out


## The middle of a thing so big (x across his hand, y how thick, z along his
## fingers) in his palm.
static func lies(shape: String, size: Vector3, s := "r") -> Vector3:
	var at := Vector3(WEB + size.x * 0.5, SKIN + size.y * 0.5, 0.072)
	if shape == "hang":
		at = Vector3(-0.004, SKIN + size.y * 0.5, -0.010 + size.z * 0.5)
	return at * Vector3(-1.0 if s == "l" else 1.0, 1, 1)
