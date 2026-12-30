# Dotos

Dotos is a desktop system made for the DotBase apps, Surf and Raven. It is built on Debian 13.

## Try it
Download `dotos.iso` from [Releases](../../releases). It runs without installing anything.

- **Virtual machine:** in VirtualBox make a new Linux / Debian 64-bit machine with 4 GB of memory or more, and pick `dotos.iso` as its disc.
- **USB stick:** write `dotos.iso` with [balenaEtcher](https://etcher.balena.io) or Rufus (this erases the stick), then start the computer from it.

There is no installer yet, and everything you do is forgotten when you switch it off.

## Change it
| What | Where |
|---|---|
| Apps that come with it | `config/package-lists/dotos.list.chroot` |
| DotBase, Surf, Raven | `tools/fetch-apps.sh` (every build takes their newest GitHub release by itself) |
| Version of Dotos | `VERSION` |
| Colours and fonts | `config/includes.chroot/etc/xdg/kdeglobals`, `usr/share/color-schemes/Dotos.colors` |
| Top bar, dock | `config/includes.chroot/usr/share/plasma/look-and-feel/org.dotos.desktop/` |
| Wallpaper | `config/includes.chroot/usr/share/wallpapers/Dotos/` |
| Boot screen and boot menu pictures | `tools/make-assets.mjs` |

Every push to `main` builds the ISO, boots it in a virtual machine, opens every app and then publishes it.
Every morning a new ISO is also built by itself when DotBase, Surf or Raven has a new release.

## Updates on installed computers
- `dotos-update` (daily) installs the newest `dotos-desktop` and the newest DotBase, Surf and Raven releases.
- System fixes, .NET (for Raven) and, once it is set up, our own apt repository update through apt by themselves.

## Our apt repository
Release `apt` of this repo is an apt repository with `dotos`, `dotos-desktop`, DotBase, Surf and Raven.
It is published only when the secret `DOTOS_APT_KEY` (the signing key) exists. To make it once, on your own computer:

```sh
gpg --batch --passphrase '' --quick-gen-key "Dotos packages" ed25519 sign never
gpg --armor --export-secret-keys "Dotos packages" | gh secret set DOTOS_APT_KEY -R vagres91/dotos
```

Keep that key safe (it signs every Dotos package). The next build then puts the repository in the ISO.
