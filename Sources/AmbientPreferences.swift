import Foundation

// MARK: - 偏好存取

private protocol AmbientPreferenceEntry {
    func load()
    func save()
}

/// 渲染循环只读取内存。恢复时直接更新缓存，交互时只写变更的键。
@propertyWrapper
final class AmbientPreference<Value>: AmbientPreferenceEntry {
    private let key: String
    private let read: (UserDefaults, String) -> Value?
    private let encode: (Value) -> Any
    private var cached: Value

    private init(_ key: String, initial: Value, encode: @escaping (Value) -> Any = { $0 },
                 read: @escaping (UserDefaults, String) -> Value?) {
        self.key = key
        self.cached = initial
        self.encode = encode
        self.read = read
    }

    var wrappedValue: Value {
        get { cached }
        set {
            cached = newValue
            save()
        }
    }

    func load() {
        if let value = read(UserDefaults.standard, key) { cached = value }
    }

    func save() {
        let defaults = UserDefaults.standard
        let value = encode(cached)
        // NSNumber 将 0/1 与 false/true 判为相等；保存时仍要恢复原来的 plist 类型。
        if let stored = defaults.object(forKey: key) as? NSObject,
           CFGetTypeID(stored) == CFGetTypeID(value as AnyObject), stored.isEqual(value) { return }
        defaults.set(value, forKey: key)
    }

    convenience init(wrappedValue: Bool, _ key: String) where Value == Bool {
        self.init(key, initial: wrappedValue) { defaults, key in
            defaults.object(forKey: key) == nil ? nil : defaults.bool(forKey: key)
        }
    }

    convenience init(wrappedValue: Int, _ key: String, normalize: @escaping (Int) -> Int = { $0 }) where Value == Int {
        self.init(key, initial: wrappedValue) { defaults, key in
            guard defaults.object(forKey: key) != nil else { return nil }
            return normalize(defaults.integer(forKey: key))
        }
    }

    convenience init(wrappedValue: CGFloat, _ key: String, range: ClosedRange<CGFloat>) where Value == CGFloat {
        self.init(key, initial: wrappedValue, encode: { Double($0) }) { defaults, key in
            guard defaults.object(forKey: key) != nil else { return nil }
            return max(range.lowerBound, min(range.upperBound, CGFloat(defaults.double(forKey: key))))
        }
    }

    convenience init(wrappedValue: Float, _ key: String, range: ClosedRange<Float>) where Value == Float {
        self.init(key, initial: wrappedValue) { defaults, key in
            guard defaults.object(forKey: key) != nil else { return nil }
            return max(range.lowerBound, min(range.upperBound, defaults.float(forKey: key)))
        }
    }

    convenience init(wrappedValue: [String], _ key: String) where Value == [String] {
        self.init(key, initial: wrappedValue) { defaults, key in
            defaults.stringArray(forKey: key)
        }
    }

    convenience init(wrappedValue: Value, _ key: String, resetIfMissing: Bool = false)
        where Value: RawRepresentable, Value.RawValue == Int {
        self.init(key, initial: wrappedValue, encode: { $0.rawValue }) { defaults, key in
            guard defaults.object(forKey: key) != nil else { return resetIfMissing ? wrappedValue : nil }
            return Value(rawValue: defaults.integer(forKey: key)) ?? wrappedValue
        }
    }

    convenience init(wrappedValue: [Int], _ key: String, range: ClosedRange<Int>) where Value == [Int] {
        self.init(key, initial: wrappedValue) { defaults, key in
            guard let values = defaults.array(forKey: key) as? [Int], values.count == wrappedValue.count else { return nil }
            return values.map { max(range.lowerBound, min(range.upperBound, $0)) }
        }
    }
}

// MARK: - 保留 Cfg 的静态接口、原键名与读取时的校验规则

extension Cfg {
    @AmbientPreference("st_world_kind") static var ambientTheme: AmbientTheme = .winter
    @AmbientPreference("st_focus_fade") static var focusAutoFade = false
    @AmbientPreference("st_winter_display", resetIfMissing: true) static var winterDisplayMode: WeatherDisplayMode = .primary
    @AmbientPreference("st_rain_display", resetIfMissing: true) static var rainDisplayMode: WeatherDisplayMode = .primary
    @AmbientPreference("st_aurora_display", resetIfMissing: true) static var auroraDisplayMode: WeatherDisplayMode = .primary

    static var displayMode: WeatherDisplayMode {
        get {
            switch ambientTheme {
            case .winter: return winterDisplayMode
            case .rain: return rainDisplayMode
            case .aurora: return auroraDisplayMode
            }
        }
        set {
            switch ambientTheme {
            case .winter: winterDisplayMode = newValue
            case .rain: rainDisplayMode = newValue
            case .aurora: auroraDisplayMode = newValue
            }
        }
    }

    static let auroraHeightRange: ClosedRange<CGFloat> = 0.1...1
    static let auroraSpeedRange: ClosedRange<CGFloat> = 0.1...3
    static let auroraMeteorRange: ClosedRange<CGFloat> = 0...3
    @AmbientPreference("st_aurora_brightness", range: 0...1) static var auroraBrightness: CGFloat = 0.7
    @AmbientPreference("st_aurora_height", range: auroraHeightRange) static var auroraHeight: CGFloat = 0.4
    @AmbientPreference("st_aurora_speed", range: auroraSpeedRange) static var auroraSpeed: CGFloat = 1
    @AmbientPreference("st_aurora_palette", normalize: { (0...4).contains($0) ? $0 : 0 }) static var auroraPalette: Int = 0
    @AmbientPreference("st_aurora_stars", range: 0...1) static var auroraStars: CGFloat = 0.5
    @AmbientPreference("st_aurora_meteor_rate", range: auroraMeteorRange) static var auroraMeteorRate: CGFloat = 1
    @AmbientPreference("st_aurora_idle") static var auroraIdle = true
    @AmbientPreference("st_aurora_trails") static var auroraTrails = false
    @AmbientPreference("st_aurora_moon") static var auroraMoon = true
    @AmbientPreference("st_aurora_whale") static var auroraWhale = true
    @AmbientPreference("st_aurora_buddies") static var auroraBuddies = true

    @AmbientPreference("st_rain_umbrella_on") static var rainUmbrellaEnabled = true
    @AmbientPreference("st_rain_umbrella_cnt", normalize: { max(0, min(Cfg.rainBuddyLimit, $0)) })
    static var rainUmbrellaCount = 3
    @AmbientPreference("st_rain_buddy_pack", normalize: { max(0, min(3, $0)) }) static var rainBuddyPack = 0
    @AmbientPreference("st_custom_companions") static var customCompanionIDs: [String] = ["minuet", "corgi", "ragdoll"]
    @AmbientPreference("st_rain_buddy_sfx") static var rainBuddySfxEnabled = true
    @AmbientPreference("st_rain_buddy_dock") static var rainBuddyDockEnabled = true
    @AmbientPreference("st_rain_flood_on") static var rainIdleFloodEnabled = true
    @AmbientPreference("st_rain_flood_sec", normalize: { $0 <= 0 ? 0 : max(10, $0) }) static var rainIdleFloodSeconds = 20
    @AmbientPreference("st_rain_flood_percent", normalize: { max(5, min(100, $0)) }) static var rainFloodPercent = 25
    @AmbientPreference("st_tide_life") static var tideLifeEnabled = true
    @AmbientPreference("st_rain_lightning") static var rainLightningEnabled = true
    @AmbientPreference("st_rain_audio_on") static var rainAudioEnabled = false
    @AmbientPreference("st_rain_audio_vol", range: 0...1) static var rainAudioVolume: Float = 0.55
    @AmbientPreference("st_rain_speed", range: 0.35...1.80) static var rainFallSpeed: CGFloat = 0.85

    @AmbientPreference("st_target_flakes", normalize: { max(40, min(950, $0)) }) static var targetFlakes = 340
    @AmbientPreference("st_flake_size", range: 0.55...1.65) static var flakeSizeScale: CGFloat = 1.0
    @AmbientPreference("st_wind_bias", range: -1...1) static var windBias: CGFloat = 0
    @AmbientPreference("st_drift_depth", range: 10...48) static var driftDepth: CGFloat = 24
    @AmbientPreference("st_snow_on_windows") static var snowOnWindows = true
    @AmbientPreference("st_snow_on_dock") static var snowOnDock = true
    @AmbientPreference("st_dock_hover_drop") static var dockHoverDropSnow = false
    @AmbientPreference("st_auto_clear") static var autoClear = true
    @AmbientPreference("st_snowballs_on") static var snowballsEnabled = true
    @AmbientPreference("st_buddy_on") static var dockBuddyEnabled = true
    @AmbientPreference("st_buddy_counts", range: 0...3)
    static var buddyCounts: [Int] = Array(repeating: 1, count: WinterSpecies.allCases.count)
    @AmbientPreference("st_plow_style", normalize: { max(0, min(3, $0)) }) static var plowStyle = 0
    @AmbientPreference("st_plow_speed", range: 0.5...2.2) static var plowSpeedScale: CGFloat = 1.0
    @AmbientPreference("st_garlands_on") static var garlandsEnabled = true
    @AmbientPreference("st_garland_preset", normalize: { max(0, min(3, $0)) }) static var garlandPreset = 0
    @AmbientPreference("st_garland_twinkle", range: 0...1) static var garlandTwinkle: CGFloat = 0.45
    @AmbientPreference("st_trees_on") static var christmasTreesEnabled = true
    @AmbientPreference("st_tree_placement", normalize: { max(0, min(2, $0)) }) static var christmasTreePlacement = 0

    @AmbientPreference("st_show_over_fs") static var showOverFullscreen = true
    @AmbientPreference("st_allow_capture") static var allowScreenCapture = true
    @AmbientPreference("st_save_battery") static var saveBattery = false
    @AmbientPreference("st_saver_idle_sec", normalize: { max(0, $0) }) static var screensaverIdleSeconds = 0
    @AmbientPreference("st_jingle_on") static var jingle = false

    // 仅在启动、显式重载与保存时遍历；新增持久化字段时在这里注册一次。
    private static let ambientPreferences: [AmbientPreferenceEntry] = [
        _ambientTheme, _focusAutoFade, _winterDisplayMode, _rainDisplayMode, _auroraDisplayMode,
        _auroraBrightness, _auroraHeight, _auroraSpeed, _auroraPalette, _auroraStars, _auroraMeteorRate,
        _auroraIdle, _auroraTrails, _auroraMoon, _auroraWhale, _auroraBuddies,
        _rainUmbrellaEnabled, _rainUmbrellaCount, _rainBuddyPack, _customCompanionIDs, _rainBuddySfxEnabled, _rainBuddyDockEnabled,
        _rainIdleFloodEnabled, _rainIdleFloodSeconds, _rainFloodPercent, _tideLifeEnabled,
        _rainLightningEnabled, _rainAudioEnabled, _rainAudioVolume, _rainFallSpeed,
        _targetFlakes, _flakeSizeScale, _windBias, _driftDepth, _snowOnWindows, _snowOnDock,
        _dockHoverDropSnow, _autoClear, _snowballsEnabled, _dockBuddyEnabled, _buddyCounts,
        _plowStyle, _plowSpeedScale, _garlandsEnabled, _garlandPreset, _garlandTwinkle,
        _christmasTreesEnabled, _christmasTreePlacement,
        _showOverFullscreen, _allowScreenCapture, _saveBattery, _screensaverIdleSeconds, _jingle,
    ]

    static func loadAmbientPrefs() {
        ambientPreferences.forEach { $0.load() }
    }

    static func saveAmbientPrefs() {
        ambientPreferences.forEach { $0.save() }
    }
}
