.pragma library

// Dark or light by itself: by the sun (sunrise/sunset from the weather
// forecast, 07:00-19:00 without one) or by how bright the wallpaper is.

function minutesOf(iso) {
    const m = /T(\d{2}):(\d{2})/.exec(String(iso || ""));
    return m ? Number(m[1]) * 60 + Number(m[2]) : -1;
}

function bySun(now, sunrise, sunset) {
    let up = minutesOf(sunrise), down = minutesOf(sunset);
    if (up < 0 || down < 0 || down <= up) {
        up = 7 * 60;
        down = 19 * 60;
    }
    const t = now.getHours() * 60 + now.getMinutes();
    return t >= up && t < down ? "light" : "dark";
}

function byBrightness(mean) {
    if (typeof mean !== "number" || isNaN(mean))
        return "";
    return mean < 0.45 ? "dark" : "light";
}

function parseMean(out) {
    const m = /^\s*([01](?:\.\d+)?|\.\d+)\s*$/.exec(String(out || ""));
    return m ? Number(m[1]) : NaN;
}
