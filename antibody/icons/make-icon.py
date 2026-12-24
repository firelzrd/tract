# makes org.antibody.Antibodies.svg: a chunky immunoglobulin G (the Y), fitted to the 64 px canvas
import math, sys
W = 9.0            # chain thickness
G = W + 1.6        # distance between neighbouring chains
STEM, ARM, LIGHT0, TIP = 19.0, 16.0, 4.5, 6.5   # lengths: stem, heavy chain of an arm, where the light chain starts, tips
ANGLE = 34
HC = LC = VC = '#009900'   # one green, that of the logo (the plus signs of the boot splash, the Y of the word mark)
segs = []          # (x0, y0, x1, y1, colour), hinge of the stem at y = 0
for side in (-1, 1):
    px = side * G / 2
    segs.append((px, 0, px, STEM, HC))
    a = math.radians(ANGLE) * side
    def T(x, y):
        x *= side
        return (px + x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a))
    for x, y0, y1, c in ((0, 0, -ARM, HC), (G, -LIGHT0, -ARM, LC), (0, -ARM - 1.4, -ARM - 1.4 - TIP, VC), (G, -ARM - 1.4, -ARM - 1.4 - TIP, VC)):
        segs.append((*T(x, y0), *T(x, y1), c))
r = W / 2
xs = [v for s in segs for v in (s[0], s[2])]; ys = [v for s in segs for v in (s[1], s[3])]
x0, x1, y0, y1 = min(xs) - r, max(xs) + r, min(ys) - r, max(ys) + r
k = 58 / max(x1 - x0, y1 - y0)                       # fill the canvas with a 3 px margin
ox, oy = 32 - k * (x0 + x1) / 2, 32 - k * (y0 + y1) / 2
f = lambda v: round(v, 2)
out = ['<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">',
       '  <!-- Antibodies: an immunoglobulin G in one green, that of the logo: heavy',
       '       chains (the stem and the inner side of each arm) and light chains (the outer side of each arm), no bonds.',
       '       Made by make-icon.py. -->',
       f'  <g transform="translate({f(ox)} {f(oy)}) scale({f(k)})" fill="none" stroke-linecap="round">',
       f'    <g stroke-width="{W}">']
out += [f'      <path d="M{f(a)} {f(b)} L{f(c)} {f(d)}" stroke="{col}"/>' for a, b, c, d, col in segs]
out += ['    </g>',
        '  </g>', '</svg>']
open(sys.argv[1], 'w').write('\n'.join(out) + '\n')
