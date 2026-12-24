#!/bin/bash
# The deb of preload-ng, from the last commit of its own repository (read only). usage: build-preload.sh [REPO]
set -e; cd "$(dirname "$0")/.."; R=${1:-$HOME/Workspace/preload-ng}; O=out/preload-ng
v=$(git -C "$R" show HEAD:crates/cli/Cargo.toml | sed -n 's/^version = "\(.*\)"/\1/p' | head -1)
d=$(sed -n '1s/.*(\(.*\)-[^-]*).*/\1/p' packages/preload-ng/debian/changelog)
[ "$v" = "$d" ] || { echo "the source is $v, debian/changelog says $d"; exit 1; }
mkdir -p $O "$PWD/work/cargo-home"; git -C "$R" archive HEAD > $O/src.tar
# A test needs cachestat(2): the default filter of docker forbids it, and on overlayfs it counts nothing as cached,
# so the temporary files go to the volume. Another looks for kernel threads, which only the pid namespace of the host has.
docker run --init --rm --security-opt seccomp=unconfined --pid=host -v "$PWD/packages/preload-ng/debian":/d:ro -v "$PWD/$O":/out -v "$PWD/work/cargo-home":/ch menuclick-test2 bash -c '
set -e; apt-get update -qq 2>/dev/null; apt-get install -y -qq cargo rustc debhelper gcc >/dev/null 2>&1
mkdir -p /b/preload-ng; cd /b/preload-ng; tar xf /out/src.tar; cp -r /d debian; export CARGO_HOME=/ch TMPDIR=/out/tmp; mkdir -p $TMPDIR
dpkg-buildpackage -b -us -uc; chown -R $(stat -c %u:%g /out) /ch /b/*.deb; cp /b/*.deb /out; rm -rf /out/tmp' > $O/build.log 2>&1 || { tail -30 $O/build.log; exit 1; }
rm $O/src.tar; ls $O/*.deb
