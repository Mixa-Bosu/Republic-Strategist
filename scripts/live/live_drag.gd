class_name LiveDrag
extends Node
## One man pulls another out of somewhere, in a story scene: under the arms,
## backwards, in heaves. The bodies are the battle's own (BodyLayer: `limp` and
## `hands`, battle_view.drag), the way is the scene's. Until somebody comes for
## him he lies there and tries to get up by himself. Both are this one's to move
## from then on; when it's over they stay as they are until finish().

signal over

const PACE := 1.35          # metres a second: he's in a hurry
const REACH := 0.86          # from the hips of the one to the heels of the other
const LIFT := 0.72
const HEAVE := 1.9
const GRIP := 0.95           # seconds till he has him

var his: LiveMan             # who pulls
var him: LiveMan             # who is pulled
var way := Curve3D.new()
var waits := false
var _mine: BodyLayer
var _theirs: BodyLayer
var _limp := {}
var _t := 0.0
var _stop := 0.0
var _from := Transform3D.IDENTITY
var _a0 := 0.0
var _sound := 0.0
var _breath := 0.0
var _was := 0.0              # how far up he had got by himself
var _done := false


## `pts`: where the hips of the one who lies there go, from where he lies.
static func lay(up: Node, pulled: LiveMan, pts: Array) -> LiveDrag:
	var d := LiveDrag.new()
	d.him = pulled
	for p in pts:
		d.way.add_point(p)
	up.add_child(d)
	return d


## Somebody has come for him. `waits`: he only takes hold, until it's false.
func by(puller: LiveMan) -> void:
	if his == puller:
		return
	his = puller
	_ours(his)
	_mine = _layer(his)
	_mine.look_down = 62.0
	_from = his.rig.transform
	_t = 0.0


func _ours(m: LiveMan) -> void:
	m.free = true
	m.pose = ""
	if m.body != null:
		m.body.active = false
	if m.running != null:
		m.running.active = false


static func _layer(m: LiveMan) -> BodyLayer:
	var b := BodyLayer.new()
	m.man.skeleton().add_child(b)
	b.setup(m.man)
	return b


func _ready() -> void:
	_ours(him)
	_theirs = _layer(him)
	_stop = way.get_baked_length()
	var hips := way.sample_baked(0.0)
	var on := way.sample_baked(REACH) - hips
	_a0 = atan2(on.x, on.z)
	_limp = {"at": hips, "head": _a0, "w": 1.0, "lift": 0.0, "slope": 0.0, "sway": 0.0}
	_theirs.limp = _limp
	him.rig.position = hips


func step(delta: float) -> void:
	if _done:
		return
	_t += delta
	if his == null:
		# He gets his shoulders off the deck, and that's all he gets.
		var c := fmod(_t, 3.4)
		_was = 0.2 * smoothstep(0.5, 1.5, c) * (1.0 - smoothstep(1.7, 2.3, c))
		_limp.lift = _was
		_limp.sway = 0.5 * sin(_t * 2.1)
		return
	if waits:
		_t = minf(_t, GRIP)
		_was = 0.05 * sin(_breath)
	_breath += delta * 3.0
	var grip := clampf(_t / GRIP, 0.0, 1.0)
	var went := maxf(0.0, _t - GRIP) * PACE
	var phase := maxf(0.0, _t - GRIP) * HEAVE * TAU
	var s := clampf(went - sin(phase) * 0.7 * PACE / (HEAVE * TAU), 0.0, _stop)
	var end := clampf((_t - GRIP - _stop / PACE) / 0.5, 0.0, 1.0)
	var at := way.sample_baked(s)
	var a := _a0
	if s > 0.01:
		var on := way.sample_baked(minf(_stop, s + REACH)) - at
		if on.length() > 0.2:
			a = lerp_angle(_a0, atan2(on.x, on.z), smoothstep(0.0, 1.1, s))
			_limp.last = a
		else:
			a = float(_limp.get("last", a))
	_limp.at = to_place(at)
	_limp.head = a
	_limp.sway = sin(phase * 0.5) * (1.0 - end)
	_limp.lift = _was * (1.0 - smoothstep(0.0, 0.5, grip) if not waits else 1.0) + (LIFT * smoothstep(0.4, 1.0, grip) - 0.05 * cos(phase)) * (1.0 - smoothstep(0.0, 0.8, end))
	him.rig.position = at
	var q := at + Vector3(sin(a), 0, cos(a)) * REACH
	var yaw := a + PI
	var k := smoothstep(0.0, 0.6, grip)
	his.rig.position = _from.origin.lerp(q, k)
	his.yaw = lerp_angle(CrewBody._yaw(_from.basis), yaw, k)
	his.rig.rotation = Vector3(0, his.yaw, 0)
	if his.man.playing() != "rescue/drag_man":
		his.man.play_anim("rescue/drag_man", 0.35, 0.0)
		his.man.clip_speed(1.9)
	var w := smoothstep(0.2, 0.7, grip) * (1.0 - smoothstep(0.6, 1.0, end))
	var p: Array = _theirs.pits()
	if p.size() == 2:
		_mine.hands["l"] = [p[0], w, 0.0]
		_mine.hands["r"] = [p[1], w, 0.0]
	_sound -= delta
	if _sound <= 0.0 and grip >= 1.0 and end <= 0.0:
		_sound = 2.0 / HEAVE
		Sfx.play_at("drag_body", him.rig)
	if end >= 1.0:
		_done = true
		over.emit()


## Where in the world a point of the place is.
func to_place(p: Vector3) -> Vector3:
	return (get_parent() as Node3D).to_global(p)


## Where the chest and the hips of the man on the floor are, in the world
## ([] for anybody else).
func laid(m: LiveMan) -> Array:
	if m != him or not is_instance_valid(_theirs) or not _limp.has("at"):
		return []
	var p: Array = _theirs.pits()
	if p.size() < 2:
		return []
	return [((p[0] as Vector3) + p[1]) * 0.5, _limp.at + Vector3(0, BodyLayer.HIPS_UP, 0)]


## Both are their own men again.
func finish() -> void:
	for l: BodyLayer in [_mine, _theirs]:
		if is_instance_valid(l):
			l.queue_free()
	for m: LiveMan in [his, him]:
		if m == null:
			continue
		if m.body != null:
			m.body.active = true
		if m.running != null:
			m.running.active = true
	_done = true
	queue_free()
