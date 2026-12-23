import QtQuick
import ".."

Item {
    id: root

    property string icon: ""
    property int iconSize: 20
    property real fill: 0.0      // 0.0 (outlined) to 1.0 (filled)
    property int weight: 400     // 100..700
    property int grade: 0        // -25..200
    property color color: Theme.color.onSurface

    readonly property string text: {
        const entry = root._glyphMap[root.icon];
        if (entry) {
            return root.fill >= 0.5 ? entry[1] : entry[0];
        }
        return root.icon;
    }

    implicitWidth: Math.ceil(glyphText.implicitWidth)
    implicitHeight: root.iconSize

    // Nerd Fonts v3 Material Design Icons (nf-md-*) & FontAwesome lookup table
    // Maps semantic Material icon names to [outlinedGlyph, filledGlyph] in JetBrainsMono Nerd Font Propo
    readonly property var _glyphMap: ({
        // Audio & Media
        "volume_up":              ["\udb81\udd7e", "\udb81\udd7e"], // nf-md-volume_high
        "volume_down":            ["\udb81\udd80", "\udb81\udd80"], // nf-md-volume_medium
        "volume_mute":            ["\udb81\udd7f", "\udb81\udd7f"], // nf-md-volume_low
        "volume_off":             ["\udb81\udd81", "\udb81\udd81"], // nf-md-volume_off
        "mic":                    ["\udb80\udf6c", "\udb80\udf6c"], // nf-md-microphone
        "mic_off":                ["\udb80\udf6d", "\udb80\udf6d"], // nf-md-microphone_off
        "music_note":             ["\udb80\udf87", "\udb80\udf87"], // nf-md-music_note
        "play_arrow":             ["\udb81\udc0a", "\udb81\udc0a"], // nf-md-play
        "pause":                  ["\udb80\udfe4", "\udb80\udfe4"], // nf-md-pause
        "skip_previous":          ["\udb81\udcae", "\udb81\udcae"], // nf-md-skip_previous
        "skip_next":              ["\udb81\udcad", "\udb81\udcad"], // nf-md-skip_next
        "replay_10":              ["\udb83\udd2a", "\udb83\udd2a"], // nf-md-rewind_10
        "forward_10":             ["\udb83\udd71", "\udb83\udd71"], // nf-md-fast_forward_10
        "headphones":             ["\udb80\udecb", "\udb80\udecb"], // nf-md-headphones

        // Brightness & Theme
        "brightness_low":         ["\udb80\udcdf", "\udb80\udcdf"], // nf-md-brightness_5
        "brightness_medium":      ["\udb80\udce0", "\udb80\udce0"], // nf-md-brightness_6
        "brightness_high":        ["\udb80\udce1", "\udb80\udce1"], // nf-md-brightness_7
        "dark_mode":              ["\udb81\udd94", "\udb81\udd94"], // nf-md-weather_night
        "light_mode":             ["\udb81\udd99", "\udb81\udd99"], // nf-md-weather_sunny

        // Network & Bluetooth
        "wifi":                   ["\udb81\udda9", "\udb81\udda9"], // nf-md-wifi
        "network_wifi":           ["\udb81\udda9", "\udb81\udda9"], // nf-md-wifi
        "network_wifi_3_bar":     ["\udb82\udd25", "\udb82\udd25"], // nf-md-wifi_strength_3
        "network_wifi_2_bar":     ["\udb82\udd22", "\udb82\udd22"], // nf-md-wifi_strength_2
        "network_wifi_1_bar":     ["\udb82\udd1f", "\udb82\udd1f"], // nf-md-wifi_strength_1
        "wifi_find":              ["\udb82\udd2b", "\udb82\udd2b"], // nf-md-wifi_strength_outline
        "wifi_off":               ["\udb81\uddaa", "\udb81\uddaa"], // nf-md-wifi_off
        "lan":                    ["\udb80\udf17", "\udb80\udf17"], // nf-md-lan
        "bluetooth":              ["\udb80\udcaf", "\udb80\udcaf"], // nf-md-bluetooth
        "bluetooth_connected":    ["\udb80\udcb1", "\udb80\udcb1"], // nf-md-bluetooth_connect
        "bluetooth_disabled":     ["\udb80\udcb2", "\udb80\udcb2"], // nf-md-bluetooth_off

        // Battery & Power Profiles
        "power":                  ["\udb81\udea5", "\udb81\udea5"], // nf-md-power_plug
        "battery_charging_full":  ["\udb80\udc84", "\udb80\udc84"], // nf-md-battery_charging
        "battery_full":           ["\udb80\udc79", "\udb80\udc79"], // nf-md-battery
        "battery_6_bar":          ["\udb80\udc82", "\udb80\udc82"], // nf-md-battery_90
        "battery_5_bar":          ["\udb80\udc81", "\udb80\udc81"], // nf-md-battery_80
        "battery_4_bar":          ["\udb80\udc7f", "\udb80\udc7f"], // nf-md-battery_60
        "battery_3_bar":          ["\udb80\udc7e", "\udb80\udc7e"], // nf-md-battery_50
        "battery_2_bar":          ["\udb80\udc7c", "\udb80\udc7c"], // nf-md-battery_30
        "battery_1_bar":          ["\udb80\udc7b", "\udb80\udc7b"], // nf-md-battery_20
        "battery_alert":          ["\udb80\udc83", "\udb80\udc83"], // nf-md-battery_alert
        "energy_savings_leaf":    ["\udb80\udf2a", "\udb80\udf2a"], // nf-md-leaf
        "bolt":                   ["\udb80\ude41", "\udb80\ude41"], // nf-md-flash
        "balance":                ["\udb81\udfd1", "\udb81\udfd1"], // nf-md-scale_balance

        // Notifications & System Status
        "notifications":          ["\udb80\udc9c", "\udb80\udc9a"], // nf-md-bell_outline / nf-md-bell
        "notifications_off":      ["\udb80\udc9b", "\udb80\udc9b"], // nf-md-bell_off
        "notifications_paused":   ["\udb80\udc9e", "\udb80\udc9e"], // nf-md-bell_sleep
        "do_not_disturb_on":      ["\udb80\udc9b", "\udb80\udc9b"], // nf-md-bell_off
        "priority_high":          ["\udb80\udc26", "\udb80\udc26"], // nf-md-alert_circle
        "error":                  ["\udb80\udc26", "\udb80\udc26"], // nf-md-alert_circle
        "info":                   ["\udb80\udefd", "\udb80\udefc"], // nf-md-information_outline / nf-md-information
        "clear_all":              ["\udb80\uddb4", "\udb80\uddb4"], // nf-md-notification_clear_all
        "schedule":               ["\udb80\udd50", "\udb80\udd50"], // nf-md-clock_outline

        // Window / App Classes
        "space_dashboard":        ["\udb81\udd6e", "\udb81\udd6e"], // nf-md-view_dashboard
        "terminal":               ["\udb80\udd8d", "\udb80\udd8d"], // nf-md-console
        "language":               ["\udb80\udee7", "\udb80\udee7"], // nf-md-web
        "code":                   ["\udb80\udd74", "\udb80\udd74"], // nf-md-code_tags
        "forum":                  ["\udb80\udf69", "\udb80\udf69"], // nf-md-message_text
        "folder_open":            ["\udb81\udf70", "\udb80\ude4b"], // nf-md-folder_open_outline / nf-md-folder
        "sports_esports":         ["\udb80\ude97", "\udb80\ude97"], // nf-md-gamepad_variant
        "palette":                ["\udb80\udfd8", "\udb80\udfd8"], // nf-md-palette
        "web_asset":              ["\udb81\uddaf", "\udb81\uddaf"], // nf-md-window_maximize
        "keyboard_command_key":   ["\udb80\udf0c", "\udb80\udf0c"], // nf-md-keyboard

        // Greeter & Navigation Controls
        "person":                 ["\udb80\udc13", "\udb80\udc04"], // nf-md-account_outline / nf-md-account
        "lock":                   ["\udb80\udf41", "\udb80\udf3e"], // nf-md-lock_outline / nf-md-lock
        "hourglass_top":          ["\udb81\udd1f", "\udb81\udd1f"], // nf-md-timer_sand
        "visibility":             ["\udb80\ude09", "\udb80\ude08"], // nf-md-eye_outline / nf-md-eye
        "visibility_off":         ["\udb80\ude0b", "\udb80\ude0a"], // nf-md-eye_off_outline / nf-md-eye_off
        "arrow_forward":          ["\udb80\udc54", "\udb80\udc54"], // nf-md-arrow_right
        "check":                  ["\udb80\udd2c", "\udb80\udd2c"], // nf-md-check
        "close":                  ["\udb80\udd56", "\udb80\udd56"], // nf-md-close
        "bedtime":                ["\udb81\udcb2", "\udb81\udcb2"], // nf-md-sleep
        "restart_alt":            ["\udb81\udf09", "\udb81\udf09"], // nf-md-restart
        "power_settings_new":     ["\udb81\udc25", "\udb81\udc25"], // nf-md-power
        "layers":                 ["\udb80\udf28", "\udb80\udf28"], // nf-md-layers
        "desktop_windows":        ["\udb80\udf79", "\udb80\udf79"], // nf-md-monitor
        "expand_more":            ["\udb80\udd40", "\udb80\udd40"], // nf-md-chevron_down
        "expand_less":            ["\udb80\udd43", "\udb80\udd43"], // nf-md-chevron_up
        "exit_to_app":            ["\udb80\ude06", "\udb80\ude06"], // nf-md-exit_to_app
        "tune":                   ["\udb81\ude2e", "\udb81\ude2e"], // nf-md-tune
        "animation":              ["\udb82\udd36", "\udb82\udd36"], // nf-md-animation_play
        "apps":                   ["\udb80\udc3b", "\udb80\udc3b"], // nf-md-apps
        "chevron_left":           ["\udb80\udd41", "\udb80\udd41"], // nf-md-chevron_left
        "chevron_right":          ["\udb80\udd42", "\udb80\udd42"], // nf-md-chevron_right
        "grid_view":              ["\udb81\udd71", "\udb81\udd70"], // nf-md-view_grid_outline / nf-md-view_grid
        "widgets":                ["\udb81\udf5f", "\udb81\udf5f"], // nf-md-widgets
        "logout":                 ["\udb80\udf43", "\udb80\udf43"], // nf-md-logout
        "queue_music":            ["\udb81\udc0e", "\udb81\udc0e"], // nf-md-playlist_music
        "today":                  ["\udb80\udced", "\udb80\udced"], // nf-md-calendar_today
        "refresh":                ["\udb81\udc50", "\udb81\udc50"], // nf-md-refresh
        "arch":                   ["\uf303", "\uf303"],              // nf-linux-archlinux
        "monitoring":             ["\udb80\udd2a", "\udb80\udd2a"], // nf-md-chart_line
        "memory":                 ["\udb80\udf5b", "\udb80\udf5b"], // nf-md-memory
        "developer_board":        ["\udb81\ude1a", "\udb81\ude1a"], // nf-md-chip
        "thermostat":             ["\udb81\udd0f", "\udb81\udd0f"], // nf-md-thermometer
        "storage":                ["\udb80\udeca", "\udb80\udeca"], // nf-md-harddisk

        // Launcher, Clipboard, Tools & Media Extras
        "search":                 ["\udb80\udf49", "\udb80\udf49"], // nf-md-magnify
        "content_paste":          ["\udb80\udd92", "\udb80\udd92"], // nf-md-content_paste
        "content_copy":           ["\udb80\udd8f", "\udb80\udd8f"], // nf-md-content_copy
        "delete":                 ["\udb80\uddb4", "\udb80\uddb4"], // nf-md-delete
        "push_pin":               ["\udb81\udc03", "\udb81\udc03"], // nf-md-pin
        "screenshot":             ["\udb80\udf79", "\udb80\udf79"], // nf-md-monitor_screenshot
        "crop":                   ["\udb80\udd9e", "\udb80\udd9e"], // nf-md-crop
        "colorize":               ["\udb80\ude0a", "\udb80\ude0a"], // nf-md-eyedropper
        "photo_camera":           ["\udb80\udd00", "\udb80\udd00"], // nf-md-camera
        "open_in_new":            ["\udb80\udfcc", "\udb80\udfcc"], // nf-md-open_in_new
        "bluetooth_searching":    ["\udb80\udcb3", "\udb80\udcb3"], // nf-md-bluetooth_transfer
        "repeat":                 ["\udb81\udc56", "\udb81\udc56"], // nf-md-repeat
        "repeat_one":             ["\udb81\udc58", "\udb81\udc58"], // nf-md-repeat_once
        "shuffle":                ["\udb81\udc9d", "\udb81\udc9d"], // nf-md-shuffle
        "calculate":              ["\udb80\udcec", "\udb80\udcec"], // nf-md-calculator
        "coffee":                 ["\udb80\udd76", "\udb80\udd76"], // nf-md-coffee
        "timer":                  ["\udb81\udd1b", "\udb81\udd1b"], // nf-md-timer_outline
        "edit":                   ["\udb80\udfeb", "\udb80\udfeb"], // nf-md-pencil
        "rocket_launch":          ["\udb81\udc63", "\udb81\udc63"], // nf-md-rocket_launch
        "graphic_eq":             ["\udb80\ude08", "\udb80\ude08"], // nf-md-equalizer
        "history":                ["\udb80\udeda", "\udb80\udeda"], // nf-md-history
        "build":                  ["\udb81\uddb7", "\udb81\uddb7"]  // nf-md-wrench
    })

    Behavior on color {
        ColorAnimation {
            duration: Theme.motion.durationShort
            easing.type: Easing.OutCubic
        }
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
