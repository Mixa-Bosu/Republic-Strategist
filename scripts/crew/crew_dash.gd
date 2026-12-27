class_name CrewDash
extends RefCounted
## One of the crew comes over at a run, because of what you're saying to
## somebody else (Casper, Dec 25, on Dumpling, who had a word in your talk with
## the cook from another room: "make him run over or something").
##
## CrewWalk has men who walk. This is the one who doesn't: CrewWalk.run_over
## starts him off where you can't see him, far enough away to come in at a run,
## and from then on this moves him a step a frame until he stands next to you.
## It runs the way LiveMan does, in his own run (CrewLife.RUNNERS, CrewRun).

const CrewRun := preload("res://scripts/crew/crew_run.gd")
const PACE := 3.1             # m/s, give or take what's his own
const PUSH := 6.0             # m/s2 he gets going with
const BRAKE := 3.2
const VEER := 5.5             # rad/s he can turn
const FROM := 9.5             # metres of his way he does at a run: from further off he starts here
const BESIDE := 1.35          # and metres from you where he stops

var walk: CrewWalk
var m: CrewWalk.Man
var _run: SkeletonModifier3D
var _on := false              # he's in the run, not the last steps at a walk
var _beat := 0.0


func _init(w: CrewWalk, who: CrewWalk.Man) -> void:
	walk = w
	m = who
	_run = CrewRun.on_rig(m.rig, m.body)
	_run.way = CrewLife.runner(m.id)
	m.speed = PACE * 0.8        # (he was running before you heard him)
	_set_clip(true, 0.0)


## Where he'd stop: at your side, the side he comes from if there's room,
## facing you.
static func place_for(plan: CrewPaths, you: Vector3, other: Vector3, from: Vector2) -> Dictionary:
	var at := Vector2(you.x, you.z)
	var ahead := (Vector2(other.x, other.z) - at).normalized()
	var side := Vector2(-ahead.y, ahead.x)
	if side.dot(from - at) < 0.0:
		side = -side
	for turn in [0.0, 0.35, -0.35, 0.7, -0.7, PI, PI - 0.35, PI + 0.35]:
		var p := at + side.rotated(turn) * BESIDE
		if plan.is_free(p) and CrewLife.room_at(Vector3(p.x, you.y, p.y)) == CrewLife.room_at(you):
			return {"name": "beside you", "room": CrewLife.room_at(you), "deck": "hub", "at": Vector3(p.x, you.y, p.y), "face": you, "kind": "stand"}
	return {}


## One frame. True once he's there.
func tick(delta: float) -> bool:
	var left := m.total - m.gone
	var here := CrewPaths.smooth(m.way, m.gone, m.total)
	var next := CrewPaths.smooth(m.way, minf(m.gone + maxf(0.22, m.speed * 0.14), m.total), m.total)
	var dir := (next - here).normalized() if next.distance_to(here) > 0.01 else Vector2(sin(m.yaw), cos(m.yaw))
	var want := minf(PACE * float(_run.way.get("pace", 1.0)), sqrt(2.0 * BRAKE * maxf(0.0, left - 0.02)) + 0.05)
	var soon := maxf(0.6, m.speed * 0.4)
	var bend := CrewPaths.smooth(m.way, minf(m.gone + soon + 0.3, m.total), m.total) - CrewPaths.smooth(m.way, minf(m.gone + soon, m.total), m.total)
	if bend.length() > 0.05:
		want *= 1.0 - 0.28 * clampf(absf(dir.angle_to(bend)) / 1.4, 0.0, 1.0)
	var was := m.speed
	m.speed = move_toward(m.speed, want, (PUSH if want > m.speed else BRAKE * 1.3) * delta)
	var off := _turn(atan2(dir.x, dir.y), delta)
	var on_it := m.speed * clampf(1.25 - off / 1.1, 0.08, 1.0)
	m.gone = minf(m.gone + on_it * delta, m.total)
	var p := CrewPaths.smooth(m.way, m.gone, m.total)
	m.rig.position = Vector3(p.x, lerpf(m.rig.position.y, walk._floor(m, p), 1.0 - exp(-14.0 * delta)), p.y)
	_set_clip(left > 1.2 or _on and m.speed > 0.85, 0.36)
	_steps(on_it, delta)
	_run.on = _on
	_run.push = clampf((m.speed - was) / maxf(delta, 0.001), -6.0, 6.0) if _on else 0.0
	_run.bend = m.spin * m.speed if _on else 0.0
	_run.speed = m.speed
	if m.gone < m.total - 0.03:
		return false
	m.vel = dir * m.speed
	_run.on = false
	return true


func _set_clip(runs: bool, blend: float) -> void:
	var c := "run/" + String(_run.way.run) if runs else "walk/" + String(m.life.gait)
	if c == m.clip:
		return
	_on = runs
	walk._play(m, c, blend, 0.1)
	_beat = 0.1


## His legs to his speed: faster is longer steps more than quicker ones.
func _steps(on_it: float, delta: float) -> void:
	var g: Array = CrewLife.RUNS[String(_run.way.run)] if _on else CrewLife.GAITS[String(m.life.gait)]
	var k := maxf(on_it, 0.3 if _on else 0.12) / float(g[0])
	var stride := clampf(sqrt(k), 0.35, 1.12)
	var rate := clampf(k / stride, 0.5, 1.6)
	if _on:
		rate = clampf(float(_run.way.get("step", 1.0)) * pow(k, 0.4), 0.8, 1.5)
		stride = minf(k / rate, 1.16)
		rate = k / stride
	m.body.stride = stride
	m.rig.clip_speed(rate)
	if _on:
		var u := m.rig.clip_phase()
		for mark in [float(g[2]), float(g[4])]:
			if fposmod(u - mark, 1.0) < fposmod(_beat - mark, 1.0) and fposmod(u - _beat, 1.0) < 0.5:
				walk._footfall(m)
		_beat = u
		return
	m.steps += on_it * delta
	if m.steps >= float(g[0]) * float(g[1]) * 0.5 * stride:
		m.steps = 0.0
		walk._footfall(m)


func _turn(want: float, delta: float) -> float:
	var off := angle_difference(m.yaw, want)
	m.spin = clampf(m.spin + clampf(196.0 * off - 28.0 * m.spin, -60.0, 60.0) * minf(delta, 0.05), -VEER, VEER)
	m.yaw = wrapf(m.yaw + m.spin * delta, -PI, PI)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	return absf(off)
