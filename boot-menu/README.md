# Dotos boot menu for Kubuntu

"Choose your system." from the web preview, for a computer that already runs Kubuntu (alone or next to Windows).
It changes only GRUB's look and list. The bootloader itself, Windows and the partitions are not touched.

Install, in the folder with the file:

    sudo apt install ./dotos-boot-menu-1.1.deb

Remove, which brings the old menu back:

    sudo apt remove dotos-boot-menu

If the new menu cannot be made, the installer puts the old one back by itself.
If a system does not start from the menu, open "Kubuntu, more options", or pick Windows in the computer's own boot
menu (often F12, F11, F8 or Esc right after power on).

Build: `boot-menu/build.sh`. Pictures: `node boot-menu/make-art.mjs`.
Secure Boot does not let GRUB load fonts, so all text on the first screen is in the pictures.
