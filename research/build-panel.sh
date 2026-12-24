# in a container: /p = patches, /out. xfce4-panel of Ubuntu with the patches of the mod
set -e; export DEBIAN_FRONTEND=noninteractive; sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/*.sources; apt-get update -qq 2>/dev/null
apt-get install -y -qq devscripts build-essential >/dev/null 2>&1; apt-get build-dep -y -qq xfce4-panel >/dev/null 2>&1; mkdir /b; cd /b
apt-get source -qq xfce4-panel >/dev/null 2>&1; cd xfce4-panel-*/; for f in /p/xfce4-panel/*.patch; do patch -p1 < $f; done
DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$(dpkg-parsechangelog -S Version)+mod3" -D resolute "Auto-hide: a window over the panel hides it at once and a pending hide ends when nothing overlaps, no slide, the strip of a hidden full-width panel is not drawn. Can be turned off at run time (antibody panel-autohide-at-once)."
dpkg-buildpackage -us -uc -b -d -j6 >/out/panel.log 2>&1 && echo OK || { grep -iE -A4 'error' /out/panel.log | head -30; exit 1; }
rm -f /b/*dbgsym*; cp /b/*.deb /out/; chown $(stat -c %u:%g /out) /out/*xfce4-panel* /out/panel.log; ls /b/*.deb
