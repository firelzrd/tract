# without this file, D-Bus starts Thunar when the other file manager is asked for
sed -i "/-name '\*.la\*' -delete/a\\	rm -f debian/tmp/usr/share/dbus-1/services/org.xfce.Thunar.FileManager1.service" debian/rules; grep -q FileManager1.service debian/rules
