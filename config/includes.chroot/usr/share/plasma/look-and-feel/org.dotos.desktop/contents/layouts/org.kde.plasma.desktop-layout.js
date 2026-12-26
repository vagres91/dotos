// First login: the moving Orbit wallpaper, a bar at the top and the dock on the left.
var all = desktops();
for (var i = 0; i < all.length; i++) {
    // The still picture, for when someone switches to KDE's own picture wallpaper.
    all[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    all[i].writeConfig("Image", "file:///usr/share/wallpapers/Dotos/");
    all[i].wallpaperPlugin = "org.dotos.wallpaper";
}

var bar = new Panel;
bar.location = "top";
bar.height = 34;
bar.floating = false;

var menu = bar.addWidget("org.kde.plasma.kickoff");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", "dotos");
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
bar.addWidget("org.kde.plasma.systemtray");
bar.addWidget("org.kde.plasma.digitalclock");

var dock = new Panel;
dock.location = "left";
dock.height = 64;
dock.floating = true;
dock.alignment = "center";
dock.lengthMode = "fit";

var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
// Firefox stands in for Surf until db-surf is ready.
tasks.writeConfig("launchers", ["firefox-esr", "dotbase-music", "dotbase-store", "org.kde.dolphin"].map(function (a) {
    return "applications:" + a + ".desktop";
}));
