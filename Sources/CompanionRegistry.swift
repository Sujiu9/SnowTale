import Foundation

/// Raw values are legacy preference/asset slots, never instance IDs or capacity limits.
enum WinterSpecies: Int, CaseIterable {
    case puppy, penguin, reindeer, gingerbread, polarBear, elf

    var identifier: String { String(describing: self) }
    var baseSpeed: CGFloat {
        switch self {
        case .puppy: return 46
        case .penguin: return 38
        case .reindeer: return 48
        case .gingerbread: return 44
        case .polarBear: return 40
        case .elf: return 52
        }
    }
}

enum RainSpecies: Int, CaseIterable {
    case girl = 0, forest = 1, star = 2, tabby = 3, rabbit = 4, frog = 5
    case minuet = 6, ragdoll = 7, corgi = 8, calico = 9, silverTabby = 10

    enum Gait { case skip, waddle, scurry, prance, bunnyHop, frogHop }
    var identifier: String { String(describing: self) }
    var displayName: String {
        switch self {
        case .girl: return "波妞女孩"
        case .forest: return "龙猫精灵"
        case .star: return "煤炭球"
        case .tabby: return "绿衣狸花"
        case .rabbit: return "小白兔"
        case .frog: return "青蛙萌娃"
        case .minuet: return "乳白米努特"
        case .ragdoll: return "蓝眼布偶"
        case .corgi: return "短腿柯基"
        case .calico: return "三花小猫"
        case .silverTabby: return "银虎斑"
        }
    }
    var artworkPrefix: String { "buddy3d_\(rawValue)_" }
    var isQuadruped: Bool { Self.pets.contains(self) }
    var carriesUmbrella: Bool { self == .girl || self == .frog }
    var gait: Gait {
        switch self {
        case .girl, .corgi: return .skip
        case .forest, .minuet, .silverTabby: return .waddle
        case .star: return .scurry
        case .tabby, .ragdoll, .calico: return .prance
        case .rabbit: return .bunnyHop
        case .frog: return .frogHop
        }
    }

    static let pets: [Self] = [.minuet, .tabby, .silverTabby, .ragdoll, .corgi, .calico]
    static func roster(_ pack: Int) -> [Self] {
        switch pack {
        case 1: return pets
        case 2: return allCases.filter { !$0.isQuadruped }
        default: return [.minuet, .tabby, .silverTabby, .corgi, .ragdoll, .girl, .forest, .calico, .star, .rabbit, .frog]
        }
    }
}

enum CompanionSpecies: Hashable {
    case winter(WinterSpecies)
    case rain(RainSpecies)
    case custom(String)

    var identifier: String {
        switch self {
        case .winter(let kind): return kind.identifier
        case .rain(let kind): return kind.identifier
        case .custom(let id): return "custom:\(id)"
        }
    }
    static let builtins = WinterSpecies.allCases.map(Self.winter) + RainSpecies.allCases.map(Self.rain)

    static func resolveWalker(id: String) -> CompanionSpecies? {
        if let rain = RainSpecies.allCases.first(where: { $0.identifier == id }) {
            return .rain(rain)
        }
        if id.hasPrefix("custom:") {
            let cid = String(id.dropFirst("custom:".count))
            return cid.isEmpty ? nil : .custom(cid)
        }
        return .custom(id)
    }
}
