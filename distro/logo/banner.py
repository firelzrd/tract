# The banner of the repository page: the mascot beside the word mark, on the dark of the wallpaper.
# banner.py FONT.ttf OUT.svg MASCOT.svg     (all in paths: no font is needed to show it; the mascot: nap/tux.svg)
import sys, re, random
sys.path.insert(0, __import__('os').path.dirname(__file__))
from wordmark import Face, line, width, INK, DIM

W, H = 1280, 400
face = Face(sys.argv[1], wght=700)
m = open(sys.argv[3]).read()
vb = re.search(r'viewBox="([^"]*)"', m).group(1); inner = re.search(r'<svg[^>]*>(.*)</svg>', m, re.S).group(1)
S = 340; SX = 150
mx, my = 272, (H - 250) / 2
big, small, mid = 112, 16, 27
motto = 'EVERY CLICK, CONSIDERED'; GREEN_L = '#3fbf4f'
tag = 'TUX RECEIVES ANTIBODY COCKTAIL THERAPY'
bright = {0: INK, 4: INK, 13: INK, 22: INK, 31: INK}   # the initials, which spell the name
wt = width(face, 'TRACT', big, 0.03); ws = line(face, tag, small, 0, 0, 0.12, ab={20})[1]
tx = mx + S + 70
base = H / 2 + big / 2 - 44
random.seed(7)
plus = []; pts = []
while len(plus) < 11:                                # faint plus marks, as on the wallpaper, clear of the words
    x, y, r = random.uniform(560, 1250), random.uniform(30, 370), random.uniform(7, 15)
    if x < 1050 and 70 < y < 330: continue
    if any((x - a) ** 2 + (y - b) ** 2 < 110 ** 2 for a, b in pts): continue
    pts.append((x, y))
    plus.append(f'<path d="M{x-r:.0f} {y:.0f}h{2*r:.0f}M{x:.0f} {y-r:.0f}v{2*r:.0f}" stroke="#2f8f3f" stroke-opacity="{random.uniform(.08,.16):.2f}" stroke-width="{r*.75:.1f}" stroke-linecap="round"/>')
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#1e1f22"/><stop offset="1" stop-color="#303236"/></linearGradient>
<linearGradient id="wave" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffffff" stop-opacity=".015"/><stop offset="1" stop-color="#ffffff" stop-opacity=".06"/></linearGradient>
<radialGradient id="glow" cx="{mx+S/2}" cy="{H/2}" r="260" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#009900" stop-opacity=".16"/><stop offset="1" stop-color="#009900" stop-opacity="0"/></radialGradient>
<clipPath id="c"><rect width="{W}" height="{H}" rx="18"/></clipPath>
</defs>
<g clip-path="url(#c)">
<rect width="{W}" height="{H}" fill="url(#bg)"/>
<path d="M0 330 C 380 300, 760 200, 1280 150 L1280 400 L0 400Z" fill="url(#wave)"/>
{''.join(plus)}
<rect width="{W}" height="{H}" fill="url(#glow)"/>
</g>
<svg x="{SX}" y="{(H - S) / 2}" width="{S+60}" height="{S}" viewBox="{vb}">{inner}</svg>
{line(face, 'TRACT', big, tx, base, 0.03)[0]}
{line(face, tag, small, tx + 4, base + 40, 0.12, {i: bright.get(i, DIM) for i in range(len(tag))}, ab={20})[0]}
{line(face, motto, mid, tx + 3, base + 40 + 26 + mid, 0.10, {i: GREEN_L for i in range(len(motto))}, ab=set())[0]}
</svg>'''
open(sys.argv[2], 'w').write(svg)
print(f'{sys.argv[2]}: text {tx:.0f}..{tx+max(wt,ws):.0f} of {W}')
