# the 24.04 package, with the names of the Qt packages of 26.04, and without the executable-stack mark on its
# libraries: the glibc of 26.04 refuses to load such a library (sherpa-onnx: voice input was silently off)
set -e; V=${V:-1.5.0}; dpkg-deb -R /m/fcitx5-mozc-zen_$V-1+ubuntu24.04_amd64.deb /tmp/x
sed -i 's/libqt6gui6t64 \(([^)]*)\)/libqt6gui6 \1 | libqt6gui6t64 \1/; s/libqt6widgets6t64 \(([^)]*)\)/libqt6widgets6 \1 | libqt6widgets6t64 \1/; s/^Version: .*/Version: '"$V"'-1+ubuntu24.04+mod2/; s/mozc-zen-voice (>= 2.0.0), //; s/^Suggests: /Suggests: mozc-zen-voice (>= 2.0.0), /' /tmp/x/DEBIAN/control
python3 - /tmp/x <<'P'
import os,struct,sys
for d,_,fs in os.walk(sys.argv[1]):
    for n in fs:
        p=os.path.join(d,n)
        if os.path.islink(p): continue
        with open(p,'rb') as f:
            if f.read(5)!=b'\x7fELF\x02': continue
            f.seek(0); b=bytearray(f.read())
        off=struct.unpack_from('<Q',b,32)[0]; size,num=struct.unpack_from('<HH',b,54)
        for i in range(num):
            h=off+i*size
            if struct.unpack_from('<I',b,h)[0]==0x6474e551 and struct.unpack_from('<I',b,h+4)[0]&1:
                struct.pack_into('<I',b,h+4,struct.unpack_from('<I',b,h+4)[0]&~1)
                open(p,'wb').write(b); print('executable stack mark removed:',p[len(sys.argv[1]):])
P
# the checksums of the package follow
(cd /tmp/x && [ ! -f DEBIAN/md5sums ] || find . -type f ! -path './DEBIAN/*' -printf '%P\0' | sort -z | xargs -0 md5sum > DEBIAN/md5sums)
grep -E '^(Version|Depends|Recommends|Suggests)' /tmp/x/DEBIAN/control; dpkg-deb --root-owner-group -b /tmp/x /out/ 
