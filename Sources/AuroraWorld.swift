import AppKit
import SpriteKit

/// 星夜流萤（Firefly Night World）：立体呼吸流萤（支持窗口与 Dock 顶边停落、鼠标轻拂惊飞）、
/// 细碎星屑、3D 飘浮孔明灯、真实月相弯月、针尖流星雨、鼠标星尘与星夜伙伴深度联动。
/// 全程采用离散前景粒子与实体，无大块模糊底雾，在白底网页与深色开发工具上都通透自然。
@MainActor final class AuroraWeather: WeatherLayer {
    let theme = AmbientTheme.aurora

    @MainActor final class Firefly {
        let root = SKNode()
        let halo: SKSpriteNode
        let core: SKSpriteNode
        var pos: CGPoint
        var vel: CGVector
        let depth: CGFloat          // 0.45(远景柔焦) .. 1.0(近景锐利)
        let phase: CGFloat
        let pulseFreq: CGFloat
        let wanderSeed: CGFloat
        let threshold: CGFloat      // 0..1 决定流萤数量滑块何时显现
        var perched = false
        var perchRemaining: CGFloat = 0
        var perchCooldown: CGFloat = 0
        var colorSlot: Int

        init(pos: CGPoint, vel: CGVector, depth: CGFloat, phase: CGFloat, pulseFreq: CGFloat,
             wanderSeed: CGFloat, threshold: CGFloat, colorSlot: Int, haloTex: SKTexture, coreTex: SKTexture) {
            self.pos = pos
            self.vel = vel
            self.depth = depth
            self.phase = phase
            self.pulseFreq = pulseFreq
            self.wanderSeed = wanderSeed
            self.threshold = threshold
            self.colorSlot = colorSlot

            let haloSize = 18.0 + depth * 18.0
            let coreSize = 5.2 + depth * 4.4
            halo = SKSpriteNode(texture: haloTex, size: CGSize(width: haloSize, height: haloSize))
            halo.blendMode = .add
            halo.colorBlendFactor = 1.0

            // 实体高光核使用 .alpha 混合，保证在纯白浏览器页面上也能清晰透出暖金/流萤色
            core = SKSpriteNode(texture: coreTex, size: CGSize(width: coreSize, height: coreSize))
            core.blendMode = .alpha
            core.colorBlendFactor = 0.72

            root.addChild(halo)
            root.addChild(core)
            root.position = pos
            root.zPosition = depth
        }
    }

    struct Star {
        let node: SKSpriteNode
        var pos: CGPoint
        var driftVel: CGVector
        let phase: CGFloat
        let freq: CGFloat
        let baseAlpha: CGFloat
        let threshold: CGFloat
    }

    @MainActor final class SkyLantern {
        let root = SKNode()
        let glow: SKSpriteNode
        let body: SKSpriteNode
        var pos: CGPoint
        var vy: CGFloat
        var vx: CGFloat
        let scale: CGFloat
        let swayPhase: CGFloat
        let swayFreq: CGFloat
        var emberAcc: CGFloat = 0
        var age: CGFloat = 0

        init(pos: CGPoint, vy: CGFloat, scale: CGFloat, lanternTex: SKTexture, glowTex: SKTexture) {
            self.pos = pos
            self.vy = vy
            self.vx = CGFloat.random(in: -8...8)
            self.scale = scale
            self.swayPhase = CGFloat.random(in: 0...6.28)
            self.swayFreq = CGFloat.random(in: 0.75...1.25)

            let w = 44.0 * scale
            let h = 56.0 * scale
            glow = SKSpriteNode(texture: glowTex, size: CGSize(width: w * 2.1, height: h * 1.9))
            glow.blendMode = .add
            glow.color = NSColor(calibratedRed: 1.0, green: 0.74, blue: 0.34, alpha: 1.0)
            glow.colorBlendFactor = 1.0
            glow.alpha = 0.52
            glow.position = CGPoint(x: 0, y: -h * 0.12)

            body = SKSpriteNode(texture: lanternTex, size: CGSize(width: w, height: h))
            body.blendMode = .alpha

            root.addChild(glow)
            root.addChild(body)
            root.position = pos
            root.zPosition = 0.5 + scale * 0.4
            root.alpha = 0
        }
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
    private let starLayer = SKNode()
    private let fireflyLayer = SKNode()
    private let lanternLayer = SKNode()
    private let moonNode = SKSpriteNode()
    private let meteorLayer = SKNode()
    private let dustLayer = SKNode()

    private(set) var fireflies: [Firefly] = []
    private(set) var stars: [Star] = []
    private(set) var lanterns: [SkyLantern] = []
    private(set) var activeMeteors: [Meteor] = []
    private(set) var dustMotes: [Stardust] = []
    private var dustPool: [SKSpriteNode] = []
    private var companionReactCooldown: [UUID: CGFloat] = [:]
    private(set) var companionReactionCountForTest = 0

    // 兼容现有测试断言的只读属性
    var visibleFireflyCountForTest: Int { fireflies.filter { !$0.root.isHidden }.count }
    var perchedFireflyCountForTest: Int { fireflies.filter { !$0.root.isHidden && $0.perched }.count }
    var moonHiddenForTest: Bool { moonNode.isHidden }
    var lanternActiveForTest: Bool { !lanterns.isEmpty }
    var auroraPhaseForTest: Float { Float(nightTime) }
    var paletteC1ForTest: vector_float3 { lastPalette.0 }

    private var fireflyHaloTex: SKTexture?
    private var fireflyCoreTex: SKTexture?
    private var starTex: SKTexture?
    private var meteorTex: SKTexture?
    private var lanternTex: SKTexture?
    private var nightTime: CGFloat = 0
    private var lastPalette: (vector_float3, vector_float3, vector_float3) = paletteColors(index: 0, time: 0)
    private var meteorCooldown: CGFloat = 5.0
    private var showerRemaining: Int = 0
    private var showerGap: CGFloat = 0
    private var lanternCooldown: CGFloat = 3.5
    private var lastTrailMouse = CGPoint.zero

    func install(in world: DesktopWorld) {
        root.zPosition = -1.8
        if root.parent == nil { world.world.addChild(root) }

        fireflyHaloTex = Self.makeFireflyHaloTexture()
        fireflyCoreTex = Self.makeFireflyCoreTexture()
        starTex = Self.makeStarTexture()
        meteorTex = Self.makeMeteorTexture()
        lanternTex = Self.loadSkyLanternTexture()

        starLayer.zPosition = 0.2
        fireflyLayer.zPosition = 0.6
        moonNode.zPosition = 0.7
        moonNode.blendMode = .alpha
        moonNode.texture = Self.makeMoonTexture(phase: Self.lunarPhase())
        moonNode.size = CGSize(width: 62, height: 62)

        lanternLayer.zPosition = 0.9
        meteorLayer.zPosition = 1.4
        dustLayer.zPosition = 1.6

        if starLayer.parent == nil { root.addChild(starLayer) }
        if fireflyLayer.parent == nil { root.addChild(fireflyLayer) }
        if moonNode.parent == nil { root.addChild(moonNode) }
        if lanternLayer.parent == nil { root.addChild(lanternLayer) }
        if meteorLayer.parent == nil { root.addChild(meteorLayer) }
        if dustLayer.parent == nil { root.addChild(dustLayer) }

        world.preparePrecipitation(theme)
        world.layoutNightSky()
        resize(in: world)
    }

    func resize(in world: DesktopWorld) {
        let size = world.size
        guard size.width > 10, size.height > 10 else { return }
        rebuildFireflies(size: size)
        rebuildStars(size: size)
        moonNode.position = CGPoint(x: size.width - max(84, size.width * 0.09),
                                    y: size.height - max(58, size.height * 0.078))
    }

    func step(in world: DesktopWorld, dt: CGFloat) {
        let size = world.size
        guard size.width > 10, size.height > 10 else { return }
        let lowPower = Cfg.saveBattery
        let speedScale = max(0.1, Cfg.auroraSpeed)
        nightTime += dt * speedScale

        let pal = Self.paletteColors(index: Cfg.auroraPalette, time: nightTime)
        lastPalette = pal

        // 1. 立体呼吸流萤（窗口与 Dock 顶边停落 + 鼠标轻拂惊飞 + 飞舞高度区）
        stepFireflies(in: world, dt: dt, size: size, speedScale: speedScale, lowPower: lowPower, palette: pal)

        // 2. 细碎星屑飘舞（0% 完全清零，100% 满天微芒星屑）
        stepStars(dt: dt, size: size, lowPower: lowPower, palette: pal)

        // 3. 真实月相弯月
        moonNode.isHidden = !Cfg.auroraMoon
        if Cfg.auroraMoon {
            moonNode.alpha = 0.88 + 0.08 * sin(world.t * 0.65)
        }

        // 4. 3D 飘浮孔明灯（氛围彩蛋，替代旧版矢量星鲸）
        stepLanterns(dt: dt, size: size, mouse: world.localMouse, lowPower: lowPower)

        // 5. 针尖流星与流星雨
        stepMeteors(dt: dt, size: size, lowPower: lowPower)

        // 6. 鼠标星尘（低性能模式下同样生效，自动节流粒子上限）
        stepMouseTrails(dt: dt, mouse: world.localMouse, lowPower: lowPower, palette: pal)

        // 7. 星夜桌面伙伴（复用统一运动 + 扑萤火虫 / 仰望孔明灯 / 流星许愿 / 扑接星尘联动）
        if Cfg.auroraBuddies && !world.hiddenForFullscreen {
            world.stepUmbrellaWalkers(dt, waterLevel: 0)
            stepCompanionReactions(in: world, dt: dt, palette: pal)
        }
    }

    func detach(from world: DesktopWorld) {
        clearDynamicEffects()
        fireflies.removeAll()
        fireflyLayer.removeAllChildren()
        stars.removeAll()
        starLayer.removeAllChildren()
        companionReactCooldown.removeAll()
        root.removeFromParent()
    }

    /// 用户打开「孔明灯」开关时立刻放飞，给予即时惊喜
    func summonWhaleSoon() {
        lanternCooldown = min(lanternCooldown, 0.12)
    }

    /// 用户调高流星频率时立即缩短冷却
    func nudgeMeteorSoon() {
        if Cfg.auroraMeteorRate > 0.01 { meteorCooldown = min(meteorCooldown, 0.9) }
    }

    /// 召唤一场璀璨流星雨（同时升起 2 盏祈愿孔明灯并引发地面伙伴全员抬头许愿雀跃）
    func triggerShower(in world: DesktopWorld) {
        world.boostFocusVisibility(seconds: 5.5)
        let burst = Cfg.saveBattery ? 6 : 11
        showerRemaining += burst
        showerGap = 0
        spawnMeteor(size: world.size, kind: .fireball)
        spawnMeteor(size: world.size, kind: .standard)
        if Cfg.auroraWhale && lanterns.count < 4 {
            spawnLantern(size: world.size, startLow: true)
        }
        reactCompanionsToShower(in: world)
    }

    // MARK: - 5 套流萤配色（暖金 / 翠萤 / 冰蓝 / 樱粉 / 幻彩循环）

    static func paletteColors(index: Int, time: CGFloat) -> (vector_float3, vector_float3, vector_float3) {
        let palettes: [(vector_float3, vector_float3, vector_float3)] = [
            // 0 暖金流萤（《萤火之森》暖琥珀金 + 蜂蜜黄 + 柔桃金）
            (vector_float3(1.00, 0.86, 0.36), vector_float3(1.00, 0.72, 0.24), vector_float3(1.00, 0.94, 0.68)),
            // 1 翠绿萤火（仲夏林间青萤 + 翡翠薄荷 + 暖黄芯）
            (vector_float3(0.46, 0.98, 0.56), vector_float3(0.22, 0.92, 0.78), vector_float3(0.86, 1.00, 0.56)),
            // 2 冰蓝星屑（月夜冰蓝 + 琉璃青 + 星光银）
            (vector_float3(0.38, 0.84, 1.00), vector_float3(0.56, 0.68, 1.00), vector_float3(0.84, 0.95, 1.00)),
            // 3 樱粉星灯（梦幻樱粉 + 晚霞蜜桃 + 薰衣草紫）
            (vector_float3(1.00, 0.58, 0.78), vector_float3(1.00, 0.76, 0.58), vector_float3(0.78, 0.56, 1.00)),
        ]
        if (0..<palettes.count).contains(index) { return palettes[index] }
        // 4 幻彩循环：4 套配色平滑呼吸流转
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

    private static func nsColor(_ v: vector_float3) -> NSColor {
        NSColor(calibratedRed: CGFloat(v.x), green: CGFloat(v.y), blue: CGFloat(v.z), alpha: 1.0)
    }

    // MARK: - 立体呼吸流萤（窗口边缘停落 + 鼠标轻拂惊飞）

    private func rebuildFireflies(size: CGSize) {
        fireflyLayer.removeAllChildren()
        fireflies.removeAll()
        guard let haloTex = fireflyHaloTex, let coreTex = fireflyCoreTex else { return }
        let total = 56
        for i in 0..<total {
            let depth = rnd(0.45, 1.0)
            let x = rnd(24, max(26, size.width - 24))
            let y = rnd(36, max(40, size.height - 46))
            let vel = CGVector(dx: rnd(-20, 20), dy: rnd(-14, 14))
            let ff = Firefly(
                pos: CGPoint(x: x, y: y), vel: vel, depth: depth,
                phase: rnd(0, 6.28), pulseFreq: rnd(1.3, 2.7),
                wanderSeed: rnd(0, 100), threshold: CGFloat(i) / CGFloat(total),
                colorSlot: i % 3, haloTex: haloTex, coreTex: coreTex
            )
            fireflyLayer.addChild(ff.root)
            fireflies.append(ff)
        }
    }

    private func stepFireflies(in world: DesktopWorld, dt: CGFloat, size: CGSize,
                               speedScale: CGFloat, lowPower: Bool,
                               palette: (vector_float3, vector_float3, vector_float3)) {
        let density = Cfg.auroraBrightness
        let stride = lowPower ? 2 : 1
        let allowPerch = Cfg.auroraIdle
        let mouse = world.localMouse
        // 活动高度控制（10% 集中贴近底部与窗边，100% 满屏自由穿梭）
        let maxFlyY = max(140, size.height * (0.20 + Cfg.auroraHeight * 0.78))
        let colors = [Self.nsColor(palette.0), Self.nsColor(palette.1), Self.nsColor(palette.2)]

        // 汇总可停落边缘（所有可见窗口顶边 + Dock 顶边）
        var ledges: [(minX: CGFloat, maxX: CGFloat, y: CGFloat)] = []
        if allowPerch {
            for win in world.visibleWindows where win.rect.width > 90 && win.rect.maxY > 40 && win.rect.maxY < size.height - 28 {
                ledges.append((win.rect.minX + 18, win.rect.maxX - 18, win.rect.maxY + 2))
            }
            if let dock = world.dockRect, dock.width > 80 {
                ledges.append((dock.minX + 18, dock.maxX - 18, dock.maxY + 2))
            }
        }

        for (i, ff) in fireflies.enumerated() {
            if density <= 0.005 || (stride == 2 && i % 2 == 1) || ff.threshold >= density {
                ff.root.isHidden = true
                ff.perched = false
                continue
            }
            ff.root.isHidden = false
            let col = colors[ff.colorSlot % colors.count]
            ff.halo.color = col
            ff.core.color = col

            // 鼠标轻拂惊飞 / 吸引环绕
            let dxM = ff.pos.x - mouse.x
            let dyM = ff.pos.y - mouse.y
            let distM = hypot(dxM, dyM)

            if ff.perched {
                ff.perchRemaining -= dt
                if !allowPerch || ff.perchRemaining <= 0 || distM < 82 {
                    ff.perched = false
                    ff.perchCooldown = rnd(5.0, 11.0)
                    let pushX = distM < 82 && distM > 1 ? (dxM / distM) * 48 : rnd(-22, 22)
                    ff.vel = CGVector(dx: pushX, dy: rnd(26, 52))
                } else {
                    // 停落时微微呼吸轻颤
                    let breathe = 0.55 + 0.45 * sin(world.t * (ff.pulseFreq * 0.85) + ff.phase)
                    ff.halo.alpha = (0.34 + 0.46 * breathe) * ff.depth
                    ff.core.alpha = 0.72 + 0.28 * breathe
                    ff.halo.setScale(0.86 + 0.28 * breathe)
                    ff.root.position = CGPoint(x: ff.pos.x, y: ff.pos.y + sin(world.t * 2.2 + ff.phase) * 0.8)
                    continue
                }
            }

            if ff.perchCooldown > 0 { ff.perchCooldown = max(0, ff.perchCooldown - dt) }

            // 有机平滑曲线漫游（类似旋度流场的夏夜萤火轨迹）
            let tW = nightTime * 0.75 + ff.wanderSeed
            let ax = sin(tW * 1.13 + ff.pos.y * 0.006) * 28.0 + cos(tW * 0.67) * 16.0
            let ay = cos(tW * 0.94 + ff.pos.x * 0.005) * 22.0 + sin(tW * 0.53) * 12.0
            ff.vel.dx += ax * dt * speedScale
            ff.vel.dy += ay * dt * speedScale

            // 柔顺回到设定飘浮高度带内
            if ff.pos.y > maxFlyY {
                ff.vel.dy -= (ff.pos.y - maxFlyY) * 0.45 * dt
            } else if ff.pos.y < 32 {
                ff.vel.dy += (32 - ff.pos.y) * 0.9 * dt
            }
            if ff.pos.x < 24 { ff.vel.dx += 38 * dt }
            if ff.pos.x > size.width - 24 { ff.vel.dx -= 38 * dt }

            // 鼠标靠近：近距轻拂惊散，中距在开启星尘时轻微追光环绕
            if distM < 75 && distM > 1 {
                let f = (1.0 - distM / 75.0) * 185.0
                ff.vel.dx += (dxM / distM) * f * dt
                ff.vel.dy += ((dyM / distM) * f + 32.0) * dt
            } else if Cfg.auroraTrails && distM >= 75 && distM < 210 {
                // 温和旋涡环绕鼠标星尘
                let tx = -dyM / distM
                let ty = dxM / distM
                ff.vel.dx += (tx * 24.0 - (dxM / distM) * 12.0) * dt
                ff.vel.dy += (ty * 24.0 - (dyM / distM) * 12.0) * dt
            }

            // 空气阻尼限速
            let maxSpd = (34.0 + ff.depth * 32.0) * max(0.35, min(2.2, speedScale))
            let curSpd = hypot(ff.vel.dx, ff.vel.dy)
            if curSpd > maxSpd {
                let s = maxSpd / curSpd
                ff.vel.dx *= s; ff.vel.dy *= s
            }
            let damp = pow(0.96, dt * 60)
            ff.vel.dx *= damp; ff.vel.dy *= damp

            ff.pos.x += ff.vel.dx * dt * (0.65 + 0.35 * ff.depth)
            ff.pos.y += ff.vel.dy * dt * (0.65 + 0.35 * ff.depth)

            // 检测是否轻轻落在窗口或 Dock 顶边歇脚
            if allowPerch && ff.perchCooldown <= 0 && ff.vel.dy < 8 && !ledges.isEmpty {
                for ledge in ledges {
                    if ff.pos.x >= ledge.minX && ff.pos.x <= ledge.maxX && abs(ff.pos.y - ledge.y) < 6.0 {
                        ff.pos.y = ledge.y
                        ff.perched = true
                        ff.perchRemaining = rnd(3.5, 7.5)
                        ff.vel = .zero
                        break
                    }
                }
            }

            // 自然发光呼吸脉冲（仿真实萤火虫缓慢明暗闪烁）
            let rawWave = sin(world.t * ff.pulseFreq + ff.phase)
            let glowPulse = pow(max(0, 0.5 + 0.5 * rawWave), 1.35)
            ff.halo.alpha = (0.18 + 0.68 * glowPulse) * (0.55 + 0.45 * ff.depth)
            ff.core.alpha = (0.38 + 0.62 * glowPulse) * (0.65 + 0.35 * ff.depth)
            ff.halo.setScale(0.76 + 0.42 * glowPulse)
            ff.root.position = ff.pos
        }
    }

    // MARK: - 细碎星屑飘舞

    private func rebuildStars(size: CGSize) {
        starLayer.removeAllChildren()
        stars.removeAll()
        guard let tex = starTex else { return }
        let total = 72
        for i in 0..<total {
            let x = rnd(16, max(20, size.width - 16))
            let y = rnd(size.height * 0.22, max(size.height * 0.24, size.height - 26))
            let bright = (i % 6 == 0)
            let s: CGFloat = bright ? rnd(5.0, 7.6) : rnd(2.4, 4.4)
            let node = SKSpriteNode(texture: tex, size: CGSize(width: s, height: s))
            node.position = CGPoint(x: x, y: y)
            node.colorBlendFactor = 0.65
            node.blendMode = .alpha
            starLayer.addChild(node)
            stars.append(Star(
                node: node, pos: CGPoint(x: x, y: y),
                driftVel: CGVector(dx: rnd(-5.5, 5.5), dy: rnd(-4.0, 3.0)),
                phase: rnd(0, 6.28), freq: rnd(1.4, 3.6),
                baseAlpha: bright ? rnd(0.72, 0.96) : rnd(0.36, 0.68),
                threshold: CGFloat(i) / CGFloat(total)
            ))
        }
    }

    private func stepStars(dt: CGFloat, size: CGSize, lowPower: Bool,
                           palette: (vector_float3, vector_float3, vector_float3)) {
        let starDensity = Cfg.auroraStars
        let stride = lowPower ? 2 : 1
        let c0 = Self.nsColor(palette.2)
        let c1 = NSColor(calibratedRed: 0.88, green: 0.95, blue: 1.0, alpha: 1)
        let speed = max(0.2, Cfg.auroraSpeed)
        for i in stars.indices {
            let s = stars[i]
            if starDensity <= 0.005 || (stride == 2 && i % 2 == 1) || s.threshold >= starDensity {
                s.node.isHidden = true
                continue
            }
            s.node.isHidden = false
            var p = s.pos
            p.x += s.driftVel.dx * dt * speed
            p.y += s.driftVel.dy * dt * speed
            if p.x < 12 { p.x = size.width - 14 }
            if p.x > size.width - 12 { p.x = 14 }
            if p.y < size.height * 0.16 { p.y = size.height - 28 }
            if p.y > size.height - 24 { p.y = size.height * 0.20 }
            stars[i].pos = p
            s.node.position = p
            s.node.color = (i % 2 == 0) ? c0 : c1
            let tw = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(worldTimeApprox() * s.freq + s.phase), 1.4)
            s.node.alpha = s.baseAlpha * tw * (0.55 + 0.45 * starDensity)
        }
    }

    private func worldTimeApprox() -> CGFloat { nightTime }

    // MARK: - 3D 飘浮孔明灯（氛围彩蛋）

    private func stepLanterns(dt: CGFloat, size: CGSize, mouse: CGPoint, lowPower: Bool) {
        guard Cfg.auroraWhale else {
            if !lanterns.isEmpty {
                lanterns.forEach { $0.root.removeFromParent() }
                lanterns.removeAll()
            }
            return
        }
        let maxLanterns = lowPower ? 2 : 4
        if lanterns.count < maxLanterns {
            lanternCooldown -= dt
            if lanternCooldown <= 0 {
                spawnLantern(size: size, startLow: true)
                lanternCooldown = rnd(5.5, 11.5)
            }
        }
        for i in lanterns.indices.reversed() {
            let l = lanterns[i]
            l.age += dt
            let sway = sin(l.age * l.swayFreq + l.swayPhase)
            // 鼠标拂过时给灯笼一阵柔和热气流轻推
            let dxM = l.pos.x - mouse.x
            let dyM = l.pos.y - mouse.y
            let distM = hypot(dxM, dyM)
            if distM < 90 && distM > 1 {
                let push = (1.0 - distM / 90.0) * 65.0
                l.vx += (dxM / distM) * push * dt
            }
            l.vx *= pow(0.97, dt * 60)
            l.pos.x += (l.vx + sway * 11.0) * dt
            l.pos.y += l.vy * dt * max(0.35, min(2.0, Cfg.auroraSpeed))

            l.root.position = l.pos
            l.root.zRotation = sway * 0.065 - max(-0.12, min(0.12, l.vx * 0.002))

            // 暖烛光微弱摇曳呼吸
            let flicker = 0.84 + 0.16 * sin(l.age * 7.2 + l.swayPhase) * cos(l.age * 3.1)
            l.glow.alpha = 0.44 * flicker
            l.glow.setScale(0.95 + 0.09 * flicker)

            let fadeIn = min(1.0, l.age / 1.1)
            let fadeOut = l.pos.y > size.height - 90 ? max(0, (size.height + 40 - l.pos.y) / 130.0) : 1.0
            l.root.alpha = fadeIn * fadeOut * (0.76 + 0.22 * l.scale)

            // 偶尔飘落极细暖金烛火火星
            if !lowPower {
                l.emberAcc += dt
                if l.emberAcc >= 0.42 {
                    l.emberAcc = 0
                    spawnDust(at: CGPoint(x: l.pos.x + rnd(-5, 5), y: l.pos.y - 24 * l.scale),
                              vel: CGVector(dx: rnd(-10, 10), dy: rnd(-24, -10)),
                              color: NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.34, alpha: 1),
                              size: rnd(2.4, 3.8), life: rnd(0.55, 0.95))
                }
            }

            if l.pos.y > size.height + 70 || l.pos.x < -100 || l.pos.x > size.width + 100 {
                l.root.removeFromParent()
                lanterns.remove(at: i)
            }
        }
    }

    private func spawnLantern(size: CGSize, startLow: Bool) {
        guard let tex = lanternTex, let glowTex = fireflyHaloTex else { return }
        let scale = rnd(0.72, 1.18)
        let x = rnd(size.width * 0.08, size.width * 0.92)
        let y: CGFloat = startLow ? rnd(-20, size.height * 0.12) : rnd(size.height * 0.15, size.height * 0.45)
        let vy = rnd(22, 38) * (0.85 + 0.25 * scale)
        let lantern = SkyLantern(pos: CGPoint(x: x, y: y), vy: vy, scale: scale, lanternTex: tex, glowTex: glowTex)
        lanternLayer.addChild(lantern.root)
        lanterns.append(lantern)
    }

    // MARK: - 针尖流星与流星雨

    private enum MeteorKind { case standard, fireball, wishing }

    private func stepMeteors(dt: CGFloat, size: CGSize, lowPower: Bool) {
        if showerRemaining > 0 {
            showerGap -= dt
            if showerGap <= 0 {
                showerRemaining -= 1
                showerGap = rnd(0.14, 0.34)
                let kind: MeteorKind = (showerRemaining == 0 && CGFloat.random(in: 0...1) < 0.35) ? .wishing
                    : (CGFloat.random(in: 0...1) < 0.22 ? .fireball : .standard)
                spawnMeteor(size: size, kind: kind)
            }
        }

        let rate = Cfg.auroraMeteorRate
        if rate > 0.01 {
            meteorCooldown -= dt * rate
            if meteorCooldown <= 0 {
                meteorCooldown = rnd(3.2, 8.5)
                let roll = CGFloat.random(in: 0...1)
                if roll < 0.10 {
                    spawnMeteor(size: size, kind: .wishing)
                } else if roll < 0.26 {
                    spawnMeteor(size: size, kind: .fireball)
                } else if roll < 0.46 {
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
                if m.sparkAcc >= 0.048 {
                    m.sparkAcc = 0
                    spawnDust(at: m.pos,
                              vel: CGVector(dx: rnd(-16, 16), dy: rnd(-24, 8)),
                              color: m.isGold ? NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.42, alpha: 1) : .white,
                              size: rnd(2.6, 4.6), life: rnd(0.30, 0.52))
                }
            }
        }
    }

    private func spawnMeteor(size: CGSize, kind: MeteorKind) {
        guard let tex = meteorTex else { return }
        let startX = rnd(size.width * 0.14, size.width * 0.94)
        let startY = rnd(size.height * 0.68, size.height * 0.97)
        let angle = rnd(-2.62, -2.26)
        let speed: CGFloat = kind == .fireball ? rnd(620, 820) : rnd(440, 620)
        let vel = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
        let dur: CGFloat = kind == .fireball ? rnd(0.85, 1.15) : rnd(0.55, 0.88)

        let m = Meteor(pos: CGPoint(x: startX, y: startY), vel: vel, duration: dur, isGold: kind == .wishing)
        let tailLen: CGFloat = kind == .fireball ? 155 : (kind == .wishing ? 130 : 96)
        let tailH: CGFloat = kind == .fireball ? 4.2 : 2.6
        let tail = SKSpriteNode(texture: tex, size: CGSize(width: tailLen, height: tailH))
        tail.anchorPoint = CGPoint(x: 1.0, y: 0.5)
        tail.blendMode = .alpha
        tail.color = kind == .wishing
            ? NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.36, alpha: 1)
            : (kind == .fireball
                ? NSColor(calibratedRed: 0.72, green: 0.96, blue: 1.0, alpha: 1)
                : NSColor(calibratedRed: 0.96, green: 0.94, blue: 0.82, alpha: 1))
        tail.colorBlendFactor = 0.75
        m.root.addChild(tail)
        m.root.zRotation = atan2(vel.dy, vel.dx)
        m.root.position = m.pos
        m.root.alpha = 0
        meteorLayer.addChild(m.root)
        activeMeteors.append(m)
    }

    // MARK: - 鼠标星尘与粒子池

    private func stepMouseTrails(dt: CGFloat, mouse: CGPoint, lowPower: Bool,
                                 palette: (vector_float3, vector_float3, vector_float3)) {
        if Cfg.auroraTrails {
            let minDist: CGFloat = lowPower ? 26 : 13
            let maxCount = lowPower ? 18 : 36
            let dist = hypot(mouse.x - lastTrailMouse.x, mouse.y - lastTrailMouse.y)
            if dist > minDist && dist < 420 && dustMotes.count < maxCount {
                spawnDust(at: CGPoint(x: mouse.x + rnd(-4, 4), y: mouse.y + rnd(-4, 4)),
                          vel: CGVector(dx: rnd(-14, 14), dy: rnd(-20, 10)),
                          color: Self.nsColor(palette.0),
                          size: rnd(3.8, 6.4), life: rnd(0.48, 0.88))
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
                d.node.alpha = (1.0 - p) * 0.90
                let sc = 1.0 - p * 0.55
                d.node.xScale = sc; d.node.yScale = sc
            }
        }
    }

    private func spawnDust(at pt: CGPoint, vel: CGVector, color: NSColor, size: CGFloat, life: CGFloat) {
        guard dustMotes.count < 40, let tex = starTex else { return }
        let node: SKSpriteNode
        if let reused = dustPool.popLast() {
            node = reused
            node.isHidden = false
        } else {
            node = SKSpriteNode(texture: tex)
            node.blendMode = .alpha
            dustLayer.addChild(node)
        }
        node.size = CGSize(width: size, height: size)
        node.position = pt
        node.color = color
        node.colorBlendFactor = 0.85
        node.alpha = 0.90
        node.xScale = 1; node.yScale = 1
        dustMotes.append(Stardust(node: node, vel: vel, life: life))
    }

    // MARK: - 星夜流萤 × 桌面伙伴深度联动（扑萤火虫 / 仰望孔明灯 / 流星许愿 / 扑接星尘）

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
                          color: NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.38, alpha: 1),
                          size: rnd(3.2, 5.2), life: rnd(0.55, 0.95))
            }
        }
    }

    private func stepCompanionReactions(in world: DesktopWorld, dt: CGFloat,
                                        palette: (vector_float3, vector_float3, vector_float3)) {
        let walkers = world.umbrellaWalkers
        guard !walkers.isEmpty else { return }
        for (id, cd) in companionReactCooldown {
            let next = cd - dt
            if next <= 0 { companionReactCooldown.removeValue(forKey: id) }
            else { companionReactCooldown[id] = next }
        }

        // 1. 流萤色共鸣挂饰
        let charmTint = Self.nsColor(palette.0)
        let pulse = 0.84 + 0.16 * sin(world.t * 2.6)
        for u in walkers {
            if let charm = u.auroraAccessory {
                charm.color = charmTint
                charm.colorBlendFactor = 0.58
                charm.alpha = pulse
            }
        }

        // 2. 扑萤火虫！低飞流萤靠近小精灵时，伙伴会转身冲刺起跳扑萤，流萤惊起并迸出星花
        for u in walkers where !u.dragging && !u.gliding && !u.root.isHidden {
            guard (companionReactCooldown[u.id] ?? 0) <= 0 else { continue }
            var targetFF: Firefly?
            var bestDist: CGFloat = 155
            for ff in fireflies where !ff.root.isHidden {
                guard ff.pos.y <= u.y + 125 else { continue }
                let d = hypot(ff.pos.x - u.x, ff.pos.y - (u.y + 34))
                if d < bestDist {
                    bestDist = d
                    targetFF = ff
                }
            }
            if let ff = targetFF {
                u.dir = ff.pos.x >= u.x ? 1 : -1
                if bestDist < 54 {
                    if u.hopY < 4 && u.hopVy <= 0 {
                        u.hopVy = rnd(118, 152)
                        u.squash = 0.18
                    }
                    ff.perched = false
                    ff.perchCooldown = 6.0
                    ff.vel = CGVector(dx: rnd(-38, 38), dy: rnd(62, 105))
                    companionReactCooldown[u.id] = rnd(3.2, 5.4)
                    companionReactionCountForTest += 1
                    world.spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66),
                                          symbols: ["✨", "💛", "🌟"], allowInLowPower: true)
                    for k in 0..<5 {
                        let ang = CGFloat(k) * (.pi * 2 / 5) + rnd(-0.2, 0.2)
                        spawnDust(at: ff.pos,
                                  vel: CGVector(dx: cos(ang) * rnd(28, 56), dy: sin(ang) * rnd(22, 54) + 18),
                                  color: charmTint, size: rnd(3.2, 5.2), life: rnd(0.45, 0.78))
                    }
                    continue
                } else if case .walk = u.behavior {
                    u.behavior = .dashBurst(remaining: 0.65)
                    u.behaviorCooldown = 1.4
                    companionReactCooldown[u.id] = 1.2
                    companionReactionCountForTest += 1
                    continue
                }
            }

            // 3. 追逐鼠标星尘
            if Cfg.auroraTrails && !dustMotes.isEmpty {
                var nearestDist: CGFloat = 185
                var targetPt: CGPoint?
                for mote in dustMotes {
                    let p = mote.node.position
                    guard p.y <= u.y + 145 else { continue }
                    let d = hypot(p.x - u.x, p.y - (u.y + 32))
                    if d < nearestDist { nearestDist = d; targetPt = p }
                }
                if let p = targetPt {
                    u.dir = p.x >= u.x ? 1 : -1
                    if nearestDist < 56 {
                        if u.hopY < 4 && u.hopVy <= 0 {
                            u.hopVy = rnd(112, 145)
                            u.squash = 0.18
                        }
                        companionReactCooldown[u.id] = rnd(2.4, 3.8)
                        companionReactionCountForTest += 1
                        world.spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 64),
                                              symbols: ["✨", "⭐", "💛"], allowInLowPower: true)
                        for k in 0..<5 {
                            let ang = CGFloat(k) * (.pi * 2 / 5)
                            spawnDust(at: CGPoint(x: u.x, y: u.y + 42),
                                      vel: CGVector(dx: cos(ang) * rnd(30, 58), dy: sin(ang) * rnd(24, 52) + 16),
                                      color: charmTint, size: rnd(3.2, 5.0), life: rnd(0.42, 0.72))
                        }
                    } else if case .walk = u.behavior {
                        u.behavior = .dashBurst(remaining: 0.75)
                        u.behaviorCooldown = 1.5
                        companionReactCooldown[u.id] = 1.4
                        companionReactionCountForTest += 1
                    }
                    continue
                }
            }

            // 4. 仰望孔明灯
            for lantern in lanterns where lantern.pos.y > u.y + 20 && lantern.pos.y < u.y + 340 {
                if abs(u.x - lantern.pos.x) < 165 {
                    u.dir = lantern.pos.x >= u.x ? 1 : -1
                    u.behavior = .waveAtYou(remaining: 2.0, duration: 2.0)
                    u.behaviorCooldown = rnd(3.0, 4.4)
                    companionReactCooldown[u.id] = rnd(7.0, 11.0)
                    companionReactionCountForTest += 1
                    world.spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66),
                                          symbols: ["🏮", "✨", "💛"], allowInLowPower: true)
                    break
                }
            }
        }

        // 5. 偶发自然流星划落：最近的 1 位伙伴抬头许愿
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

    private func clearDynamicEffects() {
        for m in activeMeteors { m.root.removeFromParent() }
        activeMeteors.removeAll()
        for l in lanterns { l.root.removeFromParent() }
        lanterns.removeAll()
        for d in dustMotes { d.node.removeFromParent() }
        dustMotes.removeAll()
        for p in dustPool { p.removeFromParent() }
        dustPool.removeAll()
        showerRemaining = 0
    }

    // MARK: - 真实月相 & 纹理烘焙 / 资源加载

    static func lunarPhase(date: Date = Date()) -> CGFloat {
        let refNewMoon: TimeInterval = 947_182_440
        let synodicMonth: TimeInterval = 29.53058867 * 86_400
        let elapsed = date.timeIntervalSince1970 - refNewMoon
        let mod = elapsed.truncatingRemainder(dividingBy: synodicMonth)
        let frac = (mod < 0 ? mod + synodicMonth : mod) / synodicMonth
        return CGFloat(frac)
    }

    private static func loadSkyLanternTexture() -> SKTexture {
        var candidates: [URL] = []
        if let res = Bundle.main.resourceURL {
            candidates.append(res.appendingPathComponent("sky_lantern.png"))
        }
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        candidates.append(cwd.appendingPathComponent("assets/sky_lantern.png"))
        for url in candidates where FileManager.default.fileExists(atPath: url.path) {
            if let img = NSImage(contentsOf: url) {
                return SKTexture(image: img)
            }
        }
        // 兜底精致手绘暖灯（离线测试缺失资源时使用）
        let w: CGFloat = 64, h: CGFloat = 82
        let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()
            let rect = CGRect(x: 10, y: 12, width: w - 20, height: h - 22)
            let p = CGPath(roundedRect: rect, cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.saveGState()
            ctx.addPath(p); ctx.clip()
            if let g = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1.00, green: 0.96, blue: 0.72, alpha: 0.96),
                CGColor(red: 0.98, green: 0.72, blue: 0.34, alpha: 0.92),
                CGColor(red: 0.84, green: 0.46, blue: 0.22, alpha: 0.88),
            ] as CFArray, locations: [0, 0.55, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: w * 0.5, y: 20), startRadius: 2,
                                       endCenter: CGPoint(x: w * 0.5, y: h * 0.58), endRadius: h * 0.55, options: [.drawsAfterEndLocation])
            }
            ctx.restoreGState()
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeFireflyHaloTexture() -> SKTexture {
        let s: CGFloat = 48
        let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let c = CGPoint(x: s * 0.5, y: s * 0.5)
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.88),
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.34),
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.08),
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.0),
            ] as CFArray, locations: [0, 0.28, 0.62, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.48, options: [.drawsBeforeStartLocation])
            }
            return true
        }
        return SKTexture(image: img)
    }

    private static func makeFireflyCoreTexture() -> SKTexture {
        let s: CGFloat = 20
        let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let c = CGPoint(x: s * 0.5, y: s * 0.5)
            // 清晰柔边萤火珠核：内白炽、中饱和发光、外柔化，白底黑底软件都晶莹可见
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 1, green: 1, blue: 0.96, alpha: 1.0),
                CGColor(red: 1, green: 0.94, blue: 0.72, alpha: 0.92),
                CGColor(red: 0.92, green: 0.78, blue: 0.42, alpha: 0.35),
                CGColor(red: 0.92, green: 0.78, blue: 0.42, alpha: 0.0),
            ] as CFArray, locations: [0, 0.36, 0.70, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.48, options: [.drawsBeforeStartLocation])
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
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
                CGColor(red: 1, green: 1, blue: 1, alpha: 1.0),
                CGColor(red: 1, green: 0.96, blue: 0.88, alpha: 0.62),
                CGColor(red: 0.90, green: 0.94, blue: 1.0, alpha: 0.14),
                CGColor(red: 0.90, green: 0.94, blue: 1.0, alpha: 0.0),
            ] as CFArray, locations: [0, 0.22, 0.52, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.46, options: [.drawsBeforeStartLocation])
            }
            ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.42))
            ctx.setLineWidth(0.7)
            ctx.move(to: CGPoint(x: c.x - 6.0, y: c.y)); ctx.addLine(to: CGPoint(x: c.x + 6.0, y: c.y))
            ctx.move(to: CGPoint(x: c.x, y: c.y - 6.0)); ctx.addLine(to: CGPoint(x: c.x, y: c.y + 6.0))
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
                CGColor(red: 1.0, green: 0.94, blue: 0.78, alpha: 0.55),
                CGColor(red: 1, green: 1, blue: 1, alpha: 0.98),
            ] as CFArray, locations: [0.0, 0.70, 1.0]) {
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
                CGColor(red: 1.0, green: 0.92, blue: 0.72, alpha: 0.0),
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
            // 柔和暖月晕
            if let halo = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1.00, green: 0.94, blue: 0.78, alpha: 0.24),
                CGColor(red: 1.00, green: 0.88, blue: 0.62, alpha: 0.07),
                CGColor(red: 1.00, green: 0.88, blue: 0.62, alpha: 0.0),
            ] as CFArray, locations: [0, 0.45, 1]) {
                ctx.drawRadialGradient(halo, startCenter: c, startRadius: 0, endCenter: c, endRadius: s * 0.48, options: [.drawsBeforeStartLocation])
            }
            // 独立透明图层绘制干净月牙（绝不侵蚀外月晕，白底黑底都干净）
            let r: CGFloat = 20
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.clip()
            if let disc = CGGradient(colorsSpace: cs, colors: [
                CGColor(red: 1.00, green: 0.97, blue: 0.86, alpha: 0.98),
                CGColor(red: 0.98, green: 0.88, blue: 0.64, alpha: 0.95),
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
}
