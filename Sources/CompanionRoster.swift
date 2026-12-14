import SpriteKit

/// 每屏一个阵容。成员只在变更时分类，逐帧绘制和雨滴碰撞直接用类型化列表。
@MainActor final class CompanionRoster {
    private(set) var members: [CompanionInstance] = []
    private(set) var winter: [DesktopWorld.SnowBuddy] = []
    private(set) var rain: [UmbrellaWalker] = []
    // 关闭伙伴时只暂存手动摆放过的实例，不参与动画、碰撞和鼠标命中。
    fileprivate var parked: [CompanionInstance] = []
    fileprivate var candidates: [CompanionInstance] { members.isEmpty ? parked : members }
    // nil 表示独立场景；空数组表示桌面明确给这块屏幕分配了零个伙伴。
    var assigned: [CompanionSpecies]?

    static var rainSelection: [CompanionSpecies] {
        if Cfg.rainBuddyPack == 3 {
            let resolved: [CompanionSpecies] = Cfg.customCompanionIDs.compactMap { id in
                guard let sp = CompanionSpecies.resolveWalker(id: id) else { return nil }
                if case .custom(let cid) = sp, LocalCompanionStore.shared.descriptor(for: cid) == nil {
                    return nil
                }
                return sp
            }
            let pool = resolved.isEmpty ? [CompanionSpecies.rain(.minuet)] : resolved
            return (0..<Cfg.rainUmbrellaCount).map { pool[$0 % pool.count] }
        }
        var pack: [CompanionSpecies] = RainSpecies.roster(Cfg.rainBuddyPack).map { .rain($0) }
        if Cfg.rainBuddyPack == 0 {
            for cid in LocalCompanionStore.shared.orderedIDs {
                pack.append(.custom(cid))
            }
        }
        return (0..<Cfg.rainUmbrellaCount).map { pack[$0 % pack.count] }
    }

    static var winterSelection: [CompanionSpecies] {
        WinterSpecies.allCases.flatMap { kind in
            Array(repeating: CompanionSpecies.winter(kind), count: Cfg.buddyCounts[kind.rawValue])
        }
    }

    /// 先从总配额扣掉已有实例，再把缺额按顺序分给人数最少的屏幕。同种缩编时优先保留手动摆放的实例。
    static func distribute(_ desired: [CompanionSpecies], across scenes: [DesktopWorld],
                           enabled: Bool = true, animated: Bool = false, initial: Bool = false) {
        guard !scenes.isEmpty else { return }
        var remaining = desired.reduce(into: [CompanionSpecies: Int]()) { $0[$1, default: 0] += 1 }
        var allocation = Array(repeating: [CompanionSpecies](), count: scenes.count)
        for placed in [true, false] {
            for (i, scene) in scenes.enumerated() {
                for pet in scene.companions.candidates where pet.manuallyPlaced == placed {
                    guard remaining[pet.species, default: 0] > 0 else { continue }
                    remaining[pet.species, default: 0] -= 1
                    allocation[i].append(pet.species)
                }
            }
        }
        for species in desired where remaining[species, default: 0] > 0 {
            let i = allocation.indices.min { allocation[$0].count < allocation[$1].count }!
            allocation[i].append(species)
            remaining[species, default: 0] -= 1
        }
        for (scene, selection) in zip(scenes, allocation) {
            scene.companions.assigned = selection
            if !initial { scene.syncCompanions(selection, enabled: enabled, animated: animated && !scene.isPaused) }
        }
    }

    fileprivate func insert(_ pet: CompanionInstance) {
        precondition(!members.contains { $0 === pet })
        members.append(pet)
        if let buddy = pet as? DesktopWorld.SnowBuddy { winter.append(buddy) }
        if let walker = pet as? UmbrellaWalker { rain.append(walker) }
    }

    fileprivate func detach(_ pet: CompanionInstance) {
        members.removeAll { $0 === pet }
        parked.removeAll { $0 === pet }
        if pet is DesktopWorld.SnowBuddy {
            winter.removeAll { $0 === pet }
            return
        }
        rain.removeAll { $0 === pet }
        for walker in rain {
            if case .chaseBuddy(let id, _) = walker.behavior, id == pet.id {
                walker.stopChasing()
            }
        }
    }
}

extension DesktopWorld {
    var buddies: [SnowBuddy] { companions.winter }
    var umbrellaWalkers: [UmbrellaWalker] { companions.rain }

    func companionParent(for pet: CompanionInstance) -> SKNode {
        switch pet.species {
        case .winter: return world
        case .rain, .custom: return rainWorldRoot
        }
    }

    func addCompanion(_ pet: CompanionInstance) {
        companions.insert(pet)
        pet.reparent(to: companionParent(for: pet))
    }

    func removeCompanion(_ pet: CompanionInstance, animated: Bool = false) {
        if companionDrag?.pet === pet { cancelCompanionDrag() }
        companions.detach(pet)
        if let buddy = pet as? SnowBuddy {
            retireBuddy(buddy, animated: animated)
        } else {
            pet.root.removeFromParent()
        }
    }

    func transferCompanion(_ pet: CompanionInstance, to destination: DesktopWorld) {
        guard self !== destination else { return }
        companions.detach(pet)
        if let index = companions.assigned?.firstIndex(of: pet.species) {
            companions.assigned?.remove(at: index)
        }
        destination.addCompanion(pet)
        destination.companions.assigned?.append(pet.species)
        // 两个场景的时钟和窗口台面互相独立。
        pet.windowPile = nil
        if let b = pet as? SnowBuddy {
            b.cannonActiveUntil = -10
            b.lastShotT = -10
            b.lastThrowT = -10
            b.lastTapT = -10
            b.groundSide = b.x < destination.size.width / 2 ? -1 : 1
        } else if let u = pet as? UmbrellaWalker, case .chaseBuddy = u.behavior {
            u.stopChasing()
        }
    }

    func restorePlacedCompanions(from old: DesktopWorld) {
        for pet in old.companions.candidates where pet.manuallyPlaced {
            switch pet.species {
            case .winter: guard Cfg.ambientTheme.isWinter else { continue }
            case .rain, .custom: guard Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora else { continue }
            }
            if let b = pet as? SnowBuddy {
                b.ladderNode?.removeFromParent()
                b.ladderNode = nil
                b.ladderProgress = -1
                b.wallSide = 0
                b.body.zRotation = 0
            }
            pet.leavePlatform()
            pet.x = max(0, min(size.width, pet.x))
            pet.y = max(0, min(size.height - 55, pet.y))
            old.transferCompanion(pet, to: self)
            pet.renderPosition()
        }
    }

    func syncCompanions(_ selection: [CompanionSpecies], enabled: Bool = true, animated: Bool = false) {
        var counts = [CompanionSpecies: Int]()
        var needed = selection.reduce(into: [CompanionSpecies: Int]()) { $0[$1, default: 0] += 1 }
        if !enabled {
            var parked: [CompanionInstance] = []
            for pet in companions.candidates where pet.manuallyPlaced && needed[pet.species, default: 0] > 0 {
                needed[pet.species, default: 0] -= 1
                parked.append(pet)
            }
            for pet in companions.members {
                removeCompanion(pet, animated: animated && !pet.manuallyPlaced)
                if pet.manuallyPlaced {
                    pet.leavePlatform()
                    if let buddy = pet as? SnowBuddy {
                        buddy.wallSide = 0
                        buddy.body.zRotation = 0
                    }
                }
            }
            companions.parked = parked
            return
        }
        for pet in companions.parked {
            if pet is SnowBuddy { pet.root.isHidden = hasFullscreenApp }
            addCompanion(pet)
        }
        companions.parked.removeAll()
        for placed in [true, false] {
            for pet in companions.members where pet.manuallyPlaced == placed {
                guard needed[pet.species, default: 0] > 0 else {
                    removeCompanion(pet, animated: animated)
                    continue
                }
                needed[pet.species, default: 0] -= 1
                counts[pet.species, default: 0] += 1
            }
        }
        for species in selection where needed[species, default: 0] > 0 {
            switch species {
            case .winter(let kind):
                let b = spawnSingleBuddy(kind: kind, nth: counts[species, default: 0], animatePop: animated)
                b.root.isHidden = hasFullscreenApp
            case .rain(let kind):
                spawnUmbrellaWalker(kind: kind, slots: selection.count)
            case .custom(let id):
                if let desc = LocalCompanionStore.shared.descriptor(for: id) {
                    spawnCustomWalker(descriptor: desc, slots: selection.count)
                } else {
                    spawnUmbrellaWalker(kind: .minuet, slots: selection.count)
                }
            }
            needed[species, default: 0] -= 1
            counts[species, default: 0] += 1
        }
    }
}
