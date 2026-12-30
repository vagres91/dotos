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
# The name of the system. ID is dotos, ID_LIKE debian, so tools that know Debian still work.
rel=$(cat VERSION)
mkdir -p "$root/usr/lib" "$root/usr/share/dotos/branding"
cat > "$root/usr/lib/os-release" <<O
PRETTY_NAME="Dotos $rel"
NAME="Dotos"
VERSION_ID="$rel"
VERSION="$rel"
VERSION_CODENAME=trixie
ID=dotos
ID_LIKE=debian
HOME_URL="https://github.com/vagres91/dotos"
SUPPORT_URL="https://github.com/vagres91/dotos/issues"
BUG_REPORT_URL="https://github.com/vagres91/dotos/issues"
LOGO=dotos
O
# What the text login, SSH and the terminal say (postinst puts them in /etc)
printf 'Dotos %s \\n \\l\n\n' "$rel" > "$root/usr/share/dotos/branding/issue"
printf 'Dotos %s\n' "$rel" > "$root/usr/share/dotos/branding/issue.net"
printf '\nWelcome to Dotos %s.\n\n' "$rel" > "$root/usr/share/dotos/branding/motd"
# Our apt repository (packages dotos, dotos-desktop, DotBase, Surf, Raven), once build.sh has its key
key=$src/usr/share/keyrings/dotos-archive-keyring.gpg
if [ -s "$key" ]; then
  mkdir -p "$root/etc/apt/sources.list.d"
  cat > "$root/etc/apt/sources.list.d/dotos.sources" <<S
# Dotos's own packages: the Dotos desktop and our apps (DotBase, Surf, Raven)
Types: deb
URIs: https://github.com/vagres91/dotos/releases/download/apt/
Suites: ./
Signed-By: /usr/share/keyrings/dotos-archive-keyring.gpg
S
fi
size=$(du -sk "$root" | cut -f1)
cat > "$root/DEBIAN/control" <<C
Package: dotos-desktop
Version: $ver
Architecture: all
Maintainer: Dotos <dotos@localhost>
Installed-Size: $size
Section: x11
Priority: optional
Depends: python3, python3-pyqt6, python3-pyqt6.qtquick, plasma-desktop, base-files
Recommends: lsb-release, fastfetch, efibootmgr
Description: Dotos desktop and built-in apps
 The Dotos top bar, dock, Core, login and boot looks, and the built-in apps
 (Files, Settings, Terminal, Code, Store, Writer, Sheets, Slides, PDF and more).
C
# Our /usr/lib/os-release takes the place of Debian's (kept as /usr/lib/os-release.debian)
cat > "$root/DEBIAN/preinst" <<'P'
#!/bin/sh
set -e
f=/usr/lib/os-release
if dpkg-divert --list "$f" | grep -q 'local diversion'; then
    # older Dotos builds renamed it by hand; the original is already in os-release.debian
    dpkg-divert --local --no-rename --remove "$f" >/dev/null
    dpkg-divert --package dotos-desktop --no-rename --divert "$f.debian" --add "$f" >/dev/null
elif ! dpkg-divert --list "$f" | grep -q 'by dotos-desktop'; then
    dpkg-divert --package dotos-desktop --rename --divert "$f.debian" --add "$f" >/dev/null
fi
exit 0
P
cat > "$root/DEBIAN/postrm" <<'P'
#!/bin/sh
set -e
if [ "$1" = remove ] || [ "$1" = purge ]; then
    dpkg-divert --package dotos-desktop --rename --remove /usr/lib/os-release >/dev/null || true
fi
exit 0
P
chmod 755 "$root/DEBIAN/preinst" "$root/DEBIAN/postrm"
cat > "$root/DEBIAN/postinst" <<'P'
#!/bin/sh
set -e
[ "$1" = configure ] || exit 0
# /etc/os-release points at ours; the text login and SSH greet with Dotos
[ -L /etc/os-release ] || ln -sf ../usr/lib/os-release /etc/os-release
for f in issue issue.net motd; do cp /usr/share/dotos/branding/$f /etc/$f; done
if [ -d /run/systemd/system ] || [ -d /etc/systemd/system ]; then
    systemctl enable dotos-efi-name.service >/dev/null 2>&1 || true
fi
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
