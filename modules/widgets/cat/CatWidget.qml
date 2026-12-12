pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.components.mascot
import qs.core
import qs.services
import qs.themes
import "../../../core/CatPet.js" as Pet
import "../../../components/mascot/CatPaths.js" as CatPaths

// The SxM cat on the desktop, a small pet. It breathes, blinks and twitches
// an ear now and then, follows the pointer with its eyes, purrs and hops
// when you click it, says something (a meow every few clicks, how many
// notifications wait), naps at night and on Do Not Disturb, and bobs its
// head while music plays. Its mood comes from core/CatPet.js. Every move
// stops when animations are off or paused (game mode), so a still cat
// costs nothing.
Item {
    id: root

    property var settings: ({ name: "", bubbles: true, showUnread: true, sleepAtNight: true, accent: false })
    property string instanceId: ""
    property bool locked: false

    implicitWidth: 180
    implicitHeight: 200

    readonly property bool moving: Theme.anim.running && root.visible
    readonly property int unread: Notifications.unread
    property bool hovered: hover.containsMouse
    property bool petted: false
    property int clicks: 0
    readonly property string mood: Pet.mood({
        petted: petted,
        loading: CatMoments.loading,
        hovered: hovered,
        sleepAtNight: settings.sleepAtNight !== false,
        hour: Time.now.getHours(),
        dnd: Notifications.dnd,
        batteryPct: Power.hasBattery ? Power.percentage * 100 : -1,
        charging: Power.charging,
        playing: Media.playing,
        unread: settings.showUnread !== false ? unread : 0
    })
    readonly property bool sleeping: mood === "sleepy"

    // --- the cat ---------------------------------------------------------
    Item {
        id: body
        readonly property real aspect: CatPaths.viewBox.w / CatPaths.viewBox.h
        width: cat.width
        height: cat.height
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(root.height * 0.06) - hop.y

        // Breathing, slower while it sleeps; a nod to the beat with music.
        property real breath: 0
        property real nod: 0
        transform: [
            Scale {
                origin.x: body.width / 2
                origin.y: body.height
                yScale: 1 + body.breath * (root.sleeping ? 0.035 : 0.02)
                xScale: 1 - body.breath * 0.008
            },
            Rotation {
                origin.x: body.width / 2
                origin.y: body.height
                angle: body.nod * 3
            }
        ]

        Mascot {
            id: cat
            size: Pet.size(root.width, root.height, body.aspect)
            mood: root.mood
            count: root.settings.showUnread !== false ? root.unread : 0
            dripping: CatMoments.loading
            accentColor: Theme.colors.accent
            bodyColor: root.settings.accent ? Theme.colors.accent : Theme.colors.onSurface
        }

        SequentialAnimation on breath {
            running: root.moving
            loops: Animation.Infinite
            NumberAnimation { to: 1; duration: Theme.duration(root.sleeping ? 2200 : 1600); easing.type: Easing.InOutSine } // motion-ok: the cat moves like a cat
            NumberAnimation { to: 0; duration: Theme.duration(root.sleeping ? 2600 : 1800); easing.type: Easing.InOutSine } // motion-ok: the cat moves like a cat
        }
        SequentialAnimation on nod {
            running: root.moving && Media.playing && !root.sleeping
            loops: Animation.Infinite
            onRunningChanged: if (!running)
                body.nod = 0
            NumberAnimation { to: 1; duration: Theme.duration(260); easing.type: Easing.OutSine } // motion-ok: the cat moves like a cat
            NumberAnimation { to: -1; duration: Theme.duration(520); easing.type: Easing.InOutSine } // motion-ok: the cat moves like a cat
            NumberAnimation { to: 0; duration: Theme.duration(260); easing.type: Easing.InSine } // motion-ok: the cat moves like a cat
        }
    }

    // A soft shadow under it.
    Rectangle {
        width: cat.width * 0.7 * (1 - hop.y / -40 * 0.3)
        height: Math.max(3, cat.width * 0.08)
        radius: height / 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - Math.round(root.height * 0.06) - height / 2
        color: Qt.rgba(0, 0, 0, 0.28)
        z: -1
    }

    // The hop when you click it.
    QtObject {
        id: hop
        property real y: 0
    }
    SequentialAnimation {
        id: hopAnim
        NumberAnimation { target: hop; property: "y"; to: -Math.max(8, cat.height * 0.12); duration: Theme.duration(160); easing.type: Easing.OutQuad } // motion-ok: the cat moves like a cat
        NumberAnimation { target: hop; property: "y"; to: 0; duration: Theme.duration(260); easing.type: Easing.OutBounce } // motion-ok: the cat moves like a cat
    }

    // Small moves at random: a blink most times, sometimes an ear.
    Timer {
        id: idle
        running: root.moving && !root.sleeping
        interval: Pet.nextMove(Math.random())
        repeat: true
        onTriggered: {
            interval = Pet.nextMove(Math.random());
            const r = Math.random();
            if (r < 0.65)
                cat.blink();
            else
                cat.twitchEar(r < 0.82 ? "left" : "right");
        }
    }

    // Zzz while it naps.
    Repeater {
        model: root.sleeping && root.moving ? 3 : 0
        StyledText {
            id: z
            required property int index
            property real t: 0
            text: "z"
            font.pixelSize: Math.max(10, cat.width * (0.16 + z.index * 0.05))
            font.weight: Font.Medium
            color: Theme.colors.onSurfaceVariant
            x: root.width / 2 + cat.width * 0.25 + t * cat.width * 0.25
            y: root.height - cat.height * 0.95 - t * cat.height * 0.45
            opacity: t < 0.15 ? t / 0.15 : 1 - (t - 0.15) / 0.85
            SequentialAnimation on t {
                loops: Animation.Infinite
                PauseAnimation { duration: z.index * 900 }
                NumberAnimation { from: 0; to: 1; duration: 2700 }
            }
        }
    }

    // --- speech bubble -----------------------------------------------------
    property string bubble: ""
    Rectangle {
        id: bubbleBox
        objectName: "catBubble"
        visible: opacity > 0
        opacity: root.bubble !== "" ? 1 : 0
        scale: root.bubble !== "" ? 1 : 0.85
        transformOrigin: Item.Bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: body.top
        anchors.bottomMargin: Theme.spacing.xs
        width: Math.min(root.width - 8, said.implicitWidth + 2 * Theme.spacing.md)
        height: said.implicitHeight + 2 * Theme.spacing.xs
        radius: height / 2
        color: Theme.colors.popup
        border.width: 1
        border.color: Theme.hairline(0.1)
        Behavior on opacity {
            NumberAnimation { duration: Theme.anim.fast }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.anim.fast; easing.type: Easing.OutBack } // motion-ok: the cat moves like a cat
        }
        StyledText {
            id: said
            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width - 8 - 2 * Theme.spacing.md)
            text: root.bubble
            font.pixelSize: Theme.font.small
            horizontalAlignment: Text.AlignHCenter
        }
    }
    Timer {
        id: bubbleOff
        interval: 2600
        onTriggered: root.bubble = ""
    }
    Timer {
        id: pettedOff
        interval: 1800
        onTriggered: root.petted = false
    }

    // Its name under it, if it has one.
    StyledText {
        visible: (root.settings.name ?? "") !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        text: root.settings.name ?? ""
        font.pixelSize: Theme.font.small
        color: Theme.colors.onSurfaceVariant
    }

    function pet() {
        clicks++;
        const wasSleeping = sleeping;
        petted = true;
        pettedOff.restart();
        if (Theme.anim.enabled)
            hopAnim.restart();
        if (settings.bubbles !== false) {
            bubble = Pet.say(clicks, { sleeping: wasSleeping, unread: settings.showUnread !== false ? unread : 0 }, s => I18n.t(s));
            bubbleOff.restart();
        }
    }

    MouseArea {
        id: hover
        objectName: "catArea"
        anchors.fill: body
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onClicked: root.pet()
        onPositionChanged: mouse => {
            cat.lookAt = Qt.point(Math.max(-1, Math.min(1, (mouse.x / width) * 2 - 1)), Math.max(-1, Math.min(1, (mouse.y / height) * 2 - 1)));
        }
        onExited: cat.lookAt = Qt.point(0, 0)
    }
}
