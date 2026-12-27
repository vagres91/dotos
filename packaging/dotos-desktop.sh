#!/bin/bash
# Makes dotos-desktop_<version>_all.deb: the Dotos parts under /usr (desktop, top bar, dock, Core,
# built-in apps, themes, icons, fonts). Installed computers update it from GitHub with
# /usr/lib/dotos/dotos-update, so a new build reaches them without a new ISO.
# Usage: packaging/dotos-desktop.sh <version> <out dir>
set -euo pipefail
cd "$(dirname "$0")/.."
ver=${1:?version}; out=${2:?out dir}
root=$(mktemp -d)
src=config/includes.chroot
mkdir -p "$root/DEBIAN" "$out"
# everything of ours under /usr, but not the live-system-only parts or Python caches
( cd $src && find usr \( -name __pycache__ -o -path usr/lib/live -o -path usr/local/bin/rsync \) -prune -o \( -type f -o -type l \) -print ) |
  while read -r f; do mkdir -p "$root/$(dirname "$f")"; cp -a "$src/$f" "$root/$f"; done
echo "$ver" > "$root/usr/share/dotos/version"
size=$(du -sk "$root/usr" | cut -f1)
cat > "$root/DEBIAN/control" <<C
Package: dotos-desktop
Version: $ver
Architecture: all
Maintainer: Dotos <dotos@localhost>
Installed-Size: $size
Section: x11
Priority: optional
Depends: python3, python3-pyqt6, python3-pyqt6.qtquick, plasma-desktop
Description: Dotos desktop and built-in apps
 The Dotos top bar, dock, Core, login and boot looks, and the built-in apps
 (Files, Settings, Terminal, Code, Store, Writer, Sheets, Slides, PDF and more).
C
cat > "$root/DEBIAN/postinst" <<'P'
#!/bin/sh
set -e
[ "$1" = configure ] || exit 0
gtk-update-icon-cache -f -q /usr/share/icons/Dotos 2>/dev/null || true
update-mime-database /usr/share/mime 2>/dev/null || true
update-desktop-database -q /usr/local/share/applications 2>/dev/null || true
update-desktop-database -q /usr/share/applications 2>/dev/null || true
fc-cache -f >/dev/null 2>&1 || true
exit 0
P
chmod 755 "$root/DEBIAN/postinst"
dpkg-deb --root-owner-group -Zxz --build "$root" "$out/dotos-desktop_${ver}_all.deb" >/dev/null
rm -rf "$root"
ls -l "$out/dotos-desktop_${ver}_all.deb"
