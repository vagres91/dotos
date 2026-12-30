#!/bin/bash
# Makes dotos_<version>_all.deb, the package that is "Dotos": it pulls in the Dotos desktop and
# the apps that come with it, so "apt install dotos" gives everything and nothing goes missing.
# Usage: packaging/dotos-meta.sh <version> <out dir>   (after tools/fetch-apps.sh)
set -euo pipefail
cd "$(dirname "$0")/.."
ver=${1:?version}; out=${2:?out dir}
apps=$(jq -r '[.[].package] | join(", ")' config/includes.chroot/usr/share/dotos/github-apps.json)
root=$(mktemp -d)
mkdir -p "$root/DEBIAN" "$root/usr/share/doc/dotos" "$out"
printf 'Dotos %s\nhttps://github.com/vagres91/dotos\n' "$(cat VERSION)" > "$root/usr/share/doc/dotos/README"
cat > "$root/DEBIAN/control" <<C
Package: dotos
Version: $ver
Architecture: all
Maintainer: Dotos <dotos@localhost>
Section: metapackages
Priority: optional
Depends: dotos-desktop, $apps, lsb-release, fastfetch
Recommends: dotnet-sdk-10.0, efibootmgr, flatpak, snapd
Description: Dotos
 The Dotos system: the Dotos desktop and built-in apps, with DotBase,
 Surf and Raven.
C
rm -f "$out"/dotos_*_all.deb
dpkg-deb --root-owner-group --build "$root" "$out/dotos_${ver}_all.deb" >/dev/null
rm -rf "$root"
ls -l "$out/dotos_${ver}_all.deb"
