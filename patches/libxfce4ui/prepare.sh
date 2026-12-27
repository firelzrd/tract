# the tarball ships po/ja.gmo made from the old ja.po, and the build installs it as it is: made here from the patched
# ja.po, so that the names of the added window actions are in Japanese
apt-get install -y -qq gettext >/dev/null 2>&1
msgfmt -c -o po/ja.gmo po/ja.po
