class_name SpaceTerrain
extends RefCounted
## Terrain over a world (Casper, space overhaul part 4): asteroid fields and
## nebulae. A world's orbit never changes (it's on the star charts), so you
## can plan around it, and each has a special fitting that takes the sting out.
##
##   Asteroid field - frigates and capital ships crawl and the rocks chew
##                    their hulls; anything inside is harder to hit from
##                    outside. Small ships and fighters fly through freely.
##   Nebula         - sensors are blind: guns reach two thirds as far,
##                    shields don't recharge, and ships inside can't be seen
##                    from far away.
##
## Static helpers only (no Game autoload here, so --script tests can load it).

const KINDS := {
	"asteroids": {"name": "Asteroid field", "short": "Asteroids", "col": Color("c9a66b"), "counter": "deflectors",
		"about": "Frigates and capital ships crawl through at half speed and the rocks chew their hulls (never below 15%). Anything inside takes 30% less from guns outside. Small ships and fighters fly through freely.",
		"tip": "Big ships steer around it on their own unless you send them in.",
		"hud": "Big ships: half speed, hull damage  ·  cover from fire outside"},
	"nebula": {"name": "Nebula", "short": "Nebula", "col": Color("a98bff"), "counter": "nebsensors",
		"about": "Sensors are blind in the gas: guns reach two thirds as far, shields don't recharge, and a ship inside can only be seen from close by.",
		"tip": "Hide a hurt ship in it, or spring an ambush from it.",
		"hud": "Guns reach 2/3  ·  no shield recharge  ·  hidden from afar"},
}

const ROCK_SLOW := 0.5          # a big ship's speed inside an asteroid field
const ROCK_SLOW_SAFE := 0.85    # ... with navigation deflectors
const ROCK_DMG := 0.006         # share of the hull lost a minute (big ships)
const ROCK_FLOOR := 0.15        # the rocks never take a ship below this share of her hull
const ROCK_COVER := 0.3         # damage kept off a ship inside by guns firing from outside
const ROCK_MARGIN := 70.0       # how wide big ships swing around a field
const NEBULA_RANGE := 0.66      # gun range inside a nebula
const NEBULA_SIGHT := 430.0     # a ship in a nebula can't be picked out from farther than this
const NEBULA_REGEN := 0.0       # shield recharge inside
const NEBULA_REGEN_SAFE := 0.5  # ... with hardened sensors (and full gun range)

## Where a zone may sit: clear of both fleets' starting lines and of the
## orbit zone, so nobody starts a battle inside one.
const SPOTS := [
	Vector2(1500, 800), Vector2(760, 900), Vector2(2240, 900),
	Vector2(400, 1400), Vector2(2600, 1400), Vector2(520, 430), Vector2(2480, 430),
]

## Worlds whose orbit is known for something. (Geonosis and its rings.)
const FIXED := {
	"geonosis": [
		{"kind": "asteroids", "pos": Vector2(1500, 820), "r": 330.0},
		{"kind": "asteroids", "pos": Vector2(700, 980), "r": 250.0},
		{"kind": "asteroids", "pos": Vector2(2300, 980), "r": 250.0},
	],
}


## The zones over a world: [{kind, pos, r}]. Always the same for the same
## world. About a third of all worlds have open space.
static func for_world(pid: String) -> Array:
	if pid == "":
		return []
	if FIXED.has(pid):
		return FIXED[pid].duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("terrain|" + pid)
	var roll := rng.randf()
	if roll < 0.32:
		return []
	var n := 1 if roll < 0.68 else (2 if roll < 0.93 else 3)
	var spots := SPOTS.duplicate()
	var out := []
	for i in n:
		var at: Vector2 = spots.pop_at(rng.randi() % spots.size())
		var kind := "asteroids" if rng.randf() < 0.55 else "nebula"
		var r := rng.randf_range(230.0, 320.0) if kind == "asteroids" else rng.randf_range(270.0, 370.0)
		out.append({"kind": kind, "pos": at + Vector2(rng.randf_range(-70, 70), rng.randf_range(-50, 50)), "r": r})
	return out


## A made-up layout for test battles: one of each (or just `only`).
static func sample(only: String = "") -> Array:
	var out := []
	if only == "" or only == "asteroids":
		out.append({"kind": "asteroids", "pos": Vector2(1500, 800), "r": 300.0})
	if only == "" or only == "nebula":
		out.append({"kind": "nebula", "pos": Vector2(2240, 900), "r": 340.0})
	return out


static func inside(z: Dictionary, pos: Vector2) -> bool:
	return pos.distance_to(z.pos) <= float(z.r)


static func at(terrain: Array, pos: Vector2, kind: String) -> bool:
	for z in terrain:
		if z.kind == kind and inside(z, pos):
			return true
	return false


## The zone a point is in ({} for open space).
static func zone_at(terrain: Array, pos: Vector2) -> Dictionary:
	for z in terrain:
		if inside(z, pos):
			return z
	return {}


## "Asteroid field, nebula" / "Open space".
static func describe(terrain: Array) -> String:
	if terrain.is_empty():
		return "Open space"
	var counts := {}
	for z in terrain:
		counts[z.kind] = int(counts.get(z.kind, 0)) + 1
	var parts := []
	for k in KINDS:
		var n := int(counts.get(k, 0))
		if n == 1:
			parts.append(String(KINDS[k].name))
		elif n > 1:
			parts.append("%d %s" % [n, "nebulae" if k == "nebula" else String(KINDS[k].name).to_lower() + "s"])
	var text := ", ".join(parts)
	return text.substr(0, 1).to_upper() + text.substr(1).to_lower() if not text.is_empty() else "Open space"


## Where a big ship should steer to get from `from` to `to` without ploughing
## through an asteroid field: `to` itself when the way is clear (or when it
## starts or ends inside one), otherwise a point on the field's edge.
static func detour(terrain: Array, from: Vector2, to: Vector2) -> Vector2:
	var best := to
	var best_d := INF
	var line := to - from
	var length := line.length()
	if length < 1.0:
		return to
	var dir := line / length
	for z in terrain:
		if z.kind != "asteroids" or inside(z, from) or inside(z, to):
			continue
		var along: float = (Vector2(z.pos) - from).dot(dir)
		if along <= 0.0 or along >= length:
			continue
		var near: Vector2 = from + dir * along
		var off: Vector2 = near - Vector2(z.pos)
		var reach: float = float(z.r) + ROCK_MARGIN
		if off.length() >= reach or along >= best_d:
			continue
		var side: Vector2 = off.normalized() if off.length() > 1.0 else Vector2(-dir.y, dir.x)
		best = Vector2(z.pos) + side * (reach + 40.0)
		best_d = along
	return best
