import QtQuick
import ".."

// Reusable Material 3 Expressive Spatial Spring Animation
// Reads speed ("fast" | "default" | "slow"), enabled, and scheme ("expressive" | "standard")
// directly from Theme.motion so all spatial animations are controlled from Theme.qml.
SpringAnimation {
    id: root

    // Speed tier: "fast" | "default" | "slow"
    property string speed: "fast"

    readonly property QtObject _token: {
        switch (root.speed) {
        case "slow":    return Theme.motion.springSlowSpatial;
        case "default": return Theme.motion.springDefaultSpatial;
        case "fast":
        default:        return Theme.motion.springFastSpatial;
        }
    }

    spring: Theme.motion.enabled ? root._token.spring : 0
    velocity: Theme.motion.enabled ? 0 : 1e6
    damping: root._token.damping
    epsilon: root._token.epsilon
}
