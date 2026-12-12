pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts
import "../../core/Cellar.js" as CJ

// The cellar's settings: Windows, Wine, environment, DLLs, drives, Wine
// versions, and copying or deleting the cellar.
Flickable {
    id: root

    signal ask(string title, string text, string button, var action)
    signal prompt(string title, string label, string initial, string button, var action)

    readonly property var s: Cellar.settings
    readonly property var o: s ? s.options : ({})
    readonly property var c: Cellar.cellar
    property string source: "kron4ek"

    clip: true
    contentWidth: width
    contentHeight: column.implicitHeight + Theme.spacing.xl
    boundsBehavior: Flickable.StopAtBounds

    ColumnLayout {
        id: column
        width: Math.min(root.width, 860)
        spacing: Theme.spacing.xl

        StyledText {
            visible: !root.s
            text: I18n.t("Reading the settings…")
            color: Theme.colors.outline
        }

        Section {
            title: I18n.t("This cellar")
            visible: root.c !== null

            SettingRow {
                label: I18n.t("Name")
                Field {
                    width: 260
                    text: root.c ? root.c.name : ""
                    onCommitted: t => {
                        if (t.trim())
                            Cellar.rename(root.c.id, t.trim());
                    }
                }
            }
            SettingRow {
                label: I18n.t("Colour")
                Row {
                    spacing: Theme.spacing.xs
                    Repeater {
                        model: CJ.PALETTE
                        Rectangle {
                            id: sw
                            required property string modelData
                            width: 24
                            height: 24
                            radius: 12
                            color: modelData
                            border.width: CJ.color(root.c) === modelData ? 3 : 0
                            border.color: Theme.colors.onSurface
                            StateLayer {
                                onClicked: Cellar.set("color", sw.modelData)
                            }
                        }
                    }
                }
            }
            SettingRow {
                label: I18n.t("Folder")
                description: root.c ? root.c.prefix : ""
                IconButton {
                    icon: "folder_open"
                    tooltip: I18n.t("Open the folder")
                    onClicked: Cellar.openFolder(root.c.prefix)
                }
            }
        }

        Section {
            title: I18n.t("Windows")
            visible: root.s !== null

            SettingRow {
                label: I18n.t("Windows version")
                description: I18n.t("What programs are told they run on")
                Dropdown {
                    objectName: "winver"
                    width: 200
                    mono: false
                    options: CJ.WINVERS.map(w => w.id)
                    value: root.s ? root.s.winver : ""
                    label: v => CJ.winverLabel(v)
                    onPicked: v => Cellar.set("winver", v)
                }
            }
            SettingRow {
                label: I18n.t("Screen scaling")
                description: I18n.t("Bigger text and controls in Windows programs (DPI)")
                Choice {
                    options: [
                        { id: "96", label: "100%" },
                        { id: "120", label: "125%" },
                        { id: "144", label: "150%" },
                        { id: "192", label: "200%" }
                    ]
                    value: root.s ? String(root.s.dpi) : "96"
                    onPicked: id => Cellar.set("dpi", Number(id))
                }
            }
            SettingRow {
                label: I18n.t("Sound")
                description: I18n.t("PulseAudio also works through PipeWire")
                Choice {
                    options: [
                        { id: "pulse", label: "PulseAudio" },
                        { id: "alsa", label: "ALSA" },
                        { id: "", label: I18n.t("Wine picks") }
                    ]
                    value: root.s ? root.s.audio : ""
                    onPicked: id => Cellar.set("audio", id)
                }
            }
            SettingRow {
                label: I18n.t("Window system")
                description: I18n.t("X11 works best with most programs. Wine's Wayland driver is still incomplete; programs in this cellar stop when it changes")
                Choice {
                    objectName: "graphics"
                    options: [
                        { id: "x11", label: "X11" },
                        { id: "wayland", label: I18n.t("Wayland (experimental)") }
                    ]
                    value: root.s ? (root.s.graphics || "x11") : "x11"
                    onPicked: id => Cellar.set("graphics", id)
                }
            }
            SettingRow {
                label: I18n.t("Crash pop-ups")
                description: I18n.t("Wine's own window when a program crashes")
                Switch {
                    checked: root.s ? root.s.crashDialog : false
                    onClicked: Cellar.set("crashDialog", !checked)
                }
            }
            SettingRow {
                label: I18n.t("Smooth fonts")
                description: I18n.t("Sharper text, like on Windows")
                Switch {
                    checked: root.s ? root.s.smoothing : false
                    onClicked: Cellar.set("smoothing", !checked)
                }
            }
        }

        Section {
            title: I18n.t("Wine")
            visible: root.s !== null

            SettingRow {
                label: I18n.t("Wine version")
                description: I18n.t("Programs in this cellar are stopped when it changes")
                Dropdown {
                    objectName: "runner"
                    width: 260
                    mono: false
                    options: Cellar.runners.map(r => r.id)
                    value: root.s ? root.s.runner : ""
                    label: v => {
                        const r = Cellar.runners.find(x => x.id === v);
                        return r ? r.label : v;
                    }
                    onPicked: v => Cellar.set("runner", v)
                }
            }
            Repeater {
                model: [
                    { key: "esync", label: I18n.t("Esync"), detail: I18n.t("Faster syncing between threads; needs a high open-file limit") },
                    { key: "fsync", label: I18n.t("Fsync"), detail: I18n.t("Like esync, faster, on kernels that support it") },
                    { key: "gamemode", label: I18n.t("GameMode"), detail: Cellar.tools.gamemode ? I18n.t("Asks the system for full speed while a program runs") : I18n.t("Not installed: pacman -S gamemode") },
                    { key: "mangohud", label: I18n.t("MangoHud"), detail: Cellar.tools.mangohud ? I18n.t("Frame rate and load over the program") : I18n.t("Not installed: pacman -S mangohud") },
                    { key: "dxvkHud", label: I18n.t("DXVK counter"), detail: I18n.t("DXVK's frame rate in the corner") }
                ]
                SettingRow {
                    id: opt
                    required property var modelData
                    label: modelData.label
                    description: modelData.detail
                    Switch {
                        enabled: (opt.modelData.key !== "gamemode" || Cellar.tools.gamemode) && (opt.modelData.key !== "mangohud" || Cellar.tools.mangohud)
                        checked: !!root.o[opt.modelData.key]
                        onClicked: Cellar.set(opt.modelData.key, !checked)
                    }
                }
            }
            SettingRow {
                objectName: "cellarHideBlank"
                label: I18n.t("Hide empty windows")
                description: I18n.t("Moves a program's big untitled blank window out of sight, like FL Studio's white one. Closing that window would close the program.")
                Switch {
                    checked: !root.o.showBlank
                    onClicked: Cellar.set("showBlank", checked)
                }
            }
            SettingRow {
                objectName: "cellarWindowSync"
                label: I18n.t("Keep windows in step")
                description: I18n.t("Tells Wine where Hyprland really put and sized its windows, so clicks land under the pointer in a tiled or resized FL Studio.")
                Switch {
                    checked: !root.o.noWindowSync
                    onClicked: Cellar.set("noWindowSync", checked)
                }
            }
            SettingRow {
                objectName: "cellarNoShapes"
                label: I18n.t("No black boxes on see-through windows")
                description: I18n.t("Drag images and splash screens are drawn without the shape Wine cuts out of them, which XWayland painted black. Built once with the system C compiler. Not used with Wine's Wayland driver.")
                Switch {
                    checked: !root.o.keepShapes
                    onClicked: Cellar.set("keepShapes", checked)
                }
            }
            SettingRow {
                objectName: "cellarSameMachine"
                label: I18n.t("Same machine at every start")
                description: I18n.t("Programs see only this computer's own network adapters, not the ones Docker, virtual machines and VPNs add and remove, and drive C: keeps one serial number. A program that ties its unlock to the machine, like FL Studio, can fall back to its trial when these change.")
                Switch {
                    checked: !root.o.keepAdapters
                    onClicked: Cellar.set("keepAdapters", checked)
                }
            }
            SettingRow {
                objectName: "cellarUrlHandlers"
                label: I18n.t("Open sign-in links here")
                description: I18n.t("Links the browser gets for this cellar's programs, like FL Studio's return from \"Sign in and unlock\", go to the program instead of a \"no app\" page.")
                Switch {
                    checked: !root.o.noUrlHandlers
                    onClicked: Cellar.set("noUrlHandlers", checked)
                }
            }
            SettingRow {
                objectName: "cellarRuntime"
                label: I18n.t("Browser engine and .NET")
                description: I18n.t("Wine Gecko and Wine Mono. FL Studio and other programs with an embedded page need them; off, they stop at an error and show no window.")
                Switch {
                    checked: !root.o.skipMonoGecko
                    onClicked: Cellar.set("skipMonoGecko", checked)
                }
            }
            SettingRow {
                label: I18n.t("Virtual desktop")
                description: I18n.t("Programs open inside one window of this size, like 1920x1080. Empty for normal windows.")
                Field {
                    width: 140
                    mono: true
                    placeholder: I18n.t("Off")
                    text: root.o.virtualDesktop || ""
                    onCommitted: t => Cellar.set("virtualDesktop", t.trim())
                }
            }
            SettingRow {
                label: I18n.t("Wine's log")
                description: I18n.t("Logs are kept in ~/.cache/sxmshell/cellar/logs")
                Choice {
                    options: [
                        { id: "quiet", label: I18n.t("Quiet") },
                        { id: "normal", label: I18n.t("Normal") },
                        { id: "verbose", label: I18n.t("Everything") }
                    ]
                    value: root.o.debug || "quiet"
                    onPicked: id => Cellar.set("debug", id)
                }
            }
        }

        Section {
            title: I18n.t("Environment")
            note: I18n.t("NAME=value, one per line, for every program in this cellar")
            visible: root.s !== null

            ColumnLayout {
                width: parent ? parent.width : 0
                spacing: Theme.spacing.sm
                TextBox {
                    id: envBox
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spacing.lg
                    Layout.rightMargin: Theme.spacing.lg
                    Layout.topMargin: Theme.spacing.md
                    Layout.preferredHeight: 96
                    text: CJ.envToText(root.s ? root.s.env : {})
                    placeholder: "WINEDLLOVERRIDES=...\nSTAGING_SHARED_MEMORY=1"
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Theme.spacing.lg
                    Layout.rightMargin: Theme.spacing.lg
                    Layout.bottomMargin: Theme.spacing.md
                    StyledText {
                        id: envError
                        Layout.fillWidth: true
                        color: Theme.colors.error
                        font.pixelSize: Theme.font.small
                    }
                    TextButton {
                        text: I18n.t("Save")
                        enabled: envBox.value !== CJ.envToText(root.s ? root.s.env : {})
                        onClicked: {
                            const r = CJ.envFromText(envBox.value);
                            envError.text = r.bad.length ? I18n.t("Not NAME=value: %1", [r.bad[0]]) : "";
                            if (!r.bad.length)
                                Cellar.set("env", r.env);
                        }
                    }
                }
            }
        }

        Section {
            title: I18n.t("DLL overrides")
            note: I18n.t("Use a Windows DLL instead of Wine's own, or turn one off")
            visible: root.s !== null

            Repeater {
                model: root.s ? Object.keys(root.s.overrides).sort() : []
                SettingRow {
                    id: ov
                    required property string modelData
                    label: modelData
                    RowLayout {
                        spacing: Theme.spacing.xs
                        Dropdown {
                            width: 190
                            mono: false
                            options: ["native,builtin", "builtin,native", "native", "builtin", "disabled"]
                            value: root.s.overrides[ov.modelData] === "" ? "disabled" : root.s.overrides[ov.modelData]
                            label: v => I18n.t(({ "native,builtin": "Windows, then Wine", "builtin,native": "Wine, then Windows", native: "Windows only", builtin: "Wine only", disabled: "Off" })[v])
                            onPicked: v => Cellar.set("override", { dll: ov.modelData, mode: v })
                        }
                        IconButton {
                            icon: "close"
                            size: Theme.size.controlSm
                            tooltip: I18n.t("Remove")
                            onClicked: Cellar.set("override", { dll: ov.modelData, mode: "" })
                        }
                    }
                }
            }
            SettingRow {
                label: I18n.t("Add an override")
                RowLayout {
                    spacing: Theme.spacing.xs
                    Field {
                        id: dllField
                        width: 160
                        mono: true
                        placeholder: "d3d11"
                    }
                    TextButton {
                        text: I18n.t("Add")
                        icon: "add"
                        onClicked: {
                            const d = dllField.value.trim().replace(/\.dll$/i, "");
                            if (d) {
                                Cellar.set("override", { dll: d, mode: "native,builtin" });
                                dllField.text = "";
                                dllField.reset();
                            }
                        }
                    }
                }
            }
        }

        Section {
            title: I18n.t("Drives")
            note: I18n.t("Folders of yours that Windows programs see as drive letters")
            visible: root.s !== null

            Repeater {
                model: root.s ? root.s.mounts : []
                SettingRow {
                    id: m
                    required property var modelData
                    label: modelData.letter + ":"
                    description: modelData.ok ? modelData.path : I18n.t("Missing: %1", [modelData.path])
                    RowLayout {
                        spacing: Theme.spacing.xs
                        IconButton {
                            icon: "folder_open"
                            size: Theme.size.controlSm
                            tooltip: I18n.t("Open the folder")
                            onClicked: Cellar.openFolder(m.modelData.path)
                        }
                        IconButton {
                            visible: !m.modelData.fixed
                            icon: "link_off"
                            size: Theme.size.controlSm
                            tooltip: I18n.t("Remove the drive")
                            onClicked: Cellar.unmount(m.modelData.letter)
                        }
                    }
                }
            }
            SettingRow {
                label: I18n.t("Add a drive")
                TextButton {
                    text: I18n.t("Choose a folder")
                    icon: "create_new_folder"
                    onClicked: {
                        const used = (root.s.mounts || []).map(x => x.letter);
                        const free = "DEFGHIJKLMNOPQRSTUVWXY".split("").find(l => used.indexOf(l) < 0);
                        if (free)
                            Cellar.pick("dir", f => Cellar.mount(free, f));
                    }
                }
            }
        }

        Section {
            title: I18n.t("Wine versions")
            note: I18n.t("Download other Wine builds to use in any cellar. They're checked against the release's checksum when it has one.")

            SettingRow {
                label: I18n.t("From")
                RowLayout {
                    spacing: Theme.spacing.sm
                    Choice {
                        options: [
                            { id: "kron4ek", label: "Wine (Kron4ek)" },
                            { id: "ge-proton", label: "GE-Proton" }
                        ]
                        value: root.source
                        onPicked: id => root.source = id
                    }
                    TextButton {
                        objectName: "loadReleases"
                        text: I18n.t("Show releases")
                        icon: "cloud_download"
                        busy: Cellar.releasesLoading
                        onClicked: Cellar.loadReleases(root.source)
                    }
                }
            }
            Repeater {
                model: Cellar.releases.slice(0, 8)
                SettingRow {
                    id: rel
                    required property var modelData
                    label: modelData.tag
                    description: modelData.name + "  ·  " + CJ.bytes(modelData.bytes)
                    TextButton {
                        enabled: !rel.modelData.installed
                        text: rel.modelData.installed ? I18n.t("Downloaded") : I18n.t("Download")
                        icon: rel.modelData.installed ? "check" : "download"
                        onClicked: Cellar.installRunner(rel.modelData.source, rel.modelData.tag, rel.modelData.name)
                    }
                }
            }
        }

        Section {
            title: I18n.t("Copy or delete")
            visible: root.c !== null

            SettingRow {
                label: I18n.t("Make a copy")
                description: I18n.t("A new cellar with everything in this one, to try changes safely")
                TextButton {
                    text: I18n.t("Copy")
                    icon: "content_copy"
                    onClicked: root.prompt(I18n.t("Copy %1", [root.c.name]), I18n.t("Name of the copy"), I18n.t("%1 (copy)", [root.c.name]), I18n.t("Copy"), t => Cellar.clone(root.c.id, t))
                }
            }
            SettingRow {
                label: I18n.t("Delete this cellar")
                description: I18n.t("Its prefix, programs, snapshots and launcher entries. Backups are kept.")
                TextButton {
                    objectName: "deleteCellar"
                    text: I18n.t("Delete")
                    icon: "delete"
                    onClicked: {
                        const c = root.c;
                        root.ask(I18n.t("Delete %1?", [c.name]), c.template === "adopted" ? I18n.t("SxMcellar forgets it. The prefix folder stays where it is.") : I18n.t("Everything installed in it is deleted for good, including FL Studio's own settings in it. Projects you saved outside the cellar stay."), I18n.t("Delete"), () => Cellar.remove(c.id));
                    }
                }
            }
        }
    }
}
