class_name DotBoard
extends MeshInstance3D
## A board of small round lamps, each a dot of a letter: what stands on it can
## change while you look. Local axes: +z towards whoever reads it.
##
##   var b := DotBoard.make(Vector2(0.66, 0.98), Vector2i(60, 89))
##   b.write([["CELLS", 50, 1, Color.WHITE], ["0/7", 62, 3, Color.WHITE]])

const FACES := {" ": "00000000000000", "A": "0E11111F111111", "B": "1E11111E11111E", "C": "0E11101010110E", "D": "1E11111111111E",
	"E": "1F10101E10101F", "F": "1F10101E101010", "G": "0E11101711110F", "H": "1111111F111111", "I": "0E04040404040E", "J": "0702020202120C",
	"K": "11121418141211", "L": "1010101010101F", "M": "111B1515111111", "N": "11111915131111", "O": "0E11111111110E", "P": "1E11111E101010",
	"Q": "0E11111115120D", "R": "1E11111E141211", "S": "0F10100E01011E", "T": "1F040404040404", "U": "1111111111110E", "V": "11111111110A04",
	"W": "1111111515150A", "X": "11110A040A1111", "Y": "1111110A040404", "Z": "1F01020408101F", "0": "0E11131519110E", "1": "040C040404040E",
	"2": "0E11010204081F", "3": "1F02040201110E", "4": "02060A121F0202", "5": "1F101E0101110E", "6": "0608101E11110E", "7": "1F010204080808",
	"8": "0E11110E11110E", "9": "0E11110F01020C", "/": "00010204081000", "-": "0000001F000000", ":": "000C0C000C0C00",
	"▲": "0000040E1F0000", "▼": "00001F0E040000"}

const LIGHT := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D dots : source_color, filter_nearest, repeat_disable;
uniform sampler2D soft : source_color, filter_linear, repeat_disable;
uniform vec2 many = vec2(60.0, 89.0);
uniform vec4 room : source_color = vec4(1.0);
uniform float power = 1.7;
void fragment() {
	vec2 q = UV * many;
	vec2 c = fract(q) - 0.5;
	float r = length(c);
	vec3 on = texture(dots, (floor(q) + 0.5) / many).rgb;
	vec3 near = texture(soft, UV).rgb;
	float far = smoothstep(0.25, 0.7, max(fwidth(q.x), fwidth(q.y)));
	float cap = smoothstep(0.47, 0.36, r);
	float lit = max(on.r, max(on.g, on.b));
	vec3 one = on * cap * (0.55 + 0.75 * exp(-r * r * 14.0)) + vec3(0.35) * lit * exp(-r * r * 26.0);
	vec3 dead = vec3(0.012, 0.014, 0.018) + vec3(0.045, 0.050, 0.060) * cap * (1.0 + 1.5 * smoothstep(0.22, 0.0, length(c + vec2(0.14, 0.14))));
	vec3 col = mix(one, on * 0.62, far) * power + mix(dead, vec3(0.040, 0.045, 0.053), far) * (1.0 - lit);
	ALBEDO = (col + near * 0.10) * room.rgb;
}
"

var _many := Vector2i.ZERO
var _lit: ShaderMaterial


static func make(size: Vector2, many: Vector2i) -> DotBoard:
	var b := DotBoard.new()
	b.name = "DotBoard"
	b._many = many
	b.mesh = RangeKit.quad(size, Rect2(0, 0, 1, 1))
	b._lit = LampKit.know(CineKit.shader_mat(LIGHT, {"many": Vector2(many)}), true, false, false)
	b.material_override = b._lit
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.write([])
	return b


## `lines`: [text, how many dots from the top, dots to a dot, colour], each in the
## middle (or from this many dots in, with a fifth).
func write(lines: Array) -> void:
	var im := Image.create_empty(_many.x, _many.y, false, Image.FORMAT_RGB8)
	for l: Array in lines:
		var text: String = String(l[0]).to_upper()
		var k: int = l[2]
		var x0: int = l[4] if l.size() > 4 else (_many.x - (text.length() * 6 - 1) * k) / 2
		for i in text.length():
			var face: String = FACES.get(text[i], FACES[" "])
			for row in 7:
				var bits := face.substr(row * 2, 2).hex_to_int()
				for col in 5:
					if bits & (16 >> col):
						im.fill_rect(Rect2i(x0 + (i * 6 + col) * k, int(l[1]) + row * k, k, k), l[3])
	var t := ImageTexture.create_from_image(im)
	_lit.set_shader_parameter("dots", t)
	_lit.set_shader_parameter("soft", t)
