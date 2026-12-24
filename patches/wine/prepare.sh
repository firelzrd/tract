# Ubuntu 26.04 has unicode-cldr-core 47 and later only; Wine 10.0 asks for < 47 and cannot be built at all.
# The locale tables are made again from the newer CLDR. debian/control is made from control.in.
for f in debian/control debian/control.in debian/control.stable.in; do [ -f $f ] && sed -i '/unicode-cldr-core (<</d' $f; done
! grep -q 'unicode-cldr-core (<' debian/control*
# Japanese: the fonts of Japanese Windows are replaced by free ones from the start (else every Japanese letter is a box)
python3 -I /p/wine/japanese-fonts.py loader/wine.inf.in && grep -q '^\[JapaneseFonts\]' loader/wine.inf.in
# a double click starts .exe, .msi, .lnk and .bat (Debian ships this file only as an example, with an old name of the type)
sed -i 's#^MimeType=.*#MimeType=application/vnd.microsoft.portable-executable;application/x-ms-dos-executable;application/x-msdownload;application/x-msi;application/x-ms-shortcut;application/x-bat;application/x-mswinurl;#' loader/wine.desktop
grep -q portable-executable loader/wine.desktop; echo 'loader/wine.desktop usr/share/applications' >> debian/wineVERSION.install
