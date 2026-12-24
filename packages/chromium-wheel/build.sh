# in a container: /w = packages/chromium-wheel, /out
set -e; apt-get update -qq 2>/dev/null; apt-get install -y -qq equivs gcc libxcb1-dev libxcb-xinput-dev >/dev/null 2>&1
mkdir /b; cp -r /w/. /b; cd /b
gcc -O2 -Wall -Wextra -shared -fPIC -o libantibody-chromium-wheel.so chromium-wheel.c -ldl -lxcb -lxcb-xinput; strip --strip-unneeded libantibody-chromium-wheel.so
equivs-build antibody-chromium-wheel.equivs >/out/antibody-chromium-wheel.log 2>&1 || { tail /out/antibody-chromium-wheel.log; exit 1; }
cp antibody-chromium-wheel_*.deb /out; chown $(stat -c %u:%g /out) /out/antibody-chromium-wheel_*; ls antibody-chromium-wheel_*.deb
