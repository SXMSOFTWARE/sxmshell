import QtQuick
import QtQuick.Layouts
import qs.themes

// Controls side by side in a setting row. A RowLayout centres every control
// on one line, so a switch (20 px) or a label sits level with a 32 px button
// or field; a plain Row would hang them from the top.
//   SettingRow { label: "…"; ControlRow { Field {} TextButton {} } }
RowLayout {
    spacing: Theme.spacing.sm
}
