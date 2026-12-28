# in a container: /s = git clone of https://github.com/JoseExposito/touchegg, /p = patches/touchegg, /out
set -e; export DEBIAN_FRONTEND=noninteractive; REV=93f8a28e37b87568f439f6c4c616c907fbbf4a33   # 2.0.18
apt-get update -qq 2>/dev/null; apt-get install -y -qq --no-install-recommends build-essential dpkg-dev git >/dev/null 2>&1
git config --global --add safe.directory '*'; git clone -q /s /b; cd /b; git checkout -qf $REV
for p in /p/*.patch; do patch -p1 < $p >/dev/null; done
apt-get build-dep -y -qq --no-install-recommends . >/dev/null 2>&1
dpkg-buildpackage -b -uc -us -j6 > /out/touchegg.log 2>&1 || { tail -20 /out/touchegg.log; exit 1; }
cp /touchegg_*.deb /out; chown $(stat -c %u:%g /out) /out/touchegg*; echo OK
