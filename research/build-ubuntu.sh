# in a container: /p = patches, /out. Build PACKAGE from the current Ubuntu source with the patches of the mod:
#   patches/PACKAGE/*.patch   applied in name order (-p1); the build stops when one no longer applies
#   patches/PACKAGE/revision  N of the version suffix +modN
#   patches/PACKAGE/changes   the changelog line
#   patches/PACKAGE/prepare.sh  optional, run in the source tree after the patches (before the build dependencies are installed)
#   patches/PACKAGE/profiles    optional, build profiles such as "nocheck nodoc"
#   patches/PACKAGE/suffix      optional, the word before the revision in the version (default mod)
# With SOURCE=1, a source package for a PPA is also written to /out/PACKAGE/source/ (not signed, not uploaded).
# The packages are written to /out/PACKAGE/.
set -e; P=$1; D=/p/$P; [ -d $D ] || { echo "no patches for $P"; exit 1; }; R=$(cat $D/suffix 2>/dev/null || echo mod)$(cat $D/revision)
export DEBIAN_FRONTEND=noninteractive; sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/*.sources
# a nearer mirror (MIRROR=... to change), and a cache of packages when /var/cache/apt/archives is mounted
sed -i "s#http://archive.ubuntu.com/ubuntu#${MIRROR:-http://jp.archive.ubuntu.com/ubuntu}#" /etc/apt/sources.list.d/*.sources
rm -f /etc/apt/apt.conf.d/docker-clean
for i in 1 2 3 4 5; do apt-get update -qq -o APT::Update::Error-Mode=any 2>/dev/null && break; sleep 20; done
apt-get install -y -qq devscripts quilt build-essential >/dev/null 2>&1
mkdir -p /b /out/$P; rm -f /out/$P/*.deb; cd /b; apt-get source -qq $P >/dev/null 2>&1; cd $(ls -d */ | head -1); V=$(dpkg-parsechangelog -S Version)
for f in $D/*.patch; do patch -p1 --no-backup-if-mismatch < $f >/tmp/patch.log 2>&1 || { echo "PATCH DOES NOT APPLY to $P $V: $(basename $f)"; cat /tmp/patch.log; exit 1; }; echo "applied $(basename $f)"; done
[ -f $D/prepare.sh ] && bash $D/prepare.sh
# the build dependencies of the prepared source, so that prepare.sh may change them
PR=$(cat $D/profiles 2>/dev/null || true); export DEB_BUILD_PROFILES="$PR"
apt-get build-dep -y -qq ${PR:+-P ${PR// /,}} ./ >/tmp/deps.log 2>&1 || { tail -5 /tmp/deps.log; exit 1; }
DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$V+$R" -D resolute "$(cat $D/changes)"
DEB_BUILD_OPTIONS="nocheck parallel=$(nproc) $PR" dpkg-buildpackage -us -uc -b ${PR:+-P${PR// /,}} >/out/$P/build.log 2>&1 || { grep -iE -B2 -A6 ' error|error:' /out/$P/build.log | head -40; exit 1; }
# the source package for a PPA: the changes of the mod become one quilt patch of the package
if [ "$SOURCE" = 1 ]; then mkdir -p /out/$P/source; rm -f /out/$P/source/*
  dpkg-buildpackage -us -uc -S -d --source-option=--auto-commit --source-option=--single-debian-patch >/out/$P/source.log 2>&1 \
    && cp /b/*.dsc /b/*.debian.tar.* /b/*_source.changes /out/$P/source/ && cp /b/*.orig.tar.* /out/$P/source/ 2>/dev/null; echo "source package: $(ls /out/$P/source/*.dsc 2>/dev/null | sed 's#.*/##')"; fi
rm -f /b/*dbgsym*; cp /b/*.deb /out/$P/; chown -R $(stat -c %u:%g /out) /out/$P; echo "OK $P $V+$R"; ls /out/$P/*.deb | sed 's#.*/##'
