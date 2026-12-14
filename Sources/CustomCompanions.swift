import AppKit
import SpriteKit

/// 本地可导入桌宠配置（对应 `Companions/<id>/manifest.json`）。
struct CustomCompanionManifest: Codable, Equatable {
    struct PersonalityConfig: Codable, Equatable {
        let energy: Double?
        let curiosity: Double?
        let sociability: Double?
        let laziness: Double?
    }
    struct FramePaths: Codable, Equatable {
        let walkA: String?
        let walkB: String?
        let jump: String?
        let wave: String?
    }

    let id: String
    let name: String
    let quadruped: Bool?
    let carriesUmbrella: Bool?
    let gait: String?
    let personality: PersonalityConfig?
    let frames: FramePaths?
}

/// 校验并加载后的本地桌宠描述，包含贴图、步态与性格。
@MainActor final class CustomCompanionDescriptor {
    let id: String
    let name: String
    let isQuadruped: Bool
    let carriesUmbrella: Bool
    let gait: RainSpecies.Gait
    let personality: PersonalityProfile
    let poses: [UmbrellaWalker.Pose: SKTexture]

    init(id: String, name: String, isQuadruped: Bool, carriesUmbrella: Bool,
         gait: RainSpecies.Gait, personality: PersonalityProfile,
         poses: [UmbrellaWalker.Pose: SKTexture]) {
        self.id = id
        self.name = name
        self.isQuadruped = isQuadruped
        self.carriesUmbrella = carriesUmbrella
        self.gait = gait
        self.personality = personality
        self.poses = poses
    }
}

/// 管理用户本地导入的桌宠目录（`~/Library/Application Support/SnowTale/Companions/`）。
@MainActor final class LocalCompanionStore {
    static let shared = LocalCompanionStore()

    private(set) var descriptors: [String: CustomCompanionDescriptor] = [:]
    private(set) var orderedIDs: [String] = []

    var defaultDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return appSupport.appendingPathComponent("SnowTale/Companions", isDirectory: true)
    }

    func descriptor(for id: String) -> CustomCompanionDescriptor? {
        descriptors[id]
    }

    func ensureDirectoryExists(at dir: URL? = nil) -> URL {
        let target = dir ?? defaultDirectory
        try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        return target
    }

    @discardableResult
    func reload(from directory: URL? = nil) -> Int {
        let base = directory ?? defaultDirectory
        descriptors.removeAll()
        orderedIDs.removeAll()
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: base, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
            return 0
        }
        for folder in entries.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let isDir = (try? folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard isDir, let desc = Self.loadFolder(folder) else { continue }
            descriptors[desc.id] = desc
            orderedIDs.append(desc.id)
        }
        return orderedIDs.count
    }

    enum ImportError: LocalizedError {
        case invalidManifest
        case missingWalkTexture
        var errorDescription: String? {
            switch self {
            case .invalidManifest: return "所选文件夹缺少有效的 manifest.json 或角色 ID。"
            case .missingWalkTexture: return "所选文件夹未找到可用的 PNG 贴图（如 run.png / walkA.png）。"
            }
        }
    }

    @discardableResult
    func importFolder(from source: URL, into directory: URL? = nil) throws -> CustomCompanionDescriptor {
        guard let validated = Self.loadFolder(source) else {
            let manifestURL = source.appendingPathComponent("manifest.json")
            if !FileManager.default.fileExists(atPath: manifestURL.path) {
                throw ImportError.invalidManifest
            }
            throw ImportError.missingWalkTexture
        }
        let base = ensureDirectoryExists(at: directory)
        let dest = base.appendingPathComponent(validated.id, isDirectory: true)
        let fm = FileManager.default
        if dest.standardizedFileURL != source.standardizedFileURL {
            if fm.fileExists(atPath: dest.path) { try fm.removeItem(at: dest) }
            try fm.copyItem(at: source, to: dest)
        }
        reload(from: base)
        return descriptors[validated.id] ?? validated
    }

    static func loadFolder(_ folder: URL) -> CustomCompanionDescriptor? {
        let manifestURL = folder.appendingPathComponent("manifest.json")
        guard let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(CustomCompanionManifest.self, from: data) else {
            return nil
        }
        let cleanID = manifest.id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanID.isEmpty, !cleanID.contains("/"), !cleanID.contains("..") else { return nil }
        let name = manifest.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = name.isEmpty ? cleanID : name

        func loadTex(_ explicit: String?, fallbacks: [String]) -> SKTexture? {
            let names = ([explicit].compactMap { $0 }) + fallbacks
            for rel in names where !rel.isEmpty && !rel.contains("..") {
                let u = folder.appendingPathComponent(rel)
                if let img = NSImage(contentsOf: u) {
                    let tex = SKTexture(image: img)
                    tex.filteringMode = .linear
                    return tex
                }
            }
            return nil
        }

        guard let walkA = loadTex(manifest.frames?.walkA, fallbacks: ["walkA.png", "run.png", "buddy_0.png"]) else {
            return nil
        }
        let walkB = loadTex(manifest.frames?.walkB, fallbacks: ["walkB.png", "run2.png", "buddy_1.png"]) ?? walkA
        let jump = loadTex(manifest.frames?.jump, fallbacks: ["jump.png", "buddy_2.png"]) ?? walkA
        let wave = loadTex(manifest.frames?.wave, fallbacks: ["wave.png", "idle.png", "buddy_3.png"]) ?? walkA

        let isQuad = manifest.quadruped ?? true
        var poses: [UmbrellaWalker.Pose: SKTexture] = [.walkA: walkA, .jump: jump]
        if !isQuad {
            poses[.walkB] = walkB
            poses[.wave] = wave
        }

        let gait: RainSpecies.Gait
        switch (manifest.gait ?? "").lowercased() {
        case "skip": gait = .skip
        case "scurry": gait = .scurry
        case "prance": gait = .prance
        case "bunnyhop", "bunny": gait = .bunnyHop
        case "froghop", "frog": gait = .frogHop
        default: gait = .waddle
        }

        func clamp01(_ v: Double?, fallback: CGFloat) -> CGFloat {
            guard let v else { return fallback }
            return max(0, min(1, CGFloat(v)))
        }
        let profile = PersonalityProfile(
            energy: clamp01(manifest.personality?.energy, fallback: 0.65),
            curiosity: clamp01(manifest.personality?.curiosity, fallback: 0.78),
            sociability: clamp01(manifest.personality?.sociability, fallback: 0.70),
            laziness: clamp01(manifest.personality?.laziness, fallback: 0.35)
        )
        return CustomCompanionDescriptor(
            id: cleanID, name: displayName, isQuadruped: isQuad,
            carriesUmbrella: manifest.carriesUmbrella ?? false,
            gait: gait, personality: profile, poses: poses
        )
    }
}

/// 按天气世界动态叠加在伙伴身上的轻量化季节配饰（例如极夜星河的柔和星光挂饰）。
@MainActor enum CompanionAccessories {
    private static var starCharmTex: SKTexture? = {
        let s: CGFloat = 28
        let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let c = CGPoint(x: s * 0.5, y: s * 0.5)
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 1.0, green: 0.94, blue: 0.62, alpha: 0.95),
                CGColor(red: 0.48, green: 0.96, blue: 0.86, alpha: 0.42),
                CGColor(red: 0.48, green: 0.96, blue: 0.86, alpha: 0.0),
            ] as CFArray, locations: [0, 0.45, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.48, options: [])
            }
            // 四角星芒挂饰
            let star = CGMutablePath()
            let rOut: CGFloat = 7.5, rIn: CGFloat = 2.6
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4.0
                let r = (i % 2 == 0) ? rOut : rIn
                let pt = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.addPath(star)
            ctx.setFillColor(CGColor(red: 1.0, green: 0.97, blue: 0.82, alpha: 0.96))
            ctx.fillPath()
            return true
        }
        return SKTexture(image: img)
    }()

    static func makeAuroraCharm() -> SKSpriteNode {
        let node = SKSpriteNode(texture: starCharmTex, size: CGSize(width: 18, height: 18))
        node.blendMode = .add
        node.position = CGPoint(x: 14, y: 56)
        node.zPosition = 0.8
        let bob = SKAction.sequence([
            .moveBy(x: 0, y: 4.5, duration: 1.4),
            .moveBy(x: 0, y: -4.5, duration: 1.4),
        ])
        let pulse = SKAction.sequence([
            .fadeAlpha(to: 0.95, duration: 1.1),
            .fadeAlpha(to: 0.45, duration: 1.1),
        ])
        node.run(.repeatForever(.group([bob, pulse])))
        return node
    }
}
