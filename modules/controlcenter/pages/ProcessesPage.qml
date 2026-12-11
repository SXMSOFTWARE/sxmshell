pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.core
import "../../../core/Utils.js" as Utils
import "../../../core/Processes.js" as P

// The busiest processes, by CPU or by memory. The user's own processes can
// be ended: the first tap asks, the second sends a polite stop, and one
// that is still there a few seconds later can be forced. The list is read
// only while this page is open.
ColumnLayout {
    id: root

    property string sort: "cpu"
    // The row waiting for a second tap, and the one a stop was sent to.
    property var asking: null
    property var stopped: null
    property bool stubborn: false

    readonly property var rows: sort === "cpu" ? Processes.byCpu : Processes.byMem

    spacing: Theme.spacing.sm

    Component.onCompleted: Processes.acquire()
    Component.onDestruction: Processes.release()

    Connections {
        target: Processes
        function onEnded(pid) {
            root.asking = null;
            stubbornTimer.restart();
        }
    }

    // A stopped process that is still listed after this long gets a force button.
    Timer {
        id: stubbornTimer
        interval: 3000
        onTriggered: root.stubborn = Processes.present(root.stopped)
    }
    // An unanswered question goes away.
    Timer {
        id: askTimer
        interval: 4000
        onTriggered: root.asking = null
    }

    function tap(p) {
        if (root.stubborn && P.same(p, root.stopped)) {
            root.stubborn = false;
            Processes.end(p, true);
            return;
        }
        if (!P.same(p, root.asking)) {
            root.asking = p;
            askTimer.restart();
            return;
        }
        askTimer.stop();
        root.stopped = p;
        root.stubborn = false;
        Processes.end(p, false);
    }

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Processes")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleChip {
            objectName: "processesByCpu"
            Layout.fillWidth: true
            icon: "speed"
            label: I18n.t("CPU")
            active: root.sort === "cpu"
            onToggled: root.sort = "cpu"
        }
        ToggleChip {
            objectName: "processesByMem"
            Layout.fillWidth: true
            icon: "memory"
            label: I18n.t("Memory")
            active: root.sort === "mem"
            onToggled: root.sort = "mem"
        }
    }

    StyledText {
        objectName: "processesStatus"
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.Wrap
        color: Processes.lastError !== "" ? Theme.colors.error : Theme.colors.onSurfaceVariant
        text: Processes.failed ? I18n.t("Couldn't read the process list (it needs python3)") : Processes.lastError !== "" ? I18n.t(Processes.lastError) : !Processes.ready ? I18n.t("Reading processes…") : ""
    }

    Repeater {
        model: root.rows

        ListRow {
            id: row

            required property var modelData
            readonly property bool isAsking: P.same(modelData, root.asking)
            readonly property bool isStubborn: root.stubborn && P.same(modelData, root.stopped)

            objectName: "processRow"
            Layout.fillWidth: true
            icon: modelData.own ? "terminal" : "lock"
            title: modelData.name
            subtitle: row.isAsking ? I18n.t("Tap again to end %1", [modelData.name]) : row.isStubborn ? I18n.t("Still running: tap to force it to quit") : I18n.t("%1 CPU · %2", [Utils.percent(modelData.cpu), Utils.formatBytes(modelData.rss / 1024)])
            active: row.isAsking || row.isStubborn
            busy: P.same(Processes.ending, modelData)
            trailingIcon: modelData.own ? (row.isStubborn ? "dangerous" : row.isAsking ? "check" : "close") : ""
            onTrailingClicked: root.tap(modelData)
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: Processes.ready
        wrapMode: Text.Wrap
        font.pixelSize: Theme.font.small
        color: Theme.colors.outline
        text: I18n.t("CPU is the share of the whole machine. Other users' processes are shown but can't be ended here.")
    }
}
