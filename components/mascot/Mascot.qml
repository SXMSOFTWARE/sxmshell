pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.themes
import "CatPaths.js" as Cat
import "../../core/Moments.js" as Moments

// The SxM cat: vector, theme-coloured, with moods and short one-shot
// animations. It runs no timers of its own; whoever owns it decides when
// to call blink() / twitchEar() / drip() (see services/CatMoments.qml), so
// an idle cat costs nothing.
//
//   Mascot { size: 48; mood: "curious"; count: 2 }
Item {
    id: root

    property real size: 48
    // idle | curious | sleepy | tired | happy | alert
    property string mood: "idle"
    // Unread badge in the left eye ("+N", "9+"); 0 hides it.
    property int count: 0
    // Where the pupils look, -1..1 on each axis.
    property point lookAt: Qt.point(0, 0)
    // Keep dripping while true (loading).
    property bool dripping: false
    property bool animated: Theme.anim.enabled
    property color bodyColor: Theme.colors.onSurface
    property color eyeColor: Theme.colors.surface
    property color accentColor: Theme.colors.accent

    readonly property real k: size / Cat.viewBox.h
    readonly property string badge: Moments.badgeText(count)

    // --- animated internals (viewBox units / degrees) ----------------------
    readonly property real moodLid: mood === "sleepy" || mood === "happy" ? 1 : mood === "tired" ? 0.5 : 0
    property real blinkLid: 0
    readonly property real lid: Math.max(moodLid, blinkLid)
    readonly property real moodEar: mood === "tired" ? -12 : mood === "alert" ? 6 : 0
    property real twitchL: 0
    property real twitchR: 0
    readonly property real pupilScaleX: mood === "curious" ? 1.9 : mood === "alert" ? 0.6 : 1
    readonly property real pupilScaleY: mood === "curious" ? 1.15 : 1
    property real dripStretch: 1
    property real dotFall: 0
    property real dotOpacity: 1
    property real badgePop: count > 0 ? 1 : 0

    function ms(v) {
        return animated ? Theme.duration(v) : 0;
    }

    function blink() {
        if (animated && moodLid < 1)
            blinkAnim.restart();
    }

    function twitchEar(side) {
        if (!animated)
            return;
        if (side === "right")
            twitchRAnim.restart();
        else
            twitchLAnim.restart();
    }

    function drip() {
        if (animated && !dripAnim.running)
            dripAnim.restart();
    }

    function peekCount(n) {
        count = n;
        if (animated)
            popAnim.restart();
    }

    implicitWidth: size * Cat.viewBox.w / Cat.viewBox.h
    implicitHeight: size
    width: implicitWidth
    height: implicitHeight

    Behavior on lookAt {
        enabled: root.animated
        PropertyAnimation {
            duration: root.ms(160)
        }
    }

    SequentialAnimation {
        id: blinkAnim
        NumberAnimation {
            target: root
            property: "blinkLid"
            to: 1
            duration: root.ms(80)
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: root
            property: "blinkLid"
            to: 0
            duration: root.ms(110)
            easing.type: Easing.OutQuad
        }
    }

    SequentialAnimation {
        id: twitchLAnim
        NumberAnimation { target: root; property: "twitchL"; to: -14; duration: root.ms(70) }
        NumberAnimation { target: root; property: "twitchL"; to: 5; duration: root.ms(90) }
        NumberAnimation { target: root; property: "twitchL"; to: 0; duration: root.ms(120); easing.type: Easing.OutBack }
    }

    SequentialAnimation {
        id: twitchRAnim
        NumberAnimation { target: root; property: "twitchR"; to: 14; duration: root.ms(70) }
        NumberAnimation { target: root; property: "twitchR"; to: -5; duration: root.ms(90) }
        NumberAnimation { target: root; property: "twitchR"; to: 0; duration: root.ms(120); easing.type: Easing.OutBack }
    }

    SequentialAnimation {
        id: dripAnim
        loops: root.dripping ? Animation.Infinite : 1
        ParallelAnimation {
            NumberAnimation { target: root; property: "dripStretch"; to: 1.18; duration: root.ms(420); easing.type: Easing.InOutSine }
            NumberAnimation { target: root; property: "dotFall"; to: 12; duration: root.ms(420); easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "dotOpacity"; to: 0; duration: root.ms(420); easing.type: Easing.InQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "dripStretch"; to: 1; duration: root.ms(360); easing.type: Easing.OutBack }
            SequentialAnimation {
                PropertyAction { target: root; property: "dotFall"; value: -3 }
                NumberAnimation { target: root; property: "dotFall"; to: 0; duration: root.ms(360) }
            }
            NumberAnimation { target: root; property: "dotOpacity"; to: 1; duration: root.ms(360) }
        }
    }

    onDrippingChanged: if (dripping) drip()

    NumberAnimation {
        id: popAnim
        target: root
        property: "badgePop"
        from: 0
        to: 1
        duration: root.ms(320)
        easing.type: Easing.OutBack
        easing.overshoot: 2.2
    }

    onCountChanged: if (count <= 0) badgePop = 0; else if (!popAnim.running) badgePop = 1

    // All drawing happens in viewBox units, scaled once.
    Item {
        id: canvas

        width: Cat.viewBox.w
        height: Cat.viewBox.h
        scale: root.k
        transformOrigin: Item.TopLeft

        component Part: Shape {
            id: part

            property string d
            property color fill: root.bodyColor

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: part.fill
                strokeWidth: -1
                strokeColor: "transparent"
                PathSvg {
                    path: part.d
                }
            }
        }

        Part {
            d: Cat.parts.earL
            transform: Rotation {
                origin.x: Cat.earPivotL.x
                origin.y: Cat.earPivotL.y
                angle: root.moodEar + root.twitchL
                Behavior on angle {
                    enabled: root.animated && !twitchLAnim.running
                    NumberAnimation { duration: root.ms(240) }
                }
            }
        }
        Part {
            d: Cat.parts.earR
            transform: Rotation {
                origin.x: Cat.earPivotR.x
                origin.y: Cat.earPivotR.y
                angle: -root.moodEar + root.twitchR
                Behavior on angle {
                    enabled: root.animated && !twitchRAnim.running
                    NumberAnimation { duration: root.ms(240) }
                }
            }
        }
        Part {
            d: Cat.parts.head
        }
        Part {
            d: Cat.parts.dripMain
            transform: Scale {
                origin.y: 80
                yScale: root.dripStretch
            }
        }
        Part {
            d: Cat.parts.dripSide
        }
        Part {
            d: Cat.parts.dripDot
            opacity: root.dotOpacity
            transform: Translate {
                y: root.dotFall
            }
        }
        Part {
            d: Cat.parts.nose
            fill: root.eyeColor
        }

        // Eyes: the hole, the pupil, then the lid closing over them.
        component Eye: Item {
            id: eye

            property string d
            property var pupil
            property bool badgeEye: false
            readonly property var box: Cat.bbox(d)

            anchors.fill: parent

            Part {
                d: eye.d
                fill: root.eyeColor
            }

            Rectangle {
                visible: !(eye.badgeEye && root.badge !== "")
                width: eye.pupil.rx * 2 * root.pupilScaleX
                height: eye.pupil.ry * 2 * root.pupilScaleY
                radius: width / 2
                x: eye.pupil.cx - width / 2 + root.lookAt.x * 4
                y: eye.pupil.cy - height / 2 + root.lookAt.y * 2.5
                color: root.bodyColor
                Behavior on width {
                    enabled: root.animated
                    NumberAnimation { duration: root.ms(200) }
                }
                Behavior on height {
                    enabled: root.animated
                    NumberAnimation { duration: root.ms(200) }
                }
            }

            Text {
                visible: eye.badgeEye && root.badge !== ""
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: (eye.box.x0 + eye.box.x1) / 2 - Cat.viewBox.w / 2
                anchors.verticalCenterOffset: (eye.box.y0 + eye.box.y1) / 2 - Cat.viewBox.h / 2
                text: root.badge
                color: root.accentColor
                font.family: Theme.font.family
                font.weight: Font.Black
                font.pixelSize: root.badge.length > 2 ? 13 : 16
                scale: root.badgePop
            }

            // Lid: body-coloured, slides down from the top of the eye. It is
            // clipped to the eye's box; outside the ellipse it lies on the
            // (same-coloured) head, so it reads as an eye-shaped lid.
            Item {
                x: eye.box.x0 - 1
                y: eye.box.y0 - 1
                width: eye.box.x1 - eye.box.x0 + 2
                height: eye.box.y1 - eye.box.y0 + 2
                clip: true

                Rectangle {
                    width: parent.width
                    height: parent.height * root.lid
                    color: root.bodyColor
                    Behavior on height {
                        enabled: root.animated && !blinkAnim.running
                        NumberAnimation { duration: root.ms(220) }
                    }
                }
            }

            // Closed eye: a curve (sleepy, ^ when happy).
            Shape {
                anchors.fill: parent
                visible: root.lid > 0.97
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    id: curve

                    fillColor: "transparent"
                    strokeColor: root.eyeColor
                    strokeWidth: 3
                    capStyle: ShapePath.RoundCap
                    readonly property real cx: (eye.box.x0 + eye.box.x1) / 2
                    readonly property real cy: (eye.box.y0 + eye.box.y1) / 2
                    readonly property real hw: (eye.box.x1 - eye.box.x0) * 0.36
                    readonly property real bend: root.mood === "happy" ? -8 : 5
                    startX: cx - hw
                    startY: cy
                    PathQuad {
                        x: curve.cx + curve.hw
                        y: curve.cy
                        controlX: curve.cx
                        controlY: curve.cy + curve.bend
                    }
                }
            }
        }

        Eye {
            d: Cat.parts.eyeL
            pupil: Cat.pupilL
            badgeEye: true
        }
        Eye {
            d: Cat.parts.eyeR
            pupil: Cat.pupilR
        }

        // Sleeping "z".
        Text {
            id: zzz

            property real rise: 0

            visible: root.mood === "sleepy"
            x: 80
            y: 14 - rise
            opacity: rise > 0 ? 1 - rise / 16 : 0.9
            text: "z"
            color: root.bodyColor
            font.family: Theme.font.family
            font.weight: Font.Bold
            font.pixelSize: 16

            NumberAnimation on rise {
                running: root.animated && root.mood === "sleepy"
                from: 0
                to: 14
                duration: root.ms(1600)
                easing.type: Easing.OutSine
            }
        }
    }
}
