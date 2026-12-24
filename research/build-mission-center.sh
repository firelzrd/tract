sed -i "s#http://archive.ubuntu.com/ubuntu#${MIRROR:-http://jp.archive.ubuntu.com/ubuntu}#" /etc/apt/sources.list.d/*.sources; rm -f /etc/apt/apt.conf.d/docker-clean
# in a container: /src = research/src, /out. Mission Center 1.2.0 (GPL-3, GTK4/libadwaita system monitor, not in Ubuntu)
# built offline from research/src/mission-center-1.2.0 (submodules, vendored crates and the nvtop tarball are in the
# tree, see SOURCES.antibody); cargo-util needs Rust >= 1.94, Ubuntu's default rustc is 1.93, so rustc-1.97 is used.
# The .deb is made with meson install + dpkg-shlibdeps + dpkg-deb (no debian/ dir upstream).
set -e; export DEBIAN_FRONTEND=noninteractive; apt-get update -qq 2>/dev/null
apt-get install -y -qq build-essential meson ninja-build pkg-config cmake patch python3 gettext rustc-1.97 cargo-1.97 \
  libgtk-4-dev libadwaita-1-dev libudev-dev libdrm-dev libgbm-dev blueprint-compiler libglib2.0-dev-bin \
  desktop-file-utils dpkg-dev >/dev/null 2>&1
export PATH=/usr/lib/rust-1.97/bin:$PATH; rustc --version; cargo --version
V=${V:-1.2.0}; DV=$V-0antibody1; L=/out/mission-center.log
# the build dir is inside the tree so that cargo finds .cargo/config.toml (vendored sources, offline)
mkdir /b; cp -r /src/mission-center-$V /b/s; cd /b/s
# magpie's build.rs takes nvtop from <target>/release/build/native/ when it is there, else downloads it
N=_build/subprojects/magpie/src/release/build/native; mkdir -p $N
NV=$(sed -n 's/.*"directory": *"nvtop-\([0-9a-f]*\)".*/\1/p' subprojects/magpie/platform-linux/3rdparty/nvtop/nvtop.json); test -n "$NV"
cp subprojects/magpie/platform-linux/3rdparty/nvtop/$NV.tar.gz $N/
{ meson setup _build --prefix=/usr --buildtype=release --wrap-mode=nodownload && meson compile -C _build &&
  DESTDIR=/b/root meson install -C _build --no-rebuild; } >$L 2>&1 || { grep -iE -B2 -A6 "error" $L | head -60; exit 1; }
test -z "$(ls _build/subprojects/magpie/src/release/build/native/*.tar.gz | grep -v $NV)"
cd /b/root; rm -f usr/share/glib-2.0/schemas/gschemas.compiled usr/share/icons/hicolor/icon-theme.cache
strip --strip-unneeded usr/bin/missioncenter usr/bin/missioncenter-magpie
mkdir -p usr/share/doc/mission-center; cp /b/s/COPYING usr/share/doc/mission-center/copyright
# dpkg-shlibdeps wants a debian/control
mkdir -p /b/sh/debian; cd /b/sh; printf 'Source: mission-center\n\nPackage: mission-center\nArchitecture: any\n' > debian/control
DEP=$(dpkg-shlibdeps -O /b/root/usr/bin/missioncenter /b/root/usr/bin/missioncenter-magpie 2>/dev/null | sed -n 's/^shlibs:Depends=//p')
test -n "$DEP"; mkdir /b/root/DEBIAN
cat > /b/root/DEBIAN/control <<EOF
Package: mission-center
Version: $DV
Architecture: amd64
Maintainer: Antibody <local@localhost>
Installed-Size: $(du -sk --exclude=DEBIAN /b/root | cut -f1)
Depends: $DEP
Section: utils
Priority: optional
Homepage: https://missioncenter.io
Description: monitor system resource usage
 Mission Center shows the usage of CPU (overall and per thread), memory,
 disks, network interfaces, GPUs and fans, and the apps and processes that
 run, with their resource usage; processes can be stopped from it.
 .
 Built from the upstream $V sources for Antibody.
EOF
dpkg-deb --root-owner-group -Zxz -b /b/root /out/mission-center_${DV}_amd64.deb
chown $(stat -c %u:%g /out) /out/mission-center_${DV}_amd64.deb $L
