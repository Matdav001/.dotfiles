import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 256
    readonly property string anchorSection: ConfigService.moduleSection("systemTray") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    // Navigation stack of submenu entries: [{ handle, title }]
    property var menuStack: []
    readonly property var trayItem: ShellState.activeTrayItem
    readonly property var currentHandle: root.menuStack.length > 0
        ? root.menuStack[root.menuStack.length - 1].handle
        : (root.trayItem ? root.trayItem.menu : null)
    readonly property string currentTitle: root.menuStack.length > 0
        ? (root.menuStack[root.menuStack.length - 1].title || "Menu")
        : (root.trayItem ? (root.trayItem.title || root.trayItem.tooltipTitle || root.trayItem.id || "Menu") : "Menu")

    implicitHeight: menuCol.implicitHeight + Theme.spacing.md * 2

    function _resetScroll() {
        if (typeof entriesFlick !== "undefined" && entriesFlick) {
            entriesFlick._targetScrollY = 0;
            entriesFlick.contentY = 0;
        }
    }

    onIsOpenChanged: {
        if (!root.isOpen) {
            if (root.menuStack.length > 0)
                root.menuStack = [];
            root._resetScroll();
        }
    }

    onTrayItemChanged: {
        if (root.menuStack.length > 0)
            Qt.callLater(() => { root.menuStack = []; });
        root._resetScroll();
    }

    onCurrentHandleChanged: root._resetScroll()

    function handleEscape() {
        if (root.menuStack.length > 0) {
            root.menuStack = root.menuStack.slice(0, root.menuStack.length - 1);
            return true;
        }
        return false;
    }

    function _resolveIcon(iconName) {
        if (!iconName)
            return "";
        const s = String(iconName);
        if (s.startsWith("image://") || s.startsWith("file://") || s.startsWith("qrc:/"))
            return s;
        if (s.startsWith("/"))
            return "file://" + s;
        return Quickshell.iconPath(s, true);
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.currentHandle
    }

    ColumnLayout {
        id: menuCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            ExpressiveIconButton {
                visible: root.menuStack.length > 0
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "chevron_left"
                onClicked: root.handleEscape()
            }

            Item {
                visible: root.menuStack.length === 0
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                Layout.alignment: Qt.AlignVCenter

                Image {
                    id: headerIcon
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    sourceSize: Qt.size(36, 36)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    source: root.trayItem ? root._resolveIcon(root.trayItem.icon) : ""
                    visible: status === Image.Ready
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "widgets"
                    iconSize: 16
                    color: Theme.color.primary
                    visible: !headerIcon.visible
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.currentTitle
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "close"
                onClicked: ShellState.closeAllPopups()
            }
        }

        // Scrollable menu entries
        Flickable {
            id: entriesFlick
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(360, entriesCol.implicitHeight)
            contentWidth: width
            contentHeight: entriesCol.implicitHeight
            interactive: false
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            visible: entriesRepeater.count > 0

            property real _targetScrollY: 0
            readonly property real _maxScrollY: Math.max(0, contentHeight - height)

            on_MaxScrollYChanged: {
                if (entriesFlick._targetScrollY > entriesFlick._maxScrollY)
                    entriesFlick._targetScrollY = entriesFlick._maxScrollY;
                if (entriesFlick.contentY > entriesFlick._maxScrollY)
                    entriesFlick.contentY = entriesFlick._maxScrollY;
            }

            // Smooth exponential ease-out glide synced to display refresh rate
            FrameAnimation {
                running: Math.abs(entriesFlick._targetScrollY - entriesFlick.contentY) >= 0.4
                onTriggered: {
                    const target = Math.max(0, Math.min(entriesFlick._maxScrollY, entriesFlick._targetScrollY));
                    const diff = target - entriesFlick.contentY;
                    if (Math.abs(diff) < 0.4) {
                        entriesFlick.contentY = target;
                        entriesFlick._targetScrollY = target;
                    } else {
                        const alpha = 1.0 - Math.exp(-Math.min(frameTime, 0.05) * 18.0);
                        entriesFlick.contentY += diff * alpha;
                    }
                }
            }

            // Viewport wheel catcher (prefer angleDelta for consistent Wayland mouse wheel + touchpad speed)
            MouseArea {
                x: 0
                y: entriesFlick.contentY
                width: entriesFlick.width
                height: entriesFlick.height
                z: -1
                acceptedButtons: Qt.NoButton
                onWheel: wheel => {
                    const maxY = entriesFlick._maxScrollY;
                    if (maxY <= 0) {
                        wheel.accepted = true;
                        return;
                    }
                    const base = Math.max(0, Math.min(maxY, entriesFlick._targetScrollY));
                    let step = 0;
                    if (wheel.angleDelta && wheel.angleDelta.y !== 0)
                        step = (wheel.angleDelta.y / 120.0) * 110;
                    else if (wheel.pixelDelta && wheel.pixelDelta.y !== 0)
                        step = wheel.pixelDelta.y * 2.0;
                    if (step !== 0) {
                        const next = Math.max(0, Math.min(maxY, base - step));
                        entriesFlick._targetScrollY = next;
                        if (!Theme.motion.enabled)
                            entriesFlick.contentY = next;
                    }
                    wheel.accepted = true;
                }
            }

            ColumnLayout {
                id: entriesCol
                width: entriesFlick.width
                spacing: 2

                Repeater {
                    id: entriesRepeater
                    model: menuOpener.children

                    delegate: Item {
                        id: entryWrap
                        required property QsMenuEntry modelData

                        readonly property bool isSep: entryWrap.modelData ? entryWrap.modelData.isSeparator : false
                        readonly property bool isEnabled: entryWrap.modelData ? entryWrap.modelData.enabled : false
                        readonly property bool hasSubmenu: entryWrap.modelData ? entryWrap.modelData.hasChildren : false
                        readonly property int btnType: entryWrap.modelData ? entryWrap.modelData.buttonType : QsMenuButtonType.None
                        readonly property bool isChecked: entryWrap.modelData ? (entryWrap.modelData.checkState === Qt.Checked) : false
                        readonly property string iconSource: (entryWrap.modelData && entryWrap.modelData.icon)
                            ? root._resolveIcon(entryWrap.modelData.icon)
                            : ""

                        Layout.fillWidth: true
                        implicitHeight: entryWrap.isSep ? (1 + Theme.spacing.xs * 2) : 36

                        // Separator
                        Rectangle {
                            visible: entryWrap.isSep
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theme.spacing.xs
                            anchors.rightMargin: Theme.spacing.xs
                            height: 1
                            color: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
                        }

                        // Menu item row
                        ExpressiveSurface {
                            visible: !entryWrap.isSep
                            anchors.fill: parent
                            implicitHeight: 36
                            interactive: entryWrap.isEnabled
                            disabled: !entryWrap.isEnabled
                            baseRadius: Theme.shape.medium
                            pressedRadius: Theme.shape.small
                            surfaceColor: "transparent"
                            stateColor: Theme.color.onSurface

                            onClicked: {
                                if (!entryWrap.modelData || !entryWrap.isEnabled)
                                    return;
                                if (entryWrap.hasSubmenu) {
                                    const next = root.menuStack.slice();
                                    next.push({ handle: entryWrap.modelData, title: entryWrap.modelData.text || "Submenu" });
                                    root.menuStack = next;
                                } else {
                                    entryWrap.modelData.triggered();
                                    ShellState.closeAllPopups();
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spacing.sm
                                anchors.rightMargin: Theme.spacing.sm
                                spacing: Theme.spacing.sm

                                // Leading indicator / icon slot
                                Item {
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: entryWrap.btnType !== QsMenuButtonType.None || entryIcon.status === Image.Ready

                                    // CheckBox indicator
                                    Rectangle {
                                        visible: entryWrap.btnType === QsMenuButtonType.CheckBox
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        radius: 4
                                        color: entryWrap.isChecked ? Theme.color.primary : "transparent"
                                        border.width: entryWrap.isChecked ? 0 : 1.5
                                        border.color: entryWrap.isEnabled
                                            ? Theme.color.outline
                                            : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent)

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            visible: entryWrap.isChecked
                                            icon: "check"
                                            iconSize: 12
                                            color: Theme.color.onPrimary
                                        }
                                    }

                                    // RadioButton indicator
                                    Rectangle {
                                        visible: entryWrap.btnType === QsMenuButtonType.RadioButton
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: "transparent"
                                        border.width: 1.5
                                        border.color: entryWrap.isChecked
                                            ? Theme.color.primary
                                            : (entryWrap.isEnabled
                                                ? Theme.color.outline
                                                : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent))

                                        Rectangle {
                                            visible: entryWrap.isChecked
                                            anchors.centerIn: parent
                                            width: 8
                                            height: 8
                                            radius: 4
                                            color: Theme.color.primary
                                        }
                                    }

                                    // Item icon
                                    Image {
                                        id: entryIcon
                                        visible: entryWrap.btnType === QsMenuButtonType.None && status === Image.Ready
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        sourceSize: Qt.size(32, 32)
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        source: entryWrap.iconSource
                                        opacity: entryWrap.isEnabled ? 1.0 : Theme.stateOpacity.disabledContent
                                    }
                                }

                                // Label
                                Text {
                                    Layout.fillWidth: true
                                    text: entryWrap.modelData ? entryWrap.modelData.text : ""
                                    color: entryWrap.isEnabled
                                        ? Theme.color.onSurface
                                        : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent)
                                    font.family: Theme.typography.bodyMedium.family
                                    font.pixelSize: Theme.typography.bodyMedium.size
                                    elide: Text.ElideRight
                                }

                                // Submenu arrow
                                MaterialSymbol {
                                    visible: entryWrap.hasSubmenu
                                    Layout.alignment: Qt.AlignVCenter
                                    icon: "chevron_right"
                                    iconSize: 16
                                    color: entryWrap.isEnabled
                                        ? Theme.color.onSurfaceVariant
                                        : Theme.withAlpha(Theme.color.onSurface, Theme.stateOpacity.disabledContent)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Empty state
        Text {
            visible: entriesRepeater.count === 0
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing.sm
            Layout.bottomMargin: Theme.spacing.sm
            horizontalAlignment: Text.AlignHCenter
            text: "No menu items"
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
        }
    }
}
