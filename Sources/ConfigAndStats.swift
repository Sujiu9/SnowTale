import Cocoa

// MARK: - 可扩展桌面世界（当前已实装：冬日童话 / 雨日童话，后续可继续扩展新世界）

enum AmbientTheme: Int, CaseIterable {
    case winter = 0
    case rain = 1

    var isWinter: Bool { self == .winter }
    var isRain: Bool { self == .rain }

    var title: String {
        switch self {
        case .winter: return "冬日童话"
        case .rain: return "雨日童话"
        }
    }

    var shortTitle: String {
        switch self {
        case .winter: return "冬日"
        case .rain: return "雨日"
        }
    }

    var emoji: String {
        switch self {
        case .winter: return "❄️"
        case .rain: return "🌧️"
        }
    }

    var statusVerb: String {
        switch self {
        case .winter: return "正在飘雪"
        case .rain: return "窗外细雨"
        }
    }

    var sfSymbol: String {
        switch self {
        case .winter: return "snowflake"
        case .rain: return "cloud.rain.fill"
        }
    }

    var heroTitle: String {
        switch self {
        case .winter: return "🎄 SnowTale"
        case .rain: return "🌧️ SnowTale · 雨日"
        }
    }

    var accentColor: NSColor {
        switch self {
        case .winter: return NSColor(calibratedRed: 0.42, green: 0.84, blue: 1.00, alpha: 1.0)
        case .rain: return NSColor(calibratedRed: 0.34, green: 0.78, blue: 0.98, alpha: 1.0)
        }
    }

    var pileFill: NSColor {
        switch self {
        case .winter: return NSColor(calibratedRed: 1.00, green: 0.985, blue: 0.955, alpha: 0.97)
        case .rain: return NSColor(calibratedRed: 0.56, green: 0.84, blue: 0.98, alpha: 0.36)
        }
    }

    var pileShade: NSColor {
        switch self {
        case .winter: return NSColor(calibratedRed: 0.52, green: 0.62, blue: 0.86, alpha: 0.90)
        case .rain: return NSColor(calibratedRed: 0.16, green: 0.42, blue: 0.68, alpha: 0.28)
        }
    }

    var pileRim: NSColor {
        switch self {
        case .winter: return NSColor(calibratedRed: 1.00, green: 0.86, blue: 0.52, alpha: 0.72)
        case .rain: return NSColor(calibratedRed: 0.80, green: 0.95, blue: 1.00, alpha: 0.82)
        }
    }

    var glintColor: NSColor {
        switch self {
        case .winter: return NSColor(calibratedRed: 1.00, green: 0.80, blue: 0.42, alpha: 1.0)
        case .rain: return NSColor(calibratedRed: 0.72, green: 0.93, blue: 1.00, alpha: 1.0)
        }
    }

    var skyTopColors: [CGColor] {
        switch self {
        case .winter:
            return [
                CGColor(red: 0.03, green: 0.07, blue: 0.20, alpha: 0.0),
                CGColor(red: 0.04, green: 0.09, blue: 0.24, alpha: 0.10),
                CGColor(red: 0.05, green: 0.10, blue: 0.28, alpha: 0.30),
            ]
        case .rain:
            return [
                CGColor(red: 0.04, green: 0.10, blue: 0.18, alpha: 0.0),
                CGColor(red: 0.06, green: 0.14, blue: 0.24, alpha: 0.10),
                CGColor(red: 0.08, green: 0.18, blue: 0.30, alpha: 0.26),
            ]
        }
    }

    var weatherSectionTitle: String {
        switch self {
        case .winter: return "🌨️ 天气微调"
        case .rain: return "🌧️ 雨幕微调"
        }
    }

    var intensityMeta: (title: String, left: String, right: String) {
        switch self {
        case .winter: return ("下雪强度", "微雪", "暴雪")
        case .rain: return ("雨滴密度", "稀疏", "密集")
        }
    }

    var sizeMeta: (title: String, left: String, right: String) {
        switch self {
        case .winter: return ("雪花大小", "细雪", "鹅毛")
        case .rain: return ("雨丝粗细", "微丝", "急雨")
        }
    }

    var depthMeta: (title: String, left: String, right: String) {
        switch self {
        case .winter: return ("积雪厚度", "薄霜", "深雪")
        case .rain: return ("水花弹跳", "柔润", "激溅")
        }
    }

    var quickPairMeta: [(togIcon: String, togTitle: String, actIcon: String, actTitle: String)] {
        switch self {
        case .winter:
            return [
                ("🏠", "窗口积雪", "💨", "摇落积雪"),
                ("🏔️", "Dock 积雪", "🌨️", "暴雪爆发"),
                ("🚜", "自动铲雪", "🚜", "立即铲雪"),
                ("⛄", "雪球雪人", "⛄", "堆个雪人"),
            ]
        case .rain:
            return [
                ("🏠", "窗顶流水", "💨", "甩落水珠"),
                ("🏔️", "Dock 落雨", "🌧️", "倾盆暴雨"),
                ("🐾", "雨天伙伴", "🐾", "放飞伙伴"),
                ("🌊", "空闲涨水", "🌊", "体验涨水"),
            ]
        }
    }

    var pileMaxScale: CGFloat {
        switch self {
        case .winter: return 1.0
        case .rain: return 0.20
        }
    }

    var particleCountScale: CGFloat {
        switch self {
        case .winter: return 1.0
        case .rain: return 0.90
        }
    }
}

// MARK: - 参数设置（随便改）

enum WeatherDisplayMode: Int, CaseIterable {
    case primary, secondary, all

    var title: String {
        switch self {
        case .primary: return "主屏"
        case .secondary: return "副屏"
        case .all: return "全部屏幕"
        }
    }
}

enum Cfg {
    private static var isLoading = false

    static var ambientTheme: AmbientTheme = .winter { didSet { persist("st_world_kind", ambientTheme.rawValue) } }
    static var focusAutoFade = false { didSet { persist("st_focus_fade", focusAutoFade) } }
    static var winterDisplayMode: WeatherDisplayMode = .primary { didSet { persist("st_winter_display", winterDisplayMode.rawValue) } }
    static var rainDisplayMode: WeatherDisplayMode = .primary { didSet { persist("st_rain_display", rainDisplayMode.rawValue) } }
    static var displayMode: WeatherDisplayMode {
        get { ambientTheme.isWinter ? winterDisplayMode : rainDisplayMode }
        set {
            if ambientTheme.isWinter { winterDisplayMode = newValue } else { rainDisplayMode = newValue }
        }
    }

    // 雨日童话专属参数
    static let rainBuddyLimit = 11
    static var rainUmbrellaEnabled = true { didSet { persist("st_rain_umbrella_on", rainUmbrellaEnabled) } }
    static var rainUmbrellaCount = 3 { didSet { persist("st_rain_umbrella_cnt", rainUmbrellaCount) } }
    static var rainBuddyPack = 0 { didSet { persist("st_rain_buddy_pack", rainBuddyPack) } } // 0=混搭, 1=萌宠专场, 2=吉卜力
    static var rainBuddySfxEnabled = true { didSet { persist("st_rain_buddy_sfx", rainBuddySfxEnabled) } }
    static var rainBuddyDockEnabled = true { didSet { persist("st_rain_buddy_dock", rainBuddyDockEnabled) } }
    static var rainIdleFloodEnabled = true { didSet { persist("st_rain_flood_on", rainIdleFloodEnabled) } }
    static var rainIdleFloodSeconds = 20 { didSet { persist("st_rain_flood_sec", rainIdleFloodSeconds) } }
    static var rainFloodPercent = 25 { didSet { persist("st_rain_flood_percent", rainFloodPercent) } }
    static var tideLifeEnabled = true { didSet { persist("st_tide_life", tideLifeEnabled) } }
    static var rainLightningEnabled = true { didSet { persist("st_rain_lightning", rainLightningEnabled) } }
    static var rainAudioEnabled = false { didSet { persist("st_rain_audio_on", rainAudioEnabled) } }
    static var rainAudioVolume: Float = 0.55 { didSet { persist("st_rain_audio_vol", rainAudioVolume) } }
    static var rainFallSpeed: CGFloat = 0.85 { didSet { persist("st_rain_speed", Double(rainFallSpeed)) } }

    private static func persist(_ key: String, _ value: Any) {
        guard !isLoading else { return }
        UserDefaults.standard.set(value, forKey: key)
    }

    static func loadAmbientPrefs() {
        isLoading = true
        defer { isLoading = false }
        let ud = UserDefaults.standard
        if ud.object(forKey: "st_world_kind") != nil {
            ambientTheme = AmbientTheme(rawValue: ud.integer(forKey: "st_world_kind")) ?? .winter
        }
        if ud.object(forKey: "st_focus_fade") != nil { focusAutoFade = ud.bool(forKey: "st_focus_fade") }
        if ud.object(forKey: "st_rain_umbrella_on") != nil { rainUmbrellaEnabled = ud.bool(forKey: "st_rain_umbrella_on") }
        if ud.object(forKey: "st_rain_umbrella_cnt") != nil { rainUmbrellaCount = max(0, min(rainBuddyLimit, ud.integer(forKey: "st_rain_umbrella_cnt"))) }
        if ud.object(forKey: "st_rain_buddy_pack") != nil { rainBuddyPack = max(0, min(2, ud.integer(forKey: "st_rain_buddy_pack"))) }
        if ud.object(forKey: "st_rain_buddy_sfx") != nil { rainBuddySfxEnabled = ud.bool(forKey: "st_rain_buddy_sfx") }
        if ud.object(forKey: "st_rain_buddy_dock") != nil { rainBuddyDockEnabled = ud.bool(forKey: "st_rain_buddy_dock") }
        winterDisplayMode = WeatherDisplayMode(rawValue: ud.integer(forKey: "st_winter_display")) ?? .primary
        rainDisplayMode = WeatherDisplayMode(rawValue: ud.integer(forKey: "st_rain_display")) ?? .primary
        if ud.object(forKey: "st_rain_flood_on") != nil { rainIdleFloodEnabled = ud.bool(forKey: "st_rain_flood_on") }
        if ud.object(forKey: "st_rain_flood_percent") != nil {
            rainFloodPercent = max(5, min(100, ud.integer(forKey: "st_rain_flood_percent")))
        }
        if ud.object(forKey: "st_tide_life") != nil { tideLifeEnabled = ud.bool(forKey: "st_tide_life") }
        if ud.object(forKey: "st_rain_flood_sec") != nil {
            let v = ud.integer(forKey: "st_rain_flood_sec")
            rainIdleFloodSeconds = (v <= 0) ? 0 : max(10, v)
        }
        if ud.object(forKey: "st_rain_lightning") != nil { rainLightningEnabled = ud.bool(forKey: "st_rain_lightning") }
        if ud.object(forKey: "st_rain_audio_on") != nil { rainAudioEnabled = ud.bool(forKey: "st_rain_audio_on") }
        if ud.object(forKey: "st_rain_audio_vol") != nil { rainAudioVolume = max(0, min(1, ud.float(forKey: "st_rain_audio_vol"))) }
        if ud.object(forKey: "st_rain_speed") != nil { rainFallSpeed = max(0.35, min(1.80, CGFloat(ud.double(forKey: "st_rain_speed")))) }

        // 冬日童话 & 通用面板参数持久化恢复
        if ud.object(forKey: "st_target_flakes") != nil { targetFlakes = max(40, min(950, ud.integer(forKey: "st_target_flakes"))) }
        if ud.object(forKey: "st_flake_size") != nil { flakeSizeScale = max(0.55, min(1.65, CGFloat(ud.double(forKey: "st_flake_size")))) }
        if ud.object(forKey: "st_wind_bias") != nil { windBias = max(-1.0, min(1.0, CGFloat(ud.double(forKey: "st_wind_bias")))) }
        if ud.object(forKey: "st_drift_depth") != nil { driftDepth = max(10, min(48, CGFloat(ud.double(forKey: "st_drift_depth")))) }
        if ud.object(forKey: "st_snow_on_windows") != nil { snowOnWindows = ud.bool(forKey: "st_snow_on_windows") }
        if ud.object(forKey: "st_snow_on_dock") != nil { snowOnDock = ud.bool(forKey: "st_snow_on_dock") }
        if ud.object(forKey: "st_dock_hover_drop") != nil { dockHoverDropSnow = ud.bool(forKey: "st_dock_hover_drop") }
        if ud.object(forKey: "st_auto_clear") != nil { autoClear = ud.bool(forKey: "st_auto_clear") }
        if ud.object(forKey: "st_snowballs_on") != nil { snowballsEnabled = ud.bool(forKey: "st_snowballs_on") }
        if ud.object(forKey: "st_buddy_on") != nil { dockBuddyEnabled = ud.bool(forKey: "st_buddy_on") }
        if let savedCounts = ud.array(forKey: "st_buddy_counts") as? [Int], savedCounts.count == WinterSpecies.allCases.count {
            buddyCounts = savedCounts.map { max(0, min(3, $0)) }
        }
        if ud.object(forKey: "st_plow_style") != nil { plowStyle = max(0, min(3, ud.integer(forKey: "st_plow_style"))) }
        if ud.object(forKey: "st_plow_speed") != nil { plowSpeedScale = max(0.5, min(2.2, CGFloat(ud.double(forKey: "st_plow_speed")))) }
        if ud.object(forKey: "st_garlands_on") != nil { garlandsEnabled = ud.bool(forKey: "st_garlands_on") }
        if ud.object(forKey: "st_garland_preset") != nil { garlandPreset = max(0, min(3, ud.integer(forKey: "st_garland_preset"))) }
        if ud.object(forKey: "st_garland_twinkle") != nil { garlandTwinkle = max(0, min(1, CGFloat(ud.double(forKey: "st_garland_twinkle")))) }
        if ud.object(forKey: "st_trees_on") != nil { christmasTreesEnabled = ud.bool(forKey: "st_trees_on") }
        if ud.object(forKey: "st_tree_placement") != nil { christmasTreePlacement = max(0, min(2, ud.integer(forKey: "st_tree_placement"))) }
        if ud.object(forKey: "st_show_over_fs") != nil { showOverFullscreen = ud.bool(forKey: "st_show_over_fs") }
        if ud.object(forKey: "st_allow_capture") != nil { allowScreenCapture = ud.bool(forKey: "st_allow_capture") }
        if ud.object(forKey: "st_save_battery") != nil { saveBattery = ud.bool(forKey: "st_save_battery") }
        if ud.object(forKey: "st_saver_idle_sec") != nil { screensaverIdleSeconds = max(0, ud.integer(forKey: "st_saver_idle_sec")) }
        if ud.object(forKey: "st_jingle_on") != nil { jingle = ud.bool(forKey: "st_jingle_on") }
    }

    static func saveAmbientPrefs() {
        guard !isLoading else { return }
        let ud = UserDefaults.standard
        ud.set(ambientTheme.rawValue, forKey: "st_world_kind")
        ud.set(focusAutoFade, forKey: "st_focus_fade")
        ud.set(rainUmbrellaEnabled, forKey: "st_rain_umbrella_on")
        ud.set(rainUmbrellaCount, forKey: "st_rain_umbrella_cnt")
        ud.set(rainBuddyPack, forKey: "st_rain_buddy_pack")
        ud.set(rainBuddySfxEnabled, forKey: "st_rain_buddy_sfx")
        ud.set(rainBuddyDockEnabled, forKey: "st_rain_buddy_dock")
        ud.set(rainDisplayMode.rawValue, forKey: "st_rain_display")
        ud.set(winterDisplayMode.rawValue, forKey: "st_winter_display")
        ud.set(rainIdleFloodEnabled, forKey: "st_rain_flood_on")
        ud.set(rainIdleFloodSeconds, forKey: "st_rain_flood_sec")
        ud.set(rainFloodPercent, forKey: "st_rain_flood_percent")
        ud.set(tideLifeEnabled, forKey: "st_tide_life")
        ud.set(rainLightningEnabled, forKey: "st_rain_lightning")
        ud.set(rainAudioEnabled, forKey: "st_rain_audio_on")
        ud.set(rainAudioVolume, forKey: "st_rain_audio_vol")
        ud.set(Double(rainFallSpeed), forKey: "st_rain_speed")
        ud.set(targetFlakes, forKey: "st_target_flakes")
        ud.set(Double(flakeSizeScale), forKey: "st_flake_size")
        ud.set(Double(windBias), forKey: "st_wind_bias")
        ud.set(Double(driftDepth), forKey: "st_drift_depth")
        ud.set(snowOnWindows, forKey: "st_snow_on_windows")
        ud.set(snowOnDock, forKey: "st_snow_on_dock")
        ud.set(dockHoverDropSnow, forKey: "st_dock_hover_drop")
        ud.set(autoClear, forKey: "st_auto_clear")
        ud.set(snowballsEnabled, forKey: "st_snowballs_on")
        ud.set(dockBuddyEnabled, forKey: "st_buddy_on")
        ud.set(buddyCounts, forKey: "st_buddy_counts")
        ud.set(plowStyle, forKey: "st_plow_style")
        ud.set(Double(plowSpeedScale), forKey: "st_plow_speed")
        ud.set(garlandsEnabled, forKey: "st_garlands_on")
        ud.set(garlandPreset, forKey: "st_garland_preset")
        ud.set(Double(garlandTwinkle), forKey: "st_garland_twinkle")
        ud.set(christmasTreesEnabled, forKey: "st_trees_on")
        ud.set(christmasTreePlacement, forKey: "st_tree_placement")
        ud.set(showOverFullscreen, forKey: "st_show_over_fs")
        ud.set(allowScreenCapture, forKey: "st_allow_capture")
        ud.set(saveBattery, forKey: "st_save_battery")
        ud.set(screensaverIdleSeconds, forKey: "st_saver_idle_sec")
        ud.set(jingle, forKey: "st_jingle_on")
    }

    static var targetFlakes = 340 { didSet { persist("st_target_flakes", targetFlakes) } }
    static var flakeSizeScale: CGFloat = 1.0 { didSet { persist("st_flake_size", Double(flakeSizeScale)) } }
    static var windBias: CGFloat = 0 { didSet { persist("st_wind_bias", Double(windBias)) } }
    static var driftDepth: CGFloat = 24 { didSet { persist("st_drift_depth", Double(driftDepth)) } }
    static var windowPileMax: CGFloat { max(4, driftDepth * 0.68 * ambientTheme.pileMaxScale) }
    static var dockPileMax: CGFloat { max(5, driftDepth * 0.85 * ambientTheme.pileMaxScale) }
    static var groundPileMax: CGFloat { max(5, driftDepth * ambientTheme.pileMaxScale) }

    static let colW: CGFloat = 3             // 积雪高度图每一列的宽度（像素）
    static let gravity: CGFloat = 900        // 雪滑落时的重力
    static var pollInterval: Double { saveBattery ? 1.0 / 4.0 : 1.0 / 12.0 }
    static let maxClumps = 900               // 同时存在的下落雪团上限
    static let dockPad: CGFloat = 10         // 图标区域两侧延伸至 Dock 顶面圆角边缘
    static let dockTopOffset: CGFloat = -1   // 雪浮在程序坞上方就调小，陷进程序坞里就调大
    static var intensityFraction: CGFloat {  // 0.0 (微雪 40) ... 1.0 (暴雪 950)
        max(0, min(1, CGFloat(targetFlakes - 40) / 910.0))
    }
    static var fallSpeed: CGFloat {          // 下落速度随雪势联动（微雪 1.15x ... 暴雪 3.10x）
        1.15 + intensityFraction * 1.95
    }
    static var gustScale: CGFloat {          // 阵风起伏随雪势联动（微雪 0.75x ... 暴雪 1.85x）
        0.75 + intensityFraction * 1.10
    }
    static let flakesInFront = true          // 部分最小的雪花落在窗口前面，这样能落到程序坞上
    static let inFrontFraction: CGFloat = 0.45 // 最小那一层里落在最前面的比例（0...1）
    static let ballStartRadius: CGFloat = 3  // 新雪球的起始半径
    static let ballMaxRadius: CGFloat = 28   // 雪球长到这个尺寸就不再变大
    static let maxBalls = 20                 // 停放着的雪球超过这个数量时，被移除最旧的那些
    static let dockGain: CGFloat = 3.0       // 落到程序坞上的雪按这个倍数计算，好让它堆得起来

    static var snowOnWindows = true { didSet { persist("st_snow_on_windows", snowOnWindows) } }
    static var snowOnDock = true { didSet { persist("st_snow_on_dock", snowOnDock) } }
    static var dockHoverDropSnow = false { didSet { persist("st_dock_hover_drop", dockHoverDropSnow) } }
    static var autoClear = true { didSet { persist("st_auto_clear", autoClear) } }
    static var snowballsEnabled = true { didSet { persist("st_snowballs_on", snowballsEnabled) } }
    static var dockBuddyEnabled = true { didSet { persist("st_buddy_on", dockBuddyEnabled) } }
    static var buddyCounts: [Int] = Array(repeating: 1, count: WinterSpecies.allCases.count) { didSet { persist("st_buddy_counts", buddyCounts) } }
    static var plowStyle = 0 { didSet { persist("st_plow_style", plowStyle) } }
    static var plowSpeedScale: CGFloat = 1.0 { didSet { persist("st_plow_speed", Double(plowSpeedScale)) } }
    static var plowLivePreview = true        // 调配模式：点击涂装配色时实时预览推车效果
    static let cleanupThreshold: CGFloat = 0.8  // 触发铲雪车的地面堆积程度（0...1）
    static let sweepDuration: CGFloat = 7.0  // 铲雪车走完整个屏幕需要的基准秒数
    static var sweepInterval: CGFloat = 180  // 距上次清扫这么多秒后铲雪车也会自己出来

    static var garlandsEnabled = true { didSet { persist("st_garlands_on", garlandsEnabled) } }
    static var garlandPreset = 0 { didSet { persist("st_garland_preset", garlandPreset) } }
    static var garlandTwinkle: CGFloat = 0.45 { didSet { persist("st_garland_twinkle", Double(garlandTwinkle)) } }

    static var christmasTreesEnabled = true { didSet { persist("st_trees_on", christmasTreesEnabled) } }
    static var christmasTreePlacement = 0 { didSet { persist("st_tree_placement", christmasTreePlacement) } }

    static var showOverFullscreen = true { didSet { persist("st_show_over_fs", showOverFullscreen) } }
    static var allowScreenCapture = true { didSet { persist("st_allow_capture", allowScreenCapture) } }
    static var saveBattery = false { didSet { persist("st_save_battery", saveBattery) } }
    static var screensaverIdleSeconds = 0 { didSet { persist("st_saver_idle_sec", screensaverIdleSeconds) } }

    static var reindeerInterval: CGFloat = 600  // 驯鹿多久飞过一次
    static var jingle = false { didSet { persist("st_jingle_on", jingle) } }
    static var santaWithReindeer = true      // 圣诞老人驾驭驯鹿雪橇开关
    static let reindeerFlightDuration: CGFloat = 9.0  // 驯鹿一次飞过的秒数

    static var effectiveTargetFlakes: Int {
        let base = saveBattery ? min(targetFlakes, 120) : targetFlakes
        return max(18, Int((CGFloat(base) * ambientTheme.particleCountScale).rounded()))
    }
}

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

// MARK: - Find the Dock (uses macOS CoreDock live geometry, with Accessibility fallback)

private typealias CoreDockGetRectFn = @convention(c) (UnsafeMutablePointer<CGRect>) -> Void
private typealias CoreDockGetOrientationFn = @convention(c) (UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Void
private typealias CoreDockGetAutoHideFn = @convention(c) () -> Bool

private let dynamicCoreDockGetRect: CoreDockGetRectFn? = {
    let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
    guard let sym = dlsym(rtldDefault, "CoreDockGetRect") else { return nil }
    return unsafeBitCast(sym, to: CoreDockGetRectFn.self)
}()

private let dynamicCoreDockGetOrientation: CoreDockGetOrientationFn? = {
    let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
    guard let sym = dlsym(rtldDefault, "CoreDockGetOrientationAndPinning") else { return nil }
    return unsafeBitCast(sym, to: CoreDockGetOrientationFn.self)
}()

private let dynamicCoreDockGetAutoHide: CoreDockGetAutoHideFn? = {
    let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
    guard let sym = dlsym(rtldDefault, "CoreDockGetAutoHideEnabled") else { return nil }
    return unsafeBitCast(sym, to: CoreDockGetAutoHideFn.self)
}()

@MainActor final class DockTracker {
    nonisolated static func isAutoHideEnabled() -> Bool {
        if let fn = dynamicCoreDockGetAutoHide {
            return fn()
        }
        return UserDefaults(suiteName: "com.apple.dock")?.bool(forKey: "autohide") ?? false
    }
    private(set) var isTrusted = false
    private var warned = false
    private var fetching = false
    private let queue = DispatchQueue(label: "winter.dock-tracker", qos: .utility)

    init() {
        isTrusted = AXIsProcessTrusted()
    }

    @discardableResult
    func refreshTrust() -> Bool {
        isTrusted = AXIsProcessTrusted()
        return isTrusted
    }

    func requestTrustAndOpenSettings() {
        if refreshTrust() { return }
        let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        isTrusted = AXIsProcessTrustedWithOptions(opts)
        if isTrusted { return }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Asynchronously query the Dock icon area frame so Accessibility IPC never blocks the 60fps main loop.
    func fetchFrame(_ completion: @escaping @MainActor (CGRect?, String, Bool) -> Void) {
        guard !fetching else { return }
        fetching = true
        let wasWarned = warned
        queue.async { [weak self] in
            let (rect, err, nowTrusted, shouldWarn) = Self.queryFrame(wasWarned: wasWarned)
            Task { @MainActor in
                guard let self = self else { return }
                self.fetching = false
                self.isTrusted = nowTrusted
                if shouldWarn {
                    self.warned = true
                    print("❄︎ 想精确贴合程序坞：请到「系统设置 → 隐私与安全性 → 辅助功能」勾选本应用（目前将按屏幕底部估算程序坞区域）。")
                }
                completion(rect, err, nowTrusted)
            }
        }
    }

    /// Frame of the outer Dock glass pill (global macOS coordinates, origin top-left); nil if unavailable or not bottom Dock
    nonisolated private static func queryFrame(wasWarned: Bool) -> (CGRect?, String, Bool, Bool) {
        if let getRect = dynamicCoreDockGetRect, let getOri = dynamicCoreDockGetOrientation {
            var cdRect = CGRect.zero
            var ori: Int32 = 0
            var pin: Int32 = 0
            getRect(&cdRect)
            getOri(&ori, &pin)
            // ori == 2 means bottom Dock; cdRect is the exact live outer Dock pill frame (no permissions needed)
            if ori == 2, cdRect.width > 60, cdRect.height > 16 {
                return (cdRect, "", true, false)
            }
        }

        let isTrusted = AXIsProcessTrusted()
        if !isTrusted {
            return (nil, "未获得辅助功能权限", false, !wasWarned)
        }
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            return (nil, "未找到程序坞进程", true, false)
        }
        let axApp = AXUIElementCreateApplication(dock.processIdentifier)
        var childrenRef: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(axApp, kAXChildrenAttribute as CFString, &childrenRef)
        guard err == .success, let children = childrenRef as? [AXUIElement] else {
            return (nil, "无法读取程序坞子元素（AXError \(err.rawValue)）", true, false)
        }
        var roles: [String] = []
        for child in children {
            var roleRef: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef)
            let role = (roleRef as? String) ?? "?"
            roles.append(role)
            guard role == kAXListRole else { continue }
            var posRef: CFTypeRef?
            var sizeRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(child, kAXPositionAttribute as CFString, &posRef) == .success,
                  AXUIElementCopyAttributeValue(child, kAXSizeAttribute as CFString, &sizeRef) == .success,
                  let pv = posRef, let sv = sizeRef,
                  CFGetTypeID(pv) == AXValueGetTypeID(), CFGetTypeID(sv) == AXValueGetTypeID() else { continue }
            var pos = CGPoint.zero
            var sz = CGSize.zero
            AXValueGetValue(pv as! AXValue, .cgPoint, &pos)
            AXValueGetValue(sv as! AXValue, .cgSize, &sz)
            return (CGRect(x: pos.x - Cfg.dockPad, y: pos.y, width: sz.width + 2 * Cfg.dockPad, height: sz.height), "", true, false)
        }
        return (nil, "程序坞子元素中没有 AXList（角色：\(roles)）", true, false)
    }
}

