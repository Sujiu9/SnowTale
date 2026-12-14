import AppKit
import SpriteKit

@MainActor final class UmbrellaWalker: CompanionInstance {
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
    static func roster(forPack pack: Int) -> [Int] {
        RainSpecies.roster(pack).map(\.rawValue)
    }

    /// 四足伙伴只加载跑、跳两张图。迈步使用脚部网格，避免切换时脸和雨衣抖动。
    private static func bundledPoses(for species: RainSpecies) -> [Pose: SKTexture]? {
        let key = species.rawValue
        if let hit = poseCache[key] { return hit }
        let keys: [Pose] = species.isQuadruped ? [.walkA, .jump] : Pose.allCases
        var list: [Pose: SKTexture] = [:]
        for pose in keys {
            let name = species.artworkPrefix + String(pose.rawValue)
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

    enum Behavior {
        case walk
        case waveAtYou(remaining: CGFloat, duration: CGFloat)
        case idleLook(remaining: CGFloat, peekDir: CGFloat)
        case crouchHop(elapsed: CGFloat, crouchDur: CGFloat, launched: Bool)
        case happyTwirl(remaining: CGFloat, duration: CGFloat)
        case dashBurst(remaining: CGFloat)
        case chaseBuddy(targetID: UUID, remaining: CGFloat)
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

    let kind: RainSpecies
    var style: Int { kind.rawValue }
    let usesArtworkSprite: Bool
    let poses: [Pose: SKTexture]?
    let isQuadruped: Bool
    let carriesUmbrella: Bool
    let artSprite: SKSpriteNode?
    let reflectionSprite: SKSpriteNode?
    let depthScale: CGFloat      // 0.95..1.08 细微前后景深缩放与层级排序
    var currentPose: Pose = .walkA
    let shadowNode: SKSpriteNode?
    let umbrella = SKNode()
    let tailNode: SKSpriteNode?
    let legL: SKSpriteNode?
    let legR: SKSpriteNode?
    var facingScale: CGFloat     // 平滑转向缩放（避免 1 帧硬翻转）
    var walkSpeed: CGFloat
    var gliding: Bool {
        get { airborne }
        set { airborne = newValue }
    }
    var dockStay: CGFloat = 0
    var dockCooldown: CGFloat = 0
    var stepPhase: CGFloat = 0
    var pauseTimer: CGFloat = 0
    var spinBoost: CGFloat = 0
    var behavior: Behavior = .walk
    var onWaterSurface: Bool { Cfg.ambientTheme.isRain && !onDock && windowPile == nil }
    var isFrontWave: Bool {
        if case .waveAtYou = behavior { return !isQuadruped }
        return false
    }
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
    let customGaitOverride: RainSpecies.Gait?
    var gait: RainSpecies.Gait { customGaitOverride ?? kind.gait }
    var auroraAccessory: SKSpriteNode?

    func applyThemeAccessory(_ theme: AmbientTheme) {
        if theme.isAurora {
            if auroraAccessory == nil {
                let charm = CompanionAccessories.makeAuroraCharm()
                umbrella.addChild(charm)
                auroraAccessory = charm
            }
            auroraAccessory?.isHidden = false
        } else {
            auroraAccessory?.isHidden = true
        }
    }

    func stopChasing() {
        behavior = .walk
        behaviorCooldown = rnd(2, 4)
    }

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

    convenience init(style: Int, x: CGFloat, y: CGFloat) {
        let species = RainSpecies(rawValue: style) ?? .minuet
        self.init(species: .rain(species), kind: species,
                  isQuadruped: species.isQuadruped, carriesUmbrella: species.carriesUmbrella,
                  gait: species.gait, customPoses: nil, x: x, y: y)
    }

    convenience init(custom: CustomCompanionDescriptor, x: CGFloat, y: CGFloat) {
        self.init(species: .custom(custom.id), kind: .minuet,
                  isQuadruped: custom.isQuadruped, carriesUmbrella: custom.carriesUmbrella,
                  gait: custom.gait, customPoses: custom.poses, x: x, y: y)
    }

    private init(species companionSpecies: CompanionSpecies, kind: RainSpecies,
                 isQuadruped: Bool, carriesUmbrella: Bool, gait: RainSpecies.Gait,
                 customPoses: [Pose: SKTexture]?, x: CGFloat, y: CGFloat) {
        let root = SKNode(), body = SKNode()
        let direction: CGFloat = Bool.random() ? 1 : -1
        self.kind = kind
        self.isQuadruped = isQuadruped
        self.carriesUmbrella = carriesUmbrella
        self.customGaitOverride = (customPoses != nil) ? gait : nil
        self.depthScale = rnd(0.95, 1.07)
        self.facingScale = direction
        switch gait {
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

        if let poseTexs = customPoses ?? Self.bundledPoses(for: kind), let initial = poseTexs[.walkA] {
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
            let tex = Self.textures(for: kind.rawValue)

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
        root.zPosition = 7.0 + (depthScale - 0.95) * 4.0
        super.init(species: companionSpecies, root: root, body: body, x: x, y: y, dir: direction)
        gliding = true
        applyThemeAccessory(Cfg.ambientTheme)
    }
}

/// 底部活水水洼与空闲涨水渲染层（预烘焙无缝滚动波浪纹理 + 水下焦散光纹 + 气泡，零每帧路径重建）
