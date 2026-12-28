extends Node
## A picture of the canyon on Anaxes all the way round from the war room's
## window, six ways: OUT/pano_<n>.png, and what of it is open sky, open_<n>.png. Then tools/canyon_view.py makes one of them.
##   OUT=/tmp/x PX=2048 godot --path . res://tools/canyon_view.tscn
class Bare extends "res://scripts/live/places/canyon.gd":
	var hers: Array = []
	func _mixoo() -> void:
		var n := get_child_count()
		super()
		for i in range(n, get_child_count()):
			hers.append(get_child(i))
const WAYS := {"f": Vector3(0, 0, -1), "r": Vector3(1, 0, 0), "b": Vector3(0, 0, 1), "l": Vector3(-1, 0, 0), "u": Vector3(0, 1, 0), "d": Vector3(0, -1, 0)}
func _ready() -> void:
	var px := int(OS.get_environment("PX")) if OS.get_environment("PX") != "" else 1024
	var p := Bare.new()
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(p)
	p.build([])
	var env: Environment = p.env
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = float(OS.get_environment("EXP")) if OS.get_environment("EXP") != "" else 0.95


	env.background_energy_multiplier *= 0.5      # (or the sky by the sun is all white)
	env.adjustment_enabled = false
	env.glow_enabled = false
	var w := WorldEnvironment.new()
	w.environment = env
	vp.add_child(w)
	for n: Node in p.hers:
		var all := n.find_children("*", "GeometryInstance3D", true, false)
		all.append(n)
		for m in all:
			if m is GeometryInstance3D:
				(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for l in p._lamps:
		l.visible = false
	p.sun.directional_shadow_max_distance = 220.0
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.far = 1500.0
	cam.near = 0.3
	vp.add_child(cam)
	# (where the war room is in her: forward, high up; -z is the way she points)
	var ship: Transform3D = (p._ship as Node3D).global_transform.orthonormalized()
	var eye := ship * Vector3(0.0, 7.0, -30.0)
	cam.make_current()
	for what in ["pano", "open"]:
		if what == "open":
			# (and once more with everything green that isn't rock or sand: the .py
			# has to know where the canyon opens)
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0, 1, 0)
			env.background_energy_multiplier = 1.0
			env.fog_enabled = false
		for k: String in WAYS:
			var d: Vector3 = ship.basis * (WAYS[k] as Vector3)
			var up: Vector3 = Vector3.UP if absf(d.y) < 0.5 else ship.basis * Vector3(0, 0, 1) * signf(d.y)
			cam.look_at_from_position(eye, eye + d, up)
			for i in 3:
				await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(OS.get_environment("OUT") + "/%s_%s.png" % [what, k])
	get_tree().quit()
