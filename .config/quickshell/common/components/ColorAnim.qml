import QtQuick
import ".."

// Reusable Material 3 Color Transition bound to Theme.motion
ColorAnimation {
    id: root

    property string speed: "short" // "short" | "medium" | "long"

    duration: {
        switch (root.speed) {
        case "long":   return Theme.motion.durationLong;
        case "medium": return Theme.motion.durationMedium;
        case "short":
        default:       return Theme.motion.durationShort;
        }
    }
    easing.type: Easing.OutCubic
}
