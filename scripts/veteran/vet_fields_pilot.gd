class_name VetFieldsPilot
extends Node3D
## The pilot, on the way he didn't see the end of: strapped into one of the
## seats in the back of his shuttle, his weight in the belts, his head on his
## chest, one hand fallen into his lap and the other beside him on the seat.
## He's put there once, and nothing of him moves any more.
##
##   VetFieldsPilot.sit(place, ship, rig, 6)      the seat's number (AttackShuttle "Seat6")

const CLIP := "sitting_idle"
const UP := 0.040                        ## the seat is that much higher than the one the clip was made on
const BACK := -0.035                     ## and he's as far back in it as he goes
const STRAP := 0.046
const BLANKET := "res://assets/env/veteran/vet_pilot_blanket.res"

var r: TrooperRig
var _frames := 0


static func sit(up: Node3D, ship: Node3D, rig: TrooperRig, n: int) -> VetFieldsPilot:
	var p := VetFieldsPilot.new()
	p.name = "PilotSeated"
	p.r = rig
	up.add_child(p)
	var s := AttackShuttle.spot(ship, "Seat%d" % n)
	var f := s.basis.z.normalized()
	var at := Vector3(s.origin.x, AttackShuttle.FLOOR + UP, s.origin.z) + f * BACK
	rig.transform = ship.transform * Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), at)
	rig.anim_set = "hub"
	rig.anim = CLIP
	rig.set_meta("still", true)
	return p


## The blanket somebody has pulled up over his head (Casper, Dec 28), as it
## fell: dropped on him once, cloth on limbs, and there it came to rest
## (assets/env/veteran/vet_pilot_blanket.res, made by ztest/vet_blanket.gd).
static func blanket(ship: Node3D, n: int) -> MeshInstance3D:
	var s := AttackShuttle.spot(ship, "Seat%d" % n)
	var f := s.basis.z.normalized()
	var m := MeshInstance3D.new()
	m.name = "Blanket"
	m.mesh = load(BLANKET) if ResourceLoader.exists(BLANKET) else null
	m.transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), Vector3(s.origin.x, AttackShuttle.FLOOR + UP, s.origin.z) + f * BACK)
	m.material_override = CineKit.shader_mat("shader_type spatial; render_mode cull_disabled; float h(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5); } float n(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1,0)), f.x), mix(h(i + vec2(0,1)), h(i + vec2(1,1)), f.x), f.y); } void fragment() { float a = n(UV * vec2(9.0, 13.0)) * 0.6 + n(UV * vec2(60.0, 90.0)) * 0.4; float weave = 0.9 + 0.1 * sin(UV.x * 900.0) * sin(UV.y * 1300.0); float band = smoothstep(0.012, 0.008, abs(UV.y - 0.93)) + smoothstep(0.012, 0.008, abs(UV.y - 0.07)); vec3 c = mix(vec3(0.20, 0.21, 0.20), vec3(0.31, 0.32, 0.30), a); c = mix(c, vec3(0.24, 0.07, 0.045), band * 0.8); ALBEDO = c * weave; ROUGHNESS = 0.97; SPECULAR = 0.15; if (!FRONT_FACING) { NORMAL = -NORMAL; } }")
	ship.add_child(m)
	return m


func _process(_delta: float) -> void:
	settle()


## Once his clip has him (a frame or two after he's made).
func settle() -> bool:
	if r == null or not is_instance_valid(r) or r._player == null or not r.is_inside_tree():
		return false
	r.play_anim(CLIP, 0.0, 0.3)
	if r._player.active:
		r._player.advance(0.0)               # (his limbs are there at once, whoever calls this and how often)
	_frames += 1
	if _frames < 3:
		return false
	r.set_process(false)
	r._player.active = false
	_slump()
	_belts()
	set_process(false)
	return true


func _slump() -> void:
	var me := r.global_transform.orthonormalized()
	var b := me.basis
	r.hinged = {"l": true, "r": true}
	# Down in the straps and over to his right, his chin on his chest.
	r.nudge("spine", 9.0, 0.0, 5.0)
	r.nudge("chest", 11.0, -5.0, 6.0)
	r.nudge("head", 34.0, -9.0, 15.0)
	# His knees have gone apart; his boots stand on the deck.
	for s: String in ["l", "r"]:
		var way := 1.0 if s == "l" else -1.0
		var hip := r.bone_pos(s + "_thigh")
		var knee := (b * Vector3((0.36 if s == "l" else 0.26) * way, -0.035, 1.0)).normalized()
		_point(s + "_thigh", s + "_calf", knee)
		var k := r.bone_pos(s + "_calf")
		var foot := k + b * Vector3(0.05 * way, -0.375, 0.02 if s == "l" else -0.06)
		foot.y = me.origin.y - UP + 0.094 if absf(b.y.y - 1.0) < 0.0001 else foot.y
		_point(s + "_calf", s + "_foot", (foot - k).normalized())
		if hip == Vector3.INF:
			return
	# His left hand had the hole in his side: it has slid down into his lap. The other lies beside him.
	var lap := (r.bone_pos("l_thigh") + r.bone_pos("r_thigh")) * 0.5
	_hand("l", lap + b * Vector3(0.035, 0.125, 0.17), (b * Vector3(-0.80, -0.12, 0.45)).normalized(), (b * Vector3(0.10, 0.95, 0.25)).normalized(), Vector3(0.85, -0.45, -0.25), 0.42)
	_hand("r", r.bone_pos("r_thigh") + b * Vector3(-0.175, -0.035, 0.12), (b * Vector3(-0.22, -0.10, 0.95)).normalized(), (b * Vector3(-0.15, 0.95, 0.05)).normalized(), Vector3(-0.75, -0.2, -0.6), 0.5)


func _point(bone: String, child: String, world: Vector3) -> void:
	r._point(bone, child, (r._model.global_transform.basis.orthonormalized().inverse() * world).normalized())


func _hand(s: String, at: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, grip: float) -> void:
	var can: Array = VetFieldsMan.Wrist.within(r, s, [at, fingers, palm, grip, elbow])
	r.lay_hand(s, can[0], can[1], can[2], can[4], can[3])


## Two over his shoulders and one across his lap, and the buckle where they meet.
func _belts() -> void:
	var b := r.global_transform.orthonormalized().basis
	var chest := r.bone_moved("chest")
	var hips := r.bone_moved("pelvis")
	var c := chest.basis.orthonormalized()
	var h := hips.basis.orthonormalized()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("c4821c")
	mat.roughness = 0.92
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var buckle := hips * Vector3(0.0, 1.045, 0.215)
	for way: float in [1.0, -1.0]:
		var top := chest * Vector3(0.105 * way, 1.565, 0.035)
		_ribbon([[top - b.z * 0.17 + b.y * 0.42, b.z], [top - b.z * 0.15 + b.y * 0.12, b.z + b.y * 0.2], [top - c.z * 0.055 + c.y * 0.012, (c.y - c.z * 0.4)], [top, (c.y + c.z * 0.25)], [chest * Vector3(0.098 * way, 1.475, 0.165), (c.z + c.y * 0.6)],
			[chest * Vector3(0.078 * way, 1.33, 0.212), c.z], [chest * Vector3(0.050 * way, 1.20, 0.200), c.z], [buckle + h.x * 0.022 * way + h.y * 0.02, h.z]], mat)
		_ribbon([[buckle + h.x * 0.03 * way, h.z], [hips * Vector3(0.115 * way, 1.02, 0.190), (h.z + h.x * 0.35 * way)], [hips * Vector3(0.183 * way, 0.975, 0.095), (h.x * way + h.z * 0.4)],
			[hips * Vector3(0.192 * way, 0.915, 0.0), h.x * way], [r.global_transform.orthonormalized() * Vector3(0.175 * way, 0.40, -0.03), h.x * way]], mat)
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.066, 0.058, 0.016)
	m.mesh = box
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("9aa0a6")
	steel.metallic = 0.8
	steel.roughness = 0.35
	m.material_override = steel
	add_child(m)
	m.global_transform = Transform3D(h, buckle + h.z * 0.004)


## A strap through these points: [[where, which way is out], ...], in the world.
func _ribbon(pts: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curve := Curve3D.new()
	for i in pts.size():
		var before: Vector3 = pts[maxi(i - 1, 0)][0]
		var after: Vector3 = pts[mini(i + 1, pts.size() - 1)][0]
		var t := (after - before) / 6.0
		curve.add_point(pts[i][0], -t, t)
	var n := 0
	for i in pts.size() - 1:
		for j in 5:
			var u := j / 5.0
			if i == pts.size() - 2 and j == 4:
				u = 1.0
			var at := curve.sample(i, u)
			var on := curve.sample(i, minf(u + 0.05, 1.0)) - curve.sample(i, maxf(u - 0.05, 0.0))
			var out := ((pts[i][1] as Vector3).normalized().lerp((pts[i + 1][1] as Vector3).normalized(), u)).normalized()
			var side := on.normalized().cross(out).normalized() * STRAP * 0.5
			for v in [at - side, at + side]:
				st.set_normal(out)
				st.add_vertex(v)
			if n > 0:
				for k in [0, 1, 2, 2, 1, 3]:
					st.add_index((n - 1) * 2 + k)
			n += 1
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	add_child(m)
	m.global_transform = Transform3D.IDENTITY
