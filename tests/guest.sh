#!/bin/bash
# Runs inside the booted Dotos. Reports on the serial port and opens every app.
say() { echo "$*" | sudo tee /dev/ttyS0 >/dev/null; }
sudo systemctl stop serial-getty@ttyS0 2>/dev/null
say "BEGIN $(. /etc/os-release; echo $PRETTY_NAME) kernel $(uname -r) session $XDG_SESSION_TYPE"
say "FAILED UNITS: $(systemctl --failed --no-legend --plain | tr '\n' ';')"
say "SNAP: $(snap version 2>&1 | tr '\n' ';')"
say "FLATPAK: $(flatpak remotes --columns=name,url 2>&1 | tr '\n' ';')"
say "MEM: $(free -m | sed -n 2p)"
say "BOOT: $(systemd-analyze 2>&1 | head -1)"
say "FONT: $(fc-match 'DM Sans')"
say "SOUND: $(wpctl status 2>&1 | grep -A3 Sinks | tr '\n' ';')"
say "DECORATION: $(find /usr/lib /usr/share -iname '*aurorae*' -maxdepth 8 | head -5 | tr '\n' ' ')"
say "SIZES: $(dpkg-query -Wf '${Installed-Size} ${Package}\n' | sort -rn | head -25 | tr '\n' ';')"
say "PLASMA CPU: $(top -b -n2 -d5 | grep -E 'plasmashell|kwin_wayland' | tail -3 | awk '{print $12, $9}' | tr '\n' ';')"
say "PLASMA LOG: $(journalctl --user -b -q --no-pager 2>/dev/null | grep -iE 'dotos|qml.*(error|cannot|not installed)' | tail -10 | cut -c1-300 | tr '\n' '|')"
say "XDG: shell=$XDG_DATA_DIRS plasma=$(tr '\0' '\n' </proc/$(pgrep -x plasmashell | head -1)/environ 2>/dev/null | grep ^XDG_DATA_DIRS)"
say "DOCK LOG: $(journalctl --user -b -q --no-pager 2>/dev/null | grep -E 'dotos dock|org.dotos.dock' | tail -5 | cut -c1-400 | tr '\n' '|')"
say "PANELS: $(dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript string:'var s=""; panels().forEach(function(p){ s+=p.location+" len="+p.length+" min="+p.minimumLength+" max="+p.maximumLength+" w="+p.widgets().map(function(w){return w.type}).join(",")+"; " }); print(s)' 2>&1 | tail -1 | cut -c1-400)"
say "DOCK PINS: $(grep -h launchers ~/.config/plasma-org.kde.plasma.desktop-appletsrc 2>/dev/null | tr '\n' ';')"
say "SHORTCUTS: $(grep -h -A2 -E 'dotos-(terminal|shot)' ~/.config/kglobalshortcutsrc 2>/dev/null | tr '\n' ';')"
say "KSERVICE: $(ls ~/.cache/ksycoca6* 2>/dev/null | head -2 | tr '\n' ' ') $(strings ~/.cache/ksycoca6_* 2>/dev/null | grep -c 'dotos-files.desktop')"
mkdir -p ~/Documents/DotBase/{Music,TV/Movies}
cp /mnt/*.mp3 ~/Documents/DotBase/Music/; cp /mnt/*.mp4 ~/Documents/DotBase/TV/Movies/
for a in edu music tv media star link iptv pdev; do
  gio launch /usr/local/share/applications/dotbase-$a.desktop >/tmp/$a.log 2>&1 &
  sleep 12
  if pgrep -x dotbase >/dev/null; then say "APP $a running"; else say "APP $a NOT RUNNING: $(tail -3 /tmp/$a.log | tr '\n' ';')"; fi
  say "SHOT $a"; sleep 4
  pkill -x dotbase; sleep 2
done
# Our own apps from their GitHub releases: Surf (db-surf) and Raven
for a in "surf db-surf" "raven raven"; do
  n=${a%% *}; bin=${a#* }
  $bin >/tmp/$n.log 2>&1 &
  sleep 15
  if pgrep -x $bin >/dev/null; then say "APP $n running"; else say "APP $n NOT RUNNING: $(tail -5 /tmp/$n.log | tr '\n' ';')"; fi
  say "SHOT $n"; sleep 4
  pkill -x $bin; sleep 2
done
say "VERSIONS: $(dpkg-query -W -f '${Package} ${Version}, ' dotos dotos-desktop dot-base db-surf raven dotnet-sdk-10.0 2>&1)"
say "NAME: $(lsb_release -ds 2>&1) | $(hostname) | $(head -1 /etc/issue)"
say "FASTFETCH: $(fastfetch --pipe 2>&1 | head -6 | tr '\n' '|')"
# The built-in Dotos apps
mkdir -p ~/Pictures; cp /usr/share/wallpapers/Dotos/contents/images/*.png ~/Pictures/orbit.png 2>/dev/null
for a in "files" "terminal" "settings" "code /usr/lib/dotos/dotapp.py" "photos $HOME/Pictures/orbit.png" "shot" "store" "writer" "sheets" "slides" "pdf"; do
  n=${a%% *}
  dotos-$a >/tmp/$n.log 2>&1 &
  pid=$!   # by its own id: this script itself runs in a Dotos terminal
  sleep 8
  if kill -0 $pid 2>/dev/null; then say "APP $n running"; else say "APP $n NOT RUNNING: $(tail -5 /tmp/$n.log | tr '\n' ';')"; fi
  say "SHOT $n"; sleep 4
  say "LOG $n: $(grep -iE 'error|warn|cannot|unavailable|is not|binding loop' /tmp/$n.log | head -8 | cut -c1-250 | tr '\n' '|')"
  kill $pid 2>/dev/null; sleep 2
done
say "PLASMA LOG AFTER: $(journalctl --user -b -q --no-pager 2>/dev/null | grep -iE 'org.dotos|org/dotos|qml' | grep -iE 'error|warn|cannot|not' | tail -25 | cut -c1-300 | tr '\n' '|')"
say "JOURNAL: $(journalctl -b -p err --no-pager -q | tail -25 | tr '\n' '|')"
say "END"
