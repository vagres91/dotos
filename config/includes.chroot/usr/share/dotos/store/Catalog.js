.pragma library
// What the Store shows, the same as the web preview (desktop-preview/store.js), with where each app really comes from:
// fp = Flathub id, sn = Snap name, deb = system packages (apt), kde = an add-on search on store.kde.org.

var SRC = { DotBase: "Your own apps", Snap: "Apps from the Snap Store", Flatpak: "Apps from Flathub", System: "Fonts and system updates", "Add-ons": "Themes and widgets for the desktop" };
var SRC_ICON = { DotBase: "layers", Snap: "bag", Flatpak: "inbox", System: "disc", "Add-ons": "sparkles" };
var CATS = [["Accessibility", "person"], ["Development", "code"], ["Education", "landmark"], ["Games", "gamepad"], ["Graphics", "palette"], ["Internet", "globe"], ["Multimedia", "film"], ["Office", "fileText"], ["Science & Math", "flask"], ["System", "settings"], ["Utilities", "wrench"], ["Application Addons", "puzzle"], ["Fonts", "letter"], ["Desktop Add-ons", "sparkles"]];
var UPD = [["Dotos", "Dotos", "Desktop and built-in apps, from GitHub"], ["DotBase", "DotBase apps", "From GitHub"], ["Flatpak", "Flatpak apps", "From Flathub"], ["Snap", "Snap apps", "From the Snap Store"], ["System", "System", "Security fixes and system updates"]];
var POPULAR = ["VLC", "Steam", "GIMP", "Video Downloader", "Wine", "SuperTuxKart"];
var CHOICE = ["KolourPaint", "Kate", "Krita", "KPatience"];

function A(n, d, cat, sub, k, i, fp, sn, extra) {
    var from = [];
    if (fp) from.push("Flatpak");
    if (sn) from.push("Snap");
    var a = { n: n, d: d, cat: cat, sub: sub, k: k, i: i, fp: fp || "", sn: sn || "", deb: "", kde: "", from: from };
    for (var x in (extra || {})) a[x] = extra[x];
    if (a.deb) a.from = ["System"];
    if (a.kde) a.from = ["Add-ons"];
    return a;
}

var CAT = [
    A("VLC", "Plays almost any video or music file", "Multimedia", "Video players", "#e8811a", "play", "org.videolan.VLC", "vlc"),
    A("Steam", "Launcher for the Steam game store", "Games", "Launchers", "#3f7fb5", "gamepad", "com.valvesoftware.Steam", "steam"),
    A("GIMP", "High-end image creation and editing", "Graphics", "Photography", "#a08d74", "photos", "org.gimp.GIMP", "gimp"),
    A("Video Downloader", "Download web videos", "Internet", "Downloads", "#e5482f", "download", "com.github.unrud.VideoDownloader", "video-downloader"),
    A("Wine", "Run Windows applications on Linux", "Utilities", "", "#a3263d", "windows", "com.usebottles.bottles", ""),
    A("SuperTuxKart", "A 3D open-source kart racing game", "Games", "Racing", "#d8372f", "trophy", "net.supertuxkart.SuperTuxKart", "supertuxkart"),
    A("KolourPaint", "Paint program", "Graphics", "Drawing", "#c98a2b", "pencil", "org.kde.kolourpaint", "kolourpaint"),
    A("Kate", "Advanced text editor", "Development", "Editors", "#2f93d6", "code", "org.kde.kate", "kate"),
    A("Krita", "Digital painting, creative freedom", "Graphics", "Drawing", "#c63fa2", "palette", "org.kde.krita", "krita"),
    A("KPatience", "Solitaire card game", "Games", "Cards", "#2f9e62", "cards", "org.kde.kpat", "kpat"),
    A("Blender", "3D modeling and animation", "Graphics", "3D", "#ea7600", "layers", "org.blender.Blender", "blender"),
    A("Inkscape", "Vector drawing", "Graphics", "Drawing", "#6d7fa8", "pencil", "org.inkscape.Inkscape", "inkscape"),
    A("VS Code", "Code editor from Microsoft", "Development", "Editors", "#2b7cd3", "code", "com.visualstudio.code", "code"),
    A("Godot", "Make 2D and 3D games", "Development", "Game engines", "#478cbf", "gamepad", "org.godotengine.Godot", ""),
    A("Firefox", "Web browser from Mozilla", "Internet", "Web browsers", "#ff7139", "globe", "org.mozilla.firefox", "firefox"),
    A("Telegram", "Fast messages and calls", "Internet", "Chat", "#2ea6de", "messageSquare", "org.telegram.desktop", "telegram-desktop"),
    A("Discord", "Talk and hang out with friends", "Internet", "Chat", "#5865f2", "users", "com.discordapp.Discord", "discord"),
    A("Thunderbird", "Mail, calendar and contacts", "Internet", "Mail", "#2a7de1", "inbox", "org.mozilla.Thunderbird", "thunderbird"),
    A("Spotify", "Music streaming", "Multimedia", "Music players", "#1db954", "music", "com.spotify.Client", "spotify"),
    A("OBS Studio", "Record your screen and go live", "Multimedia", "Recording", "#6b7285", "video", "com.obsproject.Studio", "obs-studio"),
    A("Kdenlive", "Video editor", "Multimedia", "Editors", "#4d7fbd", "film", "org.kde.kdenlive", "kdenlive"),
    A("Audacity", "Sound recorder and editor", "Multimedia", "Editors", "#3750c9", "mic", "org.audacityteam.Audacity", "audacity"),
    A("LibreOffice", "Documents, sheets and slides", "Office", "", "#18a303", "fileText", "org.libreoffice.LibreOffice", "libreoffice"),
    A("Okular", "Read PDFs and e-books", "Office", "", "#3b88c3", "bookOpen", "org.kde.okular", "okular"),
    A("GCompris", "Learning games for children", "Education", "", "#e0a21b", "edu", "org.kde.gcompris", ""),
    A("Anki", "Flashcards you remember", "Education", "", "#4a90d9", "cards", "net.ankiweb.Anki", ""),
    A("Stellarium", "The night sky on your screen", "Science & Math", "Astronomy", "#5d67ee", "telescope", "org.stellarium.Stellarium", "stellarium-daily"),
    A("GeoGebra", "Geometry, algebra and graphs", "Science & Math", "Math", "#8a7fd6", "sigma", "org.geogebra.GeoGebra", ""),
    A("Kalzium", "Periodic table of elements", "Science & Math", "Chemistry", "#3aa889", "atom", "org.kde.kalzium", ""),
    A("Orca", "Reads the screen aloud", "Accessibility", "", "#4f86c6", "volume", "", "", { deb: "orca" }),
    A("KMag", "Magnifies part of the screen", "Accessibility", "", "#2f93d6", "zoomIn", "org.kde.kmag", ""),
    A("Flatseal", "Choose what Flatpak apps may do", "System", "", "#3f9c8f", "shield", "com.github.tchx84.Flatseal", ""),
    A("KCalc", "Scientific calculator", "Utilities", "", "#6b7285", "calc", "org.kde.kcalc", ""),
    A("Ark", "Open and make ZIP files", "Utilities", "", "#c98a2b", "inbox", "org.kde.ark", ""),
    A("OBS background removal", "Hide the room behind you", "Application Addons", "OBS Studio", "#6b7285", "video", "com.obsproject.Studio.Plugin.BackgroundRemoval", ""),
    A("G’MIC for GIMP", "Hundreds of image filters", "Application Addons", "GIMP", "#a08d74", "sparkles", "org.gimp.GIMP.Plugin.GMic", ""),
    A("Noto Fonts", "Letters for nearly every language", "Fonts", "", "#2f93d6", "letter", "", "", { deb: "fonts-noto" }),
    A("Fira Code", "Font for writing code", "Fonts", "", "#e2449a", "letter", "", "", { deb: "fonts-firacode" }),
    A("JetBrains Mono", "Clear font for long coding days", "Fonts", "", "#8b4af0", "letter", "", "", { deb: "fonts-jetbrains-mono" }),
    A("Papirus", "Colorful icon set", "Desktop Add-ons", "Icons", "#3fa7d6", "photos", "", "", { deb: "papirus-icon-theme" }),
    A("Bibata", "Rounded mouse cursors", "Desktop Add-ons", "Cursors", "#f2b01e", "pin", "", "", { kde: "Bibata" }),
    A("Panel Colorizer", "Color and shape your panels", "Desktop Add-ons", "Widgets", "#1fbf8f", "palette", "", "", { kde: "Panel Colorizer" })
];

var DOTOS = { n: "Dotos desktop", d: "Desktop, top bar, dock, Core and the built-in apps", k: "#4f7cff", i: "monitor", cat: "System", from: ["Dotos"], dotos: true };
var SYS = { n: "Dotos system", d: "Security fixes and system files", k: "#6b7285", i: "monitor", cat: "System", from: ["System"], system: true };

// the DotBase apps by registry id, with their colour and icon (like the dock)
var OWN = {
    dotbase: ["#9a9fb0", "layers"], edu: ["#2f93d6", "edu"], music: ["#ff5b37", "music"], tv: ["#8b4af0", "tv"], media: ["#19c0e6", "photos"],
    star: ["#5d67ee", "star"], link: ["#6a2ae0", "link"], iptv: ["#e5242f", "antenna"], pdev: ["#f2b01e", "fileText"], surf: ["#1fbf8f", "waves"], raven: ["#e86666", "bell"],
    "dbmusic-tv": ["#ff5b37", "music"], "dotkick-tv": ["#1fbf8f", "trophy"]
};
