import SpriteKit

// 出场顺序也用于浅水和省电模式，尽量让不同颜色、轮廓交错出现。
enum TideSpecies: String, CaseIterable {
    case clownfish, shrimp, gramma, jelly, turtle, mandarin, octopus, butterfly

    var width: CGFloat {
        switch self {
        case .turtle: return 82
        case .octopus, .mandarin, .butterfly: return 66
        case .jelly: return 54
        case .shrimp: return 48
        case .clownfish, .gramma: return 59
        }
    }

    var isFish: Bool {
        switch self {
        case .clownfish, .gramma, .mandarin, .butterfly: return true
        default: return false
        }
    }
}

/// 每种生物只保留一张透明贴图，所有实例共用预计算的周期变形网格。
@MainActor final class TideArtwork {
    private static var cache: [TideSpecies: TideArtwork] = [:]
    private static var textures: [String: SKTexture] = [:]
    let texture: SKTexture
    let size: CGSize
    let poses: [SKWarpGeometryGrid]

    static func load(_ name: String) -> SKTexture? {
        if let texture = textures[name] { return texture }
        let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "TideLife")
            ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("assets/tide_life/\(name).png")
        guard let image = NSImage(contentsOf: url) else { return nil }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        textures[name] = texture
        return texture
    }

    static func forSpecies(_ species: TideSpecies) -> TideArtwork {
        if let art = cache[species] { return art }
        let art = TideArtwork(species)
        cache[species] = art
        return art
    }

    private init(_ species: TideSpecies) {
        texture = Self.load(species.rawValue) ?? SKTexture()
        let pixels = texture.size()
        size = CGSize(width: species.width, height: species.width * pixels.height / max(1, pixels.width))
        let columns = 12, rows = 10
        var points: [SIMD2<Float>] = []
        for j in 0...rows {
            for i in 0...columns {
                points.append(SIMD2(Float(i) / Float(columns), Float(j) / Float(rows)))
            }
        }
        let frameCount = 32
        poses = (0..<frameCount).map { frame in
            let phase = Float(frame) * 2 * .pi / Float(frameCount)
            let shifted = points.map { Self.deform($0, species, phase) }
            return SKWarpGeometryGrid(columns: columns, rows: rows,
                                      sourcePositions: points, destinationPositions: shifted)
        }
    }

    // 贴图统一朝右；坐标从左下角开始，保留眼睛和面部比例。
    private static func deform(_ p: SIMD2<Float>, _ species: TideSpecies, _ phase: Float) -> SIMD2<Float> {
        let x = p.x, y = p.y
        let wave = sin(phase)
        var dx: Float = 0, dy: Float = 0
        switch species {
        case .clownfish, .gramma, .mandarin, .butterfly:
            let tail = max(0, 1 - x * 2.2)
            let fin = max(0, 1 - abs(x - 0.48) * 5) * max(0, 1 - y * 2)
            dx = tail * (0.05 - 0.05 * cos(phase)) + fin * wave * 0.05
            dy = tail * sin(phase - x * 4) * 0.085 + fin * cos(phase) * 0.07
        case .turtle:
            let flipper = max(0, 1 - y * 1.9)
            dy = flipper * (0.11 + 0.13 * sin(phase + x * 2))
            dx = flipper * cos(phase) * cos(.pi * x) * 0.065
        case .jelly:
            let bell = min(1, max(0, (y - 0.28) * 4))
            dx = (x - 0.5) * wave * 0.15 * bell + (1 - bell) * sin(phase + 6 * y) * 0.06
            dy = (0.48 - y) * wave * 0.12 + (1 - bell) * cos(phase + x * 5) * 0.035
        case .octopus:
            let arm = max(0, 1 - y * 1.9)
            dx = arm * sin(phase + x * 9) * 0.065
            dy = arm * sin(phase + x * 16) * 0.075 + max(0, y - 0.6) * wave * 0.045
        case .shrimp:
            let tail = max(0, 1 - x * 2) * max(0, 1 - y * 1.6)
            dx = tail * (0.065 + wave * 0.08)
            dy = tail * wave * 0.09 + max(0, x - 0.64) * sin(phase + 4 * x) * 0.095
        }
        return p + SIMD2(dx, dy)
    }
}
