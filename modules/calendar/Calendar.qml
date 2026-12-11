pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.components.identity
import qs.integrations
import qs.services
import qs.themes
import "../../core/Calendar.js" as Cal

// Calendar popout: click the clock (or the idle island). A month grid in
// mono figures, today as a filled dot, a small dot under days with events
// (.ics files, services/Events.qml), the picked day's events, then weather.
OverlayWindow {
    id: root

    readonly property bool barBottom: LayoutManager.panelEdge === "bottom"
    readonly property int edge: LayoutManager.panelInset
    readonly property string side: !LayoutManager.barShown ? "center" : LayoutManager.sections("right").indexOf("clock") >= 0 ? "right" : LayoutManager.sections("left").indexOf("clock") >= 0 ? "left" : "center"
    readonly property date today: Time.now
    readonly property string todayIso: Qt.formatDate(today, "yyyy-MM-dd")
    property int year: today.getFullYear()
    property int month: today.getMonth()
    readonly property bool showingToday: todayIso.startsWith(year + "-" + String(month + 1).padStart(2, "0"))
    readonly property var cells: Cal.monthGrid(year, month, Config.calendar.firstDay, todayIso)
    // The day whose events are listed (a click on a day picks it).
    property string picked: todayIso
    readonly property var pickedEvents: Events.on(picked)

    function shift(n) {
        let m = month + n;
        year += Math.floor(m / 12);
        month = ((m % 12) + 12) % 12;
    }
    function goToday() {
        year = today.getFullYear();
        month = today.getMonth();
        picked = todayIso;
    }
    function eventTime(e) {
        if (e.allDay)
            return I18n.t("all day");
        const f = Config.bar.timeFormat.indexOf("h") >= 0 && Config.bar.timeFormat.indexOf("H") < 0 ? "h:mm AP" : "HH:mm";
        const s = new Date(e.start);
        return Qt.formatTime(s, f) + (e.end > e.start ? "–" + Qt.formatTime(new Date(e.end), f) : "");
    }

    screen: pinnedScreen
    namespace: "sxmshell-calendar"
    want: ShellState.calendarOpen
    onDismissed: ShellState.calendarOpen = false
    // Opened by resting on the clock: the panel and the strip up to the bar
    // keep it open.
    hoverName: "calendar"
    hoverZones: [
        { x: panel.x, y: panel.y, width: panel.width, height: panel.height },
        root.barBottom ? { x: panel.x, y: panel.y + panel.height, width: panel.width, height: root.height - panel.y - panel.height } : { x: panel.x, y: 0, width: panel.width, height: panel.y }
    ]
    onOpenChanged: if (open) {
        goToday();
        panel.forceActiveFocus();
        Weather.refresh();
    }

    Elevation {
        target: panel
    }

    Rectangle {
        id: panel
        objectName: "calendarPanel"

        x: root.side === "right" ? parent.width - width - Config.bar.margin : root.side === "left" ? Config.bar.margin : (parent.width - width) / 2
        y: root.barBottom ? root.height - root.edge - height : root.edge
        width: 320
        height: body.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        DripEdge {
            seed: 4
            minIntensity: "full"
            visible: active && !root.barBottom
        }
        border.width: 1
        border.color: Theme.hairline(0.08)
        focus: true
        PopupMotion {
            id: motion
            shown: root.open
            from: root.barBottom ? "bottom" : "top"
            closedScale: 0.96
        }
        opacity: motion.opacity
        scale: motion.scale
        transform: Translate {
            x: motion.x
            y: motion.y
        }
        transformOrigin: root.barBottom ? Item.Bottom : Item.Top


        Keys.onEscapePressed: ShellState.calendarOpen = false
        Keys.onLeftPressed: root.shift(-1)
        Keys.onRightPressed: root.shift(1)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_T) {
                root.goToday();
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            onWheel: wheel => root.shift(wheel.angleDelta.y > 0 ? -1 : 1)
        }

        ColumnLayout {
            id: body

            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            // The time, large, with seconds and the full date.
            ColumnLayout {
                objectName: "clockHeader"
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: Qt.formatTime(root.today, Config.bar.timeFormat.indexOf("h") >= 0 && Config.bar.timeFormat.indexOf("H") < 0 ? "h:mm:ss AP" : "HH:mm:ss")
                    color: Theme.colors.onSurface
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.numeric
                    font.weight: Font.Medium
                }
                StyledText {
                    text: root.today.toLocaleDateString(I18n.locale, "dddd, d MMMM yyyy")
                    color: Theme.colors.onSurfaceVariant
                    font.pixelSize: Theme.font.small
                }
            }
            Hairline {
                Layout.fillWidth: true
            }

            // Month header
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                StyledText {
                    text: I18n.locale.standaloneMonthName(root.month)
                    font.pixelSize: Theme.font.title
                    font.weight: Font.Medium
                }
                Text {
                    text: root.year
                    color: Theme.colors.outline
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.body
                }
                Item {
                    Layout.fillWidth: true
                }
                Text {
                    visible: !root.showingToday
                    text: I18n.t("today")
                    color: Theme.colors.onSurfaceVariant
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.label
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToday()
                    }
                }
                IconButton {
                    icon: "chevron_left"
                    size: Theme.size.controlSm
                    onClicked: root.shift(-1)
                }
                IconButton {
                    icon: "chevron_right"
                    size: Theme.size.controlSm
                    onClicked: root.shift(1)
                }
            }

            // Weekday names, then six weeks.
            GridLayout {
                id: grid

                readonly property bool weeks: Config.calendar.weekNumbers
                Layout.fillWidth: true
                columns: weeks ? 8 : 7
                columnSpacing: 0
                rowSpacing: 2

                Item {
                    visible: grid.weeks
                    implicitWidth: 28
                    implicitHeight: 20
                }
                Repeater {
                    model: Cal.weekdayNames(Config.calendar.firstDay)
                    Text {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: I18n.t(modelData)
                        color: Theme.colors.outline
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.small
                    }
                }

                Repeater {
                    model: 6

                    // One week: optional ISO week number, then seven days.
                    Item {
                        id: week

                        required property int index
                        readonly property var days: root.cells.slice(index * 7, index * 7 + 7)
                        Layout.columnSpan: grid.columns
                        Layout.fillWidth: true
                        implicitHeight: 32

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            Text {
                                visible: grid.weeks
                                Layout.preferredWidth: 28
                                horizontalAlignment: Text.AlignLeft
                                text: {
                                    const p = week.days[3].iso.split("-");
                                    return Cal.isoWeek(Number(p[0]), Number(p[1]) - 1, Number(p[2]));
                                }
                                color: Theme.alpha(Theme.colors.outline, 0.7)
                                font.family: Theme.font.mono
                                font.pixelSize: Theme.font.tiny
                            }

                            Repeater {
                                model: week.days

                                Item {
                                    id: cell

                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    readonly property bool busy: Events.on(modelData.iso).length > 0
                                    readonly property bool isPicked: root.picked === modelData.iso && !modelData.today

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 28
                                        height: 28
                                        radius: 14
                                        color: cell.modelData.today ? Theme.colors.onSurface : "transparent"
                                        border.width: cell.isPicked ? 1 : 0
                                        border.color: Theme.colors.outline
                                    }
                                    Rectangle {
                                        objectName: cell.busy ? "eventDot:" + cell.modelData.iso : ""
                                        visible: cell.busy
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: 1
                                        width: 4
                                        height: 4
                                        radius: 2
                                        color: cell.modelData.inMonth ? Theme.colors.accent : Theme.alpha(Theme.colors.accent, 0.4)
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.picked = cell.modelData.iso
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: cell.modelData.day
                                        font.family: Theme.font.mono
                                        font.pixelSize: Theme.font.body
                                        font.weight: cell.modelData.today ? Font.Medium : Font.Normal
                                        color: cell.modelData.today ? Theme.colors.surface : !cell.modelData.inMonth ? Theme.alpha(Theme.colors.outline, 0.5) : cell.modelData.weekend ? Theme.colors.onSurfaceVariant : Theme.colors.onSurface
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // The picked day's events (only once any calendar has events).
            ColumnLayout {
                objectName: "dayEvents"
                visible: Events.events.length > 0
                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                Hairline {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Theme.spacing.xs
                }
                StyledText {
                    text: root.picked === root.todayIso ? I18n.t("Today") : new Date(root.picked + "T12:00").toLocaleDateString(I18n.locale, "d MMMM, dddd")
                    font.pixelSize: Theme.font.small
                    font.weight: Font.Medium
                    color: Theme.colors.primary
                }
                StyledText {
                    visible: root.pickedEvents.length === 0
                    text: I18n.t("No events")
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.outline
                }
                Repeater {
                    model: root.pickedEvents.slice(0, 5)

                    RowLayout {
                        id: event
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

                        Rectangle {
                            Layout.preferredWidth: 3
                            Layout.fillHeight: true
                            radius: 2
                            color: event.modelData.end < Date.now() ? Theme.colors.outline : Theme.colors.accent
                        }
                        Text {
                            Layout.preferredWidth: 86
                            text: root.eventTime(event.modelData)
                            color: Theme.colors.onSurfaceVariant
                            font.family: Theme.font.mono
                            font.pixelSize: Theme.font.small
                            elide: Text.ElideRight
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: event.modelData.title
                                font.pixelSize: Theme.font.small
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: event.modelData.place !== ""
                                text: event.modelData.place
                                font.pixelSize: Theme.font.tiny
                                color: Theme.colors.outline
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
                StyledText {
                    visible: root.pickedEvents.length > 5
                    text: I18n.t("%1 more", [root.pickedEvents.length - 5])
                    font.pixelSize: Theme.font.tiny
                    color: Theme.colors.outline
                }
            }

            Hairline {
                Layout.fillWidth: true
            }

            // Weather
            Item {
                Layout.fillWidth: true
                implicitHeight: Weather.ready ? weather.implicitHeight : unset.implicitHeight

                RowLayout {
                    id: unset

                    visible: !Weather.ready
                    width: parent.width
                    spacing: Theme.spacing.sm

                    Icon {
                        icon: "partly_cloudy_day"
                        size: 18
                        color: Theme.colors.outline
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: !Weather.configured ? I18n.t("Weather: set a city") : Weather.error !== "" ? I18n.t("Weather: %1", [Weather.error]) : I18n.t("Loading weather")
                        color: Theme.colors.onSurfaceVariant
                        font.pixelSize: Theme.font.small
                    }
                    Text {
                        visible: !Weather.configured
                        text: I18n.t("Settings")
                        color: Theme.colors.onSurface
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.label
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.openSettings("clock")
                        }
                    }
                }

                ColumnLayout {
                    id: weather

                    visible: Weather.ready
                    width: parent.width
                    spacing: Theme.spacing.md

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.md

                        Icon {
                            icon: Weather.now?.icon ?? "cloud"
                            size: 28
                            color: Theme.colors.onSurface
                        }
                        Text {
                            text: (Weather.now?.temp ?? 0) + "°"
                            color: Theme.colors.onSurface
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.figure
                            font.features: ({ "tnum": 1 })
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                text: Weather.now?.label ?? ""
                            }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: Weather.place.toLowerCase() + "  ·  feels " + (Weather.now?.feels ?? 0) + "°"
                                color: Theme.colors.outline
                                font.family: Theme.font.mono
                                font.pixelSize: Theme.font.small
                            }
                        }
                    }

                    // The next three days.
                    Row {
                        id: days

                        Layout.fillWidth: true

                        Repeater {
                            model: (Weather.now?.days ?? []).slice(1, 4)

                            ColumnLayout {
                                id: day

                                required property var modelData
                                width: days.width / 3
                                spacing: 2

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Qt.formatDate(new Date(day.modelData.date + "T12:00"), "ddd").toLowerCase()
                                    color: Theme.colors.outline
                                    font.family: Theme.font.mono
                                    font.pixelSize: Theme.font.small
                                }
                                Icon {
                                    Layout.alignment: Qt.AlignHCenter
                                    icon: day.modelData.icon
                                    size: 18
                                    color: Theme.colors.onSurfaceVariant
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: day.modelData.high + "° " + day.modelData.low + "°"
                                    color: Theme.colors.onSurface
                                    font.family: Theme.font.mono
                                    font.pixelSize: Theme.font.label
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: day.modelData.rain > 0 ? day.modelData.rain + "%" : " "
                                    color: Theme.colors.outline
                                    font.family: Theme.font.mono
                                    font.pixelSize: Theme.font.tiny
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
