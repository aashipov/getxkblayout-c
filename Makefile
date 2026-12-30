CC       := gcc
CPPFLAGS :=
LDFLAGS  :=
LDLIBS   := -lX11 -lxkbfile

PREFIX   ?= /usr/local
BINDIR   ?= $(PREFIX)/bin
PROFILE  ?= Release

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

package: PROFILE := Release
package: all
	@rm -rf $(DIST_DIR)
	@mkdir -p $(DIST_DIR)
	strip $(BUILD_DIR)/$(TARGET)

	# Portable tar.gz
	tar -C $(BUILD_DIR) -c -h -I "gzip -9" -f $(DIST_DIR)/$(TARGET).tar.gz $(TARGET)

	# Debian 12 & 13
	VERSION=debian12; export VERSION; nfpm pkg --packager deb --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.deb
	VERSION=debian13; export VERSION; nfpm pkg --packager deb --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.deb

	# AlmaLinux / EL 8 & 9
	VERSION=el8; export VERSION; nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.rpm
	VERSION=el9; export VERSION; nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.rpm

	VERSION=alma8; export VERSION; nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.rpm
	VERSION=alma9; export VERSION; nfpm pkg --packager rpm --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.rpm

	# Arch & Artix
	VERSION=archrolling; export VERSION; nfpm pkg --packager archlinux --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.pkg.tar.zst
	VERSION=artixrolling; export VERSION; nfpm pkg --packager archlinux --target $(DIST_DIR)/$(TARGET).$${VERSION}.x86_64.pkg.tar.zst

	# sha256sum
	cd $(DIST_DIR) && sha256sum $(TARGET).* > SHA256SUMS.txt
