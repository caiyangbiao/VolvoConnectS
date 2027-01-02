// Lysview - what comes from the internet for the pages Weather and Fuel, and the place it is for. Nothing here is seen.
//
// A site is asked for with command 41, by its number; view/online.c has the unit let it through and tells so in `granted`. What leaves the car:
// a place rounded to a tenth of a degree (some 10 km) for the weather, and the name that is typed when a town is looked for. The fuel prices
// come as whole lists, and which stations are near is worked out here.
import QtQuick 2.0

Item {
    id: online
    property int granted: 0
    property string at: ""                        // the car's position, two whole numbers as the unit has them; "": not known
    property string kept: ""                      // from the last time: latitude and longitude of the town | fuel | how `at` is to be read, -1: not known yet | the town's name
    property bool awake: false                    // the dashboard or one of the pages is on the screen
    property string page: ""                      // which of them
    property bool pricesAsked: page === "fuel"
    property string via: "https://"
    signal command(int what, int value)

    // as in view/online.c, from 1
    property var sites: ["api.open-meteo.com", "geocoding-api.open-meteo.com", "gasstationatlas.com", "enerstats.com", "wmd.wexonline.com"]

    // ---- the place ----
    property var part: kept.split("|")
    property bool placed: part.length >= 5
    property var oldFuels: ({ EPMR: "REG", EPMM: "PLUS", EPMP: "PREM", EPD2D: "DSL" })   // LysviewF's EIA grade codes
    property string fuel: placed && fuels.indexOf(part[2]) >= 0 ? part[2] : placed && oldFuels[part[2]] ? oldFuels[part[2]] : "REG"
    property string sortBy: placed && part[5] === "distance" ? "distance" : "price"      // fuel list order, kept
    property int radius: placed && [3, 5, 10, 15].indexOf(Number(part[6])) >= 0 ? Number(part[6]) : 10   // miles, kept
    property int how: placed ? Number(part[3]) : -1
    property var raw: at === "" ? [0, 0] : at.split(" ").map(Number)
    property var car: how >= 0 && (raw[0] || raw[1]) ? read(how) : null
    property real lat: car ? car[0] : placed ? Number(part[0]) : 0
    property real lon: car ? car[1] : placed ? Number(part[1]) : 0
    property string where: car ? plane.tr("Where the car is", "车辆所在位置") : placed ? part[4] : ""

    // In which unit the car tells its position, and which number is first, is written nowhere. So each way to read it is tried, and the one that
    // puts the car into the town that was chosen is right.
    property var units: [10000000, 1000000, 3600000, 3686400, 921600, 360000, 100000, 460800]
    function read(way) { var u = units[way >> 1]; return way & 1 ? [raw[1] / u, raw[0] / u] : [raw[0] / u, raw[1] / u] }
    function learn() {
        if (!placed || how >= 0 || !raw[0] && !raw[1]) return
        var best = -1, least = 0.35                       // degrees, less than what two of the units differ by in Europe
        for (var i = 0; i < units.length * 2; i++) {
            var p = read(i), far = Math.max(Math.abs(p[0] - part[0]), Math.abs(p[1] - part[1]) * 0.6)
            if (far < least) { least = far; best = i }
        }
        if (best >= 0) { command(42, best); keep(part[0], part[1], fuel, best, part[4]) }
    }
    onRawChanged: learn()
    function keep(la, lo, f, way, name, sort, rad) {
        var s = [la, lo, f, way, String(name).replace(/\|/g, " ").slice(0, 60), sort || sortBy, rad || radius].join("|")
        command(40, 0)
        for (var i = 0; i < s.length; i++) command(40, s.charCodeAt(i))
        command(40, -1)
        kept = s
    }
    property var stateCodes: ({ Alabama:"AL", Alaska:"AK", Arizona:"AZ", Arkansas:"AR", California:"CA", Colorado:"CO", Connecticut:"CT", Delaware:"DE", "District of Columbia":"DC", Florida:"FL", Georgia:"GA", Hawaii:"HI", Idaho:"ID", Illinois:"IL", Indiana:"IN", Iowa:"IA", Kansas:"KS", Kentucky:"KY", Louisiana:"LA", Maine:"ME", Maryland:"MD", Massachusetts:"MA", Michigan:"MI", Minnesota:"MN", Mississippi:"MS", Missouri:"MO", Montana:"MT", Nebraska:"NE", Nevada:"NV", "New Hampshire":"NH", "New Jersey":"NJ", "New Mexico":"NM", "New York":"NY", "North Carolina":"NC", "North Dakota":"ND", Ohio:"OH", Oklahoma:"OK", Oregon:"OR", Pennsylvania:"PA", "Rhode Island":"RI", "South Carolina":"SC", "South Dakota":"SD", Tennessee:"TN", Texas:"TX", Utah:"UT", Vermont:"VT", Virginia:"VA", Washington:"WA", "West Virginia":"WV", Wisconsin:"WI", Wyoming:"WY" })
    property string stateCode: !placed ? "" : /, ([A-Z][A-Z])$/.test(part[4]) ? part[4].slice(-2) : stateCodes[part[4].split(", ").pop()] || ""
    function choose(town) { keep(town.latitude, town.longitude, fuel, -1, town.name + ", " + town.admin1); weather = null; failed = 0; stations = []; avg = 0; pricesOf = 0; learn(); soon.restart() }
    property var fuels: ["REG", "PLUS", "PREM", "DSL"]
    property var fuelNames: ({ REG: plane.tr("Regular", "普通"), PLUS: plane.tr("Midgrade", "中级"), PREM: plane.tr("Premium", "高级"), DSL: plane.tr("Diesel", "柴油") })
    property var fuelWex: ({ REG: "Unleaded Regular", PLUS: "Unleaded Plus", PREM: "Unleaded Premium", DSL: "Diesel Regular" })
    function nextFuel() { keep(part[0], part[1], fuels[(fuels.indexOf(fuel) + 1) % fuels.length], how, part[4]); pricesOf = 0; soon.restart() }
    function setFuel(f) { if (f !== fuel) { keep(part[0], part[1], f, how, part[4]); pricesOf = 0; soon.restart() } }
    function setSort(v) { if (v !== sortBy) { keep(part[0], part[1], fuel, how, part[4], v, radius); pricesOf = 0; soon.restart() } }
    function setRadius(v) { if (v !== radius) { keep(part[0], part[1], fuel, how, part[4], sortBy, v); pricesOf = 0; soon.restart() } }

    // ---- one question at a time ----
    property var jobs: []
    property var job: null
    function fetch(site, path, done, opts) { jobs.push({ site: site, path: path, done: done, opts: opts || null, x: null }); next() }
    function next() {
        if (job || !jobs.length) return
        job = jobs.shift(); limit.restart(); command(41, job.site); go()
    }
    onGrantedChanged: go()
    function go() {
        if (!job || job.x || granted !== job.site) return
        var j = job, x = j.x = new XMLHttpRequest()
        x.onreadystatechange = function() { if (x.readyState === 4 && job === j) finish(x.status === 200 ? x.responseText : "") }
        x.open(j.opts && j.opts.method ? j.opts.method : "GET", via + sites[j.site - 1] + j.path)
        if (j.opts && j.opts.headers) for (var h in j.opts.headers) x.setRequestHeader(h, j.opts.headers[h])
        x.send(j.opts && j.opts.body ? j.opts.body : null)
    }
    function finish(text) {
        var j = job, o = null
        job = null; limit.stop()
        try { if (text !== "") o = JSON.parse(text) } catch (e) {}
        j.done(o)
        if (jobs.length) next(); else if (!job) command(41, 0)
    }
    Timer { id: limit; interval: 25000; onTriggered: { var j = online.job; if (!j) return; online.finish(""); if (j.x) j.x.abort() } }

    // ---- the weather ----
    property var weather: null
    property double weatherOf: 0                  // when it came
    property var weatherAt: [0, 0]
    property double failed: 0
    property bool asking: false
    function look() {
        var now = Date.now()
        if (!awake || !placed) return
        if (pricesAsked && !loading && now - pricesOf > 3600000) prices()
        if (asking || now - failed < 60000) return
        if (weather && now - weatherOf < 1800000 && Math.abs(lat - weatherAt[0]) < 0.15 && Math.abs(lon - weatherAt[1]) < 0.25) return
        asking = true
        var here = [lat, lon]
        fetch(1, "/v1/forecast?latitude=" + lat.toFixed(1) + "&longitude=" + lon.toFixed(1) + "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m"
              + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
              + "&forecast_days=4&wind_speed_unit=mph&temperature_unit=fahrenheit&precipitation_unit=inch&timezone=auto", function(o) {
            asking = false
            if (o && o.current && o.hourly && o.daily) { weather = o; weatherOf = Date.now(); weatherAt = here; failed = 0 }
            else failed = Date.now()
        })
    }
    onAwakeChanged: soon.restart()
    onPageChanged: soon.restart()
    onLatChanged: soon.restart()
    onLonChanged: soon.restart()
    Timer { id: soon; interval: 50; onTriggered: online.look() }      // when all that changes together has
    Timer { interval: 20000; repeat: true; running: online.awake; onTriggered: online.look() }

    property string degrees: weather ? Math.round(weather.current.temperature_2m) + "°F" : ""
    function kind(code, day) {                    // the World Meteorological Organization's numbers, as Open-Meteo has them: a picture and words
        if (code === 0) return day ? ["sun", plane.tr("Clear", "晴")] : ["moon", plane.tr("Clear", "晴")]
        if (code <= 2) return [day ? "partly" : "moon", code === 1 ? plane.tr("Mostly clear", "大部晴朗") : plane.tr("Partly cloudy", "局部多云")]
        if (code === 3) return ["cloud", plane.tr("Cloudy", "多云")]
        if (code <= 48) return ["fog", plane.tr("Fog", "雾")]
        if (code <= 57) return ["rain", plane.tr("Drizzle", "毛毛雨")]
        if (code === 66 || code === 67) return ["rain", plane.tr("Freezing rain", "冻雨")]
        if (code <= 67) return ["rain", code === 61 ? plane.tr("Light rain", "小雨") : code === 65 ? plane.tr("Heavy rain", "大雨") : plane.tr("Rain", "雨")]
        if (code <= 77) return ["snow", plane.tr("Snow", "雪")]
        if (code <= 82) return ["rain", plane.tr("Showers", "阵雨")]
        if (code <= 86) return ["snow", plane.tr("Snow showers", "阵雪")]
        return ["storm", plane.tr("Thunderstorm", "雷暴")]
    }
    property var sky: weather ? kind(weather.current.weather_code, weather.current.is_day) : ["partly", ""]
    property var hours: {                         // the next seven: hour, picture, degrees, chance of rain
        var o = []
        if (!weather) return o
        var h = weather.hourly, first = weather.current.time.slice(0, 13)
        for (var i = 0; i < h.time.length && o.length < 7; i++) if (h.time[i].slice(0, 13) > first)
            o.push([((Number(h.time[i].slice(11, 13)) + 11) % 12 + 1) + (Number(h.time[i].slice(11, 13)) < 12 ? " AM" : " PM"), kind(h.weather_code[i], h.is_day[i])[0], Math.round(h.temperature_2m[i]) + "°", (h.precipitation_probability[i] || 0) + "%"])
        return o
    }
    property var days: {
        var o = [], d = weather ? weather.daily : null
        for (var i = 1; d && i < d.time.length && i < 4; i++) {
            var t = d.time[i].split("-")
            o.push([i === 1 ? plane.tr("Tomorrow", "明天") : plane.lang === "zh" ? ["星期日","星期一","星期二","星期三","星期四","星期五","星期六"][new Date(t[0], t[1] - 1, t[2]).getDay()] : Qt.formatDate(new Date(t[0], t[1] - 1, t[2]), "dddd"), kind(d.weather_code[i], 1), (d.precipitation_probability_max[i] || 0) + plane.tr("% rain", "% 降雨"), Math.round(d.temperature_2m_max[i]) + "° / " + Math.round(d.temperature_2m_min[i]) + "°"])
        }
        return o
    }

    // ---- fuel: real per-station prices from WEX Connect's guest backend (wmd.wexonline.com, the free app's
    // client-credentials token, no user account), sorted cheapest first for the chosen grade. If that fails,
    // nearby stations (Gas Station Atlas) and the state average (EnerStats, EIA data) are shown instead. ----
    property var stations: []                     // name, address, miles, dollars a gallon (0: no price)
    property real avg: 0                          // dollars a gallon, state average for the chosen fuel (fallback)
    property real cheapest: { var m = 0; for (var i = 0; i < stations.length; i++) if (stations[i][3] > 0 && (!m || stations[i][3] < m)) m = stations[i][3]; return m }
    property real price: cheapest > 0 ? cheapest : avg
    property int heard: 0
    property int loading: 0
    property double pricesOf: 0
    property string wexToken: ""
    function prices() {
        pricesOf = Date.now(); loading = 0
        var grade = fuel, rad = radius, sort = sortBy
        loading++
        fetch(5, "/oauth-service/uaa/oauth/token", function(o) {
            if (o && o.access_token) {
                wexToken = o.access_token
                fetch(5, "/site-locator-rest/fuelSites/v2?latitude=" + lat.toFixed(4) + "&longitude=" + lon.toFixed(4)
                      + "&pageNumber=0&pageSize=50&radius=" + rad + "&sortBy=" + (sort === "distance" ? "Distance" : "Price")
                      + "&fuelType=" + encodeURIComponent(fuelWex[grade]),
                      function(o2) {
                    loading--; heard++
                    if (o2 && o2.data && o2.data.length) {
                        stations = o2.data.map(function(r) {
                            return [r.name || r.brand || "Station",
                                    (r.address || "") + (r.city ? ", " + r.city : ""),
                                    Number(r.distance) || 0, Number(r.ppg) || 0]
                        }).filter(function(r) { return r[3] > 0 && r[2] <= rad + 0.05 })
                          .sort(function(a, b) { return sort === "distance" ? a[2] - b[2] : a[3] - b[3] }).slice(0, 6)
                        avg = 0
                    } else fallbackPrices(grade)
                }, { headers: { "Authorization": "Bearer " + wexToken } })
            } else { loading--; heard++; fallbackPrices(grade) }
        }, { method: "POST", body: "grant_type=client_credentials",
             headers: { "Authorization": "Basic d2V4Q29ubmVjdDpSTi01ekczWFFwRyVfX0Z0dnRDVXB3UWJeWEM2aGo/IVlXamdGSjJx",
                        "Content-Type": "application/x-www-form-urlencoded" } })
    }
    function fallbackPrices(grade) {
        loading++; fetch(3, "/api/near?lat=" + lat.toFixed(4) + "&lng=" + lon.toFixed(4) + "&type=gas&limit=20", function(o) {
            loading--; heard++
            if (o && o.results) stations = o.results.map(function(r) { return [r.brand || r.name, r.address || "", Number(r.distance_mi) || 0, 0] })
                .filter(function(r) { return r[2] <= radius + 0.05 }).sort(function(a, b) { return a[2] - b[2] }).slice(0, 6)
        })
        if (stateCode) { loading++; fetch(4, "/api/v1/states/" + stateCode + ".json", function(o) {
            loading--; heard++
            var d = o && o.data
            avg = d ? Number(grade === "DSL" ? d.diesel_usd_gal : d.gasoline_regular_usd_gal) || 0 : 0
        }) }
    }
    property var near: stations
}
