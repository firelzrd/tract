# the dialogs are compiled into headers, which the build does not make again
apt-get install -y -qq --no-install-recommends xfce4-dev-tools >/dev/null 2>&1
(cd settings-dialogs; xdt-csource --static --strip-comments --strip-content --name=xfwm4_dialog_ui xfwm4-dialog.glade > xfwm4-dialog_ui.h; xdt-csource --static --strip-comments --strip-content --name=tweaks_dialog_ui xfwm4-tweaks-dialog.glade > xfwm4-tweaks-dialog_ui.h); grep -q resize_margin_scale settings-dialogs/xfwm4-tweaks-dialog_ui.h && grep -q thixo_snap_grid settings-dialogs/xfwm4-dialog_ui.h
# the tarball ships po/ja.gmo made from the old ja.po, and the build installs it as it is (it neither makes it again
# nor makes a missing one): made here from the patched ja.po, so that the texts of the antibodies (reset, actions)
# are in Japanese
msgfmt -c -o po/ja.gmo po/ja.po
