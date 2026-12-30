CC       := gcc
CPPFLAGS :=
LDFLAGS  :=
LDLIBS   := -lX11 -lxkbfile

PREFIX   ?= /usr/local
BINDIR   ?= $(PREFIX)/bin
PROFILE  ?= Release
VERSION  ?= 0.1.0

TARGET   := getxkblayout
SRC_DIR  := src
BUILD_DIR:= build/$(PROFILE)
DIST_DIR := dist

ifeq ($(PROFILE),Debug)
    CFLAGS := -O0 -g3 -DDEBUG -Wall -Wextra -std=c11
else
    CFLAGS := -O3 -DNDEBUG -std=c11
endif

SRCS     := $(wildcard $(SRC_DIR)/*.c)
OBJS     := $(SRCS:$(SRC_DIR)/%.c=$(BUILD_DIR)/%.o)

.PHONY: all clean install uninstall package

all: $(BUILD_DIR)/$(TARGET)

$(BUILD_DIR)/$(TARGET): $(OBJS)
	$(CC) $(CFLAGS) $(LDFLAGS) $^ -o $@ $(LDLIBS)

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(CPPFLAGS) -c $< -o $@

clean:
	rm -rf build/ $(DIST_DIR)/

install: all
	install -d $(DESTDIR)$(BINDIR)
	install -m 0755 $(BUILD_DIR)/$(TARGET) $(DESTDIR)$(BINDIR)/

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/$(TARGET)

package: all
	@mkdir -p $(DIST_DIR)
	strip $(BUILD_DIR)/$(TARGET)
	tar -C $(BUILD_DIR) -c -h -I "gzip -9" -f $(DIST_DIR)/$(TARGET).tar.gz $(TARGET)
	# Debian 12 & 13
	VERSION=$(VERSION) RELEASE=debian12 nfpm pkg --packager deb --target $(DIST_DIR)/$(TARGET)-$(VERSION).debian12.x86_64.deb
	VERSION=$(VERSION) RELEASE=debian13 nfpm pkg --packager deb --target $(DIST_DIR)/$(TARGET)-$(VERSION).debian13.x86_64.deb
	# AlmaLinux / EL 8 & 9
	VERSION=$(VERSION) RELEASE=el8 nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET)-$(VERSION).el8.x86_64.rpm
	VERSION=$(VERSION) RELEASE=el9 nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET)-$(VERSION).el9.x86_64.rpm
	VERSION=$(VERSION) RELEASE=alma8 nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET)-$(VERSION).alma8.x86_64.rpm
	VERSION=$(VERSION) RELEASE=alma9 nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET)-$(VERSION).alma9.x86_64.rpm
	# Arch & Artix
	VERSION=$(VERSION) RELEASE=archrolling nfpm pkg --packager archlinux --target $(DIST_DIR)/$(TARGET)-$(VERSION).archrolling.x86_64.pkg.tar.zst
	VERSION=$(VERSION) RELEASE=artixrolling nfpm pkg --packager archlinux --target $(DIST_DIR)/$(TARGET)-$(VERSION).artixrolling.x86_64.pkg.tar.zst
	cd $(DIST_DIR) && sha256sum * > SHA256SUMS.txt
