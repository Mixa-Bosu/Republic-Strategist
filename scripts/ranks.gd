class_name Ranks
extends RefCounted
## Rank table shared by the whole game.

## Same ranks as the clone army tracker, top to bottom.
## short = label drawn on the battle map, bonus = aim bonus in battle.
const LIST := [
	{"k": "jedi-general", "n": "Jedi General", "short": "JG", "c": "5fb3ff", "bonus": 20, "hp": 4},
	{"k": "jedi-commander", "n": "Jedi Commander", "short": "JC", "c": "6fd36f", "bonus": 15, "hp": 3},
	{"k": "marshal", "n": "Marshal Commander", "short": "MC", "c": "e9b824", "bonus": 15, "hp": 2},
	{"k": "commander", "n": "Commander", "short": "CDR", "c": "e9b824", "bonus": 12, "hp": 2},
	{"k": "major", "n": "Major", "short": "MAJ", "c": "e0772e", "bonus": 10, "hp": 1},
	{"k": "captain", "n": "Captain", "short": "CPT", "c": "d64545", "bonus": 10, "hp": 1},
	{"k": "lieutenant", "n": "Lieutenant", "short": "LT", "c": "3d82dc", "bonus": 8, "hp": 1},
	{"k": "2lt", "n": "Second Lieutenant", "short": "2LT", "c": "3d82dc", "bonus": 6, "hp": 1},
	{"k": "warrant", "n": "Warrant Officer", "short": "WO", "c": "a58bdc", "bonus": 6, "hp": 1},
	{"k": "sergeant", "n": "Sergeant", "short": "SGT", "c": "43b05c", "bonus": 5, "hp": 1},
	{"k": "corporal", "n": "Corporal", "short": "CPL", "c": "43b05c", "bonus": 3, "hp": 0},
	{"k": "lance", "n": "Lance Corporal", "short": "LCPL", "c": "43b05c", "bonus": 2, "hp": 0},
	{"k": "private", "n": "Private", "short": "", "c": "93a3b5", "bonus": 0, "hp": 0},
	{"k": "cadet", "n": "Cadet", "short": "CDT", "c": "93a3b5", "bonus": -5, "hp": 0},
]


static func order(key: String) -> int:
	for i in LIST.size():
		if LIST[i].k == key:
			return i
	return order("private") if key != "private" else 12


static func info(key: String) -> Dictionary:
	return LIST[order(key)]
