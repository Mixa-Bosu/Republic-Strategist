# The old mine on Mimban

`mine.glb` is the rock itself, in pieces of 8.5 m: `tools/mine_mesh.py` digs it
by the plan in `tools/mine_plan.py` and writes `data/run_mine.json` with it (how
much room there is everywhere, how high the floor and the roof lie, what one can
see from where). It has no pictures of its own: `run_rock.gdshader` paints it
with those in `assets/ground/`.

The tools are scanned models from [Poly Haven](https://polyhaven.com), CC0,
simplified and with their textures shrunk:

| File | Model |
|---|---|
| `spade.glb` | Rusted Spade 01 by Blemonade |
| `pick.glb` | Picke Dirty 01 by Dennis Halbeck |
| `hammer.glb` | Sledgehammer 01 by Dylan Guzman |
| `crowbar.glb` | Crowbar 01 by Alexander Otterbeck |
| `bucket.glb` | Wooden Bucket 02 by James Ray Cock |
| `can.glb` | Can Rusted by Rahul Chaudhary |

Everything else in there (timber, rails, cart, cage, winch, pipes, crates) is
built in code: `RunTimber`, `RunMineKit`, `RunMineDress`.
