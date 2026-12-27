class_name GroundScars
extends RefCounted
## What the fighting does to the ground (v0.62): craters, burnt patches and
## tread marks, drawn into one picture that the ground shader reads
## (red = burnt, green = height, blue = fresh broken earth). Old ones are
## there when you land; stamp() adds a new one at any time, for the price of
## one small texture upload.

const SHEET := "res://assets/ground/scars.png"
const PIX := 1024                 # the picture, square
const WIDE := 66.0                # metres it covers, centred on the field
const TILE := 256
## Kind -> which tiles of the sheet.
## (the old ones have had wind and rain on them: shallower, paler, no edge)
const KINDS := {"crater": [0, 1, 2], "scorch": [3, 4], "treads": [5], "old_crater": [6, 7, 8], "old_scorch": [9, 10, 11]}

static var _tiles := []

var _img: Image
var _tex: ImageTexture


func _init() -> void:
	_img = Image.create(PIX, PIX, false, Image.FORMAT_RGBA8)
	_img.fill(Color(0.0, 0.5, 0.0, 1.0))
	_tex = ImageTexture.create_from_image(_img)
	if _tiles.is_empty() and ResourceLoader.exists(SHEET):
		var sheet: Image = (load(SHEET) as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.clear_mipmaps()
		sheet.convert(Image.FORMAT_RGBA8)
		for i in sheet.get_width() / TILE:
			_tiles.append(sheet.get_region(Rect2i(i * TILE, 0, TILE, TILE)))


func texture() -> Texture2D:
	return _tex


## A mark on the ground at p (world), `size` metres across. kind: "crater",
## "scorch" or "treads" (which run along x, or along z when `turn` is odd).
func stamp(p: Vector3, size: float, kind := "scorch", turn := -1, now := true) -> void:
	if _tiles.is_empty():
		return
	var pick: Array = KINDS.get(kind, KINDS.scorch)
	var which: int = pick[randi() % pick.size()]
	var t := (_tiles[which if which < _tiles.size() else which % 5] as Image).duplicate() as Image
	var q := turn if turn >= 0 else randi() % 4
	for i in q % 4:
		t.rotate_90(CLOCKWISE)
	if turn < 0 and randi() % 2 == 0:
		t.flip_x()
	var px := clampi(int(size / WIDE * PIX), 6, 400)
	t.resize(px, px, Image.INTERPOLATE_BILINEAR)
	var at := Vector2i(int((p.x / WIDE + 0.5) * PIX), int((p.z / WIDE + 0.5) * PIX)) - Vector2i(px, px) / 2
	_img.blend_rect(t, Rect2i(0, 0, px, px), at)
	if now:
		_tex.update(_img)


## A battlefield that has been fought over: shell craters and burns all over,
## fewer where the grass grows, tread marks on open ground.
func old_war(rng: RandomNumberGenerator, half: Vector2, craters: int, burns: int, treads: int) -> void:
	for i in treads:
		var along := rng.randi() % 2
		var at := Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
		for k in rng.randi_range(3, 6):
			var s := 3.6
			stamp(Vector3(at.x + (k * s * 0.8 if along == 0 else 0.0), 0, at.y + (k * s * 0.8 if along == 1 else 0.0)), s, "treads", along, false)
	for i in craters:
		# (big ones off the field: on it a man has to look like he can cross)
		var p := Vector3(rng.randf_range(-1.5, 1.5) * half.x, 0, rng.randf_range(-1.5, 1.5) * half.y)
		var inside := absf(p.x) < half.x and absf(p.z) < half.y
		stamp(p, rng.randf_range(1.3, 2.4) if inside else rng.randf_range(2.6, 6.5), "crater" if i % 4 == 0 else "old_crater", -1, false)
	for i in burns:
		stamp(Vector3(rng.randf_range(-1.3, 1.3) * half.x, 0, rng.randf_range(-1.3, 1.3) * half.y), rng.randf_range(1.4, 4.2), "scorch" if i % 4 == 0 else "old_scorch", -1, false)
	_tex.update(_img)
