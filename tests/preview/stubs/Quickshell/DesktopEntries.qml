pragma Singleton
import QtQuick
QtObject {
    function app(id, name, icon, cats, generic, comment) {
        return { id: id, name: name, icon: icon, categories: cats, genericName: generic || "", comment: comment || "", keywords: [], noDisplay: false, runInTerminal: false, command: [id], startupClass: "",
            execute: function () { console.log("[stub] launch", id); } };
    }
    property QtObject applications: QtObject {
        property var values: [
            app("firefox", "Firefox", "firefox", ["Network"], "Web Browser", "Browse the World Wide Web"),
            app("kitty", "kitty", "kitty", ["System"], "Terminal emulator", "Fast, feature-rich, GPU based terminal"),
            app("org.gnome.Nautilus", "Files", "org.gnome.Nautilus", ["System", "Utility"], "File Manager", "Access and organize files"),
            app("code", "Visual Studio Code", "visual-studio-code", ["Development"], "Text Editor", "Code Editing. Redefined."),
            app("spotify", "Spotify", "spotify", ["AudioVideo"], "Music Player", "Listen to music"),
            app("discord", "Discord", "discord", ["Network"], "Chat", "All-in-one voice and text chat"),
            app("steam", "Steam", "steam", ["Game"], "Game launcher", "Application for managing and playing games"),
            app("gimp", "GNU Image Manipulation Program", "gimp", ["Graphics"], "Image Editor", "Create images and edit photographs"),
            app("obs", "OBS Studio", "com.obsproject.Studio", ["AudioVideo"], "Streaming", "Free and Open Source Streaming/Recording Software"),
            app("libreoffice-writer", "LibreOffice Writer", "libreoffice-writer", ["Office"], "Word Processor", "Create and edit text"),
            app("btop", "btop++", "btop", ["System"], "System Monitor", "Resource monitor"),
            app("pavucontrol", "Volume Control", "multimedia-volume-control", ["AudioVideo", "Settings"], "Volume Control", "Adjust the volume level"),
            app("thunderbird", "Thunderbird", "thunderbird", ["Network", "Office"], "Mail Client", "Send and receive mail")
        ]
    }
    function byId(id) {
        return applications.values.find(a => a.id === id) ?? null;
    }
}
