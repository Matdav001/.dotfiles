import QtQuick
import ".."

// Reusable Material 3 Effects Spring Animation (critically damped, zero overshoot)
// Reads speed ("fast" | "default" | "slow") and enabled directly from Theme.motion.
SpringAnimation {
    id: root

    // Speed tier: "fast" | "default" | "slow"
    property string speed: "fast"

    readonly property QtObject _token: {
        switch (root.speed) {
        case "slow":    return Theme.motion.springSlowEffects;
        case "default": return Theme.motion.springDefaultEffects;
        case "fast":
        default:        return Theme.motion.springFastEffects;
        }
    }

    spring: Theme.motion.enabled ? root._token.spring : 0
    velocity: Theme.motion.enabled ? 0 : 1e6
    damping: root._token.damping
    epsilon: root._token.epsilon
}
