#!/bin/bash
# runs in a container with the project's research/src/winetricks as /src and out as /out: the package of Ubuntu with the
# script of a newer release of winetricks, and wineserver where winetricks looks for it
# (src/winetricks/winetricks: https://raw.githubusercontent.com/Winetricks/winetricks/20260125/src/winetricks)
set -e
V=20260125-0tract1
echo "431f82fc74000e6c864409f1d8fb495d696c03928808e3e8acffc45179312a7b  /src/winetricks" | sha256sum -c -
apt-get update -qq >/dev/null 2>&1
cd /tmp && apt-get download -qq winetricks
dpkg-deb -R winetricks_*.deb w
install -m 755 /src/winetricks w/usr/bin/winetricks
sed -i "s/^Version: .*/Version: $V/" w/DEBIAN/control
cat > w/DEBIAN/postinst <<'P'
#!/bin/sh
# Ubuntu has wineserver only in Wine's own folder, where winetricks does not look
set -e
[ -e /usr/bin/wineserver ] || [ -L /usr/bin/wineserver ] || ln -s /usr/lib/x86_64-linux-gnu/wine/wineserver /usr/bin/wineserver
P
cat > w/DEBIAN/prerm <<'P'
#!/bin/sh
set -e
if [ "$1" = remove ] && [ "$(readlink /usr/bin/wineserver)" = /usr/lib/x86_64-linux-gnu/wine/wineserver ]; then rm /usr/bin/wineserver; fi
P
chmod 755 w/DEBIAN/postinst w/DEBIAN/prerm
(cd w && find usr -type f -print0 | xargs -0 md5sum > DEBIAN/md5sums)
dpkg-deb --root-owner-group -b w /out/winetricks_${V}_all.deb >/dev/null
echo OK $V
