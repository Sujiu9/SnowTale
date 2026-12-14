import AppKit
import SpriteKit

// swiftc -target "$(uname -m)-apple-macos13.0" Sources/[A-Z]*.swift Tests/DesktopWeatherTests.swift -o /tmp/SnowTaleTests && /tmp/SnowTaleTests
@main @MainActor
struct DesktopWeatherTests {
    static func check(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL: \(message)")
            exit(1)
        }
    }

    // 四足跑姿的前爪可以交叠，但腹下应能分辨出两条后腿和前腿。
    static func checkRunningPaws(_ style: Int) {
        let file = "assets/rain_buddies/buddy3d_\(style)_0.png"
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: file)),
              let image = NSBitmapImageRep(data: data) else {
            check(false, "missing pet pose: \(file)")
            return
        }
        var clearRows = 0
        for y in 210...248 {
            var width = 0, paws = 0
            for x in 0..<image.pixelsWide {
                if (image.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 {
                    width += 1
                    if width == 8 { paws += 1 }
                } else {
                    width = 0
                }
            }
            if paws == 3 || paws == 4 { clearRows += 1 }
        }
        check(clearRows >= 4, "missing distinct running paw in \(file): \(clearRows) clear rows")
    }

    static func checkFullscreenWalkers() {
        let original = Cfg.showOverFullscreen
        defer { Cfg.showOverFullscreen = original }
        Cfg.showOverFullscreen = true
        let scene = DesktopWorld(size: CGSize(width: 960, height: 640))
        scene.companions.assigned = [.rain(.minuet), .rain(.girl), .rain(.rabbit)]
        scene.syncWorldVisibility()
        let pet = scene.umbrellaWalkers[0], child = scene.umbrellaWalkers[1]
        pet.gliding = false
        pet.x = 200; pet.y = 8; pet.dir = 1
        pet.behaviorCooldown = 10; pet.mouseReactCooldown = 10
        child.x = 650; child.y = 400; child.vy = -50
        let dockGuest = scene.umbrellaWalkers[2]
        dockGuest.gliding = false; dockGuest.onDock = true
        dockGuest.x = 420; dockGuest.y = 100
        dockGuest.root.isHidden = true
        scene.hasFullscreenApp = true
        scene.applyFullscreenSceneVisibility(true)
        for _ in 0..<30 { scene.stepRain(1.0 / 60) }
        check(pet.x > 205 && child.y < 390, "visible walkers froze on entering fullscreen")
        check(!dockGuest.root.isHidden && !dockGuest.onDock && dockGuest.y < 100,
              "companion stranded on hidden Dock")
        scene.syncWorldVisibility()
        check(!scene.rainWorldRoot.isHidden && scene.umbrellaWalkers.count == 3,
              "fullscreen refresh cleared rain companions")
        Cfg.showOverFullscreen = false
        let pausedY = child.y
        scene.syncUmbrellaWalkersCount()
        scene.stepRain(1.0 / 60)
        check(child.y == pausedY && scene.umbrellaWalkers.count == 3, "fullscreen avoidance lost or moved walkers")
        Cfg.showOverFullscreen = true
        scene.stepRain(1.0 / 60)
        check(child.y < pausedY, "turning off avoidance did not resume walkers")
        scene.hasFullscreenApp = false
        scene.applyFullscreenSceneVisibility(false)
        check(scene.umbrellaWalkers.first === pet && scene.umbrellaWalkers[1] === child,
              "leaving fullscreen respawned companions")
        print("PASS: fullscreen motion, avoidance, resume and roster preservation")
    }

    // 不依赖第二块物理屏幕：目标屏位于左上方，两个坐标轴的原点都不同。
    static func checkCompanionTransfer() {
        let a = DesktopWorld(size: CGSize(width: 900, height: 600))
        let b = DesktopWorld(size: CGSize(width: 800, height: 500))
        a.desktopFrame = CGRect(origin: .zero, size: a.size)
        b.desktopFrame = CGRect(origin: CGPoint(x: -800, y: 140), size: b.size)
        a.destinationAt = { b.desktopFrame.contains($0) ? b : nil }
        a.companions.assigned = [.rain(.minuet), .rain(.tabby), .rain(.tabby), .rain(.rabbit)]
        b.companions.assigned = [.rain(.forest)]
        for scene in [a, b] { scene.syncUmbrellaWalkersCount() }
        let mover = a.umbrellaWalkers[0], chaser = a.umbrellaWalkers[1], target = a.umbrellaWalkers[2]
        let follower = a.umbrellaWalkers[3]
        for (i, u) in a.umbrellaWalkers.enumerated() {
            u.x = 100 + CGFloat(i) * 200; u.y = 6; u.gliding = false
            u.mouseReactCooldown = 30; u.behaviorCooldown = 30
        }
        check(chaser.species == .rain(.tabby) && chaser.species == target.species && chaser.id != target.id,
              "duplicate species need distinct instance IDs")
        chaser.behavior = .chaseBuddy(targetID: target.id, remaining: 3)
        follower.behavior = .chaseBuddy(targetID: mover.id, remaining: 3)
        a.beginCompanionDrag(mover, at: CGPoint(x: 105, y: 26))
        let release = CGPoint(x: -535, y: 380)
        a.moveCompanion(to: release, released: false)
        a.stepRain(1.0 / 60)
        check(mover.root.parent === b.rainWorldRoot && a.umbrellaWalkers.first === mover,
              "preview must change the parent but not the owner")
        if case .chaseBuddy(let id, _) = follower.behavior {
            check(id == mover.id, "preview redirected a chase")
        } else { check(false, "preview counted as catching a target on another display") }
        a.moveCompanion(to: release, released: true)
        for scene in [a, b] { scene.syncUmbrellaWalkersCount() }
        check(b.umbrellaWalkers.last === mover && mover.x == 260 && mover.y == 220 && !mover.dragging,
              "lost transferred instance or display-local position")
        a.stepRain(1.0 / 60)
        if case .chaseBuddy(let id, _) = chaser.behavior {
            check(id == target.id && chaser.x > 300, "chase redirected after array indices shifted")
        } else { check(false, "transfer cancelled an unrelated chase") }
        if case .walk = follower.behavior {} else { check(false, "continued to chase a missing target") }
        a.companions.assigned = [.rain(.tabby), .rain(.tabby), .rain(.frog)]
        a.syncUmbrellaWalkersCount()
        check(a.umbrellaWalkers.map(\.style) == [3, 3, 5] && a.umbrellaWalkers[0] === chaser &&
              a.umbrellaWalkers[1] === target && follower.root.parent == nil,
              "same-size roster change must replace only missing species")
        CompanionRoster.distribute([.rain(.minuet), .rain(.tabby), .rain(.forest), .rain(.frog), .rain(.star)],
                                   across: [a, b])
        check(b.umbrellaWalkers.contains { $0 === mover } && mover.x == 260 && mover.y == 220 &&
              a.umbrellaWalkers.count + b.umbrellaWalkers.count == 5, "reallocation undid a user's drop")
        a.beginCompanionDrag(chaser, at: chaser.root.position)
        a.moveCompanion(to: release, released: false)
        a.cancelInteractions()
        check(!chaser.dragging && chaser.root.parent === a.rainWorldRoot && chaser.x >= 28 &&
              a.companionDrag == nil && chaser.gliding, "cancel stranded a preview on the other display")
        let rebuilt = DesktopWorld(size: b.size)
        rebuilt.restorePlacedCompanions(from: b)
        CompanionRoster.distribute([.rain(.minuet), .rain(.forest)], across: [rebuilt], initial: true)
        rebuilt.syncUmbrellaWalkersCount()
        check(rebuilt.umbrellaWalkers.first === mover && mover.root.parent === rebuilt.rainWorldRoot &&
              mover.x == 260 && mover.y == 220 && !b.companions.members.contains { $0 === mover },
              "rebuilding a display discarded its manually placed companion")
        rebuilt.desktopFrame = b.desktopFrame
        rebuilt.destinationAt = { a.desktopFrame.contains($0) ? a : nil }
        let origin = mover.root.position
        rebuilt.beginCompanionDrag(mover, at: origin)
        rebuilt.moveCompanion(to: CGPoint(x: 990, y: 120), released: false)
        rebuilt.cancelInteractions()
        check(mover.root.parent === rebuilt.rainWorldRoot && mover.root.position == origin && !mover.dragging,
              "cancelling a second drag lost the previous display-local drop")
        print("PASS: cross-display ownership, chase identity and incremental roster changes")
    }

    static func checkCompanionPlatforms() {
        let a = DesktopWorld(size: CGSize(width: 900, height: 600))
        let b = DesktopWorld(size: a.size)
        b.desktopFrame = CGRect(origin: CGPoint(x: 900, y: -200), size: b.size)
        a.destinationAt = { b.desktopFrame.contains($0) ? b : nil }
        let winter = a.spawnSingleBuddy(kind: .penguin, animatePop: false)
        let peer = a.spawnSingleBuddy(kind: .penguin, animatePop: false)
        check(winter.species == .winter(.penguin) && peer.id != winter.id, "winter instance identity")
        a.beginCompanionDrag(winter, at: winter.root.position)
        let end = CGPoint(x: 1120, y: 100)
        a.moveCompanion(to: end, released: false)
        a.stepBuddies(1.0 / 60)
        check(winter.root.parent === b.world && a.buddies.first === winter && b.buddies.isEmpty,
              "winter preview changed ownership")
        let preview = winter.root.position
        check(hypot(preview.x - 220, preview.y - 300) < 0.01, "winter preview drifted: \(preview)")
        a.moveCompanion(to: end, released: true)
        CompanionRoster.distribute([.winter(.penguin)], across: [a, b])
        check(b.buddies.first === winter && a.buddies.isEmpty && winter.falling && !winter.dragging,
              "decreasing a repeated species discarded the manually placed instance")
        let origin = winter.root.position
        b.destinationAt = { [weak a] point in
            guard let a, CGRect(origin: .zero, size: a.size).contains(point) else { return nil }
            return a
        }
        b.beginCompanionDrag(winter, at: origin)
        b.moveCompanion(to: CGPoint(x: -350, y: 410), released: false)
        b.cancelInteractions()
        check(winter.root.position == origin && winter.root.parent === b.world && !winter.dragging,
              "cancelled winter drag moved the companion to the screen edge")

        let pile = Pile(minX: 100, topY: 180, width: 400, maxH: 10, parent: b.world)
        b.piles[1] = pile
        b.order = [(1, .zero)]
        let rain = UmbrellaWalker(style: 6, x: 220, y: 181)
        b.addCompanion(rain)
        for pet in [winter, rain] as [CompanionInstance] {
            pet.vx = 0; pet.vy = -65; pet.y = 181
        }
        b.stepBuddies(1.0 / 60)
        b.stepRain(1.0 / 60)
        check(winter.windowPile === pile && rain.windowPile === pile && !winter.falling && !rain.gliding,
              "both renderers must land on the same visible window")
        b.tex = makeFlakeTexture()
        for pet in [winter, rain] as [CompanionInstance] {
            let tap = pet.root.position
            b.beginCompanionDrag(pet, at: tap)
            b.moveCompanion(to: tap, released: true)
            check(pet.y == pile.topY && pet.windowPile === pile && !pet.dragging,
                  "tap on window unexpectedly dropped \(pet.species) to ground")
        }
        check(winter.tapCount == 1 && rain.hopVy > 0, "tap skipped theme-specific reactions")
        rain.root.isHidden = true
        b.flingRainFromWindow(id: 1, vel: .zero)
        check(rain.gliding && !rain.root.isHidden && rain.windowPile == nil, "hidden walker stayed invisible after window removal")
        rain.land(at: pile.topY, window: pile)
        b.piles.removeAll()
        b.stepBuddies(1.0 / 60)
        b.stepRain(1.0 / 60)
        check(winter.falling && rain.gliding && winter.windowPile == nil && rain.windowPile == nil,
              "removed platform left companions floating")
        b.piles[1] = pile
        for i in pile.occ.indices { pile.occ[i] = true }
        for pet in [winter, rain] as [CompanionInstance] {
            pet.y = 179; pet.vy = -65
            check(!b.landCompanion(pet, from: 181, dock: nil, floor: 0, waterLevel: pet === rain ? 6 : nil),
                  "landed on an occluded platform")
            pet.x = 23; pet.vx = -80
            pet.constrainX(24, 876, restitution: 0.5)
            check(pet.x == 24 && pet.vx == 40 && pet.dir == 1, "incorrect edge rebound")
        }
        print("PASS: shared platform landing, removal and winter transfer")
    }

    static func checkCompanionToggle() {
        let a = DesktopWorld(size: CGSize(width: 800, height: 500))
        let b = DesktopWorld(size: a.size)
        for species in [CompanionSpecies.winter(.elf), .rain(.forest)] {
            CompanionRoster.distribute([species], across: [a, b])
            let pet = a.companions.members[0]
            b.desktopFrame = CGRect(origin: CGPoint(x: 800, y: 0), size: b.size)
            a.destinationAt = { b.desktopFrame.contains($0) ? b : nil }
            a.beginCompanionDrag(pet, at: pet.root.position)
            a.moveCompanion(to: CGPoint(x: 1100, y: 210), released: true)
            let placed = pet.root.position
            check(b.companions.members.first === pet && hypot(placed.x - 300, placed.y - 210) < 0.01,
                  "unexpected placement before disabling \(species): \(placed)")
            CompanionRoster.distribute([species], across: [a, b], enabled: false)
            check(b.companions.members.isEmpty && pet.root.parent == nil, "disabled companion still active")
            CompanionRoster.distribute([species], across: [a, b])
            check(a.companions.members.isEmpty && b.companions.members.first === pet &&
                  pet.root.position == placed, "toggle lost the manual placement of \(species): \(placed) → \(pet.root.position)")
            CompanionRoster.distribute([], across: [a, b])
        }
        print("PASS: disabled companions resume on their chosen display")
    }

    static func checkAuroraWorld() {
        let prevTheme = Cfg.ambientTheme
        let prevRate = Cfg.auroraMeteorRate
        let prevBuddies = Cfg.auroraBuddies
        let prevPalette = Cfg.auroraPalette
        defer {
            Cfg.ambientTheme = prevTheme
            Cfg.auroraMeteorRate = prevRate
            Cfg.auroraBuddies = prevBuddies
            Cfg.auroraPalette = prevPalette
        }
        Cfg.ambientTheme = .aurora
        Cfg.auroraMeteorRate = 0
        Cfg.auroraBuddies = true
        Cfg.auroraPalette = 4 // 循环演化配色

        let world = DesktopWorld(size: CGSize(width: 960, height: 600))
        let host = SKView(frame: CGRect(origin: .zero, size: world.size))
        host.presentScene(world)
        guard let aurora = world.auroraLayer else {
            check(false, "aurora layer not installed")
            return
        }
        check(!aurora.stars.isEmpty, "aurora starfield empty")
        check(aurora.root.parent === world.world, "aurora root not attached to world")
        let phase = AuroraWeather.lunarPhase()
        check(phase >= 0 && phase < 1, "invalid lunar phase: \(phase)")
        let cA = AuroraWeather.paletteColors(index: 4, time: 0.0)
        let cB = AuroraWeather.paletteColors(index: 4, time: 20.0)
        check(cA.0 != cB.0, "cycling aurora palette did not evolve")

        // 自动流星关闭时，手动召唤流星雨依然生效
        world.shower()
        check(!aurora.activeMeteors.isEmpty, "manual meteor shower did not spawn meteors")
        for _ in 0..<20 {
            world.t += 1.0 / 30
            aurora.step(in: world, dt: 1.0 / 30)
        }
        // 像素级渲染验收：验证极光 GLSL 着色器正常编译且绝不出现整屏白块，保留桌面透明区！
        if let rendered = host.texture(from: world) {
            let cg = rendered.cgImage()
            let rep = NSBitmapImageRep(cgImage: cg)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: "/tmp/SnowTaleAuroraQA.png"))
            }
            // 下半屏中央应保持几乎完全透明，绝不能被白色矩形遮挡
            let bottomCenter = rep.colorAt(x: rep.pixelsWide / 2, y: Int(Double(rep.pixelsHigh) * 0.78))
            check((bottomCenter?.alphaComponent ?? 1) < 0.08,
                  "aurora curtain leaked opaque pixels into lower desktop: alpha=\(bottomCenter?.alphaComponent ?? 1)")
            // 上半屏不应出现纯白不透明退化块（shader 编译失败退化为白矩形时会触发）
            var whiteOpaqueCount = 0
            var glowingColorCount = 0
            for sy in stride(from: 20, to: rep.pixelsHigh / 2, by: 16) {
                for sx in stride(from: 40, to: rep.pixelsWide - 40, by: 24) {
                    guard let c = rep.colorAt(x: sx, y: sy)?.usingColorSpace(.deviceRGB) else { continue }
                    if c.alphaComponent > 0.92 && c.redComponent > 0.95 && c.greenComponent > 0.95 && c.blueComponent > 0.95 {
                        whiteOpaqueCount += 1
                    }
                    if c.alphaComponent > 0.06 && (c.greenComponent > c.redComponent + 0.08 || c.blueComponent > c.redComponent + 0.08) {
                        glowingColorCount += 1
                    }
                }
            }
            check(whiteOpaqueCount == 0, "aurora shader fallback white rectangle detected (\(whiteOpaqueCount) pixels)")
            check(glowingColorCount > 10, "aurora shader produced no colored glow (\(glowingColorCount) pixels)")
        }

        // 同样验收低性能模式 + 最低光幕高度(0.10) + 低亮度(0.31) + 满星空(1.0) 的真实渲染，防止低功耗下极光丢失或星点拉伸
        let prevSave = Cfg.saveBattery
        let prevH = Cfg.auroraHeight
        let prevB = Cfg.auroraBrightness
        let prevS = Cfg.auroraStars
        Cfg.saveBattery = true
        Cfg.auroraHeight = 0.10
        Cfg.auroraBrightness = 0.31
        Cfg.auroraStars = 1.0
        for _ in 0..<8 {
            world.t += 1.0 / 30
            aurora.step(in: world, dt: 1.0 / 30)
        }
        if let renderedLP = host.texture(from: world) {
            let repLP = NSBitmapImageRep(cgImage: renderedLP.cgImage())
            if let png = repLP.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: "/tmp/SnowTaleAuroraQA_LowPower.png"))
            }
            var lpGlow = 0
            for sy in stride(from: 10, to: repLP.pixelsHigh / 3, by: 12) {
                for sx in stride(from: 40, to: repLP.pixelsWide - 40, by: 24) {
                    guard let c = repLP.colorAt(x: sx, y: sy)?.usingColorSpace(.deviceRGB) else { continue }
                    if c.alphaComponent > 0.05 && (c.greenComponent > c.redComponent + 0.05 || c.blueComponent > c.redComponent + 0.05) {
                        lpGlow += 1
                    }
                }
            }
            check(lpGlow > 6, "low-power compact aurora produced no visible glow (\(lpGlow) samples)")
        }
        Cfg.saveBattery = prevSave
        Cfg.auroraHeight = prevH
        Cfg.auroraBrightness = prevB
        Cfg.auroraStars = prevS

        // 逐项实测极夜面板的每一个按钮、滑块与开关（确保全部真实驱动场景状态）
        // 1. 5 套配色：翡翠/紫/冰蓝/玫瑰互不相同，循环模式随时间平滑演进
        var palColors: [vector_float3] = []
        for idx in 0..<4 {
            Cfg.auroraPalette = idx
            aurora.step(in: world, dt: 1.0 / 30)
            palColors.append(aurora.paletteC1ForTest)
        }
        check(palColors[0] != palColors[1] && palColors[1] != palColors[2] && palColors[2] != palColors[3],
              "aurora palette pills did not switch shader colors")
        Cfg.auroraPalette = 4
        aurora.step(in: world, dt: 1.0 / 30)
        let cycStart = aurora.paletteC1ForTest
        for _ in 0..<30 { aurora.step(in: world, dt: 0.25) }
        check(aurora.paletteC1ForTest != cycStart, "aurora cycling palette did not visibly evolve")

        // 2. 光幕高度滑块 (10% -> 100%)
        Cfg.auroraHeight = 0.10
        aurora.step(in: world, dt: 1.0 / 30)
        let hLow = aurora.curtainHeightForTest
        Cfg.auroraHeight = 1.00
        aurora.step(in: world, dt: 1.0 / 30)
        let hHigh = aurora.curtainHeightForTest
        check(hHigh > hLow * 2.2, "aurora height slider did not scale curtain height (\(hLow) -> \(hHigh))")

        // 3. 流动速度滑块 (0.1x vs 3.0x)
        Cfg.auroraSpeed = 0.1
        let p0 = aurora.auroraPhaseForTest
        aurora.step(in: world, dt: 0.5)
        let dpSlow = aurora.auroraPhaseForTest - p0
        Cfg.auroraSpeed = 3.0
        let p1 = aurora.auroraPhaseForTest
        aurora.step(in: world, dt: 0.5)
        let dpFast = aurora.auroraPhaseForTest - p1
        check(dpFast > dpSlow * 15.0, "aurora speed slider did not accelerate phase (\(dpSlow) vs \(dpFast))")

        // 4. 极光亮度=0 且 星空=0 时隐藏幕布；星星密度 0% -> 100% 控制可见星数
        Cfg.auroraBrightness = 0
        Cfg.auroraStars = 0
        aurora.step(in: world, dt: 1.0 / 30)
        check(aurora.curtainHiddenForTest, "zero brightness + zero stars should hide curtain")
        check(aurora.stars.allSatisfy { $0.node.isHidden }, "zero star density left visible stars")
        Cfg.auroraBrightness = 0.7
        Cfg.auroraStars = 1.0
        Cfg.saveBattery = false
        aurora.step(in: world, dt: 1.0 / 30)
        check(!aurora.curtainHiddenForTest && aurora.stars.filter { !$0.node.isHidden }.count > 60,
              "100% star density did not show stars")

        // 5. 月亮开关
        Cfg.auroraMoon = false
        aurora.step(in: world, dt: 1.0 / 30)
        check(aurora.moonHiddenForTest, "moon toggle OFF did not hide moon")
        Cfg.auroraMoon = true
        aurora.step(in: world, dt: 1.0 / 30)
        check(!aurora.moonHiddenForTest, "moon toggle ON did not show moon")

        // 6. 星鲸开关（打开后立刻召唤，关闭后立刻隐藏）
        Cfg.auroraWhale = false
        aurora.step(in: world, dt: 1.0 / 30)
        check(!aurora.whaleActiveForTest, "whale toggle OFF did not hide whale")
        Cfg.auroraWhale = true
        aurora.summonWhaleSoon()
        for _ in 0..<15 { aurora.step(in: world, dt: 1.0 / 30) }
        check(aurora.whaleActiveForTest, "whale toggle ON did not summon whale promptly")

        // 7. 鼠标星尘开关（即使开启低性能模式也必须有星尘！）
        Cfg.saveBattery = true
        Cfg.auroraTrails = true
        world.desktopFrame = CGRect(x: 0, y: 0, width: 1440, height: 900)
        aurora.step(in: world, dt: 1.0 / 30)
        for stepIdx in 1...6 {
            world.desktopFrame = CGRect(x: CGFloat(stepIdx * 40), y: 0, width: 1440, height: 900)
            aurora.step(in: world, dt: 1.0 / 30)
        }
        check(!aurora.dustMotes.isEmpty, "mouse trails toggle ON produced no stardust in low-power mode")
        Cfg.saveBattery = false

        // 8. 流星频率调高后快速触发自动流星
        Cfg.auroraMeteorRate = 3.0
        aurora.nudgeMeteorSoon()
        let beforeAutoMeteors = aurora.activeMeteors.count
        for _ in 0..<25 { aurora.step(in: world, dt: 1.0 / 30) }
        check(aurora.activeMeteors.count >= beforeAutoMeteors && !aurora.activeMeteors.isEmpty,
              "meteor rate slider did not spawn automatic meteors")

        // 9. 空闲效果开关关闭时确保 idleBoost 归零
        Cfg.auroraIdle = false
        for _ in 0..<10 { aurora.step(in: world, dt: 0.2) }
        check(aurora.idleBoost == 0, "idle toggle OFF did not keep idleBoost at 0")

        // 10. 极夜世界 × 桌面伙伴联动：召唤流星雨后小精灵必须产生抬头许愿/雀跃联动反应
        let beforeReactions = aurora.companionReactionCountForTest
        world.shower()
        check(aurora.companionReactionCountForTest > beforeReactions,
              "companions did not react to Aurora meteor shower")

        check(world.umbrellaWalkers.count == Cfg.rainUmbrellaCount, "aurora companions count mismatch")
        Cfg.auroraBuddies = false
        world.syncUmbrellaWalkersCount()
        check(world.umbrellaWalkers.isEmpty, "disabling aurora buddies did not hide walkers")

        host.presentScene(nil)
        check(aurora.root.parent == nil && aurora.skyRoot.parent == nil && aurora.activeMeteors.isEmpty,
              "aurora did not clean up both foreground and sky layers on detach")

        // 11. 双层分离模式验收：当提供桌面壁纸层 backdropRoot 时，天空层挂在壁纸层且前景暗幕隐藏，卸载时双层全清
        let backdropScene = SKScene(size: CGSize(width: 1440, height: 900))
        let dualWorld = DesktopWorld(size: CGSize(width: 1440, height: 900))
        dualWorld.backdropRoot = backdropScene
        host.presentScene(dualWorld)
        guard let dualAurora = dualWorld.auroraLayer else { check(false, "dual-layer aurora missing"); return }
        check(dualAurora.skyRoot.parent === backdropScene, "aurora skyRoot did not mount into wallpaper backdrop")
        check(dualAurora.root.parent === dualWorld.world, "aurora foreground root did not mount into foreground world")
        check(dualWorld.nightSky.isHidden, "foreground nightSky should stay hidden when wallpaper backdrop is active")
        host.presentScene(nil)
        check(dualAurora.skyRoot.parent == nil && dualAurora.root.parent == nil,
              "dual-layer aurora leaked nodes after detach")
    }

    static func checkCompanionMind() {
        // 1. 性格差异：高活跃柯基倾向奔跑/社交，高慵懒布偶猫倾向休息
        let corgi = CompanionMind(species: .rain(.corgi))
        let ragdoll = CompanionMind(species: .rain(.ragdoll))
        let ctx = CompanionDecisionContext(
            isQuadruped: true, canTwirl: false, isAurora: false,
            mouseDistance: 400, chaseCandidate: nil, greetReady: true
        )
        check(corgi.score(.dash, context: ctx) > ragdoll.score(.dash, context: ctx),
              "corgi should prefer dash more than ragdoll")
        check(ragdoll.score(.rest, context: ctx) > corgi.score(.rest, context: ctx),
              "ragdoll should prefer rest more than corgi")

        // 2. 短期记忆抑制连续重复动作与刚互动过的同伴
        let first = corgi.chooseIntent(context: ctx, jitter: { _ in 0 })
        let second = corgi.chooseIntent(context: ctx, jitter: { _ in 0 })
        check(first != second, "short-term memory should discourage repeating \(first) immediately")
        let peer = UUID()
        corgi.notePeerGreeting(with: peer)
        check(corgi.memory.recentlyInteracted(with: peer), "peer greeting not memorized")
        let chaseCtx = CompanionDecisionContext(
            isQuadruped: true, canTwirl: false, isAurora: false,
            mouseDistance: 400, chaseCandidate: peer, greetReady: true
        )
        check(corgi.score(.chase(peer), context: chaseCtx) < 0, "recently greeted peer should be skipped")

        // 3. 决策节拍与帧率解耦（30 FPS 与 60 FPS 跑同样 6 秒应产出相同决策次数）
        let mind30 = CompanionMind(species: .rain(.minuet))
        let mind60 = CompanionMind(species: .rain(.minuet))
        for _ in 0..<(6 * 30) { mind30.step(dt: 1.0 / 30.0, resting: false, activeBurst: false) }
        for _ in 0..<(6 * 60) { mind60.step(dt: 1.0 / 60.0, resting: false, activeBurst: false) }
        check(abs(mind30.decisionTickCount - mind60.decisionTickCount) <= 1 && mind30.decisionTickCount >= 17,
              "decision tick rate varied across FPS: 30fps=\(mind30.decisionTickCount), 60fps=\(mind60.decisionTickCount)")

        // 4. 跨屏迁移保留 mind 实例与记忆
        let a = DesktopWorld(size: CGSize(width: 800, height: 500))
        let b = DesktopWorld(size: CGSize(width: 800, height: 500))
        let pet = UmbrellaWalker(style: RainSpecies.minuet.rawValue, x: 120, y: 12)
        pet.mind.notePeerGreeting(with: peer)
        let originalMind = pet.mind
        a.addCompanion(pet)
        a.transferCompanion(pet, to: b)
        check(pet.mind === originalMind && pet.mind.memory.recentlyInteracted(with: peer),
              "companion mind or memory lost on cross-display transfer")
    }

    static func checkCustomCompanionsAndImport() {
        let prevPack = Cfg.rainBuddyPack
        let prevCustom = Cfg.customCompanionIDs
        let prevCount = Cfg.rainUmbrellaCount
        let prevTheme = Cfg.ambientTheme
        defer {
            Cfg.rainBuddyPack = prevPack
            Cfg.customCompanionIDs = prevCustom
            Cfg.rainUmbrellaCount = prevCount
            Cfg.ambientTheme = prevTheme
            LocalCompanionStore.shared.reload()
        }

        let fm = FileManager.default
        let tmpRoot = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("SnowTaleCustomTest_\(UUID().uuidString)", isDirectory: true)
        let validDir = tmpRoot.appendingPathComponent("mochi", isDirectory: true)
        let brokenDir = tmpRoot.appendingPathComponent("broken", isDirectory: true)
        defer { try? fm.removeItem(at: tmpRoot) }
        try? fm.createDirectory(at: validDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: brokenDir, withIntermediateDirectories: true)

        // 合法本地桌宠（manifest.json + 1x1 PNG）
        let manifest = """
        {
          "id": "mochi",
          "name": "麻薯猫",
          "quadruped": true,
          "gait": "skip",
          "personality": { "energy": 0.9, "curiosity": 0.85, "sociability": 0.7, "laziness": 0.15 },
          "frames": { "walkA": "run.png", "jump": "jump.png" }
        }
        """
        try? manifest.data(using: .utf8)?.write(to: validDir.appendingPathComponent("manifest.json"))
        let img = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { r in
            NSColor.systemOrange.setFill(); r.fill(); return true
        }
        if let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: validDir.appendingPathComponent("run.png"))
            try? png.write(to: validDir.appendingPathComponent("jump.png"))
        }
        // 畸形 manifest 必须被安全跳过，绝不崩溃
        try? "{ invalid json".data(using: .utf8)?.write(to: brokenDir.appendingPathComponent("manifest.json"))

        let loaded = LocalCompanionStore.shared.reload(from: tmpRoot)
        check(loaded == 1, "expected 1 valid custom companion, got \(loaded)")
        guard let desc = LocalCompanionStore.shared.descriptor(for: "mochi") else {
            check(false, "missing loaded custom companion mochi")
            return
        }
        check(desc.name == "麻薯猫" && desc.gait == .skip && desc.personality.energy > 0.85,
              "custom companion metadata mismatch")

        // 自选阵容支持内置 + 导入桌宠混选，且极夜场景自动挂载星光挂饰
        Cfg.ambientTheme = .aurora
        Cfg.rainBuddyPack = 3
        Cfg.customCompanionIDs = ["minuet", "custom:mochi"]
        Cfg.rainUmbrellaCount = 2
        let sel = CompanionRoster.rainSelection
        check(sel == [.rain(.minuet), .custom("mochi")], "custom roster mismatch: \(sel)")

        let world = DesktopWorld(size: CGSize(width: 800, height: 500))
        world.syncCompanions(sel, enabled: true)
        check(world.umbrellaWalkers.count == 2, "custom companions did not spawn")
        let customWalker = world.umbrellaWalkers.first { $0.species == .custom("mochi") }
        check(customWalker != nil && customWalker?.mind.personality.energy ?? 0 > 0.85,
              "custom walker missing custom personality")
        check(customWalker?.auroraAccessory != nil && customWalker?.auroraAccessory?.isHidden == false,
              "aurora star accessory not attached")
        customWalker?.applyThemeAccessory(.rain)
        check(customWalker?.auroraAccessory?.isHidden == true, "aurora accessory should hide in rain")
    }

    static func main() {
        _ = NSApplication.shared
        var reads = 0
        let cache = WindowSnapshots { reads += 1; return [] }
        _ = cache.windows(now: 10)
        _ = cache.windows(now: 10.01)
        check(reads == 1, "two displays queried the window server separately")
        cache.invalidate()
        _ = cache.windows(now: 10.011)
        _ = cache.windows(now: 11)
        check(reads == 3, "space change or interval did not refresh snapshot")
        for theme in AmbientTheme.allCases {
            Cfg.ambientTheme = theme
            let world = DesktopWorld(size: CGSize(width: 640, height: 400))
            let host = SKView(frame: CGRect(origin: .zero, size: world.size))
            host.presentScene(world)
            check((world.rainFlood != nil) == theme.isRain, "inactive rain layer allocated for \(theme)")
            check((world.auroraLayer != nil) == theme.isAurora, "aurora layer mismatch for \(theme)")
            check(world.activeWeather?.theme == theme, "wrong weather layer for \(theme)")
            if theme.isAurora {
                check(world.flakes.isEmpty, "aurora world should not spawn rain/snow particles")
            }
            host.presentScene(nil)
            check(world.activeWeather == nil && world.rainFlood == nil, "weather survived detachment")
        }
        checkAuroraWorld()
        checkCompanionMind()
        checkCustomCompanionsAndImport()
        print("PASS: shared window snapshots, weather setup, aurora, mind, custom companions and teardown")
        Cfg.ambientTheme = .rain
        Cfg.rainBuddySfxEnabled = false
        Cfg.rainIdleFloodEnabled = false
        Cfg.rainLightningEnabled = false
        Cfg.rainUmbrellaEnabled = true
        checkCompanionTransfer()
        let wasEnabled = Cfg.dockBuddyEnabled
        Cfg.dockBuddyEnabled = true
        checkCompanionPlatforms()
        checkCompanionToggle()
        Cfg.dockBuddyEnabled = wasEnabled
        checkFullscreenWalkers()
        let mixed = UmbrellaWalker.roster(forPack: 0)
        let pets = UmbrellaWalker.roster(forPack: 1)
        check(Set(mixed.compactMap(RainSpecies.init(rawValue:))) == Set(RainSpecies.allCases), "missing species")
        check(RainSpecies.minuet.rawValue == 6 && RainSpecies.minuet.isQuadruped, "legacy Minuet mapping")
        check(Set(WinterSpecies.allCases.map(\.identifier)).isDisjoint(with: RainSpecies.allCases.map(\.identifier)),
              "winter/rain IDs must not alias")
        check(Set(mixed) == Set(0...10) && mixed.count == 11, "mixed roster should contain 11 unique companions")
        check(mixed.prefix(3) == [6, 3, 10] && pets.prefix(3) == [6, 3, 10], "new tabbies missing from first three")
        check(!UmbrellaWalker.roster(forPack: 2).contains(3), "retired character slot left in fantasy roster")
        for style in pets {
            checkRunningPaws(style)
            let cat = UmbrellaWalker(style: style, x: 128, y: 8)
            check(!cat.carriesUmbrella, "phantom umbrella on pet \(style)")
            check(cat.poses?.count == 2, "pets should load only run and jump for \(style)")
            let run = cat.artSprite?.texture
            cat.setPose(.jump)
            check(cat.currentPose == .jump && cat.artSprite?.texture !== run, "missing airborne pose \(style)")
            check(cat.artSprite?.texture === cat.reflectionSprite?.texture, "stale jumping reflection \(style)")
            for ground in [UmbrellaWalker.Pose.walkB, .wave, .walkA] {
                cat.setPose(ground)
                check(cat.currentPose == .walkA && cat.artSprite?.texture === run, "extra pet pose \(style)")
            }
            let testScene = DesktopWorld(size: CGSize(width: 640, height: 400))
            testScene.addCompanion(cat)
            cat.gliding = false
            cat.mouseReactCooldown = 10
            cat.behaviorCooldown = 10
            testScene.stepRain(1.0 / 60)
            let foot = cat.artSprite?.warpGeometry
            for _ in 0..<10 { testScene.stepRain(1.0 / 60) }
            check(foot != nil && cat.artSprite?.warpGeometry !== foot, "static running paws \(style)")
            cat.hopVy = 70
            testScene.stepRain(1.0 / 60)
            check(cat.currentPose == .jump && cat.artSprite?.warpGeometry == nil, "run deformation leaked into jump \(style)")
            for _ in 0..<30 { testScene.stepRain(1.0 / 60) }
            check(cat.currentPose == .walkA && cat.artSprite?.texture === run, "did not resume running \(style)")
            guard style == 3 || style == 10 else { continue }
            check(BuddySFXEngine.shared.tapBuffer(style: style) == nil, "audio while muted")
            Cfg.rainBuddySfxEnabled = true
            let sound = BuddySFXEngine.shared.tapBuffer(style: style)!
            let samples = UnsafeBufferPointer(start: sound.floatChannelData![0], count: Int(sound.frameLength))
            check(samples.count == Int(44100 * (style == 3 ? 0.68 : 0.36)), "incorrect sound mapping")
            check(samples.allSatisfy { $0.isFinite && abs($0) < 1 } && samples.contains { abs($0) > 0.07 }, "invalid audio")
            Cfg.rainBuddySfxEnabled = false
            testScene.triggerUmbrellaReaction(cat)
            check(style == 3 ? abs(cat.vx) > 80 : cat.squash < 0, "missing distinct tabby reaction")
        }
        for style in [0, 1, 2, 4, 5] {
            let other = UmbrellaWalker(style: style, x: 128, y: 8)
            check(other.carriesUmbrella == (style == 0 || style == 5), "wrong umbrella collision for \(style)")
            check(other.poses?.count == 4, "walking and greeting poses missing for \(style)")
        }
        print("PASS: five cats and corgi use run and jump, other companions keep four poses")
        Cfg.rainUmbrellaCount = 11
        Cfg.loadAmbientPrefs()
        check(Cfg.rainUmbrellaCount == 11, "11-companion preference not restored")
        let scene = DesktopWorld(size: CGSize(width: 1280, height: 720))
        scene.syncUmbrellaWalkersCount()
        check(scene.umbrellaWalkers.count == 11, "unexpected roster")
        let start = scene.umbrellaWalkers.map(\.x).sorted()
        check(zip(start, start.dropFirst()).allSatisfy { $1 - $0 >= 90 }, "overlap at spawn")
        for u in scene.umbrellaWalkers {
            u.x = 640; u.y = 600
            u.stepPhase = 0
        }
        for _ in 0..<180 { scene.stepRain(1.0 / 60) }
        let airborne = scene.umbrellaWalkers.map(\.x).sorted()
        check(zip(airborne, airborne.dropFirst()).allSatisfy { $1 - $0 >= 60 }, "gliding companions remained stacked")
        for u in scene.umbrellaWalkers {
            u.gliding = false
            u.x = 640
            u.y = 6
            u.behavior = .waveAtYou(remaining: 8, duration: 8)
            u.mouseReactCooldown = 10
        }
        for _ in 0..<180 { scene.stepRain(1.0 / 60) }
        let xs = scene.umbrellaWalkers.map(\.x).sorted()
        check(zip(xs, xs.dropFirst()).allSatisfy { $1 - $0 >= 60 }, "stationary companions remained stacked")
        let left = scene.umbrellaWalkers.min { $0.x < $1.x }!
        left.x = 34
        left.dir = -1
        left.behavior = .walk
        left.behaviorCooldown = 10
        for _ in 0..<60 { scene.stepRain(1.0 / 60) }
        check(left.x > 40, "companion stuck at the left margin")
        print("PASS: companion spacing")

        Cfg.rainAudioEnabled = false
        Cfg.rainUmbrellaCount = 5
        Cfg.rainDisplayMode = .all
        Cfg.showOverFullscreen = true
        let delegate = AppDelegate()
        // 普通桌面拖动用例不应受测试机当前所在 Space 干扰；全屏状态在下方单独注入。
        func enterDesktop() {
            for scene in delegate.scenes where scene.hasFullscreenApp {
                scene.hasFullscreenApp = false
                scene.applyFullscreenSceneVisibility(false)
            }
            delegate.syncRendering()
        }
        delegate.rebuildOverlays()
        enterDesktop()
        let screens = NSScreen.screens
        check(delegate.overlays.count == screens.count, "missing display overlay")
        let scenes = delegate.overlays.map(\.scene)
        check(scenes.flatMap(\.umbrellaWalkers).count == 5, "multiplied global count")
        if scenes.count > 1 {
            let a = scenes[0], b = scenes[1]
            let u = a.umbrellaWalkers[0]
            for (source, dest) in [(a, b), (b, a)] {
                let x = dest.desktopFrame.minX + 120 - source.desktopFrame.minX
                let y = dest.desktopFrame.minY + 220 - source.desktopFrame.minY
                u.x = 400; u.y = 200
                func event(_ type: NSEvent.EventType, _ point: CGPoint) -> NSEvent {
                    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                                       windowNumber: source.view!.window!.windowNumber, context: nil,
                                       eventNumber: 0, clickCount: 1, pressure: 1)!
                }
                source.mouseDown(with: event(.leftMouseDown, CGPoint(x: 405, y: 210)))
                check(source.draggedUmbrella === u, "mouseDown did not select the companion")
                source.mouseDragged(with: event(.leftMouseDragged, CGPoint(x: x, y: y)))
                check(u.root.parent === dest.rainWorldRoot, "drag preview on wrong display")
                source.mouseUp(with: event(.leftMouseUp, CGPoint(x: x, y: y)))
                scenes.forEach { $0.syncUmbrellaWalkersCount() }
                check(hypot(u.x - 115, u.y - 210) < 0.01 && !u.dragging && u.gliding, "incorrect drop coordinates")
                check(dest.umbrellaWalkers.contains { $0 === u }, "dragged object was replaced")
                check(scenes.flatMap(\.umbrellaWalkers).count == 5, "lost or duplicated a walker")
            }
            print("PASS: live bidirectional drag on \(screens.count) screens")
        }
        // 只让一块屏幕进入全屏，验证避让与恢复不影响另一块屏幕。
        let fullscreenOverlay = delegate.overlays[0]
        let fullscreenScene = fullscreenOverlay.scene
        let originalShow = Cfg.showOverFullscreen
        Cfg.showOverFullscreen = true
        fullscreenScene.hasFullscreenApp = true
        fullscreenScene.onFullscreenChange?(true)
        fullscreenScene.applyFullscreenSceneVisibility(true)
        check(!fullscreenOverlay.view.isPaused && fullscreenOverlay.window.isVisible, "visible fullscreen overlay paused")
        delegate.toggleShowOverFullscreen()
        check(fullscreenOverlay.view.isPaused && !fullscreenOverlay.window.isVisible, "fullscreen avoidance ignored")
        check(delegate.overlays.dropFirst().allSatisfy { $0.view.isPaused == $0.scene.hasFullscreenApp },
              "fullscreen paused an unrelated display")
        delegate.toggleShowOverFullscreen()
        check(!fullscreenOverlay.view.isPaused && fullscreenOverlay.window.isVisible, "fullscreen overlay did not resume")
        fullscreenScene.hasFullscreenApp = false
        fullscreenScene.onFullscreenChange?(false)
        fullscreenScene.applyFullscreenSceneVisibility(false)
        Cfg.showOverFullscreen = originalShow
        check(scenes.flatMap(\.umbrellaWalkers).count == 5, "fullscreen transition changed total count")
        print("PASS: per-display fullscreen visibility and live avoidance toggle")
        let center = NotificationCenter()
        center.addObserver(delegate, selector: #selector(AppDelegate.suspendRendering), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(delegate, selector: #selector(AppDelegate.resumeRendering), name: NSWorkspace.didWakeNotification, object: nil)
        center.post(name: NSWorkspace.willSleepNotification, object: nil)
        scenes.forEach { $0.isPaused = true }
        center.post(name: NSWorkspace.didWakeNotification, object: nil)
        check(delegate.overlays.allSatisfy { !$0.scene.isPaused && !$0.view.isPaused }, "stale pause after wake")
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.65))
        check(scenes.allSatisfy { $0.t > 0 }, "frames not advancing after wake")
        delegate.stopRequested = true
        delegate.suspendRendering()
        delegate.resumeRendering()
        check(delegate.overlays.allSatisfy { $0.view.isPaused && !$0.window.isVisible }, "manual pause ignored")
        Cfg.rainDisplayMode = .secondary
        delegate.rebuildOverlays()
        check(delegate.overlays.count == 1 && delegate.scene.desktopFrame == screens[min(1, screens.count - 1)].frame, "secondary selection")
        Cfg.rainDisplayMode = .primary
        delegate.rebuildOverlays()
        check(delegate.overlays.count == 1 && delegate.scene.desktopFrame == screens[0].frame, "primary selection")
        print("PASS: display selection, wake and explicit pause")

        Cfg.rainBuddySfxEnabled = true
        let panel = delegate.buildSettingsView()
        panel.setFrameSize(panel.fittingSize)
        panel.layoutSubtreeIfNeeded()
        func descendants(_ view: NSView) -> [NSView] {
            [view] + view.subviews.flatMap { descendants($0) }
        }
        let labels = descendants(panel).compactMap { $0 as? NSTextField }.filter { !$0.isHiddenOrHasHiddenAncestor }
        for name in ["🔔 小精灵音效", "Dock 散步", "潮水高度", "海洋生物", "主屏", "副屏", "全部屏幕"] {
            guard let label = labels.first(where: { $0.stringValue == name }) else { check(false, "missing \(name)"); return }
            let rect = label.convert(label.bounds, to: panel)
            check(!rect.isEmpty && panel.bounds.contains(rect), "clipped \(name)")
        }
        let toggle = descendants(panel).compactMap { $0 as? ToggleSwitchView }.first { $0.toolTip?.contains("点击、打招呼") == true }
        check(toggle?.isOn == true, "missing sound switch")
        toggle?.onTap?()
        check(toggle?.isOn == false && !Cfg.rainBuddySfxEnabled && !Cfg.rainAudioEnabled, "mute switch failed")
        print("PASS: visible panel controls and sound switch, panel size \(panel.frame.size)")
        guard let heightLabel = labels.first(where: { $0.stringValue == "潮水高度" }),
              let slider = heightLabel.superview?.subviews.compactMap({ $0 as? FestiveSliderView }).first else {
            check(false, "missing flood height control")
            return
        }
        check(slider.bounds.width > 80 && !slider.isHiddenOrHasHiddenAncestor, "flood slider collapsed")
        guard let creatures = labels.first(where: { $0.stringValue == "海洋生物" })?.superview?.subviews
            .compactMap({ $0 as? ToggleSwitchView }).first else {
            check(false, "missing fish/shrimp toggle")
            return
        }
        if !creatures.isOn { creatures.onTap?() }
        testTideAndDock(slider, creatures)

        func chooseScreen(_ title: String) {
            panel.setFrameSize(panel.fittingSize)
            panel.layoutSubtreeIfNeeded()
            let pills = descendants(panel).compactMap { $0 as? PillButton }.filter { pill in
                !pill.isHiddenOrHasHiddenAncestor && descendants(pill).contains { ($0 as? NSTextField)?.stringValue == title }
            }
            check(pills.count == 1, "expected one visible \(title) button for \(Cfg.ambientTheme)")
            let pill = pills[0]
            check(panel.bounds.contains(pill.convert(pill.bounds, to: panel)), "screen selector clipped")
            pill.onTap?()
            check(pill.isSelectedState, "selection was not highlighted")
        }

        delegate.stopRequested = false
        Cfg.dockBuddyEnabled = true
        Cfg.buddyCounts = [1, 1, 1, 1, 1, 1]
        Cfg.garlandsEnabled = true
        Cfg.snowOnDock = true
        delegate.selectAmbientTheme(.winter)
        chooseScreen("主屏")
        check(delegate.overlays.count == 1 && delegate.scene.desktopFrame == screens[0].frame, "winter primary")
        chooseScreen("副屏")
        check(delegate.overlays.count == 1 && delegate.scene.desktopFrame == screens[min(1, screens.count-1)].frame, "winter secondary")
        chooseScreen("全部屏幕")
        enterDesktop()
        let winter = delegate.scenes
        check(winter.count == screens.count && winter.flatMap(\.buddies).count == 6, "duplicated winter roster")
        for (s, screen) in zip(winter, screens) {
            check(s.garlandRoot.children.first?.position.y == screen.visibleFrame.maxY - screen.frame.minY, "garland offset")
            check(s.ground?.width == screen.frame.width, "snow ground size")
        }
        if winter.count > 1 {
            let a = winter[0], b = winter[1]
            let dock = CGRect(x: b.displayBounds.minX + 120, y: b.displayBounds.maxY - 80, width: 500, height: 80)
            for s in winter { s.applyDockFrame(dock, error: "", trusted: true) }
            if !DockTracker.isAutoHideEnabled() {
                check(a.dockPile == nil && b.dockPile != nil && b.dockGlassRect?.minX == 120, "Dock assigned to wrong screen")
            }
            let buddy = a.buddies[0]
            for (source, dest) in [(a, b), (b, a)] {
                buddy.x = 400; buddy.y = 200
                let x = dest.desktopFrame.minX + 195 - source.desktopFrame.minX
                let y = dest.desktopFrame.minY + 240 - source.desktopFrame.minY
                func event(_ type: NSEvent.EventType, _ point: CGPoint) -> NSEvent {
                    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                                       windowNumber: source.view!.window!.windowNumber, context: nil,
                                       eventNumber: 0, clickCount: 1, pressure: 1)!
                }
                source.mouseDown(with: event(.leftMouseDown, CGPoint(x: 405, y: 220)))
                check(source.draggedBuddy === buddy, "winter mouseDown")
                source.mouseDragged(with: event(.leftMouseDragged, CGPoint(x: x, y: y)))
                source.stepBuddies(1.0 / 60)
                let preview = buddy.root.position
                check(buddy.root.parent === dest.world && hypot(preview.x - 190, preview.y - 220) < 0.01, "winter drag preview")
                source.mouseUp(with: event(.leftMouseUp, CGPoint(x: x, y: y)))
                check(hypot(buddy.x - 190, buddy.y - 220) < 0.01 && buddy.falling, "winter drop")
                check(dest.buddies.contains { $0 === buddy } && source.draggedBuddy == nil, "winter transfer")
                source.stepBuddies(1.0 / 60)
                check(winter.flatMap(\.buddies).count == 6, "winter buddy respawned on source")
            }
        }
        delegate.adjustBuddy(.penguin, delta: -1)
        check(!winter.flatMap(\.buddies).contains { $0.kind == .penguin }, "remove on secondary")
        delegate.adjustBuddy(.penguin, delta: 1)
        check(winter.flatMap(\.buddies).count == 6, "increase only once")
        delegate.toggleDockBuddy()
        check(winter.flatMap(\.buddies).isEmpty, "disable on all screens")
        delegate.toggleDockBuddy()
        check(winter.flatMap(\.buddies).count == 6, "restore total")
        delegate.selectAmbientTheme(.rain)
        check(delegate.overlays.count == 1 && delegate.scene.desktopFrame == screens[0].frame, "winter changed rain selection")
        chooseScreen("副屏")
        Cfg.loadAmbientPrefs()
        delegate.selectAmbientTheme(.winter)
        check(delegate.overlays.count == screens.count && Cfg.rainDisplayMode == .secondary, "independent persisted preferences")
        print("PASS: winter screen buttons, per-display snow, Dock, garlands, bidirectional buddy transfer and independent preferences")
        delegate.suspendRendering()
        testWinterMotion()
        testPassing()
    }

    static func testTideAndDock(_ slider: FestiveSliderView, _ creatures: ToggleSwitchView) {
        Cfg.saveBattery = false
        Cfg.rainIdleFloodEnabled = true
        Cfg.rainIdleFloodSeconds = 15
        Cfg.snowOnDock = false
        Cfg.windBias = 0
        let test = DesktopWorld(size: CGSize(width: 960, height: 720))
        let flood = RainFloodOverlay(size: test.size)
        test.rainFlood = flood
        test.dockRect = CGRect(x: 130, y: 5, width: 700, height: 75)
        let buddy = UmbrellaWalker(style: 6, x: 460, y: 8)
        buddy.gliding = false
        buddy.mouseReactCooldown = 300
        buddy.behaviorCooldown = 300
        test.addCompanion(buddy)
        func advance(_ seconds: Int) {
            for _ in 0..<(seconds * 60) {
                test.t += 1.0 / 60
                test.stepRain(1.0 / 60)
            }
        }
        Cfg.rainIdleFloodSeconds = 0
        advance(5)
        check(buddy.onDock && buddy.y == 79, "ground walker never climbed onto Dock independently of splash")
        Cfg.rainBuddyDockEnabled = false
        advance(3)
        check(!buddy.onDock && buddy.y < 20, "disabled Dock walk should return to ground")
        Cfg.rainBuddyDockEnabled = true
        test.beginCompanionDrag(buddy, at: CGPoint(x: buddy.x, y: buddy.y + buddy.body.position.y))
        test.moveCompanion(to: CGPoint(x: 350, y: 50), released: true)
        check(buddy.onDock && buddy.y == 79 && buddy.x == 350, "manual drop did not land on Dock")
        slider.onChange?(100)
        Cfg.loadAmbientPrefs()
        flood.previewFloodActive = true
        advance(6)
        check(flood.currentHeight == test.size.height, "100% preview did not reach full screen")
        check(flood.surfaceY(at: 100, time: 1) == 720 && flood.surfaceY(at: 450, time: 2) == 720, "exposed wave trough")
        let fills = flood.root.children.compactMap { $0 as? SKSpriteNode }.filter { !$0.isHidden && $0.size == test.size }
        check(fills.count == 2, "water layers do not cover the entire screen")
        let animals = flood.life.swimmers
        check(TideSpecies.allCases.count == 8, "expected all eight approved ocean companions")
        for name in TideSpecies.allCases.map(\.rawValue) + ["reef", "shafts", "glints"] {
            check(TideArtwork.load(name) != nil, "missing ocean texture: \(name)")
        }
        let poses = animals.map { $0.sprite.warpGeometry }
        for _ in 0..<9 { test.stepRain(1.0 / 60) }
        for (animal, pose) in zip(animals, poses) {
            check(pose != nil && pose !== animal.sprite.warpGeometry, "static pose for \(animal.species)")
            check(animal.art === TideArtwork.forSpecies(animal.species), "uncached ocean artwork")
        }
        check(animals.count > 5 && animals.contains { $0.y > 360 }, "fish stuck on bottom at high tide")
        check(Set(animals.map(\.species)) == Set(TideSpecies.allCases), "missing tide species")
        let shrimp = animals.first { $0.isShrimp }!
        check(shrimp.y < 160, "shrimp should stay near bottom")
        for animal in [shrimp, animals[0]] {
            animal.x = 420
            animal.escape = 0
            animal.swim(dt: 1.0 / 60, time: 1, width: 960, height: 720,
                        mouse: CGPoint(x: 400, y: animal.y), neighbors: animals)
            check(animal.vx > 75 && animal.dir == (animal.isShrimp ? -1 : 1), "incorrect escape response")
        }
        Cfg.saveBattery = true
        advance(1)
        check(flood.life.swimmers.count < animals.count, "battery mode did not reduce the school")
        Cfg.saveBattery = false
        creatures.onTap?()
        Cfg.loadAmbientPrefs()
        advance(1)
        check(!Cfg.tideLifeEnabled && flood.life.swimmers.isEmpty && flood.currentHeight == 720, "independent tide life switch")
        check(animals.allSatisfy { $0.root.parent == nil }, "detached animals still on screen")
        creatures.onTap?()
        // 快游鱼应在相遇前让出水层，而不是等两张较大的贴图重叠后才开始分离。
        let left = TideSwimmer(slot: 0, width: 900, height: 300)
        let right = TideSwimmer(slot: 0, width: 900, height: 300)
        left.x = 388; right.x = 512
        left.y = 146; right.y = 147
        left.dir = 1; right.dir = -1
        let pair = [left, right]
        for i in 0..<240 {
            for swimmer in pair {
                swimmer.swim(dt: 1.0 / 60, time: CGFloat(i) / 60, width: 900, height: 300, mouse: nil, neighbors: pair)
            }
            if abs(left.x - right.x) < 25 { check(abs(left.y - right.y) >= 36, "ocean sprites obscured each other") }
        }
        check(left.x > right.x, "ocean sprites did not pass")
        check(!buddy.onDock && buddy.y + buddy.body.position.y + 68 <= test.size.height, "walker off screen at high tide")
        buddy.vy = 195
        buddy.gliding = true
        advance(1)
        check(buddy.y <= test.size.height - 68, "jump out of sight at high tide")
        slider.onChange?(45)
        advance(3)
        check(abs(flood.currentHeight - 324) < 0.1, "live tide adjustment")
        flood.previewFloodActive = false
        Cfg.rainIdleFloodSeconds = 15
        let other = CGSize(width: 1920, height: 1080)
        for _ in 0..<900 { flood.step(dt: 1.0 / 60, time: 0, size: other, idleSeconds: 30, hasFullscreen: false) }
        check(abs(flood.currentHeight - 486) < 0.1, "idle tide on a different screen")
        for _ in 0..<180 { flood.step(dt: 1.0 / 60, time: 0, size: other, idleSeconds: 0, hasFullscreen: false) }
        check(flood.currentHeight == 10, "tide did not drain")
        check(flood.life.swimmers.isEmpty, "fish left on desktop after draining")
        print("PASS: eight ocean species, texture loading, pose changes, depth, mouse escape, low power, toggle and cleanup")
        slider.onChange?(25)
        Cfg.rainIdleFloodEnabled = false
        print("PASS: automatic Dock visit, full-height tide, live adjustment, persistence and per-screen idle tide")
    }

    static func testWinterMotion() {
        Cfg.snowballsEnabled = false
        let scene = DesktopWorld(size: CGSize(width: 1280, height: 720))
        let a = scene.spawnSingleBuddy(kind: .puppy, animatePop: false)
        let b = scene.spawnSingleBuddy(kind: .penguin, animatePop: false)
        a.x = 400; b.x = 430
        a.speed = 56; b.speed = 36
        for buddy in [a, b] {
            buddy.dir = 1
            buddy.timer = 5
            buddy.peerCooldown = 0
        }
        for _ in 0..<60 { scene.stepBuddies(1.0 / 60) }
        check(a.x > b.x && a.dir == 1 && b.dir == 1, "winter companions forced to turn around")
        scene.dockRect = CGRect(x: 360, y: 0, width: 560, height: 72)
        check(scene.buddySurfaceBounds(for: a).maxX > 1000, "locked in a corner when Dock snow is off")
        print("PASS: winter overtaking without forced reversal or artificial ground boundary")
    }

    static func testPassing() {
        Cfg.ambientTheme = .rain
        Cfg.windBias = 0
        Cfg.rainUmbrellaEnabled = true
        Cfg.rainBuddySfxEnabled = false
        let scene = DesktopWorld(size: CGSize(width: 1280, height: 720))
        func walker(_ x: CGFloat, _ direction: CGFloat, _ speed: CGFloat) -> UmbrellaWalker {
            let u = UmbrellaWalker(style: 3, x: x, y: 6)
            u.gliding = false
            u.stepPhase = 0
            u.dir = direction
            u.walkSpeed = speed
            u.mouseReactCooldown = 300
            u.behaviorCooldown = 300
            u.greetCooldown = 0
            return u
        }
        for heading: CGFloat in [-1, 1] {
            let fast = walker(430, 1, 48), slow = walker(530, heading, 26)
            scene.clearRainEntities()
            for u in [fast, slow] { scene.addCompanion(u) }
            var overlapFrames = 0
            for _ in 0..<180 {
                scene.stepRain(1.0 / 60)
                if abs(fast.x - slow.x) < 26 && abs(fast.body.position.y - slow.body.position.y) < 28 { overlapFrames += 1 }
            }
            check(fast.x > slow.x + 40 && fast.dir == 1 && slow.dir == heading, "blocked by encounter (heading \(heading))")
            check(overlapFrames < 10, "overlap during pass")
        }
        let group = (0..<11).map { walker(90 + CGFloat($0) * 110, $0.isMultiple(of: 2) ? 1 : -1, CGFloat(30 + $0 * 2)) }
        scene.clearRainEntities()
        for u in group { scene.addCompanion(u) }
        var lo = group.map(\.x), hi = lo
        for _ in 0..<(90 * 30) {
            scene.t += 1.0 / 30
            scene.stepRain(1.0 / 30)
            for (i, u) in group.enumerated() {
                lo[i] = min(lo[i], u.x)
                hi[i] = max(hi[i], u.x)
                check(u.x >= 28 && u.x <= 1252, "off screen during pass")
            }
        }
        let spans = group.indices.map { Int(hi[$0] - lo[$0]) }
        check(spans.allSatisfy { $0 >= 640 }, "confined to one region: \(spans)")
        print("PASS: head-on passing, overtaking and 90s roaming, horizontal travel spans: \(spans)")
        let mixed = (0..<11).map { i -> UmbrellaWalker in
            let u = UmbrellaWalker(style: i, x: 90 + CGFloat(i) * 110, y: 6)
            u.gliding = false
            u.mouseReactCooldown = 300
            return u
        }
        scene.clearRainEntities()
        for u in mixed { scene.addCompanion(u) }
        lo = mixed.map(\.x); hi = lo
        var passingFrames = 0
        for _ in 0..<(90 * 30) {
            scene.t += 1.0 / 30
            scene.stepRain(1.0 / 30)
            for (i, u) in mixed.enumerated() {
                lo[i] = min(lo[i], u.x)
                hi[i] = max(hi[i], u.x)
                if u.isPassing { passingFrames += 1 }
            }
        }
        let distances = mixed.indices.map { Int(hi[$0] - lo[$0]) }
        let passingPercent = passingFrames * 100 / (90 * 30 * mixed.count)
        print("90s with autonomous actions, spans: \(distances), passing: \(passingPercent)%")
        check(passingPercent < 55 && distances.filter { $0 > 400 }.count >= 8, "too much passing or limited roaming")
    }
}
