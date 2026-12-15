pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Weather from wttr.in, refreshed every 30 min. With `location` empty, wttr.in
// guesses the place from your IP; set it to a city (e.g. "Stockholm") to pin it.
Singleton {
    id: root
    property string location: ""

    property bool ready: false
    property string place: ""
    property int temp: 0
    property int feels: 0
    property string desc: ""
    property int code: 0
    property int humidity: 0
    property int wind: 0          // km/h
    property var days: []         // [{ date, max, min, code }]
    property string sunrise: ""
    property string sunset: ""
    property date updated: new Date(0)

    function refresh() { if (!fetch.running) fetch.running = true; }

    Process {
        id: fetch
        command: ["curl", "-sf", "-m", "15", "https://wttr.in/" + encodeURIComponent(root.location) + "?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d;
                try { d = JSON.parse(this.text); } catch (e) { return; }
                const c = d.current_condition[0];
                root.temp = +c.temp_C;
                root.feels = +c.FeelsLikeC;
                root.desc = c.weatherDesc[0].value.trim();
                root.code = +c.weatherCode;
                root.humidity = +c.humidity;
                root.wind = +c.windspeedKmph;
                root.place = d.nearest_area && d.nearest_area[0] ? d.nearest_area[0].areaName[0].value : "";
                root.days = d.weather.map(w => ({
                    date: w.date, max: +w.maxtempC, min: +w.mintempC,
                    code: +(w.hourly[4] || w.hourly[0]).weatherCode   // midday
                }));
                root.sunrise = root.to24h(d.weather[0].astronomy[0].sunrise);
                root.sunset = root.to24h(d.weather[0].astronomy[0].sunset);
                root.updated = new Date();
                root.ready = true;
            }
        }
    }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    function to24h(s) {   // "02:48 PM" -> "14:48"
        const m = /(\d+):(\d+)\s*(AM|PM)/i.exec(s || "");
        if (!m) return s || "";
        let h = +m[1] % 12;
        if (m[3].toUpperCase() === "PM") h += 12;
        return String(h).padStart(2, "0") + ":" + m[2];
    }

    // wttr.in (WWO) condition code -> nerd font glyph
    function glyph(c, night) {
        if (c === 113) return night ? "\u{f0594}" : "\u{f0599}";                 // clear
        if (c === 116) return night ? "\u{f0f31}" : "\u{f0595}";                 // partly cloudy
        if (c === 119 || c === 122) return "\u{f0590}";                          // cloudy
        if ([143, 248, 260].includes(c)) return "\u{f0591}";                     // fog
        if ([200, 386, 389, 392, 395].includes(c)) return "\u{f0593}";           // thunder
        if ([179, 182, 185, 227, 230, 281, 284, 311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c))
            return "\u{f0598}";                                                  // snow / sleet
        return "\u{f0597}";                                                      // rain
    }
}
