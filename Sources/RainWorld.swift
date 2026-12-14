import Cocoa
import SpriteKit

// MARK: - 雨日童话纹理（纤细玻璃雨丝 + 晶莹水珠）

@MainActor func makeRainDropTexture() -> SKTexture {
    let w: CGFloat = 12, h: CGFloat = 128
    let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let cx = w * 0.5
        let path = CGMutablePath()
        path.move(to: CGPoint(x: cx, y: h * 0.98))
        path.addQuadCurve(to: CGPoint(x: cx + 2.3, y: h * 0.08), control: CGPoint(x: cx + 1.4, y: h * 0.44))
        path.addArc(center: CGPoint(x: cx, y: h * 0.08), radius: 2.3, startAngle: 0, endAngle: .pi, clockwise: true)
        path.addQuadCurve(to: CGPoint(x: cx, y: h * 0.98), control: CGPoint(x: cx - 1.4, y: h * 0.44))
        path.closeSubpath()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
            CGColor(red: 0.48, green: 0.76, blue: 0.94, alpha: 0.00),
            CGColor(red: 0.46, green: 0.76, blue: 0.96, alpha: 0.36),
            CGColor(red: 0.68, green: 0.89, blue: 1.00, alpha: 0.78),
            CGColor(red: 0.94, green: 0.99, blue: 1.00, alpha: 0.96),
        ] as CFArray, locations: [0.0, 0.36, 0.82, 1.0]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: cx, y: h),
                                   end: CGPoint(x: cx, y: 0),
                                   options: [])
        }
        ctx.restoreGState()

        ctx.setStrokeColor(CGColor(red: 0.94, green: 0.99, blue: 1.0, alpha: 0.48))
        ctx.setLineWidth(0.9)
        ctx.move(to: CGPoint(x: cx, y: h * 0.60))
        ctx.addLine(to: CGPoint(x: cx, y: h * 0.06))
        ctx.strokePath()
        return true
    }
    return SKTexture(image: img)
}

@MainActor func makeWaterBeadTexture() -> SKTexture {
    let s: CGFloat = 32
    let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let c = CGPoint(x: s * 0.5, y: s * 0.5)
        let space = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: space, colors: [
            CGColor(red: 0.94, green: 0.99, blue: 1.00, alpha: 0.95),
            CGColor(red: 0.60, green: 0.86, blue: 1.00, alpha: 0.84),
            CGColor(red: 0.30, green: 0.64, blue: 0.88, alpha: 0.42),
            CGColor(red: 0.20, green: 0.50, blue: 0.76, alpha: 0.00),
        ] as CFArray, locations: [0.0, 0.38, 0.75, 1.0]) {
            ctx.drawRadialGradient(g,
                                   startCenter: CGPoint(x: s * 0.42, y: s * 0.60), startRadius: 0,
                                   endCenter: c, endRadius: s * 0.46, options: [])
        }
        // 高光点
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.95))
        ctx.fillEllipse(in: CGRect(x: s * 0.34, y: s * 0.58, width: 4.5, height: 4.5))
        return true
    }
    return SKTexture(image: img)
}

@MainActor func makeRainRippleTexture() -> SKTexture {
    let w: CGFloat = 64, h: CGFloat = 18
    let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setStrokeColor(CGColor(red: 0.66, green: 0.90, blue: 1.0, alpha: 0.85))
        ctx.setLineWidth(2.0)
        ctx.strokeEllipse(in: CGRect(x: 2, y: 2, width: w - 4, height: h - 4))
        return true
    }
    return SKTexture(image: img)
}

@MainActor func makeRainBubbleTexture() -> SKTexture {
    let s: CGFloat = 18
    let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let r = CGRect(x: 1.5, y: 1.5, width: s - 3, height: s - 3)
        ctx.setFillColor(CGColor(red: 0.86, green: 0.97, blue: 1.0, alpha: 0.36))
        ctx.fillEllipse(in: r)
        ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.68))
        ctx.setLineWidth(1.2)
        ctx.strokeEllipse(in: r)
        return true
    }
    return SKTexture(image: img)
}

@MainActor func makeCausticTexture() -> SKTexture {
    let w: CGFloat = 128, h: CGFloat = 28
    let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let space = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: space, colors: [
            CGColor(red: 0.74, green: 0.94, blue: 1.0, alpha: 0.22),
            CGColor(red: 0.74, green: 0.94, blue: 1.0, alpha: 0.0),
        ] as CFArray, locations: [0.0, 1.0]) {
            ctx.saveGState()
            ctx.translateBy(x: w * 0.5, y: h * 0.5)
            ctx.scaleBy(x: 1.0, y: h / w)
            ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: w * 0.48, options: [])
            ctx.restoreGState()
        }
        return true
    }
    return SKTexture(image: img)
}

/// 预烘焙无缝平铺波浪纹理（彻底替代每帧重建 SKShapeNode 路径，消除 CPU 三角化与 Metal 缓冲分配开销）
@MainActor func makeSeamlessWaveTexture(tileWidth: CGFloat, stripHeight: CGFloat,
                                        amplitude: CGFloat, fillColor: CGColor,
                                        crestColor: CGColor?) -> SKTexture {
    let img = NSImage(size: NSSize(width: tileWidth, height: stripHeight), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        let midY = stripHeight - amplitude - 2.5
        let path = CGMutablePath()
        let crest = CGMutablePath()
        let steps = 128
        path.move(to: CGPoint(x: 0, y: 0))
        for i in 0...steps {
            let frac = CGFloat(i) / CGFloat(steps)
            let x = frac * tileWidth
            let angle = frac * CGFloat.pi * 2.0
            let y = midY + sin(angle * 2.0) * (amplitude * 0.72) + cos(angle * 4.0 + 0.8) * (amplitude * 0.28)
            path.addLine(to: CGPoint(x: x, y: y))
            if i == 0 { crest.move(to: CGPoint(x: x, y: y)) }
            else { crest.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.addLine(to: CGPoint(x: tileWidth, y: 0))
        path.closeSubpath()

        ctx.addPath(path)
        ctx.setFillColor(fillColor)
        ctx.fillPath()

        if let crestColor = crestColor {
            ctx.addPath(crest)
            ctx.setStrokeColor(crestColor)
            ctx.setLineWidth(1.6)
            ctx.setLineCap(.round)
            ctx.strokePath()
        }
        return true
    }
    return SKTexture(image: img)
}

// MARK: - 雨日童话数据模型

/// 沿窗口侧边流淌的晶莹水滴（聚集在窗口两角 -> 顺窗侧流下 -> 到达下角脱离滴落）
@MainActor final class EdgeTrickle {
    let node: SKSpriteNode
    let trail: SKSpriteNode
    var windowID: Int
    var side: Int                // -1 左侧边, +1 右侧边
    var x: CGFloat
    var y: CGFloat
    var vy: CGFloat
    var vx: CGFloat = 0
    var detached = false
    var size: CGFloat
    var trailTopY: CGFloat

    init(tex: SKTexture, windowID: Int, side: Int, x: CGFloat, y: CGFloat, size: CGFloat) {
        self.windowID = windowID
        self.side = side
        self.x = x
        self.y = y
        self.vy = -rnd(26, 58)
        self.size = size
        self.trailTopY = y

        node = SKSpriteNode(texture: tex)
        node.size = CGSize(width: size, height: size * 1.45)
        node.position = CGPoint(x: x, y: y)
        node.alpha = 0.90
        node.zPosition = 5.6

        trail = SKSpriteNode(color: NSColor(calibratedRed: 0.74, green: 0.92, blue: 1.0, alpha: 0.42),
                             size: CGSize(width: max(1.0, size * 0.24), height: 1))
        trail.anchorPoint = CGPoint(x: 0.5, y: 0)
        trail.position = CGPoint(x: x, y: y)
        trail.zPosition = 5.5
    }
}

/// 碰撞窗口顶边后抛物线弹跳的微水珠（对象池复用，避免高频重建 SKSpriteNode 与 ColorSync 转换）
@MainActor final class BounceDrop {
    let node: SKSpriteNode
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var life: CGFloat
    var maxLife: CGFloat

    init(tex: SKTexture, pos: CGPoint, vel: CGVector, size: CGFloat, life: CGFloat) {
        self.x = pos.x
        self.y = pos.y
        self.vx = vel.dx
        self.vy = vel.dy
        self.life = life
        self.maxLife = life
        node = SKSpriteNode(texture: tex)
        node.size = CGSize(width: size, height: size)
        node.position = pos
        node.alpha = 0.88
        node.zPosition = 5.7
    }

    func reset(pos: CGPoint, vel: CGVector, size: CGFloat, life: CGFloat) {
        self.x = pos.x
        self.y = pos.y
        self.vx = vel.dx
        self.vy = vel.dy
        self.life = life
        self.maxLife = life
        node.size = CGSize(width: size, height: size)
        node.position = pos
        node.alpha = 0.88
        node.isHidden = false
    }
}

/// 落水涟漪（对象池复用 + 手动步进，零 SKAction 分配与 ColorSync 开销）
@MainActor struct ActiveRipple {
    let node: SKSpriteNode
    var age: CGFloat
    let duration: CGFloat
}

/// 生成 4x 超采样高清 SKTexture（比 2x Retina 更细腻锐利，放大检视也保持矢量级边缘）
@MainActor func makeRetinaTexture(size: CGSize, draw: (CGContext) -> Void) -> SKTexture {
    let scale: CGFloat = 4.0
    let pw = max(2, Int((size.width * scale).rounded(.up)))
    let ph = max(2, Int((size.height * scale).rounded(.up)))
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pw,
        height: ph,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else {
        return SKTexture()
    }
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: scale, y: scale)
    draw(ctx)
    guard let cg = ctx.makeImage() else { return SKTexture() }
    let tex = SKTexture(cgImage: cg)
    tex.filteringMode = .linear
    return tex
}

/// 雨天伙伴：两位小朋友撑伞，四足萌宠穿短雨衣跑跳，其他伙伴保留走路和挥手动作。
@MainActor final class RainFloodOverlay {
    let root = SKNode()
    private static let tileW: CGFloat = 512
    private static let waveStripH: CGFloat = 24
    private static let waveAmp: CGFloat = 6.5

    private let backFill: SKSpriteNode
    private let frontFill: SKSpriteNode
    private let backWaveRow = SKNode()
    private let frontWaveRow = SKNode()
    private let backWaveTex: SKTexture
    private let frontWaveTex: SKTexture
    private let causticTex: SKTexture
    let life = TideLife()
    private let scenery = SKNode()
    private let reef = SKSpriteNode(texture: TideArtwork.load("reef"))
    private let glints = SKSpriteNode(texture: TideArtwork.load("glints"))
    private let shafts = SKSpriteNode(texture: TideArtwork.load("shafts"))
    private let causticLayer = SKNode()
    private var caustics: [SKSpriteNode] = []
    private var lastLayoutWidth: CGFloat = 0

    var currentHeight: CGFloat = 10.0
    private var waveStrength: CGFloat = 1
    var previewFloodActive = false       // 用户点「体验涨水」时保持涨水预览

    init(size: CGSize) {
        let backCol = NSColor(calibratedRed: 0.035, green: 0.21, blue: 0.40, alpha: 0.34)
        let frontCol = NSColor(calibratedRed: 0.10, green: 0.51, blue: 0.76, alpha: 0.26)
        let crestCol = CGColor(red: 0.82, green: 0.96, blue: 1.00, alpha: 0.68)

        backWaveTex = makeSeamlessWaveTexture(tileWidth: Self.tileW, stripHeight: Self.waveStripH,
                                              amplitude: Self.waveAmp, fillColor: backCol.cgColor, crestColor: nil)
        frontWaveTex = makeSeamlessWaveTexture(tileWidth: Self.tileW, stripHeight: Self.waveStripH,
                                               amplitude: Self.waveAmp, fillColor: frontCol.cgColor, crestColor: crestCol)
        causticTex = makeCausticTexture()

        let depthTint = makeRetinaTexture(size: CGSize(width: 2, height: 80)) { ctx in
            let colors = [CGColor(red: 0.014, green: 0.048, blue: 0.13, alpha: 0.54), backCol.cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil) {
                ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 80), options: [])
            }
        }
        backFill = SKSpriteNode(texture: depthTint, size: CGSize(width: size.width, height: 0))
        backFill.anchorPoint = .zero
        backFill.position = .zero
        backFill.zPosition = 4.2

        frontFill = SKSpriteNode(color: frontCol, size: CGSize(width: size.width, height: 0))
        frontFill.anchorPoint = .zero
        frontFill.position = .zero
        frontFill.zPosition = 4.8

        backWaveRow.zPosition = 4.2
        frontWaveRow.zPosition = 4.85
        causticLayer.zPosition = 4.4

        root.addChild(backFill)
        root.addChild(backWaveRow)
        root.addChild(causticLayer)
        root.addChild(frontFill)
        root.addChild(frontWaveRow)
        // 全景只取透明海床和波光，不铺静态背景，也不重复显示图中的生物。
        reef.anchorPoint = CGPoint(x: 0.5, y: 0)
        reef.zPosition = 4.32
        shafts.anchorPoint = CGPoint(x: 0.5, y: 1)
        shafts.zPosition = 4.36
        shafts.blendMode = .add
        glints.zPosition = 4.9
        glints.blendMode = .add
        scenery.addChild(reef)
        scenery.addChild(shafts)
        scenery.addChild(glints)
        root.addChild(scenery)
        rebuildCaustics(width: size.width)
    }

    func rebuildCaustics(width: CGFloat) {
        lastLayoutWidth = width
        backFill.size.width = width
        frontFill.size.width = width

        backWaveRow.removeAllChildren()
        frontWaveRow.removeAllChildren()
        let tiles = Int(ceil(width / Self.tileW)) + 2
        for i in 0..<tiles {
            let x = CGFloat(i) * Self.tileW
            let b = SKSpriteNode(texture: backWaveTex, size: CGSize(width: Self.tileW, height: Self.waveStripH))
            b.anchorPoint = .zero
            b.position = CGPoint(x: x, y: 0)
            backWaveRow.addChild(b)

            let f = SKSpriteNode(texture: frontWaveTex, size: CGSize(width: Self.tileW, height: Self.waveStripH))
            f.anchorPoint = .zero
            f.position = CGPoint(x: x, y: 0)
            frontWaveRow.addChild(f)
        }

        causticLayer.removeAllChildren()
        caustics.removeAll()
        let count = max(5, Int(width / 220))
        for i in 0..<count {
            let rib = SKSpriteNode(texture: causticTex, size: CGSize(width: rnd(95, 175), height: rnd(14, 24)))
            rib.position = CGPoint(x: (CGFloat(i) + 0.5) * (width / CGFloat(count)), y: 24)
            causticLayer.addChild(rib)
            caustics.append(rib)
        }
    }

    func surfaceY(at x: CGFloat, time t: CGFloat) -> CGFloat {
        let amp: CGFloat = (currentHeight > 24 ? 5.2 : 1.6) * waveStrength
        return currentHeight + sin(x * 0.012 + t * 2.1) * amp + cos(x * 0.024 - t * 1.4) * (amp * 0.45)
    }

    func step(dt: CGFloat, time t: CGFloat, size: CGSize, idleSeconds: Double, hasFullscreen: Bool,
              mouse: CGPoint? = nil) {
        if abs(size.width - lastLayoutWidth) > 1 {
            rebuildCaustics(width: size.width)
        }
        if !Cfg.rainIdleFloodEnabled {
            previewFloodActive = false
        }
        let wantsFlood: Bool = {
            guard !hasFullscreen && Cfg.rainIdleFloodEnabled else { return false }
            if previewFloodActive { return true }
            guard Cfg.rainIdleFloodSeconds > 0 else { return false }
            return idleSeconds >= Double(Cfg.rainIdleFloodSeconds)
        }()

        let basePuddle: CGFloat = (hasFullscreen || !Cfg.rainIdleFloodEnabled) ? 0 : 10.0
        let maxFloodH = size.height * CGFloat(Cfg.rainFloodPercent) / 100
        let targetH: CGFloat = wantsFlood ? maxFloodH : basePuddle

        // 按屏高缩放速度，外接高分屏的全屏预览也能在四秒内涨满。
        if targetH > currentHeight {
            let riseRate = previewFloodActive ? max(68, targetH / 4) : max(16, targetH / (13 - Cfg.intensityFraction * 5))
            currentHeight = min(targetH, currentHeight + riseRate * dt)
        } else if targetH < currentHeight {
            let drainRate: CGFloat = max(140.0, (currentHeight - targetH) * 2.8)
            currentHeight = max(targetH, currentHeight - drainRate * dt)
        }

        life.step(parent: root, dt: dt, time: t, width: size.width, height: currentHeight,
                  mouse: mouse, active: !hasFullscreen && Cfg.rainIdleFloodEnabled)
        scenery.isHidden = currentHeight < 36
        if currentHeight < 1.0 {
            backFill.isHidden = true
            frontFill.isHidden = true
            backWaveRow.isHidden = true
            frontWaveRow.isHidden = true
            causticLayer.isHidden = true
            return
        }

        // 接近屏顶时逐渐收平波浪，避免 100% 时波谷留下未覆盖的条带。
        waveStrength = min(1, max(0, (size.height - currentHeight) / Self.waveStripH))
        backWaveRow.isHidden = waveStrength == 0
        frontWaveRow.isHidden = waveStrength == 0

        let waveScaleY: CGFloat = (currentHeight > 24 ? 0.95 : 0.42) * waveStrength
        let effectiveStripH = Self.waveStripH * waveScaleY
        let backOffset = (t * 36).truncatingRemainder(dividingBy: Self.tileW)
        let frontOffset = (t * 58).truncatingRemainder(dividingBy: Self.tileW)

        let backBaseY = floor(max(0, currentHeight + 2.0 * waveStrength - effectiveStripH * 0.68))
        let frontBaseY = floor(max(0, currentHeight - effectiveStripH * 0.68))

        backWaveRow.yScale = waveScaleY
        backWaveRow.position = CGPoint(x: -Self.tileW + backOffset, y: backBaseY)

        frontWaveRow.yScale = waveScaleY
        frontWaveRow.position = CGPoint(x: -frontOffset, y: frontBaseY)

        if backBaseY > 0.5 {
            backFill.isHidden = false
            backFill.size = CGSize(width: size.width, height: backBaseY)
        } else {
            backFill.isHidden = true
        }
        if frontBaseY > 0.5 {
            frontFill.isHidden = false
            frontFill.size = CGSize(width: size.width, height: frontBaseY)
        } else {
            frontFill.isHidden = true
        }

        // 水下柔和晃动的焦散光带（涨水时浮现）
        let deepFrac = max(0, min(1, (currentHeight - 28) / 80))
        if !scenery.isHidden {
            let mid = size.width * 0.5
            let depth = min(1, max(0, (currentHeight - 36) / 140))
            let drift = sin(t * 0.24)
            reef.size = CGSize(width: size.width, height: min(size.width * 0.20, currentHeight * 0.56))
            reef.position = CGPoint(x: mid, y: 0)
            reef.alpha = depth * 0.79
            shafts.size = CGSize(width: size.width * 1.12, height: currentHeight - 10)
            shafts.position = CGPoint(x: mid + drift * mid * 0.10, y: currentHeight - 10)
            shafts.alpha = depth * (0.22 + 0.05 * cos(t * 0.61))
            shafts.isHidden = Cfg.saveBattery
            glints.size = CGSize(width: size.width * 1.12, height: min(75, currentHeight * 0.52))
            glints.position = CGPoint(x: mid - drift * mid * 0.08, y: currentHeight - glints.size.height * 0.15)
            glints.alpha = depth * waveStrength * 0.80
        }
        causticLayer.isHidden = deepFrac < 0.02
        if !causticLayer.isHidden {
            for (idx, c) in caustics.enumerated() {
                let phase = CGFloat(idx) * 1.35
                c.position.y = currentHeight * (0.32 + 0.22 * sin(t * 0.9 + phase))
                c.xScale = 0.85 + 0.25 * sin(t * 1.3 + phase)
                c.alpha = deepFrac * (0.55 + 0.45 * sin(t * 1.7 + phase))
            }
        }

    }
}

// MARK: - DesktopWorld 世界切换 + 雨日童话完整物理与互动扩展

extension DesktopWorld {
    func installRain() {
        rainTexture = makeRainDropTexture()
        waterBeadTexture = makeWaterBeadTexture()
        rainRippleTexture = makeRainRippleTexture()

        rainWorldRoot.zPosition = 4.0
        world.addChild(rainWorldRoot)

        let flood = RainFloodOverlay(size: size)
        rainWorldRoot.addChild(flood.root)
        rainFlood = flood

        lightningOverlay.color = NSColor(calibratedRed: 0.86, green: 0.94, blue: 1.0, alpha: 1.0)
        lightningOverlay.size = size
        lightningOverlay.anchorPoint = .zero
        lightningOverlay.position = .zero
        lightningOverlay.alpha = 0
        lightningOverlay.zPosition = 24
        addChild(lightningOverlay)
    }

    func resizeRain() {
        lightningOverlay.size = size
        rainFlood?.rebuildCaustics(width: size.width)
    }

    // MARK: - 雨日核心物理：弹跳水珠 + 窗侧流淌水线 + 雨天伙伴 + 涨水与小鱼 + 闪电远雷

    func clearRainEntities(keepWalkers: Bool = false) {
        for tr in edgeTrickles {
            tr.node.isHidden = true
            tr.trail.isHidden = true
            edgeTricklePool.append(tr)
        }
        edgeTrickles.removeAll()
        for bd in bounceDrops {
            bd.node.isHidden = true
            bounceDropPool.append(bd)
        }
        bounceDrops.removeAll()
        for r in activeRipples {
            r.node.isHidden = true
            rippleNodePool.append(r.node)
        }
        activeRipples.removeAll()
        activeSplashes = 0
        if !keepWalkers {
            for u in umbrellaWalkers { removeCompanion(u) }
        }
        rainFlood?.life.clear()
        windowWetness.removeAll()
        rainFlood?.previewFloodActive = false
        rainFlood?.currentHeight = 0
    }

    /// 窗口被拖动或关闭时，将窗口侧边的水珠一并甩飞！
    func flingRainFromWindow(id: Int, vel: CGVector) {
        windowWetness[id] = nil
        for tr in edgeTrickles where tr.windowID == id && !tr.detached {
            tr.detached = true
            tr.trail.isHidden = true
            tr.vx = max(-380, min(380, vel.dx * 0.35)) + rnd(-30, 30)
            tr.vy = max(-180, min(220, vel.dy * 0.25)) + rnd(15, 65)
        }
        for u in umbrellaWalkers where !u.gliding && !u.dragging {
            if let wp = u.windowPile, wp === piles[id] {
                u.leavePlatform()
                u.vx = max(-160, min(160, vel.dx * 0.25))
                u.vy = 25
            }
        }
    }

    /// 甩落全部窗顶与窗侧水珠
    func shakeRainOff() {
        boostFocusVisibility(seconds: 3.5)
        for id in Array(piles.keys) {
            if let p = piles[id] {
                let drops = min(14, max(3, Int(p.width / 80)))
                for _ in 0..<drops {
                    spawnBounceDrop(at: CGPoint(x: rnd(p.minX, p.minX + p.width), y: p.topY + 2),
                                    vel: CGVector(dx: rnd(-90, 90), dy: rnd(60, 175)))
                }
                p.clear(); p.redraw()
            }
            flingRainFromWindow(id: id, vel: CGVector(dx: rnd(-120, 120), dy: 80))
        }
        if let d = dockPile {
            for _ in 0..<10 {
                spawnBounceDrop(at: CGPoint(x: rnd(d.minX, d.minX + d.width), y: d.topY + 2),
                                vel: CGVector(dx: rnd(-110, 110), dy: rnd(80, 195)))
            }
            d.clear(); d.redraw()
        }
    }

    /// 倾盆暴雨瞬间爆发
    func triggerRainDownpour() {
        boostFocusVisibility(seconds: 4.0)
        for _ in 0..<90 { spawnFlake(y: size.height + rnd(4, 180), burst: true) }
        if Cfg.rainLightningEnabled { triggerLightning() }
    }

    /// 切换「体验涨水」预览模式
    func toggleFloodPreview() {
        guard let flood = rainFlood else { return }
        if !Cfg.rainIdleFloodEnabled {
            Cfg.rainIdleFloodEnabled = true
            Cfg.saveAmbientPrefs()
        }
        boostFocusVisibility(seconds: 5.0)
        flood.previewFloodActive.toggle()
        onAmbientStatusChange?()
    }

    var isFloodPreviewActive: Bool { rainFlood?.previewFloodActive == true }

    /// 记录雨滴命中某窗口顶部：生成弹跳水珠 + 水花涟漪 + 蓄积水量（满则从窗口左右两侧流下水滴！）
    func handleRainImpact(at pt: CGPoint, windowID: Int?, surfaceTopY: CGFloat) {
        let lowPower = Cfg.saveBattery
        let bounceFactor = max(0.55, min(1.55, Cfg.driftDepth / 24.0))
        let rippleChance: CGFloat = lowPower ? 0.30 : 0.52
        if CGFloat.random(in: 0...1) < rippleChance {
            spawnRainRipple(at: CGPoint(x: pt.x, y: surfaceTopY + 1.2))
        }
        let bounceChance: CGFloat = lowPower ? 0.20 : 0.38
        if CGFloat.random(in: 0...1) < bounceChance {
            let count = lowPower ? 1 : (bounceFactor > 1.15 ? 3 : 2)
            for _ in 0..<count {
                spawnBounceDrop(at: CGPoint(x: pt.x, y: surfaceTopY + 2.5),
                                vel: CGVector(dx: rnd(-65, 65) * bounceFactor + Cfg.windBias * 30,
                                              dy: rnd(55, 135) * bounceFactor))
            }
        }
        // 蓄水并从窗口两侧圆角流下水线
        let maxTrickles = lowPower ? 14 : 36
        if let wid = windowID {
            let w = (windowWetness[wid] ?? 0) + 1.0
            if w >= (lowPower ? 8.0 : 5.5) && edgeTrickles.count < maxTrickles {
                windowWetness[wid] = 0
                if let item = order.first(where: { $0.id == wid }) {
                    let side: Int = (pt.x < item.rect.midX) ? -1 : 1
                    spawnEdgeTrickle(windowID: wid, rect: item.rect, side: side)
                }
            } else {
                windowWetness[wid] = w
            }
        }
    }

    func spawnRainRipple(at pt: CGPoint) {
        let cap = Cfg.saveBattery ? 12 : 22
        guard activeRipples.count < cap, let rt = rainRippleTexture else { return }
        let ring: SKSpriteNode
        if let reused = rippleNodePool.popLast() {
            ring = reused
            ring.isHidden = false
        } else {
            ring = SKSpriteNode(texture: rt, size: CGSize(width: 18, height: 4.4))
            ring.zPosition = 5.4
            rainWorldRoot.addChild(ring)
        }
        ring.position = pt
        ring.alpha = 0.82
        ring.xScale = 0.24
        ring.yScale = 0.24
        activeRipples.append(ActiveRipple(node: ring, age: 0, duration: 0.28))
    }

    func spawnBounceDrop(at pt: CGPoint, vel: CGVector) {
        let cap = Cfg.saveBattery ? 28 : 70
        guard bounceDrops.count < cap, let bt = waterBeadTexture else { return }
        let s = rnd(3.2, 5.6)
        let life = rnd(0.28, 0.52)
        if let bd = bounceDropPool.popLast() {
            bd.reset(pos: pt, vel: vel, size: s, life: life)
            bounceDrops.append(bd)
        } else {
            let bd = BounceDrop(tex: bt, pos: pt, vel: vel, size: s, life: life)
            rainWorldRoot.addChild(bd.node)
            bounceDrops.append(bd)
        }
    }

    func spawnEdgeTrickle(windowID: Int, rect: CGRect, side: Int) {
        guard let bt = waterBeadTexture else { return }
        let edgeX = (side < 0) ? (rect.minX + 1.2) : (rect.maxX - 1.2)
        let startY = rect.maxY - 6.0
        let s = rnd(4.4, 6.8)
        if let tr = edgeTricklePool.popLast() {
            tr.windowID = windowID
            tr.side = side
            tr.x = edgeX
            tr.y = startY
            tr.vx = 0
            tr.vy = -rnd(26, 58)
            tr.detached = false
            tr.size = s
            tr.trailTopY = startY
            tr.node.size = CGSize(width: s, height: s * 1.45)
            tr.node.position = CGPoint(x: edgeX, y: startY)
            tr.node.isHidden = false
            tr.trail.size = CGSize(width: max(1.0, s * 0.24), height: 1)
            tr.trail.position = CGPoint(x: edgeX, y: startY)
            tr.trail.isHidden = false
            edgeTrickles.append(tr)
        } else {
            let tr = EdgeTrickle(tex: bt, windowID: windowID, side: side, x: edgeX, y: startY, size: s)
            rainWorldRoot.addChild(tr.trail)
            rainWorldRoot.addChild(tr.node)
            edgeTrickles.append(tr)
        }
    }

    // MARK: - 闪电与远雷

    func triggerLightning(manual: Bool = false, audible: Bool = true) {
        guard Cfg.ambientTheme.isRain else { return }
        boostFocusVisibility(seconds: 3.5)

        // 柔白全屏微闪（克制不刺眼）
        lightningOverlay.removeAllActions()
        lightningOverlay.run(.sequence([
            .fadeAlpha(to: 0.22, duration: 0.05),
            .fadeAlpha(to: 0.04, duration: 0.07),
            .fadeAlpha(to: 0.16, duration: 0.05),
            .fadeOut(withDuration: 0.32),
        ]))

        // 绘制一道自然分叉闪电
        let bolt = CGMutablePath()
        var cur = CGPoint(x: rnd(size.width * 0.16, size.width * 0.84), y: size.height)
        bolt.move(to: cur)
        let segs = 9
        let stepY = (size.height * 0.48) / CGFloat(segs)
        for i in 0..<segs {
            let next = CGPoint(x: cur.x + rnd(-34, 34), y: cur.y - stepY)
            bolt.addLine(to: next)
            if i == 2 || i == 5 {
                let branch = CGPoint(x: next.x + (Bool.random() ? 1 : -1) * rnd(36, 72), y: next.y - stepY * 1.4)
                bolt.move(to: next)
                bolt.addLine(to: branch)
                bolt.move(to: next)
            }
            cur = next
        }
        let boltNode = SKShapeNode(path: bolt)
        boltNode.strokeColor = NSColor(calibratedRed: 0.88, green: 0.96, blue: 1.0, alpha: 0.92)
        boltNode.lineWidth = 2.0
        boltNode.glowWidth = 6.0
        boltNode.zPosition = 23
        addChild(boltNode)
        boltNode.run(.sequence([
            .wait(forDuration: 0.09),
            .fadeAlpha(to: 0.35, duration: 0.05),
            .fadeAlpha(to: 0.90, duration: 0.05),
            .fadeOut(withDuration: 0.28),
            .removeFromParent(),
        ]))

        // 0.45 秒后传来低沉远雷（手动点「来道闪电」时即使没开持续雨声也会轻响远雷）
        if audible {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                guard let self, !self.isPaused, self.view != nil else { return }
                RainAudioEngine.shared.triggerThunder(allowStandalone: manual)
            }
        }

        // 闪电划过时，地面上的 3D 伙伴会被吓得可爱一跳（切换腾空惊吓/跳跃姿态！）
        for u in umbrellaWalkers where !u.gliding && !u.dragging && !u.root.isHidden {
            u.hopVy = max(u.hopVy, rnd(125, 165))
            u.squash = 0.20
            u.setPose(.jump)
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["⚡", "❗", "💧"])
        }
    }

    // MARK: - 专注退避 + 雨日每帧更新总入口

    func stepRain(_ dt: CGFloat) {
        guard Cfg.ambientTheme.isRain else { return }

        // 1. 底部活水与空闲涨水（按 0.35s 节流查询系统空闲时间，不涨潮模式下零查询）
        if Cfg.rainIdleFloodEnabled && Cfg.rainIdleFloodSeconds > 0 {
            rainIdlePollAcc += dt
            if rainIdlePollAcc >= 0.35 {
                rainIdlePollAcc = 0
                cachedRainIdleSeconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
            }
        } else {
            cachedRainIdleSeconds = 0
        }
        rainFlood?.step(dt: dt, time: t, size: size, idleSeconds: cachedRainIdleSeconds, hasFullscreen: hasFullscreenApp,
                        mouse: (rainFlood?.currentHeight ?? 0) > 20 ? localMouse : nil)
        let waterLevel = rainFlood?.currentHeight ?? 10.0

        // 2. 对象池涟漪步进（零 SKAction 与节点新建开销）
        for i in activeRipples.indices.reversed() {
            activeRipples[i].age += dt
            let p = activeRipples[i].age / activeRipples[i].duration
            if p >= 1.0 {
                let node = activeRipples[i].node
                node.isHidden = true
                rippleNodePool.append(node)
                activeRipples.swapAt(i, activeRipples.count - 1)
                activeRipples.removeLast()
            } else {
                let node = activeRipples[i].node
                node.xScale = 0.24 + (1.95 - 0.24) * p
                node.yScale = 0.24 + (1.25 - 0.24) * p
                node.alpha = 0.82 * (1.0 - p)
            }
        }

        // 3. 沿窗口侧边流淌的水滴 + 到达下角脱离滴落
        if !edgeTrickles.isEmpty {
            let rectByID = Dictionary(uniqueKeysWithValues: order.map { ($0.id, $0.rect) })
            for i in edgeTrickles.indices.reversed() {
                let tr = edgeTrickles[i]
                if !tr.detached {
                    if let r = rectByID[tr.windowID] {
                        tr.x = (tr.side < 0) ? (r.minX + 1.2) : (r.maxX - 1.2)
                        // 顺窗口边缘带有轻微粘滞加速往下流
                        tr.vy = max(-185, tr.vy - 42 * dt)
                        tr.y += tr.vy * dt
                        // 更新细长湿润水痕（纯 SKSpriteNode 缩放，零 SKShapeNode 路径重建）
                        let trailTop = min(tr.trailTopY, tr.y + 34)
                        tr.trail.position = CGPoint(x: tr.x, y: tr.y)
                        tr.trail.size.height = max(0, trailTop - tr.y)
                        if tr.y <= r.minY + 4 {
                            // 流到窗口底角：脱离窗口自由滴落！
                            tr.detached = true
                            tr.trail.isHidden = true
                            tr.vy = min(-95, tr.vy)
                        }
                    } else {
                        tr.detached = true
                        tr.trail.isHidden = true
                    }
                } else {
                    tr.vy -= Cfg.gravity * 0.85 * dt
                    tr.x += (tr.vx + Cfg.windBias * 40) * dt
                    tr.y += tr.vy * dt
                    let surfY = rainFlood?.surfaceY(at: tr.x, time: t) ?? 6
                    if tr.y <= surfY {
                        spawnRainRipple(at: CGPoint(x: tr.x, y: surfY + 1))
                        tr.node.isHidden = true
                        tr.trail.isHidden = true
                        edgeTricklePool.append(tr)
                        edgeTrickles.swapAt(i, edgeTrickles.count - 1)
                        edgeTrickles.removeLast()
                        continue
                    }
                }
                tr.node.position = CGPoint(x: tr.x, y: tr.y)
                if tr.y < -20 || tr.x < -40 || tr.x > size.width + 40 {
                    tr.node.isHidden = true
                    tr.trail.isHidden = true
                    edgeTricklePool.append(tr)
                    edgeTrickles.swapAt(i, edgeTrickles.count - 1)
                    edgeTrickles.removeLast()
                }
            }
        }

        // 4. 弹跳微水珠物理（对象池回收）
        for i in bounceDrops.indices.reversed() {
            let bd = bounceDrops[i]
            bd.life -= dt
            bd.vy -= Cfg.gravity * 0.9 * dt
            bd.x += bd.vx * dt
            bd.y += bd.vy * dt
            bd.node.position = CGPoint(x: bd.x, y: bd.y)
            bd.node.alpha = max(0, (bd.life / bd.maxLife) * 0.88)
            if bd.life <= 0 || bd.y < -10 {
                bd.node.isHidden = true
                bounceDropPool.append(bd)
                bounceDrops.swapAt(i, bounceDrops.count - 1)
                bounceDrops.removeLast()
            }
        }

        // 5. 雨天伙伴漫步 / 滑翔 / 互动
        stepUmbrellaWalkers(dt, waterLevel: waterLevel)

        // 6. 窗口薄水膜自然缓慢蒸发
        rainEvapAcc += dt
        if rainEvapAcc >= 0.35 {
            let amount = rainEvapAcc * 0.72
            rainEvapAcc = 0
            for p in piles.values { p.evaporate(by: amount); p.redraw() }
            dockPile?.evaporate(by: amount); dockPile?.redraw()
        }

        // 7. 偶发自然闪电（雨势偏大时更易触发）
        if Cfg.rainLightningEnabled && !hasFullscreenApp {
            lightningCooldown -= dt
            if lightningCooldown <= 0 {
                lightningCooldown = rnd(26, 62) * (1.25 - Cfg.intensityFraction * 0.55)
                if Cfg.intensityFraction >= 0.35 {
                    triggerLightning()
                }
            }
        }
    }

    // 走路只依赖 Dock 几何位置，不要求开启「Dock 落雨溅水」产生积水层。
    var rainDock: CGRect? {
        guard Cfg.rainBuddyDockEnabled, let d = dockRect, d.width >= 100,
              d.maxY + Cfg.dockTopOffset > (rainFlood?.currentHeight ?? 10) else { return nil }
        return d.offsetBy(dx: 0, dy: Cfg.dockTopOffset)
    }

}
