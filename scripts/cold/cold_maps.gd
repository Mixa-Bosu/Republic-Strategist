class_name ColdMaps
extends RefCounted
## The floor plans of the hunt for General Renn, tile by tile, seen from above
## (north is up, and on the screen that is away from you):
##   "yard"       behind Cold Store Nine: the loading door in the middle of the
##                north side, the gate in the south, an alarm post on the left,
##                on the right and at the far end
##   "coldstore"  Cold Store Nine from the inside: the loading hall on the left,
##                a corridor all the way round the foot of the stairs, a cell
##                block in the north, the south and the east. The front gate and
##                Bulwark's guns are far off to the right
##   "courier"    General Renn's own ship: her airlock at the tail on the left,
##                the main cabin with a small one on each side, the bridge
##
## plan() makes what battle.gd wants of a deck out of them (the same dictionary
## ShipDeck.plan makes of a cruiser). ColdView draws them.

const FLOOR := 0
const CRATE := 1
const WALL := 2

## Prison: # wall  . floor  A the loading door, shut behind you  S shelf, taller
## than a man  D a bulkhead (Renn can shut them)  1 2 3 the doors of the cell
## blocks  k a cell  I pillar  ^ the stairs  T a tube on a trolley  c a crate
## o a desk. Ship: a space is space, M the machine in the middle of her, b a
## bunk, R his chair, d a cabin door, D a bulkhead. Yard: a is an alarm post,
## one looks past it.
const PLANS := {
	"yard": [
		"#################A#################",
		"#..#####..#.........#...###########",
		"#...................c.......#######",
		"#.............c.........#...#######",
		"#.......................#....######",
		"#..########.##......c...c........##",
		"#.......................c....#.#.##",
		"#..........a....c..........c#######",
		"#..#######.................c#######",
		"#.......#....c.......c......#######",
		"#...........................####..#",
		"#.................c.....#....##...#",
		"#....c....c...........a....c#######",
		"#.............c..T..........#######",
		"#............................#.#..#",
		"#..........T.......c......####cc..#",
		"#.......................c.####.##.#",
		"#..cc.c..........c....T.c######...#",
		"#....###..#...c..........######...#",
		"#...#####.#.............c.........#",
		"#########....a...T......c.###.....#",
		"####.###............c.....####....#",
		"####.###..c....c.........c###.....#",
		"####......c.............#.........#",
		"#.........c................####...#",
		"#..#######..c.....c........####...#",
		"#..#########............c..c.c....#",
		"#..######.............##.......####",
		"#.....................##.......####",
		"###################################",
	],
	"coldstore": [
		"################################",
		"##############kk#kk#kk##########",
		"##############kk#kk#kk##########",
		"##############........##########",
		"#.........########1#############",
		"#.SSS.SSS.#...#..T....D....#####",
		"#.........D...D.......#....#####",
		"#..c......#..###D###D####..#.kk#",
		"#.SSS.SSS.#.T#..........#.T#.kk#",
		"#.........#..#.I....c.I.#..#.###",
		"#.......T.#..#....^^^^..#..#.kk#",
		"A.........D..D....^^^^o.D..3.kk#",
		"#..T......#..#....^^^^..#..#.###",
		"#.......c.#..#.I..c...I.#..#.kk#",
		"#.SSS.SSS.#T.#..........#c.#.kk#",
		"#.....c...#..###D###D####..#####",
		"#.........D...D.....c.#....#####",
		"#.SSS.SSS.#...#.T.....D....#####",
		"#.........########2#############",
		"##############........##########",
		"##############kk#kk#kk##########",
		"##############kk#kk#kk##########",
		"################################",
	],
	"courier": [
		"       ########            ",
		"       #bb..bb#            ",
		"       #......##########   ",
		"      #####d####...#....## ",
		" ######........D..c#.o...# ",
		" #....#..c.....#...#....o.#",
		" A....D...MM.c.#.c.D...R..#",
		" #....#........#...#....o.#",
		" ######.c......D..c#.o...# ",
		"      #####d####...#....## ",
		"       #......##########   ",
		"       #c....c#            ",
		"       ########            ",
	],
}
## Where they start, the first of them first.
const START := {
	"yard": [Vector2i(11, 27), Vector2i(10, 28), Vector2i(12, 28), Vector2i(13, 27), Vector2i(9, 28), Vector2i(14, 28)],
	"coldstore": [Vector2i(8, 11), Vector2i(7, 10), Vector2i(7, 12), Vector2i(6, 11), Vector2i(6, 13), Vector2i(6, 9), Vector2i(5, 10), Vector2i(5, 12), Vector2i(4, 11)],
	"courier": [Vector2i(5, 6), Vector2i(4, 5), Vector2i(4, 7), Vector2i(3, 6), Vector2i(5, 7), Vector2i(3, 5), Vector2i(3, 7), Vector2i(2, 6)],
}
## Where theirs stand: in this order they fill up. away: they look the wrong
## way as long as the guns are at it.
const POSTS := {
	"yard": [],
	"coldstore": [
		{"cells": [Vector2i(11, 9), Vector2i(12, 13), Vector2i(12, 10)], "room": "corridor", "away": true},
		{"cells": [Vector2i(22, 10), Vector2i(22, 12), Vector2i(17, 9)], "room": "stairs"},
		{"cells": [Vector2i(16, 5), Vector2i(20, 5), Vector2i(19, 6)], "room": "block 1", "away": true},
		{"cells": [Vector2i(20, 17), Vector2i(17, 16), Vector2i(21, 16)], "room": "block 2"},
		{"cells": [Vector2i(26, 10), Vector2i(26, 13), Vector2i(25, 8)], "room": "block 3", "away": true},
		{"cells": [Vector2i(24, 6), Vector2i(25, 16)], "room": "far corner"},
	],
	"courier": [
		{"cells": [Vector2i(9, 4), Vector2i(9, 8)], "room": "cabin"},
		{"cells": [Vector2i(17, 4), Vector2i(17, 8), Vector2i(18, 6)], "room": "door"},
		{"cells": [Vector2i(22, 4), Vector2i(22, 8), Vector2i(21, 6), Vector2i(23, 5), Vector2i(23, 7)], "room": "bridge", "guard": true},
	],
}
## The yard: its alarm posts, which of them is dark already, the tile in front
## of the loading door, and who stands where, looking which way, in the order
## they fill up.
const ALARMS := [Vector2i(13, 20), Vector2i(22, 12), Vector2i(11, 7)]
const DARK := 2
const SILL := Vector2i(17, 1)
const GUARDS := [
	{"cell": Vector2i(14, 17), "looks": Vector2i(0, -1)},
	{"cell": Vector2i(21, 14), "looks": Vector2i(1, 1)},
	{"cell": Vector2i(18, 4), "looks": Vector2i(1, 0)},
	{"cell": Vector2i(9, 10), "looks": Vector2i(-1, 0)},
	{"cell": Vector2i(23, 21), "looks": Vector2i(0, 1)},
	{"cell": Vector2i(23, 8), "looks": Vector2i(-1, 0)},
	{"cell": Vector2i(6, 15), "looks": Vector2i(0, 1)},
]
const BEAT := [Vector2i(17, 9), Vector2i(17, 3), Vector2i(13, 4), Vector2i(12, 11)]      # the patrol's round
const LOW := "Tcob"                        # half cover: a man looks over it
const SHUT := "#SI^M AkR "                  # nobody walks there
const TALL := "#SIM^A"                     # ... and nobody sees past it
const FIXED := "bR"                        # no blast clears these (nor anything in the yard: it is all steel)
## The front of each cell block in the prison: its door, and the cells in it.
const BLOCKS := [
	{"door": Vector2i(18, 4), "out": Vector2i(0, 1), "room": Rect2i(14, 1, 8, 3), "cells": [Rect2i(14, 1, 2, 2), Rect2i(17, 1, 2, 2), Rect2i(20, 1, 2, 2)], "men": 6},
	{"door": Vector2i(18, 18), "out": Vector2i(0, -1), "room": Rect2i(14, 19, 8, 3), "cells": [Rect2i(14, 20, 2, 2), Rect2i(17, 20, 2, 2), Rect2i(20, 20, 2, 2)], "men": 6},
	{"door": Vector2i(27, 11), "out": Vector2i(-1, 0), "room": Rect2i(28, 7, 3, 8), "cells": [Rect2i(29, 7, 2, 2), Rect2i(29, 10, 2, 2), Rect2i(29, 13, 2, 2)], "men": 7},
]
const STAIRS := Rect2i(18, 10, 4, 3)
const FOOT := Vector2i(17, 11)             # in front of the first step
const HALL := Rect2i(1, 4, 9, 15)
const CHAIR := Vector2i(23, 6)             # Renn's, on the ship
const BRIDGE := Rect2i(20, 3, 6, 7)


static func of(which: String) -> Array:
	return PLANS[which]


static func at(which: String, c: Vector2i) -> String:
	var rows: Array = PLANS[which]
	if c.y < 0 or c.y >= rows.size() or c.x < 0 or c.x >= (rows[0] as String).length():
		return " " if which == "courier" else "#"
	return (rows[c.y] as String)[c.x]


static func plan(which: String) -> Dictionary:
	var rows: Array = PLANS[which]
	var cols: int = (rows[0] as String).length()
	var grid := []
	var d := {"cold": which, "ship": which, "size": "frigate", "habit": "book", "seed": 9, "cols": cols, "rows": rows.size(), "wait": 99, "pieces": [], "doors": [], "rooms": [],
		"posts": POSTS[which].duplicate(true), "props": [], "poi": {}, "deploy": START[which].duplicate(), "exits": [], "cover": {}, "lamps": []}
	for x in cols:
		var col := []
		for y in rows.size():
			var k: String = rows[y][x]
			var c := Vector2i(x, y)
			col.append(WALL if SHUT.contains(k) else (CRATE if LOW.contains(k) else FLOOR))
			if "Ra".contains(k):
				col[y] = FieldMap.GAP      # (nobody walks there, and nobody hides behind it)
			if FIXED.contains(k) or which == "yard" and LOW.contains(k):
				d.cover[c] = "none"
			if "Dd123".contains(k):
				# (Which way it lets you through: the side that has floor.)
				var across: bool = x > 0 and x < cols - 1 and not SHUT.contains(String(rows[y][x - 1])) and not SHUT.contains(String(rows[y][x + 1]))
				d.doors.append({"cell": c, "out": Vector2i(1, 0) if across else Vector2i(0, 1), "open": false, "kind": k})
		grid.append(col)
	d.grid = grid
	d.exits = [START[which][0]]
	return d
