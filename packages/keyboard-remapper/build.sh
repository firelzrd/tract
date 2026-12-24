#!/bin/sh
# Package Keyboard Remapper (https://github.com/firelzrd/keyboard-remapper) as a .deb, from a commit of its repository.
# usage: build.sh SOURCE_REPOSITORY OUTPUT_DIRECTORY
set -e
SRC=$(realpath "$1"); OUT=$(realpath "$2"); W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; chmod 755 "$W"
mkdir "$W/src" "$W/root"
git -C "$SRC" archive HEAD | tar -x -C "$W/src"
V=$(sed -n 's/^__version__ = "\([^"]*\)".*/\1/p' "$W/src/keyboard_remapper/__init__.py")-1
DESTDIR="$W/root" sh "$W/src/install.sh" /usr >/dev/null
R="$W/root"
mkdir -p "$R/usr/lib/systemd/system" "$R/usr/lib/modules-load.d" "$R/usr/share/doc/keyboard-remapper" "$R/DEBIAN"
mv "$R/etc/systemd/system/keyboard-remapperd.service" "$R/usr/lib/systemd/system/"
mv "$R/etc/modules-load.d/keyboard-remapper.conf" "$R/usr/lib/modules-load.d/"
rm -r "$R/etc"
cp "$W/src/README.md" "$W/src/README.ja.md" "$W/src/CHANGELOG.md" "$R/usr/share/doc/keyboard-remapper/"
cat > "$R/usr/share/doc/keyboard-remapper/copyright" <<C
Keyboard Remapper, by Masahito Suzuki. https://github.com/firelzrd/keyboard-remapper
License: GPL-3.0-or-later (see /usr/share/common-licenses/GPL-3).
C
cat > "$R/DEBIAN/control" <<C
Package: keyboard-remapper
Version: $V
Architecture: all
Maintainer: Masahito Suzuki <firelzrd@gmail.com>
Section: utils
Priority: optional
Depends: python3 (>= 3.10), python3-evdev (>= 1.4), python3-gi, python3-gi-cairo, gir1.2-gtk-4.0, gir1.2-adw-1
Installed-Size: $(du -sk "$R/usr" | cut -f1)
Homepage: https://github.com/firelzrd/keyboard-remapper
Description: keyboard remapper with a graphical keyboard
 Click or press a key and choose what it should type. All output goes through one
 virtual keyboard, so combinations with modifiers do not stall the desktop.
C
cat > "$R/DEBIAN/postinst" <<'C'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
    deb-systemd-helper enable keyboard-remapperd.service >/dev/null
    if [ -d /run/systemd/system ]; then
        systemctl daemon-reload || true
        deb-systemd-invoke restart keyboard-remapperd.service || true
    fi
fi
exit 0
C
cat > "$R/DEBIAN/prerm" <<'C'
#!/bin/sh
set -e
if [ "$1" = remove ] && [ -d /run/systemd/system ]; then deb-systemd-invoke stop keyboard-remapperd.service || true; fi
exit 0
C
cat > "$R/DEBIAN/postrm" <<'C'
#!/bin/sh
set -e
if [ "$1" = remove ]; then deb-systemd-helper disable keyboard-remapperd.service >/dev/null 2>&1 || true; fi
if [ "$1" = purge ]; then deb-systemd-helper purge keyboard-remapperd.service >/dev/null 2>&1 || true; fi
if [ -d /run/systemd/system ]; then systemctl daemon-reload || true; fi
exit 0
C
chmod 755 "$R/DEBIAN/postinst" "$R/DEBIAN/prerm" "$R/DEBIAN/postrm"
find "$R" -type d -exec chmod 755 {} +
find "$R/usr" -type f ! -perm -u+x -exec chmod 644 {} +
dpkg-deb --root-owner-group --build "$R" "$OUT/keyboard-remapper_${V}_all.deb"
