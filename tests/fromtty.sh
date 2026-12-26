#!/bin/bash
# Fallback for vm.py when no terminal window opened: runs from a text console (Ctrl+Alt+F3),
# goes back to the desktop and runs guest.sh there with the desktop session's environment.
u=$(id -u)
export XDG_RUNTIME_DIR=/run/user/$u
export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
export WAYLAND_DISPLAY=$(basename "$(ls $XDG_RUNTIME_DIR/wayland-? 2>/dev/null | head -1)")
export XDG_SESSION_TYPE=wayland QT_QPA_PLATFORM=wayland XDG_CURRENT_DESKTOP=KDE
vt=$(for s in $(loginctl list-sessions --no-legend | awk '{print $1}'); do
  [ "$(loginctl show-session $s -p Type --value)" = wayland ] && loginctl show-session $s -p VTNr --value; done | head -1)
echo "FALLBACK no terminal window after Ctrl+Alt+T; desktop on vt ${vt:-?}; dotos-terminal says: $(timeout 8 dotos-terminal 2>&1 | tail -4 | tr '\n' ';')" | sudo tee /dev/ttyS0 >/dev/null
pkill -f /usr/bin/dotos-terminal
sudo chvt ${vt:-2}
setsid bash /mnt/guest.sh </dev/null >/tmp/guest.out 2>&1 &
