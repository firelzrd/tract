#!/usr/bin/python3
# The boot splash: Tux naps on a pillow, breathing and blinking, green + rise from behind and fade; at the end the +
# come to their places. nap/make.py DIR writes DIR/f*.png and end*.png and prints the lines of frames.txt, ending.txt.
import os, re, math, io, sys, shutil
import gi, cairo
gi.require_version('Rsvg','2.0'); from gi.repository import Rsvg
from PIL import Image

SWELL=0.004; RISE=10.0
HERE=os.path.dirname(os.path.abspath(__file__))
src=open(HERE+'/tux.svg').read(); closed=open(HERE+'/tux-closed.svg').read()
eyes_open=src[src.index('<g id="face">')+len('<g id="face">'):src.index('<path id="beak-under"')]
eyes_shut=closed[closed.index('<g id="eyes-closed"'):closed.index('<path id="beak-under"')]

def weight(y):                       # 0 at the chest and the bottom, 1 around the middle of the belly
    return math.sin(math.pi*(y-540)/522) if 540<y<1062 else 0.0
def lift(y):                         # 1 from the chest up (the head rides on it), 0 at the bottom
    return 1.0 if y<=620 else 0.0 if y>=1062 else (1+math.cos(math.pi*(y-620)/442))/2
def warp(d,b):
    def f(m):
        x,y=float(m[1]),float(m[2])
        return '%.2f,%.2f'%(x+(x-740)*SWELL*weight(y)*b, y-RISE*lift(y)*b)
    return re.sub(r'(-?[\d.]+),(-?[\d.]+)',f,d)
def warp_paths(chunk,b):
    return re.sub(r' d="([^"]*)"',lambda m:' d="%s"'%warp(m[1],b),chunk)
def left_dx(b): return (450-740)*SWELL*weight(700)*b
def left_dy(b): return -RISE*lift(640)*b
def head_dy(b): return -RISE*b

i0=src.index('<g transform="translate(0,36)">')+len('<g transform="translate(0,36)">')
i1=src.index('<g transform="translate(556,578)')
i2=src.index('</g>',i1)+4
i3=src.index('<g id="face">')
pre,body,lwing,rwing,rest=src[:i0],src[i0:i1],src[i1:i2],src[i2:i3],src[i3:]
i4=rest.index('<g id="feet"')
face,rest=rest[:i4],rest[i4:]

def frame_svg(b,shut):
    s=pre+warp_paths(body,b)+'<g transform="translate(%.2f,%.2f)">'%(left_dx(b),left_dy(b))+lwing+'</g>'+warp_paths(rwing,b)+'<g transform="translate(0,%.2f)">'%head_dy(b)+face+'</g>'+rest
    if shut:
        assert eyes_open in s; s=s.replace(eyes_open,eyes_shut)
    return s
def render(svg):
    surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); cr=cairo.Context(surf)
    h=Rsvg.Handle.new_from_data(svg.encode()); r=Rsvg.Rectangle(); r.x=r.y=0; r.width=W; r.height=H
    h.render_document(cr,r)
    buf=io.BytesIO(); surf.write_to_png(buf); buf.seek(0)
    return Image.open(buf).convert('RGBA')

W,H=267,200; FPS=25; T=4.0; LIFE=2.8; BORN=0.3; N=200; START=100; BLINKT=(2.90,3.10)
BG=(43,43,46,255)
static=re.search(r'<g id="plus".*?</g>\n',pre,re.S)
if static: statics=static[0]; pre=pre.replace(statics,'')
else: statics=re.search(r'<g id="plus".*?</g>\n',rest,re.S)[0]; rest=rest.replace(statics,'')
# x, scale, time of birth in the cycle, start y (behind the pillow or Tux), end y
P=[(250,1.0,0.0,780,330),(640,.62,0.4,330,60),(1190,1.0,0.8,450,110),(520,.75,1.3,420,90),(1050,.55,1.8,330,60),
   (1360,.60,2.1,460,190),(400,.55,2.5,520,150),(1520,.66,2.9,820,420),(130,.55,3.3,950,560)]
cl=lambda x:max(0,min(1,x))
def pluses(t):
    o=[]
    for x,z,ph,y0,y1 in P:
        b=BORN+ph
        if t<b: continue
        a=(t-b)%T/LIFE
        if a>=1: continue
        y=y0+(y1-y0)*(1-(1-a)**1.6); xx=x+16*math.sin(2*math.pi*(a*1.3+ph)); k=z*(.55+.45*(1-(1-cl(a/.25))**3))
        op=cl(a/.12)*cl((1-a)/.4)
        o.append(f'<g transform="translate({xx:.1f} {y:.1f}) scale({k:.3f})" opacity="{op:.3f}"><path fill="none" stroke="#6ab664" stroke-linecap="round" stroke-width="47" d="M-56.5,0H56.5M0,-56.5V56.5"/></g>')
    return ''.join(o)
def with_behind(svg,extra):
    mark='<g id="pillow">'; assert mark in svg; return svg.replace(mark,extra+mark,1)
def on_bg(img): o=Image.new('RGBA',img.size,BG); o.alpha_composite(img); return o.convert('RGB')

out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for k in range(N):
    t=k/FPS; tl=t%T
    b=(1-math.cos(2*math.pi*tl/T))/2
    on_bg(render(with_behind(frame_svg(b,BLINKT[0]<=tl<BLINKT[1]),pluses(t)))).save(f'{out}/f{k}.png',optimize=True)
# the end: the + come to their places in the still logo, out of the pillow
END,FADE=12,5
def back(x,s=1.5): x=cl(x)-1; return 1+x*x*((s+1)*x+s)
paths=re.findall(r'<path [^>]*/>',statics); head=statics[:statics.index('>')+1]
for i in range(END):
    moved=head+''.join('<g transform="translate(0 %.1f)">%s</g>'%(300*(1-back((i+1-n*.6)/(END-4))),p) for n,p in enumerate(paths))+'</g>'
    on_bg(render(with_behind(frame_svg(0.0,False),moved))).save(f'{out}/end{i}.png',optimize=True)
print('nap frames',N,'loop from',START); print('ending',END,'fade',FADE)
