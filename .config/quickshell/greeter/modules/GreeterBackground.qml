import QtQuick
import Quickshell
import "../common"

Rectangle {
    id: root

    readonly property string wallpaperPath: Quickshell.env("QUICKSHELL_GREETER_WALLPAPER")
        || ConfigService.greeterWallpaper
        || ""

    readonly property string resolvedWallpaperUrl: {
        const p = root.wallpaperPath.trim();
        if (p === "")
            return "";
        if (p.startsWith("file://") || p.startsWith("qrc:/") || p.startsWith("http://") || p.startsWith("https://"))
            return p;
        let full = p;
        if (p.startsWith("~/")) {
            const home = Quickshell.env("HOME");
            if (!home)
                return "";
            full = home + p.substring(1);
        }
        return "file://" + encodeURI(full).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    anchors.fill: parent
    color: Theme.color.surfaceContainerLowest
    clip: true

    // Optional custom wallpaper image
    Image {
        id: wpImage
        anchors.fill: parent
        source: root.resolvedWallpaperUrl
        sourceSize: Qt.size(Math.max(1, Math.round(root.width)), Math.max(1, Math.round(root.height)))
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        visible: wpImage.status === Image.Ready
        opacity: 0.45
    }

    readonly property real _orbBase: Math.min(width, height)

    // Expressive Ambient M3 Primary Orb (top-left floating glow)
    Rectangle {
        width: root._orbBase * 0.72
        height: width
        radius: width / 2
        x: -width * 0.22
        y: -height * 0.28
        color: Theme.withAlpha(Theme.color.primaryContainer, 0.28)
    }

    // Expressive Ambient M3 Tertiary Orb (bottom-right floating glow)
    Rectangle {
        width: root._orbBase * 0.64
        height: width
        radius: width / 2
        x: parent.width - width * 0.72
        y: parent.height - height * 0.68
        color: Theme.withAlpha(Theme.color.tertiaryContainer, 0.22)
    }

    // Subtle M3 Scrim vignette
    Rectangle {
        anchors.fill: parent
        color: Theme.withAlpha(Theme.color.scrim, wpImage.visible ? 0.35 : 0.15)
    }
}
