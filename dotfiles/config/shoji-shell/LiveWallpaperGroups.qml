pragma Singleton
import QtQuick

WallpaperGroupStore {
    fileName: "live-wallpaper-groups.json"
    // Membership follows the Workshop folder: the preview file can change with an update.
    catalogue: LiveWallpapers.items.map(item => Object.assign({ fileUrl: "file://" + item.path, fileName: item.title }, item))
    allName: "Все анимированные"
}
