#!/bin/bash
# The images of the boot splash, from the logo: make.sh. Kept in frames/, as the build has no GdkPixbuf for Python.
cd "$(dirname "$0")"; rm -rf frames; mkdir frames
/usr/bin/python3 -I ../../logo/nap/make.py frames > nap.txt
sed -n 1p nap.txt | tee frames.txt; sed -n 2p nap.txt | tee ending.txt; rm nap.txt
# the words that come out under the logo at the end (the font: logo/fonts/, OFL)
/usr/bin/python3 ../../logo/wordmark.py ../../logo/fonts/Anton-Regular.ttf w.svg --plymouth TRACT
echo '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="40"><rect x=".5" y=".5" width="319" height="39" rx="8" fill="#1f1f22" stroke="#5a5a60"/><g fill="#a8a8ae"><rect x="15" y="18" width="16" height="12" rx="2"/></g><path d="M18.5 18v-4a4.5 4.5 0 0 1 9 0v4" fill="none" stroke="#a8a8ae" stroke-width="2.4"/></svg>' > e.svg
echo '<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><circle cx="4" cy="4" r="4" fill="#e8e8ea"/></svg>' > b.svg
/usr/bin/python3 - <<'P'
import gi; gi.require_version('GdkPixbuf','2.0'); from gi.repository import GdkPixbuf as G
from PIL import Image; import glob
for a,b in (('e','entry'),('b','bullet'),('w','word')): G.Pixbuf.new_from_file(a+'.svg').savev(f'frames/{b}.png','png',[],[])
for f in glob.glob('frames/f*.png'): Image.open(f).convert('RGB').save(f,optimize=True)
P
rm e.svg b.svg w.svg; du -sh frames
