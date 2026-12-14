import AppKit
import SpriteKit

extension DesktopWorld {
    private func dockCapacity(_ dock: CGRect) -> Int {
        max(1, min((umbrellaWalkers.count + 1) / 2, Int(dock.width / 135)))
    }

    private func inviteToDock(_ dock: CGRect) {
        guard t >= nextDockVisit else { return }
        nextDockVisit = t + rnd(2.5, 4.5)
        let guests = umbrellaWalkers.filter { $0.onDock }
        guard guests.count < dockCapacity(dock) else { return }
        let inset = min(55, dock.width * 0.25)
        let candidates = umbrellaWalkers.filter { u in
            guard !u.onDock, u.dockCooldown <= 0, !u.gliding, !u.dragging, u.windowPile == nil,
                  !u.root.isHidden, u.hopY < 5, case .walk = u.behavior,
                  u.x >= dock.minX + inset, u.x <= dock.maxX - inset, u.y < dock.maxY - 4 else { return false }
            return guests.allSatisfy { abs($0.x - u.x) > 100 }
        }
        guard let u = candidates.randomElement() else { return }
        // 复用撑伞飘落的重力，顶点略高于 Dock，沿原方向轻跳上台。
        u.leavePlatform()
        u.vx = u.dir * 34
        u.vy = sqrt(2 * 235 * (dock.maxY - u.y + 20))
        u.squash = -0.16
    }

    func stepUmbrellaWalkers(_ dt: CGFloat, waterLevel: CGFloat) {
        guard walkersEnabledForCurrentWorld && !hiddenForFullscreen else { return }
        let mouse = localMouse
        let dock = rainDock
        if let dock { inviteToDock(dock) }
        let highestFoot = max(2, size.height - 116)
        let floorY = max(2, min(highestFoot, waterLevel - 2))

        var dockGuests = umbrellaWalkers.reduce(0) { $0 + ($1.onDock ? 1 : 0) }
        for u in umbrellaWalkers {
            let wasOnDock = u.onDock
            u.dockCooldown = max(0, u.dockCooldown - dt)
            let isResting: Bool
            let isBurst: Bool
            switch u.behavior {
            case .idleLook, .waveAtYou: isResting = true; isBurst = false
            case .dashBurst, .chaseBuddy, .crouchHop: isResting = false; isBurst = true
            default: isResting = false; isBurst = false
            }
            let mindTick = u.mind.step(dt: dt, resting: isResting, activeBurst: isBurst)
            if mindTick && size.width > 10 {
                let zone = max(0, min(4, Int((u.x / size.width) * 5)))
                u.mind.memory.recordZone(zone)
            }
            if !u.dragging && !u.gliding && (u.onDock || u.windowPile != nil) && waterLevel >= u.y {
                u.onDock = false
                u.windowPile = nil
                u.root.isHidden = false
            }
            let facing = updateWalkerFacing(u, dt: dt)
            if let drag = u.drag {
                u.hopY = 0; u.hopVy = 0
                u.setPose(.jump)
                u.umbrella.zRotation = max(-0.36, min(0.36, -drag.velocity.dx * 0.0011)) + sin(t * 13.5 + u.stepPhase) * 0.06
                u.body.position.y = 0
                u.body.xScale = facing * 0.95
                u.body.yScale = 1.05
                u.shadowNode?.alpha = 0
                u.reflectionSprite?.alpha = 0
                continue
            }
            if u.gliding {
                let availableDock = dock.flatMap { u.dockCooldown <= 0 && dockGuests < dockCapacity($0) ? $0 : nil }
                glideWalker(u, dt: dt, facing: facing, dock: availableDock, floorY: floorY, waterLevel: waterLevel)
            } else {
                stepWalkerHop(u, dt: dt, mouse: mouse)
                let gait = walkerGait(u, dt: dt)
                renderWalker(u, dt: dt, gait: gait, facing: facing, floorY: floorY)
                supportWalker(u, dt: dt, dock: dock, highestFoot: highestFoot)
            }
            if wasOnDock != u.onDock { dockGuests += u.onDock ? 1 : -1 }
            u.renderPosition()
        }
        walkerSpacing.update(umbrellaWalkers, size: size, dt: dt) { point in
            BuddySFXEngine.shared.playBuddyGreet()
            spawnBuddyEmote(at: point, symbols: ["✨", "💛", "🎵", "🌸"])
        }
    }

    private func updateWalkerFacing(_ u: UmbrellaWalker, dt: CGFloat) -> CGFloat {
        u.tailNode?.zRotation = sin(t * (u.gliding ? 11.0 : 8.0) + u.stepPhase) * 0.28
        if u.greetCooldown > 0 { u.greetCooldown = max(0, u.greetCooldown - dt) }
        if u.mouseReactCooldown > 0 { u.mouseReactCooldown = max(0, u.mouseReactCooldown - dt) }

        // 阻尼弹簧压扁/拉伸形变回弹（赋予 3D 手办柔和弹性生命感）
        let springAccel = -165.0 * u.squash - 14.5 * u.squashVel
        u.squashVel += springAccel * dt
        u.squash = max(-0.26, min(0.26, u.squash + u.squashVel * dt))

        // 正面挥手时目标朝向固定为 +1（正对屏幕），其余行为丝滑转向 u.dir
        let targetFacing: CGFloat = u.isFrontWave ? 1.0 : (u.dir >= 0 ? 1.0 : -1.0)
        let diffF = targetFacing - u.facingScale
        if abs(diffF) > 0.01 {
            u.facingScale += diffF * min(1.0, dt * 13.5)
        } else {
            u.facingScale = targetFacing
        }
        let safeFacing: CGFloat = abs(u.facingScale) < 0.08 ? (u.facingScale >= 0 ? 0.08 : -0.08) : u.facingScale

        if u.spinBoost > 0 {
            u.spinBoost = max(0, u.spinBoost - dt)
            u.umbrella.xScale = cos(u.spinBoost * 18)
        } else {
            u.umbrella.xScale = 1.0
        }

        return safeFacing
    }

    private func glideWalker(
        _ u: UmbrellaWalker, dt: CGFloat, facing safeFacing: CGFloat,
        dock: CGRect?, floorY: CGFloat, waterLevel: CGFloat
    ) {
        // 撑伞优雅飘降：龙猫支持更轻柔的森林浮空飘落，其余随微风摆荡
        u.setPose(.jump)
        let maxFall: CGFloat = u.floatyGlide ? -36 : -66
        let grav: CGFloat = u.floatyGlide ? 155 : 235
        u.vy = max(maxFall, u.vy - grav * dt)
        let swayFreq: CGFloat = (u.gait == .scurry) ? 3.6 : 2.7
        let swayX = sin(t * swayFreq + u.stepPhase) * 28 + Cfg.windBias * 58
        u.vx *= max(0, 1 - 2.1 * dt)
        let prevY = u.y
        u.advanceX(dt, drift: swayX)
        u.advanceY(dt, ceiling: size.height - 80, restitution: 0.25)
        u.hopY = 0; u.hopVy = 0
        let glideTilt = sin(t * swayFreq + u.stepPhase) * 0.14 + Cfg.windBias * 0.10
        u.umbrella.zRotation = glideTilt
        u.body.position.y = 0
        u.body.xScale = safeFacing * (0.98 - u.squash * 0.40)
        u.body.yScale = 1.02 + u.squash * 0.50 + sin(t * 4.5 + u.stepPhase) * 0.018
        u.legL?.zRotation = 0.14 + sin(t * 9 + u.stepPhase) * 0.10
        u.legR?.zRotation = -0.14 - sin(t * 9 + u.stepPhase) * 0.10
        u.shadowNode?.alpha = 0
        u.reflectionSprite?.alpha = 0

        u.constrainX(24, size.width - 24, restitution: 1)
        guard landCompanion(u, from: prevY, dock: dock, floor: floorY, waterLevel: waterLevel) else { return }
        if u.onDock { u.dockStay = rnd(14, 30) }
        let landedOnWater = u.onWaterSurface
        // 软着陆压缩回弹，切回地面姿态。
        u.squash = -0.22
        u.squashVel = -0.5
        u.floatyGlide = false
        if u.waveAfterLand {
            u.waveAfterLand = false
            let dur = rnd(1.3, 1.9)
            u.behavior = .waveAtYou(remaining: dur, duration: dur)
            u.setPose(.wave)
        } else {
            u.setPose(.walkA)
            u.behavior = .walk
            u.behaviorCooldown = rnd(1.6, 3.6)
        }
        if landedOnWater {
            BuddySFXEngine.shared.playPuddleSplash(soft: false)
        }
        spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
        let dropCount = landedOnWater ? 4 : 2
        for _ in 0..<dropCount {
            spawnBounceDrop(
                at: CGPoint(x: u.x + rnd(-10, 10), y: u.y + 4),
                vel: CGVector(dx: rnd(-55, 55), dy: rnd(45, 95)))
        }
    }

    private func stepWalkerHop(_ u: UmbrellaWalker, dt: CGFloat, mouse: CGPoint) {
        let onWaterSurface = u.onWaterSurface

        // 物理更新原地跳 / 兔跳 / 惊吓跳的垂直弧线
        if u.hopY > 0 || u.hopVy > 0 {
            u.hopVy -= 520 * dt
            u.hopY += u.hopVy * dt
            if u.hopY <= 0 {
                u.hopY = 0
                let impact = min(1.0, abs(u.hopVy) / 170.0)
                u.hopVy = 0
                u.squash = -0.18 * impact
                u.squashVel = -0.4
                if onWaterSurface || u.gait == .frogHop || u.gait == .bunnyHop {
                    if onWaterSurface && impact > 0.55 {
                        BuddySFXEngine.shared.playPuddleSplash(soft: true)
                    }
                    spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
                    for _ in 0..<(onWaterSurface ? 3 : 2) {
                        spawnBounceDrop(
                            at: CGPoint(x: u.x + rnd(-9, 9), y: u.y + 3),
                            vel: CGVector(dx: rnd(-48, 48), dy: rnd(38, 86)))
                    }
                }
                if u.doubleHopRemaining > 0 {
                    u.doubleHopRemaining -= 1
                    u.hopVy = rnd(130, 158)
                    u.squash = 0.20
                }
            }
        }

        // 鼠标好奇互动：光标温柔靠近时，伙伴会停下**正面转向屏幕朝你挥手**并小蹦打招呼！
        let distMouse = hypot(mouse.x - u.x, mouse.y - (u.y + 30))
        if distMouse < 82 && u.mouseReactCooldown <= 0 && u.hopY <= 1 && !u.isPassing {
            u.mouseReactCooldown = rnd(6.0, 10.0)
            let dur = rnd(1.4, 2.2)
            u.behavior = .waveAtYou(remaining: dur, duration: dur)
            u.hopVy = 88
            u.squash = 0.14
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["👋", "✨", "💛", "🎵"])
        }

    }

    private struct WalkerGait {
        var bounce: CGFloat
        var tilt: CGFloat
        var sx: CGFloat
        var sy: CGFloat
        var pose: UmbrellaWalker.Pose
    }

    private func walkingGait(_ u: UmbrellaWalker, dt: CGFloat) -> WalkerGait {
        let onWaterSurface = u.onWaterSurface
        var gaitBounce: CGFloat = 0
        var gaitTilt: CGFloat = Cfg.windBias * 0.05 * u.dir
        var gaitSx: CGFloat = 1.0
        var gaitSy: CGFloat = 1.0
        var desiredPose: UmbrellaWalker.Pose = .walkA

        u.behaviorCooldown -= dt
        let freq: CGFloat
        switch u.gait {
        case .skip: freq = 8.4
        case .waddle: freq = 5.4
        case .scurry: freq = 12.2
        case .prance: freq = 8.0
        case .bunnyHop: freq = 5.8
        case .frogHop: freq = 6.2
        }
        let prevPhase = u.stepPhase
        u.stepPhase += dt * freq
        let s = sin(u.stepPhase)
        let absS = abs(s)

        desiredPose = (u.hopY > 3.5) ? .jump : u.stridePose(s)

        switch u.gait {
        case .skip:
            let speedMod = 0.80 + 0.40 * absS
            u.walk(u.walkSpeed * speedMod * dt)
            gaitBounce = pow(absS, 0.78) * 5.6
            gaitTilt = s * 0.075 - 0.04 + Cfg.windBias * 0.04 * u.dir
            gaitSy = 0.95 + absS * 0.09
            gaitSx = 1.04 - absS * 0.05
        case .waddle:
            u.walk(u.walkSpeed * (0.85 + 0.25 * absS) * dt)
            gaitBounce = absS * 2.2
            gaitTilt = s * 0.115 + Cfg.windBias * 0.03 * u.dir
            gaitSy = 0.97 + absS * 0.05
            gaitSx = 1.03 - absS * 0.03
        case .scurry:
            u.walk(u.walkSpeed * dt)
            gaitBounce = absS * 4.0
            gaitTilt = s * 0.095 - 0.05 + Cfg.windBias * 0.04 * u.dir
            gaitSy = 0.92 + absS * 0.13
            gaitSx = 1.07 - absS * 0.09
        case .bunnyHop, .frogHop:
            let cycle = u.stepPhase.truncatingRemainder(dividingBy: .pi * 2)
            let prevCycle = prevPhase.truncatingRemainder(dividingBy: .pi * 2)
            if prevCycle > cycle && u.hopY <= 0.5 {
                u.hopVy = (u.gait == .bunnyHop) ? rnd(125, 152) : rnd(112, 138)
                u.squash = 0.18
            }
            let airMove: CGFloat = (u.hopY > 1.5) ? 1.55 : 0.20
            u.walk(u.walkSpeed * airMove * dt)
            if u.hopY <= 1.5 {
                desiredPose = (u.gait == .bunnyHop) ? .walkA : (s >= 0 ? .walkA : .walkB)
                gaitSy = 0.91
                gaitSx = 1.08
                gaitTilt = (u.gait == .frogHop ? s * 0.07 : -0.03)
            } else {
                desiredPose = .jump
                gaitTilt = (u.hopVy > 0 ? -0.08 : 0.06) + (u.gait == .frogHop ? sin(t * 10) * 0.05 : 0)
                gaitSy = 1.06
                gaitSx = 0.95
            }
        case .prance:
            u.walk(u.walkSpeed * (0.88 + 0.26 * absS) * dt)
            gaitBounce = absS * 4.2
            gaitTilt = s * 0.065 - 0.04 + Cfg.windBias * 0.04 * u.dir
            gaitSy = 0.96 + absS * 0.08
            gaitSx = 1.03 - absS * 0.04
        }

        u.legL?.zRotation = s * 0.45
        u.legR?.zRotation = -s * 0.45

        if onWaterSurface && u.hopY <= 1.0 {
            u.stepSplashAcc += dt
            let interval: CGFloat = (u.gait == .waddle) ? 0.95 : 0.65
            if u.stepSplashAcc >= interval {
                u.stepSplashAcc = 0
                spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
            }
        }

        if u.behaviorCooldown <= 0 && u.hopY <= 1.0 { chooseWalkerAction(u) }
        return WalkerGait(bounce: gaitBounce, tilt: gaitTilt, sx: gaitSx, sy: gaitSy, pose: desiredPose)
    }

    private func chooseWalkerAction(_ u: UmbrellaWalker) {
        let mouse = localMouse
        let ctx = CompanionDecisionContext(
            isQuadruped: u.isQuadruped,
            canTwirl: !u.isQuadruped,
            isAurora: Cfg.ambientTheme.isAurora,
            mouseDistance: hypot(mouse.x - u.x, mouse.y - (u.y + 30)),
            chaseCandidate: findChaseTarget(for: u),
            greetReady: u.greetCooldown <= 0
        )
        let intent = u.mind.chooseIntent(context: ctx)
        switch intent {
        case .wave:
            let dur = rnd(1.4, 2.3)
            u.behavior = .waveAtYou(remaining: dur, duration: dur)
            if CGFloat.random(in: 0...1) < 0.65 {
                let syms = Cfg.ambientTheme.isAurora ? ["✨", "⭐", "🌙"] : ["👋", "✨", "💛"]
                spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: syms)
            }
        case .hop:
            u.behavior = .crouchHop(elapsed: 0, crouchDur: 0.15, launched: false)
        case .twirl:
            let dur = rnd(0.65, 0.85)
            u.behavior = .happyTwirl(remaining: dur, duration: dur)
            if Cfg.ambientTheme.isRain {
                for _ in 0..<5 {
                    spawnBounceDrop(
                        at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 50),
                        vel: CGVector(dx: rnd(-75, 75), dy: rnd(38, 92)))
                }
            }
        case .chase(let targetID):
            u.behavior = .chaseBuddy(targetID: targetID, remaining: rnd(1.8, 3.0))
            u.squash = 0.14
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🎵", "✨"])
        case .rest:
            let dur = rnd(1.0, 2.0) * (0.85 + 0.55 * u.mind.personality.laziness)
            let peek: CGFloat = Bool.random() ? -u.dir : u.dir
            u.behavior = .idleLook(remaining: dur, peekDir: peek)
        case .dash:
            u.behavior = .dashBurst(remaining: rnd(0.75, 1.35))
            u.squash = 0.14
        }
    }

    private func walkerGait(_ u: UmbrellaWalker, dt: CGFloat) -> WalkerGait {
        let onWaterSurface = u.onWaterSurface
        var gaitBounce: CGFloat = 0
        var gaitTilt: CGFloat = Cfg.windBias * 0.05 * u.dir
        var gaitSx: CGFloat = 1
        var gaitSy: CGFloat = 1
        var desiredPose: UmbrellaWalker.Pose = .walkA
        switch u.behavior {
        case .walk:
            return walkingGait(u, dt: dt)
        case .waveAtYou(let rem, let duration):
            let nextRem = rem - dt
            let p = 1.0 - max(0, nextRem / max(0.01, duration))
            desiredPose = (u.hopY > 8.0) ? .jump : .wave
            // 面对屏幕开心左右摇晃挥手 + 轻微呼吸弹性
            let waveRock = sin(t * 6.5 + u.stepPhase)
            gaitTilt = waveRock * 0.085
            gaitBounce = abs(waveRock) * 2.2
            gaitSy = 1.0 + sin(t * 4.2 + u.stepPhase) * 0.03
            gaitSx = 1.0 - sin(t * 4.2 + u.stepPhase) * 0.02
            if p > 0.45 && p < 0.50 && u.hopY <= 0.5 && CGFloat.random(in: 0...1) < 0.25 {
                u.hopVy = 78
            }
            if nextRem <= 0 {
                if CGFloat.random(in: 0...1) < 0.12 { u.dir = -u.dir }
                u.behavior = .walk
                u.behaviorCooldown = rnd(2.6, 5.2)
            } else {
                u.behavior = .waveAtYou(remaining: nextRem, duration: duration)
            }

        case .idleLook(let rem, let peekDir):
            let nextRem = rem - dt
            desiredPose = .walkA
            let breath = sin(t * 3.0 + u.stepPhase)
            gaitSy = 1.0 + breath * 0.032
            gaitSx = 1.0 - breath * 0.022
            gaitTilt = sin(t * 2.4 + u.stepPhase) * 0.085 + Cfg.windBias * 0.04
            if rem < 0.65 && rem > 0.25 {
                u.dir = peekDir
            }
            if nextRem <= 0 {
                if CGFloat.random(in: 0...1) < 0.45 { u.dir = -u.dir }
                u.behavior = .walk
                u.behaviorCooldown = rnd(2.4, 4.8)
            } else {
                u.behavior = .idleLook(remaining: nextRem, peekDir: peekDir)
            }

        case .crouchHop(let elapsed, let crouchDur, let launched):
            let nextElapsed = elapsed + dt
            if !launched {
                desiredPose = .walkA
                let p = min(1.0, nextElapsed / crouchDur)
                gaitSy = 1.0 - 0.19 * p
                gaitSx = 1.0 + 0.16 * p
                gaitTilt = 0.05 * p
                if nextElapsed >= crouchDur {
                    u.hopVy = rnd(148, 188)
                    u.squash = 0.20
                    desiredPose = .jump
                    u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: true)
                    if onWaterSurface {
                        for _ in 0..<4 {
                            spawnBounceDrop(
                                at: CGPoint(x: u.x + rnd(-12, 12), y: u.y + 4),
                                vel: CGVector(dx: rnd(-68, 68), dy: rnd(58, 115)))
                        }
                    }
                } else {
                    u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: false)
                }
            } else {
                desiredPose = .jump
                u.walk(u.walkSpeed * 0.70 * dt)
                gaitTilt = sin(nextElapsed * 12) * 0.10
                gaitSy = 1.06
                gaitSx = 0.95
                if u.hopY <= 0.5 && u.hopVy <= 0 {
                    u.behavior = .walk
                    u.behaviorCooldown = rnd(2.6, 5.2)
                } else {
                    u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: true)
                }
            }

        case .happyTwirl(let rem, let duration):
            let nextRem = rem - dt
            let p = 1.0 - max(0, nextRem / max(0.01, duration))
            // 旋转经过正面区间 [0.25, 0.75] 时切到正面 .wave 姿态，像真实 3D 盲盒转盘旋转！
            desiredPose = (p >= 0.25 && p <= 0.75) ? .wave : .walkA
            u.umbrella.xScale = cos(p * .pi * 2.0)
            gaitBounce = sin(p * .pi) * 10.0
            gaitTilt = sin(p * .pi * 2.0) * 0.09
            gaitSy = 1.0 + sin(p * .pi) * 0.08
            gaitSx = 1.0 - sin(p * .pi) * 0.04
            if nextRem <= 0 {
                u.umbrella.xScale = 1.0
                u.squash = -0.12
                u.behavior = .walk
                u.behaviorCooldown = rnd(2.8, 5.5)
            } else {
                u.behavior = .happyTwirl(remaining: nextRem, duration: duration)
            }

        case .passing(let elapsed, let duration, let distance, let lift):
            // 借伞滑过邻居。起落保留步速，中段加速，脚底阴影仍贴着原来的台面。
            let p = min(1, (elapsed + dt) / duration)
            let previous = elapsed / duration
            let extra = distance - u.walkSpeed * duration
            let eased = p * p * (3 - 2 * p) - previous * previous * (3 - 2 * previous)
            u.walk((p - previous) * duration * u.walkSpeed + eased * extra)
            let arc = sin(.pi * p)
            gaitBounce = arc * lift
            // 步子沉的伙伴走低弧线、稍稍向后景让路；轻盈的伙伴跳得更高。
            let depth = 1 - (lift < 52 ? 0.13 : 0.04) * arc
            desiredPose = arc > 0.18 ? .jump : .walkA
            gaitTilt = -0.11 * cos(.pi * p)
            gaitSx = depth
            gaitSy = depth + 0.035 * sin(.pi * 2 * p)
            if p >= 1 {
                u.squash = -0.13
                u.behavior = .walk
                u.behaviorCooldown = max(u.behaviorCooldown, 0.65)
            } else {
                u.behavior = .passing(elapsed: elapsed + dt, duration: duration, distance: distance, lift: lift)
            }

        case .dashBurst(let rem):
            let nextRem = rem - dt
            u.stepPhase += dt * 13.0
            let s = sin(u.stepPhase)
            let absS = abs(s)
            desiredPose = u.stridePose(s)
            u.walk(u.walkSpeed * 1.80 * dt)
            gaitBounce = absS * 5.4
            gaitTilt = -0.10 + s * 0.07
            gaitSy = 0.94 + absS * 0.11
            gaitSx = 1.06 - absS * 0.07
            if onWaterSurface && CGFloat.random(in: 0...1) < dt * 7.0 {
                spawnBounceDrop(
                    at: CGPoint(x: u.x - u.dir * 8, y: u.y + 3),
                    vel: CGVector(dx: -u.dir * rnd(35, 70), dy: rnd(38, 76)))
            }
            if nextRem <= 0 {
                u.behavior = .walk
                u.behaviorCooldown = rnd(2.2, 4.4)
            } else {
                u.behavior = .dashBurst(remaining: nextRem)
            }

        case .chaseBuddy(let targetID, let rem):
            let nextRem = rem - dt
            if let target = umbrellaWalkers.first(where: { $0.id == targetID && $0 !== u }) {
                // 拖动预览使用目标屏坐标。等松手后再判断是否追上，跨屏离开则由阵容结束追逐。
                guard !target.dragging else { break }
                let dx = target.x - u.x
                if abs(dx) < 94 || nextRem <= 0 || target.gliding || abs(target.y - u.y) > 22 {
                    // 追上伙伴了！一起正面朝镜头开心挥手小跳！
                    let dur = rnd(1.2, 1.8)
                    u.behavior = .waveAtYou(remaining: dur, duration: dur)
                    u.hopVy = 95
                    u.behaviorCooldown = rnd(3.2, 6.0)
                } else {
                    u.dir = dx >= 0 ? 1 : -1
                    u.stepPhase += dt * 12.5
                    let s = sin(u.stepPhase)
                    let absS = abs(s)
                    desiredPose = u.stridePose(s)
                    u.walk(u.walkSpeed * 1.65 * dt)
                    gaitBounce = absS * 5.2
                    gaitTilt = -0.09 + s * 0.07
                    gaitSy = 0.94 + absS * 0.10
                    gaitSx = 1.05 - absS * 0.06
                    u.behavior = .chaseBuddy(targetID: targetID, remaining: nextRem)
                }
            } else {
                u.stopChasing()
            }
        }
        return WalkerGait(bounce: gaitBounce, tilt: gaitTilt, sx: gaitSx, sy: gaitSy, pose: desiredPose)
    }

    private func renderWalker(
        _ u: UmbrellaWalker, dt: CGFloat, gait: WalkerGait,
        facing safeFacing: CGFloat, floorY: CGFloat
    ) {
        var desiredPose = gait.pose
        var gaitTilt = gait.tilt, gaitSx = gait.sx
        let gaitBounce = gait.bounce, gaitSy = gait.sy
        let onWaterSurface = u.onWaterSurface
        // 如果正在高跳（例如被闪电吓跳/擦肩跳），自动展示 .jump 腾空姿态
        if u.isQuadruped && (u.hopY > 0 || u.hopVy > 0) {
            desiredPose = .jump
        } else if u.hopY > 8.0 && !u.isFrontWave {
            desiredPose = .jump
        }
        u.setPose(desiredPose)
        if u.isQuadruped {
            u.setPetStride(u.currentPose == .walkA && u.forwardSpeed > 0 ? u.stepPhase : nil)
        }

        // 乳白米努特高频蓬松抖毛甩水珠特效
        if u.furShakeTimer > 0 {
            u.furShakeTimer = max(0, u.furShakeTimer - dt)
            let shake = sin(t * 48.0) * (u.furShakeTimer / 0.56)
            gaitTilt += shake * 0.14
            gaitSx *= (1.0 + shake * 0.06)
        }

        // 组合最终弹性形变、接触阴影与实时水面立体倒影
        let totalY = min(u.hopY + gaitBounce, max(0, size.height - 74 - max(u.y, floorY)))
        u.body.position.y = totalY
        u.umbrella.zRotation = gaitTilt
        let sx = gaitSx * (1.0 - u.squash * 0.60)
        let sy = gaitSy * (1.0 + u.squash * 0.70)
        u.body.xScale = safeFacing * sx
        u.body.yScale = sy

        let airFactor = max(0.28, 1.0 - totalY / 42.0)
        if let sh = u.shadowNode {
            sh.xScale = airFactor * sx
            sh.yScale = airFactor
            sh.alpha = onWaterSurface ? 0.52 * airFactor : 0.80 * airFactor
        }
        if let refl = u.reflectionSprite {
            if onWaterSurface || u.onDock {
                refl.xScale = safeFacing * sx * u.umbrella.xScale
                refl.yScale = -0.34 * sy * airFactor
                refl.position.y = 2.0 - totalY * 0.28
                refl.zRotation = -gaitTilt * 0.55
                refl.alpha = (onWaterSurface ? 0.24 : 0.14) * airFactor * airFactor
            } else {
                refl.alpha = 0
            }
        }

    }

    private func supportWalker(_ u: UmbrellaWalker, dt: CGFloat, dock: CGRect?, highestFoot: CGFloat) {
        if u.windowPile != nil {
            if let wp = supportedWindow(for: u) {
                if u.x < wp.minX + 6 || u.x > wp.minX + wp.width - 6 {
                    u.leavePlatform()
                    u.vx = u.dir * 42; u.vy = 42; u.squash = 0.16; u.hopY = 0; u.hopVy = 0
                } else {
                    u.y = wp.topY
                    if let c = wp.col(at: u.x) { u.root.isHidden = wp.occ[c] }
                }
            } else {
                u.vy = -20; u.hopY = 0; u.hopVy = 0
            }
        } else if u.onDock {
            u.dockStay -= dt
            if let d = dock, u.dockStay > 0, u.x >= d.minX - 24, u.x <= d.maxX + 24 {
                u.y = d.maxY
                u.root.isHidden = false
                u.constrainX(d.minX + 18, d.maxX - 18)
            } else {
                u.leavePlatform()
                u.dockCooldown = rnd(8, 16)
                u.vx = u.dir * 50; u.vy = 36
                u.hopY = 0; u.hopVy = 0
            }
        } else {
            u.root.isHidden = false
            u.y = max(2, min(highestFoot, (rainFlood?.surfaceY(at: u.x, time: t) ?? 8) - 2))
            u.constrainX(28, size.width - 28)
        }
        if u.gliding && u.isPassing {
            u.y += u.body.position.y
            u.body.position.y = 0
            u.behavior = .walk
        }
    }

    private func findChaseTarget(for u: UmbrellaWalker) -> UUID? {
        for other in umbrellaWalkers where other !== u {
            if !other.gliding && !other.dragging && !other.root.isHidden && other.greetCooldown <= 0 &&
               !u.mind.memory.recentlyInteracted(with: other.id) &&
               abs(other.y - u.y) < 18 && abs(other.x - u.x) > 145 && abs(other.x - u.x) < 300 {
                return other.id
            }
        }
        return nil
    }
}
