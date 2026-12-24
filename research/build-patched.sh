export DEBIAN_FRONTEND=noninteractive QUILT_PATCHES=debian/patches; for i in 1 2 3 4 5 6; do apt-get update -qq -o APT::Update::Error-Mode=any 2>/dev/null && break; sleep 20; done
apt-get install -y -qq devscripts quilt build-essential >/dev/null 2>&1; mkdir -p /b
for p in xfce4-settings xfce4-docklike-plugin; do cd /b; apt-get source -qq $p >/dev/null 2>&1; apt-get build-dep -y -qq $p >/out/$p.log 2>&1; cd $(ls -d $p-*/ | head -1) || { echo "no source $p"; continue; }
 v=$(dpkg-parsechangelog -S Version); ok=1; for f in /p/$p/*.patch; do quilt import $f >/dev/null && quilt push -a -q >>/out/$p.log 2>&1 && echo "patch ok: $(basename $f)" || { echo "PATCH FAIL $(basename $f)"; tail -5 /out/$p.log; ok=0; }; done
 [ $ok = 1 ] && DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$v+mod1" -D resolute "Apply the Zorin OS Lite patches." && dpkg-buildpackage -us -uc -b -j6 >>/out/$p.log 2>&1 && echo "OK $p $v+mod1" || { echo "FAIL $p"; tail -5 /out/$p.log; }; done
cp /b/*.deb /out/; ls /out/*.deb
