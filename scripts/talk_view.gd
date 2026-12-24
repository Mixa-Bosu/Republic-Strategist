class_name TalkView
extends RefCounted
## Where you look while you talk to somebody aboard. The text box covers the
## lower left of the screen, and a clone right in front of you talked with
## hands you never saw. So the view turns a little as the talk opens: he
## stands to the right, with his head and his hands clear of the box, and it
## turns back when you're done. (Casper, Dec 24, on "turn the view a little
## when a talk opens": "Sure".)
##
## It lies on top of where you look yourself (HubWalk's yaw and pitch stay as
## they are), so nothing is lost and nothing jumps when the mouse is yours
## again. Plain maths, like HubWalk: the command room says where he is and
## where the box is.

const ASIDE := 0.32          # how far right he stands: 0 the middle of the screen, 1 its edge
const TOP := 40.0            # pixels free over his head ...
const OVER := 24.0           # ... and between his hands and the box
const EDGE := 60.0           # or the bottom of the screen, where he stands beside the box
const LEVEL := 0.2           # how high his head is if nothing is in the way: 0 the middle, 1 the top
const WIDE := 0.4            # metres from his middle to the outside of his arm
const FRONT := 0.22          # and how much nearer to you his hands are than he is
const PLAIN := 250.0         # the box with a line in it and nothing to choose (pixels)
const TALLEST := 0.5         # a box over more of the screen than this hides his hands all the same
const DOWN := 1.05           # radians: never more than this down at him
const TURNS := 5.0           # how quickly it turns (a spring's: there in a good second)
const BACK := 6.0            # and back
const EASES := 9.0           # and how softly it sets off
const HITCH := 0.04          # a longer frame than this (a face loading as the box opens) counts as one of this
const LET := 0.045           # radians he may drift before it follows him

const NEAR := 1.35           # closer than this and you take half a step back, or he doesn't fit
const STEP := 0.42           # how fast, as a part of how you walk
const STEP_TIME := 1.4       # and for how long at most

var off := Vector2.ZERO      # radians the view is turned: to your left, up
var _v := Vector2.ZERO
var _pull := Vector2.ZERO    # where the spring pulls to: follows what's wanted, never with a jerk
var _aim := Vector2.ZERO     # where it wants to be (yaw and pitch in the room)
var _on := false
var _tall := 0.0             # the tallest the box has been in this talk (pixels)
var _t := 0.0                # seconds into it


## One frame. `you`: how you look by yourself (yaw, pitch). `eye`: from where.
## `him`: [the top of his head, how low his hands come], or empty when you
## aren't talking. `box`: where the text is, of a screen this `size`.
func tick(delta: float, you: Vector2, eye: Vector3, him: Array, box: Rect2, size: Vector2, fov: float) -> void:
	delta = minf(delta, HITCH)
	var want := Vector2.ZERO
	if him.is_empty() or size.y < 1.0:
		_on = false
		_tall = 0.0
		_t = 0.0
	else:
		# (in the first moments the box still has the shape of the last talk)
		_tall = clampf(maxf(_tall if _t > 0.1 else 0.0, size.y - box.position.y), minf(PLAIN + 24.0, size.y * TALLEST), size.y * TALLEST)
		var to := aim(eye, him[0], him[1], _tall, box.end.x, size, fov)
		if not _on or absf(angle_difference(_aim.x, to.x)) > LET or absf(to.y - _aim.y) > LET:
			_aim = to
		_on = true
		_t += delta
		want = Vector2(angle_difference(you.x, _aim.x), _aim.y - you.y)
	# A spring that never swings past, worked out exactly.
	var q := TURNS if _on else BACK
	_pull = want + (_pull - want) * exp(-EASES * delta)
	var short := off - _pull
	var on := (_v + short * q) * delta
	var left := exp(-q * delta)
	off = _pull + (short + on) * left
	_v = (_v - on * q) * left


## The yaw and pitch that put him there.
static func aim(eye: Vector3, top: Vector3, low: Vector3, tall: float, right: float, size: Vector2, fov: float) -> Vector2:
	var tv := tan(deg_to_rad(fov) * 0.5)
	var side := ASIDE * tv * size.x / size.y
	var mid := (top + low) * 0.5 - eye
	var far := maxf(0.05, Vector2(mid.x, mid.z).length())
	# (on a very wide screen he stands beside the box, hands and all: less to look down for)
	var clear := smoothstep(-40.0, 20.0, size.x * 0.5 * (1.0 + ASIDE) - WIDE / far * size.y * 0.5 / tv - right)
	var over := lerpf(tall + OVER, EDGE, clear)
	var turn := atan(side)
	var pitch := 0.0
	for _i in 4:
		var head := atan2(top.y - eye.y, far * cos(turn))
		var hands := atan2(low.y - eye.y, maxf(0.2, far - FRONT) * cos(turn))
		# Just enough down for his hands to be over the box, but never his head off the screen.
		pitch = minf(head - atan(tv * LEVEL), hands - atan((2.0 * over / size.y - 1.0) * tv))
		pitch = clampf(maxf(pitch, head - atan((1.0 - 2.0 * TOP / size.y) * tv)), -DOWN, HubWalk.PITCH_MAX)
		# (the further down you look, the less of a turn it takes)
		turn = asin(clampf(side * (cos(turn) * cos(pitch) + mid.y / far * sin(pitch)), 0.0, 0.9))
	return Vector2(atan2(-mid.x, -mid.z) + turn, pitch)


## You look about or walk on before the view is back: then it's yours as it is,
## and only runs out softly. How far your own look has to turn for that.
func yours() -> float:
	if _on or absf(off.x) < 0.0005:
		return 0.0
	var on := -_v.x / BACK
	var turn := off.x - on
	off.x = on
	_pull.x = 0.0
	return turn


## The way you'd have to walk to give him room (as HubWalk.step's input), if
## you stand too close to see more of him than his helmet.
func back_off(yaw: float, you: Vector3, him: Array) -> Vector2:
	if him.is_empty() or _t > STEP_TIME:
		return Vector2.ZERO
	var from: Vector3 = you - (him[0] + him[1]) * 0.5
	from.y = 0.0
	var short := NEAR - from.length()
	if short < 0.02 or from.length() < 0.05:
		return Vector2.ZERO
	from = from.normalized() * STEP * smoothstep(0.0, 0.25, short + 0.05)
	return Vector2(from.dot(Vector3(cos(yaw), 0, -sin(yaw))), from.dot(Vector3(-sin(yaw), 0, -cos(yaw))))


## Your eyes, turned to him.
func over(eye: Transform3D, you: Vector2) -> Transform3D:
	if off.length() < 0.00002:
		return eye
	return Transform3D(Basis.from_euler(Vector3(clampf(you.y + off.y, -HubWalk.PITCH_MAX, HubWalk.PITCH_MAX), you.x + off.x, 0.0)), eye.origin)
