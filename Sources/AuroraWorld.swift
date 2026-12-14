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
        root.zPosition = -2.5
        if root.parent == nil { world.world.addChild(root) }

        starTex = Self.makeStarTexture()
        meteorTex = Self.makeMeteorTexture()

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

        // 3. 闪烁星空 + 鼠标悬停淡现星座连线
        let starDensity = min(1.0, Cfg.auroraStars + idleBoost * 0.25)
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

    /// 用户刚打开星鲸开关时立即召唤，给予即时视觉反馈
    func summonWhaleSoon() {
        if !whaleActive { whaleCooldown = min(whaleCooldown, 0.25) }
    }

    /// 用户调高流星频率时缩短等待冷却，立即能看到流星划落
    func nudgeMeteorSoon() {
        if Cfg.auroraMeteorRate > 0.01 { meteorCooldown = min(meteorCooldown, 1.0) }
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
        // Pure ASCII GLSL ES 1.00:
        // True 3D volumetric ray-plane Aurora Borealis (domain-warped triangle ridge noise across
        // 36 perspective-projected atmospheric altitude layers, inspired by Nimitz's physical model)
        // paired with a subtle inclined Milky Way star-dust veil.
        let src = """
        mat2 rot2(float a) {
            float c = cos(a);
            float s = sin(a);
            return mat2(c, s, -s, c);
        }
        float hash21(vec2 p) {
            p = fract(p * vec2(234.34, 435.345));
            p += dot(p, p + 34.23);
            return fract(p.x * p.y);
        }
        float noise2(vec2 p) {
            vec2 i = floor(p);
            vec2 f = fract(p);
            vec2 u = f * f * (3.0 - 2.0 * f);
            float a = hash21(i);
            float b = hash21(i + vec2(1.0, 0.0));
            float c = hash21(i + vec2(0.0, 1.0));
            float d = hash21(i + vec2(1.0, 1.0));
            return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
        }
        float fbm2(vec2 p) {
            float v = 0.0;
            float a = 0.5;
            for (int k = 0; k < 4; k++) {
                v += a * noise2(p);
                p = p * 2.03 + vec2(11.7, 5.3);
                a *= 0.5;
            }
            return v;
        }
        float tri(float x) {
            return clamp(abs(fract(x) - 0.5), 0.01, 0.49);
        }
        vec2 tri2(vec2 p) {
            return vec2(tri(p.x) + tri(p.y), tri(p.y + tri(p.x)));
        }
        float triNoise2d(vec2 p, float spd, float t) {
            float z = 1.8;
            float z2 = 2.5;
            float rz = 0.0;
            mat2 m2 = mat2(0.95534, 0.29552, -0.29552, 0.95534);
            p = m2 * p;
            vec2 bp = p;
            mat2 rSpd = rot2(t * spd);
            for (int i = 0; i < 5; i++) {
                vec2 dg = tri2(bp * 1.85) * 0.75;
                dg = rSpd * dg;
                p -= dg / z2;
                bp *= 1.3;
                z2 *= 0.45;
                z *= 0.42;
                p *= 1.21 + (rz - 1.0) * 0.02;
                rz += tri(p.x + tri(p.y)) * z;
                p = -(m2 * p);
            }
            return clamp(1.0 / pow(max(rz * 29.0, 0.001), 1.3), 0.0, 0.55);
        }
        void main() {
            vec2 uv = v_tex_coord;
            float t = u_phase * 1.35;

            // Distortion-free 3D camera ray looking upward into the Arctic night sky vault
            vec2 p = vec2((uv.x - 0.5) * u_aspect, mix(0.10, 0.54, uv.y));
            vec3 ro = vec3(0.0, 0.0, -6.7);
            vec3 rd = normalize(vec3(p.x, p.y, 1.32));
            // Balanced yaw so sweeping 3D aurora curtains span gracefully across the sky
            rd.xz = rot2(-0.10 + sin(t * 0.032) * 0.11) * rd.xz;
            rd.xy = rot2(0.03) * rd.xy;

            // 1. Volumetric 3D ray-plane aurora accumulation
            // In low-power mode, keep full 0..35 altitude span with 20 wider steps (same visual height & colors!)
            vec3 aurCol = vec3(0.0);
            float aurDens = 0.0;
            vec4 avgCol = vec4(0.0);
            float jit = hash21(gl_FragCoord.xy);
            float stepScale = u_quality < 0.7 ? 1.8 : 1.0;

            for (int i = 0; i < 36; i++) {
                // Sub-step dithering completely removes horizontal slice banding even in low-power 20-step mode
                float fi = (float(i) + jit * 0.92) * stepScale;
                if (fi > 35.8) { break; }
                float of = jit * (0.007 * stepScale) * smoothstep(0.0, 14.0, fi);
                float pt = (0.82 + pow(fi, 1.42) * 0.0022) / (rd.y * 2.0 + 0.42);
                pt -= of;
                vec3 bpos = ro + pt * rd;
                vec2 sampleP = bpos.zx + vec2(t * 0.056, -t * 0.032);
                float rawRzt = triNoise2d(sampleP, 0.088, t);
                // Threshold out diffuse noise floor so empty sky is true 0.0 (zero box edges & zero grey haze)
                float rzt = smoothstep(0.072, 0.48, rawRzt) * 0.72;

                // Physical altitude emission spectrum:
                // lowest altitude = electric emerald/c1 -> mid = ice-aqua/c2 -> upper tips = vivid violet/c3
                float alt = clamp(fi / 35.0, 0.0, 1.0);
                vec3 cMid = mix(u_c1, u_c2, smoothstep(0.08, 0.45, alt));
                vec3 cAlt = mix(cMid, u_c3, smoothstep(0.28, 0.85, alt));
                vec3 cSlice = cAlt + vec3(0.14, 0.22, 0.16) * smoothstep(0.38, 0.68, rzt) * (1.0 - alt * 0.85);

                vec4 col2 = vec4(cSlice * rzt, rzt);
                avgCol = mix(avgCol, col2, 0.5);
                float weight = exp2(-fi * 0.058 - 2.02) * smoothstep(0.0, 3.8, fi) * stepScale;
                aurCol += avgCol.rgb * weight;
                aurDens += avgCol.a * weight;
            }

            // Natural horizon & altitude shaping + perceptual brightness curve (vivid even at 30% slider)
            float horizonMask = clamp(rd.y * 12.0 + 0.18, 0.0, 1.0);
            float brightGain = pow(max(u_brightness, 0.0), 0.72);
            aurCol *= horizonMask * 2.85 * brightGain;
            aurDens *= horizonMask * 2.10 * brightGain;
            aurCol = aurCol / (vec3(1.0) + aurCol * 0.34);

            // 2. Square screen-pixel pinpoint micro-stars (gl_FragCoord.xy guarantees 100% circular stars at any strip height!)
            vec2 px = gl_FragCoord.xy;
            vec2 mwCoord = rot2(0.32) * vec2((uv.x - 0.50) * u_aspect, (uv.y - 0.66) * 0.65);
            float mwBand = exp(-mwCoord.y * mwCoord.y * 7.5);
            float mwCloud = fbm2(mwCoord * 4.2 + vec2(3.1, 1.7));
            float mwRift = smoothstep(0.38, 0.74, fbm2(mwCoord * 7.6 + vec2(9.4, 2.6)));
            float mwGlow = mwBand * smoothstep(0.38, 0.82, mwCloud) * (1.0 - 0.62 * mwRift) * u_stars;
            vec3 mwCol = mix(vec3(0.16, 0.28, 0.68), vec3(0.46, 0.64, 0.96), mwCloud) * mwGlow * 0.12;

            // Layer A: crisp tiny dust-band stars (14px square cells)
            vec2 g1 = px / 14.0;
            vec2 c1 = floor(g1);
            vec2 f1 = fract(g1) - 0.5;
            float sh1 = hash21(c1);
            vec2 j1 = vec2(fract(sh1 * 17.3) - 0.5, fract(sh1 * 43.7) - 0.5) * 0.62;
            float d1 = dot(f1 - j1, f1 - j1);
            float vis1 = smoothstep(0.974, 0.998, sh1) * (0.28 + 0.72 * mwBand) * u_stars;
            float core1 = exp(-d1 * 88.0);
            float tw1 = 0.65 + 0.35 * sin(t * (1.4 + sh1 * 3.6) + sh1 * 47.0);
            vec3 star1 = mix(vec3(0.78, 0.90, 1.0), vec3(1.0, 0.95, 0.84), fract(sh1 * 31.7)) * vis1 * core1 * tw1 * 1.15;

            // Layer B: sparse brighter pinpoint stars (30px square cells)
            vec2 g2 = px / 30.0;
            vec2 c2 = floor(g2);
            vec2 f2 = fract(g2) - 0.5;
            float sh2 = hash21(c2 + vec2(71.3, 19.7));
            vec2 j2 = vec2(fract(sh2 * 23.1) - 0.5, fract(sh2 * 59.3) - 0.5) * 0.60;
            float d2 = dot(f2 - j2, f2 - j2);
            float vis2 = smoothstep(0.985, 0.9995, sh2) * u_stars;
            float core2 = exp(-d2 * 110.0);
            float tw2 = 0.74 + 0.26 * sin(t * (1.1 + sh2 * 2.4) + sh2 * 63.0);
            vec3 star2 = mix(vec3(0.84, 0.93, 1.0), vec3(1.0, 0.92, 0.76), fract(sh2 * 19.3)) * vis2 * core2 * tw2 * 1.30;

            // Ultra-soft nonlinear fade at bottom & sides so curtains float seamlessly in open night sky
            float bottomFade = pow(smoothstep(0.0, 0.42, uv.y), 1.35);
            float sideFade = smoothstep(0.0, 0.10, uv.x) * smoothstep(1.0, 0.90, uv.x);
            float edgeMask = bottomFade * sideFade;

            vec3 finalCol = (aurCol + mwCol + star1 + star2) * edgeMask;
            float finalAlpha = clamp((aurDens + mwGlow * 0.08 + (vis1 * core1 + vis2 * core2) * 0.65) * edgeMask, 0.0, 0.88);
            gl_FragColor = vec4(finalCol, finalAlpha);
        }
        """
        let shader = SKShader(source: src, uniforms: [uPhase, uBrightness, uQuality, uAspect, uStars, uC1, uC2, uC3])
        curtainShader = shader
        curtainNode.texture = Self.makeUnitTexture()
        curtainNode.color = .clear
        curtainNode.shader = shader
        curtainNode.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        curtainNode.zPosition = 0.1
        curtainNode.blendMode = .add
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
