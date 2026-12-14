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

    var intensityLevels: [String] {
        switch self {
        case .winter: return ["微雪", "小雪", "中雪", "大雪", "暴雪"]
        case .rain: return ["稀疏", "轻柔", "适中", "密集", "倾盆"]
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

// MARK: - 渲染参数与运行时状态（持久化字段见 AmbientPreferences.swift）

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
    static let rainBuddyLimit = 11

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

    static var plowLivePreview = true        // 调配模式：点击涂装配色时实时预览推车效果
    static let cleanupThreshold: CGFloat = 0.8  // 触发铲雪车的地面堆积程度（0...1）
    static let sweepDuration: CGFloat = 7.0  // 铲雪车走完整个屏幕需要的基准秒数
    static var sweepInterval: CGFloat = 180  // 距上次清扫这么多秒后铲雪车也会自己出来

    static var reindeerInterval: CGFloat = 600  // 驯鹿多久飞过一次
    static var santaWithReindeer = true      // 圣诞老人驾驭驯鹿雪橇开关
    static let reindeerFlightDuration: CGFloat = 9.0  // 驯鹿一次飞过的秒数

    static var effectiveTargetFlakes: Int {
        let base = saveBattery ? min(targetFlakes, 120) : targetFlakes
        return max(18, Int((CGFloat(base) * ambientTheme.particleCountScale).rounded()))
    }
}
