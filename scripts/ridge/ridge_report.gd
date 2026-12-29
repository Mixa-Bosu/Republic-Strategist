class_name RidgeReport
extends RefCounted
## Vale's folder with the report from the ridge in it. ShipActs has it in his
## hands ([do report ID read]); this is the folder itself, and what he does with
## it besides:
##
##   [do report ID read]       open before him, a hand under each side
##   [do leaf ID]              he turns a page                       [wait_cue leaf]
##   [do cross ID asleep]      his pencil through that word, and what goes there instead   [wait_cue cross]
##   [do cross ID rook]        the same one line further down
##
## It is made like Hunker's handbook (VetAboardThings: "Left", "Right", "Spine"),
## so that the same hands hold it and the same fold opens it.

const PAGE := Vector2(0.196, 0.271)
const RESTS := 0.16                         # how far a leaf that lies open comes up (VetAboardThings.fold)
const FLIP := 0.95                          # seconds a page takes from one side to the other
const ELBOW := Vector3(0.75, -0.75, -0.15)
const LIFTED := Vector3(0.95, -0.38, -0.10)  # ... and while his arm is over the folder

var acts: ShipActs
var id := ""
var _pencil: Node3D
var _nib := Vector3.ZERO                    # where its point is to be, on the page (the right leaf's frame)
var _tip := Vector3(-0.05, -0.05, 0.05)     # from his palm to the point, in his frame
var _busy := false


static func make() -> Node3D:
	var n := Node3D.new()
	n.name = "Report"
	var card := VetKit.worn(Color("4a5560"), 0.4, 0.5, 0.85, 0.0, 0.0)
	for s in [1.0, -1.0]:
		var hinge := Node3D.new()
		hinge.name = "Right" if s > 0.0 else "Left"
		n.add_child(hinge)
		hinge.position = Vector3(-VetAboardThings.WIDE / 2.0, 0, 0)
		VetKit.box(hinge, Vector3(PAGE.x + 0.008, 0.0022, PAGE.y + 0.012), Vector3(s * (PAGE.x + 0.008) / 2.0, -0.0050, 0), card)
		if s > 0.0:
			_paper(hinge, "fix_a", 1.0, 0.0)
	# (the page that is turned: this one on top, the back of it bare)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	(n.get_node("Right") as Node3D).add_child(leaf)
	_paper(leaf, "report", 1.0, 0.0008)
	VetKit.box(n, Vector3(0.004, 0.012, PAGE.y + 0.010), Vector3(-VetAboardThings.WIDE / 2.0 - 0.002, 0, 0), card).name = "Spine"
	n.set_meta("page", 0)
	VetAboardThings.fold(n, 0.0)
	return n


## The other thing Vale has for him: one sheet, five names and five numbers.
static func sheet() -> Node3D:
	var n := Node3D.new()
	n.name = "Paper"
	var p := Node3D.new()
	n.add_child(p)
	_paper(p, "numbers", 0.0, 0.0)
	p.scale = Vector3.ONE * 0.8
	return n


## A sheet, its picture up, its back plain. q: which side of its zero it lies.
static func _paper(up: Node3D, kind: String, q: float, y: float) -> void:
	var back := StandardMaterial3D.new()
	back.albedo_color = Color("cfcab9")
	back.roughness = 0.95
	VetKit.box(up, Vector3(PAGE.x, 0.0009, PAGE.y), Vector3(q * PAGE.x / 2.0, y - 0.0024, 0), back).name = "Back"
	var m := MeshInstance3D.new()
	m.name = "Page"
	var f := QuadMesh.new()
	f.size = PAGE
	f.orientation = PlaneMesh.FACE_Y
	m.mesh = f
	m.position = Vector3(q * PAGE.x / 2.0, y - 0.0016, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = _look(kind)
	up.add_child(m)


static func _look(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = RidgePage.tex(kind)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## A spot on the page (RidgePage's units), in the leaf's own frame.
static func spot(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x / RidgePage.SIZE.x * PAGE.x, up - 0.0008, (p.y / RidgePage.SIZE.y - 0.5) * PAGE.y)


func _init(a: ShipActs, who: String) -> void:
	acts = a
	id = who


func _folder() -> Node3D:
	return acts.things[id][1] if acts.things.has(id) and acts.things[id][0] == "report" and is_instance_valid(acts.things[id][1]) else null


func _me() -> LiveMan:
	return acts.man(id)


## Where his right hand goes round the folder's edge, not up through it: out from
## under it, and in over the page. y: how far above the page.
func _beside(n: Node3D, y: float) -> Array:
	var x := _me().rig.global_transform.affine_inverse() * (n.get_node("Right") as Node3D).global_transform
	var b := x.basis.orthonormalized()
	return [x * Vector3(PAGE.x + 0.065, y, 0.080), (b * Vector3(-0.72, -0.10, -0.68)).normalized(), (b * Vector3(-0.15, -0.98, 0.0)).normalized(), 0.15]


## A page over to the left, by its lower corner.
func turn() -> void:
	var n := _folder()
	var m := _me()
	if n == null or m == null or _busy:
		acts.place.done.emit("leaf")
		return
	_busy = true
	var h := ShipHands.of(m)
	var leaf := n.get_node("Right/Leaf") as Node3D
	var at := {"u": 0.0}
	var inv := func() -> Transform3D: return m.rig.global_transform.affine_inverse()
	var corner := func() -> Array:
		var x: Transform3D = (inv.call() as Transform3D) * leaf.global_transform
		var over: float = at.u
		var b := x.basis.orthonormalized()
		# (his fingers over the edge of it: down on it first, then behind it as it comes up)
		var palm := (b * Vector3(-0.25, -0.97, 0.0)).slerp(b * Vector3(-0.30, -0.92, -0.25), over)
		return [x * Vector3(PAGE.x - 0.012, 0.014, 0.075), (b * Vector3(-0.62, -0.18, -0.76)).normalized(), palm.normalized(), 0.18]
	h.grips("r")
	h.to("r", "leaf_out", _beside.bind(n, -0.005), 0.30, LIFTED)
	await acts.wait(0.28)
	if not is_instance_valid(leaf):
		return
	h.to("r", "leaf", corner, 0.30, LIFTED)
	await acts.wait(0.32)
	if not is_instance_valid(leaf):
		return
	Sfx.play_from("broom_sweep_1", acts.place, leaf.global_position, -24.0, 0.1, 1.9)
	var began := acts.t
	var gone := false
	while acts.t < began + FLIP:
		if not is_instance_valid(leaf) or not is_instance_valid(m.rig):
			return
		var u := TrooperRig.ease((acts.t - began) / FLIP)
		leaf.basis = Basis(Vector3.BACK, u * (PI - 2.0 * RESTS))
		at.u = u
		if u > 0.62 and not gone:
			gone = true
			h.to("r", "leaf_off", _beside.bind(n, 0.045), 0.38, LIFTED)          # (it falls over by itself)
		await acts.ticked
	# The one that was turned lies on the left now, face down; the next is on top.
	var page := int(n.get_meta("page")) + 1
	n.set_meta("page", page)
	var left := n.get_node("Left") as Node3D
	for c in left.get_children():
		if c.name == "Page" or c.name == "Back":
			c.free()
	_paper(left, "fix_a", -1.0, 0.0)
	(left.get_node("Page") as MeshInstance3D).visible = false
	leaf.basis = Basis.IDENTITY
	(leaf.get_node("Page") as MeshInstance3D).material_override = _look("fix_a" if page == 1 else "fix_b")
	(n.get_node("Right/Page") as MeshInstance3D).material_override = _look("fix_b")
	LiveStage.show_up(n)
	acts.holds(id, "read")
	_busy = false
	acts.place.done.emit("leaf")


## His pencil on the page: through a word, and the right one beside it. The
## folder lies on his left arm meanwhile.
func cross(what: String) -> void:
	var n := _folder()
	var m := _me()
	if n == null or m == null:
		acts.place.done.emit("cross")
		return
	_busy = true
	var h := ShipHands.of(m)
	var leaf := n.get_node("Right/Leaf") as Node3D
	var lines := RidgePage.crosses(3 if what == "rook" else 2)
	h.grips("r")
	if _pencil == null:
		h.to("r", "pencil_out", _beside.bind(n, 0.03), 0.32, LIFTED)
		await acts.wait(0.32)
		if not is_instance_valid(leaf) or not is_instance_valid(m.rig):
			return
		_pencil = ShipSat.make_pencil()
		acts.place.add_child(_pencil)
		LiveStage.show_up(_pencil)
		h.keep(_pencil, func() -> Transform3D: return _held(h, leaf))
	_pencil.visible = true
	h.pen["r"] = 1.0
	_nib = spot((lines[0] as PackedVector2Array)[0], 0.03)
	h.to("r", "pencil", func() -> Array:
		var x := m.rig.global_transform.affine_inverse() * leaf.global_transform
		return [x * _nib - _tip, Vector3(0.40, -0.30, 0.86), Vector3(0.62, -0.78, -0.02), 0.3], 0.7, ELBOW)
	h.lean = 4.0
	await acts.wait(0.95)
	if not is_instance_valid(leaf) or not is_instance_valid(m.rig):
		return
	var ink := MeshInstance3D.new()
	var red := ShipSat._lead(RidgePage.RED)
	ink.material_override = red
	leaf.add_child(ink)
	LiveStage.show_up(ink)
	var done := []
	var was: Vector2 = (lines[0] as PackedVector2Array)[0]
	for s: PackedVector2Array in lines:
		var hop := was.distance_to(s[0])
		if not await _during(clampf(hop / 520.0, 0.02, 0.34), leaf, func(u: float): _nib = spot(was.lerp(s[0], u), 0.006 * sin(PI * u))):
			return
		var far := CrewPaths.length(s)
		if not await _during(maxf(far / (300.0 if s == lines[0] else 210.0), 0.03), leaf, func(u: float):
				var cut := ShipNames.part_of(s, u * far)
				_nib = spot(cut[-1], 0.0)
				ink.mesh = ShipSat._lines(done + [_on_page(cut)])):
			return
		done.append(_on_page(s))
		was = s[-1]
	ink.mesh = ShipSat._lines(done)
	var last := _nib
	await _during(0.4, leaf, func(u: float): _nib = last + Vector3(0.02, 0.03, 0.02) * u)
	_busy = false
	acts.place.done.emit("cross")


func _on_page(s: PackedVector2Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in s:
		out.append(spot(p, 0.0004))
	return out


## fn.call(0 to 1) for so many seconds. False: it's gone, or he is.
func _during(secs: float, leaf: Node3D, fn: Callable) -> bool:
	var began := acts.t
	while acts.t < began + secs:
		fn.call(clampf((acts.t - began) / secs, 0.0, 1.0))
		await acts.ticked
		if not is_instance_valid(leaf) or not is_instance_valid(_pencil):
			return false
	fn.call(1.0)
	return true


## In his fingers, its point where it should be if they get it near enough.
func _held(h: ShipHands, leaf: Node3D) -> Transform3D:
	var held := PenHand.lies(h.rig)
	var m := _me()
	if m == null or not is_instance_valid(leaf):
		return held
	_tip = _tip.lerp(m.rig.global_transform.basis.orthonormalized().inverse() * (held.origin - h.rig.palm_point("r")), 0.2)
	var nib := leaf.global_transform * _nib
	var tip := held.origin.lerp(nib, 1.0 - smoothstep(0.025, 0.08, nib.distance_to(held.origin)))
	return PenHand.along(tip, held * Vector3(0, 0.07, 0) - tip)


## He puts the pencil away, and his hand back under the folder.
func stop() -> void:
	var m := _me()
	var n := _folder()
	if m != null and _pencil != null:
		var h := ShipHands.of(m)
		h.to("r", "pencil_off", _beside.bind(n, 0.03), 0.35, LIFTED)
		await acts.wait(0.35)
		if not is_instance_valid(_pencil) or not is_instance_valid(m.rig):
			return
		h.pen.erase("r")
		h.drop(_pencil)
		_pencil.queue_free()
		_pencil = null
		h.lean = 0.0
		if _folder() != null:
			acts.holds(id, "read")
