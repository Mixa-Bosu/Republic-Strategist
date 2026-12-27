class_name VetMen
extends RefCounted
## The people in the Christophsis chapter as figures: the two you brought and
## your pilot (whoever they are), white with Stew's flour, with or without a
## space respirator on their backs; and the people of the town.
##
## The men have roles, not names: "first", "second" and "pilot" until the lift,
## then also "mate" (the one who got the respirator) and "lost". Veteran.man()
## says who that is. With no chapter running (a test) they are Halves, Dumpling
## and a pilot with only a number.

const TALL := 1.83

## Flour over the paint: thickest on what faces up, patchy elsewhere, never on
## the black parts (his visor, the body suit).
const FLOUR := "shader_type spatial; render_mode blend_mix, depth_draw_never; uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap; uniform sampler2D own : source_color, filter_linear_mipmap; uniform float k; uniform float sc; varying vec3 p; varying vec3 n; varying vec3 wn; void vertex() { p = VERTEX; n = NORMAL; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); } void fragment() { vec3 w = pow(abs(normalize(n)), vec3(4.0)); w /= w.x + w.y + w.z; vec3 q = p * sc; float a = dot(texture(g, q.zy).rgb * w.x + texture(g, q.xz).rgb * w.y + texture(g, q.xy).rgb * w.z, vec3(0.333)); float m = dot(textureLod(g, vec2(0.5), 10.0).rgb, vec3(0.333)); float d = smoothstep(0.62, 1.25, a / m + 0.32 * wn.y); vec3 o = texture(own, UV).rgb; float lit = smoothstep(0.10, 0.32, max(o.r, max(o.g, o.b))); ALBEDO = vec3(0.80, 0.785, 0.75); ROUGHNESS = 1.0; SPECULAR = 0.05; ALPHA = clamp(d * k, 0.0, 1.0) * mix(0.12, 1.0, lit); }"


## A look with one part of it changed: look_with(look, "back", "radio").
static func look_with(look: String, key: String, value: String) -> String:
	if not look.begins_with("clone_unassigned:"):
		return look
	var b: Dictionary = Bodygroups.decode(look.trim_prefix("clone_unassigned:"))
	b[key] = value if not value in ["true", "false"] else value == "true"
	return "clone_unassigned:" + Bodygroups.encode(b)


## How one of them looks. role: "first", "second", "pilot", "mate", "lost", or
## the id of anybody in the cast. Always with his helmet on: it's a mining town.
static func look(role: String) -> String:
	var t: Dictionary = Veteran.man(role)
	if t.is_empty():
		return Cast.look_of(role, true)
	var l := Cast.look_of(String(t.cast), true) if String(t.get("cast", "")) != "" else TrooperRig.look_for(t)
	return look_with(l, "helmet", "true")


## One of them, standing. opts: flour 0 to 1 (0.45) · gun false · pack false (the
## space respirator on his back, its tubes in his helmet) · hoses true · at,
## yaw · pistol true (with gun: a DC-17) · set "hub" or "loco" (which moves he has).
static func make(up: Node3D, role: String, opts := {}) -> TrooperRig:
	var l := look(role)
	if opts.get("pack", false):
		l = look_with(l, "back", "radio")
	if opts.get("pistol", false):          # (a DC-17, and its holster: TrooperRig.carry says where it is)
		l = look_with(look_with(l, "gun", "dc17"), "holster", "true")
	var r := TrooperRig.create(TALL, Color.WHITE, l, opts.get("gun", false))
	r.anim_set = String(opts.get("set", "hub"))
	up.add_child(r)
	r.position = opts.get("at", Vector3.ZERO)
	r.rotation_degrees.y = opts.get("yaw", 0.0)
	dress(r, opts)
	return r


static func dress(r: TrooperRig, opts := {}) -> void:
	if opts.get("pack", false):
		respirator(r, opts.get("hoses", true))
	var k := float(opts.get("flour", 0.45))
	if k > 0.0:
		flour(r, k)


## The space respirator: the backpack with the tubes, in the ship's plain paint.
static func respirator(r: Node3D, hoses := true) -> void:
	for mi: MeshInstance3D in r.find_children("radio_*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("radio_hoses"):
			mi.visible = hoses
		for i in mi.mesh.get_surface_count():
			var was := mi.get_active_material(i)
			if was is BaseMaterial3D:
				var m := was.duplicate() as BaseMaterial3D
				m.albedo_texture = load("res://assets/models/unassigned_radio_pack.jpg")
				mi.set_surface_override_material(i, m)


## A respirator by itself: on a floor, over a shoulder, pushed up through a hole.
static func pack(up: Node3D, at := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var b := Bodygroups.DEFAULT.duplicate()
	b.armour = "trooper"
	b.helmet = true
	b.back = "radio"
	var r := TrooperRig.create(TALL, Color.WHITE, "clone_unassigned:" + Bodygroups.encode(b), false)
	up.add_child(r)
	respirator(r)
	var n := r.take_off("back")
	r.queue_free()
	if n == null:
		return null
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	return n


static func flour(r: Node3D, k := 0.8) -> void:
	for x in r.find_children("*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		var n := String(m.name).to_lower()
		if m.mesh == null or n.contains("hair") or n.contains("visor") or n.contains("glass"):
			continue
		for i in m.mesh.get_surface_count():
			var o := m.get_active_material(i)
			if not o is BaseMaterial3D or (o as BaseMaterial3D).albedo_texture == null:
				continue
			var c := o.duplicate() as BaseMaterial3D
			c.next_pass = CineKit.shader_mat(FLOUR, {"g": load(VetKit.GRIME), "own": (o as BaseMaterial3D).albedo_texture, "k": k,
				"sc": 1.4 / maxf(m.get_aabb().size.y, 0.01)})
			m.set_surface_override_material(i, c)


## Somebody of the town (the one civilian figure the game has), in clothes of
## his own colour. which: 0 to 5.
const CLOTHES := ["8f8a92", "a08a78", "6d7a86", "8a7f6c", "7b6a72", "9a948a"]

static func civilian(up: Node3D, at: Vector3, yaw := 0.0, which := 0) -> TrooperRig:
	var r := TrooperRig.create(1.72 + 0.03 * (which % 3), Color.WHITE, "scientist", false)
	r.anim_set = "hub"
	up.add_child(r)
	r.position = at
	r.rotation_degrees.y = yaw
	for m in r.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var q := m.get_active_material(i) as BaseMaterial3D
			if q and q.albedo_texture and q.albedo_texture.resource_path.ends_with("scientist_0.jpg"):
				var n := q.duplicate() as BaseMaterial3D
				n.albedo_color = Color(CLOTHES[which % CLOTHES.size()])
				m.set_surface_override_material(i, n)
	return r
