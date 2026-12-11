pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.components
import qs.integrations
import qs.services
import qs.themes

// Screenshot editor (Super+Shift+S, Print). The focused screen is frozen
// into a picture; drag to pick a region, then draw on it: pen, arrow, box,
// marker, text. Ctrl+C copies the edited region, Ctrl+S saves it, Enter does
// what Settings says (copy and/or save), Ctrl+Z undoes, Esc cancels.
WlrLayershell {
    id: root

    // Built on demand (Performance): opens just after it is built, so the
    // reset in onOpenChanged runs then too.
    property bool _built: false
    Component.onCompleted: Qt.callLater(() => root._built = true)
    readonly property bool open: Screenshot.editing && _built
    readonly property real dpr: screen && screen.devicePixelRatio ? screen.devicePixelRatio : 1

    // The region, in this screen's logical pixels.
    property rect sel: Qt.rect(0, 0, 0, 0)
    readonly property bool hasSel: sel.width >= 4 && sel.height >= 4
    // select | pen | arrow | box | marker | text
    property string tool: "select"
    property int colorIndex: 0
    readonly property var palette: [Theme.colors.error, Theme.colors.accent, Theme.colors.tertiary, Theme.colors.secondary, Theme.colors.onSurface, Theme.colors.surface]
    readonly property color ink: palette[colorIndex]

    // Finished marks and the one being drawn: { type, color, points: [x, y, …] }
    // or { type: "text", color, x, y, text }. Screen coordinates.
    property var shapes: []
    property var draft: null
    // Where a text mark is being typed (null when not).
    property var typing: null

    screen: Quickshell.screens.find(s => s.name === Screenshot.frozenOutput) ?? Compositor.focusedScreen
    namespace: "sxmshell-screenshot-editor"
    visible: open
    color: "transparent"
    layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onOpenChanged: {
        if (open) {
            sel = Qt.rect(0, 0, 0, 0);
            shapes = [];
            draft = null;
            typing = null;
            tool = "select";
            keys.forceActiveFocus();
        }
    }

    function undo() {
        if (typing)
            typing = null;
        else if (shapes.length)
            shapes = shapes.slice(0, -1);
    }

    function commitText() {
        if (typing && textInput.text.trim() !== "")
            shapes = shapes.concat([{ type: "text", color: String(ink), x: typing.x, y: typing.y, text: textInput.text, size: 22 }]);
        typing = null;
        textInput.text = "";
        keys.forceActiveFocus();
    }

    function selectAll() {
        sel = Qt.rect(0, 0, width, height);
    }

    // Grab the region (picture + marks) at the screen's real resolution and
    // hand it to the service: "copy", "save" or "" (as Settings says).
    function finish(how) {
        commitText();
        if (!hasSel)
            selectAll();
        const file = Screenshot.runtimeDir + "/sxmshell-edit.png";
        const size = Qt.size(Math.round(sel.width * dpr), Math.round(sel.height * dpr));
        border.visible = false;
        region.grabToImage(result => {
            border.visible = true;
            if (!result.saveToFile(file)) {
                Screenshot.error = "Could not write " + file;
                return;
            }
            Screenshot.deliver(file, how);
            Screenshot.closeEditor();
        }, size);
    }

    function inSel(x, y) {
        return hasSel && x >= sel.x && y >= sel.y && x <= sel.x + sel.width && y <= sel.y + sel.height;
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier;
            if (event.key === Qt.Key_Escape) {
                if (root.typing)
                    root.typing = null;
                else
                    Screenshot.closeEditor();
            } else if (ctrl && event.key === Qt.Key_C) {
                root.finish("copy");
            } else if (ctrl && event.key === Qt.Key_S) {
                root.finish("save");
            } else if (ctrl && event.key === Qt.Key_Z) {
                root.undo();
            } else if (ctrl && event.key === Qt.Key_A) {
                root.selectAll();
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.finish("");
            } else {
                const t = { "1": "select", "2": "pen", "3": "arrow", "4": "box", "5": "marker", "6": "text" }[event.text];
                if (!t)
                    return;
                root.tool = t;
            }
            event.accepted = true;
        }
    }

    // The frozen screen, dimmed outside the region.
    Image {
        id: frozen
        anchors.fill: parent
        source: Screenshot.frozen ? "file://" + Screenshot.frozen : ""
        cache: false
        smooth: true
        mipmap: true
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.colors.scrim
        opacity: 0.55
    }

    // The region: the picture again, undimmed, with the marks on it. This
    // item is what gets copied.
    Item {
        id: region
        x: root.sel.x
        y: root.sel.y
        width: root.sel.width
        height: root.sel.height
        clip: true
        visible: root.hasSel

        Image {
            x: -root.sel.x
            y: -root.sel.y
            width: root.width
            height: root.height
            source: frozen.source
            cache: false
            smooth: true
            mipmap: true
        }

        Canvas {
            id: canvas
            x: -root.sel.x
            y: -root.sel.y
            width: root.width
            height: root.height
            renderStrategy: Canvas.Cooperative

            Connections {
                target: root
                function onShapesChanged() {
                    canvas.requestPaint();
                }
                function onDraftChanged() {
                    canvas.requestPaint();
                }
            }

            function line(ctx, p) {
                ctx.beginPath();
                ctx.moveTo(p[0], p[1]);
                for (let i = 2; i < p.length; i += 2)
                    ctx.lineTo(p[i], p[i + 1]);
                ctx.stroke();
            }

            function draw(ctx, s) {
                const p = s.points;
                ctx.strokeStyle = s.color;
                ctx.fillStyle = s.color;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.globalAlpha = s.type === "marker" ? 0.35 : 1;
                ctx.lineWidth = s.type === "marker" ? 18 : 4;
                if (s.type === "pen" || s.type === "marker") {
                    line(ctx, p);
                } else if (s.type === "box") {
                    ctx.strokeRect(Math.min(p[0], p[2]), Math.min(p[1], p[3]), Math.abs(p[2] - p[0]), Math.abs(p[3] - p[1]));
                } else if (s.type === "arrow") {
                    const a = Math.atan2(p[3] - p[1], p[2] - p[0]);
                    const head = 18;
                    line(ctx, [p[0], p[1], p[2], p[3]]);
                    ctx.beginPath();
                    ctx.moveTo(p[2], p[3]);
                    ctx.lineTo(p[2] - head * Math.cos(a - 0.45), p[3] - head * Math.sin(a - 0.45));
                    ctx.lineTo(p[2] - head * Math.cos(a + 0.45), p[3] - head * Math.sin(a + 0.45));
                    ctx.closePath();
                    ctx.fill();
                }
                ctx.globalAlpha = 1;
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                for (const s of root.shapes)
                    if (s.type !== "text")
                        draw(ctx, s);
                if (root.draft)
                    draw(ctx, root.draft);
            }
        }

        Repeater {
            model: root.shapes.filter(s => s.type === "text")

            Text {
                required property var modelData
                x: modelData.x - root.sel.x
                y: modelData.y - root.sel.y
                text: modelData.text
                color: modelData.color
                font.family: Theme.font.family
                font.pixelSize: modelData.size
                font.weight: Font.DemiBold
                style: Text.Outline
                styleColor: Theme.alpha(Theme.colors.scrim, 0.6)
            }
        }
    }

    // Region outline (left out of the copy).
    Rectangle {
        id: border
        x: root.sel.x - 1
        y: root.sel.y - 1
        width: root.sel.width + 2
        height: root.sel.height + 2
        visible: root.hasSel
        color: "transparent"
        border.width: 1
        border.color: Theme.colors.accent
    }

    Text {
        x: root.sel.x
        y: root.sel.y - height - 6 >= 0 ? root.sel.y - height - 6 : root.sel.y + 6
        visible: root.hasSel
        text: Math.round(root.sel.width * root.dpr) + " × " + Math.round(root.sel.height * root.dpr)
        color: Theme.colors.onSurface
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        style: Text.Outline
        styleColor: Theme.alpha(Theme.colors.scrim, 0.7)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: root.tool === "text" ? Qt.IBeamCursor : (root.tool === "select" && root.inSel(mouseX, mouseY)) ? Qt.SizeAllCursor : Qt.CrossCursor
        hoverEnabled: true

        property string mode: ""
        property real ax: 0
        property real ay: 0
        property rect start

        onPressed: m => {
            if (root.typing)
                root.commitText();
            const inside = root.inSel(m.x, m.y);
            if (root.tool !== "select" && inside) {
                if (root.tool === "text") {
                    root.typing = { x: m.x, y: m.y - 14 };
                    textInput.forceActiveFocus();
                    mode = "";
                    return;
                }
                root.draft = { type: root.tool, color: String(root.ink), points: [m.x, m.y, m.x, m.y] };
                mode = "draw";
            } else if (root.tool === "select" && inside) {
                mode = "move";
                start = root.sel;
            } else {
                // Outside the region (or nothing picked yet): a new region.
                mode = "region";
                root.sel = Qt.rect(m.x, m.y, 0, 0);
            }
            ax = m.x;
            ay = m.y;
        }
        onPositionChanged: m => {
            if (!pressed)
                return;
            if (mode === "region") {
                root.sel = Qt.rect(Math.min(ax, m.x), Math.min(ay, m.y), Math.abs(m.x - ax), Math.abs(m.y - ay));
            } else if (mode === "move") {
                const nx = Math.max(0, Math.min(root.width - start.width, start.x + m.x - ax));
                const ny = Math.max(0, Math.min(root.height - start.height, start.y + m.y - ay));
                root.sel = Qt.rect(nx, ny, start.width, start.height);
            } else if (mode === "draw" && root.draft) {
                const d = root.draft;
                const p = d.type === "pen" || d.type === "marker" ? d.points.concat([m.x, m.y]) : [d.points[0], d.points[1], m.x, m.y];
                root.draft = Object.assign({}, d, { points: p });
            }
        }
        onReleased: {
            if (mode === "draw" && root.draft) {
                const p = root.draft.points;
                if (Math.abs(p[p.length - 2] - p[0]) + Math.abs(p[p.length - 1] - p[1]) > 2 || root.draft.type === "pen" || root.draft.type === "marker")
                    root.shapes = root.shapes.concat([root.draft]);
                root.draft = null;
            }
            mode = "";
        }
    }

    // Text being typed.
    TextInput {
        id: textInput
        visible: root.typing !== null
        x: root.typing ? root.typing.x : 0
        y: root.typing ? root.typing.y : 0
        width: Math.max(40, contentWidth + 8)
        color: root.ink
        font.family: Theme.font.family
        font.pixelSize: 22
        font.weight: Font.DemiBold
        cursorVisible: visible
        onAccepted: root.commitText()
        Keys.onEscapePressed: {
            root.typing = null;
            text = "";
            keys.forceActiveFocus();
        }
    }

    // Hint before anything is picked.
    Rectangle {
        anchors.centerIn: parent
        visible: !root.hasSel && !mouse.pressed
        width: hint.implicitWidth + Theme.spacing.lg * 2
        height: hint.implicitHeight + Theme.spacing.md * 2
        radius: Theme.shape.large
        color: Theme.colors.popup
        StyledText {
            id: hint
            anchors.centerIn: parent
            text: I18n.t("Drag to pick a region · Ctrl+A whole screen · Esc cancel")
        }
    }

    // Tools, under the region (or above it when there is no room).
    Rectangle {
        id: toolbar
        objectName: "screenshotToolbar"
        visible: root.hasSel && !mouse.pressed
        readonly property real below: root.sel.y + root.sel.height + Theme.spacing.sm
        x: Math.max(Theme.spacing.sm, Math.min(root.width - width - Theme.spacing.sm, root.sel.x + (root.sel.width - width) / 2))
        y: below + height <= root.height - Theme.spacing.sm ? below : Math.max(Theme.spacing.sm, root.sel.y - height - Theme.spacing.sm)
        width: bar.implicitWidth + Theme.spacing.sm * 2
        height: bar.implicitHeight + Theme.spacing.sm * 2
        radius: Theme.shape.large
        color: Theme.colors.popup
        border.width: 1
        border.color: Theme.hairline(0.08)

        MouseArea {
            anchors.fill: parent
        }

        Row {
            id: bar
            anchors.centerIn: parent
            spacing: Theme.spacing.xs

            Repeater {
                model: [
                    { id: "select", icon: "crop", tip: I18n.t("Region (1)") },
                    { id: "pen", icon: "edit", tip: I18n.t("Pen (2)") },
                    { id: "arrow", icon: "north_east", tip: I18n.t("Arrow (3)") },
                    { id: "box", icon: "crop_square", tip: I18n.t("Box (4)") },
                    { id: "marker", icon: "ink_highlighter", tip: I18n.t("Marker (5)") },
                    { id: "text", icon: "title", tip: I18n.t("Text (6)") }
                ]
                IconButton {
                    required property var modelData
                    size: Theme.size.control
                    icon: modelData.icon
                    tooltip: modelData.tip
                    toggled: root.tool === modelData.id
                    onClicked: root.tool = modelData.id
                }
            }

            Rectangle {
                width: 1
                height: 20
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.alpha(Theme.colors.onSurface, 0.1)
            }

            Repeater {
                model: root.palette.length
                Rectangle {
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    radius: 10
                    color: root.palette[index]
                    border.width: root.colorIndex === index ? 2 : 1
                    border.color: root.colorIndex === index ? Theme.colors.onSurface : Theme.hairline(0.2)
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.colorIndex = parent.index
                    }
                }
            }

            Rectangle {
                width: 1
                height: 20
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.alpha(Theme.colors.onSurface, 0.1)
            }

            IconButton {
                size: Theme.size.control
                icon: "undo"
                tooltip: I18n.t("Undo (Ctrl+Z)")
                onClicked: root.undo()
            }
            IconButton {
                size: Theme.size.control
                icon: "content_copy"
                tooltip: I18n.t("Copy (Ctrl+C)")
                onClicked: root.finish("copy")
            }
            IconButton {
                size: Theme.size.control
                icon: "save"
                tooltip: I18n.t("Save (Ctrl+S)")
                onClicked: root.finish("save")
            }
            IconButton {
                size: Theme.size.control
                icon: "close"
                tooltip: I18n.t("Cancel (Esc)")
                onClicked: Screenshot.closeEditor()
            }
        }
    }
}
