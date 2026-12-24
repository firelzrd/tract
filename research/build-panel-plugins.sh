sed -i "s#http://archive.ubuntu.com/ubuntu#${MIRROR:-http://jp.archive.ubuntu.com/ubuntu}#" /etc/apt/sources.list.d/*.sources; rm -f /etc/apt/apt.conf.d/docker-clean
# in a container: /src = research/src, /p = patches, /out. The taskbar and the start menu of the panel
set -e; export DEBIAN_FRONTEND=noninteractive; sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/*.sources; apt-get update -qq 2>/dev/null
apt-get install -y -qq devscripts cmake build-essential libexo-2-dev libgarcon-1-dev libgtk-3-dev libxfce4ui-2-dev libxfce4util-dev libxfce4panel-2.0-dev gettext intltool >/dev/null 2>&1
apt-get build-dep -y -qq xfce4-docklike-plugin >/dev/null 2>&1; mkdir /b; cd /b
bld(){ DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$(dpkg-parsechangelog -S Version)+mod3" -D resolute "$2"; dpkg-buildpackage -us -uc -b -d -j6 >/out/$1.log 2>&1 && echo "OK $1" || { grep -iE -A4 'error' /out/$1.log | head -30; exit 1; }; }
apt-get source -qq xfce4-docklike-plugin >/dev/null 2>&1; cd xfce4-docklike-plugin-*/
for f in Adjust-panel-size-icon-scaling square-buttons-plain-drag-new-window; do patch -p1 < /p/xfce4-docklike-plugin/$f.patch; done
bld docklike "Icon sizes of Zorin OS Lite, square buttons, buttons are moved by a plain drag, pins of missing applications are kept, middle click opens a new window. Each can be turned off at run time (antibodies dock-square-buttons, dock-plain-drag, dock-keep-missing-pins, dock-middle-click-new-window)."
cp -r /src/xfce4-zorinmenulite-plugin-1.1.5 /b/m; cd /b/m; patch -p1 < /p/xfce4-zorinmenulite-plugin/shadow.patch
sed -i '1s/VERSION 2.8[0-9.]*/VERSION 3.10/' CMakeLists.txt; sed -i 's/libgarcon-1-0-dev/libgarcon-1-dev/' debian/control
bld menulite "Build with current CMake and garcon; the menu has the shadow and corners of the theme's menus. Can be turned off at run time (antibody menu-shadow)."
rm -f /b/*dbgsym*; cp /b/*.deb /out/; chown $(stat -c %u:%g /out) /out/xfce4-docklike-plugin_* /out/xfce4-zorinmenulite-plugin_* /out/docklike.log /out/menulite.log
