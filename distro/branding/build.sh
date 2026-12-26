#!/bin/bash
# The package ID-branding (name, system settings and boot splash of the distribution), so that they reach installed
# systems with the updates: distro/branding/build.sh OUTPUT_DIRECTORY. Its version is in distro/branding/version;
# raise it with every change.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd); . "$D/distro.conf"; OUT=$(realpath "$1"); B=$D/branding
V=$(cat "$B/version"); b=$(mktemp -d); trap 'rm -rf "$b"' EXIT; umask 022; chmod 755 "$b"
fill(){ sed -i "s|@NAME@|$NAME|g;s|@FULLNAME@|$FULLNAME|g;s|@ID@|$ID|g;s|@VERSION@|$VERSION|g;s|@SUITE@|$SUITE|g;s|@UBUNTU_VERSION@|$UBUNTU_VERSION|g" "$@"; }
for s in preinst postinst prerm postrm; do install -Dm755 $B/$s $b/DEBIAN/$s; done
install -Dm644 $B/os-release $b/usr/lib/os-release
install -Dm644 $B/issue $b/etc/issue; install -Dm644 $B/issue.net $b/etc/issue.net
install -Dm644 $B/grub.cfg $b/etc/default/grub.d/50-$ID.cfg
install -Dm644 -t $b/usr/share/$ID/grub-theme $B/grub-theme/*
install -Dm755 $B/09_secureboot $b/etc/grub.d/09_$ID-secureboot
install -Dm755 $B/31_timeout $b/etc/grub.d/31_$ID-timeout
install -Dm755 $B/grub-defaults $b/usr/share/$ID/grub-defaults
install -Dm644 $B/60_greeter.conf $b/usr/share/lightdm/lightdm-gtk-greeter.conf.d/60_$ID.conf
install -Dm644 $B/session.desktop $b/usr/share/xsessions/zorin-os-lite.desktop   # its ID is read by the session scripts
install -Dm600 $B/01-network-manager-all.yaml $b/etc/netplan/01-network-manager-all.yaml
# add-apt-repository and the like look the distribution up by its ID: the tables of Ubuntu serve ours too
mkdir -p $b/usr/share/python-apt/templates $b/usr/share/distro-info
ln -s ubuntu.info $b/usr/share/python-apt/templates/$ID.info; ln -s ubuntu.csv $b/usr/share/distro-info/$ID.csv
# the picture built into xfdesktop as the default, which belongs to Xubuntu: ours. (The default of xfconf is lost
# when xfdesktop starts before the window manager: it moves it to the new names, for 0 workspaces.)
mkdir -p $b/usr/share/xfce4/backdrops; ln -s $WALLPAPER $b/usr/share/xfce4/backdrops/xubuntu-wallpaper.png
# the boot splash: the moving logo (branding/plymouth/make.sh makes its images)
t=$b/usr/share/plymouth/themes/$ID; read -r _ _ FRAMES _ _ LOOP < $B/plymouth/frames.txt; read -r _ END _ FADE < $B/plymouth/ending.txt
install -Dm644 $B/plymouth/theme.plymouth $t/$ID.plymouth; install -Dm644 $B/plymouth/theme.script $t/$ID.script
sed -i "s/@FRAMES@/$FRAMES/; s/@LOOP@/$LOOP/; s/@END@/$END/; s/@FADE@/$FADE/" $t/$ID.script
install -Dm644 $B/plymouth/end.service $b/usr/lib/systemd/system/$ID-splash-end.service
mkdir -p $b/usr/lib/systemd/system/multi-user.target.wants; ln -s ../$ID-splash-end.service $b/usr/lib/systemd/system/multi-user.target.wants/
fill $(find $b -type f)
install -m644 $B/plymouth/frames/*.png $t/
printf 'Package: %s-branding\nVersion: %s\nArchitecture: all\nMaintainer: %s <root@localhost>\nSection: misc\nPriority: optional\nDepends: plymouth, plymouth-label\nDescription: Name and system settings of %s\n' \
    "$ID" "$V" "$NAME" "$NAME" > $b/DEBIAN/control
(cd $b && find etc -type f | sed 's|^|/|' > DEBIAN/conffiles)
dpkg-deb --root-owner-group -b $b "$OUT/$ID-branding_${V}_all.deb"
