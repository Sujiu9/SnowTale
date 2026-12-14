import Foundation
import CoreGraphics

/// 性格参数（0...1）：让不同物种的伙伴呈现可感知的行为差异，无需联网或外部模型。
struct PersonalityProfile: Equatable {
    let energy: CGFloat
    let curiosity: CGFloat
    let sociability: CGFloat
    let laziness: CGFloat

    @MainActor static func `for`(_ species: CompanionSpecies) -> PersonalityProfile {
        switch species {
        case .custom(let id):
            return LocalCompanionStore.shared.descriptor(for: id)?.personality
                ?? PersonalityProfile(energy: 0.65, curiosity: 0.78, sociability: 0.70, laziness: 0.35)
        case .rain(let kind):
            switch kind {
            case .minuet:      return PersonalityProfile(energy: 0.55, curiosity: 0.85, sociability: 0.75, laziness: 0.45)
            case .silverTabby: return PersonalityProfile(energy: 0.90, curiosity: 0.88, sociability: 0.65, laziness: 0.15)
            case .ragdoll:     return PersonalityProfile(energy: 0.30, curiosity: 0.45, sociability: 0.80, laziness: 0.95)
            case .corgi:       return PersonalityProfile(energy: 0.98, curiosity: 0.80, sociability: 0.95, laziness: 0.10)
            case .calico:      return PersonalityProfile(energy: 0.74, curiosity: 0.86, sociability: 0.72, laziness: 0.28)
            case .tabby:       return PersonalityProfile(energy: 0.78, curiosity: 0.82, sociability: 0.62, laziness: 0.24)
            case .rabbit:      return PersonalityProfile(energy: 0.75, curiosity: 0.70, sociability: 0.40, laziness: 0.30)
            case .girl:        return PersonalityProfile(energy: 0.86, curiosity: 0.90, sociability: 0.88, laziness: 0.18)
            case .forest:      return PersonalityProfile(energy: 0.38, curiosity: 0.65, sociability: 0.58, laziness: 0.82)
            case .star:        return PersonalityProfile(energy: 0.92, curiosity: 0.92, sociability: 0.60, laziness: 0.14)
            case .frog:        return PersonalityProfile(energy: 0.80, curiosity: 0.78, sociability: 0.76, laziness: 0.22)
            }
        case .winter(let kind):
            switch kind {
            case .puppy:       return PersonalityProfile(energy: 0.92, curiosity: 0.82, sociability: 0.92, laziness: 0.14)
            case .penguin:     return PersonalityProfile(energy: 0.62, curiosity: 0.78, sociability: 0.74, laziness: 0.36)
            case .reindeer:    return PersonalityProfile(energy: 0.86, curiosity: 0.70, sociability: 0.80, laziness: 0.20)
            case .gingerbread: return PersonalityProfile(energy: 0.82, curiosity: 0.88, sociability: 0.84, laziness: 0.18)
            case .polarBear:   return PersonalityProfile(energy: 0.35, curiosity: 0.55, sociability: 0.60, laziness: 0.86)
            case .elf:         return PersonalityProfile(energy: 0.95, curiosity: 0.94, sociability: 0.86, laziness: 0.12)
            }
        }
    }
}

/// 实时需求状态（0...1），与帧率解耦平滑演化。
struct CompanionNeeds: Equatable {
    var energy: CGFloat = 0.72
    var curiosity: CGFloat = 0.55
    var social: CGFloat = 0.45
    var fatigue: CGFloat = 0.25

    mutating func advance(dt: CGFloat, personality: PersonalityProfile, resting: Bool, activeBurst: Bool) {
        let clamped = max(0, min(0.25, dt))
        if resting {
            energy = min(1, energy + clamped * (0.09 + 0.04 * personality.energy))
            fatigue = max(0, fatigue - clamped * 0.11)
        } else {
            let drain: CGFloat = activeBurst ? 0.075 : 0.022
            energy = max(0, energy - clamped * drain * (1.25 - 0.45 * personality.energy))
            fatigue = min(1, fatigue + clamped * (activeBurst ? 0.065 : 0.018) * (0.55 + 0.75 * personality.laziness))
        }
        curiosity = min(1, curiosity + clamped * (0.020 + 0.032 * personality.curiosity))
        social = min(1, social + clamped * (0.015 + 0.030 * personality.sociability))
    }
}

enum CompanionIntent: Equatable, Hashable {
    case wave
    case hop
    case twirl
    case dash
    case chase(UUID)
    case rest

    var categoryKey: String {
        switch self {
        case .wave: return "wave"
        case .hop: return "hop"
        case .twirl: return "twirl"
        case .dash: return "dash"
        case .chase: return "chase"
        case .rest: return "rest"
        }
    }
}

struct CompanionDecisionContext {
    let isQuadruped: Bool
    let canTwirl: Bool
    let isAurora: Bool
    let mouseDistance: CGFloat
    let chaseCandidate: UUID?
    let greetReady: Bool
}

/// 短期记忆：避免刚做完的动作或刚打过招呼的伙伴短时间内反复重复。
struct CompanionShortTermMemory {
    private(set) var recentActions: [String] = []
    private(set) var recentPeers: [UUID: CGFloat] = [:]
    private(set) var recentZones: [Int] = []

    mutating func decay(dt: CGFloat) {
        guard !recentPeers.isEmpty else { return }
        for (id, ttl) in recentPeers {
            let next = ttl - dt
            if next <= 0 { recentPeers.removeValue(forKey: id) }
            else { recentPeers[id] = next }
        }
    }

    mutating func record(action key: String) {
        recentActions.append(key)
        if recentActions.count > 4 { recentActions.removeFirst() }
    }

    mutating func recordPeer(_ id: UUID, cooldown: CGFloat = 14.0) {
        recentPeers[id] = cooldown
    }

    mutating func recordZone(_ zone: Int) {
        if recentZones.last != zone {
            recentZones.append(zone)
            if recentZones.count > 4 { recentZones.removeFirst() }
        }
    }

    func repetitionPenalty(for key: String) -> CGFloat {
        guard !recentActions.isEmpty else { return 0 }
        var penalty: CGFloat = 0
        if recentActions.last == key { penalty += 0.36 }
        let count = recentActions.filter { $0 == key }.count
        if count >= 2 { penalty += 0.16 * CGFloat(count - 1) }
        return penalty
    }

    func recentlyInteracted(with id: UUID) -> Bool {
        (recentPeers[id] ?? 0) > 0
    }
}

/// 挂在 CompanionInstance 上、随伙伴跨屏迁移的 Utility AI 心智模块。
/// 行为决策按固定 3 Hz 节拍评估，彻底与 30 / 60 FPS 渲染帧率解耦。
@MainActor final class CompanionMind {
    static let decisionInterval: CGFloat = 1.0 / 3.0

    let personality: PersonalityProfile
    var needs: CompanionNeeds
    var memory = CompanionShortTermMemory()
    private var decisionAccumulator: CGFloat = 0
    private(set) var decisionTickCount: Int = 0

    init(species: CompanionSpecies) {
        let p = PersonalityProfile.for(species)
        self.personality = p
        self.needs = CompanionNeeds(
            energy: 0.55 + p.energy * 0.35,
            curiosity: 0.35 + p.curiosity * 0.35,
            social: 0.30 + p.sociability * 0.35,
            fatigue: 0.15 + p.laziness * 0.25
        )
    }

    /// 以固定频率推进心智：返回本次是否到达决策节拍（3 Hz，与 30/60 FPS 无关）。
    @discardableResult
    func step(dt: CGFloat, resting: Bool, activeBurst: Bool) -> Bool {
        needs.advance(dt: dt, personality: personality, resting: resting, activeBurst: activeBurst)
        memory.decay(dt: dt)
        decisionAccumulator += dt
        guard decisionAccumulator >= Self.decisionInterval else { return false }
        while decisionAccumulator >= Self.decisionInterval {
            decisionAccumulator -= Self.decisionInterval
            decisionTickCount += 1
        }
        return true
    }

    func score(_ intent: CompanionIntent, context: CompanionDecisionContext) -> CGFloat {
        let p = personality
        let n = needs
        let raw: CGFloat
        switch intent {
        case .rest:
            raw = 0.24 + p.laziness * 0.44 + n.fatigue * 0.46 - n.energy * 0.22 + (context.isAurora ? 0.10 : 0)
        case .wave:
            let mouseBonus: CGFloat = context.mouseDistance < 190 ? 0.22 : 0.0
            raw = 0.22 + p.curiosity * 0.32 + p.sociability * 0.22 + n.curiosity * 0.24 + mouseBonus + (context.isAurora ? 0.08 : 0)
        case .hop:
            raw = 0.22 + p.energy * 0.36 + n.energy * 0.26 + n.curiosity * 0.16 - n.fatigue * 0.24
        case .twirl:
            guard context.canTwirl else { return -1 }
            raw = 0.20 + p.energy * 0.26 + p.curiosity * 0.24 + n.energy * 0.20 - n.fatigue * 0.20
        case .dash:
            raw = 0.16 + p.energy * 0.42 + n.energy * 0.32 - p.laziness * 0.28 - n.fatigue * 0.32
        case .chase(let targetID):
            guard context.greetReady, !memory.recentlyInteracted(with: targetID) else { return -1 }
            raw = 0.20 + p.sociability * 0.40 + p.energy * 0.26 + n.social * 0.32 - n.fatigue * 0.26
        }
        return raw - memory.repetitionPenalty(for: intent.categoryKey)
    }

    func chooseIntent(context: CompanionDecisionContext,
                      jitter: (CompanionIntent) -> CGFloat = { _ in CGFloat.random(in: 0...0.16) }) -> CompanionIntent {
        var candidates: [CompanionIntent] = [.rest, .wave, .hop, .dash]
        if context.canTwirl { candidates.append(.twirl) }
        if let targetID = context.chaseCandidate { candidates.append(.chase(targetID)) }

        var best: CompanionIntent = .rest
        var bestScore: CGFloat = -.infinity
        for intent in candidates {
            let s = score(intent, context: context) + jitter(intent)
            if s > bestScore {
                bestScore = s
                best = intent
            }
        }
        applyEffect(of: best)
        return best
    }

    func applyEffect(of intent: CompanionIntent) {
        memory.record(action: intent.categoryKey)
        switch intent {
        case .rest:
            needs.fatigue = max(0, needs.fatigue - 0.18)
            needs.energy = min(1, needs.energy + 0.14)
        case .wave:
            needs.curiosity = max(0, needs.curiosity - 0.22)
            needs.social = max(0, needs.social - 0.12)
        case .hop, .twirl:
            needs.energy = max(0, needs.energy - 0.12)
            needs.curiosity = max(0, needs.curiosity - 0.14)
        case .dash:
            needs.energy = max(0, needs.energy - 0.18)
            needs.fatigue = min(1, needs.fatigue + 0.14)
        case .chase(let peerID):
            memory.recordPeer(peerID)
            needs.social = max(0, needs.social - 0.28)
            needs.energy = max(0, needs.energy - 0.14)
        }
    }

    func notePeerGreeting(with peerID: UUID) {
        memory.recordPeer(peerID, cooldown: 16.0)
        needs.social = max(0, needs.social - 0.30)
    }
}
