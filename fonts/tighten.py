"""Make the tight version of UDEV Gothic JPDOC: lines as high as the characters (1.0 em instead of 1.16), shapes unchanged.

python3 -I tighten.py UDEVGothicJPDOC-*.ttf OUTDIR
The licence keeps the name "UDEV Gothic" for the original, so the result has another name."""
import os, sys
from fontTools.ttLib import TTFont
FAMILY = 'UD Gothic Tight JPDOC'
*files, out = sys.argv[1:]
for f in files:
    t = TTFont(f, recalcTimestamp=False); n = t['name']; version = n.getDebugName(5).split(';')[0]
    bold, italic = 'Bold' in os.path.basename(f), 'Italic' in os.path.basename(f)
    style = ' '.join(s for s, on in (('Bold', bold), ('Italic', italic)) if on) or 'Regular'
    ps = FAMILY.replace(' ', '') + '-' + style.replace(' ', '')
    for i in (3, 4, 6, 16, 17, 18, 21, 22): n.removeNames(nameID=i)
    copy = n.getDebugName(0)
    n.removeNames(nameID=0); n.removeNames(nameID=1); n.removeNames(nameID=2); n.removeNames(nameID=5)
    for i, s in {0: copy.rstrip() + '\nLine height changed and renamed from UDEV Gothic JPDOC ' + version, 1: FAMILY, 2: style, 3: f'{version};{ps}', 4: FAMILY if style == 'Regular' else f'{FAMILY} {style}', 5: version, 6: ps}.items():
        n.setName(s, i, 3, 1, 0x409)
    up, down = 1638, 410   # 2048 units
    t['hhea'].ascent = t['OS/2'].sTypoAscender = t['OS/2'].usWinAscent = up
    t['hhea'].descent = t['OS/2'].sTypoDescender = -down; t['OS/2'].usWinDescent = down
    t['hhea'].lineGap = t['OS/2'].sTypoLineGap = 0
    t['OS/2'].fsSelection = t['OS/2'].fsSelection & ~0x61 | (0x20 if bold else 0) | (1 if italic else 0) | (0 if bold or italic else 0x40)
    t['head'].macStyle = bold | italic << 1
    t.save(f'{out}/{ps}.ttf'); print(ps, version)
