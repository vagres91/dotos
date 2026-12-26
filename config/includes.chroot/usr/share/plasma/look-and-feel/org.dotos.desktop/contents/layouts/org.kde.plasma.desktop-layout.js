// First login: the Dotos wallpaper and one floating panel at the bottom.
var all = desktops();
for (var i = 0; i < all.length; i++) {
    all[i].wallpaperPlugin = "org.kde.image";
    all[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    all[i].writeConfig("Image", "file:///usr/share/wallpapers/Dotos/");
}

var panel = new Panel;
panel.location = "bottom";
panel.height = 52;
panel.floating = true;

var menu = panel.addWidget("org.kde.plasma.kickoff");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", "dotos");
menu.currentConfigGroup = ["Shortcuts"];
menu.writeConfig("global", "Alt+F1");

var tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", ["edu", "music", "tv", "media", "star", "link", "iptv", "pdev", "store"].map(function (a) {
    return "applications:dotbase-" + a + ".desktop";
}).concat(["applications:org.kde.dolphin.desktop", "applications:firefox-esr.desktop"]));

panel.addWidget("org.kde.plasma.marginsseparator");
panel.addWidget("org.kde.plasma.systemtray");
panel.addWidget("org.kde.plasma.digitalclock");
