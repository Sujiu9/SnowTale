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
    private let curtainNode = SKSpriteNode()
    private var curtainShader: SKShader?
    private let uPhase = SKUniform(name: "u_phase", float: 0)
    private let uBrightness = SKUniform(name: "u_brightness", float: 0.7)
    private let uQuality = SKUniform(name: "u_quality", float: 1.0)
    private let uC1 = SKUniform(name: "u_c1", vectorFloat3: vector_float3(0.18, 0.96, 0.66))
    private let uC2 = SKUniform(name: "u_c2", vectorFloat3: vector_float3(0.24, 0.72, 0.98))
    private let uC3 = SKUniform(name: "u_c3", vectorFloat3: vector_float3(0.58, 0.34, 0.96))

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
    private var dustMotes: [Stardust] = []
    private var dustPool: [SKSpriteNode] = []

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
        root.zPosition = -2.5
        if root.parent == nil { world.world.addChild(root) }

        starTex = Self.makeStarTexture()
        meteorTex = Self.makeMeteorTexture()

        setupCurtain(in: world)
        starLayer.zPosition = 0.2
        constellationNode.zPosition = 0.35
        constellationNode.strokeColor = NSColor(calibratedRed: 0.74, green: 0.94, blue: 1.0, alpha: 0.34)
        constellationNode.lineWidth = 0.9
        constellationNode.glowWidth = 1.6
        constellationNode.blendMode = .add

        moonNode.zPosition = 0.6
        moonNode.blendMode = .alpha
        moonNode.texture = Self.makeMoonTexture(phase: Self.lunarPhase())
        moonNode.size = CGSize(width: 78, height: 78)

        whaleRoot.zPosition = 0.8
        setupWhale()

        meteorLayer.zPosition = 1.4
        dustLayer.zPosition = 1.6

        if curtainNode.parent == nil { root.addChild(curtainNode) }
        if starLayer.parent == nil { root.addChild(starLayer) }
        if constellationNode.parent == nil { root.addChild(constellationNode) }
        if moonNode.parent == nil { root.addChild(moonNode) }
        if whaleRoot.parent == nil { root.addChild(whaleRoot) }
        if meteorLayer.parent == nil { root.addChild(meteorLayer) }
        if dustLayer.parent == nil { root.addChild(dustLayer) }

        world.preparePrecipitation(theme)
        resize(in: world)
    }

    func resize(in world: DesktopWorld) {
        let size = world.size
        guard size.width > 10, size.height > 10 else { return }
        layoutCurtain(size: size)
        rebuildStars(size: size)
        moonNode.position = CGPoint(x: size.width - max(96, size.width * 0.11),
                                    y: size.height - max(84, size.height * 0.12))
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
        let pal = Self.paletteColors(index: Cfg.auroraPalette, time: auroraTime)
        uC1.vectorFloat3Value = pal.0
        uC2.vectorFloat3Value = pal.1
        uC3.vectorFloat3Value = pal.2
        curtainNode.isHidden = effBright <= 0.01

        // 3. 闪烁星空 + 鼠标悬停淡现星座连线
        let starDensity = min(1.0, Cfg.auroraStars + idleBoost * 0.25)
        let starStride = lowPower ? 2 : 1
        for (i, s) in stars.enumerated() {
            if (starStride == 2 && i % 2 == 1) || s.threshold > starDensity {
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

        // 8. 极夜桌面伙伴（复用统一伙伴运动与跨屏拖拽）
        if Cfg.auroraBuddies && !world.hiddenForFullscreen {
            world.stepUmbrellaWalkers(dt, waterLevel: 0)
        }
    }

    func detach(from world: DesktopWorld) {
        clearDynamicEffects()
        stars.removeAll()
        starLayer.removeAllChildren()
        root.removeFromParent()
    }

    /// 召唤一场璀璨流星雨（即使关闭自动流星也立即可触发）
    func triggerShower(in world: DesktopWorld) {
        world.boostFocusVisibility(seconds: 5.5)
        let burst = Cfg.saveBattery ? 6 : 11
        showerRemaining += burst
        showerGap = 0
        spawnMeteor(size: world.size, kind: .fireball)
        spawnMeteor(size: world.size, kind: .standard)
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
        // Pure ASCII GLSL ES 1.00 for Apple Silicon / Intel SpriteKit Metal translator.
        let src = """
        float hash11(float p) {
            p = fract(p * 0.1031);
            p *= p + 33.33;
            p *= p + p;
            return fract(p);
        }
        float vnoise(float x) {
            float i = floor(x);
            float f = fract(x);
            float u = f * f * (3.0 - 2.0 * f);
            return mix(hash11(i), hash11(i + 1.0), u);
        }
        float fbm1(float x) {
            float v = 0.0;
            float a = 0.5;
            for (int k = 0; k < 4; k++) {
                v += a * vnoise(x);
                x = x * 2.03 + 17.1;
                a *= 0.5;
            }
            return v;
        }
        float curtain(vec2 uv, float t, float baseY, float freq, float drift, float tilt) {
            float x = uv.x;
            float y = uv.y;
            float sway = (fbm1(x * freq + t * drift) - 0.5) * 0.28
                       + sin(x * (freq * 1.9) - t * drift * 0.7) * 0.07;
            float arch = -0.14 * (x - 0.5) * (x - 0.5);
            float ridge = baseY + arch + sway;
            float dy = y - ridge;
            // Crisp glowing lower rim + tall misty upward curtain veil
            float shape = dy >= 0.0 ? exp(-dy * 3.8) : exp(dy * 15.0);
            float rim = exp(-dy * dy * 130.0) * 0.55;
            // Fine silk vertical rays gently tilted along the ribbon
            float rx = x + dy * tilt;
            float fineRays = 0.55 + 0.30 * fbm1(rx * 26.0 + t * 0.28)
                           + 0.15 * sin(rx * 115.0 + fbm1(rx * 8.0 + t * 0.18) * 6.0 + t * 0.6);
            float shimmer = 0.72 + 0.28 * fbm1(x * 3.5 - t * 0.22);
            return (shape * fineRays + rim * (0.7 + 0.3 * fineRays)) * shimmer;
        }
        void main() {
            vec2 uv = v_tex_coord;
            float t = u_phase;
            float x = uv.x;
            float y = uv.y;

            float c1 = curtain(uv, t, 0.42, 2.4, 0.14, -0.18);
            float c2 = curtain(uv, t + 4.2, 0.54, 1.9, -0.11, 0.14) * 0.82;
            float c3 = curtain(uv, t + 9.1, 0.32, 3.1, 0.18, -0.10) * 0.58 * u_quality;

            // Physical altitude color transition: bright emerald/mint base -> cyan mid -> violet/rose upper veil
            float alt = clamp((y - 0.22) / 0.70, 0.0, 1.0);
            vec3 ribbon1 = mix(u_c1, mix(u_c2, u_c3, smoothstep(0.35, 0.92, alt)), smoothstep(0.12, 0.78, alt));
            vec3 ribbon2 = mix(u_c2, u_c3, smoothstep(0.20, 0.85, alt));
            vec3 col = ribbon1 * c1 * 0.95 + ribbon2 * c2 * 0.85 + mix(u_c1, u_c3, alt) * c3 * 0.75;

            float bottomFade = smoothstep(0.0, 0.28, y);
            float topFade = smoothstep(1.0, 0.86, y);
            float edgeFade = smoothstep(0.0, 0.06, x) * smoothstep(1.0, 0.94, x);
            float energy = (c1 * 0.46 + c2 * 0.36 + c3 * 0.26) * bottomFade * topFade * edgeFade * u_brightness;
            float alpha = clamp(energy, 0.0, 0.72);
            gl_FragColor = vec4(col * alpha, alpha);
        }
        """
        let shader = SKShader(source: src, uniforms: [uPhase, uBrightness, uQuality, uC1, uC2, uC3])
        curtainShader = shader
        curtainNode.texture = Self.makeUnitTexture()
        curtainNode.color = .clear
        curtainNode.shader = shader
        curtainNode.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        curtainNode.zPosition = 0.1
        curtainNode.blendMode = .add
    }

    private func layoutCurtain(size: CGSize) {
        let frac = min(1.0, max(0.1, Cfg.auroraHeight + idleBoost * 0.28))
        let h = max(120, size.height * frac)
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
        // 4 极夜奇迹：4 套主题平滑演化循环
        let cycle = (time * 0.05).truncatingRemainder(dividingBy: CGFloat(palettes.count))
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
        let total = 76
        for i in 0..<total {
            let x = rnd(18, max(20, size.width - 18))
            // 上方 72% 区域更密集，保持工作区下方通透
            let yBias = 1.0 - pow(CGFloat.random(in: 0...1), 1.65) * 0.74
            let y = size.height * yBias
            let bright = (i % 5 == 0)
            let s: CGFloat = bright ? rnd(6.5, 10.5) : rnd(3.2, 5.8)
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
        guard near.count >= 2 else {
            constellationNode.path = nil
            return
        }
        let path = CGMutablePath()
        for i in 0..<(near.count - 1) {
            for j in (i + 1)..<near.count where hypot(near[i].x - near[j].x, near[i].y - near[j].y) < 165 {
                path.move(to: near[i])
                path.addLine(to: near[j])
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
                meteorCooldown = rnd(7.5, 18.0)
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
        let tailLen: CGFloat = kind == .fireball ? 135 : (kind == .wishing ? 115 : 82)
        let tailH: CGFloat = kind == .fireball ? 8.5 : 5.5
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
        let body = SKSpriteNode(texture: bodyTex, size: CGSize(width: 112, height: 52))
        body.blendMode = .add
        body.alpha = 0.62
        let tail = SKSpriteNode(texture: tailTex, size: CGSize(width: 36, height: 32))
        tail.anchorPoint = CGPoint(x: 0.92, y: 0.5)
        tail.position = CGPoint(x: -46, y: 0)
        tail.blendMode = .add
        tail.alpha = 0.58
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
                whaleY = rnd(size.height * 0.64, size.height * 0.88)
                whalePhase = rnd(0, 6.28)
                whaleRoot.xScale = whaleDir
                whaleRoot.isHidden = false
            }
            return
        }
        whalePhase += dt * 1.9
        whaleX += whaleDir * 36.0 * dt
        let y = whaleY + sin(whalePhase) * 14.0
        whaleRoot.position = CGPoint(x: whaleX, y: y)
        whaleRoot.zRotation = cos(whalePhase) * 0.06 * whaleDir
        whaleTail?.zRotation = sin(whalePhase * 2.1) * 0.24
        whaleRoot.alpha = 0.58 + 0.16 * sin(whalePhase * 0.7) + idleBoost * 0.18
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
        if Cfg.auroraTrails && !lowPower {
            let dist = hypot(mouse.x - lastTrailMouse.x, mouse.y - lastTrailMouse.y)
            if dist > 14 && dist < 420 {
                spawnDust(at: CGPoint(x: mouse.x + rnd(-5, 5), y: mouse.y + rnd(-5, 5)),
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

    private static func makeStarTexture() -> SKTexture {
        let s: CGFloat = 24
        let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let c = CGPoint(x: s * 0.5, y: s * 0.5)
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 1.0),
                CGColor(red: 0.82, green: 0.94, blue: 1.0, alpha: 0.45),
                CGColor(red: 0.82, green: 0.94, blue: 1.0, alpha: 0.0),
            ] as CFArray, locations: [0, 0.35, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.48, options: [])
            }
            // 十字微星芒
            ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.68))
            ctx.setLineWidth(1.1)
            ctx.move(to: CGPoint(x: c.x - 7, y: c.y)); ctx.addLine(to: CGPoint(x: c.x + 7, y: c.y))
            ctx.move(to: CGPoint(x: c.x, y: c.y - 7)); ctx.addLine(to: CGPoint(x: c.x, y: c.y + 7))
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
            // 柔和外月晕
            if let halo = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 0.88, green: 0.95, blue: 1.0, alpha: 0.34),
                CGColor(red: 0.62, green: 0.84, blue: 1.0, alpha: 0.10),
                CGColor(red: 0.62, green: 0.84, blue: 1.0, alpha: 0.0),
            ] as CFArray, locations: [0, 0.55, 1]) {
                ctx.drawRadialGradient(halo, startCenter: c, startRadius: 14, endCenter: c, endRadius: s * 0.48, options: [])
            }
            // 月盘与当前月相亮面
            let r: CGFloat = 24
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.clip()
            ctx.setFillColor(CGColor(red: 0.98, green: 0.96, blue: 0.88, alpha: 0.95))
            ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            // 根据月相遮蔽暗部（避免新月全黑，至少保留弯月银辉）
            let illum = 0.5 - 0.5 * cos(phase * .pi * 2.0)
            let shadowShift = (phase < 0.5 ? -1.0 : 1.0) * (0.28 + illum * 1.45) * r
            ctx.setBlendMode(.destinationOut)
            ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.86))
            ctx.fillEllipse(in: CGRect(x: c.x - r + shadowShift, y: c.y - r, width: r * 2, height: r * 2))
            ctx.restoreGState()
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeStarWhaleTextures() -> (body: SKTexture, tail: SKTexture) {
        let bw: CGFloat = 168, bh: CGFloat = 78
        let bodyImg = NSImage(size: NSSize(width: bw, height: bh), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 16, y: bh * 0.48))
            p.addCurve(to: CGPoint(x: bw * 0.62, y: bh * 0.82),
                       control1: CGPoint(x: bw * 0.25, y: bh * 0.62),
                       control2: CGPoint(x: bw * 0.44, y: bh * 0.88))
            p.addCurve(to: CGPoint(x: bw - 12, y: bh * 0.42),
                       control1: CGPoint(x: bw * 0.86, y: bh * 0.78),
                       control2: CGPoint(x: bw - 6, y: bh * 0.60))
            p.addCurve(to: CGPoint(x: bw * 0.52, y: bh * 0.16),
                       control1: CGPoint(x: bw - 16, y: bh * 0.22),
                       control2: CGPoint(x: bw * 0.74, y: bh * 0.14))
            p.addQuadCurve(to: CGPoint(x: 16, y: bh * 0.48), control: CGPoint(x: bw * 0.26, y: bh * 0.28))
            p.closeSubpath()

            ctx.saveGState()
            ctx.addPath(p); ctx.clip()
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 0.28, green: 0.92, blue: 0.84, alpha: 0.72),
                CGColor(red: 0.36, green: 0.58, blue: 0.98, alpha: 0.58),
                CGColor(red: 0.66, green: 0.42, blue: 0.96, alpha: 0.42),
            ] as CFArray, locations: [0, 0.55, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: bw, y: bh * 0.7), end: CGPoint(x: 12, y: bh * 0.3), options: [])
            }
            // 鲸身内星河星点
            let stars: [(CGFloat, CGFloat, CGFloat)] = [
                (0.76, 0.56, 2.2), (0.64, 0.64, 1.8), (0.52, 0.52, 2.0),
                (0.42, 0.58, 1.5), (0.68, 0.38, 1.6), (0.34, 0.44, 1.5),
            ]
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.92))
            for (fx, fy, r) in stars {
                ctx.fillEllipse(in: CGRect(x: bw * fx - r, y: bh * fy - r, width: r * 2, height: r * 2))
            }
            ctx.restoreGState()
            ctx.addPath(p)
            ctx.setStrokeColor(CGColor(red: 0.82, green: 0.98, blue: 1.0, alpha: 0.72))
            ctx.setLineWidth(1.4)
            ctx.strokePath()
            return true
        }
        let tw: CGFloat = 54, th: CGFloat = 48
        let tailImg = NSImage(size: NSSize(width: tw, height: th), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let p = CGMutablePath()
            p.move(to: CGPoint(x: tw - 4, y: th * 0.5))
            p.addQuadCurve(to: CGPoint(x: 8, y: th - 5), control: CGPoint(x: tw * 0.42, y: th * 0.75))
            p.addQuadCurve(to: CGPoint(x: tw * 0.45, y: th * 0.5), control: CGPoint(x: tw * 0.25, y: th * 0.62))
            p.addQuadCurve(to: CGPoint(x: 10, y: 5), control: CGPoint(x: tw * 0.25, y: th * 0.38))
            p.addQuadCurve(to: CGPoint(x: tw - 4, y: th * 0.5), control: CGPoint(x: tw * 0.42, y: th * 0.25))
            p.closeSubpath()
            ctx.addPath(p)
            ctx.setFillColor(CGColor(red: 0.42, green: 0.86, blue: 0.96, alpha: 0.62))
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(CGColor(red: 0.84, green: 0.98, blue: 1.0, alpha: 0.68))
            ctx.setLineWidth(1.2)
            ctx.strokePath()
            return true
        }
        return (SKTexture(image: bodyImg), SKTexture(image: tailImg))
    }
}
