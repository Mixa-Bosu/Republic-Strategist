class_name CrewKeys
extends RefCounted
## A movement laid down as a list of moments, [when, x, y, z ...], and what lies
## between them (CrewBroom, CrewBench).

## Smoothly through all of them, and never past one: at a key where it turns
## back, or that it stays at, it comes to rest.
static func one(keys: Array, at: float, n := 1) -> float:
	if at <= float(keys[0][0]):
		return keys[0][n]
	for i in range(1, keys.size()):
		if at > float(keys[i][0]):
			continue
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		var long := float(b[0]) - float(a[0])
		var s := (at - float(a[0])) / long
		var goes := (float(b[n]) - float(a[n])) / long
		var before := (float(a[n]) - float(keys[i - 2][n])) / (float(a[0]) - float(keys[i - 2][0])) if i > 1 else 0.0
		var after := (float(keys[i + 1][n]) - float(b[n])) / (float(keys[i + 1][0]) - float(b[0])) if i < keys.size() - 1 else 0.0
		var m0 := 2.0 * before * goes / (before + goes) if before * goes > 0.0 else 0.0
		var m1 := 2.0 * goes * after / (goes + after) if goes * after > 0.0 else 0.0
		var s2 := s * s
		var s3 := s2 * s
		return (2.0 * s3 - 3.0 * s2 + 1.0) * float(a[n]) + (s3 - 2.0 * s2 + s) * long * m0 + (3.0 * s2 - 2.0 * s3) * float(b[n]) + (s3 - s2) * long * m1
	return keys[-1][n]


static func at(keys: Array, at: float) -> Vector3:
	return Vector3(one(keys, at, 1), one(keys, at, 2), one(keys, at, 3))
