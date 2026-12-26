// First login, like the preview: the moving Orbit wallpaper, the glass top bar and the dock on the left.
var all = desktops();
for (var i = 0; i < all.length; i++) {
    all[i].wallpaperPlugin = "org.dotos.wallpaper";
    all[i].currentConfigGroup = ["Wallpaper", "org.dotos.wallpaper", "General"];
    all[i].writeConfig("Scene", "orbit");
    all[i].writeConfig("Moving", true);
}

// Top bar: logo, app name and menus | search (Core), wifi, sound, battery, clock
var bar = new Panel;
bar.location = "top";
bar.height = 34;
bar.floating = false;
bar.addWidget("org.dotos.topbar");
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
bar.addWidget("org.dotos.core");
var tray = bar.addWidget("org.kde.plasma.systemtray");
tray.currentConfigGroup = ["General"];
tray.writeConfig("shownItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume", "org.kde.plasma.battery"]);
tray.writeConfig("hiddenItems", ["org.kde.plasma.clipboard", "org.kde.plasma.devicenotifier", "org.kde.plasma.keyboardlayout",
    "org.kde.plasma.keyboardindicator", "org.kde.plasma.manage-inputmethod", "org.kde.plasma.mediacontroller",
    "org.kde.plasma.notifications", "org.kde.plasma.bluetooth", "org.kde.plasma.brightness", "org.kde.kscreen"]);
bar.addWidget("org.dotos.clock");

// Dock: the widget draws the glass itself, 10 px from the screen edge
var dock = new Panel;
dock.location = "left";
dock.height = 74;
dock.floating = false;
dock.alignment = "center";
// The panel spans the whole edge (it is see-through) and the dock centres itself in it,
// so the pins never fall outside a panel that guessed its length too short.
dock.lengthMode = "fill";
dock.addWidget("org.dotos.dock");
