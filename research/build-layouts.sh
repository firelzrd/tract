# in a container: /src = research/src, /out. The layouts of Zorin Appearance, with the button of the window list beside the start button
set -e; export DEBIAN_FRONTEND=noninteractive; apt-get update -qq 2>/dev/null; apt-get install -y -qq devscripts build-essential debhelper dh-python python3-all >/dev/null 2>&1
mkdir /b; cp -r /src/zorin-appearance-layouts-xfce-core-1.3.1+1 /b/s; cd /b/s
for f in Layouts/*.py; do
  sed -i "s/^\( *\)dbus.Int32(1, variant_level=1),$/&\n\1dbus.Int32(11, variant_level=1),/; s|^\( *\)('xfce4-panel', '/plugins/plugin-1', 'zorinmenulite'),$|&\n\1('xfce4-panel', '/plugins/plugin-11', 'launcher'),\n\1('xfce4-panel', '/plugins/plugin-11/items', dbus.Array([dbus.String('/usr/share/applications/tract-window-overview.desktop', variant_level=1)],\n\1 signature=dbus.Signature('v'), variant_level=1)),|" $f
  cat >> $f <<'PY'

    def is_current_layout(self):
        # the panel keeps a launcher as a copy under a name of its own: that is no difference
        settings = self.settings
        self.settings = [s for s in settings if s[1] != '/plugins/plugin-11/items']
        try:
            return layout.Layout.is_current_layout(self)
        finally:
            self.settings = settings
PY
  [ "$(grep -c 'Int32(11,\|plugin-11' $f)" = 4 ] || { echo "not changed: $f"; exit 1; }; python3 -m py_compile $f
done; rm -rf Layouts/__pycache__
DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$(dpkg-parsechangelog -S Version)+mod1" -D resolute "The button of the window list stands beside the start button."
dpkg-buildpackage -us -uc -b -d >/out/layouts.log 2>&1 || { tail -20 /out/layouts.log; exit 1; }
cp /b/*.deb /out/; chown $(stat -c %u:%g /out) /out/*; echo OK
