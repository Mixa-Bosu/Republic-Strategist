#!/usr/bin/env python3
"""Do the README's credits and the game's Credits page name the same people?

    python3 tools/check_credits.py

The README ("## Credits") is the long version, scripts/credits.gd is what the
title screen's Credits page shows. This lists every work that is linked in one
and missing from the other, and every name on the page the README doesn't know.
Exit code 1 when something is missing. No network, nothing but Python.
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# Links in the README's credits that don't belong on the page: licences, our
# own notes, concepts behind a model that is there itself, and addon pages that
# are not open to everybody. (Addresses without https:// and www., in small letters.)
NOT_ON_PAGE = (
    "creativecommons.org/", "steamcommunity.com/", "artstation.com/", "assets/", "scripts/", "lucnix.be",
)
SITES = ("opengameart.org", "freesound.org")     # the front page only: the works on it do belong on the page
# In the README without an address that is on the page too. Somebody new
# without a link has to be added here by hand, or nobody checks for them.
NO_ADDRESS = (
    "Mixa", "Claude", "Jorge Jimenez", "inksans_fan2166", "@SmacksArt", "505th Force Recon", "38th Armored Division",
    "496th Special Environment", "Commander Flocke", "Soy fish", "AussiWozzi", "Linguine", "Budds", "Gateway Gaming",
    "Helios", "Garith", "Stooge", "Stock Media", "Sound Max", "Krotos", "Bruce Hahne", "Branford Meentzen",
    "pengzhen zhang", "Orest Tsypiashchuk", "Luc Viatour", "Dratz-C", "Alex Peterson",
)
# On the page only: where a licence or a studio can be read about.
NOT_IN_README = ("creativecommons.org", "openfontlicense.org", "opensource.org", "mesh2motion.org")
# Names on the page that say what somebody isn't, or that the README spells otherwise.
NAMES = {"Artist not known yet": "We don't know who drew these yet", "Mixamo (Adobe)": "Mixamo", "ztrztr": "𝖟𝖙𝖗𝖟𝖙𝖗",
         "ambientCG (Lennart Demes)": "Lennart Demes", "Linguine and AussiWozzi": "Linguine", "Stooge / TFA": "Stooge/TFA",
         "Claude (Anthropic's AI)": "Claude (Anthropic's AI)", "The Saira Project Authors (Omnibus-Type)": "Saira Project Authors",
         "Carrois Type Design, Ralph du Carrois": "Carrois Type Design",
         "The Oswald Project Authors": "Oswald Project Authors"}


def key(url):
    """The same work under any of its addresses: Sketchfab goes by the id."""
    m = re.search(r"3d-models/(?:.*-)?([0-9a-f]{32})", url)
    if m:
        return m[1]
    return re.sub(r"^https?://(www\.)?", "", url).rstrip("/").lower()


def named(name, text):
    """The whole name, not a piece of another one (Mixa in Mixamo)."""
    return re.search(r"(?<!\w)%s(?!\w)" % re.escape(name), text) is not None


def main():
    with open(os.path.join(ROOT, "README.md"), encoding="utf-8") as f:
        readme = f.read().split("## Credits", 1)[1]
    with open(os.path.join(ROOT, "scripts", "credits.gd"), encoding="utf-8") as f:
        page = f.read()
    consts = dict(re.findall(r'^const (\w+) := "(https?://[^"]+)"', page, re.M))
    for name, url in consts.items():
        page = re.sub(r'\b%s \+ "' % name, lambda _m, u=url: '"' + u, page)
    in_readme = {key(u): u for u in re.findall(r"\]\((https?://[^)\s]+|assets/[^)\s]+)\)", readme)}
    on_page = {key(u): u for u in re.findall(r'"(https?://[^"]+)"', page)}
    bad = []
    for k, u in in_readme.items():
        if k not in on_page and k not in SITES and not k.startswith(NOT_ON_PAGE):
            bad.append("In the README, not on the Credits page: %s" % u)
    known = {key(u) for u in consts.values()}
    for k, u in on_page.items():
        if k not in known and not any(r.startswith(k) for r in in_readme) and not any(n in u for n in NOT_IN_README):
            bad.append("On the Credits page, not in the README: %s" % u)
    who = re.findall(r'"who": "((?:[^"\\]|\\.)+)"', page)
    poly = re.search(r"const POLY := \[(.*?)\]", page, re.S)
    who += re.findall(r'"([^"]+)"', poly[1]) if poly else []
    # Poly Haven's people stand in one sentence of the README, without links.
    listed = re.search(r"The Poly Haven models, skies and textures are by (.*?);", readme)
    if not listed:
        bad.append("The README's sentence with Poly Haven's people is gone or worded differently")
    for w in re.split(r", | and ", listed[1]) if listed else []:
        if w not in who:
            bad.append("In the README, not on the Credits page: %s" % w)
    words = re.sub(r"\]\([^)]*\)", "]", readme)      # an address with the name in it is not a credit
    for w in who:
        if not named(NAMES.get(w, w.replace('\\"', '"')), words):
            bad.append("On the Credits page, no such name in the README: %s" % w)
    for w in NO_ADDRESS:
        if not named(w, page):
            bad.append("In the README, not on the Credits page: %s" % w)
    for b in bad:
        print(b)
    print("%d works linked in the README, %d names on the page, %d problems" % (len(in_readme), len(set(who)), len(bad)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
