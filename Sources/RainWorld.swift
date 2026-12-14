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
@MainActor final class UmbrellaWalker {
    private struct CachedTextures {
        let body: SKTexture
        let umbrella: SKTexture
        let boot: SKTexture
        let tail: SKTexture
        let tailPos: CGPoint
        let tailSize: CGSize
        let tailAnchor: CGPoint
    }
    enum Pose: Int, CaseIterable {
        case walkA = 0
        case walkB = 1
        case jump  = 2
        case wave  = 3
    }

    private static var textureCache: [Int: CachedTextures] = [:]
    private static var poseCache: [Int: [Pose: SKTexture]] = [:]
    private static let petStyles = [6, 3, 10, 7, 8, 9] // 米努特、棕狸花、银虎斑、布偶、柯基、三花
    static let styleCount = Cfg.rainBuddyLimit

    /// 不同阵容包的出场顺序（0: 全部混搭 / 1: 萌宠专场 / 2: 吉卜力经典）
    static func roster(forPack pack: Int) -> [Int] {
        switch pack {
        case 1:  return petStyles
        case 2:  return [0, 1, 2, 4, 5]
        default: return [6, 3, 10, 8, 7, 0, 1, 9, 2, 4, 5]
        }
    }

    /// 四足伙伴只加载跑、跳两张图。迈步使用脚部网格，避免切换时脸和雨衣抖动。
    private static func bundledPoses(for style: Int) -> [Pose: SKTexture]? {
        let key = abs(style) % self.styleCount
        if let hit = poseCache[key] { return hit }
        let keys: [Pose] = petStyles.contains(key) ? [.walkA, .jump] : Pose.allCases
        var list: [Pose: SKTexture] = [:]
        for pose in keys {
            let name = "buddy3d_\(key)_\(pose.rawValue)"
            let candidates: [URL?] = [
                Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "RainBuddies"),
                Bundle.main.resourceURL?.appendingPathComponent("RainBuddies/\(name).png"),
                URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                    .appendingPathComponent("assets/rain_buddies/\(name).png"),
            ]
            var loaded: SKTexture?
            for case let url? in candidates {
                if let img = NSImage(contentsOf: url) {
                    let tex = SKTexture(image: img)
                    tex.filteringMode = .linear
                    loaded = tex
                    break
                }
            }
            guard let t = loaded else { return nil }
            list[pose] = t
        }
        poseCache[key] = list
        return list
    }

    private static func fillEllipse(_ ctx: CGContext, cx: CGFloat, cy: CGFloat, w: CGFloat, h: CGFloat, color: NSColor) {
        ctx.setFillColor(color.cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - w * 0.5, y: cy - h * 0.5, width: w, height: h))
    }

    private static func fillCircle(_ ctx: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, color: NSColor) {
        self.fillEllipse(ctx, cx: cx, cy: cy, w: r * 2, h: r * 2, color: color)
    }

    private static func fillRoundedRect(_ ctx: CGContext, cx: CGFloat, cy: CGFloat, w: CGFloat, h: CGFloat, r: CGFloat, color: NSColor) {
        let rect = CGRect(x: cx - w * 0.5, y: cy - h * 0.5, width: w, height: h)
        let path = CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
        ctx.addPath(path)
        ctx.setFillColor(color.cgColor)
        ctx.fillPath()
    }

    /// 还原冬日伙伴同款的清新通透五官：干净圆豆豆眼 + 精致小高光 + 软粉圆腮红
    private static func drawKawaiiFace(_ ctx: CGContext, lx: CGFloat, rx: CGFloat, ey: CGFloat,
                                       cheekLX: CGFloat, cheekRX: CGFloat, cheekY: CGFloat) {
        let dark = NSColor(calibratedWhite: 0.12, alpha: 1.0)
        let white = NSColor(calibratedWhite: 1.0, alpha: 0.95)
        let cheek = NSColor(calibratedRed: 1.0, green: 0.60, blue: 0.69, alpha: 0.72)

        self.fillCircle(ctx, cx: cheekLX, cy: cheekY, r: 2.5, color: cheek)
        self.fillCircle(ctx, cx: cheekRX, cy: cheekY, r: 2.5, color: cheek)

        for ex in [lx, rx] {
            self.fillCircle(ctx, cx: ex, cy: ey, r: 1.75, color: dark)
            self.fillCircle(ctx, cx: ex + 0.52, cy: ey + 0.58, r: 0.56, color: white)
        }
    }

    /// 精致无描边 3/4 侧身小雨披（敞开露出圆鼓鼓小肚皮，比死板圆筒罩更灵动可爱）
    private static func drawCape(_ ctx: CGContext, main: NSColor, deep: NSColor, collar: NSColor) {
        let cape = CGMutablePath()
        cape.move(to: CGPoint(x: -11.5, y: 11.5))
        cape.addQuadCurve(to: CGPoint(x: -7.5, y: 20.5), control: CGPoint(x: -11.8, y: 17.8))
        cape.addLine(to: CGPoint(x: 6.5, y: 20.5))
        cape.addQuadCurve(to: CGPoint(x: 8.8, y: 11.0), control: CGPoint(x: 9.2, y: 16.2))
        cape.addQuadCurve(to: CGPoint(x: -1.5, y: 8.8), control: CGPoint(x: 4.0, y: 8.2))
        cape.addQuadCurve(to: CGPoint(x: -11.5, y: 11.5), control: CGPoint(x: -7.0, y: 8.2))
        cape.closeSubpath()

        ctx.saveGState()
        ctx.addPath(cape)
        ctx.clip()
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [main.cgColor, deep.cgColor] as CFArray,
                              locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 21), end: CGPoint(x: 0, y: 8), options: [])
        }
        ctx.restoreGState()

        // 颈部小领结 / 围巾领
        self.fillRoundedRect(ctx, cx: 0.8, cy: 19.6, w: 15.0, h: 4.2, r: 2.1, color: collar)
    }

    private static func textures(for style: Int) -> CachedTextures {
        let key = style % 4
        if let hit = textureCache[key] { return hit }

        let dark = NSColor(calibratedWhite: 0.12, alpha: 1.0)
        let white = NSColor(calibratedWhite: 0.99, alpha: 1.0)

        let bootCol: NSColor
        let bootHighlight: NSColor
        let tailTex: SKTexture
        let tailPos: CGPoint
        let tailSize: CGSize
        let tailAnchor: CGPoint

        switch key {
        case 0: // 鹅黄雨披小萌狗
            bootCol = NSColor(calibratedRed: 0.99, green: 0.78, blue: 0.16, alpha: 1.0)
            bootHighlight = NSColor(calibratedRed: 1.00, green: 0.94, blue: 0.68, alpha: 0.85)
            tailSize = CGSize(width: 12, height: 15)
            tailPos = CGPoint(x: -11.0, y: 13.0)
            tailAnchor = CGPoint(x: 0.85, y: 0.25)
            tailTex = makeRetinaTexture(size: tailSize) { ctx in
                ctx.translateBy(x: 8.8, y: 3.5)
                ctx.rotate(by: 0.42)
                self.fillEllipse(ctx, cx: -2.0, cy: 4.8, w: 7.4, h: 10.6,
                                 color: NSColor(calibratedRed: 0.91, green: 0.94, blue: 0.98, alpha: 1))
            }
        case 1: // 草莓雨帽小企鹅
            bootCol = NSColor(calibratedRed: 0.98, green: 0.58, blue: 0.14, alpha: 1.0)
            bootHighlight = NSColor(calibratedRed: 1.00, green: 0.84, blue: 0.56, alpha: 0.8)
            tailSize = CGSize(width: 10, height: 14)
            tailPos = CGPoint(x: -9.5, y: 14.5)
            tailAnchor = CGPoint(x: 0.85, y: 0.75)
            tailTex = makeRetinaTexture(size: tailSize) { ctx in
                ctx.translateBy(x: 7.0, y: 10.5)
                ctx.rotate(by: 0.26)
                self.fillEllipse(ctx, cx: -1.8, cy: -4.2, w: 6.2, h: 11.4,
                                 color: NSColor(calibratedRed: 0.14, green: 0.21, blue: 0.36, alpha: 1))
            }
        case 2: // 薄荷青蛙披风小兔兔
            bootCol = NSColor(calibratedRed: 0.24, green: 0.78, blue: 0.62, alpha: 1.0)
            bootHighlight = NSColor(calibratedRed: 0.76, green: 0.98, blue: 0.90, alpha: 0.8)
            tailSize = CGSize(width: 10, height: 10)
            tailPos = CGPoint(x: -11.0, y: 11.5)
            tailAnchor = CGPoint(x: 0.8, y: 0.5)
            tailTex = makeRetinaTexture(size: tailSize) { ctx in
                self.fillCircle(ctx, cx: 4.6, cy: 5.0, r: 4.0,
                                color: NSColor(calibratedRed: 0.93, green: 0.95, blue: 0.98, alpha: 1))
            }
        default: // 晴空透明伞小棕熊
            bootCol = NSColor(calibratedRed: 0.32, green: 0.66, blue: 0.96, alpha: 1.0)
            bootHighlight = NSColor(calibratedRed: 0.78, green: 0.93, blue: 1.00, alpha: 0.85)
            tailSize = CGSize(width: 10, height: 10)
            tailPos = CGPoint(x: -11.0, y: 11.5)
            tailAnchor = CGPoint(x: 0.8, y: 0.5)
            tailTex = makeRetinaTexture(size: tailSize) { ctx in
                self.fillCircle(ctx, cx: 4.6, cy: 5.0, r: 3.9,
                                color: NSColor(calibratedRed: 0.68, green: 0.44, blue: 0.24, alpha: 1))
            }
        }

        // 圆润干净的小脚丫 / 小雨靴（无脏灰边框）
        let bootTex = makeRetinaTexture(size: CGSize(width: 9.5, height: 6.0)) { ctx in
            self.fillEllipse(ctx, cx: 4.8, cy: 3.0, w: 8.6, h: 5.2, color: bootCol)
            self.fillEllipse(ctx, cx: 6.0, cy: 3.8, w: 2.8, h: 1.3, color: bootHighlight)
        }

        // 1. 角色本体纹理（画布 54x54，原点 (27, 0)，纯色分层，无灰描边，3/4 灵动侧身！）
        let bodyTex = makeRetinaTexture(size: CGSize(width: 54, height: 54)) { ctx in
            ctx.translateBy(x: 27, y: 0)

            switch key {
            case 0: // 鹅黄雨披小萌狗（延续冬日小萌狗的圆滚侧身 + 暖棕垂耳 + 鹅黄渔夫帽与雨披）
                let fur = NSColor(calibratedWhite: 0.985, alpha: 1)
                let shade = NSColor(calibratedRed: 0.89, green: 0.92, blue: 0.97, alpha: 1)
                let earWarm = NSColor(calibratedRed: 0.93, green: 0.79, blue: 0.63, alpha: 1)
                let yellow = NSColor(calibratedRed: 1.00, green: 0.83, blue: 0.22, alpha: 1)
                let yellowDeep = NSColor(calibratedRed: 0.95, green: 0.68, blue: 0.12, alpha: 1)
                let skyRibbon = NSColor(calibratedRed: 0.36, green: 0.74, blue: 0.98, alpha: 1)

                // 圆滚滚小身体
                self.fillEllipse(ctx, cx: -1.0, cy: 11.5, w: 22.5, h: 17.5, color: fur)
                self.fillEllipse(ctx, cx: -3.5, cy: 9.0, w: 14.0, h: 9.5, color: shade.withAlphaComponent(0.45))
                // 鹅黄小雨披 + 天蓝领带结
                self.drawCape(ctx, main: yellow, deep: yellowDeep, collar: skyRibbon)
                self.fillRoundedRect(ctx, cx: -3.5, cy: 15.0, w: 4.2, h: 8.0, r: 2.0, color: skyRibbon)

                // 头部（3/4 面向右，完全不被伞柄挡住！）
                let hx: CGFloat = 2.0, hy: CGFloat = 26.0
                for sx in [-1.0, 1.0] as [CGFloat] {
                    ctx.saveGState()
                    ctx.translateBy(x: hx + sx * 10.6, y: hy - 0.6)
                    ctx.rotate(by: sx * -0.24)
                    self.fillEllipse(ctx, cx: 0, cy: 0, w: 7.4, h: 11.2, color: earWarm)
                    ctx.restoreGState()
                }
                self.fillEllipse(ctx, cx: hx, cy: hy, w: 22.4, h: 19.2, color: fur)
                self.drawKawaiiFace(ctx, lx: hx - 0.5, rx: hx + 6.5, ey: hy + 1.4,
                                    cheekLX: hx - 4.0, cheekRX: hx + 8.8, cheekY: hy - 2.3)
                self.fillEllipse(ctx, cx: hx + 3.4, cy: hy - 0.8, w: 3.4, h: 2.4, color: dark)

                // 俏皮歪戴的小黄鸭防水渔夫帽
                let brim = CGMutablePath()
                brim.move(to: CGPoint(x: hx - 11.5, y: hy + 7.2))
                brim.addQuadCurve(to: CGPoint(x: hx + 11.0, y: hy + 6.4), control: CGPoint(x: hx, y: hy + 11.4))
                brim.addQuadCurve(to: CGPoint(x: hx - 11.5, y: hy + 7.2), control: CGPoint(x: hx, y: hy + 5.6))
                ctx.addPath(brim); ctx.setFillColor(yellowDeep.cgColor); ctx.fillPath()
                let dome = CGMutablePath()
                dome.move(to: CGPoint(x: hx - 8.2, y: hy + 7.8))
                dome.addQuadCurve(to: CGPoint(x: hx + 7.8, y: hy + 7.4), control: CGPoint(x: hx - 0.5, y: hy + 17.8))
                dome.closeSubpath()
                ctx.addPath(dome); ctx.setFillColor(yellow.cgColor); ctx.fillPath()
                self.fillRoundedRect(ctx, cx: hx - 0.2, cy: hy + 8.5, w: 15.2, h: 2.4, r: 1.2, color: skyRibbon)

                // 伸向前侧握伞柄的软萌小白爪
                self.fillEllipse(ctx, cx: 11.5, cy: 14.0, w: 7.5, h: 5.2, color: fur)

            case 1: // 草莓雨帽小企鹅（延续冬日企鹅的胖墩海军蓝造型 + 草莓红雨帽与红围巾）
                let navy = NSColor(calibratedRed: 0.14, green: 0.21, blue: 0.36, alpha: 1)
                let orange = NSColor(calibratedRed: 0.99, green: 0.59, blue: 0.14, alpha: 1)
                let berry = NSColor(calibratedRed: 0.92, green: 0.24, blue: 0.32, alpha: 1)
                let berryDeep = NSColor(calibratedRed: 0.76, green: 0.16, blue: 0.24, alpha: 1)
                let gold = NSColor(calibratedRed: 1.00, green: 0.84, blue: 0.30, alpha: 1)

                // 胖嘟嘟企鹅身体 + 奶白圆肚皮
                self.fillEllipse(ctx, cx: -0.5, cy: 15.0, w: 23.5, h: 25.0, color: navy)
                self.fillEllipse(ctx, cx: 1.8, cy: 13.5, w: 15.8, h: 17.5, color: white)
                // 温暖草莓红小围巾 + 金色飘带
                self.fillRoundedRect(ctx, cx: 0.6, cy: 22.0, w: 18.8, h: 4.5, r: 2.2, color: berry)
                self.fillRoundedRect(ctx, cx: -4.2, cy: 17.0, w: 4.6, h: 8.5, r: 2.0, color: gold)

                // 企鹅圆脑袋 + 奶白脸颊 + 尖尖橘嘴
                let hx: CGFloat = 1.0, hy: CGFloat = 29.0
                self.fillEllipse(ctx, cx: hx, cy: hy, w: 20.4, h: 18.2, color: navy)
                self.fillEllipse(ctx, cx: hx + 2.4, cy: hy - 1.6, w: 15.4, h: 12.4, color: white)
                self.drawKawaiiFace(ctx, lx: hx + 0.3, rx: hx + 6.4, ey: hy + 1.0,
                                    cheekLX: hx - 2.0, cheekRX: hx + 8.0, cheekY: hy - 2.4)
                let beak = CGMutablePath()
                beak.move(to: CGPoint(x: hx + 4.8, y: hy - 0.8))
                beak.addLine(to: CGPoint(x: hx + 11.4, y: hy - 2.2))
                beak.addLine(to: CGPoint(x: hx + 4.8, y: hy - 3.8))
                beak.closeSubpath()
                ctx.addPath(beak); ctx.setFillColor(orange.cgColor); ctx.fillPath()

                // 草莓红防水小圆帽 + 小白毛球
                let hat = CGMutablePath()
                hat.move(to: CGPoint(x: hx - 9.0, y: hy + 6.8))
                hat.addQuadCurve(to: CGPoint(x: hx + 8.5, y: hy + 6.2), control: CGPoint(x: hx - 0.5, y: hy + 17.0))
                hat.closeSubpath()
                ctx.addPath(hat); ctx.setFillColor(berry.cgColor); ctx.fillPath()
                self.fillRoundedRect(ctx, cx: hx - 0.2, cy: hy + 6.8, w: 19.0, h: 3.4, r: 1.7, color: berryDeep)
                self.fillCircle(ctx, cx: hx - 0.6, cy: hy + 12.6, r: 2.6, color: white)

                // 往前伸着握伞的小企鹅翅膀
                ctx.saveGState()
                ctx.translateBy(x: 9.8, y: 14.5)
                ctx.rotate(by: 0.45)
                self.fillEllipse(ctx, cx: 1.5, cy: 0, w: 9.5, h: 5.2, color: navy)
                ctx.restoreGState()

            case 2: // 薄荷雨披小兔兔（雪白垂耳萌兔 + 薄荷青蛙叶雨披 + 鹅黄领结）
                let fur = NSColor(calibratedWhite: 0.99, alpha: 1)
                let shade = NSColor(calibratedRed: 0.91, green: 0.94, blue: 0.98, alpha: 1)
                let pink = NSColor(calibratedRed: 1.00, green: 0.68, blue: 0.77, alpha: 1)
                let mint = NSColor(calibratedRed: 0.28, green: 0.82, blue: 0.65, alpha: 1)
                let mintDeep = NSColor(calibratedRed: 0.18, green: 0.66, blue: 0.52, alpha: 1)
                let yellow = NSColor(calibratedRed: 1.00, green: 0.85, blue: 0.30, alpha: 1)

                self.fillEllipse(ctx, cx: -1.0, cy: 11.5, w: 21.8, h: 17.5, color: fur)
                self.fillEllipse(ctx, cx: -3.2, cy: 9.0, w: 13.0, h: 9.0, color: shade.withAlphaComponent(0.45))
                self.drawCape(ctx, main: mint, deep: mintDeep, collar: yellow)
                // 小黄蝴蝶结
                self.fillEllipse(ctx, cx: 4.0, cy: 18.8, w: 5.2, h: 3.6, color: yellow)
                self.fillEllipse(ctx, cx: 8.0, cy: 18.8, w: 5.2, h: 3.6, color: yellow)
                self.fillCircle(ctx, cx: 6.0, cy: 18.8, r: 1.8, color: NSColor(calibratedRed: 0.98, green: 0.56, blue: 0.24, alpha: 1))

                let hx: CGFloat = 1.8, hy: CGFloat = 25.5
                // 两只灵动雪白长兔耳（不穿模，优雅留在高高撑起的伞冠下方）
                for (dx, rot) in [(-4.8, 0.24), (2.2, -0.18)] as [(CGFloat, CGFloat)] {
                    ctx.saveGState()
                    ctx.translateBy(x: hx + dx, y: hy + 8.5)
                    ctx.rotate(by: rot)
                    self.fillEllipse(ctx, cx: 0, cy: 5.2, w: 6.2, h: 13.5, color: fur)
                    self.fillEllipse(ctx, cx: 0.3, cy: 4.8, w: 3.0, h: 8.6, color: pink)
                    ctx.restoreGState()
                }
                self.fillEllipse(ctx, cx: hx, cy: hy, w: 21.8, h: 18.6, color: fur)
                self.drawKawaiiFace(ctx, lx: hx - 0.5, rx: hx + 6.4, ey: hy + 1.2,
                                    cheekLX: hx - 3.8, cheekRX: hx + 8.6, cheekY: hy - 2.3)
                self.fillCircle(ctx, cx: hx + 3.2, cy: hy - 0.7, r: 1.4, color: NSColor(calibratedRed: 0.98, green: 0.46, blue: 0.58, alpha: 1))
                // 握伞小白爪
                self.fillEllipse(ctx, cx: 11.5, cy: 14.0, w: 7.0, h: 5.0, color: fur)

            default: // 晴空雨披小棕熊（延续冬日北极熊/小鹿的暖萌风格 + 天蓝小雨披 + 鹅黄围巾）
                let fur = NSColor(calibratedRed: 0.78, green: 0.54, blue: 0.34, alpha: 1)
                let furLight = NSColor(calibratedRed: 0.96, green: 0.87, blue: 0.74, alpha: 1)
                let sky = NSColor(calibratedRed: 0.38, green: 0.74, blue: 0.98, alpha: 1)
                let skyDeep = NSColor(calibratedRed: 0.24, green: 0.56, blue: 0.86, alpha: 1)
                let yellow = NSColor(calibratedRed: 1.00, green: 0.84, blue: 0.26, alpha: 1)

                self.fillEllipse(ctx, cx: -1.0, cy: 11.8, w: 23.0, h: 18.2, color: fur)
                self.drawCape(ctx, main: sky, deep: skyDeep, collar: yellow)
                self.fillRoundedRect(ctx, cx: -3.8, cy: 15.0, w: 4.4, h: 8.2, r: 2.0, color: yellow)

                let hx: CGFloat = 1.8, hy: CGFloat = 26.2
                // 两只圆润小熊耳朵
                for sx in [-1.0, 1.0] as [CGFloat] {
                    self.fillCircle(ctx, cx: hx + sx * 8.4, cy: hy + 7.6, r: 4.3, color: fur)
                    self.fillCircle(ctx, cx: hx + sx * 8.4, cy: hy + 7.5, r: 2.2, color: furLight)
                }
                self.fillEllipse(ctx, cx: hx, cy: hy, w: 22.4, h: 19.2, color: fur)
                self.fillEllipse(ctx, cx: hx + 3.4, cy: hy - 2.2, w: 10.6, h: 7.4, color: furLight)
                self.drawKawaiiFace(ctx, lx: hx - 0.5, rx: hx + 6.5, ey: hy + 1.5,
                                    cheekLX: hx - 4.0, cheekRX: hx + 8.8, cheekY: hy - 2.0)
                self.fillEllipse(ctx, cx: hx + 3.6, cy: hy - 0.5, w: 3.5, h: 2.4, color: dark)
                // 握伞小熊爪
                self.fillEllipse(ctx, cx: 11.5, cy: 14.0, w: 7.4, h: 5.2, color: fur)
            }
        }

        // 2. 侧握高拱精致雨伞（伞柄严格在右侧 x = +12.5，绝不遮脸！伞冠高拱在 y = 44..58，完整留出小耳朵与小帽子空间！）
        let umbTex = makeRetinaTexture(size: CGSize(width: 68, height: 68)) { ctx in
            ctx.translateBy(x: 34, y: 0)

            let shaftX: CGFloat = 12.0
            let canopyCenterX: CGFloat = 4.0
            let rimY: CGFloat = 44.5
            let peakY: CGFloat = 58.0

            // 略微后倾的优雅伞柄（从右下小爪握点 12.0,14 斜连到伞顶 4.0,58，完全绕开人脸！）
            let shaftPath = CGMutablePath()
            shaftPath.move(to: CGPoint(x: shaftX, y: 14.0))
            shaftPath.addLine(to: CGPoint(x: canopyCenterX, y: peakY))
            ctx.addPath(shaftPath)
            ctx.setStrokeColor(NSColor(calibratedWhite: 0.32, alpha: 0.90).cgColor)
            ctx.setLineWidth(1.55)
            ctx.setLineCap(.round)
            ctx.strokePath()

            // 温润木质 J 形弯柄（露出在小爪下方）
            let handleColor = NSColor(calibratedRed: 0.72, green: 0.46, blue: 0.24, alpha: 1.0)
            let jPath = CGMutablePath()
            jPath.move(to: CGPoint(x: shaftX, y: 14.5))
            jPath.addLine(to: CGPoint(x: shaftX + 0.6, y: 11.4))
            jPath.addArc(center: CGPoint(x: shaftX - 1.5, y: 11.4), radius: 2.1, startAngle: 0, endAngle: .pi, clockwise: true)
            ctx.addPath(jPath)
            ctx.setStrokeColor(handleColor.cgColor)
            ctx.setLineWidth(2.1)
            ctx.setLineCap(.round)
            ctx.strokePath()

            // 旋转坐标系让伞冠顺着伞柄自然微倾
            ctx.saveGState()
            ctx.translateBy(x: canopyCenterX, y: peakY)
            ctx.rotate(by: 0.16)

            // 伞顶暖金小尖珠
            self.fillCircle(ctx, cx: 0, cy: 1.2, r: 2.0, color: NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.34, alpha: 1))

            let halfW: CGFloat = 23.0
            let dropH: CGFloat = peakY - rimY
            let canopyPath = CGMutablePath()
            canopyPath.move(to: CGPoint(x: -halfW, y: -dropH))
            canopyPath.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: -18.5, y: -0.6))
            canopyPath.addQuadCurve(to: CGPoint(x: halfW, y: -dropH), control: CGPoint(x: 18.5, y: -0.6))
            let segW = (halfW * 2.0) / 4.0
            for s in (0..<4).reversed() {
                let xEnd = -halfW + CGFloat(s) * segW
                let xMid = xEnd + segW * 0.5
                canopyPath.addQuadCurve(to: CGPoint(x: xEnd, y: -dropH), control: CGPoint(x: xMid, y: -dropH + 2.8))
            }
            canopyPath.closeSubpath()

            let (topCol, botCol, ribCol, isPolka, isClear): (NSColor, NSColor, NSColor, Bool, Bool) = {
                switch key {
                case 0:
                    return (NSColor(calibratedRed: 1.00, green: 0.87, blue: 0.30, alpha: 0.96),
                            NSColor(calibratedRed: 0.98, green: 0.69, blue: 0.15, alpha: 0.94),
                            NSColor(calibratedRed: 1.00, green: 0.97, blue: 0.78, alpha: 0.92), false, false)
                case 1:
                    return (NSColor(calibratedRed: 0.98, green: 0.36, blue: 0.44, alpha: 0.96),
                            NSColor(calibratedRed: 0.84, green: 0.18, blue: 0.28, alpha: 0.94),
                            NSColor(calibratedRed: 1.00, green: 0.86, blue: 0.89, alpha: 0.88), true, false)
                case 2:
                    return (NSColor(calibratedRed: 0.34, green: 0.87, blue: 0.68, alpha: 0.95),
                            NSColor(calibratedRed: 0.18, green: 0.68, blue: 0.53, alpha: 0.93),
                            NSColor(calibratedRed: 0.86, green: 1.00, blue: 0.93, alpha: 0.90), false, false)
                default:
                    return (NSColor(calibratedRed: 0.76, green: 0.93, blue: 1.00, alpha: 0.70),
                            NSColor(calibratedRed: 0.46, green: 0.78, blue: 0.99, alpha: 0.56),
                            NSColor(calibratedRed: 0.97, green: 0.99, blue: 1.00, alpha: 0.95), false, true)
                }
            }()

            ctx.saveGState()
            ctx.addPath(canopyPath)
            ctx.clip()
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: [topCol.cgColor, botCol.cgColor] as CFArray,
                                  locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: -dropH), options: [])
            }
            if isPolka {
                for (dx, dy, r) in [(-12.5, -9.5, 1.9), (-4.8, -5.8, 2.1), (4.5, -5.2, 2.0), (13.0, -9.0, 1.9), (0.5, -10.5, 1.7)] as [(CGFloat, CGFloat, CGFloat)] {
                    self.fillCircle(ctx, cx: dx, cy: dy, r: r, color: white.withAlphaComponent(0.88))
                }
            } else {
                let gloss = CGMutablePath()
                gloss.move(to: CGPoint(x: -14.5, y: -8.5))
                gloss.addQuadCurve(to: CGPoint(x: -2.5, y: -2.4), control: CGPoint(x: -10.5, y: -2.8))
                ctx.addPath(gloss)
                ctx.setStrokeColor(white.withAlphaComponent(isClear ? 0.86 : 0.50).cgColor)
                ctx.setLineWidth(isClear ? 2.6 : 2.0)
                ctx.setLineCap(.round)
                ctx.strokePath()
            }
            ctx.restoreGState()

            // 纤细柔和的伞骨
            let ribs = CGMutablePath()
            ribs.move(to: .zero)
            ribs.addQuadCurve(to: CGPoint(x: -11.5, y: -dropH + 0.6), control: CGPoint(x: -7.8, y: -5.2))
            ribs.move(to: .zero)
            ribs.addQuadCurve(to: CGPoint(x: 0, y: -dropH + 0.6), control: CGPoint(x: 0.5, y: -6.5))
            ribs.move(to: .zero)
            ribs.addQuadCurve(to: CGPoint(x: 11.5, y: -dropH + 0.6), control: CGPoint(x: 7.8, y: -5.2))
            ctx.addPath(ribs)
            ctx.setStrokeColor(ribCol.cgColor)
            ctx.setLineWidth(0.95)
            ctx.strokePath()

            if isClear {
                ctx.addPath(canopyPath)
                ctx.setStrokeColor(ribCol.cgColor)
                ctx.setLineWidth(1.1)
                ctx.strokePath()
            }
            ctx.restoreGState()
        }

        let pair = CachedTextures(
            body: bodyTex,
            umbrella: umbTex,
            boot: bootTex,
            tail: tailTex,
            tailPos: tailPos,
            tailSize: tailSize,
            tailAnchor: tailAnchor)
        textureCache[key] = pair
        return pair
    }

    enum GaitKind {
        case skip      // 0 波妞风红裙女孩：元气双节拍小跳跑
        case waddle    // 1 龙猫风植绒森林精灵：憨厚左右大摇摆
        case scurry    // 2 煤炭球毛绒小精灵：果冻高频小碎步
        case prance    // 轻盈猫步
        case bunnyHop  // 4 嫩芽奶油瓷小白兔：蓄力兔跳
        case frogHop   // 5 青蛙帽雨衣萌娃：踩水小蛙跳
    }

    enum Behavior {
        case walk
        case waveAtYou(remaining: CGFloat, duration: CGFloat)
        case idleLook(remaining: CGFloat, peekDir: CGFloat)
        case crouchHop(elapsed: CGFloat, crouchDur: CGFloat, launched: Bool)
        case happyTwirl(remaining: CGFloat, duration: CGFloat)
        case dashBurst(remaining: CGFloat)
        case chaseBuddy(targetIdx: Int, remaining: CGFloat)
        case passing(elapsed: CGFloat, duration: CGFloat, distance: CGFloat, lift: CGFloat)
    }

    private static var shadowTexture: SKTexture? = {
        let img = NSImage(size: NSSize(width: 44, height: 14), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpaceCreateDeviceRGB()
            if let g = CGGradient(
                colorsSpace: cs,
                colors: [
                    CGColor(red: 0.04, green: 0.08, blue: 0.16, alpha: 0.34),
                    CGColor(red: 0.04, green: 0.08, blue: 0.16, alpha: 0.0),
                ] as CFArray,
                locations: [0, 1]
            ) {
                ctx.saveGState()
                ctx.translateBy(x: 22, y: 7)
                ctx.scaleBy(x: 1.0, y: 0.32)
                ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 20, options: [])
                ctx.restoreGState()
            }
            return true
        }
        return SKTexture(image: img)
    }()

    let style: Int               // 与 buddy3d_<style>_<pose>.png 对应
    let gait: GaitKind
    let usesArtworkSprite: Bool
    let poses: [Pose: SKTexture]?
    let isQuadruped: Bool
    let carriesUmbrella: Bool
    let artSprite: SKSpriteNode?
    let reflectionSprite: SKSpriteNode?
    let depthScale: CGFloat      // 0.95..1.08 细微前后景深缩放与层级排序
    var currentPose: Pose = .walkA
    let root = SKNode()
    let shadowNode: SKSpriteNode?
    let body = SKNode()
    let umbrella = SKNode()
    let tailNode: SKSpriteNode?
    let legL: SKSpriteNode?
    let legR: SKSpriteNode?
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var dir: CGFloat
    var facingScale: CGFloat     // 平滑转向缩放（避免 1 帧硬翻转）
    var walkSpeed: CGFloat
    var gliding = true           // true = 在空中缓缓飘降
    var dragging = false
    weak var windowPile: Pile?
    var onDock = false
    var dockStay: CGFloat = 0
    var dockCooldown: CGFloat = 0
    var stepPhase: CGFloat = 0
    var pauseTimer: CGFloat = 0
    var spinBoost: CGFloat = 0
    var behavior: Behavior = .walk
    var isPassing: Bool {
        if case .passing = behavior { return true }
        return false
    }
    var forwardSpeed: CGFloat {
        switch behavior {
        case .walk: return walkSpeed
        case .dashBurst: return walkSpeed * 1.8
        case .chaseBuddy: return walkSpeed * 1.65
        default: return 0
        }
    }
    var behaviorCooldown: CGFloat = 1.8
    var hopY: CGFloat = 0        // 地面原地跳跃/兔跳高度偏移
    var hopVy: CGFloat = 0
    var squash: CGFloat = 0      // 阻尼弹簧压扁/拉伸形变量（<0 压扁，>0 拉伸）
    var squashVel: CGFloat = 0
    var stepSplashAcc: CGFloat = 0
    var greetCooldown: CGFloat = 2.0
    var mouseReactCooldown: CGFloat = 2.5
    var furShakeTimer: CGFloat = 0
    var waveAfterLand: Bool = false
    var doubleHopRemaining: Int = 0
    var floatyGlide: Bool = false

    func setPose(_ requested: Pose) {
        let pose: Pose = isQuadruped && requested != .jump ? .walkA : requested
        guard currentPose != pose, let tex = poses?[pose] else { return }
        currentPose = pose
        artSprite?.texture = tex
        reflectionSprite?.texture = tex
        if isQuadruped { setPetStride(nil) }
    }

    func stridePose(_ step: CGFloat) -> Pose {
        if isQuadruped { return .walkA }
        return step >= 0 ? .walkA : .walkB
    }

    // 在同一张跑姿上交替抬脚，只变形底部，头和雨衣不受影响。
    private static let petStrides: [SKWarpGeometryGrid] = {
        let cols = 10, rows = 10
        var points: [SIMD2<Float>] = []
        for j in 0...rows {
            for i in 0...cols {
                points.append(SIMD2(Float(i) / Float(cols), Float(j) / Float(rows)))
            }
        }
        return (0..<24).map { frame in
            let angle = Float(frame) * 2 * .pi / 24
            let moved = points.map { p -> SIMD2<Float> in
                let foot = max(0, 1 - p.y * 5)
                let side = min(1, max(-1, (p.x - 0.5) * 7))
                let dx = side * foot * sin(angle) * 0.054
                let dy = max(0, side * cos(angle)) * foot * 0.045
                return p + SIMD2(dx, dy)
            }
            return SKWarpGeometryGrid(columns: cols, rows: rows, sourcePositions: points, destinationPositions: moved)
        }
    }()
    private var petStrideFrame: Int?

    func setPetStride(_ phase: CGFloat?) {
        let frame = phase.map { phase in
            let progress = phase.truncatingRemainder(dividingBy: 2 * .pi) / (2 * .pi)
            return Int(progress * CGFloat(Self.petStrides.count)) % Self.petStrides.count
        }
        guard petStrideFrame != frame else { return }
        petStrideFrame = frame
        let warp = frame.map { Self.petStrides[$0] }
        artSprite?.warpGeometry = warp
        reflectionSprite?.warpGeometry = warp
    }

    init(style: Int, x: CGFloat, y: CGFloat) {
        self.style = style
        let key = abs(style) % Self.styleCount
        self.isQuadruped = Self.petStyles.contains(key)
        self.carriesUmbrella = key == 0 || key == 5
        let kinds: [GaitKind] = [.skip, .waddle, .scurry, .prance, .bunnyHop, .frogHop,
                                 .waddle, .prance, .skip, .prance, .waddle]
        self.gait = kinds[abs(style) % kinds.count]
        self.depthScale = rnd(0.95, 1.07)
        self.x = x
        self.y = y
        self.dir = Bool.random() ? 1 : -1
        self.facingScale = self.dir
        switch self.gait {
        case .waddle:   self.walkSpeed = rnd(22, 29)
        case .scurry:   self.walkSpeed = rnd(44, 56)
        case .skip:     self.walkSpeed = rnd(38, 48)
        case .prance:   self.walkSpeed = rnd(36, 46)
        case .bunnyHop: self.walkSpeed = rnd(34, 44)
        case .frogHop:  self.walkSpeed = rnd(32, 42)
        }
        self.stepPhase = rnd(0, 6.28)
        self.behaviorCooldown = rnd(1.5, 3.6)

        if let st = Self.shadowTexture {
            let sh = SKSpriteNode(texture: st, size: CGSize(width: 44 * depthScale, height: 12 * depthScale))
            sh.position = CGPoint(x: 0, y: 1.5)
            sh.zPosition = -0.6
            root.addChild(sh)
            self.shadowNode = sh
        } else {
            self.shadowNode = nil
        }

        if let poseTexs = Self.bundledPoses(for: style), let initial = poseTexs[.walkA] {
            self.usesArtworkSprite = true
            self.poses = poseTexs
            self.tailNode = nil
            self.legL = nil
            self.legR = nil
            let s: CGFloat = 68.0 * depthScale
            let sprite = SKSpriteNode(texture: initial, size: CGSize(width: s, height: s))
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            sprite.position = .zero
            umbrella.position = .zero
            umbrella.addChild(sprite)
            body.addChild(umbrella)
            self.artSprite = sprite

            // 水面 / 玻璃 Dock 倒影（镜像当前实时 3D 姿态，随跳跃高度淡出缩放，极大增强三维空间落脚感！）
            let refl = SKSpriteNode(texture: initial, size: CGSize(width: s, height: s))
            refl.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            refl.position = CGPoint(x: 0, y: 2.0)
            refl.yScale = -0.34
            refl.alpha = 0.0
            refl.zPosition = -0.7
            root.addChild(refl)
            self.reflectionSprite = refl
        } else {
            self.usesArtworkSprite = false
            self.poses = nil
            self.artSprite = nil
            self.reflectionSprite = nil
            let tex = Self.textures(for: style)

            let tail = SKSpriteNode(texture: tex.tail, size: tex.tailSize)
            tail.anchorPoint = tex.tailAnchor
            tail.position = tex.tailPos
            tail.zPosition = -0.4
            body.addChild(tail)
            self.tailNode = tail

            if carriesUmbrella {
                let umbSprite = SKSpriteNode(texture: tex.umbrella, size: CGSize(width: 68, height: 68))
                umbSprite.anchorPoint = CGPoint(x: 0.5, y: 0)
                umbSprite.position = CGPoint(x: -12.0, y: -14.0)
                umbrella.position = CGPoint(x: 12.0, y: 14.0)
                umbrella.zPosition = -0.15
                umbrella.addChild(umbSprite)
                body.addChild(umbrella)
            }

            let lBoot = SKSpriteNode(texture: tex.boot, size: CGSize(width: 9.5, height: 6.0))
            lBoot.position = CGPoint(x: -5.5, y: 3.0)
            lBoot.zPosition = 0.0
            let rBoot = SKSpriteNode(texture: tex.boot, size: CGSize(width: 9.5, height: 6.0))
            rBoot.position = CGPoint(x: 5.5, y: 3.0)
            rBoot.zPosition = 0.25
            body.addChild(lBoot)
            body.addChild(rBoot)
            self.legL = lBoot
            self.legR = rBoot

            let bodySprite = SKSpriteNode(texture: tex.body, size: CGSize(width: 54, height: 54))
            bodySprite.anchorPoint = CGPoint(x: 0.5, y: 0)
            bodySprite.position = .zero
            bodySprite.zPosition = 0.15
            body.addChild(bodySprite)
        }

        root.addChild(body)
        root.position = CGPoint(x: x, y: y)
        root.zPosition = 7.0 + (depthScale - 0.95) * 4.0
    }
}

/// 底部活水水洼与空闲涨水渲染层（预烘焙无缝滚动波浪纹理 + 水下焦散光纹 + 气泡，零每帧路径重建）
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

// MARK: - SnowScene 世界切换 + 雨日童话完整物理与互动扩展

extension SnowScene {
    func setupWorldLayers() {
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

        applyAmbientTheme(Cfg.ambientTheme, animated: false)
    }

    func layoutWorldLayers() {
        lightningOverlay.size = size
        rainFlood?.rebuildCaustics(width: size.width)
    }

    func boostFocusVisibility(seconds: CGFloat = 4.0) {
        focusOverrideUntil = max(focusOverrideUntil, t + seconds)
        if isFocusFaded {
            isFocusFaded = false
            onAmbientStatusChange?()
        }
        focusAlpha = 1.0
        applyFocusAlpha()
    }

    /// 严格按当前世界切换冬日/雨日专属实体，互不串戏
    func syncWorldVisibility() {
        let isW = Cfg.ambientTheme.isWinter && !hasFullscreenApp
        // 全屏避让由桌面覆盖层负责隐藏和暂停，切换空间时保留原有阵容。
        let isR = Cfg.ambientTheme.isRain

        if !isW {
            garlandRoot.isHidden = true
            for entry in windowGarlands.values { entry.node.removeFromParent() }
            windowGarlands.removeAll()
            treeRoot.isHidden = true
            cannonRoot.removeAllChildren()
            cannonRoot.isHidden = true
            draggedBuddy = nil; draggedTree = nil; dragBall = nil; activeBall = nil
            for b in buddies {
                b.ladderNode?.removeFromParent(); b.ladderNode = nil; b.ladderProgress = -1
                removeParachute(b, floatAway: false)
                b.root.isHidden = true
            }
            for b in balls { b.node.isHidden = true }
            for g in droppedGifts { g.node.isHidden = true }
            if cleanupActive {
                for sw in sweepers {
                    sw.node.removeAllActions(); sw.node.removeFromParent()
                    sw.frostedNode?.removeAllActions(); sw.frostedNode?.removeFromParent()
                }
                sweepers.removeAll()
                groundOutsideDockCrop?.removeFromParent(); groundOutsideDockCrop = nil
                groundInsideDockCrop?.removeFromParent(); groundInsideDockCrop = nil
                cleanupActive = false
            }
            if let r = reindeer { r.removeAllActions(); r.removeFromParent(); reindeer = nil }
        } else {
            garlandRoot.isHidden = !Cfg.garlandsEnabled
            if Cfg.garlandsEnabled { rebuildGarlands() }
            treeRoot.isHidden = !Cfg.christmasTreesEnabled
            if Cfg.christmasTreesEnabled && trees.isEmpty { rebuildTrees() }
            cannonRoot.isHidden = false
            for b in buddies { b.root.isHidden = !Cfg.dockBuddyEnabled }
            for b in balls { b.node.isHidden = false }
            for g in droppedGifts { g.node.isHidden = false }
            syncTreeTargets()
        }

        rainWorldRoot.isHidden = !isR
        if isR {
            syncUmbrellaWalkersCount()
        } else {
            clearRainEntities()
        }

    }

    func applyAmbientTheme(_ theme: AmbientTheme, animated: Bool = true) {
        Cfg.ambientTheme = theme
        Cfg.saveAmbientPrefs()
        boostFocusVisibility(seconds: 4.5)

        layoutNightSky()
        syncWorldVisibility()

        for p in piles.values {
            p.applyTheme(theme)
            p.updateMaxH(Cfg.windowPileMax)
            if theme.isRain { p.clear() }
            p.dirty = true; p.redraw()
        }
        if let d = dockPile {
            d.applyTheme(theme)
            d.updateMaxH(Cfg.dockPileMax)
            if theme.isRain { d.clear() }
            d.dirty = true; d.redraw()
        }
        if let g = ground {
            g.applyTheme(theme)
            g.updateMaxH(Cfg.groundPileMax)
            g.body.isHidden = hasFullscreenApp || theme.isRain
            g.shade.isHidden = hasFullscreenApp || theme.isRain
            g.rim.isHidden = hasFullscreenApp || theme.isRain
            if theme.isRain { g.clear() }
            g.dirty = true; g.redraw()
        }

        let targetCount = Cfg.effectiveTargetFlakes
        var normalIdx = 0
        for i in flakes.indices.reversed() {
            let f = flakes[i]
            if f.isClump { recycle(at: i); continue }
            if normalIdx >= targetCount { recycle(at: i); continue }
            normalIdx += 1
            configureFlakeForCurrentWorld(f, layerIndex: normalIdx % 3, burst: false, keepPosition: true)
        }
        while normalIdx < targetCount {
            spawnFlake(y: rnd(0, size.height))
            normalIdx += 1
        }
    }

    func configureFlakeForCurrentWorld(_ f: Flake, layerIndex li: Int, burst: Bool, keepPosition: Bool = false) {
        let L = layers[max(0, min(layers.count - 1, li))]
        f.node.colorBlendFactor = 0
        f.node.blendMode = .alpha
        f.visualAspect = 1.0
        f.spinSpeed = 0

        if Cfg.ambientTheme.isWinter {
            f.size = CGFloat.random(in: L.size) * Cfg.flakeSizeScale
            let speedMul: CGFloat = burst ? rnd(1.15, 1.55) : 1.0
            f.vel = CGVector(dx: burst ? rnd(-35, 35) : 0, dy: -CGFloat.random(in: L.speed) * Cfg.fallSpeed * speedMul)
            f.swayAmp = CGFloat.random(in: L.sway)
            f.swayFreq = rnd(0.6, 1.6)
            f.windFactor = L.wind
            f.sparkle = (li == 2 && CGFloat.random(in: 0...1) < 0.75) || (li == 1 && CGFloat.random(in: 0...1) < 0.35)
            f.node.texture = f.sparkle ? sparkleTex : tex
            f.node.zRotation = f.sparkle ? rnd(0, 1.05) : 0
            f.baseAlpha = CGFloat.random(in: L.alpha)
            f.baseVisualSize = f.size * 2.2 * (f.sparkle ? 1.95 : 1.25)
        } else {
            f.size = CGFloat.random(in: L.size) * Cfg.flakeSizeScale
            let speedMul: CGFloat = burst ? rnd(5.2, 6.8) : rnd(4.4, 5.8)
            f.vel = CGVector(dx: 0, dy: -CGFloat.random(in: L.speed) * (Cfg.rainFallSpeed * 1.75) * speedMul)
            f.swayAmp = 0
            f.swayFreq = 0.5
            f.windFactor = L.wind * 0.55
            f.sparkle = false
            f.node.texture = rainTexture ?? tex
            f.visualAspect = 12.0
            f.baseAlpha = CGFloat.random(in: 0.38...0.78)
            f.baseVisualSize = max(2.2, min(4.2, f.size * 0.72))
            f.node.zRotation = 0
        }

        if !keepPosition {
            let spawnY = size.height + rnd(2, 30)
            f.node.position = CGPoint(x: rnd(-40, size.width + 40), y: spawnY)
        }
        applyWorldParticleVisual(to: f, atY: f.node.position.y)
    }

    @inline(__always) func applyWorldParticleVisual(to f: Flake, atY y: CGFloat) {
        let hNorm = max(0, min(1, y / max(1, size.height)))
        let fadeT = min(1, hNorm / 0.75)
        let factor: CGFloat = Cfg.ambientTheme.isRain ? (0.82 + 0.18 * fadeT) : (0.45 + 0.55 * fadeT)
        let visW = f.baseVisualSize * factor
        let visH = visW * f.visualAspect
        f.node.size = CGSize(width: visW, height: visH)
        let tw: CGFloat = f.sparkle ? (0.62 + 0.38 * sin(t * 4.2 + f.phase * 3.0)) : 1.0
        f.node.alpha = f.baseAlpha * factor * tw
    }

    // MARK: - 雨日核心物理：弹跳水珠 + 窗侧流淌水线 + 雨天伙伴 + 涨水与小鱼 + 闪电远雷

    func clearRainEntities() {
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
        for u in umbrellaWalkers { u.root.removeFromParent() }
        umbrellaWalkers.removeAll()
        draggedUmbrella = nil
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
                u.windowPile = nil
                u.gliding = true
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

    // MARK: - 雨天伙伴生成与交互

    func syncUmbrellaWalkersCount() {
        let target = (Cfg.ambientTheme.isRain && Cfg.rainUmbrellaEnabled)
            ? (assignedStyles?.count ?? Cfg.rainUmbrellaCount) : 0
        while umbrellaWalkers.count > target {
            let u = umbrellaWalkers.removeLast()
            if draggedUmbrella === u { draggedUmbrella = nil }
            u.root.removeFromParent()
        }
        while umbrellaWalkers.count < target {
            spawnUmbrellaWalker()
        }
    }

    func rebuildUmbrellaWalkers() {
        for u in umbrellaWalkers {
            if draggedUmbrella === u { draggedUmbrella = nil }
            u.root.removeFromParent()
        }
        umbrellaWalkers.removeAll()
        syncUmbrellaWalkersCount()
    }

    func spawnUmbrellaWalker(fromTop: Bool = true) {
        let roster = UmbrellaWalker.roster(forPack: Cfg.rainBuddyPack)
        let style = assignedStyles?[umbrellaWalkers.count] ?? roster[umbrellaWalkers.count % roster.count]
        // 优先填补空位，阵容刚落地时不会都挤在同一段 Dock 上。
        let slots = max(1, assignedStyles?.count ?? Cfg.rainUmbrellaCount)
        let stride = size.width / CGFloat(slots)
        let positions = (0..<slots).map { (CGFloat($0) + 0.5) * stride }
        func clearance(_ x: CGFloat) -> CGFloat {
            umbrellaWalkers.map { abs($0.x - x) }.min() ?? 0
        }
        let sx = umbrellaWalkers.isEmpty ? (positions.randomElement() ?? size.width / 2)
            : (positions.max { clearance($0) < clearance($1) } ?? size.width / 2)
        let sy = fromTop ? (size.height + rnd(20, 90)) : rnd(size.height * 0.45, size.height * 0.85)
        let u = UmbrellaWalker(style: style, x: sx, y: sy)
        u.gliding = true
        u.vy = -rnd(42, 62)
        rainWorldRoot.addChild(u.root)
        umbrellaWalkers.append(u)
    }

    func umbrellaAt(_ m: CGPoint) -> UmbrellaWalker? {
        guard Cfg.ambientTheme.isRain && Cfg.rainUmbrellaEnabled else { return nil }
        return umbrellaWalkers.filter {
            !$0.root.isHidden && abs(m.x - $0.x) < 30 && abs(m.y - ($0.y + $0.body.position.y + 29)) <= 35
        }.min {
            hypot(m.x - $0.x, m.y - $0.y - $0.body.position.y - 29) <
            hypot(m.x - $1.x, m.y - $1.y - $1.body.position.y - 29)
        }
    }

    func triggerUmbrellaReaction(_ u: UmbrellaWalker) {
        BuddySFXEngine.shared.playTap(style: u.style)
        let sKey = abs(u.style) % UmbrellaWalker.styleCount
        u.hopY = 0
        u.hopVy = 0
        u.waveAfterLand = false
        u.doubleHopRemaining = 0
        u.floatyGlide = false

        switch sKey {
        case 6: // 乳白米努特：抖毛甩水珠，再轻轻起跳。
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

        case 3: // 绿雨衣狸花：眯眼向前扑，张嘴笑着落地。
            u.spinBoost = 0
            u.gliding = true
            u.vx = u.dir * 126
            u.vy = 146
            u.squash = 0.18
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 64), symbols: ["🍃", "🐾"])

        case 10: // 蓝雨衣银虎斑：轻轻弹起。
            u.spinBoost = 0
            u.gliding = true
            u.vx = 0
            u.vy = 98
            u.squash = -0.24
            u.squashVel = 0.8
            u.waveAfterLand = true
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 64), symbols: ["🔔", "💙"])

        case 7, 9: // 布偶猫和三花猫保持朝向，向前跃起。
            u.spinBoost = 0
            u.vy = 178
            u.vx = u.dir * 38
            u.gliding = true
            u.windowPile = nil
            u.onDock = false
            u.squash = 0.22
            u.waveAfterLand = true
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🐾", "💗", "🎵"])
            for _ in 0..<8 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 52),
                                vel: CGVector(dx: rnd(-85, 85), dy: rnd(65, 145)))
            }

        case 8: // 短腿柯基：兴奋原地 3D 转圈 + 双连短腿 Q 弹狂跳！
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

        case 0: // 波妞风红裙女孩：踩浪花高跃滑翔 + 满天浪花气泡水珠！
            u.spinBoost = 0.72
            u.vy = 198
            u.vx = u.dir * 52
            u.gliding = true
            u.windowPile = nil
            u.onDock = false
            u.squash = 0.22
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🫧", "💧", "✨"])
            spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
            for _ in 0..<13 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-22, 22), y: u.y + rnd(10, 54)),
                                vel: CGVector(dx: rnd(-120, 120), dy: rnd(85, 185)))
            }

        case 1: // 龙猫风森林精灵：荷叶抖落晶莹雨珠 + 乘风缓缓浮空飘荡！
            u.spinBoost = 0.0
            u.vy = 148
            u.gliding = true
            u.floatyGlide = true
            u.windowPile = nil
            u.onDock = false
            u.squash = 0.18
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 68), symbols: ["🍃", "💧", "✨"])
            for _ in 0..<12 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-26, 26), y: u.y + 58),
                                vel: CGVector(dx: rnd(-75, 75), dy: rnd(30, 95)))
            }

        case 2: // 煤炭球小精灵：毛球果冻超弹射 + 四散炸出一圈金平糖星星雨！
            u.spinBoost = 0.62
            u.vy = 205
            u.vx = rnd(-55, 55)
            u.gliding = true
            u.windowPile = nil
            u.onDock = false
            u.squash = -0.25
            u.squashVel = 2.4
            u.behavior = .walk
            spawnStarCandyBurst(at: CGPoint(x: u.x, y: u.y + 38))
            for _ in 0..<6 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 46),
                                vel: CGVector(dx: rnd(-90, 90), dy: rnd(65, 140)))
            }

        case 4: // 嫩芽小白兔精灵：超级弹簧冲天兔跳 + 嫩芽开花特效！
            u.spinBoost = 0.45
            u.vy = 216
            u.gliding = true
            u.windowPile = nil
            u.onDock = false
            u.squash = 0.25
            u.waveAfterLand = true
            u.behavior = .walk
            spawnBuddyEmote(at: CGPoint(x: u.x - 10, y: u.y + 68), symbols: ["🌱"])
            spawnBuddyEmote(at: CGPoint(x: u.x + 12, y: u.y + 64), symbols: ["🌸", "✨"])
            for _ in 0..<7 {
                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 48),
                                vel: CGVector(dx: rnd(-80, 80), dy: rnd(70, 150)))
            }

        default: // 5 青蛙帽萌娃：踩水连环炸出三圈大涟漪 + 活泼二段蛙跳！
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

    private func spawnBuddyEmote(at pt: CGPoint, symbols: [String]) {
        guard !Cfg.saveBattery else { return }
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

    func stepWorldLayers(_ dt: CGFloat) {
        stepFocusFade(dt)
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
        u.gliding = true
        u.vx = u.dir * 34
        u.vy = sqrt(2 * 235 * (dock.maxY - u.y + 20))
        u.squash = -0.16
    }

    private func stepUmbrellaWalkers(_ dt: CGFloat, waterLevel: CGFloat) {
        guard Cfg.rainUmbrellaEnabled && !hiddenForFullscreen else { return }
        let mouse = localMouse
        let dock = rainDock
        if let dock { inviteToDock(dock) }
        let highestFoot = max(2, size.height - 116)
        let floorY = max(2, min(highestFoot, waterLevel - 2))

        for (idx, u) in umbrellaWalkers.enumerated() {
            u.dockCooldown = max(0, u.dockCooldown - dt)
            if !u.dragging && !u.gliding && (u.onDock || u.windowPile != nil) && waterLevel >= u.y {
                u.onDock = false
                u.windowPile = nil
                u.root.isHidden = false
            }
            u.tailNode?.zRotation = sin(t * (u.gliding ? 11.0 : 8.0) + u.stepPhase) * 0.28
            if u.greetCooldown > 0 { u.greetCooldown = max(0, u.greetCooldown - dt) }
            if u.mouseReactCooldown > 0 { u.mouseReactCooldown = max(0, u.mouseReactCooldown - dt) }

            // 阻尼弹簧压扁/拉伸形变回弹（赋予 3D 手办柔和弹性生命感）
            let springAccel = -165.0 * u.squash - 14.5 * u.squashVel
            u.squashVel += springAccel * dt
            u.squash = max(-0.26, min(0.26, u.squash + u.squashVel * dt))

            // 正面挥手时目标朝向固定为 +1（正对屏幕），其余行为丝滑转向 u.dir
            let isFrontWave: Bool
            if case .waveAtYou = u.behavior { isFrontWave = !u.isQuadruped } else { isFrontWave = false }
            let targetFacing: CGFloat = isFrontWave ? 1.0 : (u.dir >= 0 ? 1.0 : -1.0)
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

            if u.dragging {
                u.hopY = 0; u.hopVy = 0
                u.setPose(.jump)
                u.root.position = CGPoint(x: u.x, y: u.y)
                let swing = max(-0.36, min(0.36, -umbrellaDragVel.dx * 0.0011)) + sin(t * 13.5 + u.stepPhase) * 0.06
                u.umbrella.zRotation = swing
                u.body.position.y = 0
                u.body.xScale = safeFacing * 0.95
                u.body.yScale = 1.05
                u.shadowNode?.alpha = 0
                u.reflectionSprite?.alpha = 0
                continue
            }

            if u.gliding {
                // 撑伞优雅飘降：龙猫支持更轻柔的森林浮空飘落，其余随微风摆荡
                u.setPose(.jump)
                let maxFall: CGFloat = u.floatyGlide ? -36 : -66
                let grav: CGFloat = u.floatyGlide ? 155 : 235
                u.vy = max(maxFall, u.vy - grav * dt)
                let swayFreq: CGFloat = (u.gait == .scurry) ? 3.6 : 2.7
                let swayX = sin(t * swayFreq + u.stepPhase) * 28 + Cfg.windBias * 58
                u.vx *= max(0, 1 - 2.1 * dt)
                let prevY = u.y
                u.x += (u.vx + swayX) * dt
                u.y += u.vy * dt
                if u.vy > 0 && u.y > size.height - 80 {
                    u.y = size.height - 80
                    u.vy = -u.vy * 0.25
                }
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

                if u.x < 24 { u.x = 24; u.vx = abs(u.vx); u.dir = 1 }
                else if u.x > size.width - 24 { u.x = size.width - 24; u.vx = -abs(u.vx); u.dir = -1 }

                // 检测降落表面：Dock -> 应用窗口顶边 -> 水面/地面
                if u.vy < 0 {
                    var landed = false
                    var landedOnWater = false
                    if let d = dock, u.dockCooldown <= 0, u.x >= d.minX + 12 && u.x <= d.maxX - 12,
                       prevY >= d.maxY - 2 && u.y <= d.maxY + 2,
                       umbrellaWalkers.filter({ $0.onDock }).count < dockCapacity(d) {
                        u.y = d.maxY; u.gliding = false; u.onDock = true; u.windowPile = nil
                        u.dockStay = rnd(14, 30)
                        landed = true
                    }
                    if !landed {
                        for item in order {
                            guard let p = piles[item.id], p.width > 90, p.topY > waterLevel,
                                  u.x >= p.minX + 14 && u.x <= p.minX + p.width - 14,
                                  let c = p.col(at: u.x), !p.occ[c],
                                  prevY >= p.topY - 2 && u.y <= p.topY + 4 else { continue }
                            u.y = p.topY; u.gliding = false; u.windowPile = p; u.onDock = false
                            landed = true
                            break
                        }
                    }
                    if !landed && u.y <= floorY {
                        u.y = floorY; u.gliding = false; u.windowPile = nil; u.onDock = false
                        landed = true
                        landedOnWater = true
                    }
                    if landed {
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
                            spawnBounceDrop(at: CGPoint(x: u.x + rnd(-10, 10), y: u.y + 4),
                                            vel: CGVector(dx: rnd(-55, 55), dy: rnd(45, 95)))
                        }
                    }
                }
            } else {
                // 地面 / 窗口顶 / Dock：结合 4 姿态真帧切换 + 3D 正面回头挥手 + 追逐/踩水/转盘自旋！
                let onWaterSurface = (!u.onDock && u.windowPile == nil)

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
                                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-9, 9), y: u.y + 3),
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

                var gaitBounce: CGFloat = 0
                var gaitTilt: CGFloat = Cfg.windBias * 0.05 * u.dir
                var gaitSx: CGFloat = 1.0
                var gaitSy: CGFloat = 1.0
                var desiredPose: UmbrellaWalker.Pose = .walkA

                switch u.behavior {
                case .walk:
                    u.behaviorCooldown -= dt
                    let freq: CGFloat
                    switch u.gait {
                    case .skip:     freq = 8.4
                    case .waddle:   freq = 5.4
                    case .scurry:   freq = 12.2
                    case .prance:   freq = 8.0
                    case .bunnyHop: freq = 5.8
                    case .frogHop:  freq = 6.2
                    }
                    let prevPhase = u.stepPhase
                    u.stepPhase += dt * freq
                    let s = sin(u.stepPhase)
                    let absS = abs(s)

                    desiredPose = (u.hopY > 3.5) ? .jump : u.stridePose(s)

                    switch u.gait {
                    case .skip:
                        let speedMod = 0.80 + 0.40 * absS
                        u.x += u.dir * u.walkSpeed * speedMod * dt
                        gaitBounce = pow(absS, 0.78) * 5.6
                        gaitTilt = s * 0.075 - 0.04 + Cfg.windBias * 0.04 * u.dir
                        gaitSy = 0.95 + absS * 0.09
                        gaitSx = 1.04 - absS * 0.05
                    case .waddle:
                        u.x += u.dir * u.walkSpeed * (0.85 + 0.25 * absS) * dt
                        gaitBounce = absS * 2.2
                        gaitTilt = s * 0.115 + Cfg.windBias * 0.03 * u.dir
                        gaitSy = 0.97 + absS * 0.05
                        gaitSx = 1.03 - absS * 0.03
                    case .scurry:
                        u.x += u.dir * u.walkSpeed * dt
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
                        u.x += u.dir * u.walkSpeed * airMove * dt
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
                        u.x += u.dir * u.walkSpeed * (0.88 + 0.26 * absS) * dt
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

                    // 自主切换多种生动 3D 动作：正面回头朝你挥手 / 蓄力大跳 / 3D 展示台自旋 / 追逐小伙伴 / 冲刺
                    if u.behaviorCooldown <= 0 && u.hopY <= 1.0 {
                        let roll = CGFloat.random(in: 0...1)
                        if roll < 0.28 {
                            // 转身正对镜头挥手打招呼（打破 2D 纸片感的关键立体互动！）
                            let dur = rnd(1.4, 2.3)
                            u.behavior = .waveAtYou(remaining: dur, duration: dur)
                            if CGFloat.random(in: 0...1) < 0.65 {
                                spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["👋", "✨", "💛"])
                            }
                        } else if roll < 0.50 {
                            // 蓄力压扁 → 切到闭眼大笑腾空跳（.jump）！
                            u.behavior = .crouchHop(elapsed: 0, crouchDur: 0.15, launched: false)
                        } else if roll < 0.68 && u.isQuadruped {
                            u.behavior = .dashBurst(remaining: rnd(0.65, 1.15))
                        } else if roll < 0.68 {
                            // 3D 旋转展示台自旋（旋转中途切正面 .wave 姿态，甩出细碎水珠！）
                            let dur = rnd(0.65, 0.85)
                            u.behavior = .happyTwirl(remaining: dur, duration: dur)
                            for _ in 0..<5 {
                                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 50),
                                                vel: CGVector(dx: rnd(-75, 75), dy: rnd(38, 92)))
                            }
                        } else if roll < 0.73, u.greetCooldown <= 0, let targetIdx = findChaseTarget(for: idx, walker: u) {
                            // 发现附近的小伙伴，欢快追过去找 TA 玩！
                            u.behavior = .chaseBuddy(targetIdx: targetIdx, remaining: rnd(1.8, 3.0))
                            u.squash = 0.14
                            spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 66), symbols: ["🎵", "✨"])
                        } else if roll < 0.92 {
                            // 停下回头张望雨景
                            let dur = rnd(1.0, 1.8)
                            let peek: CGFloat = Bool.random() ? -u.dir : u.dir
                            u.behavior = .idleLook(remaining: dur, peekDir: peek)
                        } else {
                            // 欢快小冲刺
                            u.behavior = .dashBurst(remaining: rnd(0.8, 1.4))
                            u.squash = 0.14
                        }
                    }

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
                                    spawnBounceDrop(at: CGPoint(x: u.x + rnd(-12, 12), y: u.y + 4),
                                                    vel: CGVector(dx: rnd(-68, 68), dy: rnd(58, 115)))
                                }
                            }
                        } else {
                            u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: false)
                        }
                    } else {
                        desiredPose = .jump
                        u.x += u.dir * u.walkSpeed * 0.70 * dt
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
                    u.x += u.dir * ((p - previous) * duration * u.walkSpeed + eased * extra)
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
                    u.x += u.dir * u.walkSpeed * 1.80 * dt
                    gaitBounce = absS * 5.4
                    gaitTilt = -0.10 + s * 0.07
                    gaitSy = 0.94 + absS * 0.11
                    gaitSx = 1.06 - absS * 0.07
                    if onWaterSurface && CGFloat.random(in: 0...1) < dt * 7.0 {
                        spawnBounceDrop(at: CGPoint(x: u.x - u.dir * 8, y: u.y + 3),
                                        vel: CGVector(dx: -u.dir * rnd(35, 70), dy: rnd(38, 76)))
                    }
                    if nextRem <= 0 {
                        u.behavior = .walk
                        u.behaviorCooldown = rnd(2.2, 4.4)
                    } else {
                        u.behavior = .dashBurst(remaining: nextRem)
                    }

                case .chaseBuddy(let targetIdx, let rem):
                    let nextRem = rem - dt
                    if targetIdx < umbrellaWalkers.count && targetIdx != idx {
                        let target = umbrellaWalkers[targetIdx]
                        let dx = target.x - u.x
                        if abs(dx) < 94 || nextRem <= 0 || target.gliding || target.dragging || abs(target.y - u.y) > 22 {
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
                            u.x += u.dir * u.walkSpeed * 1.65 * dt
                            gaitBounce = absS * 5.2
                            gaitTilt = -0.09 + s * 0.07
                            gaitSy = 0.94 + absS * 0.10
                            gaitSx = 1.05 - absS * 0.06
                            u.behavior = .chaseBuddy(targetIdx: targetIdx, remaining: nextRem)
                        }
                    } else {
                        u.behavior = .walk
                        u.behaviorCooldown = rnd(2.0, 4.0)
                    }
                }

                // 如果正在高跳（例如被闪电吓跳/擦肩跳），自动展示 .jump 腾空姿态
                if u.isQuadruped && (u.hopY > 0 || u.hopVy > 0) {
                    desiredPose = .jump
                } else if u.hopY > 8.0 && !isFrontWave {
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

                // 支撑检测：走到窗口尽头优雅撑伞飘下去！
                if let wp = u.windowPile {
                    if !piles.values.contains(where: { $0 === wp }) {
                        u.windowPile = nil; u.gliding = true; u.vy = -20; u.hopY = 0; u.hopVy = 0
                    } else if u.x < wp.minX + 6 || u.x > wp.minX + wp.width - 6 {
                        u.windowPile = nil; u.gliding = true; u.vx = u.dir * 42; u.vy = 42; u.squash = 0.16; u.hopY = 0; u.hopVy = 0
                    } else {
                        u.y = wp.topY
                        if let c = wp.col(at: u.x) { u.root.isHidden = wp.occ[c] }
                    }
                } else if u.onDock {
                    u.dockStay -= dt
                    if let d = dock, u.dockStay > 0, u.x >= d.minX - 24, u.x <= d.maxX + 24 {
                        u.y = d.maxY
                        u.root.isHidden = false
                        if u.x < d.minX + 18 { u.x = d.minX + 18; u.dir = 1 }
                        if u.x > d.maxX - 18 { u.x = d.maxX - 18; u.dir = -1 }
                    } else {
                        u.onDock = false
                        u.dockCooldown = rnd(8, 16)
                        u.gliding = true
                        u.vx = u.dir * 50; u.vy = 36
                        u.hopY = 0; u.hopVy = 0
                    }
                } else {
                    u.root.isHidden = false
                    u.y = max(2, min(highestFoot, (rainFlood?.surfaceY(at: u.x, time: t) ?? 8) - 2))
                    if u.x < 28 { u.x = 28; u.dir = 1 }
                    else if u.x > size.width - 28 { u.x = size.width - 28; u.dir = -1 }
                }
                if u.gliding && u.isPassing {
                    u.y += totalY
                    u.body.position.y = 0
                    u.behavior = .walk
                }
            }

            u.root.position = CGPoint(x: u.x, y: u.y)
        }

        planPasses()
        separateWalkers(dt)
    }

    // 只考虑正前方即将碰面的邻居。迎面时由一只借道，同向时快的超越慢的。
    private func planPasses() {
        let row = umbrellaWalkers.filter { !$0.dragging && !$0.gliding && !$0.root.isHidden }
            .sorted { $0.x < $1.x }
        for (left, right) in zip(row, row.dropFirst()) {
            let gap = right.x - left.x
            guard gap < 96, abs(left.y - right.y) < 36, !left.isPassing, !right.isPassing else { continue }
            let lv = left.dir * left.forwardSpeed
            let rv = right.dir * right.forwardSpeed
            let closing = lv - rv
            guard closing > 4, gap < 79 + min(16, closing * 0.16) else { continue }
            let headOn = lv > 0 && rv < 0
            let goRight = headOn ? rnd(0, closing) < lv : lv > 0
            let passer = goRight ? left : right
            let neighbor = goRight ? right : left
            // 前方的宠物已经要到屏幕边缘折返时，稍等它转身再会合。
            let runway = goRight ? size.width - 28 - passer.x : passer.x - 28
            if !headOn && neighbor.forwardSpeed > 0 && runway < gap + 45 { continue }
            guard passer.hopY < 6, passer.hopVy <= 0 else { continue }
            let duration = headOn ? rnd(1.1, 1.42) : rnd(1.42, 1.75)
            let drift = (goRight ? rv : -lv) * duration
            let distance = min(runway, max(92, gap + 68 + drift))
            guard distance > 0 else { continue }
            let arc = passer.gait == .waddle ? rnd(43, 51) : rnd(55, 74)
            let lift = min(arc, max(12, size.height - passer.y - 68))
            passer.behavior = .passing(elapsed: 0, duration: duration, distance: distance, lift: lift)
            if headOn && left.greetCooldown <= 0 && right.greetCooldown <= 0 {
                left.greetCooldown = rnd(12, 20)
                right.greetCooldown = rnd(12, 20)
                BuddySFXEngine.shared.playBuddyGreet()
                spawnBuddyEmote(at: CGPoint(x: neighbor.x, y: neighbor.y + 68), symbols: ["✨", "💛", "🎵", "🌸"])
            }
        }
    }

    // 仅在同一高度让路。先求整排目标位置，再限速靠近，避免多只相互推挤和瞬移。
    private func separateWalkers(_ dt: CGFloat) {
        let walkers = umbrellaWalkers.filter { !$0.dragging && !$0.isPassing && !$0.root.isHidden }
        guard walkers.count > 1 else { return }
        // 飘降时也会被同向风吹到一起，但不让空中的伙伴推着地面伙伴跑。
        var pending = walkers.sorted { a, b in a.gliding == b.gliding ? a.y < b.y : !a.gliding }
        while let first = pending.first {
            let count = pending.prefix { $0.gliding == first.gliding && $0.y - first.y < 36 }.count
            let row = pending.prefix(count).sorted { $0.x < $1.x }
            pending.removeFirst(count)
            guard count > 1 else { continue }
            // 与地面的 28pt 折返点一致，不能先把它推回去导致一直朝墙走。
            let edge = min(28, size.width / 2)
            let gap = min(78, (size.width - 2 * edge) / CGFloat(count - 1))
            // 把间隔从坐标中扣除，合并逆序段并取均值，让拥挤区域向两边均匀展开。
            var blocks: [(mean: CGFloat, count: Int)] = []
            for (i, u) in row.enumerated() {
                var mean = u.x - CGFloat(i) * gap
                var n = 1
                while let last = blocks.last, last.mean > mean {
                    blocks.removeLast()
                    mean = (mean * CGFloat(n) + last.mean * CGFloat(last.count)) / CGFloat(n + last.count)
                    n += last.count
                }
                blocks.append((mean, n))
            }
            var index = 0
            for block in blocks {
                let base = max(edge, min(size.width - edge - CGFloat(count - 1) * gap, block.mean))
                for _ in 0..<block.count {
                    let u = row[index]
                    let delta = base + CGFloat(index) * gap - u.x
                    if abs(delta) > 0.01 {
                        let limit = (u.gliding ? 210 : 150) * dt
                        u.x += max(-limit, min(limit, delta))
                        u.root.position.x = u.x
                    }
                    index += 1
                }
            }
        }
    }

    private func findChaseTarget(for selfIdx: Int, walker u: UmbrellaWalker) -> Int? {
        for (j, other) in umbrellaWalkers.enumerated() where j != selfIdx {
            if !other.gliding && !other.dragging && !other.root.isHidden && other.greetCooldown <= 0 &&
               abs(other.y - u.y) < 18 && abs(other.x - u.x) > 145 && abs(other.x - u.x) < 300 {
                return j
            }
        }
        return nil
    }

    // MARK: - 专注退避

    private func stepFocusFade(_ dt: CGFloat) {
        if !Cfg.focusAutoFade || t < focusOverrideUntil {
            if isFocusFaded {
                isFocusFaded = false
                onAmbientStatusChange?()
            }
            if focusAlpha < 0.999 {
                focusAlpha = min(1.0, focusAlpha + dt * 2.8)
                applyFocusAlpha()
            }
            return
        }

        focusPollAcc += dt
        if focusPollAcc >= 0.25 {
            focusPollAcc = 0
            let sinceKey = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
            let typingNow = sinceKey >= 0 && sinceKey < 2.8
            if typingNow != isFocusFaded {
                isFocusFaded = typingNow
                onAmbientStatusChange?()
            }
        }

        let target: CGFloat = isFocusFaded ? 0.18 : 1.0
        let rate: CGFloat = isFocusFaded ? 2.1 : 1.15
        if abs(focusAlpha - target) > 0.002 {
            focusAlpha += (target - focusAlpha) * min(1.0, dt * rate)
            applyFocusAlpha()
        }
    }

    private func applyFocusAlpha() {
        world.alpha = focusAlpha
        garlandRoot.alpha = focusAlpha
        nightSky.alpha = 0.35 + 0.65 * focusAlpha
    }
}
