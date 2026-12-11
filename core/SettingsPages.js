.pragma library

// The Settings pages, in order: id, English label (translated where shown)
// and icon. Settings and the launcher's "#" both read it.
const PAGES = [
    { id: "account", label: "Account", icon: "account_circle" },
    { id: "appearance", label: "Appearance", icon: "palette" },
    { id: "layout", label: "Layout", icon: "dashboard" },
    { id: "displays", label: "Displays", icon: "monitor" },
    { id: "windows", label: "Windows", icon: "select_window" },
    { id: "disks", label: "Disks", icon: "hard_drive" },
    { id: "dock", label: "Dock and launcher", icon: "space_dashboard" },
    { id: "widgets", label: "Widgets", icon: "widgets" },
    { id: "mascot", label: "Mascot", icon: "pets" },
    { id: "notifications", label: "Notifications", icon: "notifications" },
    { id: "clock", label: "Clock and weather", icon: "calendar_month" },
    { id: "media", label: "Music", icon: "music_note" },
    { id: "phone", label: "Phone", icon: "smartphone" },
    { id: "accessibility", label: "Accessibility", icon: "accessibility_new" },
    { id: "system", label: "System", icon: "memory" },
    { id: "keys", label: "Shortcuts", icon: "keyboard" },
    { id: "about", label: "About", icon: "info" }
];

function pages(tr) {
    const t = typeof tr === "function" ? tr : (s => s);
    return PAGES.map(p => ({ id: p.id, label: t(p.label), english: p.label, icon: p.icon }));
}
