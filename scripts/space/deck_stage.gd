class_name DeckStage
extends RefCounted
## A picture of the inside of a ship you could board, taken of the real deck
## (ShipDeck.build, the one you fight on) with the roof off. The boarding card
## shows it as a hologram (DeckChart). It is taken once per ship and kept; the
## deck itself is thrown away again.
##
## Building a deck is work, so it goes a few milliseconds a frame, after its
## files have been read in the background (FILES: the shuttle alone is a frozen
## second or two otherwise).

const WIDE := 1500            # pixels across
const PITCH := 52.0           # how steeply you look down on her
const FOV := 16.0
const KEEP := 6               # pictures kept (4 MB each)
const A_FRAME := 6000         # microseconds of building in one frame

const FILES := ["res://assets/models/attack_shuttle.glb", "res://assets/models/hallway_kit.glb", "res://assets/models/hallway_kit_extras.glb",
	"res://assets/env/props/lab.glb", "res://assets/env/field/droid_rack.glb", "res://assets/env/props/ship/servers.glb",
	"res://assets/ship/paint_albedo.jpg", "res://assets/ship/paint_rough.jpg", "res://assets/ship/paint_normal.jpg"]

static var _held := []        ## what has been read, until let_go()
static var _shots := {}       ## key -> {tex, cam, tan, aspect, plan, gain}
static var _busy := {}        ## key -> true while one is being taken


static func key_of(d: Dictionary) -> String:
	return "%d %s %s" % [DeckPlans.seed_of(d), String(d.get("kind", "")), DeckPlans.habit(d)]


## Her picture if there is one already, or {}.
static func ready_of(d: Dictionary) -> Dictionary:
	return _shots.get(key_of(d), {})


## Nobody is looking at decks any more.
static func let_go() -> void:
	_held.clear()


## Takes her picture (a good few frames), or hands over the one there is.
## {} if nobody is looking at her any more: looking() is asked as it goes on.
static func shoot(d: Dictionary, host: CanvasItem, looking: Callable) -> Dictionary:
	var key := key_of(d)
	while _busy.has(key):
		await host.get_tree().process_frame
	if _shots.has(key):
		return _shots[key]
	_busy[key] = true
	var shot: Dictionary = await _take(d, host, looking)
	_busy.erase(key)
	if not is_instance_valid(host) or not host.is_visible_in_tree():
		let_go()               # (closed while the files were still coming in)
	if shot.has("tex"):
		while _shots.size() >= KEEP:
			_shots.erase(_shots.keys()[0])
		_shots[key] = shot
		return shot
	return {}


static func _take(d: Dictionary, host: CanvasItem, looking: Callable) -> Dictionary:
	var tree := host.get_tree()
	var gone := func() -> bool: return not is_instance_valid(host) or not looking.call()
	var plan := ShipDeck.of(d)
	var files := FILES + ["res://assets/models/%s.glb" % String(DeckLook.look(plan).craft)]
	if plan.cover.values().has("bunk"):
		files.append("res://assets/env/props/ship/bunk.glb")
	if plan.props.any(func(e): return e.kind == "container"):
		files.append("res://assets/env/field/full_container.glb")
	var asked := []
	for f in files:
		if ResourceLoader.exists(f) and ResourceLoader.load_threaded_request(f) == OK:
			asked.append(f)
	for f in asked:
		while ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		_held.append(ResourceLoader.load_threaded_get(f))
	if gone.call():
		return {}
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	host.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var cam := Camera3D.new()
	cam.fov = FOV
	cam.far = 900.0
	vp.add_child(cam)
	var shot := _frame(plan, cam)
	var env := DeckLook.environment(plan)
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.glow_enabled = false
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("aab8e0")
	sun.light_energy = 0.5
	sun.rotation_degrees = Vector3(-60, 30, 0)
	vp.add_child(sun)
	# (Drawn as small as a stamp while she's built: every new material is made
	# ready in the frame it arrives in, not all of them in the last one.)
	vp.size = Vector2i(96, 40)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var t := Time.get_ticks_usec()
	for step in _steps(plan, root):
		step.call()
		if Time.get_ticks_usec() - t > A_FRAME:
			await tree.process_frame
			if gone.call():
				vp.queue_free()
				return {}
			t = Time.get_ticks_usec()
	for l in root.find_children("*", "Label3D", true, false):
		(l as Label3D).hide()
	for r in root.find_children("Ring", "MeshInstance3D", true, false):
		(r as MeshInstance3D).scale = Vector3(1.35, 1.0, 1.35)
	await tree.process_frame
	if gone.call():
		vp.queue_free()
		return {}
	vp.size = Vector2i(WIDE, roundi(WIDE / float(shot.aspect)))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return {}
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return {}
	# (A pale ship in warm light glows more than a dark one: evened out.)
	var light := 0.0
	var full := 0.0
	for x in range(0, img.get_width(), 24):
		for y in range(0, img.get_height(), 24):
			var c := img.get_pixel(x, y)
			light += (c.r * 0.35 + c.g * 0.5 + c.b * 0.15) * c.a
			full += c.a
	shot.gain = clampf(0.2 / maxf(light / maxf(full, 0.01), 0.01), 0.6, 1.5)
	img.generate_mipmaps()
	shot.tex = ImageTexture.create_from_image(img)
	shot.plan = plan
	return shot


## Building her, piece by piece. What you only find out aboard is left out: no
## loose crates, no barricades, no strongboxes, no droids.
static func _steps(plan: Dictionary, root: Node3D) -> Array:
	var out := []
	var bare := plan.duplicate()
	for k in ["pieces", "doors", "props", "lamps", "rooms"]:
		bare[k] = []
	var some := func(k: String, what: Array) -> Dictionary:
		var p := bare.duplicate()
		p[k] = what
		return p
	for e in plan.pieces:
		out.append(func(): ShipDeck.build(some.call("pieces", [e]), root))
	for e in plan.doors:
		out.append(func(): ShipDeck.build(some.call("doors", [e]), root))
	for e in plan.rooms:
		out.append(func(): DeckLook.dress(some.call("rooms", [e]), root, null))
	out.append(func(): DeckLook.dress(some.call("lamps", plan.lamps), root, null))
	for e in plan.props:
		if e.kind != "loot":
			out.append(func(): DeckLook.dress(some.call("props", [e]), root, _shuttle() if e.kind == "laat" else null))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for c in plan.cover:
		if not String(plan.cover[c]) in ["none", "barrier"]:
			out.append(func():
				var n := DeckLook.make_cover(plan, c, rng)
				n.position = ShipDeck.tile_pos(plan, Vector2(c))
				root.add_child(n))
	return out


## Your shuttle, in one pale colour: she is where you start, and has to be a
## clear shape on the deck when she's no bigger than a fingernail.
static func _shuttle() -> Node3D:
	var ship := DeckLook.parked_shuttle()
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.95, 0.95, 0.95)
	pale.emission_enabled = true
	pale.emission = Color(0.16, 0.16, 0.16)
	for m in ship.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = pale
	return ship


## Puts the camera where the deck just fills the picture.
static func _frame(plan: Dictionary, cam: Camera3D) -> Dictionary:
	var w := (float(plan.cols) + 1.6) * ShipDeck.TILE * 0.5
	var h := (float(plan.rows) + 1.6) * ShipDeck.TILE * 0.5
	var dir := Vector3(0, sin(deg_to_rad(PITCH)), cos(deg_to_rad(PITCH)))
	var dist := w * 9.0
	var aim := Vector3.ZERO
	var tall := tan(deg_to_rad(FOV) * 0.5)
	var half := Vector2.ONE
	for i in 4:
		cam.look_at_from_position(aim + dir * dist, aim)
		var inv := cam.transform.affine_inverse()
		var lo := Vector2(INF, INF)
		var hi := -lo
		for c in [Vector3(-w, 0, -h), Vector3(w, 0, -h), Vector3(-w, 0, h), Vector3(w, 0, h), Vector3(-w, 1.6, -h), Vector3(w, 1.6, -h)]:
			var q: Vector3 = inv * c
			var s := Vector2(q.x, q.y) / -q.z
			lo = lo.min(s)
			hi = hi.max(s)
		aim += cam.basis.y * (lo.y + hi.y) * 0.5 * dist
		half = (hi - lo) * 0.5
		dist *= half.y / tall
	return {"cam": cam.transform, "tan": tall, "aspect": half.x / half.y}


## Where a spot on the deck is in the picture (0 to 1 both ways).
static func spot(shot: Dictionary, tile: Vector2, up := 0.0) -> Vector2:
	var q: Vector3 = (shot.cam as Transform3D).affine_inverse() * (ShipDeck.tile_pos(shot.plan, tile) + Vector3(0, up, 0))
	var s := Vector2(q.x, q.y) / -q.z / float(shot.tan)
	return Vector2(0.5 + 0.5 * s.x / float(shot.aspect), 0.5 - 0.5 * s.y)
