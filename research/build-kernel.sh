# in a container: /k = a writable kernel source tree (here the 7.3/firelzrd-custom branch of linux-devario: 7.3.3
# with BORE, ADIOS, BBR3, lz4kdr, lru_cast and other patches), /config = the kernel config of Ubuntu
# 26.04 (7.0.0-NN-generic), /tract.config = research/kernel/tract.config, laid over it, /out. Builds linux-image/linux-headers/linux-libc-dev 7.3.3-tract as debs with the gcc of
# 26.04, so that DKMS modules build against it on 26.04. Other new options of 7.3 take their Kconfig defaults
# (olddefconfig); the keys of Canonical are not in the tree, so they are left out. The build stops when a value of
# tract.config did not stay.
# KDEB_PKGVERSION: the version of the packages, one more with every build for the repository (7.3.3-5)
set -e; export DEBIAN_FRONTEND=noninteractive
[ -n "$KDEB_PKGVERSION" ] || { echo 'set KDEB_PKGVERSION'; exit 1; }; export KDEB_PKGVERSION
# the tree and /out go back to their owner, also when the build stops
trap 'chown -R $(stat -c %u:%g /out) /k /out' EXIT
sed -i "s#http://archive.ubuntu.com/ubuntu#${MIRROR:-http://jp.archive.ubuntu.com/ubuntu}#" /etc/apt/sources.list.d/*.sources
apt-get update -qq 2>/dev/null; apt-get install -y -qq build-essential bc bison flex libssl-dev libelf-dev libdw-dev dwarves \
  rsync kmod cpio dpkg-dev debhelper python3 zstd gawk rustc rust-src bindgen >/dev/null 2>&1
cd /k; rm -f localversion*; cat /config /tract.config > .config
# Rust (Ubuntu builds its kernel with Rust, and some drivers need it): rustc, rust-src and bindgen of 26.04
make rustavailable >/tmp/rust.log 2>&1 || { echo "Rust is not available:"; tail -3 /tmp/rust.log; exit 1; }
make olddefconfig >/dev/null 2>&1
grep -E '^(CONFIG_|# CONFIG_)' /tract.config | while read -r l; do grep -qxF -- "$l" .config || { echo "not kept: $l"; exit 1; }; done
echo "kernel $(make -s kernelrelease), gcc $(gcc -dumpfullversion)"
grep -E '^(# )?CONFIG_(RUST|DEBUG_INFO_BTF|DEFAULT_NET_SCH)[ =]' .config
cp .config /out/config-$(make -s kernelrelease)
DEB_BUILD_PROFILES=pkg.linux-upstream.nokerneldbg make -j$(nproc) bindeb-pkg KDEB_COMPRESS=zstd >/out/build.log 2>&1 \
  || { grep -E -B3 -A6 ' error|Error [0-9]' /out/build.log | head -40; exit 1; }
cp ../linux-*.deb /out/; chown -R $(stat -c %u:%g /out) /out; ls /out/*.deb | sed 's#.*/##'
