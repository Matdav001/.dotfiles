import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 320
    readonly property string anchorSection: ConfigService.moduleSection("clock") || "center"
    readonly property real anchorX: ShellState.clockPillCenterX

    implicitHeight: calCol.implicitHeight + Theme.spacing.md * 2

    SystemClock {
        id: calClock
        precision: root.isOpen ? SystemClock.Seconds : SystemClock.Minutes
    }

    property int displayYear: 0
    property int displayMonth: 0 // 0..11
    property int selectedYear: 0
    property int selectedMonth: 0
    property int selectedDay: 1

    readonly property int todayYear: calClock.date.getFullYear()
    readonly property int todayMonth: calClock.date.getMonth()
    readonly property int todayDay: calClock.date.getDate()

    Component.onCompleted: root.resetToday()

    onIsOpenChanged: {
        if (root.isOpen)
            root.resetToday();
    }

    readonly property int isoWeekNumber: {
        const d = new Date(Date.UTC(root.selectedYear, root.selectedMonth, root.selectedDay));
        const dayNum = d.getUTCDay() || 7;
        d.setUTCDate(d.getUTCDate() + 4 - dayNum);
        const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
    }

    readonly property string selectedRelativeText: {
        const t0 = Date.UTC(root.todayYear, root.todayMonth, root.todayDay);
        const t1 = Date.UTC(root.selectedYear, root.selectedMonth, root.selectedDay);
        const diffDays = Math.round((t1 - t0) / 86400000);
        if (diffDays === 0)
            return "Today";
        if (diffDays === 1)
            return "Tomorrow";
        if (diffDays === -1)
            return "Yesterday";
        return diffDays > 0 ? ("In " + diffDays + " days") : (Math.abs(diffDays) + " days ago");
    }

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    function shiftMonth(delta) {
        let m = root.displayMonth + delta;
        let y = root.displayYear;
        while (m < 0) {
            m += 12;
            y -= 1;
        }
        while (m > 11) {
            m -= 12;
            y += 1;
        }
        root.displayMonth = m;
        root.displayYear = y;
    }

    function resetToday() {
        root.displayYear = root.todayYear;
        root.displayMonth = root.todayMonth;
        root.selectedYear = root.todayYear;
        root.selectedMonth = root.todayMonth;
        root.selectedDay = root.todayDay;
    }

    readonly property var dayCells: {
        const y = root.displayYear;
        const m = root.displayMonth;
        const firstWeekday = new Date(y, m, 1).getDay(); // 0=Sun
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const daysInPrevMonth = new Date(y, m, 0).getDate();

        const cells = [];
        for (let i = firstWeekday - 1; i >= 0; --i) {
            cells.push({ day: daysInPrevMonth - i, currentMonth: false, isToday: false });
        }
        for (let d = 1; d <= daysInMonth; ++d) {
            const isToday = (y === root.todayYear && m === root.todayMonth && d === root.todayDay);
            cells.push({ day: d, currentMonth: true, isToday: isToday });
        }
        while (cells.length < 42) {
            const nextDay = cells.length - (firstWeekday + daysInMonth) + 1;
            cells.push({ day: nextDay, currentMonth: false, isToday: false });
        }
        return cells;
    }

    ColumnLayout {
        id: calCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        // Live clock & full date hero card
        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 54
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.md
                spacing: Theme.spacing.sm

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: Qt.formatDate(calClock.date, "dddd, MMM d")
                        color: Theme.color.onSurface
                        font.family: Theme.typography.titleSmall.family
                        font.pixelSize: Theme.typography.titleSmall.size
                        font.weight: Font.Bold
                    }

                    Text {
                        text: root.selectedRelativeText + " • Week " + root.isoWeekNumber
                        color: Theme.color.onSurfaceVariant
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                    }
                }

                Text {
                    text: Qt.formatTime(calClock.date, ConfigService.clockUse24Hour ? "HH:mm:ss" : "h:mm:ss AP")
                    color: Theme.color.primary
                    font.family: Theme.typography.titleMedium.family
                    font.pixelSize: Theme.typography.titleMedium.size
                    font.weight: Font.Bold
                    font.features: Theme.typography.tabularNums
                }
            }
        }

        // Month navigation header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "tonal"
                icon: "chevron_left"
                onClicked: root.shiftMonth(-1)
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.monthNames[root.displayMonth] + " " + root.displayYear
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "today"
                onClicked: root.resetToday()
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "tonal"
                icon: "chevron_right"
                onClicked: root.shiftMonth(1)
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

        // Weekday labels + 42 day cells
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            columnSpacing: Theme.spacing.xxs
            rowSpacing: Theme.spacing.xxs

            Repeater {
                model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

                delegate: Text {
                    required property string modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.color.primary
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                    font.weight: Font.Bold
                }
            }

            Repeater {
                model: root.dayCells

                delegate: Item {
                    id: dayCell
                    required property var modelData
                    readonly property bool isSelected: dayCell.modelData.currentMonth
                        && root.displayYear === root.selectedYear
                        && root.displayMonth === root.selectedMonth
                        && dayCell.modelData.day === root.selectedDay

                    Layout.fillWidth: true
                    implicitHeight: 32

                    Rectangle {
                        anchors.centerIn: parent
                        width: 30
                        height: 30
                        radius: (dayCell.modelData.isToday || dayCell.isSelected) ? Theme.shape.full : Theme.shape.small
                        color: dayCell.modelData.isToday
                            ? Theme.color.primary
                            : (dayCell.isSelected ? Theme.color.secondaryContainer : "transparent")

                        MouseArea {
                            anchors.fill: parent
                            enabled: dayCell.modelData.currentMonth
                            cursorShape: dayCell.modelData.currentMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                root.selectedYear = root.displayYear;
                                root.selectedMonth = root.displayMonth;
                                root.selectedDay = dayCell.modelData.day;
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: dayCell.modelData.day.toString()
                            color: {
                                if (dayCell.modelData.isToday)
                                    return Theme.color.onPrimary;
                                if (dayCell.isSelected)
                                    return Theme.color.onSecondaryContainer;
                                if (dayCell.modelData.currentMonth)
                                    return Theme.color.onSurface;
                                return Theme.withAlpha(Theme.color.onSurfaceVariant, 0.45);
                            }
                            font.family: Theme.typography.labelMedium.family
                            font.pixelSize: Theme.typography.labelMedium.size
                            font.weight: (dayCell.modelData.isToday || dayCell.isSelected) ? Font.Bold : Font.Medium
                            font.features: Theme.typography.tabularNums
                        }
                    }
                }
            }
        }
    }
}
