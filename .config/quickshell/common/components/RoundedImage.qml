import QtQuick
import QtQuick.Effects

// Image clipped cleanly to rounded corners via MultiEffect mask
Item {
    id: root

    property string source: ""
    property real radius: 0
    property int fillMode: Image.PreserveAspectCrop
    property size sourceSize: Qt.size(0, 0)
    readonly property int status: img.status

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        fillMode: root.fillMode
        asynchronous: true
        sourceSize: (root.sourceSize.width > 0 && root.sourceSize.height > 0)
            ? root.sourceSize
            : Qt.size(256, 256)
        visible: false
    }

    Rectangle {
        id: maskRect
        anchors.fill: parent
        radius: root.radius
        color: "#ffffff"
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: img
        visible: img.status === Image.Ready
        maskEnabled: true
        maskSource: maskRect
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
