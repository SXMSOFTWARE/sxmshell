pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Cellar.js" as CJ

// SxMcellar: Wine prefixes ("cellars") and the programs in them, through
// scripts/sxm-cellar.py. Every request is one run of the script; long ones
// (making a cellar, an installer, a component) report steps while they run
// and more than one can run at a time.
Singleton {
    id: root

    // The window is open: running programs are watched only then.
    property bool active: false

    property var cellars: []
    property bool loaded: false
    property bool loading: false
    // What is installed beside Wine: {winetricks, wineasio, gamemode, mangohud, zstd}.
    property var tools: ({})
    property var runners: []

    property string current: ""
    readonly property var cellar: cellars.find(c => c.id === current) ?? null
    property var programs: []
    property bool programsLoading: false
    property var settings: null
    property var components: []
    property var installedVerbs: []
    property var snapshots: []
    property var backups: []
    property var processes: []
    readonly property var apps: processes.filter(p => !p.system)
    // Running for a while without a window: stopped at an error or hung.
    readonly property var stuck: apps.filter(p => p.window === false && p.age >= 20)
    // exe name (lower case) -> the label its log was written under.
    property var runLabels: ({})
    property var _hinted: ({})

    // Registry browser.
    property string regKey: ""
    property var regKeys: []
    property var regValues: []
    property bool regLoading: false
    property bool regLive: false
    property var regResults: []
    property bool regSearching: false

    // Work in progress: id -> {label, step, progress, cellar, stoppable}.
    property var jobs: ({})
    // id -> its Process, for the Stop button.
    property var _procs: ({})
    readonly property var jobList: Object.keys(jobs).map(k => Object.assign({ id: k }, jobs[k]))
    readonly property bool busy: jobList.length > 0

    // One line for the bottom of the window: {text, error, detail}.
    property var notice: null
    signal finished(string cmd, var result)

    property int _next: 1

    function say(text, error, detail) {
        notice = { text: text, error: !!error, detail: detail || "", at: Date.now() };
        noticeTimer.restart();
    }

    // Run one command. onDone(result) gets the last line; errors are shown
    // unless onDone returns true for them.
    function call(cmd, args, onDone, label) {
        const id = "j" + (_next++);
        const proc = runner.createObject(root, {
            jobId: id,
            cmd: cmd,
            done: onDone || null,
            command: ["python3", Paths.script("sxm-cellar.py"), cmd, JSON.stringify(args || {})]
        });
        if (label) {
            const j = Object.assign({}, jobs);
            j[id] = { label: label, step: "", progress: -1, cellar: (args && args.cellar) || "", stoppable: cmd === "component" };
            jobs = j;
        }
        _procs[id] = proc;
        proc.running = true;
        return id;
    }

    // The Stop button on a job: the script stops what it started and
    // answers "Stopped".
    function stopJob(id) {
        const proc = _procs[id];
        if (proc && proc.running)
            proc.signal(15);
    }

    function _step(id, s) {
        if (!(id in jobs))
            return;
        const j = Object.assign({}, jobs);
        j[id] = Object.assign({}, j[id], { step: s.step || "", progress: typeof s.progress === "number" ? s.progress : j[id].progress });
        jobs = j;
    }

    function _end(proc, res) {
        delete _procs[proc.jobId];
        if (proc.jobId in jobs) {
            const j = Object.assign({}, jobs);
            delete j[proc.jobId];
            jobs = j;
        }
        let handled = false;
        if (proc.done)
            handled = proc.done(res) === true;
        if (res.error && !handled)
            say(I18n.t(res.error), true, res.detail || "");
        finished(proc.cmd, res);
        proc.destroy();
    }

    Component {
        id: runner
        Process {
            id: p
            property string jobId: ""
            property string cmd: ""
            property var done: null
            property var result: null
            property bool ended: false
            stdout: SplitParser {
                onRead: data => {
                    let o;
                    try {
                        o = JSON.parse(data);
                    } catch (e) {
                        return;
                    }
                    if (!o || typeof o !== "object")
                        return;
                    if ("step" in o && !("ok" in o) && !("error" in o))
                        root._step(p.jobId, o);
                    else
                        p.result = o;
                }
            }
            onExited: code => {
                if (p.ended)
                    return;
                p.ended = true;
                root._end(p, p.result || { error: code === 127 ? "python3 is not installed" : "No answer from sxm-cellar" });
            }
            // Never exited: python3 isn't there at all.
            onRunningChanged: if (!running && !ended)
                Qt.callLater(() => {
                    if (!p.ended) {
                        p.ended = true;
                        root._end(p, p.result || { error: "python3 is not installed" });
                    }
                })
        }
    }

    Timer {
        id: noticeTimer
        interval: 6000
        onTriggered: root.notice = null
    }

    // ---- cellars ----------------------------------------------------------

    function refresh() {
        loading = true;
        call("list", {}, r => {
            loading = false;
            if (r.error)
                return;
            loaded = true;
            cellars = r.cellars;
            tools = { winetricks: r.winetricks, wineasio: r.wineasio, gamemode: r.gamemode, mangohud: r.mangohud, zstd: r.zstd };
            if (!cellars.some(c => c.id === current))
                select(cellars.length ? cellars[0].id : "");
        });
        call("runners", {}, r => {
            if (!r.error)
                runners = r.runners;
        });
    }

    function select(id) {
        if (current === id && id !== "")
            return;
        current = id;
        programs = [];
        settings = null;
        components = [];
        snapshots = [];
        backups = [];
        processes = [];
        regKey = "";
        regKeys = [];
        regValues = [];
        regResults = [];
        if (id !== "")
            loadCellar();
    }

    function loadCellar() {
        loadPrograms();
        loadSettings();
        loadProcesses();
    }

    function create(opts, onDone) {
        call("create", opts, r => {
            if (r.error)
                return false;
            refresh();
            current = r.cellar;
            loadCellar();
            if ((r.notes || []).indexOf("no-asio") >= 0)
                say(I18n.t("Ready. WineASIO isn't installed, so FL Studio uses its own audio driver."));
            else
                say(I18n.t("%1 is ready", [opts.name]));
            if (onDone)
                onDone(r);
        }, I18n.t("Making %1", [opts.name]));
    }

    function remove(id) {
        call("delete", { cellar: id }, r => {
            if (r.error)
                return;
            say(I18n.t("Deleted"));
            if (current === id)
                current = "";
            refresh();
        }, I18n.t("Deleting"));
    }

    function rename(id, name) {
        call("rename", { cellar: id, name: name }, r => {
            if (!r.error)
                refresh();
        });
    }

    function clone(id, name) {
        call("clone", { cellar: id, name: name }, r => {
            if (r.error)
                return;
            say(I18n.t("Copied"));
            refresh();
            select(r.cellar);
        }, I18n.t("Copying the prefix"));
    }

    function adopt(path, name) {
        call("adopt", { path: path, name: name }, r => {
            if (r.error)
                return;
            refresh();
            select(r.cellar);
        });
    }

    // ---- programs ---------------------------------------------------------

    function loadPrograms() {
        if (!current)
            return;
        const id = current;
        programsLoading = true;
        call("programs", { cellar: id }, r => {
            if (id !== current)
                return true;
            programsLoading = false;
            if (!r.error)
                programs = r.programs;
        });
    }

    function run(target, args) {
        const id = current;
        call("run", { cellar: id, target: target, args: args || "" }, r => {
            if (r.error)
                return;
            const l = Object.assign({}, runLabels);
            l[String(r.exe || "").toLowerCase()] = r.label;
            runLabels = l;
            say(r.waited && !r.restarted ? I18n.t("%1 was still closing; it was given time to save before starting again", [r.label]) : r.restarted ? I18n.t("%1 was still running from before without a window; it was stopped and started again", [r.label]) : r.prepared && r.prepared.length ? I18n.t("Wine's browser engine and .NET were put in this cellar; starting %1", [r.label]) : I18n.t("Starting %1", [r.label]));
            procTimer.restart();
            Qt.callLater(loadProcesses);
        });
    }

    function tool(name) {
        call("tool", { cellar: current, tool: name }, r => {
            if (!r.error)
                Qt.callLater(loadProcesses);
        });
    }

    // Runs an installer and waits for it, then lists what it added.
    function install(file, onDone) {
        const id = current;
        call("install", { cellar: id, file: file }, r => {
            if (r.error)
                return false;
            if (id === current) {
                loadPrograms();
                loadSnapshots();
            }
            say(r.main ? I18n.t("Installed. Its program is pinned at the top.") : I18n.t("The installer closed; no new programs were found"));
            if (onDone)
                onDone(r);
        }, I18n.t("Installing %1", [String(file).split("/").pop()]));
    }

    function addProgram(path) {
        call("add-program", { cellar: current, path: path }, r => {
            if (!r.error)
                loadPrograms();
        });
    }

    function setProgram(pid, changes) {
        call("set-program", Object.assign({ cellar: current, program: pid }, changes), r => {
            if (!r.error)
                loadPrograms();
        });
    }

    function launcher(pid, on) {
        call("launcher", { cellar: current, program: pid, on: on }, r => {
            if (r.error)
                return;
            say(on ? I18n.t("Added to the launcher") : I18n.t("Removed from the launcher"));
            loadPrograms();
        });
    }

    // Windows, screens, sound and the last log in one text, copied to
    // the clipboard so it can be pasted into a message.
    function diagnose() {
        call("diagnose", { cellar: current }, r => {
            if (r.error)
                return false;
            Quickshell.clipboardText = r.text;
            say(I18n.t("Diagnostics copied to the clipboard"), false, r.path);
        }, I18n.t("Collecting diagnostics"));
    }

    function openFolder(path) {
        if (path)
            Quickshell.execDetached(["xdg-open", path]);
    }

    // ---- processes --------------------------------------------------------

    function loadProcesses() {
        if (!current)
            return;
        const id = current;
        call("ps", { cellar: id }, r => {
            if (id === current && !r.error) {
                processes = r.processes;
                // The list's "Running" follows what runs now, not what ran
                // when the list was read.
                const live = r.processes.some(p => !p.system);
                const c = cellars.find(x => x.id === id);
                if (c && c.running !== live)
                    cellars = cellars.map(x => x.id === id ? Object.assign({}, x, { running: live, server: r.processes.length > 0 }) : x);
            }
            return true;
        });
    }

    // Why a program shows no window: its log, with what it points at.
    function explain(p) {
        const label = runLabels[String(p.name).toLowerCase()] || p.name;
        call("log", { cellar: current, label: label, exe: p.name }, r => {
            if (r.error) {
                say(I18n.t("%1 is running but shows no window", [p.name]), true, I18n.t("No log: it wasn't started from SxMcellar"));
                return true;
            }
            const why = {
                gecko: I18n.t("It needs Wine's browser engine (Gecko). Turn on Settings → Browser engine and .NET, stop it and start it again."),
                mono: I18n.t("It needs .NET (Wine Mono). Turn on Settings → Browser engine and .NET, or install dotnet48 under Components."),
                crash: I18n.t("It crashed inside Wine. Another Wine version (Settings → Wine) often helps.")
            }[r.hint] || I18n.t("Nothing known in its log. Stop it and look at the log.");
            say(I18n.t("%1 is running but shows no window", [p.name]) + ". " + why, true, r.path);
            return true;
        });
    }
    onStuckChanged: {
        for (const p of stuck) {
            if (_hinted[p.pid])
                continue;
            const h = Object.assign({}, _hinted);
            h[p.pid] = true;
            _hinted = h;
            explain(p);
            break;
        }
    }

    function stop(pid) {
        call("kill", pid ? { cellar: current, pid: pid } : { cellar: current }, r => {
            if (!r.error)
                say(pid ? I18n.t("Stopped") : I18n.t("Everything in this cellar was stopped"));
            Qt.callLater(loadProcesses);
        });
    }

    Timer {
        id: procTimer
        interval: 3000
        repeat: true
        running: root.active && root.current !== ""
        onTriggered: root.loadProcesses()
    }

    // ---- settings ---------------------------------------------------------

    function loadSettings() {
        if (!current)
            return;
        const id = current;
        call("settings", { cellar: id }, r => {
            if (id === current && !r.error)
                settings = r.settings;
        });
    }

    function set(key, value) {
        const id = current;
        call("set", { cellar: id, key: key, value: value }, r => {
            if (id === current && !r.error)
                settings = r.settings;
            if (key === "runner" && !r.error)
                refresh();
        }, key === "winver" ? I18n.t("Changing the Windows version") : "");
    }

    function mount(letter, path) {
        call("mount", { cellar: current, letter: letter, path: path }, r => {
            if (!r.error)
                loadSettings();
        });
    }

    function unmount(letter) {
        call("unmount", { cellar: current, letter: letter }, r => {
            if (!r.error)
                loadSettings();
        });
    }

    // ---- components -------------------------------------------------------

    function loadComponents() {
        if (!current)
            return;
        const id = current;
        call("components", { cellar: id }, r => {
            if (id === current && !r.error) {
                components = r.components;
                installedVerbs = r.installed;
            }
        });
    }

    function installComponent(verb) {
        const id = current;
        call("component", { cellar: id, verb: verb }, r => {
            if (r.error === "Stopped") {
                say(I18n.t("Stopped installing %1", [verb]));
                return true;
            }
            if (r.error) {
                if (r.busy)
                    Qt.callLater(loadProcesses);
                return;
            }
            say(I18n.t("%1 is installed", [verb]));
            if (id === current)
                loadComponents();
        }, I18n.t("Installing %1", [verb]));
    }

    // ---- registry ---------------------------------------------------------

    function openKey(key) {
        const id = current;
        regLoading = true;
        call("reg-children", { cellar: id, key: key }, r => {
            if (id !== current)
                return true;
            regLoading = false;
            if (r.error) {
                // A key that went away: show its parent.
                if (key !== "" && r.error === "That key doesn't exist") {
                    openKey(CJ.parent(key));
                    return true;
                }
                return false;
            }
            regKey = r.key;
            regKeys = r.keys;
            regValues = r.values;
            regLive = !!r.live;
        });
    }

    function searchRegistry(q) {
        if (q.trim().length < 2) {
            regResults = [];
            return;
        }
        regSearching = true;
        const id = current;
        call("reg-search", { cellar: id, query: q }, r => {
            regSearching = false;
            if (id === current && !r.error)
                regResults = r.results;
        });
    }

    function _afterRegWrite(r) {
        if (r.error)
            return;
        if (r.live)
            say(I18n.t("Saved. The program that's running may only see it after a restart."));
        openKey(regKey);
    }

    function setValue(key, name, type, data) {
        call("reg-set", { cellar: current, key: key, name: name, type: type, data: data }, r => root._afterRegWrite(r));
    }

    function deleteValue(key, name) {
        call("reg-delete", { cellar: current, key: key, name: name }, r => root._afterRegWrite(r));
    }

    function deleteKey(key) {
        call("reg-delete", { cellar: current, key: key }, r => {
            if (r.error)
                return;
            openKey(CJ.parent(key));
        });
    }

    function addKey(key) {
        call("reg-add-key", { cellar: current, key: key }, r => {
            if (!r.error)
                openKey(key);
        });
    }

    function previewReg(file, onDone) {
        call("reg-preview", { cellar: current, file: file }, r => {
            if (onDone)
                onDone(r);
            return !!r.error && !!onDone;
        });
    }

    function importReg(file) {
        call("reg-import", { cellar: current, file: file }, r => {
            if (r.error)
                return;
            say(r.missing ? I18n.t("Imported, but %1 values didn't stick", [r.missing]) : I18n.t("Imported. A snapshot from before is in Snapshots."), r.missing > 0);
            openKey(regKey);
            loadSnapshots();
        }, I18n.t("Importing"));
    }

    function exportKey(key, file) {
        call("reg-export", { cellar: current, key: key, file: file || "" }, r => {
            if (!r.error)
                say(I18n.t("Saved to %1", [r.file]));
        });
    }

    function programKeys(pid, onDone) {
        call("program-keys", { cellar: current, program: pid }, r => onDone(r));
    }

    // ---- snapshots --------------------------------------------------------

    function loadSnapshots() {
        if (!current)
            return;
        const id = current;
        call("snapshots", { cellar: id }, r => {
            if (id === current && !r.error) {
                snapshots = r.snapshots;
                backups = r.backups;
            }
        });
    }

    function snapshot(label) {
        call("snapshot", { cellar: current, label: label || I18n.t("Snapshot") }, r => {
            if (!r.error) {
                say(I18n.t("Snapshot saved"));
                loadSnapshots();
            }
        });
    }

    function diff(sid, onDone) {
        call("snapshot-diff", { cellar: current, id: sid }, r => onDone(r));
    }

    function restore(sid) {
        call("snapshot-restore", { cellar: current, id: sid }, r => {
            if (r.error)
                return;
            say(I18n.t("Restored. The state before it is saved as a snapshot too."));
            loadSnapshots();
            loadSettings();
            if (regKey !== "")
                openKey(regKey);
        }, I18n.t("Restoring"));
    }

    function deleteSnapshot(sid) {
        call("snapshot-delete", { cellar: current, id: sid }, r => {
            if (!r.error)
                loadSnapshots();
        });
    }

    function backup() {
        call("backup", { cellar: current }, r => {
            if (r.error)
                return;
            say(I18n.t("Backup saved (%1)", [CJ.bytes(r.bytes)]));
            loadSnapshots();
        }, I18n.t("Backing up"));
    }

    function restoreBackup(name) {
        call("backup-restore", { cellar: current, id: name }, r => {
            if (r.error)
                return;
            say(I18n.t("Restored from the backup"));
            loadCellar();
        }, I18n.t("Restoring"));
    }

    // ---- Wine versions ----------------------------------------------------

    property var releases: []
    property bool releasesLoading: false

    function loadReleases(source) {
        releasesLoading = true;
        releases = [];
        call("runner-releases", { source: source }, r => {
            releasesLoading = false;
            if (!r.error)
                releases = r.releases.map(x => Object.assign({ source: source }, x));
        });
    }

    function installRunner(source, tag, name) {
        call("runner-install", { source: source, tag: tag, name: name }, r => {
            if (r.error)
                return;
            say(r.verified ? I18n.t("Downloaded and checked") : I18n.t("Downloaded (this release publishes no checksum)"), !r.verified);
            refresh();
        }, I18n.t("Downloading %1", [tag]));
    }

    // ---- file choosers ----------------------------------------------------

    // A native chooser (zenity or kdialog), then onPicked(path).
    // kind: "exe" (programs and installers), "reg", "dir", "save-reg".
    function pick(kind, onPicked) {
        chooser.onPicked = onPicked;
        const z = {
            exe: "zenity --file-selection --title=SxMcellar --file-filter='*.exe *.EXE *.msi *.MSI *.bat *.lnk' --file-filter='*'",
            reg: "zenity --file-selection --title=SxMcellar --file-filter='*.reg *.REG' --file-filter='*'",
            dir: "zenity --file-selection --title=SxMcellar --directory",
            "save-reg": "zenity --file-selection --title=SxMcellar --save --confirm-overwrite --filename=\"$HOME/export.reg\""
        }[kind];
        const k = {
            exe: "kdialog --getopenfilename \"$HOME\" '*.exe *.msi *.bat *.lnk|Windows'",
            reg: "kdialog --getopenfilename \"$HOME\" '*.reg|Registry'",
            dir: "kdialog --getexistingdirectory \"$HOME\"",
            "save-reg": "kdialog --getsavefilename \"$HOME/export.reg\""
        }[kind];
        chooser.command = ["sh", "-c", "if command -v zenity >/dev/null; then " + z + "; elif command -v kdialog >/dev/null; then " + k + "; else exit 3; fi", "sxm-cellar-" + kind];
        chooser.running = true;
    }

    Process {
        id: chooser
        property var onPicked: null
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim();
                if (f !== "" && chooser.onPicked)
                    chooser.onPicked(f);
            }
        }
        onExited: code => {
            if (code === 3)
                root.say(I18n.t("No file chooser found: install zenity"), true);
        }
    }
}
