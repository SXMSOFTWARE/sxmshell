import QtQuick
import qs.services

// A song stops at once and cava keeps printing its last frame: the bars
// fall to rest instead of staying at that height, and follow the sound
// again as soon as it moves.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 2200
    property int finishAt: 2600
    readonly property string frame: "37;51;64;73;76;73;63;49;35;22;15;16;24;38;56;73;86;92;91;81;66;49;32;19;13;13;18;27;38;46;51;52;48;40;31;21;13;8;5;5;6;9;11;13;14;13;11;9;"

    function run() {
        Cava.acquire();
    }

    // The same frame over and over (a stopped input).
    property Timer held: Timer {
        interval: 400
        running: true
        onTriggered: {
            for (let i = 0; i < 20; i++)
                Cava.feed(root.frame);
            if (!Cava.stale)
                console.warn("a frame held for 20 frames is not treated as stuck");
        }
    }
    property Timer fell: Timer {
        interval: 1500
        running: true
        onTriggered: {
            if (!Cava.silent)
                console.warn("the bars did not fall after the sound stopped:", JSON.stringify(Cava.levels.slice(0, 6)));
            // Sound again: the bars follow it at once.
            Cava.feed("10;20;30;40;");
            Cava.feed("40;30;20;10;");
            if (Cava.stale || Cava.silent)
                console.warn("the bars did not follow the sound again");
        }
    }
    property Timer done: Timer {
        interval: 2000
        running: true
        onTriggered: {
            root.checked = true;
            Cava.release();
        }
    }
}
