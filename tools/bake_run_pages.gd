extends Node
## Takes the pictures of RunPage and RunMap (assets/models/run_page_*.webp):
## the ink at twice the size, then the paper around it with run_page.gdshader.
## Needs a window:
##   KINDS=pad,door godot --path . --rendering-driver opengl3 res://tools/bake_run_pages.tscn
## KINDS: which ones, or all of them. K: pixels a unit of the page.

func _ready() -> void:
	var kinds := OS.get_environment("KINDS").split(",", false)
	if kinds.is_empty():
		kinds = PackedStringArray(RunPage.KINDS)
	var k := maxf(float(OS.get_environment("K")), 0.0)
	if k == 0.0:
		k = 1.8
	for kind: String in kinds:
		var units: Vector2 = RunPage.SHEETS[kind].size
		var page: RunPage = RunMap.new() if kind == "map" else RunPage.new()
		page.kind = kind
		page.size = units * k * 2.0
		var ink := await _taken(page)
		ink.generate_mipmaps()
		var paper := ColorRect.new()
		paper.size = units * k
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/ridge/run/run_page.gdshader")
		m.set_shader_parameter("ink", ImageTexture.create_from_image(ink))
		m.set_shader_parameter("grime", load(VetKit.GRIME))
		var looks := RunPage.looks(kind)
		for what: String in looks:
			m.set_shader_parameter(what, looks[what])
		paper.material = m
		var done := await _taken(paper)
		done.convert(Image.FORMAT_RGBA8)
		done.save_webp("res://assets/models/run_page_%s.webp" % kind, true, 0.86)
		print("BAKED ", kind, " ", done.get_size())
	get_tree().quit()


func _taken(what: Control) -> Image:
	var v := SubViewport.new()
	v.size = Vector2i(what.size)
	v.disable_3d = true
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	v.add_child(what)
	add_child(v)
	for i in 2:
		await RenderingServer.frame_post_draw
	var out := v.get_texture().get_image()
	v.queue_free()
	return out
