export DEBIAN_FRONTEND=noninteractive; for i in 1 2 3 4 5 6; do apt-get update -qq -o APT::Update::Error-Mode=any 2>/dev/null && break; sleep 20; done
apt-get install -y -qq devscripts equivs cmake build-essential libexo-2-dev libgarcon-1-dev libgtk-3-dev libxfce4ui-2-dev libxfce4util-dev libxfce4panel-2.0-dev gettext intltool dh-python python3-all >/tmp/a 2>&1 || grep '^E:' /tmp/a
bld(){ dpkg-buildpackage -us -uc -b -d -j6 >/out/$1.log 2>&1 && echo "OK $1" || { echo "FAIL $1"; grep -i -A4 'error' /out/$1.log | head -20; }; }
v(){ DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$(dpkg-parsechangelog -S Version)+mod1" -D resolute "$1"; }
mkdir -p /b
for d in /src/xfce4-zorin*; do n=$(basename $d); cp -r $d /b/$n; cd /b/$n; sed -i '1s/VERSION 2.8[0-9.]*/VERSION 3.10/' CMakeLists.txt; sed -i 's/libgarcon-1-0-dev/libgarcon-1-dev/' debian/control; v "Build with current CMake and garcon."; bld $n; done
cd /b; cp -r /src/zorin-os-lite-default-settings-18.2 s; cd s; sed -i '/^ *zorin-os-artwork,$/d; /^ *zorin-os-default-settings,$/c\         zorin-desktop-themes,\n         zorin-icon-themes,\n         zorin-os-wallpapers-18,' debian/control; v "Port to Ubuntu 26.04: do not replace the general Ubuntu settings."; bld settings
cd /b; cp -r /src/zorin-os-wallpapers-18.1.2 w; cd w; bld wallpapers
cd /b; cat > meta <<'M'
Section: metapackages
Package: tract-desktop
Version: 0.1
Maintainer: local <local@localhost>
Architecture: all
Depends: xfwm4 (>= 4.20.0-1build1+resize10), xfce4-settings (>= 4.20.1-1ubuntu2+mod1), xfce4-docklike-plugin (>= 0.5.1-2+mod1), zorin-os-lite-default-settings (>= 18.2+mod1), xfce4-zorinmenulite-plugin, zorin-appgrid-lite, xfce4-zorinappgridlite-plugin, zorin-appearance, zorin-appearance-layouts-support, zorin-appearance-layouts-xfce-core, zorin-auto-theme, zorin-desktop-themes, zorin-icon-themes, zorin-sound-theme, zorin-additional-hicolor-icons, xfce4-panel, xfce4-session, xfdesktop4, xfconf, thunar, thunar-volman, thunar-archive-plugin, xfce4-notifyd, xfce4-power-manager, xfce4-pulseaudio-plugin, xfce4-indicator-plugin, xfce4-screenshooter, xfce4-taskmanager, xfce4-appfinder, lightdm, lightdm-gtk-greeter, mousepad, ristretto, pavucontrol, network-manager-gnome, blueman, mugshot
Description: Zorin OS Lite desktop on Ubuntu 26.04 (unofficial mod)
 Installs the ported Zorin OS Lite desktop with an improved Xfce.
M
equivs-build meta >/out/meta.log 2>&1 && echo "OK meta"; cp /b/*.deb /out/; ls /b/*.deb
for p in $(sed -n 's/^Depends: //p' /b/meta | sed 's/([^)]*)//g; s/,//g'); do [ -n "$(apt-cache policy $p | awk '/Candidate:/&&$2!="(none)"')" ] || ls /out/${p}_* >/dev/null 2>&1 || echo "no candidate: $p"; done
