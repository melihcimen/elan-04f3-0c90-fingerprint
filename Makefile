# ELAN Match-on-Chip 2 fingerprint driver, built as a libfprint TOD module.

TARGET  := libfprint-tod-elanmoc2-0c90.so
PKGS    := libfprint-2-tod-1 glib-2.0 gmodule-2.0 gusb
SRCS    := src/elanmoc2.c src/tod-entry.c
OBJS    := $(SRCS:.c=.o)

TOD_DIR := $(shell pkg-config --variable=tod_driversdir libfprint-2-tod-1)
UDEV_DIR := /usr/lib/udev/rules.d

CFLAGS  += -std=gnu11 -O2 -fPIC -Wall -Wno-unused-parameter $(shell pkg-config --cflags $(PKGS))
LDLIBS  += $(shell pkg-config --libs $(PKGS))

all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) -shared -o $@ $^ $(LDLIBS)

install: $(TARGET)
	install -d $(DESTDIR)$(TOD_DIR)
	install -m 0644 $(TARGET) $(DESTDIR)$(TOD_DIR)/$(TARGET)
	install -d $(DESTDIR)$(UDEV_DIR)
	install -m 0644 70-elanmoc2-0c90.rules $(DESTDIR)$(UDEV_DIR)/70-elanmoc2-0c90.rules
	-udevadm control --reload-rules
	-systemctl restart fprintd.service

uninstall:
	rm -f $(DESTDIR)$(TOD_DIR)/$(TARGET)
	rm -f $(DESTDIR)$(UDEV_DIR)/70-elanmoc2-0c90.rules
	-udevadm control --reload-rules
	-systemctl restart fprintd.service

clean:
	rm -f $(OBJS) $(TARGET)

.PHONY: all install uninstall clean
