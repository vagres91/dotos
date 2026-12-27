#!/bin/bash
# Builds the Dotos ISO. Run as root on Debian 13, or in a privileged debian:trixie container.
set -euo pipefail
cd "$(dirname "$0")"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends live-build grub-common ca-certificates xorriso mtools dosfstools squashfs-tools debootstrap cpio

lb config \
  --distribution trixie --architectures amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --debian-installer none --apt-recommends false \
  --firmware-chroot false --firmware-binary false \
  --binary-images iso-hybrid --bootloaders "grub-pc grub-efi" --memtest none \
  --chroot-squashfs-compression-type zstd --chroot-squashfs-compression-level 15 \
  --iso-application Dotos --iso-volume DOTOS --iso-publisher Dotos --image-name dotos \
  --bootappend-live "boot=live components quiet splash noautologin username=dotos hostname=dotos user-fullname=Dotos user-default-groups=audio,cdrom,dip,floppy,video,plugdev,netdev,bluetooth,sudo"

# Boot menu: Debian's files with the Dotos theme on top.
theme=config/includes.chroot/usr/share/grub/themes/dotos
fonts=config/includes.chroot/usr/share/fonts/truetype/dm-sans
grub-mkfont -n "DM Sans" -s 16 -o $theme/dm16.pf2 $fonts/DMSans-Regular.ttf
mkdir -p config/bootloaders
cp -rL /usr/share/live/build/bootloaders/grub-pc config/bootloaders/
sed -i -e 's/gfxmode=800x600/gfxmode=1920x1080,1600x900,1280x720,1024x768,auto/' -e '/^play /d' config/bootloaders/grub-pc/config.cfg
rm -rf config/bootloaders/grub-pc/live-theme
cp -r $theme config/bootloaders/grub-pc/live-theme
cat > config/bootloaders/grub-pc/theme.cfg <<'T'
insmod png
insmod gfxmenu
loadfont /boot/grub/live-theme/dm16.pf2
set theme=/boot/grub/live-theme/theme.txt
export theme
set timeout=10
T

# The Dotos parts under /usr also go in as the package dotos-desktop, so installed computers
# can update them later (/usr/lib/dotos/dotos-update gets newer builds from GitHub).
rm -f config/packages.chroot/dotos-desktop_*.deb
packaging/dotos-desktop.sh "${DOTOS_VERSION:-0.1.$(date -u +%Y%m%d.%H%M)}" config/packages.chroot

# Fail early, with a clear message, if a package name is wrong.
cat > /etc/apt/sources.list.d/full.list <<'T'
deb http://deb.debian.org/debian trixie contrib non-free non-free-firmware
T
apt-get update
missing=0
for p in $(grep -hv '^#' config/package-lists/dotos.list.chroot); do
  apt-cache show "$p" >/dev/null 2>&1 || { echo "MISSING PACKAGE: $p"; missing=1; }
done
[ $missing = 0 ]

lb build
mv dotos-amd64.hybrid.iso dotos.iso
ls -lh dotos.iso
