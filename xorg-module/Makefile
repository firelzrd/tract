CFLAGS ?= -O2 -g
menuclick.so: menuclick.c
	$(CC) $(CFLAGS) -Wall -Wno-unused-parameter -fvisibility=hidden -fPIC -shared -o $@ $< $$(pkg-config --cflags xorg-server)
clean:
	rm -f *.so
