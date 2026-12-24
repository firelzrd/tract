# in a container: /w = packages/wallpapers, /out
set -e; apt-get update -qq 2>/dev/null; apt-get install -y -qq equivs >/dev/null 2>&1
mkdir /b; cp -r /w/. /b; cd /b; equivs-build tract-wallpapers.equivs >/out/tract-wallpapers.log 2>&1 || { tail /out/tract-wallpapers.log; exit 1; }
cp tract-wallpapers_*.deb /out; chown $(stat -c %u:%g /out) /out/tract-wallpapers_*; ls tract-wallpapers_*.deb
