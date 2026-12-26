#!/bin/bash
# The build itself, as root in the container (see build.sh)
set -euo pipefail
. /d/distro.conf; W=/work R=/work/root; mkdir -p $W/archives
say(){ echo "== $(date +%H:%M:%S) $*"; }
fill(){ sed -i "s|@NAME@|$NAME|g;s|@FULLNAME@|$FULLNAME|g;s|@ID@|$ID|g;s|@VERSION@|$VERSION|g;s|@SUITE@|$SUITE|g;s|@UBUNTU_VERSION@|$UBUNTU_VERSION|g" "$@"; }
list(){ sed 's/#.*//' "/d/$1" | xargs; }
in_root(){ chroot $R env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive "$@"; }
mounts_on(){
    mount -t proc proc $R/proc; mount -t sysfs sys $R/sys; mount --bind /dev $R/dev; mount --bind /dev/pts $R/dev/pts
    mount -t tmpfs tmpfs $R/run; mkdir -p $R/run/systemd/resolve $R/run/cdn
    cp /etc/resolv.conf $R/run/systemd/resolve/stub-resolv.conf; mount --bind /cdn $R/run/cdn
    mount --bind $W/archives $R/var/cache/apt/archives
}
mounts_off(){ for m in var/cache/apt/archives run/cdn run dev/pts dev sys proc; do mountpoint -q $R/$m && umount -l $R/$m || true; done; }
trap mounts_off EXIT

step_base(){
    say "minimal $SUITE"
    local c="main restricted universe multiverse"
    mmdebstrap --variant=minbase --mode=root --include=ca-certificates,systemd-resolved,systemd-sysv \
        $SUITE $W/base.tar "deb $MIRROR $SUITE $c" "deb $MIRROR $SUITE-updates $c" "deb $MIRROR $SUITE-security $c"
}

# a package of ours from a folder: pkg NAME FOLDER DEPENDS DESCRIPTION
pkg(){
    mkdir -p "$2/DEBIAN"
    printf 'Package: %s\nVersion: %s\nArchitecture: all\nMaintainer: %s <root@localhost>\nSection: misc\nPriority: optional\n%sDescription: %s\n' \
        "$1" "$VERSION" "$NAME" "${3:+Depends: $3
}" "$4" > "$2/DEBIAN/control"
    (cd "$2" && find etc -type f 2>/dev/null | sed 's|^|/|' > DEBIAN/conffiles); chown -R 0:0 "$2"
    dpkg-deb -b "$2" "$W/debs/$1.deb" >/dev/null
}
make_pkgs(){
    rm -rf $W/pkg $W/debs; mkdir -p $W/pkg $W/debs; local b=$W/pkg/brand l=$W/pkg/live
    install -Dm755 /d/branding/preinst $b/DEBIAN/preinst; install -Dm755 /d/branding/postrm $b/DEBIAN/postrm
    install -Dm644 /d/branding/os-release $b/usr/lib/os-release
    install -Dm644 /d/branding/issue $b/etc/issue; install -Dm644 /d/branding/issue.net $b/etc/issue.net
    install -Dm644 /d/branding/grub.cfg $b/etc/default/grub.d/50-$ID.cfg
    install -Dm644 -t $b/usr/share/$ID/grub-theme /d/branding/grub-theme/*
    install -Dm755 /d/branding/09_secureboot $b/etc/grub.d/09_$ID-secureboot
    install -Dm755 /d/branding/31_timeout $b/etc/grub.d/31_$ID-timeout
    install -Dm755 /d/branding/grub-defaults $b/usr/share/$ID/grub-defaults
    install -Dm644 /d/branding/60_greeter.conf $b/usr/share/lightdm/lightdm-gtk-greeter.conf.d/60_$ID.conf
    install -Dm644 /d/branding/session.desktop $b/usr/share/xsessions/zorin-os-lite.desktop   # its ID is read by the session scripts
    install -Dm600 /d/branding/01-network-manager-all.yaml $b/etc/netplan/01-network-manager-all.yaml
    # add-apt-repository and the like look the distribution up by its ID: the tables of Ubuntu serve ours too
    mkdir -p $b/usr/share/python-apt/templates $b/usr/share/distro-info
    ln -s ubuntu.info $b/usr/share/python-apt/templates/$ID.info; ln -s ubuntu.csv $b/usr/share/distro-info/$ID.csv
    # the picture built into xfdesktop as the default, which belongs to Xubuntu: ours. (The default of xfconf is lost
    # when xfdesktop starts before the window manager: it moves it to the new names, for 0 workspaces.)
    mkdir -p $b/usr/share/xfce4/backdrops; ln -s $WALLPAPER $b/usr/share/xfce4/backdrops/xubuntu-wallpaper.png
    # the boot splash: the moving logo (branding/plymouth/make.sh makes its images)
    local t=$b/usr/share/plymouth/themes/$ID; read -r _ _ FRAMES _ _ LOOP < /d/branding/plymouth/frames.txt
    install -Dm644 /d/branding/plymouth/theme.plymouth $t/$ID.plymouth; install -Dm644 /d/branding/plymouth/theme.script $t/$ID.script
    sed -i "s/@FRAMES@/$FRAMES/; s/@LOOP@/$LOOP/" $t/$ID.script
    local END FADE; read -r _ END _ FADE < /d/branding/plymouth/ending.txt
    sed -i "s/@END@/$END/; s/@FADE@/$FADE/" $t/$ID.script
    install -Dm755 /d/branding/postinst $b/DEBIAN/postinst; install -Dm755 /d/branding/prerm $b/DEBIAN/prerm
    install -Dm644 /d/branding/plymouth/end.service $b/usr/lib/systemd/system/$ID-splash-end.service
    mkdir -p $b/usr/lib/systemd/system/multi-user.target.wants; ln -s ../$ID-splash-end.service $b/usr/lib/systemd/system/multi-user.target.wants/
    fill $(find $b -type f)
    install -m644 /d/branding/plymouth/frames/*.png $t/
    pkg $ID-branding $b "plymouth, plymouth-label" "Name and system settings of $NAME"
    install -Dm755 /d/live/bin/installer $l/usr/bin/$ID-installer
    install -Dm644 /d/live/installer.desktop $l/usr/share/applications/$ID-installer.desktop
    install -Dm755 /d/live/bin/live-session $l/usr/libexec/$ID-live-session
    install -Dm644 /d/live/live-session.desktop $l/etc/xdg/autostart/$ID-live-session.desktop
    mkdir -p $l/etc; cp -r /d/live/calamares $l/etc/
    fill $(find $l -type f); sed -i "s/@RESCUE@/$(list rescue.list)/" $l/etc/calamares/modules/shellprocess_clean.conf
    rsvg-convert -w 128 -h 128 /d/logo/tract-mascot.svg -o $l/etc/calamares/branding/distro/logo.png
    pkg $ID-live $l "$(list live.list | tr ' ' ','),$(list rescue.list | tr ' ' ',')" "Live system and installer of $NAME"
}

step_root(){
    say "packages"; mounts_off; rm -rf $R; mkdir $R; tar -xpf $W/base.tar -C $R --xattrs --xattrs-include='*' --numeric-owner; make_pkgs
    ln -sf ../run/systemd/resolve/stub-resolv.conf $R/etc/resolv.conf; mounts_on
    rm -f $R/etc/apt/sources.list $R/etc/apt/sources.list.d/*
    cat > $R/etc/apt/sources.list.d/ubuntu.sources <<E
Types: deb
URIs: $MIRROR
Suites: $SUITE $SUITE-updates $SUITE-backports
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: http://security.ubuntu.com/ubuntu
Suites: $SUITE-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
E
    install -m644 /d/brave/*.gpg $R/usr/share/keyrings/; install -m644 /d/brave/*.sources $R/etc/apt/sources.list.d/   # Brave, from its makers
    rm -rf $W/repo-pkg; dpkg-deb -x "$(ls /cdn/stable/pool/tract-repository_*.deb | sort -V | tail -1)" $W/repo-pkg
    cp $W/repo-pkg/usr/share/keyrings/tract-archive.gpg $R/run/build.gpg
    (cat $W/repo-pkg/etc/apt/preferences.d/tract.pref; echo) > $R/etc/apt/preferences.d/build.pref
    echo "deb [signed-by=/run/build.gpg] file:/run/cdn/stable $SUITE main" > $R/etc/apt/sources.list.d/build.list
    printf '#!/bin/sh\nexit 101\n' > $R/usr/sbin/policy-rc.d; chmod 755 $R/usr/sbin/policy-rc.d
    echo 'APT::Keep-Downloaded-Packages "true"; Dpkg::Options {"--force-confdef";"--force-confold";}; Dpkg::Use-Pty "0"; APT::Sandbox::User "root";' > $R/etc/apt/apt.conf.d/99build
    install -m644 /d/slim.cfg $R/etc/dpkg/dpkg.cfg.d/$ID-slim
    for p in $(list blocked.list); do printf 'Package: %s\nPin: release *\nPin-Priority: -1\n\n' $p; done >> $R/etc/apt/preferences.d/build.pref
    ln -sf /usr/share/zoneinfo/$TIMEZONE $R/etc/localtime; echo $TIMEZONE > $R/etc/timezone
    echo "grub-pc grub-pc/install_devices_empty boolean true" | in_root debconf-set-selections
    # the live user, host and name; read when the initramfs is made
    printf 'export USERNAME="%s"\nexport USERFULLNAME="Live session user"\nexport HOST="%s"\nexport BUILD_SYSTEM="Ubuntu"\nexport FLAVOUR="%s"\n' $ID $ID "$NAME" > $R/etc/casper.conf
    in_root apt-get update -q
    in_root apt-get install -y -q initramfs-tools
    cp $W/debs/*.deb $R/run/
    in_root apt-get install -y -q $(list packages.list) $DESKTOP $KERNEL_MAIN $KERNEL_SPARE /run/$ID-branding.deb
    in_root apt-get install -y -q --no-install-recommends $(list rescue.list); in_root apt-mark auto $(list rescue.list) >/dev/null   # go with $ID-live
    in_root apt-get install -y -q /run/$ID-live.deb
    in_root apt-get -y -q full-upgrade
    in_root apt-get -y -q --purge autoremove
    say "settings"
    in_root /usr/libexec/antibody/install-defaults
    # the defaults of Zorin OS Lite name Zorin.jpg, which is not unpacked (slim.cfg): ours under that name
    mkdir -p $R/usr/share/backgrounds; ln -sfn $WALLPAPER $R/usr/share/backgrounds/Zorin.jpg
    in_root locale-gen en_US.UTF-8 ja_JP.UTF-8 >/dev/null; echo 'LANG=en_US.UTF-8' > $R/etc/default/locale
    in_root flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || echo "!! flathub was not added"
    in_root update-initramfs -u -k all 2>&1 | grep -v "Generating" || true
    in_root dpkg --audit; in_root apt-get check -q
    in_root python3 -c 'from softwareproperties.SoftwareProperties import SoftwareProperties as S; S()' || { echo "!! PPAs would not work"; exit 1; }
    # the desktop must be ours: one login screen, one session of ours, nothing of the blocked packages
    [ "$(cat $R/etc/X11/default-display-manager)" = /usr/sbin/lightdm ] || { echo "!! not lightdm"; exit 1; }
    for p in $(list blocked.list); do case $(in_root dpkg-query -W -f '${db:Status-Abbrev}' $p 2>/dev/null) in i*) echo "!! $p is installed"; exit 1;; esac; done
    for f in $(cd $R/usr/share; ls xsessions/*.desktop wayland-sessions/*.desktop 2>/dev/null); do
        case $f in */lightdm-xsession.desktop|*/xfce.desktop|*/zorin-os-lite.desktop|*/xfce-wayland.desktop) ;; *) echo "!! another session: $f"; exit 1;; esac; done
    say "clean"
    in_root dpkg-query -W -f '${Package}\t${Version}\t${Installed-Size}\n' > $W/manifest
    rm -f $R/etc/apt/sources.list.d/build.list $R/etc/apt/preferences.d/build.pref $R/etc/apt/apt.conf.d/99build $R/usr/sbin/policy-rc.d
    mounts_off
    rm -rf $R/var/lib/apt/lists/* $R/var/cache/apt/*.bin $R/tmp/* $R/var/tmp/* $R/root/.cache $R/etc/ssh/ssh_host_* $R/var/lib/dbus/machine-id $R/etc/hostname
    find $R/var/log -type f -delete; : > $R/etc/machine-id
}

step_iso(){
    say "squashfs"; mounts_off; local I=$W/iso k n; rm -rf $I; mkdir -p $I/casper $I/boot/grub $I/EFI/BOOT $I/.disk
    for k in $R/boot/vmlinuz-*; do
        case $k in *-generic) n=-spare;; *) n=;; esac
        cp "$k" $I/casper/vmlinuz$n; cp "$R/boot/initrd.img-${k##*/vmlinuz-}" $I/casper/initrd$n
    done
    cp $R/boot/mt86+x64 $I/boot/
    cut -f1,2 $W/manifest > $I/casper/filesystem.manifest; du -sx --block-size=1 $R | cut -f1 > $I/casper/filesystem.size
    mksquashfs $R $I/casper/filesystem.squashfs -comp zstd -Xcompression-level 19 -b 1M -noappend -no-progress -quiet -wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'boot/initrd.img*'   # the initramfs: in casper/ for the live system; the installer makes it anew
    echo "$NAME $VERSION \"$SUITE\" - amd64 ($(date +%Y%m%d))" > $I/.disk/info
    say "boot image"
    cat > $I/boot/grub/grub.cfg <<E
search --no-floppy --set=root --file /.disk/info
loadfont /boot/grub/unicode.pf2
insmod all_video
insmod gfxterm
set gfxmode=auto
terminal_output gfxterm
set timeout=8
insmod jpeg
insmod png
insmod gfxmenu
loadfont /boot/grub/theme/big.pf2
loadfont /boot/grub/theme/small.pf2
set theme=/boot/grub/theme/theme.txt
set k=
# the main kernel is not signed: with Secure Boot, the kernel of Ubuntu
if [ "\$lockdown" = "y" ]; then set k=-spare; fi
menuentry "$NAME $VERSION  (English)" { linux /casper/vmlinuz\$k boot=casper locale=en_US.UTF-8 quiet splash ---; initrd /casper/initrd\$k; }
menuentry "$NAME $VERSION  (Japanese)" { linux /casper/vmlinuz\$k boot=casper locale=ja_JP.UTF-8 keyboard-configuration/layoutcode?=jp quiet splash ---; initrd /casper/initrd\$k; }
menuentry "$NAME $VERSION  (English, safe graphics)" { linux /casper/vmlinuz-spare boot=casper locale=en_US.UTF-8 nomodeset ---; initrd /casper/initrd-spare; }
if [ "\$lockdown" != "y" ]; then   # it is not signed
    menuentry "Memory test (memtest86+)" { linux /boot/mt86+x64; }
fi
E
    cp /usr/share/grub/unicode.pf2 $I/boot/grub/
    cp -r /d/iso-theme $I/boot/grub/theme
    cp -r /usr/lib/grub/i386-pc $I/boot/grub/; cp -r /usr/lib/grub/x86_64-efi $I/boot/grub/
    cp "$(ls /usr/lib/shim/shimx64.efi.signed* | head -1)" $I/EFI/BOOT/BOOTX64.EFI; cp /usr/lib/shim/mmx64.efi $I/EFI/BOOT/
    cp /usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed $I/EFI/BOOT/grubx64.efi
    rm -f $W/efi.img; mkfs.vfat -C $W/efi.img 8192 >/dev/null; mcopy -s -i $W/efi.img $I/EFI ::/
    printf 'search --no-floppy --set=root --file /.disk/info\nset prefix=($root)/boot/grub\n' > $W/early.cfg
    grub-mkimage -O i386-pc-eltorito -c $W/early.cfg -p /boot/grub -o $I/boot/grub/bios.img biosdisk iso9660 search search_fs_file normal configfile linux
    (cd $I && find . -type f ! -name md5sum.txt ! -path './boot/grub/bios.img' -print0 | sort -z | xargs -0 md5sum > md5sum.txt)
    local o=/out/$ID-$VERSION-amd64.iso
    xorriso -as mkisofs -quiet -r -J -joliet-long -iso-level 3 -V "$NAME $VERSION" -o $o.new --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
        -partition_offset 16 --mbr-force-bootable -append_partition 2 C12A7328-F81F-11D2-BA4B-00A0C93EC93B $W/efi.img -appended_part_as_gpt \
        -c /boot.catalog -b /boot/grub/bios.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
        -eltorito-alt-boot -e '--interval:appended_partition_2:::' -no-emul-boot $I
    mv $o.new $o   # only when it is complete
    cp $W/manifest /out/$ID-$VERSION.manifest; (cd /out && sha256sum ${o##*/} > ${o##*/}.sha256); chown "$OWNER" /out/*; say "done: $(du -h $o | cut -f1)"
}
# only our own packages, to try them on an installed system: out/iso/debs/
step_pkgs(){ make_pkgs; mkdir -p /out/debs; cp $W/debs/*.deb /out/debs/; chown -R "$OWNER" /out/debs; }

[ "$1" = all ] && set -- base root iso
for s; do step_$s; done
