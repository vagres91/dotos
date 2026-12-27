#!/usr/bin/env python3
"""Boots the ISO in QEMU, takes pictures of the boot and the desktop, and opens every app.
Usage: vm.py ISO OUTDIR uefi|bios"""
import json, os, re, socket, subprocess, sys, time

iso, out, mode = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
sock, serial = f"/tmp/qmp-{mode}", f"{out}/serial.log"
cmd = ["qemu-system-x86_64", "-m", "6144", "-smp", "4", "-display", "none", "-device", "virtio-vga,xres=1920,yres=1080",
       "-cdrom", iso, "-qmp", f"unix:{sock},server,nowait", "-serial", f"file:{serial}", "-nic", "user",
       "-audiodev", "none,id=a", "-device", "intel-hda", "-device", "hda-duplex,audiodev=a", "-usb", "-device", "usb-tablet",
       "-drive", "file=/tmp/dotostest.iso,format=raw,if=virtio,readonly=on"]
cmd += ["-enable-kvm", "-cpu", "host"] if os.access("/dev/kvm", os.W_OK) else ["-cpu", "max"]
if mode == "uefi":
    subprocess.run(["cp", "/usr/share/OVMF/OVMF_VARS_4M.fd", "/tmp/vars.fd"], check=True)
    cmd += ["-machine", "q35", "-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd",
            "-drive", "if=pflash,format=raw,file=/tmp/vars.fd"]
vm = subprocess.Popen(cmd)
time.sleep(2)
s = socket.socket(socket.AF_UNIX); s.connect(sock); f = s.makefile("rw")
f.readline()
def q(ex, **a):
    f.write(json.dumps({"execute": ex, "arguments": a}) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
q("qmp_capabilities")
def shot(n): q("screendump", filename=os.path.abspath(f"{out}/{n}.png"), format="png")
def key(*k): q("send-key", keys=[{"type": "qcode", "data": x} for x in k]); time.sleep(0.05)
MAP = {" ": ["spc"], "/": ["slash"], ".": ["dot"], "-": ["minus"], ";": ["semicolon"], "\n": ["ret"]}
def typ(t):
    for c in t: key(*(MAP.get(c) or (["shift", c.lower()] if c.isupper() else [c])))
def click(x, y):  # x, y in screen pixels (1920 x 1080)
    q("input-send-event", events=[{"type": "abs", "data": {"axis": "x", "value": int(x * 32767 / 1920)}},
                                  {"type": "abs", "data": {"axis": "y", "value": int(y * 32767 / 1080)}}])
    time.sleep(0.3)
    for down in (True, False):
        q("input-send-event", events=[{"type": "btn", "data": {"down": down, "button": "left"}}]); time.sleep(0.1)
def log(): return open(serial, errors="replace").read() if os.path.exists(serial) else ""

for i in range(8): shot(f"boot-{i:02d}"); time.sleep(1)   # boot menu
key("ret")
for i in range(8, 34): shot(f"boot-{i:02d}"); time.sleep(1.5)
time.sleep(20); shot("login")
key("ret"); time.sleep(4); shot("login-enter")      # the live user has no password: Enter logs in
time.sleep(30); shot("desktop")
ok = True
if mode == "uefi":
    key("meta_l"); time.sleep(4); shot("core-open"); typ("music"); time.sleep(3); shot("core"); key("esc"); key("esc"); time.sleep(1)
    click(42, 450); time.sleep(3); shot("launcher"); key("esc"); time.sleep(1)   # the logo at the top of the dock
    click(24, 17); time.sleep(3); shot("logo-menu"); key("esc"); time.sleep(1)
    click(1880, 17); time.sleep(3); shot("calendar"); key("esc"); time.sleep(1)
    key("ctrl", "alt", "t"); time.sleep(8); shot("terminal")
    typ("sudo mount -L DOTOSTEST /mnt; bash /mnt/guest.sh\n")
    time.sleep(25)
    if "BEGIN" not in log():   # no terminal window: run it from a text console instead
        key("ctrl", "alt", "f3"); time.sleep(4); typ("dotos\n"); time.sleep(4); typ("\n"); time.sleep(3)
        typ("sudo mount -L DOTOSTEST /mnt; bash /mnt/fromtty.sh\n"); time.sleep(15)
    seen, end = set(), time.time() + 420
    while time.time() < end and "END" not in log().splitlines():
        for n in re.findall(r"^SHOT (\w+)", log(), re.M):
            if n not in seen: seen.add(n); shot(f"app-{n}")
        time.sleep(1)
    shot("final")
    text = log(); print(text)
    if "BEGIN Dotos" not in text: print("NOTE: the system name is not Dotos")
    ok = "BEGIN " in text and "END" in text.splitlines() and "NOT RUNNING" not in text and len(seen) >= 17
q("quit")
vm.wait(20)
sys.exit(0 if ok else 1)
