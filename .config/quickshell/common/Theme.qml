pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // =========================================================================
    // 1. DYNAMIC PALETTE CONFIGURATION (MATUGEN LIVE RELOAD + FALLBACK)
    // =========================================================================

    readonly property string matugenPath: {
        const raw = ConfigService.matugenPath.trim();
        if (raw !== "") {
            if (raw.startsWith("~/")) {
                const home = Quickshell.env("HOME");
                return home ? (home + raw.substring(1)) : "";
            }
            return raw;
        }
        const envPath = Quickshell.env("QUICKSHELL_MATUGEN_PATH");
        if (envPath)
            return envPath;
        const xdgCache = Quickshell.env("XDG_CACHE_HOME");
        if (xdgCache)
            return xdgCache + "/matugen/colors.json";
        const home = Quickshell.env("HOME");
        return home ? (home + "/.cache/matugen/colors.json") : "";
    }

    readonly property string mode: ConfigService.themeMode // "dark" | "light"
    property var _parsedPalette: null

    readonly property var _dynamicColors: {
        const p = root._parsedPalette;
        if (!p || typeof p !== "object")
            return ({});
        const m = root.mode;
        if (p.colors && typeof p.colors === "object") {
            if (p.colors[m] && typeof p.colors[m] === "object")
                return p.colors[m];
            return p.colors;
        }
        if (p[m] && typeof p[m] === "object")
            return p[m];
        return p;
    }

    FileView {
        id: paletteFile
        path: root.matugenPath
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root._parsePalette(text())
        onLoadFailed: {
            root._parsedPalette = null;
        }
    }

    function _parsePalette(rawJson) {
        if (!rawJson || rawJson.trim() === "") {
            root._parsedPalette = null;
            return;
        }
        try {
            const parsed = JSON.parse(rawJson);
            if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
                root._parsedPalette = null;
                return;
            }
            root._parsedPalette = parsed;
        } catch (e) {
            console.warn("[Theme] Failed to parse matugen palette JSON:", e);
            root._parsedPalette = null;
        }
    }

    function _safeColor(val, fallbackHex) {
        if (typeof val === "string" && val.length > 0 && val.indexOf("{{") === -1) {
            try {
                const parsed = Qt.color(val);
                if (parsed !== undefined && parsed !== null)
                    return parsed;
            } catch (e) {
                // Fall back to default palette hex
            }
        }
        return Qt.color(fallbackHex);
    }

    function _resolveColor(camelKey, snakeKey, darkHex, lightHex) {
        const currentMode = root.mode;
        const fallback = currentMode === "light" ? (lightHex || darkHex) : darkHex;
        const dyn = root._dynamicColors;
        if (dyn) {
            const val = dyn[camelKey] || dyn[snakeKey];
            if (typeof val === "string" && val.length > 0)
                return root._safeColor(val, fallback);
            if (val && typeof val === "object") {
                if (typeof val[currentMode] === "string")
                    return root._safeColor(val[currentMode], fallback);
                if (typeof val.default === "string")
                    return root._safeColor(val.default, fallback);
            }
        }
        return Qt.color(fallback);
    }

    function withAlpha(col, alpha) {
        const a = Number.isFinite(alpha) ? Math.max(0.0, Math.min(1.0, alpha)) : 1.0;
        if (!col)
            return Qt.rgba(0, 0, 0, a);
        return Qt.alpha(col, a);
    }

    // =========================================================================
    // 2. MATERIAL 3 EXPRESSIVE COLOR ROLES (DARK & LIGHT PALETTES)
    // =========================================================================
    // Stored as a plain JS object rather than QtObject so "on<Role>" keys
    // (e.g., onPrimary, onSurface) never collide with QML signal handler syntax.

    readonly property var color: ({
        // --- Primary ---
        primary:                 root._resolveColor("primary", "primary", "#D0BCFF", "#6750A4"),
        onPrimary:               root._resolveColor("onPrimary", "on_primary", "#381E72", "#FFFFFF"),
        primaryContainer:        root._resolveColor("primaryContainer", "primary_container", "#4F378B", "#EADDFF"),
        onPrimaryContainer:      root._resolveColor("onPrimaryContainer", "on_primary_container", "#EADDFF", "#21005D"),
        inversePrimary:          root._resolveColor("inversePrimary", "inverse_primary", "#6750A4", "#D0BCFF"),
        primaryFixed:            root._resolveColor("primaryFixed", "primary_fixed", "#EADDFF", "#EADDFF"),
        primaryFixedDim:         root._resolveColor("primaryFixedDim", "primary_fixed_dim", "#D0BCFF", "#D0BCFF"),
        onPrimaryFixed:          root._resolveColor("onPrimaryFixed", "on_primary_fixed", "#21005D", "#21005D"),
        onPrimaryFixedVariant:   root._resolveColor("onPrimaryFixedVariant", "on_primary_fixed_variant", "#4F378B", "#4F378B"),

        // --- Secondary ---
        secondary:               root._resolveColor("secondary", "secondary", "#CCC2DC", "#625B71"),
        onSecondary:             root._resolveColor("onSecondary", "on_secondary", "#332D41", "#FFFFFF"),
        secondaryContainer:      root._resolveColor("secondaryContainer", "secondary_container", "#4A4458", "#E8DEF8"),
        onSecondaryContainer:    root._resolveColor("onSecondaryContainer", "on_secondary_container", "#E8DEF8", "#1D192B"),
        secondaryFixed:          root._resolveColor("secondaryFixed", "secondary_fixed", "#E8DEF8", "#E8DEF8"),
        secondaryFixedDim:       root._resolveColor("secondaryFixedDim", "secondary_fixed_dim", "#CCC2DC", "#CCC2DC"),
        onSecondaryFixed:        root._resolveColor("onSecondaryFixed", "on_secondary_fixed", "#1D192B", "#1D192B"),
        onSecondaryFixedVariant: root._resolveColor("onSecondaryFixedVariant", "on_secondary_fixed_variant", "#4A4458", "#4A4458"),

        // --- Tertiary (Expressive Accent) ---
        tertiary:                root._resolveColor("tertiary", "tertiary", "#EFB8C8", "#7D5260"),
        onTertiary:              root._resolveColor("onTertiary", "on_tertiary", "#492532", "#FFFFFF"),
        tertiaryContainer:       root._resolveColor("tertiaryContainer", "tertiary_container", "#633B48", "#FFD8E4"),
        onTertiaryContainer:     root._resolveColor("onTertiaryContainer", "on_tertiary_container", "#FFD8E4", "#31111D"),
        tertiaryFixed:           root._resolveColor("tertiaryFixed", "tertiary_fixed", "#FFD8E4", "#FFD8E4"),
        tertiaryFixedDim:        root._resolveColor("tertiaryFixedDim", "tertiary_fixed_dim", "#EFB8C8", "#EFB8C8"),
        onTertiaryFixed:         root._resolveColor("onTertiaryFixed", "on_tertiary_fixed", "#31111D", "#31111D"),
        onTertiaryFixedVariant:  root._resolveColor("onTertiaryFixedVariant", "on_tertiary_fixed_variant", "#633B48", "#633B48"),

        // --- Error ---
        error:                   root._resolveColor("error", "error", "#F2B8B5", "#B3261E"),
        onError:                 root._resolveColor("onError", "on_error", "#601410", "#FFFFFF"),
        errorContainer:          root._resolveColor("errorContainer", "error_container", "#8C1D18", "#F9DEDC"),
        onErrorContainer:        root._resolveColor("onErrorContainer", "on_error_container", "#F9DEDC", "#410E0B"),

        // --- Semantic Extensions (Success / Warning) ---
        success:                 root._resolveColor("success", "success", "#A6D39A", "#2E6C27"),
        onSuccess:               root._resolveColor("onSuccess", "on_success", "#14380F", "#FFFFFF"),
        successContainer:        root._resolveColor("successContainer", "success_container", "#2B4F24", "#B0F0A4"),
        onSuccessContainer:      root._resolveColor("onSuccessContainer", "on_success_container", "#C1F0B5", "#042100"),

        warning:                 root._resolveColor("warning", "warning", "#FFB951", "#825500"),
        onWarning:               root._resolveColor("onWarning", "on_warning", "#452B00", "#FFFFFF"),
        warningContainer:        root._resolveColor("warningContainer", "warning_container", "#633F00", "#FFDDB3"),
        onWarningContainer:      root._resolveColor("onWarningContainer", "on_warning_container", "#FFDDB3", "#291800"),

        // --- Surfaces & Containers ---
        background:              root._resolveColor("background", "background", "#141218", "#FEF7FF"),
        onBackground:            root._resolveColor("onBackground", "on_background", "#E6E0E9", "#1D1B20"),
        surface:                 root._resolveColor("surface", "surface", "#141218", "#FEF7FF"),
        surfaceDim:              root._resolveColor("surfaceDim", "surface_dim", "#141218", "#DED8E1"),
        surfaceBright:           root._resolveColor("surfaceBright", "surface_bright", "#3B383E", "#FEF7FF"),
        surfaceContainerLowest:  root._resolveColor("surfaceContainerLowest", "surface_container_lowest", "#0F0D13", "#FFFFFF"),
        surfaceContainerLow:     root._resolveColor("surfaceContainerLow", "surface_container_low", "#1D1B20", "#F7F2FA"),
        surfaceContainer:        root._resolveColor("surfaceContainer", "surface_container", "#211F26", "#F3EDF7"),
        surfaceContainerHigh:    root._resolveColor("surfaceContainerHigh", "surface_container_high", "#2B2930", "#ECE6F0"),
        surfaceContainerHighest: root._resolveColor("surfaceContainerHighest", "surface_container_highest", "#36343B", "#E6E0E9"),

        onSurface:               root._resolveColor("onSurface", "on_surface", "#E6E0E9", "#1D1B20"),
        onSurfaceVariant:        root._resolveColor("onSurfaceVariant", "on_surface_variant", "#CAC4D0", "#49454F"),
        inverseSurface:          root._resolveColor("inverseSurface", "inverse_surface", "#E6E0E9", "#322F35"),
        inverseOnSurface:        root._resolveColor("inverseOnSurface", "inverse_on_surface", "#322F35", "#F5EFF7"),

        // --- Outlines, Scrim & Shadow ---
        outline:                 root._resolveColor("outline", "outline", "#938F99", "#79747E"),
        outlineVariant:          root._resolveColor("outlineVariant", "outline_variant", "#49454F", "#CAC4D0"),
        scrim:                   root._resolveColor("scrim", "scrim", "#000000", "#000000"),
        shadow:                  root._resolveColor("shadow", "shadow", "#000000", "#000000"),
        surfaceTint:             root._resolveColor("primary", "primary", "#D0BCFF", "#6750A4")
    })

    // =========================================================================
    // 3. STATE LAYER OPACITIES (m3.material.io/foundations/interaction/states)
    // =========================================================================

    readonly property QtObject stateOpacity: QtObject {
        readonly property real hover: 0.08
        readonly property real focus: 0.10
        readonly property real pressed: 0.12
        readonly property real dragged: 0.16
        readonly property real disabledContainer: 0.12
        readonly property real disabledContent: 0.38
    }

    // =========================================================================
    // 4. SHAPE & CORNER RADIUS TOKENS (m3.material.io/styles/shape)
    // =========================================================================

    readonly property QtObject shape: QtObject {
        readonly property int none: 0
        readonly property int extraSmall: 4
        readonly property int small: 8
        readonly property int medium: 12
        readonly property int large: 16
        readonly property int largeIncreased: 20
        readonly property int extraLarge: 28
        readonly property int full: 9999
    }

    // =========================================================================
    // 5. COMPONENT SPECIFICATIONS (https://m3.material.io/components)
    // =========================================================================
    // Centralizes all official M3 Expressive component dimensions, paddings,
    // and A/B/C state corner radii so components never hardcode metrics.

    readonly property QtObject components: QtObject {
        // --- Buttons & Icon Buttons (m3.material.io/components/buttons/specs) ---
        // Corner Radius Spec Table:
        //                      XS      S       M       L       XL
        // A. Round button     Full    Full    Full    Full    Full
        // B. Square button    12dp    12dp    16dp    28dp    28dp
        // C. Pressed state     8dp     8dp    12dp    16dp    16dp
        readonly property QtObject button: QtObject {
            readonly property int iconOnlyPaddingH: 10

            readonly property QtObject xs: QtObject {
                readonly property int height: 32
                readonly property int paddingH: 12
                readonly property int iconSize: 18
                readonly property int gap: 8
                readonly property int squareRadius: 12
                readonly property int pressedRadius: 8
            }
            readonly property QtObject s: QtObject {
                readonly property int height: 40
                readonly property int paddingH: 16
                readonly property int iconSize: 18
                readonly property int gap: 8
                readonly property int squareRadius: 12
                readonly property int pressedRadius: 8
            }
            readonly property QtObject m: QtObject {
                readonly property int height: 56
                readonly property int paddingH: 24
                readonly property int iconSize: 24
                readonly property int gap: 8
                readonly property int squareRadius: 16
                readonly property int pressedRadius: 12
            }
            readonly property QtObject l: QtObject {
                readonly property int height: 96
                readonly property int paddingH: 48
                readonly property int iconSize: 32
                readonly property int gap: 12
                readonly property int squareRadius: 28
                readonly property int pressedRadius: 16
            }
            readonly property QtObject xl: QtObject {
                readonly property int height: 136
                readonly property int paddingH: 64
                readonly property int iconSize: 40
                readonly property int gap: 16
                readonly property int squareRadius: 28
                readonly property int pressedRadius: 16
            }
        }

        // Helper functions to resolve Button/IconButton spec by size tier ("xs"|"s"|"m"|"l"|"xl")
        function buttonSpec(sizeTier) {
            switch (sizeTier) {
            case "xs": return root.components.button.xs;
            case "m":  return root.components.button.m;
            case "l":  return root.components.button.l;
            case "xl": return root.components.button.xl;
            case "s":
            default:   return root.components.button.s;
            }
        }

        function iconButtonSquareRadius(pxSize) {
            if (pxSize >= 96) return root.components.button.l.squareRadius;
            if (pxSize >= 56) return root.components.button.m.squareRadius;
            return root.components.button.s.squareRadius;
        }

        function iconButtonPressedRadius(pxSize) {
            if (pxSize >= 96) return root.components.button.l.pressedRadius;
            if (pxSize >= 56) return root.components.button.m.pressedRadius;
            return root.components.button.s.pressedRadius;
        }

        // --- Slider (m3.material.io/components/sliders/specs) ---
        readonly property QtObject slider: QtObject {
            readonly property int trackHeight: 16
            readonly property int handleHeight: 44
            readonly property int handleWidthIdle: 4
            readonly property int handleWidthPressed: 2
            readonly property int thumbTrackGap: 6
            readonly property int insideCornerRadius: 2
            readonly property int stopIndicatorSize: 4
            readonly property int stopIndicatorInset: 4
        }

        // --- Switch (m3.material.io/components/switch/specs) ---
        readonly property QtObject switchSpec: QtObject {
            readonly property int trackWidth: 52
            readonly property int trackHeight: 32
            readonly property int trackRadius: 16
            readonly property int outlineWidth: 2
            readonly property int stateLayerSize: 40
            readonly property int thumbUncheckedSize: 16
            readonly property int thumbCheckedSize: 24
            readonly property int thumbPressedSize: 28
            readonly property int insetUnchecked: 8
            readonly property int insetChecked: 4
            readonly property int insetPressed: 2
            readonly property int iconSize: 16
        }

        // --- Ripple (m3.material.io/foundations/interaction/states) ---
        readonly property QtObject ripple: QtObject {
            readonly property real initialRatio: 0.30
            readonly property int maxInitialDiameter: 20
            readonly property real coverMultiplier: 1.15
            readonly property int expandDuration: root.motion.enabled ? 280 : 0
            readonly property int fadeOutDuration: root.motion.enabled ? 200 : 0
        }
    }

    // =========================================================================
    // 6. SPACING & SHELL METRICS
    // =========================================================================

    readonly property QtObject spacing: QtObject {
        readonly property int xxs: 2
        readonly property int xs: 4
        readonly property int sm: 8
        readonly property int md: 12
        readonly property int lg: 16
        readonly property int xl: 24
        readonly property int xxl: 32

        readonly property int barHeight: ConfigService.barHeight
        readonly property int barMarginTop: ConfigService.barMarginTop
        readonly property int barMarginHorizontal: ConfigService.barMarginHorizontal
        readonly property int pillHeight: ConfigService.pillHeight
    }

    // =========================================================================
    // 7. TYPOGRAPHY SCALE & TABULAR NUMERAL FEATURES
    // =========================================================================

    readonly property QtObject typography: QtObject {
        readonly property string familySans: ConfigService.fontFamilySans
        readonly property string familyDisplay: ConfigService.fontFamilySans
        readonly property string familyMono: ConfigService.fontFamilyMono
        readonly property string familyIcon: "JetBrainsMono Nerd Font Propo"

        readonly property var tabularNums: ({ "tnum": 1 })

        readonly property QtObject displayLarge: QtObject {
            readonly property string family: root.typography.familyDisplay
            readonly property int size: 57
            readonly property int lineHeight: 64
            readonly property int weight: Font.Bold
            readonly property real letterSpacing: -0.25
        }
        readonly property QtObject displayMedium: QtObject {
            readonly property string family: root.typography.familyDisplay
            readonly property int size: 45
            readonly property int lineHeight: 52
            readonly property int weight: Font.DemiBold
            readonly property real letterSpacing: 0.0
        }
        readonly property QtObject displaySmall: QtObject {
            readonly property string family: root.typography.familyDisplay
            readonly property int size: 36
            readonly property int lineHeight: 44
            readonly property int weight: Font.DemiBold
            readonly property real letterSpacing: 0.0
        }

        readonly property QtObject headlineLarge: QtObject {
            readonly property string family: root.typography.familyDisplay
            readonly property int size: 32
            readonly property int lineHeight: 40
            readonly property int weight: Font.DemiBold
            readonly property real letterSpacing: 0.0
        }
        readonly property QtObject headlineMedium: QtObject {
            readonly property string family: root.typography.familyDisplay
            readonly property int size: 28
            readonly property int lineHeight: 36
            readonly property int weight: Font.Medium
            readonly property real letterSpacing: 0.0
        }
        readonly property QtObject headlineSmall: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 24
            readonly property int lineHeight: 32
            readonly property int weight: Font.Medium
            readonly property real letterSpacing: 0.0
        }

        readonly property QtObject titleLarge: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 22
            readonly property int lineHeight: 28
            readonly property int weight: Font.Medium
            readonly property real letterSpacing: 0.0
        }
        readonly property QtObject titleMedium: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 16
            readonly property int lineHeight: 24
            readonly property int weight: Font.DemiBold
            readonly property real letterSpacing: 0.15
        }
        readonly property QtObject titleSmall: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 14
            readonly property int lineHeight: 20
            readonly property int weight: Font.DemiBold
            readonly property real letterSpacing: 0.1
        }

        readonly property QtObject bodyLarge: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 16
            readonly property int lineHeight: 24
            readonly property int weight: Font.Normal
            readonly property real letterSpacing: 0.5
        }
        readonly property QtObject bodyMedium: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 14
            readonly property int lineHeight: 20
            readonly property int weight: Font.Normal
            readonly property real letterSpacing: 0.25
        }
        readonly property QtObject bodySmall: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 12
            readonly property int lineHeight: 16
            readonly property int weight: Font.Normal
            readonly property real letterSpacing: 0.4
        }

        readonly property QtObject labelLarge: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 14
            readonly property int lineHeight: 20
            readonly property int weight: Font.Medium
            readonly property real letterSpacing: 0.1
        }
        readonly property QtObject labelMedium: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 12
            readonly property int lineHeight: 16
            readonly property int weight: Font.Medium
            readonly property real letterSpacing: 0.5
        }
        readonly property QtObject labelSmall: QtObject {
            readonly property string family: root.typography.familySans
            readonly property int size: 11
            readonly property int lineHeight: 16
            readonly property int weight: Font.Medium
            readonly property real letterSpacing: 0.5
        }
    }

    // =========================================================================
    // 8. MOTION & SPRING PHYSICS SYSTEM (m3.material.io/styles/motion)
    // =========================================================================
    // Global theme settings:
    // - Theme.motion.enabled: master switch for all UI animations
    // - Theme.motion.scheme:  "expressive" (M3 Expressive springs, dampingRatio 0.6 / 0.8)
    //                         "standard"   (M3 Standard springs, dampingRatio 0.95)

    readonly property QtObject motion: QtObject {
        readonly property bool enabled: ConfigService.motionEnabled
        readonly property string scheme: ConfigService.motionScheme // "expressive" | "standard"

        readonly property bool isExpressive: scheme === "expressive"

        // --- Spatial Springs (Position, Width, Height, Corner Radius Morphing) ---
        // Fast Spatial: M3 spec dampingRatio = 0.6, stiffness = 800
        readonly property QtObject springFastSpatial: QtObject {
            readonly property real spring: 12.0
            readonly property real damping: root.motion.isExpressive ? 0.58 : 0.88
            readonly property real epsilon: 0.005
        }

        // Default Spatial: M3 spec dampingRatio = 0.8, stiffness = 380
        readonly property QtObject springDefaultSpatial: QtObject {
            readonly property real spring: 8.5
            readonly property real damping: root.motion.isExpressive ? 0.72 : 0.90
            readonly property real epsilon: 0.005
        }

        // Slow Spatial: M3 spec dampingRatio = 0.8, stiffness = 200
        readonly property QtObject springSlowSpatial: QtObject {
            readonly property real spring: 5.5
            readonly property real damping: root.motion.isExpressive ? 0.75 : 0.92
            readonly property real epsilon: 0.005
        }

        // --- Effects Springs (Opacity, Elevation, Icon Fill — dampingRatio = 1.0, 0% overshoot) ---
        readonly property QtObject springFastEffects: QtObject {
            readonly property real spring: 15.0
            readonly property real damping: 0.95
            readonly property real epsilon: 0.005
        }

        readonly property QtObject springDefaultEffects: QtObject {
            readonly property real spring: 10.0
            readonly property real damping: 0.95
            readonly property real epsilon: 0.005
        }

        readonly property QtObject springSlowEffects: QtObject {
            readonly property real spring: 6.0
            readonly property real damping: 0.95
            readonly property real epsilon: 0.005
        }

        // Duration tokens for ColorAnimation & Ripple
        readonly property int durationShort: enabled ? 150 : 0
        readonly property int durationMedium: enabled ? 250 : 0
        readonly property int durationLong: enabled ? 400 : 0
    }
}
