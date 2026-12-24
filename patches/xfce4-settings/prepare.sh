# the Japanese messages added by the patches; the source package for a PPA keeps the new catalog as a binary file
apt-get install -y -qq gettext >/dev/null 2>&1; msgfmt -o po/ja.gmo po/ja.po
mkdir -p debian/source; grep -qx po/ja.gmo debian/source/include-binaries 2>/dev/null || echo po/ja.gmo >> debian/source/include-binaries
