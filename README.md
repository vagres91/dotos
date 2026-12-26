# Dotos

A small Linux desktop made for the DotBase apps. It is Debian 13 with KDE Plasma, in the DotBase look.

## Try it
Download `dotos.iso` from [Releases](../../releases). It runs without installing anything.

- **Virtual machine:** in VirtualBox make a new Linux / Debian 64-bit machine with 4 GB of memory or more, and pick `dotos.iso` as its disc.
- **USB stick:** write `dotos.iso` with [balenaEtcher](https://etcher.balena.io) or Rufus (this erases the stick), then start the computer from it.

There is no installer yet, and everything you do is forgotten when you switch it off.

## Change it
| What | Where |
|---|---|
| Apps that come with it | `config/package-lists/dotos.list.chroot` |
| DotBase | `config/packages.chroot/` (replace the `.deb`) |
| Colours and fonts | `config/includes.chroot/etc/xdg/kdeglobals`, `usr/share/color-schemes/Dotos.colors` |
| Top bar, dock | `config/includes.chroot/usr/share/plasma/look-and-feel/org.dotos.desktop/` |
| Wallpaper | `config/includes.chroot/usr/share/wallpapers/Dotos/` |
| Boot screen and boot menu pictures | `tools/make-assets.mjs` |

Every push to `main` builds the ISO, boots it in a virtual machine, opens every app and then publishes it.
