set -e; export DEBIAN_FRONTEND=noninteractive; sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/*.sources; apt-get update -qq 2>/dev/null; apt-get install -y -qq devscripts quilt build-essential >/dev/null 2>&1; mkdir /b; cd /b
apt-get source -qq thunar=4.20.7-1 >/dev/null 2>&1; apt-get build-dep -y -qq thunar >/out/thunar.log 2>&1; cd thunar-*/
cp /p/*.patch debian/patches/; ls /p >> debian/patches/series
# without this file, D-Bus starts the other file manager which offers the name
sed -i "/-name '\*.la\*' -delete/a\\	rm -f debian/tmp/usr/share/dbus-1/services/org.xfce.Thunar.FileManager1.service" debian/rules; grep -A3 execute_after_dh_auto_install debian/rules
DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v 4.20.7-1+mod1 -D resolute "Leave org.freedesktop.FileManager1 to the preferred file manager."
QUILT_PATCHES=debian/patches dpkg-source --before-build . >/dev/null; DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -us -uc -b >>/out/thunar.log 2>&1 || { tail -25 /out/thunar.log; exit 1; }
cp /b/thunar_*.deb /b/thunar-data_*.deb /b/libthunarx-3-0_*.deb /out/; chown $(stat -c %u:%g /out) /out/*thunar*; echo OK
