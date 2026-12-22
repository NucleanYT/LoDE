import QtQuick
import QtQuick.Dialogs

FileDialog {
    title: "Choose a wallpaper"
    nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp)"]
    onAccepted: { Desk.prefs.wallpaper = decodeURIComponent(selectedFile.toString().replace("file://", "")); Desk.save() }
}
