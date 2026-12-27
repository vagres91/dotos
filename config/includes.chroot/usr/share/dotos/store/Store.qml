// DotBase Store: the app store of Dotos, drawn and laid out like the Store in the web preview (desktop-preview/store.js).
// DotBase apps come from GitHub, other apps from Flathub and the Snap Store, fonts and system updates from Debian.
import QtQuick
import QtQuick.Window
import org.dotos.kit
import "Catalog.js" as C

Window {
    id: app
    width: 1080
    height: 720
    minimumWidth: 620
    minimumHeight: 420
    visible: true
    color: Pal.night
    title: "DotBase Store"

    readonly property color c: "#e2449a"
    readonly property color on: "#ffffff"
    readonly property var top_: [["Home", "home"], ["DotBase apps", "layers"], ["Installed", "check"], ["Updates", "refresh"], ["Settings", "settings"], ["About", "info"]]

    // ---- state ----
    property string at: "Home"
    property string sub: ""
    property string open: ""          // the category whose groups are shown in the side
    property var cur: null            // the app whose page is open
    property string from: ""          // the source picked on that page
    property string q: ""
    property var have: ({})           // name -> source it is installed from
    property var old: ({})            // name -> source with an update
    property var busy: ({})           // name -> percent (-1 working)
    property var own: []              // DotBase apps from the registry
    property var found: []            // more apps from a Flathub search
    property int sysUpdates: 0
    property string dotosNow: ""      // Dotos version on this computer
    property string dotosNew: ""      // newer Dotos version on GitHub
    property bool checking: false
    property var off: (Sys.conf("Store", "off", "") || "").split(",").filter(s => s)
    property string first: Sys.conf("Store", "first", "Flatpak")
    property int tick: 0              // bump to draw again

    function src(x) { return x.from.filter(s => off.indexOf(s) < 0); }
    function shown() { return C.CAT.filter(x => src(x).length || have[x.n]); }
    function pickSrc(x) { const s = src(x); return s.indexOf(first) >= 0 ? first : (s[0] || x.from[0]); }
    function byN(n) { return own.find(x => x.n === n) || C.CAT.find(x => x.n === n) || found.find(x => x.n === n) || (n === C.SYS.n ? C.SYS : n === C.DOTOS.n ? C.DOTOS : null); }
    function count(o) { return Object.keys(o).length; }
    function set(obj, k, v) { const o = Object.assign({}, app[obj]); if (v === undefined) delete o[k]; else o[k] = v; app[obj] = o; }

    // ---- what is installed, and what has updates ----
    function readInstalled() {
        const r = Sys.installed(), h = {};
        C.CAT.concat(found).forEach(x => {
            if (x.fp && r.flatpak.indexOf(x.fp) >= 0) h[x.n] = "Flatpak";
            else if (x.sn && r.snap.indexOf(x.sn) >= 0) h[x.n] = "Snap";
            else if (x.deb && r.deb[x.deb.split(" ")[0]]) h[x.n] = "Debian";
        });
        own.forEach(x => { x.installed = !!(x.pkg && r.deb[x.pkg]) || (x.launch.length && Sys.exists("/usr/bin/" + x.launch[0])); x.ver = x.pkg ? (r.deb[x.pkg] || "") : ""; });
        have = h;
        tick++;
    }
    function checkUpdates() { checking = true; Sys.updates("updates"); }
    function readUpdates(out) {
        const o = {}, L = out.split("\n");
        let part = "";
        L.forEach(l => {
            l = l.trim();
            if (["DOTOS", "FLATPAK", "SNAP", "DEBIAN", "END"].indexOf(l) >= 0) { part = l; return; }
            if (!l) return;
            if (part === "FLATPAK") C.CAT.concat(found).forEach(x => { if (x.fp === l && have[x.n]) o[x.n] = "Flatpak"; });
            if (part === "SNAP") C.CAT.forEach(x => { if (x.sn === l && have[x.n]) o[x.n] = "Snap"; });
            if (part === "DEBIAN") sysUpdates = Number(l) || 0;
            if (part === "DOTOS") { try { const u = JSON.parse(l); dotosNow = u.current || ""; if (u.newer) { dotosNew = u.latest; o[C.DOTOS.n] = "Dotos"; } } catch (e) {} }
        });
        if (sysUpdates > 0) o[C.SYS.n] = "Debian";
        own.forEach(x => { if (x.installed && x.ver && x.version && Sys.newer(x.version, x.ver.replace(/-.*$/, ""))) o[x.n] = "DotBase"; });
        old = o;
        checking = false;
    }
    function readRegistry(text) {
        let d = null;
        try { d = JSON.parse(text); } catch (e) { d = null; }
        const L = [];
        if (d && d.apps) d.apps.forEach(a => {
            const lin = a.platforms && a.platforms.linux;
            if (!lin) return;
            const look = C.OWN[a.id] || ["#9a9fb0", "layers"];
            L.push({ n: a.name, d: a.description || "", cat: "DotBase", k: look[0], i: look[1], from: ["DotBase"], id: a.id,
                     repo: lin.repo || "", pattern: lin.asset_pattern || "", pkg: lin.package || "", launch: lin.launch || [], version: a.version || "", installed: false, ver: "" });
        });
        if (!L.length) // offline: the apps Dotos ships
            [["dotbase", "DotBase", "All of DotBase in one app"], ["music", "DotBase Music", "Your local music library"], ["edu", "DotBase Edu", "Courses, notes and flashcards"],
             ["tv", "DotBase TV", "Live TV and shows"], ["media", "DotBase Media", "Films and series"], ["star", "DotBase Star", "The night sky"],
             ["link", "DotBase Link", "Your links in one place"], ["iptv", "DotBase IPTV", "IPTV lists"], ["pdev", "Pdev", "Edit documents, sheets and PDFs"]].forEach(a => {
                const look = C.OWN[a[0]];
                L.push({ n: a[1], d: a[2], cat: "DotBase", k: look[0], i: look[1], from: ["DotBase"], id: a[0], repo: "vagres91/dotbase-store", pattern: "DotBase_*_amd64.deb",
                         pkg: "dot-base", launch: a[0] === "dotbase" ? ["dotbase"] : ["dotbase", "--app", a[0]], version: "", installed: false, ver: "" });
            });
        own = L;
        readInstalled();
        checkUpdates();
    }

    // ---- install, remove, update ----
    function work(x, how) {
        if (busy[x.n] !== undefined) return;
        const f = how === "install" ? (cur === x && from ? from : pickSrc(x)) : (have[x.n] || old[x.n] || pickSrc(x));
        set("busy", x.n, -1);
        jobs[x.n] = { how: how, f: f };
        if (x.dotos) Sys.apt(x.n, "", "dotos");
        else if (x.system) Sys.apt(x.n, "", "system");
        else if (f === "DotBase") Sys.dotbase(x.n, x.repo, x.pattern);
        else if (f === "Flatpak") Sys.installFlatpak(x.n, x.fp, how, "");
        else if (f === "Snap") Sys.snap(x.n, x.sn, how);
        else if (f === "Debian") Sys.apt(x.n, x.deb, how);
        else if (f === "KDE Store") { set("busy", x.n, undefined); Sys.web("https://store.kde.org/search?search=" + encodeURIComponent(x.kde)); }
    }
    property var jobs: ({})
    function launch(x) { if (x.launch && x.launch.length) Sys.start(x.launch); }
    Connections {
        target: Sys
        function onProgress(tag, p) { if (tag !== "search" && tag !== "updates" && (app.busy[tag] !== undefined || p === -1)) app.set("busy", tag, p); }
        function onFinished(tag, ok, out) {
            if (tag === "updates") { app.readUpdates(out); return; }
            if (tag === "search") { app.readSearch(out); return; }
            const j = app.jobs[tag] || {};
            app.set("busy", tag, undefined);
            if (ok) {
                if (j.how === "update" || (j.f === "DotBase" && app.old[tag])) app.set("old", tag, undefined);
                toast.show(tag + (j.how === "remove" ? " is removed" : j.how === "update" ? " is up to date" : " is installed") + (j.how === "install" ? " · From " + j.f : ""));
            } else {
                toast.show(out && out.length < 90 ? out : "Couldn’t finish. Check the internet connection and try again.");
            }
            app.readInstalled();
        }
        function onFetched(tag, text) {
            if (tag === "registry") app.readRegistry(text);
        }
    }

    // ---- searching Flathub too ----
    Timer { id: searchLater; interval: 450; onTriggered: if (app.q.length >= 3 && app.off.indexOf("Flatpak") < 0) Sys.flatpakSearch("search", app.q) }
    function readSearch(text) {
        // flatpak search: application id, name, description, one app per line, split by tabs
        const known = C.CAT.map(x => x.fp), seen = {};
        const hits = text.split("\n").map(l => l.split("\t")).filter(f => f.length >= 2 && f[0].indexOf(".") > 0 && !seen[f[0]] && (seen[f[0]] = true))
            .map(f => ({ app_id: f[0].trim(), name: (f[1] || "").trim(), summary: (f[2] || "").trim() }));
        found = hits.filter(h => known.indexOf(h.app_id) < 0).slice(0, 18).map(h => {
            const n = h.name || h.app_id;
            let s = 0; for (let i = 0; i < n.length; i++) s = (s * 31 + n.charCodeAt(i)) % 360;
            return { n: n, d: h.summary || "", cat: "Flathub", sub: "", k: Qt.hsla(s / 360, 0.45, 0.5, 1).toString(), i: "inbox", fp: h.app_id, sn: "", deb: "", kde: "", from: ["Flatpak"] };
        });
        readInstalled();
    }
    onQChanged: { found = []; searchLater.restart(); cur = null; }

    function to(n, s) { at = n; sub = s || ""; cur = null; find.text = ""; view.contentY = 0; }
    function saveSources() { Sys.setConf("Store", "off", off.join(",")); }

    Component.onCompleted: {
        Sys.registry("registry");
        readRegistry("");        // show the shipped apps until GitHub answers
        const a = Sys.args.filter(x => !x.startsWith("-"))[0];
        if (a) { const hit = top_.find(t => t[0].toLowerCase() === a.toLowerCase()); if (hit) at = hit[0]; }
    }
    Shortcut { sequence: "Ctrl+F"; onActivated: find.focus_() }
    Shortcut { sequences: ["Escape"]; onActivated: { if (find.text) find.text = ""; else app.cur = null; } }

    // ---- top: name and search (.top) ----
    Item {
        id: topBar
        width: parent.width
        height: 61
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam }
        Row {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Rectangle { width: 34; height: 34; radius: 17; color: Pal.tint(app.c, 0.17)
                Ico { anchors.centerIn: parent; name: "bag"; size: 17; color: app.c } }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: "DOT"; font.family: Pal.font; font.pixelSize: 18; font.weight: Font.Bold; color: Pal.ink }
                Text { text: "BASE"; font.family: Pal.font; font.pixelSize: 18; font.weight: Font.Bold; color: app.c }
                Text { text: "Store"; leftPadding: 6; anchors.baseline: parent.children[0].baseline; font.family: Pal.font; font.pixelSize: 13; color: app.c }
            }
        }
        Find {
            id: find
            x: app.width > 760 ? 214 : 190
            width: Math.min(400, parent.width - x - 16)
            anchors.verticalCenter: parent.verticalCenter
            c: app.c
            placeholder: "Search every app"
            onTextChanged: app.q = text.trim()
            onEscaped: text = ""
        }
    }

    // ---- side: the tabs of KDE's Discover (.side.shop) ----
    Item {
        id: side
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        width: app.width > 760 ? 214 : 190
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Pal.seam }
        Flickable {
            id: sideFlick
            anchors.fill: parent
            anchors.rightMargin: 1
            contentHeight: sideCol.height + 28
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: sideCol
                x: 10; y: 14
                width: parent.width - 20
                spacing: 3
                Repeater {
                    model: app.top_
                    delegate: SideBtn {
                        required property var modelData
                        label: modelData[0]; icon: modelData[1]
                        on: app.at === modelData[0] && !app.sub && !app.q && !app.cur
                        badge: modelData[0] === "Updates" && app.count(app.old) ? String(app.count(app.old)) : ""
                        onClicked: app.to(modelData[0])
                    }
                }
                Item { width: 1; height: 5 }
                Rectangle { width: parent.width; height: 1; color: Pal.seam2 }
                Item { width: 1; height: 4 }
                SideBtn { label: "All applications"; icon: "gridview"; on: app.at === label && !app.q && !app.cur; onClicked: app.to(label) }
                Repeater {
                    model: C.CATS
                    delegate: Column {
                        id: catCol
                        required property var modelData
                        readonly property var groups: { const G = []; C.CAT.forEach(x => { if (x.cat === modelData[0] && x.sub && G.indexOf(x.sub) < 0) G.push(x.sub); }); return G; }
                        width: sideCol.width
                        spacing: 3
                        SideBtn {
                            label: catCol.modelData[0]; icon: catCol.modelData[1]
                            on: app.at === label && !app.sub && !app.q && !app.cur
                            arrow: catCol.groups.length > 0
                            down: app.open === label
                            onClicked: { app.open = app.open === label && app.at === label && !app.sub ? "" : label; app.to(label); }
                        }
                        Repeater {
                            model: app.open === catCol.modelData[0] ? catCol.groups : []
                            delegate: SideBtn {
                                required property var modelData
                                label: modelData; icon: ""; small: true
                                on: app.sub === modelData && !app.q && !app.cur
                                onClicked: app.to(catCol.modelData[0], modelData)
                            }
                        }
                    }
                }
            }
        }
        Bar { flick: sideFlick }
    }

    // ---- the page (.view) ----
    Item {
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        anchors.left: side.right
        anchors.right: parent.right
        clip: true
        Image {
            width: 420; height: 260
            source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="420" height="260"><defs><radialGradient id="g" cx="0" cy="0" r="1" gradientTransform="scale(420 260)" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#e2449a" stop-opacity="0.14"/><stop offset="1" stop-color="#e2449a" stop-opacity="0"/></radialGradient></defs><rect width="420" height="260" fill="url(#g)"/></svg>')
        }
        Flickable {
            id: view
            anchors.fill: parent
            contentHeight: page.height + 48
            boundsBehavior: Flickable.StopAtBounds
            Loader {
                id: page
                x: 24; y: 24
                width: view.width - 48
                sourceComponent: app.q ? pSearch : app.cur ? pApp
                    : ({ "Home": pHome, "DotBase apps": pOwn, "Installed": pInstalled, "Updates": pUpdates, "Settings": pSettings, "About": pAbout })[app.at] || pCat
            }
        }
        Bar { flick: view }
    }
    Toast { id: toast }

    // ---- pages ----
    Component {
        id: pHome
        Column {
            spacing: 0
            readonly property var items: { app.tick; return app.shown(); }
            H3 { text: "Most popular"; topPadding: 0 }
            Cards { list: parent.items.filter(x => C.POPULAR.indexOf(x.n) >= 0) }
            H3 { text: "Editor’s choice" }
            Cards { list: parent.items.filter(x => C.CHOICE.indexOf(x.n) >= 0) }
        }
    }
    Component {
        id: pOwn
        Column {
            spacing: 0
            Head { t: "DotBase apps"; s: "Your own apps, already on Dotos" }
            Item { width: 1; height: 18 }
            Rows { list: app.own; caption: x => x.d }
        }
    }
    Component {
        id: pInstalled
        Column {
            readonly property var items: { app.tick; return Object.keys(app.have).map(app.byN).filter(x => x).concat(app.own.filter(x => x.installed)); }
            Head { t: "Installed"; s: parent.items.length + " apps" }
            Item { width: 1; height: 18 }
            Rows { list: parent.items; caption: x => x.id ? "DotBase" : app.have[x.n] }
        }
    }
    Component {
        id: pUpdates
        Column {
            readonly property int n: app.count(app.old)
            Head {
                t: "Updates"
                s: app.checking ? "Looking for updates…" : parent.n ? parent.n + " ready to install" : "Everything is up to date"
                btnText: parent.n ? "Update all" : "Check again"
                rightIcon: "refresh"; rightMain: parent.n > 0
                onRightClicked: { if (parent.n) Object.keys(app.old).forEach(k => app.work(app.byN(k), "update")); else app.checkUpdates(); }
            }
            Repeater {
                model: C.UPD
                delegate: Column {
                    id: ug
                    required property var modelData
                    readonly property var grp: Object.keys(app.old).filter(k => app.old[k] === modelData[0]).map(app.byN).filter(x => x)
                    width: parent.width
                    visible: grp.length > 0
                    Row {
                        spacing: 8
                        H3 { text: ug.modelData[1] }
                        Text { anchors.baseline: parent.children[0].baseline; text: ug.modelData[2]; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                    }
                    Rows { list: ug.grp; caption: x => x.dotos ? app.dotosNow + " → " + app.dotosNew + " · " + x.d : x.system ? app.sysUpdates + " packages · " + x.d : x.d; update: true }
                }
            }
        }
    }
    Component {
        id: pSettings
        Column {
            Head { t: "Settings"; s: "Where Store gets its apps" }
            H3 { text: "Sources" }
            Column {
                width: parent.width
                spacing: 8
                Repeater {
                    model: Object.keys(C.SRC)
                    delegate: Item {
                        id: sr
                        required property string modelData
                        width: parent.width
                        height: 62
                        Rectangle { anchors.fill: parent; radius: 13; color: Pal.hull; border.color: Pal.seam2 }
                        Rectangle { id: bd; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 11; color: Pal.seam2
                            Ico { anchors.centerIn: parent; name: C.SRC_ICON[sr.modelData]; size: 19; color: Pal.ink } }
                        Column {
                            anchors.left: bd.right; anchors.leftMargin: 13; anchors.verticalCenter: parent.verticalCenter
                            Text { text: sr.modelData; font.family: Pal.font; font.pixelSize: 15; font.weight: Font.DemiBold; color: Pal.ink }
                            Text { text: C.SRC[sr.modelData]; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                        }
                        Text { visible: sr.modelData === "DotBase"; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                            text: "Always on"; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                        Toggle {
                            visible: sr.modelData !== "DotBase"
                            anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                            c: app.c
                            checked: app.off.indexOf(sr.modelData) < 0
                            onToggled: (v) => { app.off = v ? app.off.filter(s => s !== sr.modelData) : app.off.concat([sr.modelData]); app.saveSources(); }
                        }
                    }
                }
            }
            H3 { text: "When an app is in both, use" }
            Seg { options: [["Flatpak", "Flatpak"], ["Snap", "Snap"]]; value: app.first; onPicked: (v) => { app.first = v; Sys.setConf("Store", "first", v); } }
        }
    }
    Component {
        id: pAbout
        Column {
            Head { t: "DotBase Store"; s: "The app store of Dotos" }
            Item { width: 1; height: 18 }
            Rectangle {
                width: parent.width; height: about.implicitHeight + 32; radius: 16; color: Pal.hull; border.color: Pal.seam2
                Text { id: about; x: 16; y: 16; width: parent.width - 32; wrapMode: Text.WordWrap; font.family: Pal.font; font.pixelSize: 15; color: Pal.ink; lineHeight: 1.3
                    text: "Your DotBase apps, together with apps from Snap and Flatpak. Both are set up from the first start, so there is nothing to add." }
            }
        }
    }
    Component {
        id: pCat
        Column {
            readonly property var items: { app.tick; return app.at === "All applications" ? app.shown() : app.shown().filter(x => x.cat === app.at && (!app.sub || x.sub === app.sub)); }
            Head { t: app.sub || app.at; s: app.sub ? app.at : parent.items.length + (parent.items.length === 1 ? " app" : " apps") }
            Item { width: 1; height: 18 }
            Cards { list: parent.items }
        }
    }
    Component {
        id: pSearch
        Column {
            readonly property var items: { app.tick; const s = app.q.toLowerCase(); return app.own.concat(app.shown()).filter(x => (x.n + " " + x.d + " " + x.cat).toLowerCase().indexOf(s) >= 0).concat(app.found); }
            Head { t: "Search"; s: parent.items.length + (parent.items.length === 1 ? " app" : " apps") + " found" }
            Item { width: 1; height: 18 }
            Cards { list: parent.items; none: "No app matches that. Try another word." }
        }
    }
    Component {
        id: pApp
        Column {
            readonly property var it: app.cur
            readonly property var srcs: app.src(it)
            Component.onCompleted: if (srcs.indexOf(app.from) < 0) app.from = app.pickSrc(it)
            Pill { text: "Back"; icon: "left"; onClicked: app.cur = null }
            Item { width: 1; height: 20 }
            Item {
                width: parent.width
                height: 84
                Tile { id: bt; k: app.cur.k; i: app.cur.i; z_: 84 }
                Column {
                    anchors.left: bt.right; anchors.leftMargin: 20; anchors.right: act.left; anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    Text { width: parent.width; elide: Text.ElideRight; text: app.cur.n; font.family: Pal.font; font.pixelSize: 30; font.weight: Font.Bold; font.letterSpacing: -1; color: Pal.ink }
                    Text { width: parent.width; wrapMode: Text.WordWrap; text: app.cur.d; font.family: Pal.font; font.pixelSize: 16; color: Pal.haze }
                }
                Act { id: act; x_: app.cur; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
            }
            Item { width: 1; height: 20 }
            Text { visible: !!app.have[it.n]; text: "Installed from " + (app.have[it.n] || ""); font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
            H3 { visible: !app.have[it.n] && srcs.length > 1; text: "Get it from"; topPadding: 4 }
            Seg { visible: !app.have[it.n] && srcs.length > 1; options: srcs.map(y => [y, y]); value: app.from; onPicked: (v) => app.from = v }
            Text { visible: !app.have[it.n] && srcs.length === 1; text: "Comes from " + srcs[0]; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
            H3 { text: "More in " + it.cat }
            Cards { list: app.shown().filter(y => y.cat === app.cur.cat && y !== app.cur).slice(0, 4) }
        }
    }

    // ---- pieces ----
    component H3: Text { topPadding: 24; bottomPadding: 11; font.family: Pal.font; font.pixelSize: 17; font.weight: Font.Bold; color: Pal.ink }
    component Head: Item {
        id: hd
        property string t
        property string s
        property string btnText
        property string rightIcon
        property bool rightMain: false
        signal rightClicked()
        width: parent ? parent.width : 0
        height: hcol.implicitHeight
        Column {
            id: hcol
            width: parent.width - (rb.visible ? rb.width + 12 : 0)
            Text { text: hd.t; font.family: Pal.font; font.pixelSize: 30; font.weight: Font.Bold; font.letterSpacing: -1; color: Pal.ink }
            Text { text: hd.s; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
        }
        Pill { id: rb; visible: hd.btnText !== ""; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: hd.btnText; icon: hd.rightIcon; main: hd.rightMain; onClicked: hd.rightClicked() }
    }
    // .btn and .btn.main
    component Pill: Rectangle {
        id: pb
        property string text
        property string icon
        property bool main: false
        property bool enabled_: true
        signal clicked()
        implicitWidth: prow.implicitWidth + 30
        width: implicitWidth
        height: 38
        radius: 10
        opacity: enabled_ ? 1 : 0.7
        color: main ? (pm.containsMouse ? Qt.lighter(app.c, 1.1) : app.c) : (pm.containsMouse ? Pal.hull3 : Pal.hull2)
        border.color: main ? "transparent" : (pm.containsMouse ? Pal.seam3 : Pal.seam2)
        Row {
            id: prow
            anchors.centerIn: parent
            spacing: 8
            Ico { visible: pb.icon !== ""; name: pb.icon; size: 17; color: pb.main ? app.on : Pal.ink; anchors.verticalCenter: parent.verticalCenter }
            Text { text: pb.text; font.family: Pal.font; font.pixelSize: 14; font.weight: Font.DemiBold; color: pb.main ? app.on : Pal.ink; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; enabled: pb.enabled_; onClicked: pb.clicked() }
    }
    // .sic: the round-cornered app tile in its colour
    component Tile: Rectangle {
        id: tl
        property color k
        property string i
        property real z_: 54
        width: z_; height: z_
        radius: z_ * 0.26
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: tl.k }
            GradientStop { position: 1; color: Pal.mix(tl.k, "#0a0b0f", 0.62) }
        }
        Ico { anchors.centerIn: parent; name: parent.i; size: parent.z_ * 0.48; color: "#ffffff" }
    }
    // the button of an app: Open, Install, Remove, Update or how far it got
    component Act: Pill {
        property var x_
        property bool update: false
        readonly property var b: x_ ? app.busy[x_.n] : undefined
        readonly property bool soon: !!x_ && !!x_.id && !x_.installed && !x_.repo
        text: b !== undefined ? (b < 0 ? "…" : b + "%")
            : !x_ ? "" : update ? "Update"
            : x_.id ? (x_.installed ? "Open" : "Install")
            : app.have[x_.n] ? "Remove" : x_.kde ? "Get" : "Install"
        icon: b !== undefined ? "" : !x_ ? "" : update ? "refresh" : x_.id ? (x_.installed ? "" : "download") : app.have[x_.n] ? "trash" : "download"
        main: b === undefined && !!x_ && !update && !app.have[x_.n] && !(x_.id && x_.installed)
        enabled_: b === undefined
        onClicked: {
            if (!x_) return;
            if (update) app.work(x_, "update");
            else if (x_.id) { if (x_.installed) app.launch(x_); else app.work(x_, "install"); }
            else if (app.have[x_.n]) app.work(x_, "remove");
            else app.work(x_, "install");
        }
    }
    component Cards: Flow {
        id: cf
        property var list: []
        property string none: "No apps here. Turn a source back on in Settings."
        width: parent ? parent.width : 0
        spacing: 12
        readonly property int cols: Math.max(1, Math.floor((width + 12) / (240 + 12)))
        readonly property real cw: (width - (cols - 1) * 12) / cols
        Text { visible: cf.list.length === 0; width: cf.width; horizontalAlignment: Text.AlignHCenter; padding: 24; text: cf.none; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
        Repeater {
            model: cf.list
            delegate: Rectangle {
                id: card
                required property var modelData
                width: cf.cw
                height: 84
                radius: 15
                color: cm.containsMouse ? Pal.hull2 : Pal.hull
                border.color: cm.containsMouse ? Pal.tint(modelData.k, 0.6) : Pal.seam2
                Tile { id: ct; x: 15; anchors.verticalCenter: parent.verticalCenter; k: card.modelData.k; i: card.modelData.i }
                Column {
                    anchors.left: ct.right; anchors.leftMargin: 15; anchors.right: parent.right; anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text { width: parent.width; elide: Text.ElideRight; text: card.modelData.n; font.family: Pal.font; font.pixelSize: 16; font.weight: Font.Bold; color: Pal.ink }
                    Text { width: parent.width; elide: Text.ElideRight; text: card.modelData.d; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                    Text { width: parent.width; elide: Text.ElideRight; font.family: Pal.font; font.pixelSize: 13; color: Pal.ash
                        text: { app.tick; return card.modelData.id ? (card.modelData.installed ? "Installed" : "DotBase") : app.have[card.modelData.n] ? "Installed" : app.src(card.modelData).join(" or "); } }
                }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true
                    onClicked: { const x = card.modelData; if (x.id) { if (x.installed) app.launch(x); else { app.cur = x; app.from = "DotBase"; } } else { app.cur = x; app.from = ""; } view.contentY = 0; } }
            }
        }
    }
    component Rows: Column {
        id: rw
        property var list: []
        property var caption: x => x.d
        property bool update: false
        width: parent ? parent.width : 0
        spacing: 8
        Repeater {
            model: rw.list
            delegate: Rectangle {
                id: row
                required property var modelData
                width: rw.width
                height: 66
                radius: 13
                color: Pal.hull
                border.color: Pal.seam2
                Tile { id: rt; x: 14; anchors.verticalCenter: parent.verticalCenter; k: row.modelData.k; i: row.modelData.i; z_: 42 }
                Column {
                    anchors.left: rt.right; anchors.leftMargin: 13; anchors.right: ra.left; anchors.rightMargin: 13
                    anchors.verticalCenter: parent.verticalCenter
                    Text { width: parent.width; elide: Text.ElideRight; text: row.modelData.n; font.family: Pal.font; font.pixelSize: 15; font.weight: Font.Bold; color: Pal.ink }
                    Text { width: parent.width; elide: Text.ElideRight; text: { app.tick; return rw.caption(row.modelData) || ""; } font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                }
                Act { id: ra; x_: row.modelData; update: rw.update; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    // a button in the side (.side button), with the dot of the app colour when on
    component SideBtn: Rectangle {
        id: sb
        property string label
        property string icon
        property bool on: false
        property bool arrow: false
        property bool down: false
        property bool small: false
        property string badge
        signal clicked()
        width: parent ? parent.width : 0
        height: small ? 33 : 37
        radius: 10
        color: on ? Pal.tint(app.c, 0.13) : (sbm.containsMouse ? Pal.hull : "transparent")
        Ico { id: si; visible: sb.icon !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; name: sb.icon; size: 18; color: sb.on ? app.c : Pal.haze }
        Rectangle { visible: sb.small; x: 19; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 4; radius: 2; color: sb.on ? app.c : Pal.ash }
        Text {
            x: 39
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 40
            elide: Text.ElideRight
            text: sb.label
            font.family: Pal.font; font.pixelSize: 14; font.weight: sb.on ? Font.DemiBold : Font.Normal
            color: sb.on ? Pal.ink : Pal.haze
        }
        Rectangle {
            visible: sb.badge !== ""
            anchors.right: dotOn.visible ? dotOn.left : parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(22, bt.implicitWidth + 16); height: 20; radius: 10; color: app.c
            Text { id: bt; anchors.centerIn: parent; text: sb.badge; font.family: Pal.font; font.pixelSize: 13; font.weight: Font.Bold; color: app.on }
        }
        Ico { visible: sb.arrow; anchors.right: dotOn.visible ? dotOn.left : parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter
            name: "right"; size: 15; color: Pal.haze; rotation: sb.down ? 90 : 0; Behavior on rotation { NumberAnimation { duration: 150 } } }
        Rectangle { id: dotOn; visible: sb.on; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: app.c }
        MouseArea { id: sbm; anchors.fill: parent; hoverEnabled: true; onClicked: sb.clicked() }
    }
}
