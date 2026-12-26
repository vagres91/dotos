// Tells whether the active window has its own menu for the global menu.
// Kept in its own file: if KDE's private appmenu module is missing, only this part fails.
import QtQuick
import org.kde.plasma.private.appmenu as AppMenuPrivate

AppMenuPrivate.AppMenuModel {
    property bool available: menuAvailable && visible
}
