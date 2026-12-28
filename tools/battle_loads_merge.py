#!/usr/bin/env python3
"""Puts the lists tools/bake_battle_loads.gd left in user://battle_loads/
together into data/battle_loads.json (BattleLoads: the files a ground battle
reads, read ahead during the gunship ride).

    python3 tools/battle_loads_merge.py "<Godot user data folder of the game>"

"all" is what every world's battle read, and whatever any of them read of the
kits that go with a mission and not with a world (EVERYWHERE); each world
keeps the rest of its own.
"""
import json
import os
import sys

src = os.path.join(sys.argv[1], "battle_loads")
lists = {}
for name in sorted(os.listdir(src)):
    if name.endswith(".json"):
        with open(os.path.join(src, name)) as f:
            lists[name[:-5]] = [p for p in json.load(f).get("files", []) if p.startswith("res://")]
if not lists:
    sys.exit("no lists in " + src)
# The buildings and mission pieces, the HUD's pictures, sounds and effects.
EVERYWHERE = ("res://assets/env/field/", "res://assets/ui/", "res://assets/audio/", "res://assets/fx/")
common = set.intersection(*[set(v) for v in lists.values()])
order = []
for files in lists.values():
    for p in files:
        if p not in common and p.startswith(EVERYWHERE):
            common.add(p)
        if p in common and p not in order:
            order.append(p)
seen = set()
out = {"all": [p for p in order if not (p in seen or seen.add(p))]}
for world, files in lists.items():
    out[world] = [p for p in files if p not in common]
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# (What is not a world, "landing" and the parts you play yourself, stays as it is.)
with open(os.path.join(here, "data", "battle_loads.json")) as f:
    for name, files in json.load(f).items():
        if name == "landing" or name.startswith("part_"):
            out.setdefault(name, files)
with open(os.path.join(here, "data", "battle_loads.json"), "w") as f:
    json.dump(out, f, separators=(",", ":"))
    f.write("\n")
print("%d worlds, %d files every battle reads, %d to %d more a world" % (
    len(lists), len(out["all"]), min(len(out[k]) for k in lists), max(len(out[k]) for k in lists)))
