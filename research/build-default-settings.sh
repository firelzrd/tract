# in a container: /src = research/src, /out. The Zorin OS Lite default settings with the changes of the mod
set -e; export DEBIAN_FRONTEND=noninteractive; apt-get update -qq 2>/dev/null; apt-get install -y -qq devscripts build-essential debhelper dh-python python3-all gettext intltool desktop-file-utils >/dev/null 2>&1
mkdir /b; cp -r /src/zorin-os-lite-default-settings-18.2 /b/s; cd /b/s
sed -i '/^ *zorin-os-artwork,$/d; /^ *zorin-os-default-settings,$/c\         fluent-gtk-theme,\n         zorin-desktop-themes,\n         zorin-icon-themes,\n         zorin-os-wallpapers-18,' debian/control
# put NEW in place of OLD in FILE, and stop if it is not there
put(){ grep -q "$2" "$1" || { echo "not found in $1: $2"; exit 1; }; sed -i "s/$2/$3/" "$1"; }
Z=etc/xdg/xdg-zorin-os-lite/xfce4
put $Z/xfconf/xfce-perchannel-xml/xsettings.xml '"ThemeName" type="string" value="ZorinBlue-Light"' '"ThemeName" type="string" value="Fluent-Light-compact"'
put debian/zorin-os-lite-default-settings.gsettings-override "^gtk-theme='ZorinBlue-Light'" "gtk-theme='Fluent-Light-compact'"
# notifications come up at the bottom right, and those not shown (over a full screen window, or in Do not disturb) are
# kept in the log
put $Z/xfconf/xfce-perchannel-xml/xfce4-notifyd.xml 'name="notify-location" type="uint" value="2"\/>' 'name="notify-location" type="string" value="bottom-right"\/>\n  <property name="notification-log" type="bool" value="true"\/>'
# the yellow icons of Zorin (folders and accents in yellow), the light variant for the light theme
put $Z/xfconf/xfce-perchannel-xml/xsettings.xml '"IconThemeName" type="string" value="ZorinBlue-Light"' '"IconThemeName" type="string" value="ZorinYellow-Light"'
put debian/zorin-os-lite-default-settings.gsettings-override "^icon-theme='ZorinBlue-Light'" "icon-theme='ZorinYellow-Light'"
# the icon view of Thunar starts one step smaller, like that of Nautilus (its list view starts at 38 % by itself)
put $Z/xfconf/xfce-perchannel-xml/thunar.xml 'THUNAR_ZOOM_LEVEL_100_PERCENT' 'THUNAR_ZOOM_LEVEL_75_PERCENT'
put $Z/helpers.rc '^FileManager=thunar' 'FileManager=nautilus'
put $Z/helpers.rc '^TerminalEmulator=xfce4-terminal' 'TerminalEmulator=roxterm'
# Super+Up maximizes and Super+Down restores, as in GNOME (the halves of the screen stay on Super+Left/Right and
# on the keypad); these actions are added by the xfwm4 of the mod
K=$Z/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml
put $K '"\&lt;Super\&gt;Down" type="string" value="tile_down_key"' '"\&lt;Super\&gt;Down" type="string" value="restore_window_key"'
put $K '"\&lt;Super\&gt;Up" type="string" value="tile_up_key"' '"\&lt;Super\&gt;Up" type="string" value="maximize_only_key"'
# Super+S shows all windows side by side (action of the xfwm4 of the mod); those who have their own copy of the shortcuts
# get it once from first-login of the package antibodies
put $K '"\&lt;Super\&gt;Up" type="string" value="maximize_only_key"\/>' '"\&lt;Super\&gt;Up" type="string" value="maximize_only_key"\/>\n      <property name="\&lt;Super\&gt;s" type="string" value="window_overview_key"\/>'
# Ctrl+Print reports a problem: next to the keys that take the screen, and it works when a menu is open or the
# start menu does not; report-problem is in the package antibodies
put $K '"\&lt;Shift\&gt;Print" type="string" value="xfce4-screenshooter -r"\/>' '"\&lt;Shift\&gt;Print" type="string" value="xfce4-screenshooter -r"\/>\n      <property name="\&lt;Primary\&gt;Print" type="string" value="report-problem"\/>'
put etc/skel/.config/xfce4/panel/docklike-3.rc ';thunar;' ';org.gnome.Nautilus;'
# new windows are placed intelligently: around the center, else in the largest free space, else where less than 20 % of them
# lies over the other windows and they cover less than 20 % of each, else cascaded (placement mode intelligent of the xfwm4
# of the mod; with its antibody xfwm4-intelligent-placement off, xfwm4 centers them as before); the share has a system
# value, which a reset of the tab shows
for f in $Z/xfconf/xfce-perchannel-xml/xfwm4.xml etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml; do
  put $f '"placement_mode" type="string" value="center"\/>' '"placement_mode" type="string" value="intelligent"\/>\n    <property name="placement_intelligent_hide" type="int" value="20"\/>'
done
# audio CDs and video discs play in Celluloid, the player of the system (Zorin named Parole, which is not installed, so
# a disc started nothing); one script tells a DVD, a Blu-ray and a video CD apart (antibody disc-autoplay)
V=$Z/xfconf/xfce-perchannel-xml/thunar-volman.xml
[ "$(grep -c 'value="parole --device=%d"' $V)" = 2 ] || { echo "not found in $V: the two parole commands"; exit 1; }
sed -i '/"autoplay-video-cds"/,/<\/property>$/ s|value="parole --device=%d"|value="/usr/libexec/antibody/play-disc video %d %m"|' $V
sed -i '/"autoplay-audio-cds"/,/<\/property>$/ s|value="parole --device=%d"|value="/usr/libexec/antibody/play-disc audio %d"|' $V
[ "$(grep -c 'play-disc' $V)" = 2 ] || { echo "play-disc not set twice in $V"; exit 1; }
# the accessibility and keyboard settings have system defaults, the values that xfsettingsd and the cursor finder use
# when nothing is set: without them the dialogs showed other values (a slow keys delay of 500 ms that was 100, the
# cursor finder and the numlock restore off that were on), and a reset of a tab in the dialogs shows them
X=$Z/xfconf/xfce-perchannel-xml
cat > $X/accessibility.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="accessibility" version="1.0">
  <property name="StickyKeys" type="bool" value="false">
    <property name="LatchToLock" type="bool" value="false"/>
    <property name="TwoKeysDisable" type="bool" value="false"/>
  </property>
  <property name="SlowKeys" type="bool" value="false">
    <property name="Delay" type="int" value="100"/>
  </property>
  <property name="BounceKeys" type="bool" value="false">
    <property name="Delay" type="int" value="100"/>
  </property>
  <property name="MouseKeys" type="bool" value="false">
    <property name="Delay" type="int" value="160"/>
    <property name="Interval" type="int" value="20"/>
    <property name="TimeToMax" type="int" value="3000"/>
    <property name="MaxSpeed" type="int" value="1000"/>
    <property name="Curve" type="int" value="0"/>
  </property>
  <property name="FindCursor" type="bool" value="true"/>
</channel>
XML
cat > $X/keyboards.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="keyboards" version="1.0">
  <property name="Default" type="empty">
    <property name="KeyRepeat" type="bool" value="true">
      <property name="Delay" type="int" value="500"/>
      <property name="Rate" type="int" value="30"/>
    </property>
    <property name="RestoreNumlock" type="bool" value="true"/>
  </property>
  <property name="FineKeyRepeat" type="bool" value="false"/>
</channel>
XML
xmllint --noout $X/accessibility.xml $X/keyboards.xml 2>/dev/null || python3 -c "import sys,xml.dom.minidom as m; [m.parse(f) for f in sys.argv[1:]]" $X/accessibility.xml $X/keyboards.xml
# the actions of the power manager are kept as uint, the type the settings dialog reads: as int, the dialog showed its
# own default (lock the screen when the lid is closed) while the daemon used the value (suspend)
P=$X/xfce4-power-manager.xml
for k in inactivity-sleep-mode-on-ac inactivity-sleep-mode-on-battery lid-action-on-ac lid-action-on-battery; do
  put $P "\"$k\" type=\"int\"" "\"$k\" type=\"uint\""; done
# windows do not stick to anything while they are moved, but are tiled at the edge of the screen. For this,
# the edge must not lead to the next workspace (wrap_windows)
# the panel hides intelligently (when a window covers it), so that the panel antibodies are in use by default
put $Z/panel/default.xml '"autohide-behavior" type="uint" value="0"' '"autohide-behavior" type="uint" value="1"'
# a button beside the start button shows all windows side by side (xfwm4 --overview; the entry is in the package antibodies);
# those who have their own panel get it once from first-login of that package
put $Z/panel/default.xml '\( *\)<value type="int" value="1"\/>' '&\n\1<value type="int" value="11"\/>'
put $Z/panel/default.xml '\( *\)<property name="plugin-1" type="string" value="zorinmenulite"\/>' '&\n\1<property name="plugin-11" type="string" value="launcher">\n\1  <property name="items" type="array">\n\1    <value type="string" value="\/usr\/share\/applications\/tract-window-overview.desktop"\/>\n\1  <\/property>\n\1<\/property>'
# the items of the notification area are as wide as in Windows (24 pixels on a 40 pixel panel), not square
put $Z/panel/default.xml '\(<property name="size" type="uint" value="40"\/>\)' '\1\n      <property name="status-item-width" type="uint" value="32"\/>'
# Celluloid plays video and audio: Parole, which the Zorin defaults name, is not installed
put usr/share/zorin-os-lite/applications/defaults.list 'org\.xfce\.Parole\.desktop' 'io.github.celluloid_player.Celluloid.desktop'
for f in $Z etc/xdg/xfce4; do f=$f/xfconf/xfce-perchannel-xml/xfwm4.xml
  put $f '"snap_to_border" type="bool" value="true"\/>' '"snap_to_border" type="bool" value="false"\/>\n    <property name="snap_resist" type="bool" value="false"\/>\n    <property name="tile_on_move" type="bool" value="true"\/>'
  put $f '"snap_to_windows" type="bool" value="true"' '"snap_to_windows" type="bool" value="false"'
  put $f '"wrap_windows" type="bool" value="true"' '"wrap_windows" type="bool" value="false"'
  # the window borders of Fluent, like the applications that draw their own title bar
  put $f '"theme" type="string" value="ZorinBlue-Light"' '"theme" type="string" value="Fluent-Light-compact"'
done
# console programs, tools and doubles of the default applications are not entries of the start menu: an entry
# of the same name, earlier in XDG_DATA_DIRS, hides them (ImageMagick 7 has another name than the 6 of Zorin); the Xfce
# task manager stays installed but is not in the menu, where Mission Center is
for id in htop:Htop btop:btop info:TeXInfo jed:Jed vim:Vim display-im7.q16:ImageMagick kbd-layout-viewer5:"Keyboard layout viewer" \
          org.fcitx.fcitx5-migrator:"Fcitx 5 Migration Wizard" org.freedesktop.IBus.Setup:"IBus Preferences" \
          org.xfce.mousepad:Mousepad thunar:Thunar xfce4-terminal:"Xfce Terminal" xfce4-taskmanager:"Task Manager" \
          mc:"Midnight Commander" mcedit:"Midnight Commander editor" winetricks:Winetricks; do
  printf '[Desktop Entry]\nType=Application\nName=%s\nExec=true\nNoDisplay=true\n' "${id#*:}" > usr/share/zorin-os-lite/applications/${id%%:*}.desktop
done
# fq is the default queue: the kernel of Antibody uses BBR3 by default, which paces best with fq; read after
# 55-bufferbloat.conf of Ubuntu, which sets fq_codel (fq is fine with other congestion controls too)
# the icons of the desktop are 48 pixels large (Zorin: 64); a user's own choice is kept
put $Z/xfconf/xfce-perchannel-xml/xfce4-desktop.xml '"icon-size" type="uint" value="64"' '"icon-size" type="uint" value="48"'
# the icon view and the list view of Nautilus start at their small size (Ubuntu: medium, too large); a user's own choice is kept
printf "\n[io.github.celluloid-player.Celluloid]\nalways-use-floating-controls=true\ndraggable-video-area-enable=true\nalways-autohide-cursor=true\n" >> debian/zorin-os-lite-default-settings.gsettings-override
printf "\n[org.gnome.nautilus.icon-view]\ndefault-zoom-level='small'\n\n[org.gnome.nautilus.list-view]\ndefault-zoom-level='small'\n" >> debian/zorin-os-lite-default-settings.gsettings-override
# a tap on a touchpad is a click, as in Zorin OS and on other systems (the driver's own default is off). Set for the X server,
# so that it also works on the login screen; a choice in the mouse and touchpad settings is kept per user and goes first
mkdir -p usr/share/X11/xorg.conf.d; cat > usr/share/X11/xorg.conf.d/50-antibody-touchpad.conf <<'CONF'
Section "InputClass"
        Identifier "Antibody: tap to click"
        MatchIsTouchpad "on"
        MatchDriver "libinput"
        Option "Tapping" "on"
EndSection
CONF
echo debian/tmp/usr/share/X11 >> debian/zorin-os-lite-default-settings.install
mkdir -p usr/lib/sysctl.d; printf '# Antibody: fq (Fair Queue) for the BBR3 congestion control of its kernel\nnet.core.default_qdisc = fq\n' > usr/lib/sysctl.d/60-antibody-fq.conf
# Zorin's own hiding entries, made for 24.04: ImageMagick 6 is not in 26.04 (its entry names a program that is not
# there, which MenuLibre reports as an invalid entry; display-im7.q16 above hides ImageMagick 7), the others lack the
# Name that every entry must have, and the bulk rename of Thunar is thunar-bulk-rename now (not Thunar-bulk-rename)
A=usr/share/zorin-os-lite/applications; rm $A/display-im6.q16.desktop; mv $A/Thunar-bulk-rename.desktop $A/thunar-bulk-rename.desktop
for id in thunar-bulk-rename:"Bulk Rename" debian-uxterm:UXTerm debian-xterm:XTerm thunar-settings:"Thunar Preferences"; do
  sed -i "1a Name=${id#*:}" $A/${id%%:*}.desktop
done
for f in $A/*.desktop; do desktop-file-validate $f | grep error: && exit 1; done; true
DEBEMAIL=local@localhost DEBFULLNAME=local dch -b -v "$(dpkg-parsechangelog -S Version)+mod34" -D resolute "Port to Ubuntu 26.04; a button for the list of windows beside the start button; Ctrl+Print reports a problem; Midnight Commander and Winetricks are not in the menu; audio CDs and video discs play in Celluloid; new windows are placed intelligently (around the center, else in the largest free space, else where they and the others overlap by less than 20 % of each, else cascaded); Super+Up maximizes and Super+Down restores, Super+S shows all windows side by side; the items of the notification area are 24 pixels wide; Celluloid plays video and audio; ZorinYellow-Light is the icon theme and Fluent-Light-compact the window border theme; Roxterm is the terminal; the panel hides intelligently; Fluent-Light-compact and Nautilus are the defaults, windows do not snap, but are tiled at the edge; fewer technical entries in the menu; Mission Center is the task manager of the menu; the hiding entries of the menu are valid desktop entries; fq is the default queue; the accessibility and keyboard settings have system defaults, with the key repeat of Windows (500 ms, 30 a second); the actions of the power manager are kept as uint; a tap on a touchpad is a click; the icons of the desktop are 48 pixels large; the icon view and the list view of Nautilus start at their small size, and the icon view of Thunar at 75 %; notifications come up at the bottom right and are logged when not shown; Celluloid has floating controls, a draggable video area and a cursor that hides, also in a window."
dpkg-buildpackage -us -uc -b -d >/out/default-settings.log 2>&1 || { tail -20 /out/default-settings.log; exit 1; }
cp /b/*.deb /out/; chown $(stat -c %u:%g /out) /out/zorin-os-lite-default-settings_* /out/default-settings.log; echo OK
