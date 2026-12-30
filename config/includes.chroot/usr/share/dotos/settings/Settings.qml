// Settings: every section of KDE's System Settings, in the DotBase style of the preview (desktop-preview/settings.js).
import QtQuick
import QtQuick.Window
import org.dotos.ui
import org.dotos.kit

Window {
    id: app
    width: 1040
    height: 700
    minimumWidth: 560
    minimumHeight: 400
    visible: true
    color: Pal.night
    title: at + " — Settings"

    readonly property color c: "#9a9fb0"
    property string at: "Quick Settings"
    property int tick: 0                 // bump to read every value again
    property var nets: []
    property var bts: []

    // ---- where values live ----
    function conf(k, d) { return Sys.conf("Settings", k, d); }
    function put(k, v) { Sys.setConf("Settings", k, String(v)); }
    function kr(f, g, k, d) { return Sys.kread(f, g, k, d); }
    function kw(f, g, k, v) { Sys.kwrite(f, g, k, String(v)); }
    function app_(id) { return Apps.byId(id); }

    // a row: kind, title, caption, current value, what to do on change, extra
    function sw(t, s, get, set, extra) { return { kind: "sw", t: t, s: s || "", get: get, set: set, x: extra }; }
    function seg(t, s, opts, get, set) { return { kind: "seg", t: t, s: s || "", o: opts, get: get, set: set }; }
    function rng(t, s, get, set, min, max, unit) { return { kind: "rng", t: t, s: s || "", get: get, set: set, min: min === undefined ? 0 : min, max: max || 100, unit: unit === undefined ? "%" : unit }; }
    function pick(t, s, opts, get, set) { return { kind: "pick", t: t, s: s || "", o: opts, get: get, set: set }; }
    function info(i, t, s) { return { kind: "info", i: i, t: t, s: s || "" }; }
    function go(i, t, s, label, run) { return { kind: "go", i: i, t: t, s: s || "", label: label, run: run }; }
    function hd(t) { return { kind: "h", t: t }; }
    function stored(k, d) { return () => conf(k, String(d)); }
    function storedB(k, d) { return () => conf(k, String(d)) === "true"; }
    function store(k) { return (v) => put(k, v); }

    // rows used on several pages
    function themeRow() { return seg("Theme", "", [["dark", "Dark"], ["light", "Light"]], () => Sys.light ? "light" : "dark", (v) => Sys.setTheme(v)); }
    function moveRow() { return seg("Moving wallpaper", "Orbit and Light under the door move, Quiet stays still", [["on", "On"], ["off", "Off"]],
        () => Sys.conf("Look", "wallMoving", "true") === "true" ? "on" : "off", (v) => Sys.setWallpaper("Moving", v === "on" ? "true" : "false")); }
    function dockRow() { return seg("Dock", "", [["left", "Left"], ["bottom", "Bottom"]], () => Sys.conf("Look", "dock", "left"), (v) => Sys.setDock(v)); }
    function nightRow() { return sw("Night light", "Warmer colors, easier on the eyes", () => kr("kwinrc", "NightColor", "Active", "false") === "true",
        (v) => { kw("kwinrc", "NightColor", "Active", v); Sys.kwinReload(); }); }
    function warmRow() { return rng("Night light warmth", "Lower is warmer", () => Number(kr("kwinrc", "NightColor", "NightTemperature", "4500")),
        (v) => { kw("kwinrc", "NightColor", "NightTemperature", Math.round(v / 100) * 100); Sys.kwinReload(); }, 2500, 6500, "K"); }
    // keyboard layouts: [layout|variant, name]
    readonly property var layouts: [["tr|", "Turkish Q"], ["tr|f", "Turkish F"], ["us|", "English (US)"], ["gb|", "English (UK)"], ["us|intl", "English (US, international)"],
        ["de|", "German"], ["fr|", "French"], ["es|", "Spanish"], ["it|", "Italian"], ["pt|", "Portuguese"], ["nl|", "Dutch"], ["se|", "Swedish"],
        ["ru|", "Russian"], ["ua|", "Ukrainian"], ["az|", "Azerbaijani"], ["ara|", "Arabic"]]
    function kbList() { const l = kr("kxkbrc", "Layout", "LayoutList", "tr").split(","), v = kr("kxkbrc", "Layout", "VariantList", "").split(","); return l.map((x, i) => x + "|" + (v[i] || "")); }
    function kbSet(list) { list = list.filter(x => x && x !== "none|"); Sys.keyboard(list.map(x => x.split("|")[0]).join(","), list.map(x => x.split("|")[1] || "").join(",")); }
    readonly property var zones: ["Europe/Istanbul", "Europe/London", "Europe/Berlin", "Europe/Paris", "Europe/Amsterdam", "Europe/Madrid", "Europe/Rome", "Europe/Athens",
        "Europe/Moscow", "Asia/Baku", "Asia/Dubai", "Asia/Tehran", "Asia/Karachi", "Asia/Kolkata", "Asia/Shanghai", "Asia/Tokyo",
        "Australia/Sydney", "Africa/Cairo", "America/New_York", "America/Chicago", "America/Los_Angeles", "America/Sao_Paulo", "UTC"]
    function dndRow(s) { return sw("Do not disturb", s || "Hides notifications", storedB("dnd", false), (v) => { put("dnd", v); Sys.setConf("Quick", "dnd", v); }); }
    function textRow(t) { return seg(t, "Changes everything inside windows", [["9", "Small"], ["10", "Normal"], ["12", "Large"]],
        () => { const f = kr("kdeglobals", "General", "font", "DM Sans,10"); return String(Math.round(Number(f.split(",")[1]) || 10)); },
        (v) => ["font", "menuFont", "toolBarFont"].forEach(k => kw("kdeglobals", "General", k, "DM Sans," + v + ",-1,5,400,0,0,0,0,0,0,0,0,0,0,1"))); }
    function animRow(t) { return seg(t, "", [["on", "On"], ["off", "Off"]], () => kr("kdeglobals", "KDE", "AnimationDurationFactor", "1") === "0" ? "off" : "on",
        (v) => kw("kdeglobals", "KDE", "AnimationDurationFactor", v === "on" ? "1" : "0")); }
    function appRows(prefix, ids, d) { return ids.map(id => sw(app_(id).name, "", storedB(prefix + id, d), store(prefix + id), app_(id))); }
    function defApp(t, key, opts, mimes) { return seg(t, "", opts.map(o => [o[0], o[1]]), () => { const cur = Sys.defaultApp(mimes.split(";")[0]); const m = opts.find(o => o[0] === cur); return m ? m[0] : opts[0][0]; },
        (v) => Sys.setDefaultApp(v, mimes)); }

    readonly property var groups: [
        ["", "#9a9fb0", [
            ["Quick Settings", "sliders", () => [{ kind: "walls" }, hd("Desktop"), themeRow(), dockRow(), moveRow(), nightRow(), dndRow()]]]],
        ["Input & Output", "#2f93d6", [
            ["Mouse & Touchpad", "mouse", () => [hd("Mouse"),
                rng("Pointer speed", "", () => Math.round((Number(conf("ptr", "0")) + 1) * 50), (v) => { put("ptr", (v / 50 - 1).toFixed(2)); Sys.input("mouse", "pointerAcceleration", v / 50 - 1); }),
                sw("Left-handed", "Swaps the left and right button", storedB("left", false), (v) => { put("left", v); Sys.input("mouse", "leftHanded", v); Sys.input("touchpad", "leftHanded", v); }),
                rng("Scroll speed", "", () => Number(conf("whl", "40")), (v) => { put("whl", v); Sys.input("mouse", "scrollFactor", Math.max(0.1, v / 40)); }),
                seg("Acceleration", "Adaptive speeds up quick moves, Flat keeps one speed (for games)", [["adaptive", "Adaptive"], ["flat", "Flat"]], stored("macc", "adaptive"),
                    (v) => { put("macc", v); Sys.input("mouse", "pointerAccelerationProfileFlat", v === "flat"); Sys.input("mouse", "pointerAccelerationProfileAdaptive", v !== "flat"); }),
                sw("Natural scrolling", "The page moves with the wheel", storedB("mnat", false), (v) => { put("mnat", v); Sys.input("mouse", "naturalScroll", v); }),
                sw("Middle click with both buttons", "", storedB("mmid", false), (v) => { put("mmid", v); Sys.input("mouse", "middleEmulation", v); }),
                hd("Touchpad"),
                rng("Touchpad speed", "", () => Math.round((Number(conf("tptr", "0")) + 1) * 50), (v) => { put("tptr", (v / 50 - 1).toFixed(2)); Sys.input("touchpad", "pointerAcceleration", v / 50 - 1); }),
                sw("Tap to click", "", storedB("tap", true), (v) => { put("tap", v); Sys.input("touchpad", "tapToClick", v); }),
                sw("Tap and drag", "Tap twice and hold to move things", storedB("tdrag", true), (v) => { put("tdrag", v); Sys.input("touchpad", "tapAndDrag", v); }),
                sw("Natural scrolling", "The page follows your fingers", storedB("nat", true), (v) => { put("nat", v); Sys.input("touchpad", "naturalScroll", v); }),
                sw("Scroll with two fingers", "Off: scroll on the right edge", storedB("t2f", true), (v) => { put("t2f", v); Sys.input("touchpad", "scrollTwoFinger", v); Sys.input("touchpad", "scrollEdge", !v); }),
                seg("Right click", "", [["finger", "Two fingers"], ["area", "Bottom right corner"]], stored("tclk", "finger"),
                    (v) => { put("tclk", v); Sys.input("touchpad", "clickMethodClickfinger", v === "finger"); Sys.input("touchpad", "clickMethodAreas", v === "area"); }),
                sw("Turn off while typing", "", storedB("tdwt", true), (v) => { put("tdwt", v); Sys.input("touchpad", "disableWhileTyping", v); })]],
            ["Keyboard", "keyboard", () => [
                hd("Layouts"),
                pick("Layout", "", app.layouts, () => kbList()[0], (v) => { const l = kbList(); l[0] = v; kbSet(l); }),
                pick("Second layout", "Switch between the two with the keys below", [["none|", "None"]].concat(app.layouts), () => kbList()[1] || "none|",
                    (v) => { const l = kbList(); kbSet([l[0], v]); }),
                seg("Switch layouts with", "", [["grp:alt_shift_toggle", "Alt + Shift"], ["grp:win_space_toggle", "Super + Space"], ["grp:ctrl_shift_toggle", "Ctrl + Shift"]],
                    () => (kr("kxkbrc", "Layout", "Options", "grp:alt_shift_toggle").match(/grp:[a-z_]+/) || ["grp:alt_shift_toggle"])[0],
                    (v) => { kw("kxkbrc", "Layout", "ResetOldOptions", "true"); kw("kxkbrc", "Layout", "Options", v); kbSet(kbList()); }),
                seg("Caps Lock", "", [["", "Caps Lock"], ["ctrl:nocaps", "Ctrl"], ["caps:escape", "Escape"]],
                    () => { const o = kr("kxkbrc", "Layout", "Options", ""); return o.indexOf("ctrl:nocaps") >= 0 ? "ctrl:nocaps" : o.indexOf("caps:escape") >= 0 ? "caps:escape" : ""; },
                    (v) => { const o = kr("kxkbrc", "Layout", "Options", "grp:alt_shift_toggle").split(",").filter(x => x && x !== "ctrl:nocaps" && x !== "caps:escape");
                        if (v) o.push(v); kw("kxkbrc", "Layout", "ResetOldOptions", "true"); kw("kxkbrc", "Layout", "Options", o.join(",")); kbSet(kbList()); }),
                hd("Typing"),
                rng("Repeat delay", "How long to hold a key before it repeats", () => Number(kr("kcminputrc", "Keyboard", "RepeatDelay", "600")), (v) => kw("kcminputrc", "Keyboard", "RepeatDelay", Math.round(v)), 150, 1000, " ms"),
                rng("Repeat speed", "", () => Math.round(Number(kr("kcminputrc", "Keyboard", "RepeatRate", "25")) * 2), (v) => kw("kcminputrc", "Keyboard", "RepeatRate", Math.max(5, Math.round(v / 2)))),
                sw("Num Lock at start", "", () => kr("kcminputrc", "Keyboard", "NumLock", "0") === "0", (v) => kw("kcminputrc", "Keyboard", "NumLock", v ? 0 : 1)),
                hd("Shortcuts"), info("search", "Super", "Opens Core"), info("maximize", "Shift + blue button", "Fills the screen and hides the dock"),
                info("monitor", "Double-click the title bar", "Fills the screen"), info("windows", "Ctrl + Alt + Left / Right", "Changes the desktop")]],
            ["Multimedia", "play", () => [sw("Media keys", "Play, pause and skip from the keyboard", storedB("mkey", true), store("mkey")),
                sw("Player on the lock screen", "", () => kr("kscreenlockerrc", "Greeter/LnF/General", "showMediaControls", "true") === "true", (v) => kw("kscreenlockerrc", "Greeter/LnF/General", "showMediaControls", v))]],
            ["Game Controller", "gamepad", () => {
                const pads = Sys.gamepads();
                return (pads.length ? pads.map(n => info("gamepad", n, "Connected")) : [info("gamepad", "No controller found", "Connect one with a cable or Bluetooth")])
                    .concat([sw("Game mode", "Hides the top bar and mutes notifications. Ctrl + Alt + G also turns it on and off", () => Sys.conf("Quick", "game", "false") === "true", (v) => Sys.setConf("Quick", "game", v))]);
            }],
            ["Sound", "volume", () => {
                const outs = Sys.audioDevices("sinks"), ins = Sys.audioDevices("sources"), on = (L) => (L.find(d => d.on) || L[0] || {}).name || "";
                const L = [hd("Output")];
                if (outs.length > 1) L.push(pick("Play sound through", "", outs.map(d => [d.name, d.desc]), () => on(outs), (v) => Sys.setAudioDevice("sinks", v)));
                else L.push(info("volume", outs.length ? outs[0].desc : "No speakers found", outs.length ? "Plays the sound" : "Connect speakers or headphones"));
                L.push(rng("Volume", "", () => Sys.volume("SINK"), (v) => Sys.setVolume("SINK", v)),
                    sw("Mute", "", () => Sys.muted("SINK"), (v) => Sys.setMuted("SINK", v)),
                    go("volume", "Test the sound", "Plays a short sound", "Play", () => Sys.testSound()),
                    hd("Input"));
                if (ins.length > 1) L.push(pick("Microphone", "", ins.map(d => [d.name, d.desc]), () => on(ins), (v) => Sys.setAudioDevice("sources", v)));
                else L.push(info("mic", ins.length ? ins[0].desc : "No microphone found", ins.length ? "Hears you" : "Connect a microphone or headset"));
                L.push(rng("Microphone volume", "", () => Sys.volume("SOURCE"), (v) => Sys.setVolume("SOURCE", v)),
                    sw("Mute the microphone", "", () => Sys.muted("SOURCE"), (v) => Sys.setMuted("SOURCE", v)),
                    hd("System"), sw("Notification sounds", "", () => kr("plasmanotifyrc", "Notifications", "PlaySound", "true") !== "false", (v) => kw("plasmanotifyrc", "Notifications", "PlaySound", v)),
                    sw("Allow volume above 100%", "Up to 150%, for quiet speakers", () => kr("plasmaparc", "General", "RaiseMaximumVolume", "false") === "true", (v) => kw("plasmaparc", "General", "RaiseMaximumVolume", v)));
                return L;
            }],
            ["Display & Monitor", "monitor", () => {
                const b = Sys.brightness(), outs = Sys.outputs();
                const L = [];
                if (b >= 0) L.push(rng("Brightness", "", () => Sys.brightness(), (v) => Sys.setBrightness(v), 5));
                L.push(nightRow(), warmRow());
                if (!outs.length) L.push(hd("Screen"), info("monitor", "No screen found", "The screen settings could not be read"));
                outs.forEach(o => {
                    const many = outs.length > 1, x = (r) => r.replace("x", " × ");
                    L.push(hd(many ? "Screen " + o.name : "Screen"));
                    if (many) L.push(sw("Use this screen", "", () => o.on, (v) => Sys.screen(o.name, "on", v ? "true" : "false")));
                    if (!o.on) return;
                    if (many) L.push(sw("Main screen", "The top bar and dock go here", () => o.main, (v) => { if (v) Sys.screen(o.name, "main", ""); }));
                    const res = o.res.slice(0, 16);
                    if (o.size && res.indexOf(o.size) < 0) res.unshift(o.size);
                    L.push(pick("Resolution", o.best ? "Best for this screen: " + x(o.best) : "", res.map(r => [r, x(r) + (r === o.best ? "  (best)" : "")]), () => o.size, (v) => Sys.screen(o.name, "size", v)));
                    if (o.rates.length > 1) L.push(pick("Refresh rate", "Higher is smoother", o.rates.map(r => [String(r), r + " Hz"]), () => String(o.rate), (v) => Sys.screen(o.name, "rate", v)));
                    else L.push(info("monitor", "Refresh rate", o.rate + " Hz"));
                    L.push(pick("Scale", "Makes text and apps bigger", [["1", "100%"], ["1.25", "125%"], ["1.5", "150%"], ["1.75", "175%"], ["2", "200%"], ["2.5", "250%"], ["3", "300%"]],
                        () => String(o.scale), (v) => Sys.screen(o.name, "scale", v)));
                    L.push(seg("Orientation", "", [["normal", "Normal"], ["left", "Left"], ["right", "Right"], ["inverted", "Upside down"]], () => o.turn, (v) => Sys.screen(o.name, "turn", v)));
                });
                return L;
            }],
            ["Accessibility", "person", () => [textRow("Text and app size"), animRow("Animations"), hd("Tools"),
                sw("Screen reader", "Reads the screen aloud", () => kr("kaccessrc", "ScreenReader", "Enabled", "false") === "true", (v) => kw("kaccessrc", "ScreenReader", "Enabled", v)),
                sw("Sticky keys", "Press shortcut keys one at a time", () => kr("kaccessrc", "Keyboard", "StickyKeys", "false") === "true", (v) => kw("kaccessrc", "Keyboard", "StickyKeys", v)),
                sw("Magnifier", "Super and + zooms in", () => kr("kwinrc", "Plugins", "zoomEnabled", "false") === "true", (v) => { kw("kwinrc", "Plugins", "zoomEnabled", v); Sys.kwinReload(); })]]]],
        ["Connected Devices", "#19c0e6", [
            ["Bluetooth", "bluetooth", () => {
                const on = Sys.btOn();
                const L = [sw("Bluetooth", on ? "On" : "Off", () => Sys.btOn(), (v) => { Sys.setBt(v); app.refreshBt(); })];
                if (on) {
                    L.push(hd("Devices"));
                    if (!app.bts.length) L.push(info("bluetooth", "No devices yet", "Pair a device to see it here"));
                    app.bts.forEach(d => L.push(sw(d.name, d.paired ? (d.on ? "Connected" : "Paired") : "Not paired", () => d.on,
                        (v) => Sys.runLater("bt", ["bluetoothctl", v ? "connect" : "disconnect", d.mac]))));
                    L.push(go("refresh", "Look for devices", "Takes a few seconds", "Search", () => Sys.runLater("bt", ["bluetoothctl", "--timeout", "8", "scan", "on"])));
                }
                return L;
            }],
            ["Disks & Cameras", "disc", () => [
                seg("When you connect a disk", "", [["ask", "Ask"], ["open", "Open in Files"], ["no", "Do nothing"]], stored("usb", "ask"), store("usb")),
                seg("When you connect a camera", "", [["ask", "Ask"], ["media", "Open in Photos"], ["no", "Do nothing"]], stored("cam", "ask"), store("cam")),
                sw("Open known disks at login", "", storedB("mnt", false), store("mnt")),
                go("folder", "See disks", "Every disk and USB stick", "Open Files", () => Sys.start(["dotos-files", "/media"]))]],
            ["Printers", "printer", () => {
                const P = Sys.printers();
                return (P.length ? P.map(n => info("printer", n, "Ready")) : [info("printer", "No printers yet", "Printers on your network show up here")])
                    .concat([sw("Find network printers", "", storedB("prn", true), store("prn"))]);
            }]]],
        ["Networking", "#1fbf8f", [
            ["Wi-Fi & Internet", "wifi", () => {
                const on = Sys.wifiOn(), wired = Sys.wired();
                const L = [sw("Airplane mode", "Turns off Wi-Fi and Bluetooth", () => Sys.airplane(), (v) => { Sys.setAirplane(v); app.refreshNets(); })];
                if (wired) L.push(info("link", "Cable", "Connected to " + wired));
                L.push(sw("Wi-Fi", on ? "On" : "Off", () => Sys.wifiOn(), (v) => { Sys.setWifi(v); app.refreshNets(); }));
                if (on) {
                    L.push(hd("Networks"));
                    if (!app.nets.length) L.push(info("wifi", "Looking for networks", "Wait a moment"));
                    app.nets.forEach(n => L.push({ kind: "net", n: n }));
                }
                const devs = Sys.netDevices();
                if (devs.length) L.push(hd("Details"));
                devs.forEach(d => L.push(info(d.type === "wifi" ? "wifi" : "link", (d.type === "wifi" ? "Wi-Fi" : d.type === "ethernet" ? "Cable" : d.type) + " · " + d.dev,
                    d.state.replace(/ \(.*\)/, "") + (d.con ? " · " + d.con : "") + (d.ip ? " · " + d.ip : ""))));
                return L;
            }],
            ["Push Notifications", "antenna", () => [sw("Push notifications", "Lets apps wake up when a message comes", storedB("push", true), store("push"))]]]],
        ["Appearance & Style", "#e2449a", [
            ["Wallpaper", "photos", () => [{ kind: "walls" }, hd("Motion"), moveRow()]],
            ["Colors & Themes", "palette", () => [themeRow(), dockRow(), hd("App colors"), { kind: "dots" }]],
            ["Text & Fonts", "letter", () => [{ kind: "font" }, textRow("Size")]],
            ["Animations", "sparkles", () => [animRow("Windows and menus"), moveRow()]]]],
        ["Apps & Windows", "#f2b01e", [
            ["Default Applications", "star", () => [
                defApp("Web", "web", [["db-surf.desktop", "Surf"], ["firefox-esr.desktop", "Firefox"]], "x-scheme-handler/http;x-scheme-handler/https;text/html"),
                defApp("Pictures", "pic", [["dotos-photos.desktop", "Photos"], ["dotbase-media.desktop", "Media"]], "image/png;image/jpeg;image/webp;image/gif;image/bmp"),
                defApp("Documents", "doc", [["dotbase-pdev.desktop", "Pdev"], ["dotos-code.desktop", "Code"]], "application/pdf;application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
                defApp("Text and code", "txt", [["dotos-code.desktop", "Code"]], "text/plain;text/markdown;application/json"),
                defApp("Folders", "fil", [["dotos-files.desktop", "Files"]], "inode/directory"),
                defApp("Terminal", "trm", [["dotos-terminal.desktop", "Terminal"]], "x-scheme-handler/terminal")]],
            ["Notifications", "bell", () => [dndRow("Hides every notification"),
                go("bell", "Try it", "Shows a sample notification", "Show", () => Sys.start(["notify-send", "-a", "Settings", "-i", "dotos-settings", "Notifications work", "This is how they look on Dotos."])),
                hd("Apps that may notify")].concat(appRows("nt-", ["surf", "raven", "edu", "music", "tv", "media", "star", "link", "iptv", "pdev", "store"], true))],
            ["Window Management", "windowplus", () => [{ kind: "ctl" },
                sw("Snap to the edges", "Drag a window to a side to fill half, to a corner for a quarter, to the top to fill the screen",
                    () => kr("kwinrc", "Windows", "ElectricBorderTiling", "true") !== "false",
                    (v) => { kw("kwinrc", "Windows", "ElectricBorderTiling", v); kw("kwinrc", "Windows", "ElectricBorderMaximize", v); Sys.kwinReload(); }),
                seg("Alt + Tab", "", [["all", "All windows"], ["this", "This desktop"]], () => kr("kwinrc", "TabBox", "DesktopMode", "1") === "0" ? "all" : "this",
                    (v) => { kw("kwinrc", "TabBox", "DesktopMode", v === "all" ? 0 : 1); Sys.kwinReload(); }),
                seg("Virtual desktops", "Scroll over the logo in the top bar to change desktop", [["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"]],
                    () => kr("kwinrc", "Desktops", "Number", "4"), (v) => { kw("kwinrc", "Desktops", "Number", v); kw("kwinrc", "Desktops", "Rows", 1); Sys.kwinReload(); })]],
            ["Activities", "layers", () => [info("layers", "Default", "The activity you are using now"),
                sw("Remember open files for each activity", "", () => kr("kactivitymanagerdrc", "Plugins", "org.kde.ActivityManager.ResourceScoringEnabled", "true") === "true",
                    (v) => kw("kactivitymanagerdrc", "Plugins", "org.kde.ActivityManager.ResourceScoringEnabled", v))]]]],
        ["Workspace", "#8b4af0", [
            ["General Behavior", "settings", () => [
                seg("Open files with", "", [["2", "Double click"], ["1", "Single click"]], () => kr("kdeglobals", "KDE", "SingleClick", "false") === "true" ? "1" : "2",
                    (v) => { kw("kdeglobals", "KDE", "SingleClick", v === "1"); Sys.setConf("Files", "singleClick", v === "1"); }),
                sw("Tooltips", "Short help when you point at something", storedB("tips", true), store("tips")),
                sw("Middle click pastes", "", () => kr("kwinrc", "Wayland", "EnablePrimarySelection", "true") !== "false", (v) => { kw("kwinrc", "Wayland", "EnablePrimarySelection", v); Sys.kwinReload(); })]],
            ["Search", "search", () => [go("search", "Core", "Press Super anywhere", "Open Core", () => Sys.dbus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "activateLauncherMenu", [])),
                hd("Core looks in")].concat(["Apps", "Settings", "Files", "Store", "Music"].map(g => sw(g, "", storedB("core-" + g, true), store("core-" + g))))]]],
        ["Personalization", "#ff5b37", [
            ["Other Notifications", "bell", () => [sw("Battery is low", "", storedB("n-bat", true), store("n-bat")), sw("A device was connected", "", storedB("n-usb", true), store("n-usb")),
                sw("Wi-Fi connected or lost", "", storedB("n-net", false), store("n-net")), sw("Updates are ready", "", storedB("n-upd", true), store("n-upd"))]]]],
        ["Security & Privacy", "#e5242f", [
            ["Screen Locking", "lock", () => [go("lock", "Lock now", "Goes to the login screen", "Lock", () => Sys.power("lock")),
                seg("Lock by itself after", "", [["5", "5 min"], ["15", "15 min"], ["0", "Never"]],
                    () => kr("kscreenlockerrc", "Daemon", "Autolock", "true") === "false" ? "0" : kr("kscreenlockerrc", "Daemon", "Timeout", "5"),
                    (v) => { kw("kscreenlockerrc", "Daemon", "Autolock", v !== "0"); if (v !== "0") kw("kscreenlockerrc", "Daemon", "Timeout", v); }),
                sw("Lock after sleep", "", () => kr("kscreenlockerrc", "Daemon", "LockOnResume", "true") !== "false", (v) => kw("kscreenlockerrc", "Daemon", "LockOnResume", v))]],
            ["Application Permissions", "shield", () => [hd("Camera")].concat(appRows("p-cam-", ["surf", "media"], false), [hd("Microphone")], appRows("p-mic-", ["surf", "edu"], false),
                [hd("Location")], appRows("p-loc-", ["surf", "star"], false))],
            ["Password Wallet", "key", () => [sw("Save passwords in the wallet", "Kept on this computer, opened by your login", () => kr("kwalletrc", "Wallet", "Enabled", "true") !== "false", (v) => kw("kwalletrc", "Wallet", "Enabled", v)),
                sw("Close the wallet when the screen locks", "", () => kr("kwalletrc", "Wallet", "Close on Screensaver", "false") === "true", (v) => kw("kwalletrc", "Wallet", "Close on Screensaver", v))]],
            ["Recent Files", "clock", () => [sw("Remember recent files", "", storedB("rec", true), store("rec")),
                seg("Keep them for", "", [["1", "1 month"], ["3", "3 months"], ["0", "Forever"]], stored("rkp", "1"), store("rkp"))]]
            ]],
        ["Language & Time", "#5d67ee", [
            ["Region & Language", "globe", () => [
                seg("Language", "Applies after you log in again", [["en_US", "English"], ["tr_TR", "Türkçe"]], () => kr("plasma-localerc", "Translations", "LANGUAGE", "en_US").indexOf("tr") === 0 ? "tr_TR" : "en_US",
                    (v) => kw("plasma-localerc", "Translations", "LANGUAGE", v === "tr_TR" ? "tr" : "en_US")),
                seg("Formats", "Dates, numbers and money", [["en_US.UTF-8", "English"], ["tr_TR.UTF-8", "Türkiye"]], () => kr("plasma-localerc", "Formats", "LANG", "en_US.UTF-8"),
                    (v) => kw("plasma-localerc", "Formats", "LANG", v)),
                seg("Week starts on", "Changes the calendar in the top bar", [["1", "Monday"], ["0", "Sunday"]], () => Sys.conf("Clock", "weekStart", "1"), (v) => Sys.setConf("Clock", "weekStart", v))]],
            ["Spell Check", "book", () => [sw("Check spelling while typing", "", () => kr("KDE/Sonnet.conf", "General", "checkerEnabledByDefault", "true") !== "false", (v) => kw("KDE/Sonnet.conf", "General", "checkerEnabledByDefault", v)),
                sw("Find the language by itself", "", () => kr("KDE/Sonnet.conf", "General", "autodetectLanguage", "true") !== "false", (v) => kw("KDE/Sonnet.conf", "General", "autodetectLanguage", v))]],
            ["Date & Time", "clock", () => [{ kind: "time" },
                seg("Clock", "", [["on", "24 hours"], ["off", "12 hours"]], () => Sys.conf("Clock", "h24", "on"), (v) => Sys.setConf("Clock", "h24", v)),
                sw("Set the time from the internet", "", () => Sys.ntp(), (v) => Sys.setNtp(v)),
                pick("Time zone", "", (app.zones.indexOf(Sys.timezone()) < 0 && Sys.timezone() ? [Sys.timezone()] : []).concat(app.zones).map(z => [z, z.replace(/_/g, " ").replace("/", " / ")]),
                    () => Sys.timezone(), (v) => Sys.setTimezone(v))]],
            ["Day-Night Cycle", "contrast", () => [sw("Change the theme by itself", "Goes by the clock", () => Sys.conf("Look", "auto", "false") === "true", (v) => Sys.setConf("Look", "auto", v)),
                seg("Light starts at", "", [["6", "06:00"], ["7", "07:00"], ["8", "08:00"]], () => Sys.conf("Look", "lightAt", "7"), (v) => Sys.setConf("Look", "lightAt", v)),
                seg("Dark starts at", "", [["18", "18:00"], ["19", "19:00"], ["20", "20:00"], ["21", "21:00"]], () => Sys.conf("Look", "darkAt", "19"), (v) => Sys.setConf("Look", "darkAt", v)),
                themeRow(), nightRow()]]]],
        ["System", "#6a7bd0", [
            ["About this System", "info", () => { const a = Sys.about(); return [{ kind: "about" }, info("monitor", "System", a.os), info("layers", "Desktop", "Dotos Desktop " + (Sys.read("/usr/share/dotos/version").trim() || a.plasma)),
                info("cpu", "Processor", a.cpu + " (" + a.cores + " cores)"), info("sliders", "Memory", a.memory), info("tv", "Graphics", a.gpu),
                info("disc", "Disk", a.disk + ", " + a.free + " free"), info("terminal", "Kernel", a.kernel), info("bag", "Apps", "DotBase apps, Surf and Raven, plus Snap and Flatpak apps from Store")]; }],
            ["Driver Manager", "cpu", () => {
                const a = Sys.about(), nv = /nvidia/i.test(a.gpu), has = Sys.run(["sh", "-c", "dpkg-query -W -f '${Status}' nvidia-driver 2>/dev/null"]).indexOf("installed") >= 0;
                const L = [info("tv", "Graphics", a.gpu), info("cpu", "Wi-Fi, Bluetooth, sound and graphics firmware", "Comes with Dotos: Intel, AMD, NVIDIA, Realtek, MediaTek, Broadcom, Qualcomm and more")];
                if (nv) L.push(has ? info("check", "NVIDIA driver", "Installed")
                    : go("download", "NVIDIA driver", "The driver from NVIDIA, for games and full speed. Needs the internet; restart afterwards", "Install",
                        () => Sys.start(["dotos-terminal", "-e", "pkexec sh -c 'apt-get update && apt-get install -y linux-headers-amd64 nvidia-driver firmware-nvidia-graphics'; echo; echo 'Restart the computer to use it.'; read -p 'Press Enter to close' x"])));
                else L.push(info("check", "Drivers", "Everything this computer needs is already in Dotos"));
                return L;
            }],
            ["Power Management", "battery", () => {
                const L = [];
                if (Sys.powerProfile()) L.push(seg("Power mode", "", [["balanced", "Balanced"], ["power-saver", "Save power"], ["performance", "Fast"]], () => Sys.powerProfile(), (v) => Sys.setPowerProfile(v)));
                L.push(seg("Sleep after", "", [["900", "15 min"], ["1800", "30 min"], ["0", "Never"]],
                    () => kr("powerdevilrc", "AC/SuspendAndShutdown", "AutoSuspendAction", "1") === "0" ? "0" : kr("powerdevilrc", "AC/SuspendAndShutdown", "AutoSuspendIdleTimeoutSec", "900"),
                    (v) => { kw("powerdevilrc", "AC/SuspendAndShutdown", "AutoSuspendAction", v === "0" ? 0 : 1); if (v !== "0") kw("powerdevilrc", "AC/SuspendAndShutdown", "AutoSuspendIdleTimeoutSec", v); }));
                L.push(seg("Turn the screen off after", "", [["300", "5 min"], ["600", "10 min"], ["1800", "30 min"], ["0", "Never"]],
                    () => kr("powerdevilrc", "AC/Display", "TurnOffDisplayWhenIdle", "true") === "false" ? "0" : kr("powerdevilrc", "AC/Display", "TurnOffDisplayIdleTimeoutSec", "600"),
                    (v) => { kw("powerdevilrc", "AC/Display", "TurnOffDisplayWhenIdle", v !== "0"); if (v !== "0") kw("powerdevilrc", "AC/Display", "TurnOffDisplayIdleTimeoutSec", v); }));
                L.push(seg("Power button", "", [["16", "Ask"], ["1", "Sleep"], ["8", "Shut down"], ["0", "Nothing"]],
                    () => kr("powerdevilrc", "AC/SuspendAndShutdown", "PowerButtonAction", "16"),
                    (v) => ["AC", "Battery", "LowBattery"].forEach(g => kw("powerdevilrc", g + "/SuspendAndShutdown", "PowerButtonAction", v))));
                if (Sys.hasBattery()) {
                    L.push(seg("When the lid closes", "", [["1", "Sleep"], ["32", "Lock"], ["0", "Do nothing"]], () => kr("powerdevilrc", "Battery/SuspendAndShutdown", "LidAction", "1"),
                        (v) => ["AC", "Battery", "LowBattery"].forEach(g => kw("powerdevilrc", g + "/SuspendAndShutdown", "LidAction", v))));
                    L.push(sw("Battery percentage in the top bar", "", () => Sys.conf("Quick", "percent", "false") === "true", (v) => Sys.setConf("Quick", "percent", v)));
                }
                return L;
            }],
            ["Software Update", "refresh", () => [info("monitor", "Dotos " + (Sys.read("/usr/share/dotos/version").trim() || "0.1"), "Dotos, its built-in apps, DotBase, Surf and Raven update by themselves every day"),
                go("download", "Update Dotos now", "Gets the newest Dotos, DotBase, Surf and Raven", "Update",
                () => Sys.start(["dotos-terminal", "-e", "pkexec /usr/lib/dotos/dotos-update apply; echo; read -p 'Press Enter to close' x"])),
                go("refresh", "Updates", "Our apps come from GitHub, other apps from Flathub and Snap, system fixes from Dotos", "Open Store",
                () => Sys.start(["gio", "launch", "/usr/local/share/applications/dotbase-store.desktop"])),
                sw("Update apps by themselves", "", storedB("aup", false), store("aup")),
                seg("Look for updates", "", [["d", "Every day"], ["w", "Every week"]], stored("chk", "d"), store("chk"))]],
            ["Users", "users", () => [{ kind: "user" },
                go("key", "Password", "Change the password you log in with", "Change", () => Sys.start(["dotos-terminal", "-e", "passwd; echo; read -p 'Press Enter to close' x"])),
                go("person", "Add a user", "Each user gets their own files and look", "Add", () => Sys.start(["dotos-terminal", "-e", "read -p 'Name for the new user: ' n && sudo adduser \"$n\"; read -p 'Press Enter to close' x"]))]],
            ["Autostart", "power", () => [hd("Open these when you log in")].concat(["music", "surf", "raven", "edu", "star"].map(id => sw(app_(id).name, "", () => Sys.autostart(app_(id).desktop),
                (v) => Sys.setAutostart(app_(id).desktop, v), app_(id))).concat([sw("Files", "", () => Sys.autostart("dotos-files"), (v) => Sys.setAutostart("dotos-files", v), app_("files"))]))],
            ["Session", "rotate", () => [seg("After a restart", "", [["emptySession", "Start clean"], ["restorePreviousLogout", "Open the last windows"]],
                () => kr("ksmserverrc", "General", "loginMode", "emptySession"), (v) => kw("ksmserverrc", "General", "loginMode", v)),
                sw("Ask before shutting down", "", () => kr("ksmserverrc", "General", "confirmLogout", "true") !== "false", (v) => kw("ksmserverrc", "General", "confirmLogout", v)),
                hd("Now"), go("user", "Log out", "", "Log out", () => Sys.power("logout")), go("rotate", "Restart", "Goes to the boot menu", "Restart", () => Sys.power("restart")),
                go("power", "Shut down", "", "Shut down", () => Sys.power("off"))]],
            ["Backups", "cloud", () => [go("cloud", "Timeshift", "Saves the system so you can go back to an earlier day", "Open", () => Sys.start(["timeshift-launcher"])),
                sw("Back up my files", "Connect a second disk first", storedB("bak", false), store("bak")),
                seg("How often", "", [["d", "Every day"], ["w", "Every week"]], stored("bkw", "w"), store("bkw"))]]]]
    ]

    readonly property var pages: {
        const L = [];
        groups.forEach(g => g[2].forEach(p => L.push({ n: p[0], i: p[1], rows: p[2], g: g[0], c: g[1] })));
        return L;
    }
    readonly property var page: pages.find(p => p.n === at) || pages[0]
    property var rows: []
    function load() { rows = (pages.find(p => p.n === at) || pages[0]).rows(); }
    onAtChanged: { load(); view.contentY = 0; if (at === "Wi-Fi & Internet") refreshNets(); if (at === "Bluetooth") refreshBt(); }
    onTickChanged: load()
    Connections { target: Sys
        function onThemeChanged() { app.load(); }
        function onDone(tag, out) {
            if (tag === "nets") { app.nets = Sys.networks(); if (app.at === "Wi-Fi & Internet") app.load(); }
            if (tag === "bt") { app.refreshBt(); }
            if (tag === "join") { app.toast(out.indexOf("successfully") >= 0 ? "Connected" : "Couldn’t connect. Check the password."); app.refreshNets(); }
        }
    }
    function refreshNets() { Sys.runLater("nets", ["nmcli", "dev", "wifi", "rescan"]); }
    function refreshBt() { bts = Sys.btDevices(); if (at === "Bluetooth") load(); }
    function toast(s) { toastBox.show(s); }
    Component.onCompleted: {
        const a = Sys.args.filter(x => !x.startsWith("-")).join(" ");
        const hit = pages.find(p => p.n.toLowerCase() === a.toLowerCase() || p.n.toLowerCase().indexOf(a.toLowerCase()) === 0);
        if (a && hit) at = hit.n; else load();
    }

    // search: pages whose name, group or rows match
    property string q: ""
    readonly property var hits: {
        const s = q.trim().toLowerCase();
        if (!s) return pages;
        return pages.filter(p => [p.n, p.g].some(t => t.toLowerCase().indexOf(s) >= 0) || (p.n !== "Wi-Fi & Internet" && p.n !== "Bluetooth" && p.n !== "About this System" && p.n !== "Display & Monitor" && p.n !== "Driver Manager" && p.n !== "Power Management"
            && p.rows().some(r => (r.t || "").toLowerCase().indexOf(s) >= 0 || (r.s || "").toLowerCase().indexOf(s) >= 0)));
    }

    // ---- top: name and search ----
    Rectangle {
        id: top
        width: parent.width
        height: 61
        color: "transparent"
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam }
        Row {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Rectangle { width: 34; height: 34; radius: 17; color: Pal.tint(Pal.ink, 0.12)
                Ico { anchors.centerIn: parent; name: "settings"; size: 17; color: Pal.ink } }
            Text { text: "Settings"; font.family: Pal.font; font.pixelSize: 18; font.weight: Font.Bold; color: Pal.ink; anchors.verticalCenter: parent.verticalCenter }
        }
        Find {
            id: find
            x: app.width > 700 ? 214 : 160
            width: Math.min(400, parent.width - x - 16)
            anchors.verticalCenter: parent.verticalCenter
            placeholder: "Search settings"
            onTextChanged: app.q = text
            onAccepted: if (app.hits.length) app.at = app.hits[0].n
            onEscaped: text = ""
        }
    }
    Shortcut { sequence: "Ctrl+F"; onActivated: find.focus_() }

    // ---- side: groups and pages ----
    Item {
        id: side
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        width: app.width > 700 ? 214 : 60
        readonly property bool narrow: width < 100
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Pal.seam }
        Flickable {
            id: sideFlick
            anchors.fill: parent
            anchors.rightMargin: 1
            contentHeight: sideCol.height + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: sideCol
                x: 8; y: 8
                width: parent.width - 16
                Repeater {
                    model: app.groups
                    delegate: Column {
                        id: grp
                        required property var modelData
                        readonly property var list: modelData[2].filter(p => app.hits.some(h => h.n === p[0]))
                        width: sideCol.width
                        visible: list.length > 0
                        Text { visible: grp.modelData[0] !== "" && !side.narrow; text: grp.modelData[0]; leftPadding: 12; topPadding: 14; bottomPadding: 5
                            font.family: Pal.font; font.pixelSize: 13; font.weight: Font.DemiBold; color: Pal.ash }
                        Item { visible: side.narrow && grp.modelData[0] !== ""; width: 1; height: 10 }
                        Repeater {
                            model: grp.list
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool on: app.at === modelData[0]
                                width: grp.width
                                height: 38
                                radius: 10
                                color: on ? Pal.seam2 : (sm.containsMouse ? Pal.seam : "transparent")
                                Rectangle {
                                    id: dot
                                    x: side.narrow ? (parent.width - 28) / 2 : 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 28; height: 28; radius: 14
                                    color: parent.on ? grp.modelData[1] : Pal.tint(grp.modelData[1], 0.17)
                                    Ico { anchors.centerIn: parent; name: modelData[1]; size: 15; color: parent.parent.on ? "#ffffff" : grp.modelData[1] }
                                }
                                Text { visible: !side.narrow; anchors.left: dot.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                    text: modelData[0]; elide: Text.ElideRight; font.family: Pal.font; font.pixelSize: 14; color: parent.on ? Pal.ink : Pal.haze }
                                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: app.at = modelData[0] }
                            }
                        }
                    }
                }
            }
        }
        Bar { flick: sideFlick }
    }

    // ---- the page ----
    Item {
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        anchors.left: side.right
        anchors.right: parent.right
        clip: true
        // the soft glow of the group colour in the corner, like .view in the preview
        Image {
            anchors.left: parent.left; anchors.top: parent.top
            width: 420; height: 260
            source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="420" height="260"><defs><radialGradient id="g" cx="0" cy="0" r="1" gradientTransform="scale(420 260)" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="' + app.page.c + '" stop-opacity="0.16"/><stop offset="1" stop-color="' + app.page.c + '" stop-opacity="0"/></radialGradient></defs><rect width="420" height="260" fill="url(#g)"/></svg>')
        }
        Flickable {
            id: view
            anchors.fill: parent
            contentHeight: body.height + 48
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: body
                x: 24; y: 24
                width: Math.min(760, view.width - 48)
                spacing: 8
                Text { text: app.page.n; font.family: Pal.font; font.pixelSize: 30; font.weight: Font.Bold; font.letterSpacing: -1; color: Pal.ink }
                Text { visible: app.page.g !== ""; text: app.page.g; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                Item { width: 1; height: 12 }
                Repeater {
                    model: app.rows
                    delegate: Loader {
                        required property var modelData
                        width: body.width
                        sourceComponent: ({ sw: rowSw, seg: rowSeg, pick: rowPick, rng: rowRng, info: rowInfo, go: rowGo, h: rowH, walls: rowWalls, dots: rowDots, font: rowFont,
                                            ctl: rowCtl, time: rowTime, about: rowAbout, user: rowUser, net: rowNet })[modelData.kind] || null
                        property var r: modelData
                    }
                }
            }
        }
        Bar { flick: view }
    }

    // ---- row looks ----
    component Card: Rectangle {
        width: parent ? parent.width : 0
        radius: 13
        color: Pal.hull
        border.color: Pal.seam2
    }
    component Caption: Column {
        property string t
        property string s
        spacing: 1
        Text { width: parent.width; text: parent.t; wrapMode: Text.Wrap; font.family: Pal.font; font.pixelSize: 15; font.weight: Font.Bold; color: Pal.ink }
        Text { visible: parent.s !== ""; width: parent.width; text: parent.s; wrapMode: Text.Wrap; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
    }
    component Dot: Rectangle {
        property string icon
        property color c: app.page.c
        width: 36; height: 36; radius: 18
        color: Pal.tint(c, 0.17)
        Ico { anchors.centerIn: parent; name: parent.icon; size: 17; color: parent.c }
    }
    Component {
        id: rowH
        Text { property var r: parent.r; text: r.t; topPadding: 14; bottomPadding: 2; font.family: Pal.font; font.pixelSize: 17; font.weight: Font.Bold; color: Pal.ink }
    }
    Component {
        id: rowSw
        Card {
            property var r: parent.r
            height: Math.max(58, cap.height + 20)
            Dot { id: ad; visible: !!r.x; x: 14; anchors.verticalCenter: parent.verticalCenter; icon: r.x ? r.x.icon : ""; c: r.x ? r.x.c : app.page.c }
            Caption { id: cap; anchors.left: ad.visible ? ad.right : parent.left; anchors.leftMargin: 14; anchors.right: tg.left; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; t: r.t; s: r.s }
            Toggle { id: tg; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; c: Pal.ink
                checked: { app.tick; return !!r.get(); } onToggled: (v) => { r.set(v); refresh.restart(); } }
        }
    }
    Component {
        id: rowSeg
        Card {
            property var r: parent.r
            readonly property bool stack: width < sg.implicitWidth + 260
            height: stack ? cap.height + sg.height + 34 : Math.max(58, cap.height + 20)
            Caption { id: cap; x: 14; y: parent.stack ? 12 : (parent.height - height) / 2; width: parent.stack ? parent.width - 28 : parent.width - sg.width - 42; t: r.t; s: r.s }
            Seg { id: sg; x: parent.stack ? 14 : parent.width - width - 14; y: parent.stack ? cap.y + cap.height + 10 : (parent.height - height) / 2
                options: r.o; value: { app.tick; return String(r.get()); } onPicked: (v) => { r.set(v); refresh.restart(); } }
        }
    }
    Component {
        id: rowPick
        Card {
            property var r: parent.r
            readonly property string cur: { app.tick; return String(r.get()); }
            readonly property var hit: r.o.find(o => o[0] === cur)
            height: Math.max(58, cap.height + 20)
            Caption { id: cap; x: 14; width: parent.width - pb.width - 42; anchors.verticalCenter: parent.verticalCenter; t: r.t; s: r.s }
            TextBtn { id: pb; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                text: (hit ? hit[1] : cur) + "  ▾"
                onClicked: { const p = pb.mapToItem(null, 0, pb.height + 4);
                    pickMenu.openAt(r.o.map(o => ["", o[1], () => { r.set(o[0]); refresh.restart(); }, "", { on: o[0] === cur }]), p.x, p.y); } }
        }
    }
    Component {
        id: rowRng
        Card {
            property var r: parent.r
            height: Math.max(58, cap.height + 20)
            Caption { id: cap; x: 14; width: parent.width - rg.width - 42; anchors.verticalCenter: parent.verticalCenter; t: r.t; s: r.s }
            Range { id: rg; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; width: Math.min(280, parent.width * 0.45)
                from: r.min; to: r.max; unit: r.unit; c: Pal.ink; value: { app.tick; return Number(r.get()); } onMoved: (v) => r.set(v) }
        }
    }
    Component {
        id: rowInfo
        Card {
            property var r: parent.r
            height: Math.max(58, cap.height + 20)
            Dot { id: ad; x: 14; anchors.verticalCenter: parent.verticalCenter; icon: r.i }
            Caption { id: cap; anchors.left: ad.right; anchors.leftMargin: 14; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; t: r.t; s: r.s }
        }
    }
    Component {
        id: rowGo
        Card {
            property var r: parent.r
            height: Math.max(58, cap.height + 20)
            Dot { id: ad; x: 14; anchors.verticalCenter: parent.verticalCenter; icon: r.i }
            Caption { id: cap; anchors.left: ad.right; anchors.leftMargin: 14; anchors.right: b.left; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; t: r.t; s: r.s }
            TextBtn { id: b; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: r.label; onClicked: r.run() }
        }
    }
    Component {
        id: rowNet
        Card {
            property var r: parent.r
            id: nc
            property bool asking: false
            height: asking ? 112 : 58
            Behavior on height { NumberAnimation { duration: 160 } }
            Dot { id: ad; x: 14; y: 11; icon: "wifi"; c: r.n.on ? "#1fbf8f" : app.page.c }
            Caption { anchors.left: ad.right; anchors.leftMargin: 14; anchors.right: jb.left; anchors.rightMargin: 14; y: 29 - height / 2
                t: r.n.ssid; s: (r.n.on ? "Connected" : r.n.lock ? "Needs a password" : "Open") + " · " + r.n.signal + "%" }
            TextBtn { id: jb; anchors.right: parent.right; anchors.rightMargin: 14; y: 10; text: r.n.on ? "Disconnect" : "Connect"
                onClicked: {
                    if (r.n.on) Sys.runLater("join", ["nmcli", "con", "down", "id", r.n.ssid]);
                    else if (r.n.lock && !nc.asking) { nc.asking = true; pw.forceActiveFocus(); }
                    else if (!r.n.lock) Sys.runLater("join", ["nmcli", "dev", "wifi", "connect", r.n.ssid]);
                    else nc.join();
                } }
            function join() { Sys.runLater("join", ["nmcli", "dev", "wifi", "connect", r.n.ssid, "password", pw.text]); asking = false; app.toast("Connecting to " + r.n.ssid + "…"); }
            Find { id: pw; visible: nc.asking; x: 64; y: 62; width: parent.width - 78; height: 38; icon: "key"; placeholder: "Password for " + r.n.ssid
                input.echoMode: TextInput.Password; onAccepted: nc.join(); onEscaped: nc.asking = false }
        }
    }
    Component {
        id: rowWalls
        Grid {
            property var r: parent.r
            id: wg
            readonly property int n: Math.max(1, Math.floor((width + 12) / 182))
            columns: n
            spacing: 12
            readonly property real cw: (width - (n - 1) * 12) / n
            Repeater {
                model: [["orbit", "Orbit", "Dotos"], ["door", "Light under the door", "Dotos-door"], ["quiet", "Quiet", "Dotos-quiet"]]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool on: { app.tick; return Sys.conf("Look", "wallScene", "orbit") === modelData[0]; }
                    width: wg.cw
                    height: width * 9 / 16 + 38
                    radius: 14
                    color: Pal.hull
                    border.width: 2
                    border.color: on ? Pal.ink : Pal.seam2
                    clip: true
                    Image {
                        x: 2; y: 2
                        width: parent.width - 4; height: (parent.width - 4) * 9 / 16
                        source: Sys.wallpaperDir + "/" + modelData[2] + "/contents/images/3840x2160.png"
                        sourceSize: Qt.size(480, 270)
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                    }
                    Text { x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 9; text: modelData[1]; font.family: Pal.font; font.pixelSize: 14; font.weight: Font.Bold; color: Pal.ink }
                    MouseArea { anchors.fill: parent; onClicked: { Sys.setWallpaper("Scene", modelData[0]); app.tick++; } }
                }
            }
        }
    }
    Component {
        id: rowDots
        Card {
            property var r: parent.r
            height: dg.height + 32
            Grid {
                id: dg
                x: 16; y: 16
                width: parent.width - 32
                columns: Math.max(1, Math.floor(width / 80))
                rowSpacing: 14
                Repeater {
                    model: Apps.LIST.filter(a => !a.sys)
                    delegate: Column {
                        required property var modelData
                        width: dg.width / dg.columns
                        spacing: 6
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 34; height: 34; radius: 17; color: modelData.c }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
                    }
                }
            }
        }
    }
    Component {
        id: rowFont
        Card {
            property var r: parent.r
            height: 112
            Column { x: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Text { text: "Aa Ğğ Şş"; font.family: Pal.font; font.pixelSize: 44; font.weight: Font.Bold; font.letterSpacing: -1.5; color: Pal.ink }
                Text { text: "DM Sans, the font of every DotBase app"; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze } }
        }
    }
    Component {
        id: rowCtl
        Card {
            property var r: parent.r
            height: 104
            Row {
                anchors.centerIn: parent
                width: parent.width - 32
                Repeater {
                    model: [["#f5b22e", "Yellow", "Minimize"], ["#19a8bc", "Blue", "Fill the screen"], ["#ed5451", "Red", "Close"]]
                    delegate: Column {
                        required property var modelData
                        width: parent.width / 3
                        spacing: 2
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 26; height: 26; radius: 13; color: modelData[0] }
                        Item { width: 1; height: 6 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; font.family: Pal.font; font.pixelSize: 15; font.weight: Font.Bold; color: Pal.ink }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[2]; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
                    }
                }
            }
        }
    }
    Component {
        id: rowTime
        Card {
            property var r: parent.r
            height: 96
            Text { id: clockText; property var now: new Date(); x: 16; anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatTime(now, Sys.conf("Clock", "h24", "on") === "off" ? "h:mm:ss AP" : "HH:mm:ss")
                font.family: Pal.font; font.pixelSize: 52; font.weight: Font.Bold; font.letterSpacing: -2; color: Pal.ink
                Timer { interval: 1000; running: true; repeat: true; onTriggered: parent.now = new Date() } }
        }
    }
    Component {
        id: rowAbout
        Card {
            property var r: parent.r
            height: 104
            Rectangle { id: lg; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72; radius: 36; color: Pal.light ? "#1f1b13" : "#ffffff"
                Logo { anchors.centerIn: parent; size: 44; dark: !Pal.light } }
            Column { anchors.left: lg.right; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Text { text: "Dotos"; font.family: Pal.font; font.pixelSize: 24; font.weight: Font.Bold; color: Pal.ink }
                Text { text: "A small Linux desktop for the DotBase apps"; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze } }
        }
    }
    Component {
        id: rowUser
        Card {
            property var r: parent.r
            height: 104
            Rectangle { id: av; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72; radius: 36; color: Pal.tint("#5d67ee", 0.2)
                Text { anchors.centerIn: parent; text: Sys.user.charAt(0).toUpperCase(); font.family: Pal.font; font.pixelSize: 30; font.weight: Font.Bold; color: "#5d67ee" } }
            Column { anchors.left: av.right; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Text { text: Sys.user; font.family: Pal.font; font.pixelSize: 24; font.weight: Font.Bold; color: Pal.ink }
                Text { text: "Administrator"; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze } }
        }
    }
    // read the values again shortly after a change, so captions such as "On" / "Off" follow
    Timer { id: refresh; interval: 400; onTriggered: app.load() }
    Toast { id: toastBox }
    PopMenu { id: pickMenu }
}
