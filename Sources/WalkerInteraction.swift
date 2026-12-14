import AppKit
import SpriteKit

extension DesktopWorld {
    // MARK: - 雨天伙伴生成与交互

    var walkersEnabledForCurrentWorld: Bool {
        if Cfg.ambientTheme.isRain { return Cfg.rainUmbrellaEnabled }
        if Cfg.ambientTheme.isAurora { return Cfg.auroraBuddies }
        return false
    }

    func syncUmbrellaWalkersCount() {
        guard Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora else { return }
        let selection = companions.assigned ?? CompanionRoster.rainSelection
        syncCompanions(selection, enabled: walkersEnabledForCurrentWorld)
    }

    func spawnUmbrellaWalker(kind: RainSpecies, slots: Int) {
        let sx = nextWalkerSpawnX(slots: slots)
        let u = UmbrellaWalker(style: kind.rawValue, x: sx, y: size.height + rnd(20, 90))
        u.vy = -rnd(42, 62)
        addCompanion(u)
    }

    func spawnCustomWalker(descriptor: CustomCompanionDescriptor, slots: Int) {
        let sx = nextWalkerSpawnX(slots: slots)
        let u = UmbrellaWalker(custom: descriptor, x: sx, y: size.height + rnd(20, 90))
        u.vy = -rnd(42, 62)
        addCompanion(u)
    }

    private func nextWalkerSpawnX(slots: Int) -> CGFloat {
        // 优先填补空位，阵容刚落地时不会都挤在同一段 Dock 上。
        let count = max(1, slots)
        let stride = size.width / CGFloat(count)
        var sx = (CGFloat(Int.random(in: 0..<count)) + 0.5) * stride
        if !umbrellaWalkers.isEmpty {
            var best: CGFloat = -1
            for i in 0..<count {
                let x = (CGFloat(i) + 0.5) * stride
                let clearance = umbrellaWalkers.reduce(CGFloat.infinity) { min($0, abs($1.x - x)) }
                if clearance > best { best = clearance; sx = x }
            }
        }
        return sx
    }

    func umbrellaAt(_ m: CGPoint) -> UmbrellaWalker? {
        guard walkersEnabledForCurrentWorld else { return nil }
        return umbrellaWalkers.lazy.filter {
            !$0.root.isHidden && abs(m.x - $0.x) < 30 && abs(m.y - ($0.y + $0.body.position.y + 29)) <= 35
        }.min {
            hypot(m.x - $0.x, m.y - $0.y - $0.body.position.y - 29) <
            hypot(m.x - $1.x, m.y - $1.y - $1.body.position.y - 29)
        }
    }

    func triggerUmbrellaReaction(_ u: UmbrellaWalker) {
        BuddySFXEngine.shared.playTap(style: u.style)
        u.hopY = 0
        u.hopVy = 0
        u.waveAfterLand = false
        u.doubleHopRemaining = 0
        u.floatyGlide = false

        switch u.kind {
        case .minuet: // 乳白米努特：抖毛甩水珠，再轻轻起跳。
            u.furShakeTimer = 0.56
            u.spinBoost = 0.0
            u.gliding = false
            u.hopVy = 135
            u.squash = 0.20
            u.waveAfterLand = true
            u.behavior = .waveAtYou(remaining: 1.9, duration: 1.9)
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🐾", "💛", "✨"])
            for _ in 0..<9 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-20, 20), y: u.y + rnd(18, 52)),
                                vel: CGVector(dx: rnd(-110, 110), dy: rnd(45, 115)))
            }

        case .tabby: // 绿雨衣狸花：眯眼向前扑，张嘴笑着落地。
            u.spinBoost = 0
            u.leavePlatform()
            u.vx = u.dir * 126
            u.vy = 146
            u.squash = 0.18
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 64), symbols: ["🍃", "🐾"])

        case .silverTabby: // 蓝雨衣银虎斑：轻轻弹起。
            u.spinBoost = 0
            u.leavePlatform()
            u.vx = 0
            u.vy = 98
            u.squash = -0.24
            u.squashVel = 0.8
            u.waveAfterLand = true
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 64), symbols: ["🔔", "💙"])

        case .ragdoll, .calico: // 布偶猫和三花猫保持朝向，向前跃起。
            u.spinBoost = 0
            u.vy = 178
            u.vx = u.dir * 38
            u.leavePlatform()
            u.squash = 0.22
            u.waveAfterLand = true
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🐾", "💗", "🎵"])
            for _ in 0..<8 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 52),
                                vel: CGVector(dx: rnd(-85, 85), dy: rnd(65, 145)))
            }

        case .corgi: // 短腿柯基：兴奋原地 3D 转圈 + 双连短腿 Q 弹狂跳！
            u.gliding = false
            u.hopVy = 152
            u.doubleHopRemaining = 1
            u.squash = 0.22
            let dur: CGFloat = 0.72
            u.behavior = .happyTwirl(remaining: dur, duration: dur)
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🦴", "💛", "✨"])
            spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
            for _ in 0..<9 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 12),
                                vel: CGVector(dx: rnd(-95, 95), dy: rnd(70, 140)))
            }

        case .girl: // 波妞风红裙女孩：踩浪花高跃滑翔 + 满天浪花气泡水珠！
            u.spinBoost = 0.72
            u.vy = 198
            u.vx = u.dir * 52
            u.leavePlatform()
            u.squash = 0.22
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🫧", "💧", "✨"])
            spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
            for _ in 0..<13 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-22, 22), y: u.y + rnd(10, 54)),
                                vel: CGVector(dx: rnd(-120, 120), dy: rnd(85, 185)))
            }

        case .forest: // 龙猫风森林精灵：荷叶抖落晶莹雨珠 + 乘风缓缓浮空飘荡！
            u.spinBoost = 0.0
            u.vy = 148
            u.leavePlatform()
            u.floatyGlide = true
            u.squash = 0.18
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 68), symbols: ["🍃", "💧", "✨"])
            for _ in 0..<12 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-26, 26), y: u.y + 58),
                                vel: CGVector(dx: rnd(-75, 75), dy: rnd(30, 95)))
            }

        case .star: // 煤炭球小精灵：毛球果冻超弹射 + 四散炸出一圈金平糖星星雨！
            u.spinBoost = 0.62
            u.vy = 205
            u.vx = rnd(-55, 55)
            u.leavePlatform()
            u.squash = -0.25
            u.squashVel = 2.4
            u.behavior = .walk
            spawnStarCandyBurst(at: CGPoint(x: u.x, y: u.y + 38))
            for _ in 0..<6 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 46),
                                vel: CGVector(dx: rnd(-90, 90), dy: rnd(65, 140)))
            }

        case .rabbit: // 嫩芽小白兔精灵：超级弹簧冲天兔跳 + 嫩芽开花特效！
            u.spinBoost = 0.45
            u.vy = 216
            u.leavePlatform()
            u.squash = 0.25
            u.waveAfterLand = true
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x - 10, y: u.y + 68), symbols: ["🌱"])
            spawnBuddyEmote(at: CGPoint(x: u.x + 12, y: u.y + 64), symbols: ["🌸", "✨"])
            for _ in 0..<7 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 48),
                                vel: CGVector(dx: rnd(-80, 80), dy: rnd(70, 150)))
            }

        case .frog: // 青蛙帽萌娃：踩水连环炸出三圈大涟漪 + 活泼二段蛙跳！
            u.gliding = false
            u.hopVy = 172
            u.doubleHopRemaining = 1
            u.squash = 0.22
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🐸", "💧", "🫧"])
            spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
            spawnRainRipple(at: CGPoint(x: u.x - 14, y: u.y + 2))
            spawnRainRipple(at: CGPoint(x: u.x + 14, y: u.y + 2))
            for _ in 0..<10 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-18, 18), y: u.y + 6),
                                vel: CGVector(dx: rnd(-105, 105), dy: rnd(75, 160)))
            }
        }
    }

    private func spawnStarCandyBurst(at pt: CGPoint) {
        guard !Cfg.saveBattery else { return }
        let syms = ["⭐", "✨", "🌟", "⭐", "✨"]
        for (i, sym) in syms.enumerated() {
            let angle = (CGFloat(i) / CGFloat(syms.count)) * .pi * 2.0 + rnd(-0.25, 0.25)
            let dist = rnd(26, 44)
            let lbl = SKLabelNode(text: sym)
            lbl.fontSize = rnd(11, 14)
            lbl.position = pt
            lbl.zPosition = 9.2
            lbl.setScale(0.4)
            rainWorldRoot.addChild(lbl)
            lbl.run(.sequence([
                .group([
                    .scale(to: 1.05, duration: 0.16),
                    .moveBy(x: cos(angle) * dist, y: sin(angle) * dist + 14, duration: 0.58),
                    .fadeOut(withDuration: 0.62),
                ]),
                .removeFromParent(),
            ]))
        }
    }

    func spawnBuddyEmote(at pt: CGPoint, symbols: [String], allowInLowPower: Bool = false) {
        guard allowInLowPower || !Cfg.saveBattery else { return }
        let lbl = SKLabelNode(text: symbols.randomElement() ?? "✨")
        lbl.fontSize = 13
        lbl.position = pt
        lbl.zPosition = 9.0
        lbl.alpha = 0.0
        lbl.setScale(0.45)
        rainWorldRoot.addChild(lbl)
        let driftX = rnd(-14, 14)
        lbl.run(.sequence([
            .group([
                .fadeIn(withDuration: 0.14),
                .scale(to: 1.05, duration: 0.18),
                .moveBy(x: driftX * 0.4, y: 12, duration: 0.22),
            ]),
            .group([
                .moveBy(x: driftX, y: 22, duration: 0.72),
                .scale(to: 0.85, duration: 0.72),
                .fadeOut(withDuration: 0.65),
            ]),
            .removeFromParent(),
        ]))
    }
}
