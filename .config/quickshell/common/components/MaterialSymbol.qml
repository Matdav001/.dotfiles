import QtQuick
import ".."
import "MaterialGlyphs.js" as MaterialGlyphs

Item {
    id: root

    property string icon: ""
    property int iconSize: 20
    property real fill: 0.0      // 0.0 (outlined) to 1.0 (filled)
    property int weight: 400     // 100..700
    property color color: Theme.color.onSurface

    readonly property string text: MaterialGlyphs.lookup(root.icon, root.fill >= 0.5)

    implicitWidth: Math.ceil(glyphText.implicitWidth)
    implicitHeight: root.iconSize

    Behavior on color {
        ColorAnim { speed: "short" }
    }

    Text {
        id: glyphText
        width: parent.width
        height: parent.height
        // JetBrainsMono Nerd Font Propo glyphs sit slightly above the em-box center;
        // nudge downward proportionally so icons align optically with Adwaita Sans text.
        y: root.iconSize * 0.04
        text: root.text
        color: root.color
        font.family: Theme.typography.familyIcon
        font.pixelSize: root.iconSize
        font.weight: root.weight >= 600 ? Font.Bold : (root.weight >= 500 ? Font.Medium : Font.Normal)

        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        renderType: Text.QtRendering
    }
}
