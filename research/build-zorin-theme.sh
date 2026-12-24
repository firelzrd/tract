sed -i "s#http://archive.ubuntu.com/ubuntu#${MIRROR:-http://jp.archive.ubuntu.com/ubuntu}#" /etc/apt/sources.list.d/*.sources; rm -f /etc/apt/apt.conf.d/docker-clean
# in a container: /src = research/src, /p = patches, /out. Zorin Appearance and the automatic day/night theme
# (Zorin sources, not Ubuntu packages): the applications and window borders take Fluent, the Zorin theme the icons
set -e; export DEBIAN_FRONTEND=noninteractive; apt-get update -qq 2>/dev/null
apt-get install -y -qq devscripts build-essential debhelper dh-python python3-all python3-setuptools meson gnome-pkg-tools intltool libglib2.0-dev libgeoclue-2-dev gsettings-desktop-schemas-dev python3-gi gettext >/dev/null 2>&1
# bld LOG REVISION TEXT; ONLY=appearance builds Desktop Appearance alone (zorin-auto-theme keeps its version)
bld(){ DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$(dpkg-parsechangelog -S Version)+$2" -D resolute "$3"; dpkg-buildpackage -us -uc -b -d -j6 >/out/$1.log 2>&1 && echo "OK $1" || { grep -iE -A4 "error" /out/$1.log | head -30; exit 1; }; }
mkdir /b; cp -r /src/zorin-appearance-5.5.7 /b/a; cd /b/a; patch -p1 < /p/zorin-appearance/fluent.patch; patch -p1 < /p/zorin-appearance/desktop-appearance.patch
bld desktop-appearance mod4 "Renamed Desktop Appearance (package and command desktop-appearance, which provides zorin-appearance): this is not Zorin OS. No offer to upgrade to Zorin OS Pro; the tab of the built-in themes is Standard, not Zorin. A Zorin theme sets Fluent (Light or Dark) for the applications and the window borders and the Zorin theme of the accent color for the icons, yellow by default. Can be turned off at run time (antibody appearance-fluent). The patches name their author and license on top."
if [ "${ONLY:-}" != appearance ]; then
cp -r /src/zorin-auto-theme-1.4.3+1 /b/t; cd /b/t; patch -p1 < /p/zorin-auto-theme/fluent.patch
bld zorin-auto-theme mod2 "The day and night themes set Fluent (Light or Dark) for the applications and the window borders, and the Zorin theme for the icons. Can be turned off at run time (antibody appearance-fluent). The patches name their author and license on top."
fi
rm -f /b/*dbgsym*; cp /b/*.deb /out/; chown $(stat -c %u:%g /out) /out/*appearance_* /out/*appearance.log $(ls /out/zorin-auto-theme_* /out/zorin-auto-theme.log 2>/dev/null)
