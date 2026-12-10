.pragma library

// open-meteo (no key, no account). The shell asks only for the place the
// user typed; nothing is sent without a location set.

function describe(code, isDay) {
    const day = isDay !== false;
    const c = Number(code);
    if (c === 0)
        return { label: "clear", icon: day ? "clear_day" : "clear_night" };
    if (c === 1)
        return { label: "mostly clear", icon: day ? "clear_day" : "clear_night" };
    if (c === 2)
        return { label: "partly cloudy", icon: day ? "partly_cloudy_day" : "partly_cloudy_night" };
    if (c === 3)
        return { label: "overcast", icon: "cloud" };
    if (c === 45 || c === 48)
        return { label: "fog", icon: "foggy" };
    if (c >= 51 && c <= 57)
        return { label: "drizzle", icon: "rainy" };
    if (c === 66 || c === 67)
        return { label: "freezing rain", icon: "rainy" };
    if (c >= 61 && c <= 65)
        return { label: "rain", icon: "rainy" };
    if (c >= 71 && c <= 77)
        return { label: "snow", icon: "weather_snowy" };
    if (c >= 80 && c <= 82)
        return { label: "showers", icon: "rainy" };
    if (c === 85 || c === 86)
        return { label: "snow", icon: "weather_snowy" };
    if (c === 95 || c === 96 || c === 99)
        return { label: "thunder", icon: "thunderstorm" };
    return { label: "unknown", icon: "cloud" };
}

function round(x) {
    return Math.round(Number(x)) || 0;
}

function parseForecast(text) {
    let j;
    try {
        j = JSON.parse(text);
    } catch (e) {
        return null;
    }
    const cur = j && j.current;
    if (!cur || cur.temperature_2m === undefined)
        return null;
    const d = describe(cur.weather_code, cur.is_day !== 0);
    const days = [];
    const daily = j.daily || {};
    const times = daily.time || [];
    for (let i = 0; i < times.length; i++) {
        const dd = describe((daily.weather_code || [])[i], true);
        days.push({
            date: times[i],
            high: round((daily.temperature_2m_max || [])[i]),
            low: round((daily.temperature_2m_min || [])[i]),
            rain: round((daily.precipitation_probability_max || [])[i]),
            label: dd.label,
            icon: dd.icon
        });
    }
    return {
        temp: round(cur.temperature_2m),
        feels: round(cur.apparent_temperature),
        wind: round(cur.wind_speed_10m),
        label: d.label,
        icon: d.icon,
        unit: (j.current_units && j.current_units.temperature_2m) || "°",
        windUnit: (j.current_units && j.current_units.wind_speed_10m) || "",
        days: days,
        sunrise: (daily.sunrise || [])[0] || "",
        sunset: (daily.sunset || [])[0] || ""
    };
}

// "41.01, 28.97" -> {lat, lon}; anything else -> null (treat as a city).
function parseCoords(text) {
    const m = /^\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*$/.exec(text || "");
    if (!m)
        return null;
    const lat = Number(m[1]), lon = Number(m[2]);
    if (Math.abs(lat) > 90 || Math.abs(lon) > 180)
        return null;
    return { lat: lat, lon: lon };
}

function parseGeocode(text) {
    let j;
    try {
        j = JSON.parse(text);
    } catch (e) {
        return null;
    }
    const r = j && j.results && j.results[0];
    if (!r)
        return null;
    return { lat: r.latitude, lon: r.longitude, name: r.name };
}

function geocodeUrl(name) {
    return "https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name);
}

function forecastUrl(lat, lon, units) {
    let u = "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
        + "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
        + "&forecast_days=4&timezone=auto";
    if (units === "imperial")
        u += "&temperature_unit=fahrenheit&wind_speed_unit=mph";
    return u;
}
