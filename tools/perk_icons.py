"""Draws the icons of the class perks and of the action-bar abilities they give,
in the look of tools/battle_icons.py: white lines with a faint fill on a 48 grid.
The game tints them.

    python3 tools/perk_icons.py [out_dir]     (default assets/ui/glass)

    perks/<perk id>.svg       perks that always work (scripts/perks.gd)
    battle/<ability icon>.svg the new buttons (scripts/battle/abilities.gd)
"""
import math, os, sys

out = sys.argv[1] if len(sys.argv) > 1 else "assets/ui/glass"

F = 'fill="#ffffff" fill-opacity="0.24"'
S = 'fill="#ffffff" stroke="none"'
N = 'stroke="none"'


def pt(cx, cy, r, a):
    return cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))


def p(d, more=''):
    return f'<path d="{d}" {more}/>'


def c(x, y, r, more=''):
    return f'<circle cx="{x}" cy="{y}" r="{r}" {more}/>'


def g(x, y, s, what, turn=0, w=2.9):
    """A part drawn on its own 48 grid, set down smaller at x, y. Its lines keep their weight."""
    t = f' rotate({turn} 24 24)' if turn else ''
    return f'<g transform="translate({x} {y}) scale({s}){t}" stroke-width="{w / s:.2f}">{what}</g>'


def arcs(cx, cy, r, spans):
    d = ''
    for a, b in spans:
        x, y = pt(cx, cy, r, a)
        u, v = pt(cx, cy, r, b)
        d += 'M%.2f %.2fA%s %s 0 %d 1 %.2f %.2f' % (x, y, r, r, 1 if b - a > 180 else 0, u, v)
    return d


def turning(cx, cy, r, a, b, head=6.5):
    """An arc with an arrow head at its end."""
    x, y = pt(cx, cy, r, b)
    back = b - 90
    d = arcs(cx, cy, r, [(a, b)])
    for k in (-38, 38):
        u, v = pt(x, y, head, back + k)
        d += 'M%.2f %.2fL%.2f %.2f' % (x, y, u, v)
    return p(d)


def burst(cx, cy, r, inner=0.5, n=8, turn=0, more=F):
    pts = []
    for i in range(n * 2):
        pts.append('%.2f %.2f' % pt(cx, cy, r if i % 2 == 0 else r * inner, turn + i * 180 / n))
    return p('M' + 'L'.join(pts) + 'z', more)


def rays(cx, cy, r1, r2, angles):
    d = ''
    for a in angles:
        d += 'M%.2f %.2fL%.2f %.2f' % (*pt(cx, cy, r1, a), *pt(cx, cy, r2, a))
    return p(d)


# ---- things that come back, each on the full 48 grid
HELMET = p('M9 26C9 12 15 4 24 4s15 8 15 22v10l-8 8H17l-8-8z', F) + p('M13 21h22v6h-7v11h-8V27h-7z', S)
DROID = p('M15 9c5-5 13-4.5 16.5 1l3 8 6 17.5c.8 2.5-.8 4.5-3.5 4.5h-5.5L20 25h-5c-4-3-4.5-11 0-16z', F) + c(25.5, 16, 3.4, S) + p('M31 30l5-1.5')
SHIELD = p('M24 3l18 6v13c0 11-7 19-18 23C13 41 6 33 6 22V9z', F)
RIOT = p('M12 3h24l4 6v22l-9 14H17L8 31V9z', F)
PLUS = p('M24 10v28M10 24h28')
BOLT = p('M29 3L11 27h11l-3 18 18-25H26z', S)
BOLT_F = p('M29 3L11 27h11l-3 18 18-25H26z', F)
SCOPE = c(24, 24, 15, F) + p('M24 3v13M24 32v13M3 24h13M32 24h13')
GRENADE = c(24, 28, 15, F) + p('M19 13V6h10v7M29 6.5l7 5')
GRENADE_B = GRENADE + p('M10 23.5h28M10 32.5h28')
EYE = p('M3 24C10 13 17 9 24 9s14 4 21 15C38 35 31 39 24 39S10 35 3 24z', F) + c(24, 24, 7.5) + c(24, 24, 3, S)
HEART = p('M24 43C10 32 4 25 4 16.5 4 10 8.500 6 14 6c4.300 0 8 2.500 10 6.500C26 8.500 29.700 6 34 6c5.500 0 10 4 10 10.500C44 25 38 32 24 43z', F)
LAAT = p('M16 13c1-7 15-7 16 0l3 15-6 11H19l-6-11z', F) + p('M15 15L1 20v5l12-1M33 15l14 5v5l-12-1M5 24v8M43 24v8M24 8v11M15.500 19h17M19 39l-4 5M29 39l4 5') + c(24, 29, 3.2, S)
PISTOL = p('M4 12h32v3h8v6h-8v6H26l-3 6h-5l-2 10H7l3-16H4z', F)
RUNNER = c(31, 8, 4.4, S) + p('M28 17l-7 12 8 6-2 10M21 29l-5 7H7M28 17H18l-5 7M28.500 18l5 6h7', 'stroke-width="4"')
CLOUD = p('M13 37a10 10 0 0 1-1-20 12 12 0 0 1 23-3 11.500 11.500 0 0 1 1 23z', F)
KIT = p('M5 15h38v27H5z', F) + p('M16 15V8h16v7M24 21v15M16.500 28.500h15')
ROCKET = p('M14 30V17c0-7 5-12 10-15 5 3 10 8 10 15v13z', F) + c(24, 17, 3.4, S) + p('M14 22l-7 8v8l7-4M34 22l7 8v8l-7-4M20 36v5M24 36v9M28 36v5')
SPEEDER = p('M1 24h16l5-6h9l15 5v6H30l-4 6H13l-4-5H1z', F) + p('M27 18l-4-8h-6M31 23h15M7 24v6')
LOCK = p('M9 21h30v23H9z', F) + p('M15 21v-6a9 9 0 0 1 18 0v6') + c(24, 32, 3.4, S)
DOOR = p('M7 45V4h24v41', F) + p('M3 45h42M25 23v5')
STAR = p('M24 6l5.300 11.600 12.700 1.500-9.400 8.600 2.500 12.500L24 34l-11.100 6.200 2.500-12.500L6 19.100l12.700-1.500z', S)
CRATE = p('M5 8h38v34H5z', F) + p('M5 18h38M19 18v9h10v-9')
Z6 = p('M2 15h20v13H2z', F) + p('M2 19.300h20M2 23.700h20', 'stroke-width="2"') + p('M8 12.500v18M22 11h12l5 4h7v12h-8l-3 5h-13z', F) + p('M28 32l-3 9h5l4-9M11 30.500V38', 'stroke-width="3.600"') + p('M24 11c1-6 10-6 11 0')
RPS6 = p('M7 13h28v9H7z', F) + p('M7 13L2 9v17l5-4M35 11h8l3 3v7l-3 3h-8z', F) + p('M17 13V7h8v6M14 22l-2 9h5l2-9M28 22l-2 7h5l2-7')
DC15A = p('M1 19h21v-3h11l4 3h9l1 12h-7l-4-5h-6l-2 9h-5l1-9H15v-2H1z', F) + p('M21 12h13M27 12v4')

PERKS = {
    # infantry
    'inf_drilled': HEART + p('M14 24l10-8 10 8M14 32.500l10-8 10 8'),
    'inf_shoulder': g(-1, 8, .66, HELMET) + g(17.500, 8, .66, HELMET),
    'inf_fire_move': g(1, -1, .62, SCOPE) + p('M7 39h33M31 30.500l9.500 8.500-9.500 8.500', 'stroke-width="3.600"') + p('M31 13h13M36 5h8'),
    'inf_bandolier': p('M3 10L38 45M10 3L45 38') + ''.join(c(x, x, 5.4, 'fill="#ffffff" fill-opacity="0.45"') for x in (13, 24, 35)),
    'inf_hold': g(9.500, -1, .6, HELMET) + p('M3 32h42v14H3zM3 39h42M17 32v7M31 32v7M10 39v7M24 39v7M38 39v7', F),
    'inf_return': g(-3, 13, .72, HELMET) + p('M46 7H29M35.500 1L29 7l6.500 6') + p('M30 25h15M38.500 19l6.500 6-6.500 6', 'stroke-width="4.200"') + p('M31 37h9', 'stroke-width="3.400"'),
    # military police
    'mp_steadfast': SHIELD + p('M13 24l11-9 11 9M16.500 22v11h15V22'),
    'mp_cq': p('M2 24h13M9 16.500l7.500 7.500L9 31.500M46 24H33M39 16.500L31.500 24l7.500 7.500', 'stroke-width="3.600"') + p('M24 5v9M24 34v9M17 8l3 6M31 8l-3 6M17 40l3-6M31 40l-3-6'),
    'mp_bolt': p('M24 3l18 10.500v21L24 45 6 34.500v-21z', F) + c(24, 24, 9) + p('M24 18v12M18 24h12') + ''.join(c(*pt(24, 24, 15, a), 1.7, S) for a in (30, 90, 150, 210, 270, 330)),
    'mp_home': p('M4 25L24 6l20 19') + p('M10 21v23h28V21L24 8z', F.replace('/>', '')) + c(24, 29, 7) + p('M24 19v5M24 34v5M14 29h5M29 29h5'),
    'mp_nobody': p('M16 3h16l13 13v16L32 45H16L3 32V16z', F) + p('M13 24h22', 'stroke-width="7"'),
    # medic
    'medic_stim': f'<g transform="rotate(45 24 24)">{p("M17 13h14v20H17z", F)}{p("M24 33v13M24 13V3M17 3h14M17 19h6M17 25h6")}</g>',
    'medic_prep': p('M8 8h32v37H8z', F) + p('M17 4h14v8H17z', 'fill="#ffffff" fill-opacity="0.6"') + p('M16 28l6 6.500L33 21', 'stroke-width="4"'),
    'medic_reach': c(15, 24, 12.5, F) + p('M15 17.500v13M8.500 24h13', 'stroke-width="4"') + p('M31 24h14M38 16.500l7.500 7.500-7.500 7.500'),
    'medic_pouch': p('M16 14V5h28v23h-6') + g(0, 10, .8, p('M5 14h38v30H5z', F) + p('M24 21v16M16 29h16')),
    'medic_guardian': SHIELD + g(11.500, 10.500, .52, HEART.replace('fill-opacity="0.24"', '')),
    'medic_adrenaline': HEART + p('M27 11L15 27h8l-2 12 13-17h-8z', S),
    # spotter
    'spot_mark': p('M3 24C10 13 17 9 24 9s14 4 21 15C38 35 31 39 24 39S10 35 3 24z', F) + c(24, 24, 8) + p('M24 12v8M24 28v8M12 24h8M28 24h8'),
    'spot_range': p('M4 12l3-6h9l3 6v16H4zM29 12l3-6h9l3 6v16H29zM19 14h10v7H19z', F) + p('M4 40h40M4 35.500v9M14 37.500v5M24 35.500v9M34 37.500v5M44 35.500v9'),
    'spot_weak': SHIELD + p('M27 4l-7 14 9 6-7 9 3 12', 'stroke-width="3.400"'),
    'spot_quick': g(12, 6, .76, EYE) + p('M2 13h12M1 24h8M2 35h12'),
    'spot_barrage': p('M1 45c13-10 33-10 46 0', F) + p('M15 3l-5 13M29 3l-5 13M43 3l-5 13M10 22l-3 8M24 20l-3 8M38 22l-3 8', 'stroke-width="3.600"'),
    # sniper
    'snip_steady': c(24, 24, 19, F) + p('M5 24h10M33 24h10M24 33v10M17 30l7-8 7 8M24 14v0.100') ,
    'snip_draw': g(10, 5, .8, PISTOL) + p('M2 10h7M1 19h9M3 28h7'),
    'snip_deadeye': c(22, 26, 19, F) + c(22, 26, 10.5) + c(22, 26, 4, S) + p('M24 24L44 4M36 4h8v8'),
    'snip_ghost': p('M9 26C9 12 15 4 24 4s15 8 15 22v10l-8 8H17l-8-8z', F + ' stroke-dasharray="5 4.600"') + p('M13 21h22v6h-7v11h-8V27h-7z', 'fill="#ffffff" fill-opacity="0.35" stroke="none"'),
    'snip_one': p('M17 18c0-7 4-12 7-15 3 3 7 8 7 15v15H17z', F) + p('M15 38h18v7H15z', 'fill="#ffffff" fill-opacity="0.6"') + p('M17 26h14M3 12l6 4M2 25h7M45 12l-6 4M46 25h-7'),
    # signaller
    'sig_loud': p('M24 22v23M15 45h18M24 32l-6 13M24 32l6 13') + c(24, 15, 4, S) + p(arcs(24, 15, 11, [(-42, 42), (138, 222)]) + arcs(24, 15, 19, [(-42, 42), (138, 222)])),
    'sig_net': p('M24 10L8 38h32z', F) + ''.join(c(x, y, 5.6, 'fill="#ffffff"') for x, y in ((24, 9), (8, 38), (40, 38))),
    'sig_jam': p('M2 24h4l4-11 6 24 7-33 6 38 6-25 4 7h7', 'stroke-width="3.400"'),
    'sig_remote': g(0, 13, .74, LOCK) + p(arcs(29, 19, 9, [(-85, -5)]) + arcs(29, 19, 17, [(-85, -5)])) + c(30, 18, 2.6, S),
    'sig_focus': g(12, 12, .5, DROID) + p('M2 4l10 9M12 5.500V13H4.500M46 4l-10 9M36 5.500V13h7.500M2 44l10-9M12 42.500V35H4.500M46 44l-10-9M36 42.500V35h7.500', 'stroke-width="3.600"'),
    # recon
    'rec_light': p('M42 4C22 5 11 15 11 33c17 1 29-9 31-29z', F) + p('M4 45L31 16M17 23v-7M24 26h-9M27 19v-7M33 22h-10'),
    'rec_path': p('M8 41c0-13 15-6 15-16 0-9 13-5 13-14', 'stroke-dasharray="5 5"') + c(8, 41, 4.4, S) + p('M36 14V2l9 4.500-9 4.500', F),
    'rec_flank': g(19, 20, .5, CRATE) + p('M7 45V20C7 10 13 6 22 6h12c6 0 9 4 9 9') + p('M37 11l6 6.500 4-7'),
    'rec_quiet': '<ellipse cx="15" cy="29" rx="6.500" ry="9" ' + F + '/>' + '<ellipse cx="15" cy="43" rx="4" ry="2.600" ' + S + '/><ellipse cx="33" cy="12" rx="6.500" ry="9" ' + F + '/><ellipse cx="33" cy="26" rx="4" ry="2.600" ' + S + '/>',
    'rec_first': burst(24, 24, 22, .62, 10) + g(12, 12, .5, BOLT),
    # pilot
    'pil_suit': p('M8 27C8 12 14 4 24 4s16 8 16 23v7l-7 4H15l-7-4z', F) + p('M12 18h24v7l-7 4H19l-7-4z', S) + p('M18 38v7M24 38v7M30 38v7M20 33h8'),
    'pil_long': g(9, -3, .66, LAAT) + p('M3 38h42M10 31l-7 7 7 7M38 31l7 7-7 7M17 34.500v7M24 34.500v7M31 34.500v7'),
    'pil_second': g(0, 0, .62, LAAT) + g(17, 18, .62, LAAT),
    'pil_rockets': g(-3, 4, .74, ROCKET, 45) + g(15, 10, .74, ROCKET, 45),
    'pil_station': g(9, 9, .62, LAAT) + turning(24, 24, 20.5, 200, 340, 7) + turning(24, 24, 20.5, 20, 160, 7),
    'pil_wing': p('M17 2l12 31-12-7-12 7z', F) + p('M37 16l9 25-9-5.500-9 5.500z', F) + p('M17 34v11M37 42v4M10 37v5M24 37v5', 'stroke-width="3"'),
    # riot
    'riot_plate': p('M6 11l11-7c2 5 12 5 14 0l11 7-4 13v20H10V24z', F) + p('M24 16v28M12 29h24M14 15l8 6M34 15l-8 6'),
    'riot_taunt': g(8.500, 11, .65, RIOT) + p('M24 18v9.500', 'stroke-width="4.400"') + c(24, 34, 2.6, S) + p('M3 5l8 7M11 4.500V12H3.500M45 5l-8 7M37 4.500V12h7.500'),
    'riot_wall': g(18, 15, .64, HELMET) + g(-2, 1, .8, RIOT.replace('0.24', '0.5')),
    'riot_quick': g(14, 3, .78, RIOT) + p('M3 12h11M1 23h11M4 34h11'),
    'riot_rock': c(24, 8, 5, F) + p('M24 13v32M14 20h20', 'stroke-width="3.600"') + p('M5 27c1 11 9 18 19 18s18-7 19-18M1 32l4-6 6 4M47 32l-4-6-6 4'),
    # ordnance
    'ord_arm': g(23, 0, .52, GRENADE_B) + p('M3 45C4 26 12 17 23 16', 'stroke-dasharray="6 5"') + p('M14 45h30M44 39v6M29 41v4M14 39v6'),
    'ord_satchel': p('M5 18h38v27H5z', F) + p('M5 18l8 14h22l8-14M13 18C13-1 35-1 35 18') + c(24, 32, 3.6, S),
    'ord_shaped': g(-2, 9, .6, GRENADE_B) + p('M28 14l16-7M29 25h17M28 36l16 7M38 5.500l6.500 1.500-3 6M41 20l5.500 5-5.500 5M41 37.500l3 6-6.500 1.500'),
    'ord_safe': burst(9, 14, 13, .5, 8, 10) + p('M40 2C24 6 14 20 13 42', 'stroke-width="3.600"') + g(19, 16, .62, HELMET),
    'ord_chain': burst(11, 34, 11.5, .5, 8, 0) + burst(27, 15, 11.5, .5, 8, 20) + burst(40, 36, 8, .5, 8, 0) + p('M17 26l3-4M33 23l3 6'),
    'ord_quick': g(15, 9, .78, GRENADE_B) + p('M1 17h13M3 27h9M1 37h13', 'stroke-width="3.800"'),
    # heavy
    'hvy_brace': g(7, -4, .72, Z6) + p('M4 45h40', 'stroke-width="4"') + p('M12 45l6-14M36 45l-6-14M24 45V31', 'stroke-width="3.600"'),
    'hvy_back': g(10, 0, .58, HELMET) + p('M6 46V36l8-7h20l8 7v10z', F) + p('M15 30l4 16M33 30l-4 16'),
    'hvy_heads': g(12, 21, .56, DROID) + p('M2 5h12M19 5h20M8 12h18M31 12h15M2 19h13M20 19h12', 'stroke-width="3.400"'),
    'hvy_chew': p('M20 14h25v29H20l5-7-6-5 6-5-6-6z', F) + p('M31 23h14M31 33h14') + p('M1 20h11M1 29h13M1 38h9', 'stroke-width="3.600"') + p('M15 11l-3-5M9 14l-5-3'),
    'hvy_hot': g(2, 13.5, .86, Z6) + p('M6 19c-4-5 4-7 0-13M14 19c-4-5 4-7 0-13M22 15c-3-4 3-6 0-11', 'stroke-width="3.200"'),
    'hvy_nowhere': g(8.500, 6, .66, DROID) + p('M4 3v42M44 3v42', 'stroke-width="4.600"') + p('M10 42h4M19 42h10M34 42h4', 'stroke-width="3.400"'),
    # arc
    'arc_close': p('M2 24h24M18 14.500l9.500 9.500-9.500 9.500', 'stroke-width="4"') + p(arcs(30, 24, 16, [(-115, 115)])) + p(arcs(30, 24, 8, [(-70, 70)])),
    'arc_lead': g(12.500, -1, .48, HELMET) + g(0, 24, .46, HELMET) + g(26, 24, .46, HELMET) + p('M6 17l5-6M42 17l-5-6'),
    'arc_ready': g(10, 10, .58, EYE) + turning(24, 24, 20.5, -60, 230, 8),
    'arc_evade': g(-3, 3, .92, RUNNER) + p('M33 3h13M36 41h10M40 13h6', 'stroke-width="3.400"') + p('M2 6h12', 'stroke-width="3.400"'),
    'arc_untouch': c(24, 24, 21, F + ' stroke-dasharray="7 4.500"') + g(9.500, 9, .6, HELMET),
    'arc_both': g(20, 1, .54, PISTOL) + g(20, 23, .54, PISTOL) + p('M1 12h15M6 7l-5 5 5 5M1 34h15M6 29l-5 5 5 5'.replace('M6 7l-5 5 5 5', '').replace('M6 29l-5 5 5 5', '')) + c(4, 12, 3.4, S) + c(4, 34, 3.4, S),
    # arf
    'arf_camo': p('M25 45C5 36 6 14 30 3c12 17 11 34-5 42z', F) + p('M25 45C24 32 25 22 29 11M25 30l-9-6M25 24l8-5M25 36l9-6'),
    'arf_track': c(20, 20, 16, F) + p('M32 32l13 13', 'stroke-width="5"') + g(7.500, 8, .52, DROID),
    'arf_ambush': g(6, -4, .74, EYE) + p('M2 46l5-15 5 9 6-16 6 14 6-14 6 16 5-9 5 15z', F),
    'arf_tell': p('M24 46C12 33 7 26 7 18.500a17 17 0 0 1 34 0C41 26 36 33 24 46z', F) + g(12, 7.500, .5, DROID),
    'arf_eyes': g(3, -3, .87, EYE) + p('M10 42l14-6 14 6') + ''.join(c(x, 42, 4, 'fill="#ffffff"') for x in (10, 24, 38)),
    # barc
    'barc_momentum': p('M4 38a20 20 0 1 1 40 0z', F) + p('M24 38l10-14', 'stroke-width="4"') + c(24, 38, 3.6, S) + p('M10 32l3.500 1M15 23l2.500 2.500M24 19.500V23'),
    'barc_slip': p('M7 45C7 30 40 32 40 9', 'stroke-width="4"') + p('M31.500 16L40 6l7 10.500') + p('M3 13h8M16 13h8M29 24h0M28 38h7M40 38h6'),
    'barc_wind': turning(24, 24, 20, 200, 345, 8) + turning(24, 24, 20, 20, 165, 8) + g(12.500, 12, .5, BOLT),
    'barc_drive': g(0, -3, .68, DROID) + p('M5 39h34M30.500 30.500l9.500 8.500-9.500 8.500', 'stroke-width="3.600"') + p('M31 6l12 12M43 6L31 18'),
    'barc_throttle': g(4, 8, .92, SPEEDER) + p('M1 14h14M4 7h20M8 45h26'),
    'barc_speed': g(-1, 14, .7, SPEEDER) + burst(37, 14, 11, .5, 9, 5) + p('M1 13h13M5 6h15'),
    # officers (Dec 23)
    'off_voice': g(-3, 7, .74, HELMET) + p(arcs(28, 25, 6, [(-48, 48)]) + arcs(28, 25, 12.5, [(-48, 48)]) + arcs(28, 25, 19, [(-48, 48)]), 'stroke-width="3.400"'),
    'off_example': p('M9 46V3', 'stroke-width="4"') + p('M9 5h35l-7 12.500 7 12.500H9z', F) + g(12.500, 7, .43, STAR) + p('M3 46h13'),
    'off_plan': p('M3 9l14-5 14 5 14-5v35l-14 5-14-5-14 5z', F) + p('M17 4v35M31 9v35', 'stroke-width="2"') + p('M9 32c4-10 12 2 15-8 1.500-5 5-6 9-6', 'stroke-dasharray="4 4.500"') + p('M35 13l7 7M42 13l-7 7', 'stroke-width="3.600"'),
    'off_payback': g(1, -1, .52, HELMET, -28) + p('M31 9h2.500a11.500 11.500 0 0 1 0 25H8M17 24.500L7 34l10 9.500', 'stroke-width="4.400"') + burst(39, 41, 6, .45, 7, 0, S),
    # commando
    'cmdo_shield': SHIELD + g(11.500, 11, .52, BOLT),
    'cmdo_alone': g(9.500, 9, .6, HELMET) + p('M4 12V4h8M4 4l7 7M44 12V4h-8M44 4l-7 7M4 36v8h8M4 44l7-7M44 36v8h-8M44 44l-7-7'),
    'cmdo_cells': p('M11 9h26v35H11z', F) + p('M18 9V4h12v5') + g(12.500, 14.500, .48, BOLT),
    'cmdo_hard': c(24, 24, 15, F) + p('M24 3v9M24 36v9M3 24h9M36 24h9') + p('M7 41L41 7', 'stroke-width="5"'),
    'cmdo_clear': g(-1, 2, .92, DOOR) + p('M33 11h13M35 21h11M33 31h13', 'stroke-width="3.800"'),
}

ABILITIES = {
    'suppress': g(13, 17, .64, DROID) + p('M2 5h13M20 5h24M2 14h22M30 14h15M2 23h11', 'stroke-width="3.600"'),
    'double': p('M4 8h22l12 7-12 7H4zM11 27h22l12 7-12 7H11z', F) + p('M12 8v14M19 27v14'),
    'checkpoint': g(10, 10, .58, EYE) + p(arcs(24, 24, 20.5, [(-72, -18), (18, 72), (108, 162), (198, 252)]), 'stroke-width="3.600"'),
    'baton': p('M4 44l22-22', 'stroke-width="7"') + p('M11 29l8 8') + g(20, 0, .56, BOLT_F),
    'revive': c(31, 8, 5, S) + p('M31 16v14l-7 15M31 30l7 15M20 24l11-6 11 6', 'stroke-width="4"') + p('M9 45V16M2 23.500L9 15l7 8.500', 'stroke-width="3.400"'),
    'bacta': GRENADE + p('M24 20v16M16 28h16', 'stroke-width="4.400"'),
    'flare': c(24, 19, 6, S) + rays(24, 19, 10.5, 17, range(0, 360, 45)) + p('M24 37c-4 3 4 5 0 9'),
    'firemission': p('M3 36C5 15 16 5 27 15', 'stroke-dasharray="6 5"') + burst(32, 32, 15, .5, 9, 5) + p('M22 7l8 11-13-2z', S),
    'headshot': g(6, 5, .78, DROID) + p('M24 1v9M24 38v9M1 24h8M39 24h8M4 11V4h7M37 4h7v7M44 37v7h-7M11 44H4v-7'),
    'killzone': p('M24 44L8 14a34 34 0 0 1 32 0z', F.replace('0.24', '0.3') + ' stroke="none"') + p('M24 44L8 14M24 44V9M24 44l16-30M4 21l3.500-8 8 3M18 14l6-7 6 7M44 21l-3.500-8-8 3', 'stroke-width="3.400"'),
    'slice': g(8, 8, .64, DROID) + turning(24, 24, 20.5, -50, 235, 8),
    'fallin': p('M4 7l15 17L4 41M17 7l15 17-15 17M30 7l15 17-15 17', 'stroke-width="4.400"'),
    'blackout': g(-1, 12, .74, DROID) + p(arcs(27, 21, 9, [(-80, -10)]) + arcs(27, 21, 17, [(-80, -10)])) + p('M4 5l40 39', 'stroke-width="4.400"'),
    'smoke': CLOUD + p('M6 44h16M29 44h13'),
    'dart': p('M4 44l17-17', 'stroke-width="4"') + p('M4 34v10h10M21 27l3-9 7 7z', F) + p(arcs(27, 21, 11, [(-80, -10)]) + arcs(27, 21, 19, [(-80, -10)])),
    'supply': p('M5 20C5 9 13 3 24 3s19 6 19 17c-3-3-7-3-9.500 0-2.500-3-7-3-9.500 0-2.500-3-7-3-9.500 0-2.500-3-6.500-3-9.500 0z', F) + p('M5 20l12 11M43 20L31 31M24 20v11M15 31h18v14H15zM15 37h18', F),
    'dustoff': g(6, -4, .74, LAAT) + p('M24 46V31M16 38l8-8 8 8', 'stroke-width="3.800"') + p('M5 40h7M8.500 36.500v7M36 40h7M39.500 36.500v7'),
    'bash': g(-4, 4, .8, RIOT, -8) + burst(38, 23, 9.5, .42, 7, 0, 'fill="#ffffff" fill-opacity="0.5"') + p('M37 6l3-4M37 40l3 4'),
    'phalanx': g(-5, 9, .62, RIOT) + g(23, 9, .62, RIOT) + g(7, 3, .72, RIOT.replace('0.24', '0.5')),
    'popper': GRENADE + g(13, 17, .46, BOLT) + p('M2 20l4 3M2 36l4-3M46 24l-4 1M45 38l-4-3'),
    'rocket': g(5, 1, .92, ROCKET, 45),
    'rps6': g(0, 2, 1, RPS6),
    'z6': g(0, 0, 1, Z6),
    'dc15a': g(0, 0, 1, DC15A),
    'sweep': p('M24 45L3 17a30 30 0 0 1 42 0z', F.replace('0.24', '0.3') + ' stroke="none"') + p('M24 45L3 17M24 45L13 25M24 45V22M24 45l11-20M24 45l21-28', 'stroke-width="3"') + c(3.500, 11, 3, S) + c(14, 5.500, 3, S) + c(24, 4, 3, S) + c(34, 5.500, 3, S) + c(44.500, 11, 3, S),
    'wall': p('M3 4h42v14H3z', F.replace('0.24', '0.34') + ' stroke="none"') + p('M7 18V4M15.500 18V4M24 18V4M32.500 18V4M41 18V4', 'stroke-width="4"') + g(7, 16, .72, Z6),
    'rungun': g(-5, 4, .9, RUNNER) + g(27, 0, .44, SCOPE, 0, 2.4),
    'fan': g(24.500, 15, .54, PISTOL) + f'<g transform="translate(23.500 15) scale(-.54 .54)" stroke-width="5.200">{PISTOL}</g>' + p('M24 12V3M13 13L8 5M35 13l5-8'),
    'probe': c(24, 17, 13.5, F) + c(24, 17, 5.5, S) + p('M14 27L7 44M20.500 30l-2.500 15M27.500 30l2.500 15M34 27l7 17M10.500 17H4M37.500 17H44M31 5l4-4'),
    'mine': p('M6 34h36l-5 10H11z', F) + p('M13 34a11 11 0 0 1 22 0') + c(24, 29, 2.8, S) + p(arcs(24, 29, 17, [(-125, -55)]) + arcs(24, 29, 25, [(-120, -60)])),
    'cable': p('M3 4c12 0 15 5 21 11') + p('M24 15v14a10 10 0 1 1-20-1M24 15l11 11M4 28l-2.500 6M4 28l5.500 4M24 15h13a8 8 0 0 1 8 8M45 23l-5-3M45 23l3-5', 'stroke-width="3.600"') ,
    'sticky': p('M7 15h34v26H7z', F) + c(24, 28, 7.5) + p('M24 23.500V28l3.500 2M12 15v26M36 15v26M24 15V9M17 5l3 3M31 5l-3 3M24 2v2'),
    'antiarmour': p('M2 15h18l12 9-12 9H2z', F) + p('M9 15v18') + p('M35 3v13M35 32v13M42 3v14l4 3M42 45V31l4-3', 'stroke-width="3.800"'),
    'reserves': g(8, -5, .66, LAAT) + g(1.500, 24, .48, HELMET, 0, 2.6) + g(23.500, 24, .48, HELMET, 0, 2.6),
    'again': turning(24, 24, 20.5, 200, 345, 8) + turning(24, 24, 20.5, 20, 165, 8) + g(10.500, 10, .56, STAR),
    'blade': p('M45 3L22 21l-3 8 8-3z', F) + p('M45 3L23 25') + p('M4 34l10-12 12 12-12 11H6z', F) + p('M12 24l12 12M4 34l8 9', 'stroke-width="2.600"'),
    'loud': burst(24, 24, 23, .66, 9, -10) + p('M24 13.500V26', 'stroke-width="5"') + c(24, 33.5, 3, S),
}

HEAD = '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 48 48" fill="none" stroke="#ffffff" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">'

for folder, icons in (('perks', PERKS), ('battle', ABILITIES)):
    os.makedirs(f'{out}/{folder}', exist_ok=True)
    for k, v in icons.items():
        open(f'{out}/{folder}/{k}.svg', 'w').write(HEAD + v + '</svg>\n')
print(len(PERKS), 'perks,', len(ABILITIES), 'abilities')
