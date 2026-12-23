class_name Portraits
extends RefCounted
## Headshots for the Armoury: the picture from your clone army tracker when
## the export has one, else null (his 3D portrait is there for that).

static var _cache := {}


static func of(t: Dictionary) -> Texture2D:
	var pic: String = t.get("pic", "")
	if pic != "":
		var key := str(pic.hash())
		if _cache.has(key):
			return _cache[key]
		var comma := pic.find(",")
		if comma != -1:
			var bytes := Marshalls.base64_to_raw(pic.substr(comma + 1))
			var img := Image.new()
			var err := img.load_jpg_from_buffer(bytes) if pic.begins_with("data:image/jpeg") else img.load_png_from_buffer(bytes)
			if err != OK:
				err = img.load_webp_from_buffer(bytes)
			if err == OK:
				var tex := ImageTexture.create_from_image(img)
				_cache[key] = tex
				return tex
	return null
