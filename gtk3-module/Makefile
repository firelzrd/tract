CFLAGS ?= -O2 -g
libxfce-lite-tweaks.so: module.c corners.c menuclick.c popupshadow.c edgebuttons.c
	$(CC) $(CFLAGS) -Wall -Wextra -Wno-unused-parameter -fPIC -shared -o $@ $^ $$(pkg-config --cflags --libs gtk+-3.0 gdk-x11-3.0 xi x11) -lm
clean:
	rm -f *.so
