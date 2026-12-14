import Cocoa

@MainActor final class Stats {
    static let shared = Stats()
    var flakesToday: Int = 0
    var snowmenBuilt: Int = 0
    var plowTrips: Int = 0
    private var dayKey: String = ""
    private var dirty = false
    private var lastFlush = CACurrentMediaTime()

    private static let dayFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private init() {
        let ud = UserDefaults.standard
        let today = Self.dayFmt.string(from: Date())
        let savedDay = ud.string(forKey: "wic_stats_day") ?? today
        dayKey = today
        flakesToday = (savedDay == today) ? ud.integer(forKey: "wic_flakes_today") : 0
        snowmenBuilt = ud.integer(forKey: "wic_snowmen_built")
        plowTrips = ud.integer(forKey: "wic_plow_trips")
    }

    func rollDayIfNeeded() {
        let today = Self.dayFmt.string(from: Date())
        if today != dayKey {
            dayKey = today
            flakesToday = 0
            dirty = true
        }
    }

    func addFlakeLanded() {
        rollDayIfNeeded()
        flakesToday += 1
        dirty = true
        if CACurrentMediaTime() - lastFlush > 2.5 { flush() }
    }

    func addSnowman() {
        snowmenBuilt += 1
        dirty = true
        flush()
    }

    func addPlowTrip() {
        plowTrips += 1
        dirty = true
        flush()
    }

    func flush() {
        guard dirty else { return }
        dirty = false
        lastFlush = CACurrentMediaTime()
        let ud = UserDefaults.standard
        ud.set(dayKey, forKey: "wic_stats_day")
        ud.set(flakesToday, forKey: "wic_flakes_today")
        ud.set(snowmenBuilt, forKey: "wic_snowmen_built")
        ud.set(plowTrips, forKey: "wic_plow_trips")
    }
}
