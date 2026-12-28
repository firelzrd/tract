# in a container: /s = git clone of Fluent-gtk-theme, /p = patches, /out. The revision is the one the VM used before
set -e; export DEBIAN_FRONTEND=noninteractive; REV=9fc5291; V=2025.12.10+mod5
apt-get update -qq 2>/dev/null; apt-get install -y -qq sassc git dpkg-dev >/dev/null 2>&1
git config --global --add safe.directory '*'; git clone -q /s /b; cd /b; git checkout -qf $REV
for p in /p/*.patch; do patch -p1 < $p; done
./parse-sass.sh > /dev/null; R=/pkg; mkdir -p $R/DEBIAN $R/usr/share/themes $R/usr/share/doc/fluent-gtk-theme
./install.sh -d $R/usr/share/themes -t default >/dev/null
# sassc writes no file when a source has a mistake, and the scripts of the theme go on: every theme needs its style sheets
for t in $R/usr/share/themes/*/; do for f in gtk-3.0/gtk.css gtk-3.0/gtk-dark.css gtk-4.0/gtk.css gtk-4.0/gtk-dark.css; do
  [ -s "$t$f" ] || { echo "missing: $t$f"; exit 1; }
done; done
rm $R/usr/share/themes/*/COPYING; gzip -9n < COPYING > $R/usr/share/doc/fluent-gtk-theme/COPYING.gz
printf 'Fluent GTK theme\nSource: https://github.com/vinceliuice/Fluent-gtk-theme, revision %s, with the patches in this directory\nLicense: GPL-3, see COPYING.gz\n' $REV > $R/usr/share/doc/fluent-gtk-theme/copyright; cp /p/*.patch $R/usr/share/doc/fluent-gtk-theme/
chmod -R u=rwX,go=rX $R; find $R -type f -exec chmod a-x {} +
cat > $R/DEBIAN/control <<C
Package: fluent-gtk-theme
Version: $V
Section: gnome
Priority: optional
Architecture: all
Maintainer: local <local@localhost>
Homepage: https://github.com/vinceliuice/Fluent-gtk-theme
Description: Fluent design theme for GTK, Xfwm4 and others
 The blue Fluent theme in light, dark and mixed versions, normal and compact.
 Labels of the Xfce desktop are readable on every wallpaper, and task buttons
 get lighter under the pointer and for the active window, as do all others of the
 panel; the item of a menu chosen with the arrow keys has a background.
C
dpkg-deb --root-owner-group -b $R /out/ ; chown $(stat -c %u:%g /out) /out/fluent-gtk-theme_*.deb
