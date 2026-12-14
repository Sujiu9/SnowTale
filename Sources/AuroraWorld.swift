import AppKit
import SpriteKit

/// 极夜星河（Aurora World）：多层 GLSL 极光幕、闪烁星空与悬停星座、真实月相、流星雨、星鲸彩蛋与极夜伙伴。
@MainActor final class AuroraWeather: WeatherLayer {
    let theme = AmbientTheme.aurora

    struct Star {
        let node: SKSpriteNode
        let baseX: CGFloat
        let baseY: CGFloat
        let phase: CGFloat
        let freq: CGFloat
        let baseAlpha: CGFloat
        let threshold: CGFloat   // 0..1 决定在多大星星密度下显现
        let isBright: Bool
    }

    @MainActor final class Meteor {
        let root = SKNode()
        var pos: CGPoint
        var vel: CGVector
        var age: CGFloat = 0
        let duration: CGFloat
        let isGold: Bool
        var sparkAcc: CGFloat = 0
        init(pos: CGPoint, vel: CGVector, duration: CGFloat, isGold: Bool) {
            self.pos = pos; self.vel = vel; self.duration = duration; self.isGold = isGold
        }
    }

    @MainActor final class Stardust {
        let node: SKSpriteNode
        var vel: CGVector
        var age: CGFloat = 0
        let life: CGFloat
        init(node: SKSpriteNode, vel: CGVector, life: CGFloat) {
            self.node = node; self.vel = vel; self.life = life
        }
    }

    let root = SKNode()
    let skyRoot = SKNode()
    private let polarBackdropNode = SKSpriteNode()
    private let milkyWayNode = SKSpriteNode()
    private let curtainNode = SKSpriteNode()
    private var curtainShader: SKShader?
    private let uPhase = SKUniform(name: "u_phase", float: 0)
    private let uBrightness = SKUniform(name: "u_brightness", float: 0.7)
    private let uQuality = SKUniform(name: "u_quality", float: 1.0)
    private let uAspect = SKUniform(name: "u_aspect", float: 1.6)
    private let uStars = SKUniform(name: "u_stars", float: 0.65)
    private let uC1 = SKUniform(name: "u_c1", vectorFloat3: vector_float3(0.14, 0.96, 0.56))
    private let uC2 = SKUniform(name: "u_c2", vectorFloat3: vector_float3(0.18, 0.72, 0.98))
    private let uC3 = SKUniform(name: "u_c3", vectorFloat3: vector_float3(0.62, 0.24, 0.96))

    private let starLayer = SKNode()
    private let constellationNode = SKShapeNode()
    private let moonNode = SKSpriteNode()
    private let whaleRoot = SKNode()
    private var whaleBody: SKSpriteNode?
    private var whaleTail: SKSpriteNode?
    private let meteorLayer = SKNode()
    private let dustLayer = SKNode()

    private(set) var stars: [Star] = []
    private(set) var activeMeteors: [Meteor] = []
    private(set) var dustMotes: [Stardust] = []
    private var dustPool: [SKSpriteNode] = []
    private var companionReactCooldown: [UUID: CGFloat] = [:]
    private(set) var companionReactionCountForTest = 0
    private var milkyWayBakedSize = CGSize.zero
    var curtainHeightForTest: CGFloat { curtainNode.size.height }
    var curtainHiddenForTest: Bool { curtainNode.isHidden }
    var moonHiddenForTest: Bool { moonNode.isHidden }
    var whaleActiveForTest: Bool { whaleActive && !whaleRoot.isHidden }
    var auroraPhaseForTest: Float { uPhase.floatValue }
    var paletteC1ForTest: vector_float3 { uC1.vectorFloat3Value }

    private var starTex: SKTexture?
    private var meteorTex: SKTexture?
    private var auroraTime: CGFloat = 0
    private var meteorCooldown: CGFloat = 6.0
    private var showerRemaining: Int = 0
    private var showerGap: CGFloat = 0
    private var whaleActive = false
    private var whaleCooldown: CGFloat = 14.0
    private var whaleX: CGFloat = -180
    private var whaleY: CGFloat = 0
    private var whaleDir: CGFloat = 1
    private var whalePhase: CGFloat = 0
    private var whaleDustAcc: CGFloat = 0
    private var lastTrailMouse = CGPoint.zero
    private var constellationAcc: CGFloat = 0
    private var idlePollAcc: CGFloat = 0
    private var cachedIdleSec: Double = 0
    private(set) var idleBoost: CGFloat = 0

    func install(in world: DesktopWorld) {
        // 前景层仅承载流星与星尘（以及小精灵）；天空背景层（极夜底色、星河、极光幕、繁星、弯月、星鲸）
        // 挂载到桌面壁纸层 backdropRoot（位于所有软件窗口与菜单栏之后），彻底不干扰应用背景色。
        root.zPosition = -2.5
        if root.parent == nil { world.world.addChild(root) }

        skyRoot.zPosition = -3.0
        let skyHost = world.backdropRoot ?? world.world
        if skyRoot.parent !== skyHost {
            skyRoot.removeFromParent()
            skyHost.addChild(skyRoot)
        }

        starTex = Self.makeStarTexture()
        meteorTex = Self.makeMeteorTexture()

        polarBackdropNode.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        polarBackdropNode.zPosition = 0.0
        polarBackdropNode.blendMode = .alpha
        polarBackdropNode.isHidden = (world.backdropRoot == nil)

        milkyWayNode.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        milkyWayNode.zPosition = 0.05
        milkyWayNode.blendMode = .add

        setupCurtain(in: world)
        starLayer.zPosition = 0.2
        constellationNode.zPosition = 0.35
        constellationNode.strokeColor = NSColor(calibratedRed: 0.74, green: 0.92, blue: 1.0, alpha: 0.18)
        constellationNode.lineWidth = 0.55
        constellationNode.glowWidth = 0.0
        constellationNode.lineCap = .round
        constellationNode.lineJoin = .round
        constellationNode.blendMode = .add

        moonNode.zPosition = 0.6
        moonNode.blendMode = .add
        moonNode.texture = Self.makeMoonTexture(phase: Self.lunarPhase())
        moonNode.size = CGSize(width: 64, height: 64)

        whaleRoot.zPosition = 0.8
        setupWhale()

        meteorLayer.zPosition = 1.4
        dustLayer.zPosition = 1.6

        if polarBackdropNode.parent == nil { skyRoot.addChild(polarBackdropNode) }
        if milkyWayNode.parent == nil { skyRoot.addChild(milkyWayNode) }
        if curtainNode.parent == nil { skyRoot.addChild(curtainNode) }
        if starLayer.parent == nil { skyRoot.addChild(starLayer) }
        if constellationNode.parent == nil { skyRoot.addChild(constellationNode) }
        if moonNode.parent == nil { skyRoot.addChild(moonNode) }
        if whaleRoot.parent == nil { skyRoot.addChild(whaleRoot) }
        if meteorLayer.parent == nil { root.addChild(meteorLayer) }
        if dustLayer.parent == nil { root.addChild(dustLayer) }

        world.preparePrecipitation(theme)
        world.layoutNightSky()
        resize(in: world)
    }

    func resize(in world: DesktopWorld) {
        let size = world.size
        guard size.width > 10, size.height > 10 else { return }
        layoutPolarBackdrop(size: size, hasBackdrop: world.backdropRoot != nil)
        layoutMilkyWay(size: size)
        layoutCurtain(size: size)
        rebuildStars(size: size)
        moonNode.position = CGPoint(x: size.width - max(84, size.width * 0.09),
                                    y: size.height - max(58, size.height * 0.078))
    }

    func step(in world: DesktopWorld, dt: CGFloat) {
        let size = world.size
        guard size.width > 10, size.height > 10 else { return }
        let lowPower = Cfg.saveBattery
        auroraTime += dt * max(0.1, Cfg.auroraSpeed)

        // 1. 空闲星海漫游（25 秒无操作后平滑舒展极光与星河）
        if Cfg.auroraIdle && !world.hasFullscreenApp {
            idlePollAcc += dt
            if idlePollAcc >= 0.35 {
                idlePollAcc = 0
                cachedIdleSec = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
            }
            let targetIdle: CGFloat = cachedIdleSec > 25.0 ? min(1.0, CGFloat((cachedIdleSec - 25.0) / 18.0)) : 0
            let rate: CGFloat = targetIdle > idleBoost ? 0.35 : 1.8
            idleBoost += (targetIdle - idleBoost) * min(1.0, dt * rate)
        } else {
            idleBoost = max(0, idleBoost - dt * 2.0)
        }

        // 2. 更新 GLSL 极光光幕（配色、高度、亮度、流动时间）
        layoutCurtain(size: size)
        uPhase.floatValue = Float(auroraTime)
        let effBright = min(1.0, Cfg.auroraBrightness + idleBoost * 0.22)
        uBrightness.floatValue = Float(effBright)
        uQuality.floatValue = lowPower ? 0.5 : 1.0
        uAspect.floatValue = Float(size.width / max(1.0, size.height))
        uStars.floatValue = Float(min(1.0, Cfg.auroraStars + idleBoost * 0.25))
        let pal = Self.paletteColors(index: Cfg.auroraPalette, time: auroraTime)
        uC1.vectorFloat3Value = pal.0
        uC2.vectorFloat3Value = pal.1
        uC3.vectorFloat3Value = pal.2
        curtainNode.isHidden = effBright <= 0.01 && Cfg.auroraStars <= 0.01

        // 3. 天文摄影级星河层 + 闪烁星空 + 鼠标悬停极细星图连线
        let starDensity = min(1.0, Cfg.auroraStars + idleBoost * 0.25)
        milkyWayNode.isHidden = starDensity <= 0.01
        if !milkyWayNode.isHidden {
            milkyWayNode.alpha = (0.18 + 0.72 * starDensity) * (0.94 + 0.06 * sin(world.t * 0.35))
        }
        let starStride = lowPower ? 2 : 1
        for (i, s) in stars.enumerated() {
            if starDensity <= 0.005 || (starStride == 2 && i % 2 == 1) || s.threshold >= starDensity {
                s.node.isHidden = true
                continue
            }
            s.node.isHidden = false
            let tw = 0.52 + 0.48 * sin(world.t * s.freq + s.phase)
            s.node.alpha = s.baseAlpha * tw * (0.65 + 0.35 * starDensity)
        }
        constellationAcc += dt
        if constellationAcc >= (lowPower ? 0.16 : 0.08) {
            constellationAcc = 0
            updateConstellation(mouse: world.localMouse, starDensity: starDensity)
        }

        // 4. 月亮与真实月相
        moonNode.isHidden = !Cfg.auroraMoon
        if Cfg.auroraMoon {
            moonNode.alpha = 0.84 + 0.08 * sin(world.t * 0.7)
        }

        // 5. 流星与流星雨
        stepMeteors(dt: dt, size: size, lowPower: lowPower)

        // 6. 星鲸彩蛋
        stepWhale(dt: dt, size: size, lowPower: lowPower)

        // 7. 鼠标星尘轨迹
        stepMouseTrails(dt: dt, mouse: world.localMouse, lowPower: lowPower)

        // 8. 极夜桌面伙伴（复用统一运动 + 极夜世界深度联动：流星许愿 / 仰望星鲸 / 追接星尘 / 极光挂饰共鸣）
        if Cfg.auroraBuddies && !world.hiddenForFullscreen {
            world.stepUmbrellaWalkers(dt, waterLevel: 0)
            stepCompanionReactions(in: world, dt: dt, palette: pal)
        }
    }

    func detach(from world: DesktopWorld) {
        clearDynamicEffects()
        stars.removeAll()
        starLayer.removeAllChildren()
        companionReactCooldown.removeAll()
        skyRoot.removeFromParent()
        root.removeFromParent()
    }

    /// 用户刚打开星鲸开关时立即召唤，给予即时视觉反馈
    func summonWhaleSoon() {
        if !whaleActive { whaleCooldown = min(whaleCooldown, 0.25) }
    }

    /// 用户调高流星频率时缩短等待冷却，立即能看到流星划落
    func nudgeMeteorSoon() {
        if Cfg.auroraMeteorRate > 0.01 { meteorCooldown = min(meteorCooldown, 1.0) }
    }

    /// 召唤一场璀璨流星雨（即使关闭自动流星也立即可触发，并引发地面小精灵全员抬头许愿雀跃）
    func triggerShower(in world: DesktopWorld) {
        world.boostFocusVisibility(seconds: 5.5)
        let burst = Cfg.saveBattery ? 6 : 11
        showerRemaining += burst
        showerGap = 0
        spawnMeteor(size: world.size, kind: .fireball)
        spawnMeteor(size: world.size, kind: .standard)
        reactCompanionsToShower(in: world)
    }

    // MARK: - 极夜星河 × 桌面伙伴联动

    private func reactCompanionsToShower(in world: DesktopWorld) {
        guard Cfg.auroraBuddies, !world.hiddenForFullscreen else { return }
        let skyFocusX = activeMeteors.first?.pos.x ?? world.size.width * 0.55
        for u in world.umbrellaWalkers where !u.dragging && !u.gliding && !u.root.isHidden {
            u.dir = skyFocusX >= u.x ? 1 : -1
            if u.hopY < 4 && u.hopVy <= 0 {
                u.hopVy = rnd(120, 165)
                u.squash = 0.20
            }
            u.behavior = .waveAtYou(remaining: rnd(1.8, 2.8), duration: 2.4)
            u.behaviorCooldown = rnd(2.2, 3.6)
            companionReactCooldown[u.id] = 4.5
            companionReactionCountForTest += 1
            world.spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66),
                                  symbols: ["🌠", "✨", "⭐", "💫"], allowInLowPower: true)
            for _ in 0..<4 {
                spawnDust(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + rnd(34, 56)),
                          vel: CGVector(dx: rnd(-24, 24), dy: rnd(26, 62)),
                          color: NSColor(calibratedRed: 1.0, green: 0.88, blue: 0.45, alpha: 1),
                          size: rnd(3.2, 5.4), life: rnd(0.55, 0.95))
            }
        }
    }

    private func stepCompanionReactions(in world: DesktopWorld, dt: CGFloat,
                                        palette: (vector_float3, vector_float3, vector_float3)) {
        let walkers = world.umbrellaWalkers
        guard !walkers.isEmpty else { return }
        // 冷却递减
        for (id, cd) in companionReactCooldown {
            let next = cd - dt
            if next <= 0 { companionReactCooldown.removeValue(forKey: id) }
            else { companionReactCooldown[id] = next }
        }

        // 1. 极光色同步脉动挂饰（让伙伴与当前极光配色产生实时视觉共鸣）
        let charmTint = NSColor(calibratedRed: CGFloat(palette.0.x),
                                green: CGFloat(palette.0.y),
                                blue: CGFloat(palette.0.z), alpha: 1.0)
        let pulse = 0.86 + 0.14 * sin(world.t * 2.6)
        for u in walkers {
            if let charm = u.auroraAccessory {
                charm.color = charmTint
                charm.colorBlendFactor = 0.55
                charm.alpha = pulse
            }
        }

        // 2. 追逐鼠标星尘：当星尘落到伙伴附近时，好奇的小精灵会冲过去扑接并溅出星花！
        if Cfg.auroraTrails && !dustMotes.isEmpty {
            for u in walkers where !u.dragging && !u.gliding && !u.root.isHidden {
                guard (companionReactCooldown[u.id] ?? 0) <= 0 else { continue }
                var nearestIdx: Int?
                var nearestDist: CGFloat = 190
                for (idx, mote) in dustMotes.enumerated() {
                    let p = mote.node.position
                    guard p.y <= u.y + 150 else { continue }
                    let d = hypot(p.x - u.x, p.y - (u.y + 32))
                    if d < nearestDist {
                        nearestDist = d
                        nearestIdx = idx
                    }
                }
                guard let idx = nearestIdx else { continue }
                let target = dustMotes[idx].node.position
                u.dir = target.x >= u.x ? 1 : -1
                if nearestDist < 58 {
                    // 扑接成功：起跳 + 迸发 5 颗星光 + 开心表情
                    if u.hopY < 4 && u.hopVy <= 0 {
                        u.hopVy = rnd(115, 148)
                        u.squash = 0.18
                    }
                    companionReactCooldown[u.id] = rnd(2.2, 3.6)
                    companionReactionCountForTest += 1
                    world.spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 64),
                                          symbols: ["✨", "⭐", "💛"], allowInLowPower: true)
                    for k in 0..<5 {
                        let ang = CGFloat(k) * (.pi * 2 / 5) + rnd(-0.2, 0.2)
                        spawnDust(at: CGPoint(x: u.x, y: u.y + 42),
                                  vel: CGVector(dx: cos(ang) * rnd(32, 62), dy: sin(ang) * rnd(24, 58) + 18),
                                  color: charmTint, size: rnd(3.2, 5.2), life: rnd(0.42, 0.72))
                    }
                } else if case .walk = u.behavior {
                    u.behavior = .dashBurst(remaining: 0.75)
                    u.behaviorCooldown = 1.6
                    companionReactCooldown[u.id] = 1.4
                    companionReactionCountForTest += 1
                }
            }
        }

        // 3. 仰望星鲸：星鲸从头顶游过时，正下方的伙伴停下转头仰望并冒出惊叹星泡
        if whaleActive && !whaleRoot.isHidden {
            for u in walkers where !u.dragging && !u.gliding && !u.root.isHidden {
                guard (companionReactCooldown[u.id] ?? 0) <= 0 else { continue }
                if abs(u.x - whaleX) < 175 {
                    u.dir = whaleX >= u.x ? 1 : -1
                    u.behavior = .waveAtYou(remaining: 2.1, duration: 2.1)
                    u.behaviorCooldown = rnd(3.0, 4.5)
                    companionReactCooldown[u.id] = rnd(7.5, 12.0)
                    companionReactionCountForTest += 1
                    world.spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66),
                                          symbols: ["🐋", "✨", "💙"], allowInLowPower: true)
                    spawnDust(at: CGPoint(x: u.x, y: u.y + 48),
                              vel: CGVector(dx: rnd(-12, 12), dy: rnd(28, 52)),
                              color: NSColor(calibratedRed: 0.45, green: 0.94, blue: 1.0, alpha: 1),
                              size: 4.8, life: 0.95)
                }
            }
        }

        // 4. 偶发自然流星划落：最近的 1 位伙伴抬头仰望许愿
        if let meteor = activeMeteors.first, meteor.age < 0.25 {
            if let watcher = walkers
                .filter({ !$0.dragging && !$0.gliding && !$0.root.isHidden && (companionReactCooldown[$0.id] ?? 0) <= 0 })
                .min(by: { abs($0.x - meteor.pos.x) < abs($1.x - meteor.pos.x) }) {
                watcher.dir = meteor.pos.x >= watcher.x ? 1 : -1
                if watcher.hopY < 4 && watcher.hopVy <= 0 {
                    watcher.hopVy = rnd(95, 130)
                    watcher.squash = 0.15
                }
                watcher.behavior = .waveAtYou(remaining: 1.6, duration: 1.6)
                watcher.behaviorCooldown = rnd(2.4, 3.8)
                companionReactCooldown[watcher.id] = rnd(6.0, 10.0)
                companionReactionCountForTest += 1
                world.spawnBuddyEmote(at: CGPoint(x: watcher.x, y: watcher.y + 64),
                                      symbols: meteor.isGold ? ["🌟", "💫", "✨"] : ["🌠", "✨"],
                                      allowInLowPower: true)
            }
        }
    }

    // MARK: - 极光 GLSL 着色器

    private static func makeUnitTexture() -> SKTexture {
        let img = NSImage(size: NSSize(width: 4, height: 4), flipped: false) { r in
            NSColor.white.setFill()
            r.fill()
            return true
        }
        return SKTexture(image: img)
    }

    private func setupCurtain(in world: DesktopWorld) {
        guard curtainShader == nil else { return }
        // Pure ASCII GLSL ES 1.00:
        // Zero-grain analytical 3D-perspective multi-sheet silk Aurora Borealis curtains.
        // Smooth, sharp vertical geomagnetic filaments + authentic lower nitrogen pink-emerald rim,
        // zero raymarch banding and identical visual crispness in normal & low-power modes.
        let src = """
        float hash11(float p) {
            p = fract(p * 0.1031);
            p *= p + 33.33;
            p *= p + p;
            return fract(p);
        }
        float noise1(float x) {
            float i = floor(x);
            float f = fract(x);
            float u = f * f * (3.0 - 2.0 * f);
            return mix(hash11(i), hash11(i + 1.0), u);
        }
        float fbm1(float x) {
            float v = 0.0;
            float a = 0.5;
            for (int k = 0; k < 4; k++) {
                v += a * noise1(x);
                x = x * 2.06 + 13.71;
                a *= 0.5;
            }
            return v;
        }
        vec4 silkCurtain(vec2 uv, float aspect, float t, float baseY, float amp, float scaleX, float phase, float tilt, float depth, vec3 c1, vec3 c2, vec3 c3) {
            // Perspective convergence toward magnetic zenith above the screen top
            float sx = (uv.x - 0.5) * aspect * (0.78 + depth * 0.34);
            float s = sx * (1.0 - (1.0 - uv.y) * (0.14 + depth * 0.06));
            float drift = t * (0.22 - depth * 0.05) + phase;

            // Domain-warped organic sweeping S-ribbon fold (drapes gracefully in 3D space)
            float warp = (fbm1(s * (1.15 * scaleX) + drift * 0.45 + phase) - 0.5) * 0.35;
            float sp = s + warp;
            float curve = baseY
                        + sin(sp * (2.1 * scaleX) + drift * 0.85) * amp
                        + cos(sp * (3.8 * scaleX) - drift * 0.62 + phase * 1.4) * (amp * 0.44)
                        + (fbm1(sp * (1.8 * scaleX) - drift * 0.35 + phase * 2.1) - 0.5) * (amp * 0.72);
            // Gentle natural arch so the curtain hugs the upper sky gracefully
            curve += 0.045 * sx * sx;
            float dy = uv.y - curve;

            // Purely vertical geomagnetic field-line filaments (zero horizontal scanlines or noise grain)
            float rayCoord = sp + dy * tilt;
            float fold = fbm1(rayCoord * (2.4 * scaleX) + drift * 0.52 + phase * 1.9);
            float midRay = noise1(rayCoord * (11.5 * scaleX) - drift * 0.95 + phase * 3.7);
            float fineRay = noise1(rayCoord * (29.0 * scaleX) + drift * 1.45 + phase * 6.3);
            float shimmer = 0.72 + 0.28 * sin(rayCoord * (18.0 * scaleX) - drift * 2.6 + fold * 4.5);

            float pMid = pow(clamp(midRay, 0.0, 1.0), 1.85);
            float pFine = pow(clamp(fineRay, 0.0, 1.0), 2.45);
            float rays = (0.06 + 0.42 * fold + 0.92 * pMid + 0.62 * pFine) * shimmer;

            // Bright plasma strands soar high and feathery toward the top; dim gaps fade quickly
            float reach = 1.05 + 2.65 * (1.0 - clamp(pMid * 0.60 + pFine * 0.25 + fold * 0.15, 0.0, 1.0));
            float envUp = exp(-max(dy, 0.0) * reach);
            float envDown = exp(min(dy, 0.0) * 26.0);
            float env = dy >= 0.0 ? envUp : envDown;

            // Razor-delicate luminous lower plasma hem (sharpest ionization boundary at ~100km altitude)
            float hem = exp(-dy * dy * 420.0) * (0.28 + 0.98 * pMid) * smoothstep(0.18, 0.74, fold);

            // Large-scale horizontal breathing pockets so ribbons organically open up starry dark sky
            float pocket = smoothstep(0.24, 0.78, fbm1(s * 1.05 - t * 0.07 + phase * 2.9));
            float density = (env * rays * 0.78 + hem * 0.72) * pocket * (1.0 - depth * 0.26);

            // Physical altitude color ramp:
            // subtle pink-magenta nitrogen fringe right at hottest lower edge -> electric emerald -> aqua -> deep violet crown
            float hGrad = clamp(dy * 1.95, 0.0, 1.0);
            vec3 col = mix(c1, c2, smoothstep(0.06, 0.44, hGrad));
            col = mix(col, c3, smoothstep(0.32, 0.88, hGrad));
            float lowerFringe = exp(-(dy + 0.014) * (dy + 0.014) * 900.0) * smoothstep(0.45, 0.88, pMid) * pocket;
            col = mix(col, vec3(1.0, 0.28, 0.68), lowerFringe * 0.34);
            col += vec3(0.18, 0.32, 0.24) * hem * 0.36;
            return vec4(col * density, density);
        }
        void main() {
            vec2 uv = v_tex_coord;
            float t = u_phase * 1.10;
            float asp = max(1.0, u_aspect);

            // 4 overlapping translucent 3D silk curtains (3 in low-power: equally smooth, zero grain)
            vec4 s0 = silkCurtain(uv, asp, t,        0.38, 0.12, 1.00, 0.4,  0.11, 0.00, u_c1, u_c2, u_c3);
            vec4 s1 = silkCurtain(uv, asp, t * 0.88, 0.50, 0.13, 0.82, 2.6, -0.08, 0.33, u_c1, u_c2, u_c3);
            vec4 s2 = silkCurtain(uv, asp, t * 0.74, 0.62, 0.11, 1.24, 4.9,  0.07, 0.66, u_c1, u_c2, u_c3);
            vec4 s3 = vec4(0.0);
            if (u_quality >= 0.7) {
                s3 = silkCurtain(uv, asp, t * 0.60, 0.72, 0.09, 1.48, 7.1, -0.05, 0.95, u_c1, u_c2, u_c3);
            }

            vec3 aurCol = s0.rgb * 0.76 + s1.rgb * 0.58 + s2.rgb * 0.44 + s3.rgb * 0.32;
            float aurDens = s0.a * 0.64 + s1.a * 0.48 + s2.a * 0.36 + s3.a * 0.26;

            // Perceptual brightness gain + silky HDR roll-off
            float brightGain = pow(max(u_brightness, 0.0), 0.72);
            aurCol *= brightGain * 1.45;
            aurCol = aurCol / (vec3(1.0) + aurCol * 0.38);

            // Seamless atmospheric fade at bottom & screen sides; top edge streams freely into menu bar
            float bottomFade = pow(smoothstep(0.0, 0.34, uv.y), 1.35);
            float sideFade = smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x);
            float edgeMask = bottomFade * sideFade;

            vec3 finalCol = aurCol * edgeMask;
            float finalAlpha = clamp(aurDens * brightGain * edgeMask, 0.0, 0.86);
            gl_FragColor = vec4(finalCol, finalAlpha);
        }
        """
        let shader = SKShader(source: src, uniforms: [uPhase, uBrightness, uQuality, uAspect, uStars, uC1, uC2, uC3])
        curtainShader = shader
        curtainNode.texture = Self.makeUnitTexture()
        curtainNode.color = .clear
        curtainNode.shader = shader
        curtainNode.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        curtainNode.zPosition = 0.12
        curtainNode.blendMode = .add
    }

    /// 桌面壁纸层专属的深邃极夜天幕底色（仅挂载在壁纸层时显示，让亮色壁纸顶部也能自然过渡成高对比深空，不触碰任何软件窗口）
    private func layoutPolarBackdrop(size: CGSize, hasBackdrop: Bool) {
        polarBackdropNode.isHidden = !hasBackdrop
        guard hasBackdrop else { return }
        let bandH = max(260, size.height * 0.62)
        if polarBackdropNode.texture == nil {
            let img = NSImage(size: NSSize(width: 8, height: 256), flipped: false) { r in
                guard let ctx = NSGraphicsContext.current?.cgContext,
                      let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                        CGColor(red: 0.02, green: 0.04, blue: 0.11, alpha: 0.00),
                        CGColor(red: 0.02, green: 0.04, blue: 0.12, alpha: 0.34),
                        CGColor(red: 0.02, green: 0.05, blue: 0.14, alpha: 0.66),
                        CGColor(red: 0.01, green: 0.03, blue: 0.09, alpha: 0.78),
                      ] as CFArray, locations: [0.0, 0.38, 0.74, 1.0]) else { return false }
                ctx.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: r.height), options: [])
                return true
            }
            polarBackdropNode.texture = SKTexture(image: img)
        }
        polarBackdropNode.size = CGSize(width: size.width, height: bandH)
        polarBackdropNode.position = CGPoint(x: size.width * 0.5, y: size.height)
    }

    private func layoutMilkyWay(size: CGSize) {
        let bandH = max(210, size.height * 0.42)
        let targetSize = CGSize(width: size.width, height: bandH)
        milkyWayNode.size = targetSize
        milkyWayNode.position = CGPoint(x: size.width * 0.5, y: size.height)
        if abs(milkyWayBakedSize.width - targetSize.width) > 24 || abs(milkyWayBakedSize.height - targetSize.height) > 24 {
            milkyWayBakedSize = targetSize
            milkyWayNode.texture = Self.makeMilkyWayTexture(size: targetSize)
        }
    }

    private func layoutCurtain(size: CGSize) {
        // 10% -> 顶部精致天际带(~21%)，40% 默认 -> 优雅高空(~38%)，100% -> 壮丽全景极光(~74%)
        let raw = min(1.0, max(0.1, Cfg.auroraHeight + idleBoost * 0.25))
        let frac = min(0.80, 0.15 + raw * 0.59)
        let h = max(165, size.height * frac)
        curtainNode.size = CGSize(width: size.width, height: h)
        curtainNode.position = CGPoint(x: size.width * 0.5, y: size.height)
    }

    static func paletteColors(index: Int, time: CGFloat) -> (vector_float3, vector_float3, vector_float3) {
        let palettes: [(vector_float3, vector_float3, vector_float3)] = [
            // 0 翡翠之夜
            (vector_float3(0.16, 0.96, 0.64), vector_float3(0.22, 0.76, 0.98), vector_float3(0.46, 0.32, 0.96)),
            // 1 银河幻境
            (vector_float3(0.56, 0.34, 0.98), vector_float3(0.88, 0.42, 0.86), vector_float3(0.28, 0.52, 0.98)),
            // 2 冰岛之冬
            (vector_float3(0.32, 0.84, 1.00), vector_float3(0.76, 0.94, 1.00), vector_float3(0.54, 0.46, 0.96)),
            // 3 玫瑰星云
            (vector_float3(1.00, 0.44, 0.72), vector_float3(1.00, 0.66, 0.48), vector_float3(0.68, 0.38, 0.96)),
        ]
        if (0..<palettes.count).contains(index) { return palettes[index] }
        // 4 极夜奇迹：4 套主题平滑演化循环（约每 7 秒自然过渡一套配色）
        let cycle = (time * 0.14).truncatingRemainder(dividingBy: CGFloat(palettes.count))
        let idxA = Int(floor(cycle)) % palettes.count
        let idxB = (idxA + 1) % palettes.count
        let frac = Float(cycle - floor(cycle))
        func mix(_ a: vector_float3, _ b: vector_float3, _ t: Float) -> vector_float3 {
            a + (b - a) * t
        }
        let a = palettes[idxA], b = palettes[idxB]
        return (mix(a.0, b.0, frac), mix(a.1, b.1, frac), mix(a.2, b.2, frac))
    }

    // MARK: - 星空与悬停星座

    private func rebuildStars(size: CGSize) {
        starLayer.removeAllChildren()
        stars.removeAll()
        guard let tex = starTex else { return }
        let tints: [NSColor] = [
            .white,
            NSColor(calibratedRed: 0.78, green: 0.93, blue: 1.0, alpha: 1),
            NSColor(calibratedRed: 1.0, green: 0.94, blue: 0.76, alpha: 1),
            NSColor(calibratedRed: 0.86, green: 0.80, blue: 1.0, alpha: 1),
        ]
        let total = 88
        for i in 0..<total {
            let x = rnd(18, max(20, size.width - 18))
            // 上方高空星域更密集（真实星空景深），保持下方工作区清澈
            let yBias = 1.0 - pow(CGFloat.random(in: 0...1), 2.15) * 0.58
            let y = size.height * yBias
            let bright = (i % 7 == 0)
            let s: CGFloat = bright ? rnd(5.2, 7.6) : rnd(2.2, 4.0)
            let node = SKSpriteNode(texture: tex, size: CGSize(width: s, height: s))
            node.position = CGPoint(x: x, y: y)
            node.color = tints[i % tints.count]
            node.colorBlendFactor = 1.0
            node.blendMode = .add
            starLayer.addChild(node)
            stars.append(Star(
                node: node, baseX: x, baseY: y,
                phase: rnd(0, 6.28), freq: rnd(1.2, 3.4),
                baseAlpha: bright ? rnd(0.68, 0.96) : rnd(0.35, 0.70),
                threshold: CGFloat(i) / CGFloat(total),
                isBright: bright
            ))
        }
    }

    private func updateConstellation(mouse: CGPoint, starDensity: CGFloat) {
        guard starDensity > 0.05 else {
            constellationNode.path = nil
            return
        }
        var near: [CGPoint] = []
        for s in stars where s.isBright && !s.node.isHidden {
            if hypot(s.baseX - mouse.x, s.baseY - mouse.y) < 155 {
                near.append(CGPoint(x: s.baseX, y: s.baseY))
                if near.count >= 6 { break }
            }
        }
        guard near.count >= 3 else {
            constellationNode.path = nil
            return
        }
        // 只按最近邻顺序连成优雅星图折线，绝不画杂乱或孤立的一根粗灰棍
        let ordered = near.sorted { $0.x < $1.x }
        let path = CGMutablePath()
        for i in 0..<(ordered.count - 1) {
            if hypot(ordered[i].x - ordered[i + 1].x, ordered[i].y - ordered[i + 1].y) < 165 {
                path.move(to: ordered[i])
                path.addLine(to: ordered[i + 1])
            }
        }
        constellationNode.path = path
    }

    // MARK: - 流星与流星雨

    private enum MeteorKind { case standard, fireball, wishing }

    private func stepMeteors(dt: CGFloat, size: CGSize, lowPower: Bool) {
        if showerRemaining > 0 {
            showerGap -= dt
            if showerGap <= 0 {
                showerRemaining -= 1
                showerGap = rnd(0.14, 0.36)
                let kind: MeteorKind = (showerRemaining == 0 && CGFloat.random(in: 0...1) < 0.35) ? .wishing
                    : (CGFloat.random(in: 0...1) < 0.22 ? .fireball : .standard)
                spawnMeteor(size: size, kind: kind)
            }
        }

        let rate = Cfg.auroraMeteorRate + idleBoost * 0.65
        if rate > 0.01 {
            meteorCooldown -= dt * rate
            if meteorCooldown <= 0 {
                meteorCooldown = rnd(3.2, 8.5)
                let roll = CGFloat.random(in: 0...1)
                if roll < 0.08 {
                    spawnMeteor(size: size, kind: .wishing)
                } else if roll < 0.24 {
                    spawnMeteor(size: size, kind: .fireball)
                } else if roll < 0.44 {
                    // 双子流星
                    spawnMeteor(size: size, kind: .standard)
                    showerRemaining += 1
                    showerGap = 0.22
                } else {
                    spawnMeteor(size: size, kind: .standard)
                }
            }
        }

        for i in activeMeteors.indices.reversed() {
            let m = activeMeteors[i]
            m.age += dt
            let p = m.age / m.duration
            if p >= 1.0 {
                m.root.removeFromParent()
                activeMeteors.remove(at: i)
                continue
            }
            m.pos.x += m.vel.dx * dt
            m.pos.y += m.vel.dy * dt
            m.root.position = m.pos
            let fadeIn = min(1.0, p / 0.14)
            let fadeOut = max(0.0, 1.0 - max(0, (p - 0.55) / 0.45))
            m.root.alpha = fadeIn * fadeOut
            if !lowPower {
                m.sparkAcc += dt
                if m.sparkAcc >= 0.045 {
                    m.sparkAcc = 0
                    spawnDust(at: m.pos,
                              vel: CGVector(dx: rnd(-18, 18), dy: rnd(-26, 8)),
                              color: m.isGold ? NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.42, alpha: 1) : .white,
                              size: rnd(2.8, 5.2), life: rnd(0.32, 0.58))
                }
            }
        }
    }

    private func spawnMeteor(size: CGSize, kind: MeteorKind) {
        guard let tex = meteorTex else { return }
        let startX = rnd(size.width * 0.14, size.width * 0.94)
        let startY = rnd(size.height * 0.66, size.height * 0.97)
        let angle = rnd(-2.62, -2.26)   // 自右上向左下优雅划落
        let speed: CGFloat = kind == .fireball ? rnd(620, 820) : rnd(440, 620)
        let vel = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
        let dur: CGFloat = kind == .fireball ? rnd(0.85, 1.15) : rnd(0.55, 0.88)

        let m = Meteor(pos: CGPoint(x: startX, y: startY), vel: vel, duration: dur, isGold: kind == .wishing)
        let tailLen: CGFloat = kind == .fireball ? 155 : (kind == .wishing ? 130 : 96)
        let tailH: CGFloat = kind == .fireball ? 4.2 : 2.6
        let tail = SKSpriteNode(texture: tex, size: CGSize(width: tailLen, height: tailH))
        tail.anchorPoint = CGPoint(x: 1.0, y: 0.5)
        tail.blendMode = .add
        tail.color = kind == .wishing
            ? NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.36, alpha: 1)
            : (kind == .fireball
                ? NSColor(calibratedRed: 0.72, green: 0.98, blue: 1.0, alpha: 1)
                : NSColor(calibratedRed: 0.88, green: 0.95, blue: 1.0, alpha: 1))
        tail.colorBlendFactor = 0.85
        m.root.addChild(tail)
        m.root.zRotation = atan2(vel.dy, vel.dx)
        m.root.position = m.pos
        m.root.alpha = 0
        meteorLayer.addChild(m.root)
        activeMeteors.append(m)
    }

    // MARK: - 星鲸彩蛋

    private func setupWhale() {
        let (bodyTex, tailTex) = Self.makeStarWhaleTextures()
        let body = SKSpriteNode(texture: bodyTex, size: CGSize(width: 118, height: 56))
        body.blendMode = .add
        body.alpha = 0.54
        let tail = SKSpriteNode(texture: tailTex, size: CGSize(width: 42, height: 38))
        tail.anchorPoint = CGPoint(x: 0.88, y: 0.5)
        tail.position = CGPoint(x: -42, y: -1)
        tail.blendMode = .add
        tail.alpha = 0.50
        whaleRoot.addChild(tail)
        whaleRoot.addChild(body)
        whaleRoot.isHidden = true
        whaleBody = body
        whaleTail = tail
    }

    private func stepWhale(dt: CGFloat, size: CGSize, lowPower: Bool) {
        guard Cfg.auroraWhale else {
            whaleRoot.isHidden = true
            whaleActive = false
            return
        }
        if !whaleActive {
            whaleCooldown -= dt * (1.0 + idleBoost * 1.4)
            if whaleCooldown <= 0 {
                whaleActive = true
                whaleDir = Bool.random() ? 1 : -1
                whaleX = whaleDir > 0 ? -90 : (size.width + 90)
                // 高空极光层巡游（屏幕顶部 8%~20% 区域，不穿过下方正文）
                whaleY = rnd(size.height * 0.80, size.height * 0.92)
                whalePhase = rnd(0, 6.28)
                whaleRoot.xScale = whaleDir
                whaleRoot.isHidden = false
            }
            return
        }
        whalePhase += dt * 1.75
        whaleX += whaleDir * 34.0 * dt
        let y = whaleY + sin(whalePhase) * 10.0
        whaleRoot.position = CGPoint(x: whaleX, y: y)
        whaleRoot.zRotation = cos(whalePhase) * 0.05 * whaleDir
        whaleTail?.zRotation = sin(whalePhase * 2.0) * 0.20
        whaleRoot.alpha = 0.42 + 0.14 * sin(whalePhase * 0.7) + idleBoost * 0.16
        if !lowPower {
            whaleDustAcc += dt
            if whaleDustAcc >= 0.18 {
                whaleDustAcc = 0
                spawnDust(at: CGPoint(x: whaleX - whaleDir * 52, y: y + rnd(-8, 8)),
                          vel: CGVector(dx: -whaleDir * rnd(8, 22), dy: rnd(-8, 12)),
                          color: NSColor(calibratedRed: 0.54, green: 0.96, blue: 0.92, alpha: 1),
                          size: rnd(3.5, 6.5), life: rnd(0.8, 1.4))
            }
        }
        if (whaleDir > 0 && whaleX > size.width + 110) || (whaleDir < 0 && whaleX < -110) {
            whaleActive = false
            whaleRoot.isHidden = true
            whaleCooldown = rnd(24.0, 48.0)
        }
    }

    // MARK: - 鼠标星尘与粒子池

    private func stepMouseTrails(dt: CGFloat, mouse: CGPoint, lowPower: Bool) {
        if Cfg.auroraTrails {
            let minDist: CGFloat = lowPower ? 26 : 13
            let maxCount = lowPower ? 18 : 36
            let dist = hypot(mouse.x - lastTrailMouse.x, mouse.y - lastTrailMouse.y)
            if dist > minDist && dist < 420 && dustMotes.count < maxCount {
                spawnDust(at: CGPoint(x: mouse.x + rnd(-4, 4), y: mouse.y + rnd(-4, 4)),
                          vel: CGVector(dx: rnd(-14, 14), dy: rnd(-20, 10)),
                          color: AmbientTheme.aurora.accentColor,
                          size: rnd(3.8, 6.6), life: rnd(0.45, 0.85))
                lastTrailMouse = mouse
            } else if dist >= 420 {
                lastTrailMouse = mouse
            }
        }
        for i in dustMotes.indices.reversed() {
            let d = dustMotes[i]
            d.age += dt
            let p = d.age / d.life
            if p >= 1.0 {
                d.node.isHidden = true
                dustPool.append(d.node)
                dustMotes.swapAt(i, dustMotes.count - 1)
                dustMotes.removeLast()
            } else {
                d.node.position.x += d.vel.dx * dt
                d.node.position.y += d.vel.dy * dt
                d.node.alpha = (1.0 - p) * 0.85
                let sc = 1.0 - p * 0.55
                d.node.xScale = sc; d.node.yScale = sc
            }
        }
    }

    private func spawnDust(at pt: CGPoint, vel: CGVector, color: NSColor, size: CGFloat, life: CGFloat) {
        guard dustMotes.count < 36, let tex = starTex else { return }
        let node: SKSpriteNode
        if let reused = dustPool.popLast() {
            node = reused
            node.isHidden = false
        } else {
            node = SKSpriteNode(texture: tex)
            node.blendMode = .add
            dustLayer.addChild(node)
        }
        node.size = CGSize(width: size, height: size)
        node.position = pt
        node.color = color
        node.colorBlendFactor = 1.0
        node.alpha = 0.85
        node.xScale = 1; node.yScale = 1
        dustMotes.append(Stardust(node: node, vel: vel, life: life))
    }

    private func clearDynamicEffects() {
        for m in activeMeteors { m.root.removeFromParent() }
        activeMeteors.removeAll()
        for d in dustMotes { d.node.removeFromParent() }
        dustMotes.removeAll()
        for p in dustPool { p.removeFromParent() }
        dustPool.removeAll()
        constellationNode.path = nil
        whaleActive = false
        whaleRoot.isHidden = true
        showerRemaining = 0
    }

    // MARK: - 真实月相 & 纹理烘焙

    /// 返回当前阴历月相进度（0.0 = 新月，0.5 = 满月，1.0 = 下次新月）
    static func lunarPhase(date: Date = Date()) -> CGFloat {
        // 参考已知新月：2000-01-06 18:14 UTC
        let refNewMoon: TimeInterval = 947_182_440
        let synodicMonth: TimeInterval = 29.53058867 * 86_400
        let elapsed = date.timeIntervalSince1970 - refNewMoon
        let mod = elapsed.truncatingRemainder(dividingBy: synodicMonth)
        let frac = (mod < 0 ? mod + synodicMonth : mod) / synodicMonth
        return CGFloat(frac)
    }

    /// 预烘焙天文摄影级「星河」高解析纹理：深邃靛蓝星云团 + 暖金银心核 + 暗尘埃裂隙 + 450 颗多星等自然色温针尖繁星（零帧率损耗、零网格拉伸）
    private static func makeMilkyWayTexture(size: CGSize) -> SKTexture {
        let w = max(640, min(1920, Int(size.width.rounded())))
        let h = max(180, min(520, Int(size.height.rounded())))
        let fw = CGFloat(w), fh = CGFloat(h)
        // 确定性伪随机，保证缩放窗口时星河构图稳定且自然
        var seed: UInt64 = 0x5EED_A020_7A1E
        func nextRand() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((seed >> 33) & 0x7FFFFFFF) / CGFloat(0x7FFFFFFF)
        }
        func gauss() -> CGFloat {
            let u1 = max(1e-4, nextRand())
            let u2 = nextRand()
            return sqrt(-2.0 * log(u1)) * cos(2.0 * .pi * u2)
        }
        // 优雅斜拱银河主脊（从左上向中右上弧形舒展，始终高悬在顶部天际）
        func riverCenterY(_ nx: CGFloat) -> CGFloat {
            let arch = 0.56 + 0.24 * sin((nx - 0.12) * .pi * 0.95) - 0.12 * nx
            return fh * min(0.92, max(0.32, arch))
        }

        let img = NSImage(size: NSSize(width: fw, height: fh), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()

            // 1. 银河星云主体（独立透明图层，便于后续叠加暗尘埃裂隙而不影响背景）
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)

            // 深蓝-紫罗兰星云云团
            for i in 0..<26 {
                let nx = CGFloat(i) / 25.0 + (nextRand() - 0.5) * 0.05
                let cx = nx * fw
                let cy = riverCenterY(nx) + gauss() * (fh * 0.08)
                let rx = fh * (0.28 + nextRand() * 0.34)
                let isWarmCore = abs(nx - 0.38) < 0.18
                let c0 = isWarmCore
                    ? CGColor(red: 1.00, green: 0.80, blue: 0.54, alpha: 0.095)
                    : (i % 3 == 0
                        ? CGColor(red: 0.52, green: 0.42, blue: 0.96, alpha: 0.085)
                        : CGColor(red: 0.32, green: 0.58, blue: 1.00, alpha: 0.095))
                let c1 = CGColor(red: 0.22, green: 0.36, blue: 0.82, alpha: 0.0)
                if let g = CGGradient(colorsSpace: cs, colors: [c0, c1] as CFArray, locations: [0, 1]) {
                    ctx.saveGState()
                    ctx.translateBy(x: cx, y: cy)
                    ctx.rotate(by: -0.22 + (nextRand() - 0.5) * 0.3)
                    ctx.scaleBy(x: 1.65, y: 0.62)
                    ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
                    ctx.restoreGState()
                }
            }

            // 暖金银心核辉光
            let coreX = fw * 0.37, coreY = riverCenterY(0.37)
            if let coreG = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1.00, green: 0.86, blue: 0.66, alpha: 0.16),
                CGColor(red: 0.72, green: 0.62, blue: 0.96, alpha: 0.06),
                CGColor(red: 0.28, green: 0.42, blue: 0.88, alpha: 0.0),
            ] as CFArray, locations: [0, 0.45, 1]) {
                ctx.saveGState()
                ctx.translateBy(x: coreX, y: coreY)
                ctx.rotate(by: 0.16)
                ctx.scaleBy(x: 1.9, y: 0.58)
                ctx.drawRadialGradient(coreG, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: fh * 0.48, options: [])
                ctx.restoreGState()
            }

            // 真实银河「大裂隙」（暗宇宙尘埃带，用柔化 destinationOut 刻出高反差星云层次）
            ctx.setBlendMode(.destinationOut)
            for i in 0..<18 {
                let nx = 0.08 + CGFloat(i) / 17.0 * 0.84
                let cx = nx * fw
                let cy = riverCenterY(nx) + sin(nx * 9.0) * fh * 0.035 + gauss() * fh * 0.025
                let r = fh * (0.10 + nextRand() * 0.12)
                if let riftG = CGGradient(colorsSpace: cs, colors: [
                    CGColor(red: 0, green: 0, blue: 0, alpha: 0.52),
                    CGColor(red: 0, green: 0, blue: 0, alpha: 0.0),
                ] as CFArray, locations: [0, 1]) {
                    ctx.saveGState()
                    ctx.translateBy(x: cx, y: cy)
                    ctx.rotate(by: 0.18 + (nextRand() - 0.5) * 0.35)
                    ctx.scaleBy(x: 2.1, y: 0.42)
                    ctx.drawRadialGradient(riftG, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: r, options: [])
                    ctx.restoreGState()
                }
            }
            ctx.setBlendMode(.normal)
            ctx.endTransparencyLayer()

            // 2. 460 颗多星等自然黑体色温针尖繁星（沿银河主脊高密度聚集 + 全天空自然散布）
            let starPalette: [(CGFloat, CGFloat, CGFloat)] = [
                (0.76, 0.88, 1.00), // 蓝白 O/B 型星
                (0.92, 0.96, 1.00), // 纯白 A 型星
                (1.00, 0.97, 0.90), // 象牙 F 型星
                (1.00, 0.89, 0.70), // 暖金 G/K 型星
                (1.00, 0.78, 0.66), // 淡琥珀 M 型星
            ]
            for i in 0..<460 {
                let inRiver = i < 330
                let nx = nextRand()
                let x = nx * fw
                let y: CGFloat
                if inRiver {
                    y = riverCenterY(nx) + gauss() * (fh * 0.14)
                } else {
                    y = fh * (0.18 + pow(nextRand(), 0.72) * 0.80)
                }
                guard y > fh * 0.08 && y < fh * 0.99 else { continue }
                let edgeAlpha = min(1.0, (y - fh * 0.08) / (fh * 0.24)) *
                                min(1.0, min(x, fw - x) / (fw * 0.08))
                let isHero = i % 34 == 0
                let r: CGFloat = isHero ? (1.55 + nextRand() * 1.15) : (0.45 + pow(nextRand(), 2.2) * 1.15)
                let col = starPalette[i % starPalette.count]
                let alpha = (isHero ? 0.95 : (0.28 + nextRand() * 0.62)) * edgeAlpha

                if isHero {
                    // 亮星柔和 Airy 晕 + 极细四芒星辉
                    if let g = CGGradient(colorsSpace: cs, colors: [
                        CGColor(red: 1, green: 1, blue: 1, alpha: alpha),
                        CGColor(red: col.0, green: col.1, blue: col.2, alpha: alpha * 0.32),
                        CGColor(red: col.0, green: col.1, blue: col.2, alpha: 0.0),
                    ] as CFArray, locations: [0, 0.32, 1]) {
                        ctx.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0,
                                               endCenter: CGPoint(x: x, y: y), endRadius: r * 3.8, options: [])
                    }
                    ctx.setStrokeColor(CGColor(red: col.0, green: col.1, blue: col.2, alpha: alpha * 0.42))
                    ctx.setLineWidth(0.55)
                    let spike = r * 4.2
                    ctx.move(to: CGPoint(x: x - spike, y: y)); ctx.addLine(to: CGPoint(x: x + spike, y: y))
                    ctx.move(to: CGPoint(x: x, y: y - spike)); ctx.addLine(to: CGPoint(x: x, y: y + spike))
                    ctx.strokePath()
                } else {
                    ctx.setFillColor(CGColor(red: col.0, green: col.1, blue: col.2, alpha: alpha))
                    ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                }
            }

            // 3. 底部与左右柔化遮罩，彻底消除任何边缘截断
            ctx.setBlendMode(.destinationIn)
            if let vMask = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.0),
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.65),
                CGColor(red: 1, green: 1, blue: 1, alpha: 1.0),
            ] as CFArray, locations: [0.0, 0.36, 0.72]) {
                ctx.drawLinearGradient(vMask, start: .zero, end: CGPoint(x: 0, y: fh), options: [.drawsAfterEndLocation])
            }
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeStarTexture() -> SKTexture {
        let s: CGFloat = 24
        let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let c = CGPoint(x: s * 0.5, y: s * 0.5)
            // 真实天文针尖星点（紧致高光核 + 极柔和外晕，避免粗糙大十字贴纸感）
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 1.0),
                CGColor(red: 0.90, green: 0.96, blue: 1.0, alpha: 0.60),
                CGColor(red: 0.76, green: 0.90, blue: 1.0, alpha: 0.14),
                CGColor(red: 0.76, green: 0.90, blue: 1.0, alpha: 0.0),
            ] as CFArray, locations: [0, 0.18, 0.48, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.46, options: [])
            }
            ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.28))
            ctx.setLineWidth(0.65)
            ctx.move(to: CGPoint(x: c.x - 5.5, y: c.y)); ctx.addLine(to: CGPoint(x: c.x + 5.5, y: c.y))
            ctx.move(to: CGPoint(x: c.x, y: c.y - 5.5)); ctx.addLine(to: CGPoint(x: c.x, y: c.y + 5.5))
            ctx.strokePath()
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeMeteorTexture() -> SKTexture {
        let w: CGFloat = 128, h: CGFloat = 16
        let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()
            if let g = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.0),
                CGColor(red: 0.78, green: 0.95, blue: 1.0, alpha: 0.42),
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.98),
            ] as CFArray, locations: [0.0, 0.72, 1.0]) {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 0, y: h * 0.5))
                p.addLine(to: CGPoint(x: w - 6, y: h * 0.25))
                p.addArc(center: CGPoint(x: w - 6, y: h * 0.5), radius: h * 0.25, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
                p.closeSubpath()
                ctx.saveGState()
                ctx.addPath(p); ctx.clip()
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: h * 0.5), end: CGPoint(x: w, y: h * 0.5), options: [])
                ctx.restoreGState()
            }
            if let head = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 1.0),
                CGColor(red: 0.85, green: 0.98, blue: 1.0, alpha: 0.0),
            ] as CFArray, locations: [0, 1]) {
                let c = CGPoint(x: w - 6, y: h * 0.5)
                ctx.drawRadialGradient(head, startCenter: c, startRadius: 0, endCenter: c, endRadius: h * 0.5, options: [])
            }
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeMoonTexture(phase: CGFloat) -> SKTexture {
        let s: CGFloat = 128
        let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()
            let c = CGPoint(x: s * 0.5, y: s * 0.5)
            // 1. 柔和外月晕（极细腻摄影级月晕，柔和自然不显边框）
            if let halo = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 0.96, green: 0.97, blue: 1.0, alpha: 0.18),
                CGColor(red: 0.74, green: 0.89, blue: 1.0, alpha: 0.05),
                CGColor(red: 0.62, green: 0.84, blue: 1.0, alpha: 0.0),
            ] as CFArray, locations: [0, 0.45, 1]) {
                ctx.drawRadialGradient(halo, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.48, options: [.drawsBeforeStartLocation])
            }
            // 2. 独立透明图层绘制弯月/满月：destinationOut 仅作用于月盘本身，绝不侵蚀外月晕
            let r: CGFloat = 20
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.clip()
            if let disc = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1.00, green: 0.99, blue: 0.94, alpha: 0.98),
                CGColor(red: 0.95, green: 0.93, blue: 0.84, alpha: 0.94),
            ] as CFArray, locations: [0, 1]) {
                ctx.drawRadialGradient(disc, startCenter: CGPoint(x: c.x + 5, y: c.y + 5), startRadius: 0, endCenter: c, endRadius: r * 1.15, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            let illum = 0.5 - 0.5 * cos(phase * .pi * 2.0)
            let shadowShift = (phase < 0.5 ? -1.0 : 1.0) * (0.38 + illum * 1.48) * r
            ctx.setBlendMode(.destinationOut)
            ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1.0))
            ctx.fillEllipse(in: CGRect(x: c.x - r + shadowShift, y: c.y - r, width: r * 2, height: r * 2))
            ctx.restoreGState()
            ctx.endTransparencyLayer()
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeStarWhaleTextures() -> (body: SKTexture, tail: SKTexture) {
        // 梦幻星云剪影鲸（无生硬描边线框）：柔光星尘体内发光 + 优雅胸鳍 + 隐约星图光点
        let bw: CGFloat = 180, bh: CGFloat = 86
        let bodyImg = NSImage(size: NSSize(width: bw, height: bh), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()
            // 柔和背景星云光晕
            if let aura = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 0.34, green: 0.86, blue: 0.98, alpha: 0.24),
                CGColor(red: 0.58, green: 0.44, blue: 0.96, alpha: 0.08),
                CGColor(red: 0.58, green: 0.44, blue: 0.96, alpha: 0.0),
            ] as CFArray, locations: [0, 0.55, 1]) {
                ctx.drawRadialGradient(aura, startCenter: CGPoint(x: bw * 0.56, y: bh * 0.52), startRadius: 6,
                                       endCenter: CGPoint(x: bw * 0.52, y: bh * 0.50), endRadius: bw * 0.44, options: [])
            }

            let p = CGMutablePath()
            p.move(to: CGPoint(x: 18, y: bh * 0.50))
            p.addCurve(to: CGPoint(x: bw * 0.62, y: bh * 0.78),
                       control1: CGPoint(x: bw * 0.28, y: bh * 0.60),
                       control2: CGPoint(x: bw * 0.44, y: bh * 0.83))
            p.addCurve(to: CGPoint(x: bw - 18, y: bh * 0.45),
                       control1: CGPoint(x: bw * 0.84, y: bh * 0.74),
                       control2: CGPoint(x: bw - 12, y: bh * 0.60))
            p.addCurve(to: CGPoint(x: bw * 0.54, y: bh * 0.26),
                       control1: CGPoint(x: bw - 22, y: bh * 0.29),
                       control2: CGPoint(x: bw * 0.74, y: bh * 0.23))
            // 柔美胸鳍曲线
            p.addCurve(to: CGPoint(x: bw * 0.40, y: bh * 0.09),
                       control1: CGPoint(x: bw * 0.50, y: bh * 0.16),
                       control2: CGPoint(x: bw * 0.45, y: bh * 0.08))
            p.addCurve(to: CGPoint(x: bw * 0.44, y: bh * 0.31),
                       control1: CGPoint(x: bw * 0.39, y: bh * 0.18),
                       control2: CGPoint(x: bw * 0.41, y: bh * 0.26))
            p.addQuadCurve(to: CGPoint(x: 18, y: bh * 0.50), control: CGPoint(x: bw * 0.28, y: bh * 0.38))
            p.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 10, color: CGColor(red: 0.46, green: 0.90, blue: 1.0, alpha: 0.45))
            ctx.addPath(p); ctx.clip()
            if let g = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 0.38, green: 0.95, blue: 0.86, alpha: 0.66),
                CGColor(red: 0.34, green: 0.64, blue: 0.98, alpha: 0.46),
                CGColor(red: 0.60, green: 0.38, blue: 0.94, alpha: 0.24),
            ] as CFArray, locations: [0, 0.52, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: bw - 16, y: bh * 0.68), end: CGPoint(x: 16, y: bh * 0.44), options: [])
            }
            // 背部柔和星光亮脊
            if let sheen = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 0.88, green: 1.0, blue: 0.98, alpha: 0.42),
                CGColor(red: 0.88, green: 1.0, blue: 0.98, alpha: 0.0),
            ] as CFArray, locations: [0, 1]) {
                ctx.drawRadialGradient(sheen, startCenter: CGPoint(x: bw * 0.72, y: bh * 0.66), startRadius: 2,
                                       endCenter: CGPoint(x: bw * 0.72, y: bh * 0.66), endRadius: 34, options: [])
            }
            // 鲸身内星座星点
            let stars: [(CGFloat, CGFloat, CGFloat)] = [
                (0.75, 0.56, 2.0), (0.64, 0.62, 1.6), (0.53, 0.54, 1.8),
                (0.42, 0.56, 1.3), (0.66, 0.42, 1.4), (0.34, 0.48, 1.2),
            ]
            ctx.setStrokeColor(CGColor(red: 0.86, green: 0.98, blue: 1.0, alpha: 0.22))
            ctx.setLineWidth(0.7)
            ctx.move(to: CGPoint(x: bw * 0.75, y: bh * 0.56))
            ctx.addLine(to: CGPoint(x: bw * 0.64, y: bh * 0.62))
            ctx.addLine(to: CGPoint(x: bw * 0.53, y: bh * 0.54))
            ctx.addLine(to: CGPoint(x: bw * 0.42, y: bh * 0.56))
            ctx.strokePath()
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.90))
            for (fx, fy, r) in stars {
                ctx.fillEllipse(in: CGRect(x: bw * fx - r, y: bh * fy - r, width: r * 2, height: r * 2))
            }
            ctx.restoreGState()
            return true
        }
        let tw: CGFloat = 60, th: CGFloat = 52
        let tailImg = NSImage(size: NSSize(width: tw, height: th), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()
            let p = CGMutablePath()
            p.move(to: CGPoint(x: tw - 4, y: th * 0.50))
            p.addQuadCurve(to: CGPoint(x: 8, y: th - 6), control: CGPoint(x: tw * 0.44, y: th * 0.78))
            p.addQuadCurve(to: CGPoint(x: tw * 0.42, y: th * 0.50), control: CGPoint(x: tw * 0.24, y: th * 0.62))
            p.addQuadCurve(to: CGPoint(x: 10, y: 6), control: CGPoint(x: tw * 0.24, y: th * 0.38))
            p.addQuadCurve(to: CGPoint(x: tw - 4, y: th * 0.50), control: CGPoint(x: tw * 0.44, y: th * 0.22))
            p.closeSubpath()
            ctx.saveGState()
            ctx.addPath(p); ctx.clip()
            if let g = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 0.54, green: 0.44, blue: 0.96, alpha: 0.34),
                CGColor(red: 0.38, green: 0.86, blue: 0.98, alpha: 0.14),
            ] as CFArray, locations: [0, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: tw, y: th * 0.5), end: CGPoint(x: 6, y: th * 0.5), options: [])
            }
            ctx.restoreGState()
            return true
        }
        return (SKTexture(image: bodyImg), SKTexture(image: tailImg))
    }
}
