#!/bin/sh
# Builds dotos-boot-menu.deb. Needs grub-mkfont (grub-common) and dpkg-deb.
set -e
cd "$(dirname "$0")"
b=$(mktemp -d); trap 'rm -rf "$b"' EXIT
cp -r files/. "$b/"; mkdir "$b/DEBIAN"; cp debian/* "$b/DEBIAN/"
grub-mkfont -n "DM Sans" -s 16 -o "$b/boot/grub/themes/dotos-menu/dmsans16.pf2" \
    ../config/includes.chroot/usr/share/fonts/truetype/dm-sans/DMSans-Regular.ttf 2>/dev/null
find "$b" -type d -exec chmod 755 {} +; find "$b" -type f -exec chmod 644 {} +
chmod 755 "$b/DEBIAN/postinst" "$b/DEBIAN/postrm" "$b/etc/grub.d/09_dotos"
dpkg-deb --root-owner-group -b "$b" "${1:-dotos-boot-menu.deb}"
