.pragma library

// One queue for everything the shell writes into Hyprland: the theme,
// keybinds and extras (Compositor.applyConfig). With a Lua config each job
// is a file under ~/.config/hypr; they are written together and Hyprland
// reloads once, only when a file really changed. With a classic config the
// jobs are `hyprctl --batch` keyword lists, sent as one batch.

// sh -c SCRIPT sh file1 text1 file2 text2 ...
const LUA_SCRIPT = "changed=0; status=0\n" +
    "while [ $# -ge 2 ]; do f=$1; t=$2; shift 2\n" +
    "  mkdir -p \"${f%/*}\" && printf '%s' \"$t\" > \"$f.tmp\" || { status=1; continue; }\n" +
    "  if cmp -s \"$f.tmp\" \"$f\"; then rm -f \"$f.tmp\"; else mv \"$f.tmp\" \"$f\" && changed=1 || status=1; fi\n" +
    "done\n" +
    "[ $changed = 1 ] && { hyprctl reload >/dev/null || status=1; }\n" +
    "exit $status";

// The queue with `job` added; a queued job with the same key is replaced
// (only the newest theme, keys or extras matter).
function enqueue(queue, job) {
    return (queue || []).filter(j => j.key !== job.key).concat([job]);
}

// The command that runs every queued job at once.
function command(jobs, lua) {
    if (!jobs || !jobs.length)
        return [];
    if (lua) {
        const args = [];
        for (const j of jobs)
            args.push(j.file, j.lua);
        return ["sh", "-c", LUA_SCRIPT, "sh"].concat(args);
    }
    const parts = jobs.map(j => (j.batch || "").trim()).filter(b => b !== "");
    return parts.length ? ["hyprctl", "--batch", parts.join(" ; ")] : [];
}
