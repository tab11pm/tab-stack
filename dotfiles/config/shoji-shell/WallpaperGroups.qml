pragma Singleton
import QtQuick

WallpaperGroupStore {
    fileName: "wallpaper-groups.json"
    catalogue: Wallpapers.imageItems
    allName: "Все изображения"
}
