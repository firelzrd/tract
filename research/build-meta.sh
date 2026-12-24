# in a container: /w = packages, /out. The meta packages tract-desktop, tract-japanese and linux-tract (the kernel)
set -e; apt-get update -qq 2>/dev/null; apt-get install -y -qq equivs >/dev/null 2>&1
mkdir /b; cp -r /w/tract-desktop.* /w/applications /w/terminal /w/zorin-applications /w/system /b; cd /b; equivs-build tract-desktop.equivs >/out/meta.log 2>&1 || { tail /out/meta.log; exit 1; }
cp tract-desktop_*.deb /out; chown $(stat -c %u:%g /out) /out/tract-desktop_*; ls tract-desktop_*.deb
cp /w/tract-japanese.equivs /b; equivs-build tract-japanese.equivs >/out/meta-japanese.log 2>&1 || { tail /out/meta-japanese.log; exit 1; }
cp tract-japanese_*.deb /out; chown $(stat -c %u:%g /out) /out/tract-japanese_*; ls tract-japanese_*.deb
cp /w/linux-tract.equivs /b; equivs-build linux-tract.equivs >/out/meta-kernel.log 2>&1 || { tail /out/meta-kernel.log; exit 1; }
cp linux-tract_*.deb /out; chown $(stat -c %u:%g /out) /out/linux-tract_*; ls linux-tract_*.deb
