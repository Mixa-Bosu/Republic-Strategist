class_name RunWetSheet
extends MeshInstance3D
## The sergeant's report as Rook has carried it: one page, folded twice and wet
## through, so that it hangs like cloth and what is written on it has run. Its
## middle is at the origin; +y is the top of it, and it is read from +z.
##
##   s.fold = 1.0       folded: the lower left quarter of it, the writing inside
##   s.fold = 0.5       open to the side, still folded over
##   s.fold = 0.0       open
##   s.limp = 1.0       its free ends hang down

const NU := 12
const NV := 16
const GAP := 0.0011              # how far apart two layers of it lie
const THROUGH := 0.38            # how much of the writing one sees from behind

var fold := 1.0
var limp := 0.0
var _made := Vector2(-1, -1)
var _faces: Array[Material] = []


func _init() -> void:
	name = "Report"
	var front := RunDesk.paper(Color(0.86, 0.84, 0.78), RunDesk.REPORT, 1.0).duplicate() as StandardMaterial3D
	var back := RunDesk.paper(Color("b3a98d"), "", 1.0).duplicate() as StandardMaterial3D
	# (wet as it is, the writing shows through on its blank side)
	var little := Gradient.new()
	little.colors = PackedColorArray([Color(THROUGH, 0, 0), Color(THROUGH, 0, 0)])
	var mask := GradientTexture1D.new()
	mask.gradient = little
	back.detail_enabled = true
	back.detail_albedo = front.albedo_texture
	back.detail_mask = mask
	back.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	_faces = [front, back]
	for m: StandardMaterial3D in _faces:
		m.cull_mode = BaseMaterial3D.CULL_BACK
	shape()


## Where a point of the page is now, u from its left edge, v from its top.
func at(u: float, v: float) -> Vector3:
	var x := (u - 0.5) * RunDesk.PAGE.x
	var y := (0.5 - v) * RunDesk.PAGE.y
	var z := 0.0
	# the top half comes down over the lower one, then the right half over the left
	var a := smoothstep(0.0, 0.5, fold) * PI * 0.996
	var b := smoothstep(0.5, 1.0, fold) * PI * 0.996
	if y > 0.0:
		var far := y
		y = far * cos(a)
		z = far * sin(a) + GAP * smoothstep(0.5, 1.0, a / PI) * minf(1.0, far * 60.0)
	# (it hangs over whatever holds it by its two sides)
	var sag := limp * (1.0 - smoothstep(0.0, 0.5, fold))
	z -= sag * 0.030 * (1.0 - pow(absf(u - 0.5) * 2.0, 2.0)) * lerpf(0.6, 1.0, v)
	if v < 0.3:
		z -= sag * 0.055 * pow((0.3 - v) / 0.3, 2.0)
		y -= sag * 0.020 * pow((0.3 - v) / 0.3, 2.0)
	z += 0.0022 * sin(u * 9.0 + v * 5.0) * (1.0 - fold)
	if x > 0.0:
		var side := x
		x = side * cos(b) - z * sin(b)
		z = side * sin(b) + z * cos(b) + GAP * 2.2 * smoothstep(0.5, 1.0, b / PI) * minf(1.0, side * 60.0)
	return Vector3(x, y, z)


func shape() -> void:
	var now := Vector2(fold, limp)
	if now.distance_to(_made) < 0.0005:
		return
	_made = now
	var both := ArrayMesh.new()
	for i in 2:
		var side := RunDesk.grid(NU, NV, at, _faces[i], Rect2(0, 0, 1, 1), i == 1).surface_get_arrays(0)
		side[Mesh.ARRAY_TEX_UV2] = side[Mesh.ARRAY_TEX_UV]
		both.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, side)
		both.surface_set_material(i, _faces[i])
	mesh = both
