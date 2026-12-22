"""Draws the ground battle's icons for the glass look: white lines with a faint
fill, on a 48 grid. The game tints them (pale blue ready, amber picked, grey when
they can't be used), so one white drawing is all each needs.

    python3 tools/battle_icons.py [out_dir]     (default assets/ui/glass/battle)
"""
import math, os, sys

out = sys.argv[1] if len(sys.argv) > 1 else "assets/ui/glass/battle"
os.makedirs(out, exist_ok=True)

F = 'fill="#ffffff" fill-opacity="0.24"'
S = 'fill="#ffffff" stroke="none"'


def arcs(cx, cy, r, spans):
    d = ''
    for a, b in spans:
        def p(t):
            return cx + r * math.cos(math.radians(t)), cy + r * math.sin(math.radians(t))
        x, y = p(a)
        u, v = p(b)
        d += 'M%.2f %.2fA%s %s 0 0 1 %.2f %.2f' % (x, y, r, r, u, v)
    return d


ICONS = {
    'shoot': f'<circle cx="24" cy="24" r="13" stroke="none" {F}/><path d="{arcs(24,24,14,[(18,72),(108,162),(198,252),(288,342)])}"/><path d="M24 4v12M24 32v12M4 24h12M32 24h12"/><circle cx="24" cy="24" r="2.8" {S}/>',
    'overwatch': f'<path d="M4 25C10 15 17 11 24 11s14 4 20 14C38 35 31 39 24 39S10 35 4 25z" {F}/><circle cx="24" cy="25" r="7"/><circle cx="24" cy="25" r="2.8" {S}/><path d="M24 2v4M11 5l2 3.5M37 5l-2 3.5"/>',
    'interact': f'<path d="M19 29V13a3.5 3.5 0 0 1 7 0v10a3.3 3.3 0 0 1 6.5.6v1.2a3.3 3.3 0 0 1 6.5.7V32c0 8-4.5 13-11.5 13H25c-5 0-7.5-2.2-10-6l-5-7.5c-2-3.5 2.2-6.2 4.8-3.7z" {F}/><path d="M12.5 17a10.5 10.5 0 1 1 20 0"/>',
    'mark': f'<path d="M4 13V4h9M35 4h9v9M44 35v9h-9M13 44H4v-9"/><g transform="translate(7.5 7.5) scale(.68)" stroke-width="4.2"><path d="M15 9c5-5 13-4.5 16.5 1l3 8 6 17.5c.8 2.5-.8 4.5-3.5 4.5h-5.5L20 25h-5c-4-3-4.5-11 0-16z" {F}/><circle cx="25.5" cy="16" r="3.6" {S}/><path d="M31 30l5 -1.5"/></g>',
    'medkit': f'<rect x="5" y="14" width="38" height="28" rx="4" {F}/><path d="M16 14v-4a4 4 0 0 1 4-4h8a4 4 0 0 1 4 4v4"/><path d="M24 20.5v15M16.5 28h15" stroke-width="5"/>',
    'grenade': f'<circle cx="24" cy="28" r="15" {F}/><path d="M10 23.5h28M10 32.5h28"/><rect x="19.5" y="25.5" width="9" height="5" {S}/><path d="M19 13V6h10v7M29 6.5l7 5"/>',
    'pistol': f'<path d="M5 13h30v3h8v5h-8v6H25l-2.5 6H18l-2 9H7l3-15H5z" {F}/><path d="M12 19.5h15"/>',
    'rally': f'<path d="M7 21L24 8l17 13v7L24 15 7 28z" {F}/><path d="M7 38l17-13 17 13M7 45.5L24 33l17 12.5"/>',
    'stun': f'<path d="{arcs(24,24,19,[(-60,60),(120,240)])}"/><path d="M28 5L13.5 26h9L19.5 43 35 21h-9.5z" {F}/>',
    'shield': f'<path d="M13 4h22l4 6v20L31 44H17L9 30V10z" {F}/><path d="M16 13h16v6H16z"/><path d="M24 26v11"/>',
    'sprint': '<circle cx="31" cy="8" r="4.2" fill="#ffffff" stroke="none"/><path d="M28 17l-7 12 8 6-2 10M21 29l-5 7H7M28 17H18l-5 7M28.5 18l5 6h7" stroke-width="4"/><path d="M4 12h9M3 20h5"/>',
    'strafe': f'<path d="M4 23c1.5-6 6-9 12-9h14l5-6h9l-4 9v5l-7 5H10c-4 0-6.5-1.5-6-4z" {F}/><path d="M13 14l5-7h13M11 14.5V21H4.5M19 20h10v7"/><path d="M13 34l-4 9M23 34l-4 9M33 34l-4 9"/>',
    'strike': f'<path d="M5 6h38L29 17H19z" {F}/><path d="M19 6V2.5M29 6V2.5M16 22v9M24 22v13M32 22v9"/><path d="M9 37.5c-3 1-4.5 2-4.5 3.3C4.5 43.5 13 46 24 46s19.5-2.5 19.5-5.2c0-1.3-1.5-2.3-4.5-3.3"/>',
    'droid': f'<path d="M15 9c5-5 13-4.5 16.5 1l3 8 6 17.5c.8 2.5-.8 4.5-3.5 4.5h-5.5L20 25h-5c-4-3-4.5-11 0-16z" {F}/><circle cx="25" cy="15.5" r="3" {S}/><path d="M29.5 30l6-2M14.5 25L12 44M21 27l1 17"/>',
    'door': f'<path d="M7 44V8l5-4h24l5 4v36z" {F}/><path d="M24 5v38M18 21v7M30 21v7M3 44h42"/>',
    'terminal': f'<path d="M5 6h38v25H5z" {F}/><path d="M13 14l5 4.5-5 4.5M23 24h10M24 31v7M12 43l3-5h18l3 5z"/>',
    'crate': f'<path d="M5 17l5-9h28l5 9v24H5z" {F}/><path d="M5 17h38M19 17v8h10v-8M12 34h6"/>',
    'patch': '<path d="M4 32h9l7-5h8a3.5 3.5 0 0 1 0 7h-6M31 31.5l8-4.5c3.5-1.5 6 2 3 4.5L30 41H4"/><path d="M25 4v14M18 11h14" stroke-width="4.5"/>',
    # What the leader can shout (BattleCommand): sergeant, warrant officer, then the officers by their style.
    'order_move': '<path d="M7 9l12 15L7 39M19 9l12 15-12 15M31 9l12 15-12 15" stroke-width="4"/>',
    'order_up': f'<path d="M24 5L36 19h-7v15H19V19h-7z" {F}/><path d="M8 34V23M4 27.5l4-5 4 5M40 34V23M36 27.5l4-5 4 5M4 43h40"/>',
    'order_charge': f'<path d="M12 45L22.5 4"/><path d="M21.5 7c6-4 11 3 21-1l-4 17c-9 4-14-3-21 1z" {F}/><path d="M4 14h8M3 22h7M4 30h4"/>',
    'order_dig': f'<path d="M14 19c0-7 4.5-12 10-12s10 5 10 12z" {F}/><path d="M11 19h26"/><rect x="10" y="24" width="14" height="9" rx="4.5" {F}/><rect x="24" y="24" width="14" height="9" rx="4.5" {F}/><rect x="3" y="33" width="14" height="9" rx="4.5"/><rect x="17" y="33" width="14" height="9" rx="4.5"/><rect x="31" y="33" width="14" height="9" rx="4.5"/>',
    'order_kit': f'<path d="M7 25h34v18H7z" {F}/><path d="M7 25l-4-7M41 25l4-7M24 4v15M17 13l7 7 7-7M19 34h10"/>',
    'order_watch': f'<circle cx="24" cy="29" r="3.4" {S}/><path d="M24 22L15 4h18zM17 31L3 22v20zM31 31l14-9v20z" {F}/>',
    'charge': f'<path d="M8 20h32v22H8z" {F}/><path d="M18 20v22M30 20v22M24 20v-7c0-5 5-7 9-5M39 3v4M44 8h-4M38 11l3 3"/>',
}

for k, v in ICONS.items():
    # (The droid's head is in the general set: the goal and the squad use it too.)
    open(f'{out}/{"../" if k == "droid" else ""}{k}.svg', 'w').write('<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="0 0 48 48" fill="none" stroke="#ffffff" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">'+v+'</svg>\n')
print(' '.join(ICONS))
