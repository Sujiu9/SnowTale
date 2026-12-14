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

    var identifier: String {
        switch self {
        case .winter(let kind): return kind.identifier
        case .rain(let kind): return kind.identifier
        }
    }
    static let builtins = WinterSpecies.allCases.map(Self.winter) + RainSpecies.allCases.map(Self.rain)
}
