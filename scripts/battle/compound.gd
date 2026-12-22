class_name Compound
extends RefCounted
## Droid compounds on the open field (Casper, Dec 18): a building with walls,
## automatic doors, a terminal, sometimes a locked vault (loot, or a captured
## clone) that only a Signaller can slice open. Laid out on the battle grid
## from small hand-drawn plans, flipped at random.
##
##   #  wall (full cover)          D  automatic door (opens for whoever is next to it)
##   X  vault door (locked)        T  terminal (half cover; use it from next to it)
##   V  vault spot (a locker, or where the captive is held)
##   c  crate inside               .  floor inside      (space) = leave the field as it is

## Dev menu test battles: "always" (a compound and its turret every time),
## "none", or "" (the usual odds). Only test battles read it.
static var force := ""
## Test battles only: build this plan (a PLANS key) instead of a random one.
static var force_plan := ""

const PLANS := {
	"command_post": [
		"#######",
		"#T..#V#",
		"D...X.#",
		"#..c###",
		"###D###",
	],
	"holding_block": [
		"######",
		"#V#..#",
		"#X..T#",
		"D....D",
		"######",
	],
	"depot": [
		"#######",
		"#V#.T.#",
		"#X....D",
		"###D###",
	],
	"guard_post": [
		"#####",
		"#.T.#",
		"D...D",
		"##.##",
	],
	# v0.44.1 (Casper: "its kind of just a square though"): buildings that
	# aren't boxes. Blank cells are open field.
	"relay_L": [
		"#####   ",
		"#V#T#   ",
		"#X#.####",
		"D.....c#",
		"#......D",
		"########",
	],
	"strongroom": [
		"#######",
		"#c.T..#",
		"D.....D",
		"###X###",
		"  #V#  ",
		"  ###  ",
	],
	"barracks": [
		"########",
		"#c..T..#",
		"#......#",
		"#.####.#",
		"D.#  #.D",
		"###  ###",
	],
	"signal_station": [
		"#####  ",
		"#T..D  ",
		"#...###",
		"##....#",
		" #..c.D",
		" ######",
	],
}

## Buildings a mission asks for by name; they never turn up by themselves.
const ONLY := {
	# The droids' prison (v0.112): a row of cells, each with a lock of its own.
	"prison": [
		"#########",
		"#V#V#V#T#",
		"#X#X#X#.#",
		"D.......D",
		"#.c...c.#",
		"####D####",
	],
}


static func plan(plan_name: String) -> Array:
	return ONLY[plan_name] if ONLY.has(plan_name) else PLANS[plan_name]


## The tutorial's own: the outpost's storeroom (its vault) in the south-east
## corner behind the outpost wall, and the computer core in the north-east.
## Placed at (11, 6); the outpost wall at x 10 closes it on the left, the
## edge of the field on the right and bottom.
const OUTPOST_STORE := [
	"#X#",
	"...",
	"..V",
]


## A plan as rows of characters, flipped, at (x0, y0):
## {"cells": {tile: char}, "doors": [{cell, vault}], "terminal", "vault",
##  "vaults" (all of them: a prison has a row), "inside": [floor tiles],
##  "vault_room": [tiles], "name"}.
static func place(rows_: Array, x0: int, y0: int, flip_x := false, flip_y := false, plan_name := "") -> Dictionary:
	var h := rows_.size()
	var w := String(rows_[0]).length()
	var out := {"cells": {}, "doors": [], "terminal": Vector2i(-1, -1), "vault": Vector2i(-1, -1), "vaults": [], "inside": [],
		"vault_room": [], "name": plan_name, "rect": Rect2i(x0, y0, w, h)}
	for j in h:
		var line := String(rows_[j])
		for i in w:
			var ch := line[i]
			if ch == " ":
				continue
			var ix := (w - 1 - i) if flip_x else i
			var jy := (h - 1 - j) if flip_y else j
			var c := Vector2i(x0 + ix, y0 + jy)
			out.cells[c] = ch
			match ch:
				"D":
					out.doors.append({"cell": c, "vault": false})
				"X":
					out.doors.append({"cell": c, "vault": true})
				"T":
					out.terminal = c
				"V":
					out.vault = c
					out.vaults.append(c)
				".", "c":
					out.inside.append(c)
	# The vault room: the floor you can only reach through the vault door.
	if out.vault.x >= 0:
		var seen := {}
		for v in out.vaults:
			seen[v] = true
		var queue: Array = out.vaults.duplicate()
		while not queue.is_empty():
			var c: Vector2i = queue.pop_front()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = c + d
				if seen.has(n) or not out.cells.has(n) or not String(out.cells[n]) in [".", "V", "c"]:
					continue
				seen[n] = true
				queue.append(n)
		out.vault_room = seen.keys()
		out.inside = out.inside.filter(func(c): return not seen.has(c))
	return out


## Picks a plan and a spot for it in the droids' half of a cols x rows field
## (clear of both deploy zones). {} if it doesn't fit.
static func pick(cols: int, rows: int, rng: RandomNumberGenerator) -> Dictionary:
	var names := PLANS.keys()
	var plan_name: String = names[rng.randi() % names.size()]
	if PLANS.has(force_plan):
		plan_name = force_plan
	var p: Array = PLANS[plan_name]
	var h := p.size()
	var w := String(p[0]).length()
	var fx := rng.randf() < 0.5
	var fy := rng.randf() < 0.5
	var x_lo := 4
	var x_hi := cols - 2 - w      # ends before their deploy columns
	if x_hi < x_lo or h > rows:
		return {}
	# A door on the top or bottom row needs a free row outside it.
	var top_door := false
	var bottom_door := false
	for i in w:
		if String(p[0])[i] == "D":
			top_door = true
		if String(p[h - 1])[i] == "D":
			bottom_door = true
	if fy:
		var t := top_door
		top_door = bottom_door
		bottom_door = t
	var y_lo := 1 if top_door else 0
	var y_hi := rows - h - (1 if bottom_door else 0)
	if y_hi < y_lo:
		return {}
	return place(p, rng.randi_range(x_lo, x_hi), rng.randi_range(y_lo, y_hi), fx, fy, plan_name)


## Which way a door faces: true if it sits in a wall running along x (so it
## is walked through along y).
static func door_across_x(cells: Dictionary, c: Vector2i) -> bool:
	var l := String(cells.get(c + Vector2i.LEFT, ""))
	var r := String(cells.get(c + Vector2i.RIGHT, ""))
	return l == "#" or r == "#"
