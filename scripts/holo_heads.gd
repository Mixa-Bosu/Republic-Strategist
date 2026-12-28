class_name HoloHeads
extends RefCounted
## Little blue hologram busts of the clones for the glass UI (the gunship's
## seats, the squad in a ground battle). Each model is photographed once off
## screen, kept as a grey picture and tinted by whoever shows it.

const BLUE := Color(0.62, 0.95, 1.25)
const HURT := Color(1.3, 0.62, 0.55)
const DOWN := Color(0.5, 0.55, 0.62)
const PX := 132
const DROID := "droid"       ## {"cast": DROID}: the tactical droid (the droid admirals)

static var _done := {}       # look -> ImageTexture
static var _waiting := {}    # look -> [TextureRect, ...]


## A bust of a trooper, px by px.
static func bust(t: Dictionary, px: int, tint := BLUE) -> TextureRect:
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate = tint
	var look := TrooperRig.look_for(t) if String(t.get("cast", "")) != DROID else DROID
	if _done.has(look):
		r.texture = _done[look]
	elif _waiting.has(look):
		_waiting[look].append(r)
	else:
		_waiting[look] = [r]
		_shoot(look)
	return r


## Is his picture there already, or on its way? (A new one is a rig to set up:
## whoever wants a dozen of them asks for one at a time, DeckMap.)
static func has(t: Dictionary) -> bool:
	var look := TrooperRig.look_for(t) if String(t.get("cast", "")) != DROID else DROID
	return _done.has(look) or _waiting.has(look)


static func _shoot(look: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	tree.root.add_child.call_deferred(vp)
	var rig: TrooperRig = null
	if look == DROID:
		CastPortrait.stage_officer(vp)
	else:
		rig = CastPortrait.stage(vp, look, "head")
	# A few frames so his pose and textures have settled. Every one of them is
	# held at the same moment of the same idle, or each bust would be caught
	# looking a different way (Casper).
	for i in 8:
		await tree.process_frame
		if is_instance_valid(rig):
			rig.hold_still()
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		_waiting.erase(look)
		return
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(1.9 if look == DROID else (3.0 if LiveLooks.is_general(look) else 1.25), 1.1, 0.0)      # (dark cloth, white armour)
	_done[look] = ImageTexture.create_from_image(img)
	for r in _waiting.get(look, []):
		if is_instance_valid(r):
			r.texture = _done[look]
	_waiting.erase(look)
