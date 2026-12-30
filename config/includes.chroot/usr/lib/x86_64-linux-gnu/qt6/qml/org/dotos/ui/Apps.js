.pragma library
// The apps Dotos knows by face: colour, icon, and how to start them.
// desktop: the .desktop file id, used to match windows and to start the app.
var LIST = [
    { id: "surf", name: "Surf", c: "#1fbf8f", on: "#04211a", icon: "waves", desktop: "db-surf" },
    { id: "edu", name: "Edu", c: "#2f93d6", on: "#ffffff", icon: "edu", desktop: "dotbase-edu" },
    { id: "music", name: "Music", c: "#ff5b37", on: "#ffffff", icon: "music", desktop: "dotbase-music" },
    { id: "tv", name: "TV", c: "#8b4af0", on: "#ffffff", icon: "tv", desktop: "dotbase-tv" },
    { id: "media", name: "Media", c: "#19c0e6", on: "#04222c", icon: "photos", desktop: "dotbase-media" },
    { id: "star", name: "Star", c: "#5d67ee", on: "#ffffff", icon: "star", desktop: "dotbase-star" },
    { id: "link", name: "Link", c: "#6a2ae0", on: "#ffffff", icon: "link", desktop: "dotbase-link" },
    { id: "iptv", name: "IPTV", c: "#e5242f", on: "#ffffff", icon: "antenna", desktop: "dotbase-iptv" },
    { id: "pdev", name: "Pdev", c: "#f2b01e", on: "#1d1400", icon: "fileText", desktop: "dotbase-pdev" },
    { id: "raven", name: "Raven", c: "#e86666", on: "#ffffff", icon: "bell", desktop: "dotos-raven" },
    { id: "store", name: "Store", c: "#e2449a", on: "#ffffff", icon: "bag", desktop: "dotbase-store" },
    { id: "files", name: "Files", c: "#ecedf2", on: "#0a0b0f", icon: "folder", desktop: "dotos-files", sys: true },
    { id: "term", name: "Terminal", c: "#ecedf2", on: "#0a0b0f", icon: "terminal", desktop: "dotos-terminal", sys: true },
    { id: "code", name: "Code", c: "#5d67ee", on: "#ffffff", icon: "code", desktop: "dotos-code", sys: true },
    { id: "writer", name: "Writer", c: "#2f93d6", on: "#ffffff", icon: "fileText", desktop: "dotos-writer", sys: true },
    { id: "sheets", name: "Sheets", c: "#1fbf8f", on: "#04211a", icon: "sheet", desktop: "dotos-sheets", sys: true },
    { id: "slides", name: "Slides", c: "#f28c28", on: "#ffffff", icon: "monitor", desktop: "dotos-slides", sys: true },
    { id: "pdf", name: "PDF", c: "#e5482f", on: "#ffffff", icon: "bookOpen", desktop: "dotos-pdf", sys: true },
    { id: "calendar", name: "Calendar", c: "#ecedf2", on: "#0a0b0f", icon: "calendar", desktop: "dotos-calendar", sys: true },
    { id: "settings", name: "Settings", c: "#ecedf2", on: "#0a0b0f", icon: "settings", desktop: "dotos-settings", sys: true },
    // only on the live system (USB / ISO): the installer
    { id: "install", name: "Install Dotos", c: "#ecedf2", on: "#0a0b0f", icon: "download", desktop: "dotos-install", sys: true, live: true }
];

function byId(id) {
    for (var i = 0; i < LIST.length; i++)
        if (LIST[i].id === id) return LIST[i];
    return null;
}

// Finds our app from a window's app id, a .desktop file name or url, or a name.
function find(key) {
    if (!key) return null;
    var k = String(key).toLowerCase().replace(/^.*\//, "").replace(/\.desktop$/, "");
    for (var i = 0; i < LIST.length; i++) {
        var a = LIST[i];
        if (k === a.desktop.toLowerCase() || k === a.id || k === a.name.toLowerCase()) return a;
    }
    if (k === "dolphin" || k === "org.kde.dolphin") return byId("files");
    if (k === "konsole" || k === "org.kde.konsole") return byId("term");
    if (k === "kate" || k === "org.kde.kate") return byId("code");
    if (k === "kcm_about-distro" || k.indexOf("systemsettings") === 0) return byId("settings");
    return null;
}

// The command that starts an app from its .desktop file
function command(a) {
    var dir = a.desktop.indexOf("dotbase-") === 0 || a.desktop.indexOf("dotos-") === 0 ? "/usr/local/share/applications/" : "/usr/share/applications/";
    return "gio launch " + dir + a.desktop + ".desktop";
}

function greeting() {
    var h = new Date().getHours();
    return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening";
}
