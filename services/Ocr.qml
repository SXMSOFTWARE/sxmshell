pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.themes
import "../core/Tools.js" as T

// Text from the screen (scripts/ocr.sh: slurp, grim, tesseract): the text
// of the picked region goes to the clipboard.
Singleton {
    id: root

    property string text: ""

    function read() {
        if (proc.running)
            return;
        ShellState.closeAll();
        ShellState.screenshotOpen = false;
        settle.restart();
    }

    Timer {
        id: settle
        interval: Theme.anim.medium + 120
        onTriggered: proc.running = true
    }

    function notify(summary, body, low) {
        Quickshell.execDetached(["notify-send", "-a", "Text from screen"].concat(low ? ["-u", "low"] : []).concat([summary, body]));
    }

    Process {
        id: proc
        command: [Paths.script("ocr.sh")]
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            if (code === 0) {
                root.text = out.text;
                const p = T.ocrPreview(out.text);
                root.notify(I18n.t("Text copied (%1 characters)", [p.chars]), p.preview, true);
            } else if (code === 3) {
                root.notify(I18n.t("Cannot read text"), err.text.trim() + " (sudo pacman -S tesseract tesseract-data-tur tesseract-data-eng)", false);
            } else if (code === 5) {
                root.notify(I18n.t("No text found"), I18n.t("Try a larger region or sharper text"), true);
            } else if (code === 4) {
                root.notify(I18n.t("Cannot read text"), I18n.t("tesseract failed"), false);
            }
        }
    }
}
