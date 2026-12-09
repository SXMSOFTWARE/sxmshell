import QtQuick
import Quickshell
import qs.core
import qs.services

// Control center history grouped by app: Discord's three messages fold
// under one header until expanded. A message with inline reply gets a
// reply field; replying sends the text and takes the popup away.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 1300
    property var chat: null

    property Timer send: Timer {
        interval: 300
        running: StubDesktop.notificationServer && StubDesktop.notificationServer.seeded
        onTriggered: {
            StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Mert", body: "akşam lan party var mı" });
            StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Ece", body: "ekran görüntüsü aracı da gelmiş 👀" });
            root.chat = StubDesktop.notify({ appName: "Signal", appIcon: "signal", summary: "Annem", body: "Yemek hazır, gel.", hasInlineReply: true, inlineReplyPlaceholder: "Reply to Annem" });
        }
    }
    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            const g = Notifications.groups;
            const discord = g.find(x => x.app === "Discord");
            if (!discord || discord.items.length !== 3)
                return console.warn("Discord group:", discord ? discord.items.length : "none");
            if (g[0].app !== "Signal")
                console.warn("newest group first:", g[0].app);
            if (Notifications.isExpanded("Discord"))
                console.warn("groups start collapsed");
            Notifications.toggleGroup("Discord");
            if (!Notifications.isExpanded("Discord"))
                console.warn("toggle did not expand");
            if (Notifications.popups.indexOf(root.chat) < 0)
                return console.warn("reply popup not shown");
            Notifications.reply(root.chat, "Geliyorum");
            if (root.chat.repliedWith !== "Geliyorum")
                console.warn("reply not sent:", root.chat.repliedWith);
            if (Notifications.popups.indexOf(root.chat) >= 0)
                console.warn("popup stayed after replying");
        }
    }
    property Timer open: Timer {
        interval: 1000
        running: true
        onTriggered: {
            root.checked = true;
            ShellState.toggleControlCenter();
        }
    }

    function run() {
    }
}
