#!/usr/bin/env python3
"""The menu font: Saira Condensed with a little more room between a small l (or
a capital I) and the full stop, comma or dots after it.

Casper (Dec 28): "why does Cpl Hunker read CpL Hunker when he speaks", "Just
space it slightly". The l is a straight bar and the full stop sat right against
its foot: small, the two of them make a capital L. Godot can't space one pair
of letters of a .ttf by itself, so the pair is in the font now.

"Saira" is a reserved font name (SIL Open Font License, condition 3): a changed
copy has to be called something else. Ours is Dawn Condensed.

    pip install fonttools
    tools/menu_font.py FOLDER      with SairaCondensed-400.ttf to -700.ttf in it
                                   (Google Fonts, or this repository before v0.217)
"""
import sys
from pathlib import Path

from fontTools.otlLib.builder import buildLookup, buildPairPosGlyphs
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables.otBase import ValueRecord

OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"
# Thousandths of the letters' size. The heavy ones are for names and headings.
ROOM = {400: 45, 500: 45, 600: 60, 700: 65}


def main() -> None:
    for weight, room in ROOM.items():
        font = TTFont(Path(sys.argv[1]) / f"SairaCondensed-{weight}.ttf")
        cmap = font.getBestCmap()
        pairs = {}
        for a in "lI":
            for b in ".,\u2026":
                more = ValueRecord()
                more.XAdvance = room
                pairs[(cmap[ord(a)], cmap[ord(b)])] = (more, None)
        gpos = font["GPOS"].table
        gpos.LookupList.Lookup.append(buildLookup(buildPairPosGlyphs(pairs, font.getReverseGlyphMap())))
        gpos.LookupList.LookupCount = len(gpos.LookupList.Lookup)
        done = set()
        for record in gpos.FeatureList.FeatureRecord:
            if record.FeatureTag == "kern" and id(record.Feature) not in done:
                done.add(id(record.Feature))
                record.Feature.LookupListIndex.append(gpos.LookupList.LookupCount - 1)
                record.Feature.LookupCount = len(record.Feature.LookupListIndex)
        for name in font["name"].names:
            if name.nameID in (1, 3, 4, 6, 16):
                name.string = name.toUnicode().replace("SairaCondensed", "DawnCondensed").replace("Saira Condensed", "Dawn Condensed")
        font.save(OUT / f"DawnCondensed-{weight}.ttf")
        print(f"DawnCondensed-{weight}.ttf: +{room}, {len(done)} kern features")


main()
