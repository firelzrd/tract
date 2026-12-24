#!/bin/sh
# Build the live and installer ISO. usage: distro/build.sh [base|root|iso|pkgs]...   (default: all three, in order)
#   base  a minimal Ubuntu from its archive            (work volume: base.tar)
#   root  the packages of packages.list, ours and the kernels, the branding   (root/)
#   pkgs  only our own two packages, for a test      (out/iso/debs/)
#   iso   squashfs and the bootable image              (out/iso/ID-VERSION-amd64.iso)
# It needs docker. Our packages come from server/cdn/stable (or CDN of the build server), as a file repository: nothing is read from the VMs.
cd "$(dirname "$0")/.." || exit 1
W=$PWD; CDN=$W/server/cdn; if [ -f research/ci/ci.conf ]; then . research/ci/ci.conf; fi
O=${ISO_OUT:-out/iso}; mkdir -p "$O"
# one build at a time (the work volume is shared): wait for the other
exec 8> out/.iso-build.lock; flock 8
docker build -q -t distro-build distro/image >/dev/null || exit 1
exec docker run --rm --privileged --init -v "$PWD/distro:/d:ro" -v "$CDN:/cdn:ro" \
    -v distro-work:/work -v "$(realpath "$O"):/out" -e OWNER="$(id -u):$(id -g)" distro-build bash /d/build-in.sh "${@:-all}"
