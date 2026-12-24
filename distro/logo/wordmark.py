# The word mark: text in a heavy display face, its Y drawn as an antibody.
# wordmark.py FONT.ttf OUT.svg [--sheet LABEL]       a sheet to look at
# wordmark.py FONT.ttf OUT.svg --plymouth NAME       the words under the boot splash, on nothing   (fonts: OFL, logo/fonts/)
import sys, math
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.boundsPen import BoundsPen

INK, DIM, GREEN, BG = '#e8e8ea', '#8e8e94', '#009900', '#2b2b2e'

class Face:
    def __init__(self, path, wght=None):
        f = TTFont(path)
        if 'fvar' in f and wght and 'wght' in [a.axisTag for a in f['fvar'].axes]:
            from fontTools.varLib.instancer import instantiateVariableFont
            f = instantiateVariableFont(f, {'wght': wght})
        self.f, self.gs, self.cmap = f, f.getGlyphSet(), f.getBestCmap()
        self.upm = f['head'].unitsPerEm
        self.cap = f['OS/2'].sCapHeight or self.bounds('H')[3]
        b = self.bounds('I'); self.stem = b[2] - b[0]
    def name(self, ch): return self.cmap[ord(ch)]
    def adv(self, ch): return self.f['hmtx'][self.name(ch)][0]
    def bounds(self, ch):
        p = BoundsPen(self.gs); self.gs[self.name(ch)].draw(p); return p.bounds
    def path(self, ch):
        p = SVGPathPen(self.gs); self.gs[self.name(ch)].draw(p); return p.getCommands()

def antibody(face, x0, angle=34, s=None):
    """The Y as an antibody, in font units (y up): a stem, two arms (heavy chains) with round ends,
    and beside each arm, outside it, a shorter light chain. Wider than the face's own Y."""
    H, w = face.cap, face.stem
    aw, lw, gap = 0.86 * w, 0.44 * w, 0.20 * w
    if s:                                                       # thin, but never gone: at least 1.3 px, 1.1 px apart
        lw, gap = max(lw, 1.3 / s), max(gap, 1.1 / s)
    off = aw / 2 + gap + lw / 2
    jy, top = 0.36 * H, H - aw / 2
    hx = (top - jy) * math.tan(math.radians(angle))
    side = face.bounds('H')[0]                                  # the face's side bearing
    reach = hx + off * math.cos(math.radians(angle)) + lw / 2
    cx = x0 + side + reach
    out = [f'<rect x="{cx-w/2:.1f}" y="0" width="{w:.1f}" height="{jy+w*.3:.1f}"/>']
    for s in (-1, 1):
        ex, ey = cx + s * hx, top
        out.append(f'<line x1="{cx:.1f}" y1="{jy:.1f}" x2="{ex:.1f}" y2="{ey:.1f}" stroke-width="{aw:.1f}"/>')
        dx, dy = ex - cx, ey - jy; L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
        nx, ny = s * uy, -s * ux                      # outward and down
        p = [(cx + dx * t + nx * off, jy + dy * t + ny * off) for t in (0.40, 0.96)]
        out.append(f'<line x1="{p[0][0]:.1f}" y1="{p[0][1]:.1f}" x2="{p[1][0]:.1f}" y2="{p[1][1]:.1f}" stroke-width="{lw:.1f}"/>')
    return (f'<g fill="{GREEN}" stroke="{GREEN}" stroke-linecap="round">' + ''.join(out) + '</g>'), 2 * (side + reach)

def line(face, text, px, x, y, track=0.0, colors=None, ab=None):
    """text with cap height px, its baseline at y; returns svg and width in px"""
    s = px / face.cap; out = []; pen = 0
    for i, ch in enumerate(text):
        if ch == ' ':
            pen += face.adv(' ') + track * face.upm; continue
        g = f'<g transform="translate({x + pen*s:.2f},{y}) scale({s:.5f},{-s:.5f})">'
        if ch == 'Y' and (ab is None or i in ab):
            body, A = antibody(face, 0, s=s); out.append(g + body + '</g>')
        else:
            A = face.adv(ch)
            out.append(g + f'<path fill="{(colors or {}).get(i, INK)}" d="{face.path(ch)}"/></g>')
        pen += A + track * face.upm
    return ''.join(out), (pen - track * face.upm) * s

def width(face, text, px, track=0.0):
    return line(face, text, px, 0, 0, track)[1]

if __name__ == '__main__':
    fpath, out = sys.argv[1], sys.argv[2]
    TAG = 'TUX RECEIVES ANTIBODY COCKTAIL THERAPY'
    if '--plymouth' in sys.argv:
        name = sys.argv[sys.argv.index('--plymouth') + 1]
        face = Face(fpath, wght=700)
        big, small, gap, pad = 34, 9, 12, 2            # cap heights and the space between, in px
        bright = {0: INK, 4: INK, 13: INK, 22: INK, 31: INK}
        tw = line(face, TAG, small, 0, 0, 0.12, ab={20})[1]
        nw = width(face, name, big, 0.03)
        W = int(max(tw, nw)) + 2 * pad; H = big + gap + small + 2 * pad
        parts = [line(face, name, big, (W - nw) / 2, pad + big, 0.03)[0],
                 line(face, TAG, small, (W - tw) / 2, pad + big + gap + small, 0.12,
                      {i: bright.get(i, DIM) for i in range(len(TAG))}, ab={20})[0]]
        open(out, 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">' + ''.join(parts) + '</svg>')
        sys.exit()
    label = sys.argv[sys.argv.index('--sheet') + 1] if '--sheet' in sys.argv else ''
    face = Face(fpath, wght=700)
    W, H = 760, 330
    big, small, mid = 96, 15, 52
    tag = 'TUX RECEIVES ANTIBODY COCKTAIL THERAPY'
    initials = {0: INK, 4: INK, 13: INK, 22: INK, 31: INK}
    dim = {i: (initials.get(i, DIM)) for i in range(len(tag))}
    parts = [f'<rect width="{W}" height="{H}" fill="{BG}"/>']
    if label: parts.append(f'<text x="16" y="26" font-family="sans-serif" font-size="15" fill="{DIM}">{label}</text>')
    wt = width(face, 'TRACT', big, 0.02)
    parts.append(line(face, 'TRACT', big, (W - wt) / 2, 150, 0.02)[0])
    ws = line(face, tag, small, 0, 0, 0.10, ab={20})[1]
    parts.append(line(face, tag, small, (W - ws) / 2, 186, 0.10, dim, ab={20})[0])
    wa = width(face, 'ANTIBODY', mid, 0.03)
    parts.append(line(face, 'ANTIBODY', mid, (W - wa) / 2, 290, 0.03)[0])
    open(out, 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">' + ''.join(parts) + '</svg>')
