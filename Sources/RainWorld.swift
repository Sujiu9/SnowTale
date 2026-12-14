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

/// 撑伞漫步小伙伴（4 位与冬日萌宠同款画风的 3/4 侧身精致雨日小动物：小萌狗 / 小企鹅 / 小兔兔 / 小棕熊）
/// 4x 超采样无脏灰描边纯色矢量风 + 伞柄侧握绝不遮脸 + 摇摆尾巴/翅膀 + 预烘焙 SKSpriteNode 零 SKShapeNode 开销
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
    private static var textureCache: [Int: CachedTextures] = [:]
    private static var artworkCache: [Int: SKTexture] = [:]
    static let styleCount = 8

    /// 优先加载应用内手绘水彩风精灵贴图（波妞风萌娃 + 宫崎骏风森林/魔法小精灵）
    private static func bundledArtwork(for style: Int) -> SKTexture? {
        let key = style % self.styleCount
        if let hit = artworkCache[key] { return hit }
        let name = "buddy_\(key)"
        let candidates: [URL?] = [
            Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "RainBuddies"),
            Bundle.main.resourceURL?.appendingPathComponent("RainBuddies/\(name).png"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("assets/rain_buddies/\(name).png"),
        ]
        for case let url? in candidates {
            if let img = NSImage(contentsOf: url) {
                let tex = SKTexture(image: img)
                tex.filteringMode = .linear
                artworkCache[key] = tex
                return tex
            }
        }
        return nil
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
        case skip      // 波妞风红裙女孩：欢快蹦跳小跑
        case waddle    // 龙猫风荷叶精灵：憨厚左右大摇摆
        case scurry    // 煤炭球小精灵：弹性小碎步急走急停
        case jaunt     // 鹅黄雨衣小男孩：轻快好奇散步
        case prance    // 黑猫：灵动猫步轻跃
        case twirler   // 粉雨衣双马尾女孩：摇曳步态+爱转伞
        case bunnyHop  // 嫩芽小白兔：真正蓄力兔跳
        case frogHop   // 青蛙帽萌娃：踩水小蛙跳
    }

    enum Behavior {
        case walk
        case idleLook(remaining: CGFloat, peekDir: CGFloat)
        case crouchHop(elapsed: CGFloat, crouchDur: CGFloat, launched: Bool)
        case happyTwirl(remaining: CGFloat, duration: CGFloat)
        case dashBurst(remaining: CGFloat)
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

    let style: Int               // 0..7：波妞红裙女孩 / 荷叶森林精灵 / 煤炭球精灵 / 鹅黄雨衣男孩 / 红结黑猫 / 粉雨衣女孩 / 嫩芽小白兔 / 青蛙帽萌娃
    let gait: GaitKind
    let usesArtworkSprite: Bool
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
    var gliding = true           // true = 撑伞在空中缓缓飘降
    var dragging = false
    weak var windowPile: Pile?
    var onDock = false
    var stepPhase: CGFloat = 0
    var pauseTimer: CGFloat = 0
    var spinBoost: CGFloat = 0
    var behavior: Behavior = .walk
    var behaviorCooldown: CGFloat = 1.8
    var hopY: CGFloat = 0        // 地面原地跳跃/兔跳高度偏移
    var hopVy: CGFloat = 0
    var squash: CGFloat = 0      // 阻尼弹簧压扁/拉伸形变量（<0 压扁，>0 拉伸）
    var squashVel: CGFloat = 0
    var stepSplashAcc: CGFloat = 0
    var greetCooldown: CGFloat = 2.0
    var mouseReactCooldown: CGFloat = 2.5

    init(style: Int, x: CGFloat, y: CGFloat) {
        self.style = style
        let kinds: [GaitKind] = [.skip, .waddle, .scurry, .jaunt, .prance, .twirler, .bunnyHop, .frogHop]
        self.gait = kinds[abs(style) % kinds.count]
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
        case .frogHop:  self.walkSpeed = rnd(30, 40)
        case .twirler:  self.walkSpeed = rnd(30, 38)
        case .jaunt:    self.walkSpeed = rnd(32, 42)
        }
        self.stepPhase = rnd(0, 6.28)
        self.behaviorCooldown = rnd(1.4, 3.6)

        if let st = Self.shadowTexture {
            let sh = SKSpriteNode(texture: st, size: CGSize(width: 40, height: 11))
            sh.position = CGPoint(x: 0, y: 1.5)
            sh.zPosition = -0.6
            root.addChild(sh)
            self.shadowNode = sh
        } else {
            self.shadowNode = nil
        }

        if let artTex = Self.bundledArtwork(for: style) {
            self.usesArtworkSprite = true
            self.tailNode = nil
            self.legL = nil
            self.legR = nil
            let sprite = SKSpriteNode(texture: artTex, size: CGSize(width: 64, height: 64))
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            sprite.position = .zero
            umbrella.position = .zero
            umbrella.addChild(sprite)
            body.addChild(umbrella)
        } else {
            self.usesArtworkSprite = false
            let tex = Self.textures(for: style)

            let tail = SKSpriteNode(texture: tex.tail, size: tex.tailSize)
            tail.anchorPoint = tex.tailAnchor
            tail.position = tex.tailPos
            tail.zPosition = -0.4
            body.addChild(tail)
            self.tailNode = tail

            let umbSprite = SKSpriteNode(texture: tex.umbrella, size: CGSize(width: 68, height: 68))
            umbSprite.anchorPoint = CGPoint(x: 0.5, y: 0)
            umbSprite.position = CGPoint(x: -12.0, y: -14.0)
            umbrella.position = CGPoint(x: 12.0, y: 14.0)
            umbrella.zPosition = -0.15
            umbrella.addChild(umbSprite)
            body.addChild(umbrella)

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
        root.zPosition = 7.2
    }
}

/// 涨水后在水底优雅游动的小锦鲤/小金鱼（预烘焙纹理精灵）
@MainActor final class RainFish {
    private static var bodyCache: [Int: SKTexture] = [:]
    private static var tailCache: [Int: SKTexture] = [:]

    private static func textures(paletteIdx: Int) -> (body: SKTexture, tail: SKTexture) {
        let key = paletteIdx % 4
        if let b = bodyCache[key], let t = tailCache[key] { return (b, t) }
        let colors: [NSColor] = [
            NSColor(calibratedRed: 1.00, green: 0.46, blue: 0.24, alpha: 0.88),
            NSColor(calibratedRed: 1.00, green: 0.78, blue: 0.28, alpha: 0.86),
            NSColor(calibratedRed: 0.98, green: 0.94, blue: 0.90, alpha: 0.88),
            NSColor(calibratedRed: 0.46, green: 0.86, blue: 0.98, alpha: 0.82),
        ]
        let col = colors[key]
        let L: CGFloat = 24
        let bodyImg = NSImage(size: NSSize(width: 32, height: 18), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.translateBy(x: 16, y: 9)
            let bp = CGMutablePath()
            bp.move(to: CGPoint(x: L * 0.55, y: 0))
            bp.addQuadCurve(to: CGPoint(x: -L * 0.45, y: 0), control: CGPoint(x: L * 0.08, y: L * 0.30))
            bp.addQuadCurve(to: CGPoint(x: L * 0.55, y: 0), control: CGPoint(x: L * 0.08, y: -L * 0.30))
            bp.closeSubpath()
            ctx.addPath(bp)
            ctx.setFillColor(col.cgColor)
            ctx.fillPath()
            ctx.addPath(bp)
            ctx.setStrokeColor(NSColor(calibratedWhite: 1, alpha: 0.35).cgColor)
            ctx.setLineWidth(0.6)
            ctx.strokePath()
            ctx.setFillColor(NSColor(calibratedWhite: 0.1, alpha: 0.9).cgColor)
            ctx.fillEllipse(in: CGRect(x: L * 0.30 - 1.1, y: L * 0.06 - 1.1, width: 2.2, height: 2.2))
            return true
        }
        let tailImg = NSImage(size: NSSize(width: 14, height: 16), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.translateBy(x: 13, y: 8)
            let tp = CGMutablePath()
            tp.move(to: .zero)
            tp.addLine(to: CGPoint(x: -L * 0.42, y: L * 0.26))
            tp.addQuadCurve(to: CGPoint(x: -L * 0.42, y: -L * 0.26), control: CGPoint(x: -L * 0.26, y: 0))
            tp.closeSubpath()
            ctx.addPath(tp)
            ctx.setFillColor(col.withAlphaComponent(0.70).cgColor)
            ctx.fillPath()
            return true
        }
        let bt = SKTexture(image: bodyImg), tt = SKTexture(image: tailImg)
        bodyCache[key] = bt
        tailCache[key] = tt
        return (bt, tt)
    }

    let root = SKNode()
    let tail: SKSpriteNode
    var x: CGFloat
    var y: CGFloat
    var dir: CGFloat
    var speed: CGFloat
    var phase: CGFloat
    var boostTimer: CGFloat = 0
    let bodyLen: CGFloat

    init(x: CGFloat, y: CGFloat, dir: CGFloat) {
        self.x = x
        self.y = y
        self.dir = dir
        self.speed = rnd(28, 48)
        self.phase = rnd(0, 6.28)
        self.bodyLen = rnd(16, 24)

        let scale = bodyLen / 24.0
        let tex = Self.textures(paletteIdx: Int.random(in: 0..<4))
        let bodyNode = SKSpriteNode(texture: tex.body, size: CGSize(width: 32 * scale, height: 18 * scale))
        root.addChild(bodyNode)

        tail = SKSpriteNode(texture: tex.tail, size: CGSize(width: 14 * scale, height: 16 * scale))
        tail.anchorPoint = CGPoint(x: 13.0 / 14.0, y: 0.5)
        tail.position = CGPoint(x: -bodyLen * 0.40, y: 0)
        root.addChild(tail)

        root.position = CGPoint(x: x, y: y)
        root.xScale = dir
        root.zPosition = 4.6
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
    private let bubbleTex: SKTexture
    private let causticLayer = SKNode()
    private var caustics: [SKSpriteNode] = []
    private var lastLayoutWidth: CGFloat = 0

    var currentHeight: CGFloat = 10.0    // 平时保持 10pt 清澈浅水洼；涨水时升到 180~260pt
    var previewFloodActive = false       // 用户点「体验涨水」时保持涨水预览
    private var bubbleAcc: CGFloat = 0

    init(size: CGSize) {
        let backCol = NSColor(calibratedRed: 0.16, green: 0.46, blue: 0.72, alpha: 0.26)
        let frontCol = NSColor(calibratedRed: 0.24, green: 0.58, blue: 0.84, alpha: 0.30)
        let crestCol = CGColor(red: 0.82, green: 0.96, blue: 1.00, alpha: 0.68)

        backWaveTex = makeSeamlessWaveTexture(tileWidth: Self.tileW, stripHeight: Self.waveStripH,
                                              amplitude: Self.waveAmp, fillColor: backCol.cgColor, crestColor: nil)
        frontWaveTex = makeSeamlessWaveTexture(tileWidth: Self.tileW, stripHeight: Self.waveStripH,
                                               amplitude: Self.waveAmp, fillColor: frontCol.cgColor, crestColor: crestCol)
        causticTex = makeCausticTexture()
        bubbleTex = makeRainBubbleTexture()

        backFill = SKSpriteNode(color: backCol, size: CGSize(width: size.width, height: 0))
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
        let amp: CGFloat = currentHeight > 24 ? 5.2 : 1.6
        return currentHeight + sin(x * 0.012 + t * 2.1) * amp + cos(x * 0.024 - t * 1.4) * (amp * 0.45)
    }

    func step(dt: CGFloat, time t: CGFloat, size: CGSize, idleSeconds: Double, hasFullscreen: Bool) {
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
        let maxFloodH = min(260, size.height * 0.25)
        let targetH: CGFloat = wantsFlood ? maxFloodH : basePuddle

        // 涨水缓慢浪漫（约 12 秒涨满），退潮利落爽快（触碰鼠标键盘 1.2 秒内退回浅水洼！）
        if targetH > currentHeight {
            let riseRate: CGFloat = previewFloodActive ? 68.0 : (16.0 + Cfg.intensityFraction * 18.0)
            currentHeight = min(targetH, currentHeight + riseRate * dt)
        } else if targetH < currentHeight {
            let drainRate: CGFloat = max(140.0, (currentHeight - targetH) * 2.8)
            currentHeight = max(targetH, currentHeight - drainRate * dt)
        }

        if currentHeight < 1.0 {
            backFill.isHidden = true
            frontFill.isHidden = true
            backWaveRow.isHidden = true
            frontWaveRow.isHidden = true
            causticLayer.isHidden = true
            return
        }

        backWaveRow.isHidden = false
        frontWaveRow.isHidden = false

        let waveScaleY: CGFloat = currentHeight > 24 ? 0.95 : 0.42
        let effectiveStripH = Self.waveStripH * waveScaleY
        let backOffset = (t * 36).truncatingRemainder(dividingBy: Self.tileW)
        let frontOffset = (t * 58).truncatingRemainder(dividingBy: Self.tileW)

        let backBaseY = floor(max(0, currentHeight + 2.0 - effectiveStripH * 0.68))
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
        causticLayer.isHidden = deepFrac < 0.02
        if !causticLayer.isHidden {
            for (idx, c) in caustics.enumerated() {
                let phase = CGFloat(idx) * 1.35
                c.position.y = currentHeight * (0.32 + 0.22 * sin(t * 0.9 + phase))
                c.xScale = 0.85 + 0.25 * sin(t * 1.3 + phase)
                c.alpha = deepFrac * (0.55 + 0.45 * sin(t * 1.7 + phase))
            }
        }

        // 涨水或退潮时冒出清脆小气泡
        if currentHeight > 26 {
            bubbleAcc += dt
            let interval: CGFloat = (targetH < currentHeight) ? 0.08 : 0.28
            if bubbleAcc >= interval {
                bubbleAcc = 0
                let bx = rnd(24, size.width - 24)
                let d = rnd(3.8, 7.2)
                let bubble = SKSpriteNode(texture: bubbleTex, size: CGSize(width: d, height: d))
                bubble.position = CGPoint(x: bx, y: rnd(4, max(8, currentHeight * 0.35)))
                bubble.zPosition = 4.7
                root.addChild(bubble)
                let riseH = max(14, currentHeight - bubble.position.y)
                let dur = TimeInterval(riseH / rnd(52, 85))
                bubble.run(.sequence([
                    .group([.moveBy(x: rnd(-12, 12), y: riseH, duration: dur),
                            .sequence([.wait(forDuration: dur * 0.75), .fadeOut(withDuration: dur * 0.25)])]),
                    .removeFromParent(),
                ]))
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
        let isR = Cfg.ambientTheme.isRain && !hasFullscreenApp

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

        // 雨声合成器仅在雨日世界生效
        RainAudioEngine.shared.sync(enabled: Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled && !isPaused,
                                    volume: Cfg.rainAudioVolume,
                                    intensity: Float(Cfg.intensityFraction))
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

    // MARK: - 雨日核心物理：弹跳水珠 + 窗侧流淌水线 + 撑伞伙伴 + 涨水与小鱼 + 闪电远雷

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
        for f in rainFishes { f.root.removeFromParent() }
        rainFishes.removeAll()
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

    // MARK: - 撑伞小伙伴生成与交互

    func syncUmbrellaWalkersCount() {
        let target = (Cfg.ambientTheme.isRain && Cfg.rainUmbrellaEnabled && !hasFullscreenApp) ? Cfg.rainUmbrellaCount : 0
        while umbrellaWalkers.count > target {
            let u = umbrellaWalkers.removeLast()
            if draggedUmbrella === u { draggedUmbrella = nil }
            u.root.removeFromParent()
        }
        while umbrellaWalkers.count < target {
            spawnUmbrellaWalker()
        }
    }

    func spawnUmbrellaWalker(fromTop: Bool = true) {
        let style = umbrellaWalkers.count % UmbrellaWalker.styleCount
        let sx = rnd(80, max(160, size.width - 80))
        let sy = fromTop ? (size.height + rnd(20, 90)) : rnd(size.height * 0.45, size.height * 0.85)
        let u = UmbrellaWalker(style: style, x: sx, y: sy)
        u.gliding = true
        u.vy = -rnd(42, 62)
        rainWorldRoot.addChild(u.root)
        umbrellaWalkers.append(u)
    }

    func umbrellaAt(_ m: CGPoint) -> UmbrellaWalker? {
        guard Cfg.ambientTheme.isRain && Cfg.rainUmbrellaEnabled else { return nil }
        for u in umbrellaWalkers.reversed() {
            if abs(m.x - u.x) < 30 && m.y >= u.y - 6 && m.y <= u.y + 64 {
                return u
            }
        }
        return nil
    }

    func triggerUmbrellaReaction(_ u: UmbrellaWalker) {
        u.spinBoost = 0.72
        u.vy = 168
        u.gliding = true
        u.windowPile = nil
        u.onDock = false
        u.hopY = 0
        u.hopVy = 0
        u.squash = 0.20
        u.squashVel = 0.8
        u.behavior = .walk
        spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 62), symbols: ["✨", "🎵", "💧", "🌸"])
        for _ in 0..<8 {
            spawnBounceDrop(at: CGPoint(x: u.x + rnd(-18, 18), y: u.y + 52),
                            vel: CGVector(dx: rnd(-95, 95), dy: rnd(75, 165)))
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

    func triggerLightning(manual: Bool = false) {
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            RainAudioEngine.shared.triggerThunder(allowStandalone: manual)
        }
    }

    // MARK: - 专注退避 + 雨日每帧更新总入口

    func stepWorldLayers(_ dt: CGFloat) {
        stepFocusFade(dt)
        guard Cfg.ambientTheme.isRain else { return }

        let waterLevel = rainFlood?.currentHeight ?? 10.0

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
        rainFlood?.step(dt: dt, time: t, size: size, idleSeconds: cachedRainIdleSeconds, hasFullscreen: hasFullscreenApp)

        // 2. 水底小鱼（涨水足够深时游出来，退潮时温柔离场；鼠标靠近会欢快加速游开！）
        let wantFish = (!hasFullscreenApp && waterLevel > 52) ? 4 : 0
        while rainFishes.count < wantFish {
            let dir: CGFloat = Bool.random() ? 1 : -1
            let fx = dir > 0 ? -30 : (size.width + 30)
            let fy = rnd(18, max(28, waterLevel - 24))
            let fish = RainFish(x: fx, y: fy, dir: dir)
            rainWorldRoot.addChild(fish.root)
            rainFishes.append(fish)
        }
        if !rainFishes.isEmpty {
            let mouse = NSEvent.mouseLocation
            for i in rainFishes.indices.reversed() {
                let f = rainFishes[i]
                if f.boostTimer > 0 { f.boostTimer = max(0, f.boostTimer - dt) }
                let md = hypot(mouse.x - f.x, mouse.y - f.y)
                if md < 72 && f.boostTimer <= 0.05 {
                    f.boostTimer = 0.85
                    f.dir = (f.x >= mouse.x) ? 1 : -1
                }
                let spd = f.speed * (f.boostTimer > 0 ? 2.4 : 1.0)
                f.x += f.dir * spd * dt
                let maxY = max(14, waterLevel - 18)
                f.y = min(maxY, max(12, f.y + sin(t * 2.2 + f.phase) * 14 * dt))
                f.root.position = CGPoint(x: f.x, y: f.y)
                f.root.xScale = f.dir
                f.tail.zRotation = sin(t * (f.boostTimer > 0 ? 18 : 8.5) + f.phase) * 0.36
                if wantFish == 0 && waterLevel < 26 {
                    f.root.alpha -= dt * 2.5
                    if f.root.alpha <= 0.02 { f.root.removeFromParent(); rainFishes.remove(at: i) }
                } else if f.x < -60 || f.x > size.width + 60 {
                    f.dir = -f.dir
                    f.x = max(-55, min(size.width + 55, f.x))
                }
            }
        }

        // 2.5 对象池涟漪步进（零 SKAction 与节点新建开销）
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

        // 5. 撑伞小伙伴漫步 / 滑翔 / 互动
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

    private func stepUmbrellaWalkers(_ dt: CGFloat, waterLevel: CGFloat) {
        guard Cfg.rainUmbrellaEnabled && !hasFullscreenApp else { return }
        let mouse = NSEvent.mouseLocation

        for u in umbrellaWalkers {
            u.tailNode?.zRotation = sin(t * (u.gliding ? 11.0 : 8.0) + u.stepPhase) * 0.28
            if u.greetCooldown > 0 { u.greetCooldown = max(0, u.greetCooldown - dt) }
            if u.mouseReactCooldown > 0 { u.mouseReactCooldown = max(0, u.mouseReactCooldown - dt) }

            // 阻尼弹簧压扁/拉伸形变回弹（赋予吉卜力手绘角色弹性生命感）
            let springAccel = -165.0 * u.squash - 14.5 * u.squashVel
            u.squashVel += springAccel * dt
            u.squash = max(-0.28, min(0.28, u.squash + u.squashVel * dt))

            // 丝滑转向插值（避免 1 帧生硬左右镜像闪烁）
            let targetFacing = u.dir >= 0 ? CGFloat(1.0) : CGFloat(-1.0)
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
                u.x = umbrellaDragTarget.x + umbrellaDragOffset.x
                u.y = umbrellaDragTarget.y + umbrellaDragOffset.y
                u.hopY = 0; u.hopVy = 0
                u.root.position = CGPoint(x: u.x, y: u.y)
                let swing = max(-0.38, min(0.38, -umbrellaDragVel.dx * 0.0011)) + sin(t * 13.5 + u.stepPhase) * 0.06
                u.umbrella.zRotation = swing
                u.body.position.y = 0
                u.body.xScale = safeFacing * 0.94
                u.body.yScale = 1.06
                u.shadowNode?.alpha = 0
                continue
            }

            if u.gliding {
                // 撑伞优雅飘降：随微风左右摆荡，伞面微微鼓风拉伸
                u.vy = max(-66, u.vy - 235 * dt)
                let swayFreq: CGFloat = (u.gait == .scurry) ? 3.6 : 2.7
                let swayX = sin(t * swayFreq + u.stepPhase) * 28 + Cfg.windBias * 58
                u.vx *= max(0, 1 - 2.1 * dt)
                let prevY = u.y
                u.x += (u.vx + swayX) * dt
                u.y += u.vy * dt
                u.hopY = 0; u.hopVy = 0
                let glideTilt = sin(t * swayFreq + u.stepPhase) * 0.16 + Cfg.windBias * 0.11
                u.umbrella.zRotation = glideTilt
                u.body.position.y = 0
                u.body.xScale = safeFacing * (0.97 - u.squash * 0.45)
                u.body.yScale = 1.03 + u.squash * 0.55 + sin(t * 4.5 + u.stepPhase) * 0.02
                u.legL?.zRotation = 0.14 + sin(t * 9 + u.stepPhase) * 0.10
                u.legR?.zRotation = -0.14 - sin(t * 9 + u.stepPhase) * 0.10
                u.shadowNode?.alpha = 0

                if u.x < 24 { u.x = 24; u.vx = abs(u.vx); u.dir = 1 }
                else if u.x > size.width - 24 { u.x = size.width - 24; u.vx = -abs(u.vx); u.dir = -1 }

                // 检测降落表面：Dock -> 应用窗口顶边 -> 水面/地面
                if u.vy < 0 {
                    var landed = false
                    var landedOnWater = false
                    if let d = dockPile, u.x >= d.minX + 12 && u.x <= d.minX + d.width - 12,
                       prevY >= d.topY - 2 && u.y <= d.topY + 2 {
                        u.y = d.topY; u.gliding = false; u.onDock = true; u.windowPile = nil
                        landed = true
                    }
                    if !landed {
                        for item in order {
                            guard let p = piles[item.id], p.width > 90,
                                  u.x >= p.minX + 14 && u.x <= p.minX + p.width - 14,
                                  let c = p.col(at: u.x), !p.occ[c],
                                  prevY >= p.topY - 2 && u.y <= p.topY + 4 else { continue }
                            u.y = p.topY; u.gliding = false; u.windowPile = p; u.onDock = false
                            landed = true
                            break
                        }
                    }
                    let floorY = max(2, waterLevel - 2)
                    if !landed && u.y <= floorY {
                        u.y = floorY; u.gliding = false; u.windowPile = nil; u.onDock = false
                        landed = true
                        landedOnWater = true
                    }
                    if landed {
                        // 软着陆压缩回弹 + 溅起水花！
                        u.squash = -0.22
                        u.squashVel = -0.5
                        u.behavior = .walk
                        u.behaviorCooldown = rnd(1.5, 3.8)
                        spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
                        let dropCount = landedOnWater ? 4 : 2
                        for _ in 0..<dropCount {
                            spawnBounceDrop(at: CGPoint(x: u.x + rnd(-10, 10), y: u.y + 4),
                                            vel: CGVector(dx: rnd(-55, 55), dy: rnd(45, 95)))
                        }
                    }
                }
            } else {
                // 地面 / 窗口顶 / Dock：根据各自角色性格演绎鲜活的散步、蹦跳、转伞、好奇互动！
                let onWaterSurface = (!u.onDock && u.windowPile == nil)

                // 物理更新原地跳 / 兔跳的垂直弧线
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
                            spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
                            for _ in 0..<(onWaterSurface ? 3 : 2) {
                                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-9, 9), y: u.y + 3),
                                                vel: CGVector(dx: rnd(-48, 48), dy: rnd(38, 86)))
                            }
                        }
                    }
                }

                // 鼠标好奇反应：光标温柔靠近时转头看你 + 开心小蹦 / 冒个小表情
                let distMouse = hypot(mouse.x - u.x, mouse.y - (u.y + 28))
                if distMouse < 78 && u.mouseReactCooldown <= 0 && u.hopY <= 1 {
                    u.mouseReactCooldown = rnd(5.5, 9.5)
                    let lookDir: CGFloat = mouse.x >= u.x ? 1 : -1
                    u.dir = lookDir
                    if u.gait == .twirler {
                        u.behavior = .happyTwirl(remaining: 0.62, duration: 0.62)
                    } else {
                        u.hopVy = rnd(115, 145)
                        u.squash = 0.16
                        u.behavior = .idleLook(remaining: rnd(0.9, 1.5), peekDir: lookDir)
                    }
                    spawnBuddyEmote(at: CGPoint(x: u.x, y: u.y + 62), symbols: ["✨", "🎵", "💧"])
                }

                var gaitBounce: CGFloat = 0
                var gaitTilt: CGFloat = Cfg.windBias * 0.06
                var gaitSx: CGFloat = 1.0
                var gaitSy: CGFloat = 1.0

                switch u.behavior {
                case .walk:
                    u.behaviorCooldown -= dt
                    let freq: CGFloat
                    switch u.gait {
                    case .skip:     freq = 9.2
                    case .waddle:   freq = 5.6
                    case .scurry:   freq = 13.5
                    case .jaunt:    freq = 7.8
                    case .prance:   freq = 8.8
                    case .twirler:  freq = 7.4
                    case .bunnyHop: freq = 6.2
                    case .frogHop:  freq = 6.6
                    }
                    let prevPhase = u.stepPhase
                    u.stepPhase += dt * freq
                    let s = sin(u.stepPhase)
                    let absS = abs(s)

                    switch u.gait {
                    case .skip:
                        // 波妞式元气轻快双节拍小跳步
                        let speedMod = 0.80 + 0.42 * absS
                        u.x += u.dir * u.walkSpeed * speedMod * dt
                        gaitBounce = pow(absS, 0.75) * 6.2
                        gaitTilt = s * 0.09 - 0.055 + Cfg.windBias * 0.05 * u.dir
                        gaitSy = 0.94 + absS * 0.10
                        gaitSx = 1.04 - absS * 0.06
                    case .waddle:
                        // 龙猫式憨态左右大摇摆，每步敦实微弹
                        u.x += u.dir * u.walkSpeed * (0.85 + 0.25 * absS) * dt
                        gaitBounce = absS * 2.4
                        gaitTilt = s * 0.125 + Cfg.windBias * 0.04 * u.dir
                        gaitSy = 0.96 + absS * 0.06
                        gaitSx = 1.04 - absS * 0.04
                    case .scurry:
                        // 煤炭球式果冻高频碎步，像毛球弹弹地往前溜
                        u.x += u.dir * u.walkSpeed * dt
                        gaitBounce = absS * 4.4
                        gaitTilt = s * 0.11 - 0.06 + Cfg.windBias * 0.05 * u.dir
                        gaitSy = 0.91 + absS * 0.15
                        gaitSx = 1.09 - absS * 0.11
                    case .bunnyHop, .frogHop:
                        // 真正的蓄力小跳步（落地压扁 → 腾空前跃 → 落地溅水）
                        let cycle = u.stepPhase.truncatingRemainder(dividingBy: .pi * 2)
                        let prevCycle = prevPhase.truncatingRemainder(dividingBy: .pi * 2)
                        if prevCycle > cycle && u.hopY <= 0.5 {
                            // 每个周期起跳一次！
                            u.hopVy = (u.gait == .bunnyHop) ? rnd(122, 148) : rnd(108, 134)
                            u.squash = 0.18
                        }
                        let airMove: CGFloat = (u.hopY > 1.0) ? 1.55 : 0.22
                        u.x += u.dir * u.walkSpeed * airMove * dt
                        if u.hopY <= 1.0 {
                            // 起跳前的呆萌蓄力微蹲
                            gaitSy = 0.90
                            gaitSx = 1.09
                            gaitTilt = (u.gait == .frogHop ? s * 0.08 : -0.04)
                        } else {
                            gaitTilt = (u.hopVy > 0 ? -0.10 : 0.07) + (u.gait == .frogHop ? sin(t * 10) * 0.06 : 0)
                            gaitSy = 1.07
                            gaitSx = 0.94
                        }
                    case .prance:
                        // 黑猫式优雅猫步：流畅伸展 + 轻盈微弹
                        u.x += u.dir * u.walkSpeed * (0.90 + 0.25 * absS) * dt
                        gaitBounce = absS * 4.2
                        gaitTilt = s * 0.075 - 0.045 + Cfg.windBias * 0.05 * u.dir
                        gaitSy = 0.96 + absS * 0.08
                        gaitSx = 1.03 - absS * 0.04
                    case .twirler:
                        // 粉雨衣女孩：轻盈摇曳步伐
                        u.x += u.dir * u.walkSpeed * dt
                        gaitBounce = absS * 3.8
                        gaitTilt = s * 0.105 + Cfg.windBias * 0.05 * u.dir
                        gaitSy = 0.96 + absS * 0.07
                        gaitSx = 1.03 - absS * 0.04
                    case .jaunt:
                        // 鹅黄雨衣小男孩：稳健活泼踏步
                        u.x += u.dir * u.walkSpeed * dt
                        gaitBounce = absS * 3.6
                        gaitTilt = s * 0.08 - 0.03 + Cfg.windBias * 0.05 * u.dir
                        gaitSy = 0.96 + absS * 0.07
                        gaitSx = 1.03 - absS * 0.04
                    }

                    u.legL?.zRotation = s * 0.45
                    u.legR?.zRotation = -s * 0.45

                    // 在底部浅水洼散步时，每走几步自动踏出小水花涟漪
                    if onWaterSurface && u.hopY <= 1.0 {
                        u.stepSplashAcc += dt
                        let interval: CGFloat = (u.gait == .waddle) ? 0.95 : 0.65
                        if u.stepSplashAcc >= interval {
                            u.stepSplashAcc = 0
                            spawnRainRipple(at: CGPoint(x: u.x, y: u.y + 2))
                        }
                    }

                    // 自主触发丰富的小动作，让每个伙伴都像有灵魂的小精灵
                    if u.behaviorCooldown <= 0 && u.hopY <= 1.0 {
                        let roll = CGFloat.random(in: 0...1)
                        if roll < 0.30 {
                            // 停下来好奇张望（可能会悄悄回头看一眼再继续）
                            let dur = rnd(1.0, 2.2)
                            let peek: CGFloat = Bool.random() ? -u.dir : u.dir
                            u.behavior = .idleLook(remaining: dur, peekDir: peek)
                        } else if roll < 0.56 {
                            // 蓄力原地兴奋踩水跳跃！
                            u.behavior = .crouchHop(elapsed: 0, crouchDur: 0.14, launched: false)
                        } else if roll < 0.78 || (u.gait == .twirler && roll < 0.90) {
                            // 开心转伞甩水珠！
                            let dur = rnd(0.55, 0.78)
                            u.behavior = .happyTwirl(remaining: dur, duration: dur)
                            for _ in 0..<5 {
                                spawnBounceDrop(at: CGPoint(x: u.x + rnd(-16, 16), y: u.y + 48),
                                                vel: CGVector(dx: rnd(-75, 75), dy: rnd(35, 90)))
                            }
                        } else if roll < 0.90 {
                            // 欢快小冲刺一段！
                            u.behavior = .dashBurst(remaining: rnd(0.8, 1.5))
                            u.squash = 0.14
                        } else {
                            // 优雅转身小跳
                            u.dir = -u.dir
                            u.hopVy = 75
                            u.behaviorCooldown = rnd(2.2, 4.5)
                        }
                    }

                case .idleLook(let rem, let peekDir):
                    let nextRem = rem - dt
                    let breath = sin(t * 3.0 + u.stepPhase)
                    gaitSy = 1.0 + breath * 0.032
                    gaitSx = 1.0 - breath * 0.022
                    // 停下来歪头左右看雨景
                    gaitTilt = sin(t * 2.4 + u.stepPhase) * 0.095 + Cfg.windBias * 0.05
                    if rem < 0.65 && rem > 0.25 {
                        u.dir = peekDir
                    }
                    if nextRem <= 0 {
                        if CGFloat.random(in: 0...1) < 0.45 { u.dir = -u.dir }
                        u.behavior = .walk
                        u.behaviorCooldown = rnd(2.2, 4.8)
                    } else {
                        u.behavior = .idleLook(remaining: nextRem, peekDir: peekDir)
                    }

                case .crouchHop(let elapsed, let crouchDur, let launched):
                    let nextElapsed = elapsed + dt
                    if !launched {
                        // 蓄力下蹲压扁
                        let p = min(1.0, nextElapsed / crouchDur)
                        gaitSy = 1.0 - 0.18 * p
                        gaitSx = 1.0 + 0.16 * p
                        gaitTilt = 0.06 * p
                        if nextElapsed >= crouchDur {
                            u.hopVy = rnd(140, 178)
                            u.squash = 0.20
                            u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: true)
                            if onWaterSurface {
                                for _ in 0..<4 {
                                    spawnBounceDrop(at: CGPoint(x: u.x + rnd(-12, 12), y: u.y + 4),
                                                    vel: CGVector(dx: rnd(-65, 65), dy: rnd(55, 110)))
                                }
                            }
                        } else {
                            u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: false)
                        }
                    } else {
                        // 腾空欢快微前跃 + 轻微旋转摆动
                        u.x += u.dir * u.walkSpeed * 0.65 * dt
                        gaitTilt = sin(nextElapsed * 14) * 0.12
                        gaitSy = 1.06
                        gaitSx = 0.95
                        if u.hopY <= 0.5 && u.hopVy <= 0 {
                            u.behavior = .walk
                            u.behaviorCooldown = rnd(2.4, 5.0)
                        } else {
                            u.behavior = .crouchHop(elapsed: nextElapsed, crouchDur: crouchDur, launched: true)
                        }
                    }

                case .happyTwirl(let rem, let duration):
                    let nextRem = rem - dt
                    let p = 1.0 - max(0, nextRem / max(0.01, duration))
                    u.umbrella.xScale = cos(p * .pi * 2.0)
                    gaitBounce = sin(p * .pi) * 9.0
                    gaitTilt = sin(p * .pi * 2.0) * 0.11
                    gaitSy = 1.0 + sin(p * .pi) * 0.09
                    gaitSx = 1.0 - sin(p * .pi) * 0.05
                    if nextRem <= 0 {
                        u.umbrella.xScale = 1.0
                        u.squash = -0.12
                        u.behavior = .walk
                        u.behaviorCooldown = rnd(2.6, 5.4)
                    } else {
                        u.behavior = .happyTwirl(remaining: nextRem, duration: duration)
                    }

                case .dashBurst(let rem):
                    let nextRem = rem - dt
                    u.stepPhase += dt * 13.5
                    let absS = abs(sin(u.stepPhase))
                    u.x += u.dir * u.walkSpeed * 1.85 * dt
                    gaitBounce = absS * 5.6
                    gaitTilt = -0.11 + sin(u.stepPhase) * 0.08
                    gaitSy = 0.93 + absS * 0.12
                    gaitSx = 1.07 - absS * 0.08
                    if onWaterSurface && CGFloat.random(in: 0...1) < dt * 7.0 {
                        spawnBounceDrop(at: CGPoint(x: u.x - u.dir * 8, y: u.y + 3),
                                        vel: CGVector(dx: -u.dir * rnd(35, 70), dy: rnd(38, 76)))
                    }
                    if nextRem <= 0 {
                        u.behavior = .walk
                        u.behaviorCooldown = rnd(2.0, 4.2)
                    } else {
                        u.behavior = .dashBurst(remaining: nextRem)
                    }
                }

                // 组合最终弹性形变与阴影缩放
                let totalY = u.hopY + gaitBounce
                u.body.position.y = totalY
                u.umbrella.zRotation = gaitTilt
                let sx = gaitSx * (1.0 - u.squash * 0.65)
                let sy = gaitSy * (1.0 + u.squash * 0.75)
                u.body.xScale = safeFacing * sx
                u.body.yScale = sy

                if let sh = u.shadowNode {
                    let airFactor = max(0.35, 1.0 - totalY / 38.0)
                    sh.xScale = airFactor * sx
                    sh.yScale = airFactor
                    sh.alpha = onWaterSurface ? 0.50 * airFactor : 0.78 * airFactor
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
                    if let d = dockPile {
                        if u.x < d.minX + 8 || u.x > d.minX + d.width - 8 {
                            u.onDock = false; u.gliding = true; u.vx = u.dir * 40; u.vy = 36; u.squash = 0.16; u.hopY = 0; u.hopVy = 0
                        } else {
                            u.y = d.topY
                            u.root.isHidden = false
                        }
                    } else {
                        u.onDock = false; u.gliding = true; u.vy = -20; u.hopY = 0; u.hopVy = 0
                    }
                } else {
                    u.root.isHidden = false
                    u.y = max(2, (rainFlood?.surfaceY(at: u.x, time: t) ?? 8) - 2)
                    if u.x < 28 { u.x = 28; u.dir = 1 }
                    else if u.x > size.width - 28 { u.x = size.width - 28; u.dir = -1 }
                }
            }

            u.root.position = CGPoint(x: u.x, y: u.y)
        }

        // 伙伴擦肩打招呼：两位吉卜力小伙伴在同平面相遇时会同时开心小跳并冒出爱心/音符！
        let n = umbrellaWalkers.count
        if n >= 2 {
            for i in 0..<(n - 1) {
                let a = umbrellaWalkers[i]
                guard !a.gliding, !a.dragging, !a.root.isHidden, a.greetCooldown <= 0 else { continue }
                for j in (i + 1)..<n {
                    let b = umbrellaWalkers[j]
                    guard !b.gliding, !b.dragging, !b.root.isHidden, b.greetCooldown <= 0 else { continue }
                    if abs(a.x - b.x) < 46 && abs(a.y - b.y) < 16 {
                        a.greetCooldown = rnd(7.0, 12.0)
                        b.greetCooldown = rnd(7.0, 12.0)
                        a.hopVy = max(a.hopVy, rnd(95, 125))
                        b.hopVy = max(b.hopVy, rnd(95, 125))
                        a.squash = 0.16
                        b.squash = 0.16
                        spawnBuddyEmote(at: CGPoint(x: (a.x + b.x) * 0.5, y: max(a.y, b.y) + 64),
                                        symbols: ["✨", "💛", "🎵", "🌸"])
                        break
                    }
                }
            }
        }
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
