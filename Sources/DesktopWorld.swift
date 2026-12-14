import Cocoa
import SpriteKit

// MARK: - Scene

final class DesktopWorld: SKScene {
    private(set) var activeWeather: (any WeatherLayer)?
    weak var backdropRoot: SKNode?
    var auroraLayer: AuroraWeather? { activeWeather as? AuroraWeather }

    func shower() {
        auroraLayer?.triggerShower(in: self)
    }

    enum CleanupSurface {
        case ground
        case dock
        case window(Int)
    }

    struct ActiveSweeper {
        var node: SKNode
        var pushWave: SKShapeNode
        var frostedNode: SKNode? = nil
        var frostedWave: SKShapeNode? = nil
        let surface: CleanupSurface
        var prevFrontX: CGFloat
        let frontOffset: CGFloat
        var baseSpeed: CGFloat
        var speed: CGFloat
        let endX: CGFloat
        var waveMass: CGFloat = 0
    }

    final class GarlandBulb {
        let pivot: SKNode
        let sprite: SKSpriteNode
        let core: SKShapeNode
        let baseColor: NSColor
        let phase: CGFloat
        var lastTouchT: CGFloat = -10
        var touchBoost: CGFloat = 0
        init(pivot: SKNode, sprite: SKSpriteNode, core: SKShapeNode, baseColor: NSColor, phase: CGFloat) {
            self.pivot = pivot; self.sprite = sprite; self.core = core; self.baseColor = baseColor; self.phase = phase
        }
    }
    var lastGarlandMouse = CGPoint.zero

    var flakes: [Flake] = []
    var pool: [Flake] = []
    var piles: [Int: Pile] = [:]                 // window number -> snow on top of it
    var lastRect: [Int: CGRect] = [:]
    var order: [(id: Int, rect: CGRect)] = []    // windows participating in snow/rain piles
    var visibleWindows: [(id: Int, rect: CGRect)] = [] // all visible non-fullscreen windows (garlands, occlusion)
    var frontOccluders: [(rawIdx: Int, rect: CGRect)] = []
    var orderRawIdx: [Int: Int] = [:]
    var runningAppCache: [Int32: NSRunningApplication] = [:]
    var ground: Pile?
    var tex: SKTexture?
    var sparkleTex: SKTexture?
    var activeGlints = 0
    let nightSky = SKSpriteNode()
    var bulbTex: SKTexture?
    var lastT: TimeInterval = 0
    var pollAcc: CGFloat = 0
    var t: CGFloat = 0
    let myPID = getpid()
    let world = SKNode()
    let garlandRoot = SKNode()
    var garlandBulbs: [GarlandBulb] = []
    var windowGarlands: [Int: (node: SKNode, width: CGFloat, bulbs: [GarlandBulb])] = [:]
    let dockTracker = DockTracker()
    var dockPile: Pile?
    var dockRect: CGRect?
    var dockGlassRect: CGRect?
    var dockIsEstimated = false
    var dockAcc: CGFloat = 1
    var lastDockStatus = ""
    var lastDockHoverShakeT: CGFloat = -10
    var wasMouseInDock = false
    var lastDockHoverMouse = CGPoint.zero
    var balls: [Snowball] = []
    weak var activeBall: Snowball?
    var lastMouse = NSEvent.mouseLocation
    var ballTex: SKTexture?
    var dragBall: Snowball?
    var dragTarget = CGPoint.zero
    var dragOffset = CGPoint.zero
    var dragVel = CGVector.zero
    var speckTex: SKTexture?
    var cleanupActive = false
    var cleanupCheckAcc: CGFloat = 0
    var cleanupGraceUntil: CGFloat = 0
    var sweepers: [ActiveSweeper] = []
    var groundOutsideDockCrop: SKCropNode?
    var groundInsideDockCrop: SKCropNode?
    var spaceGraceUntil: CGFloat = 0
    var lastSweepT: CGFloat = 0
    var lastReindeerT: CGFloat = 0
    final class DroppedGift {
        let node: SKNode
        var vel: CGVector
        var rotVel: CGFloat
        var resting = false
        var restAge: CGFloat = 0
        var bounced = false
        var fadeStarted = false
        var claimed = false
        weak var restingPile: Pile?
        let waveID: Int
        let halfH: CGFloat
        init(node: SKNode, vel: CGVector, rotVel: CGFloat, halfH: CGFloat, waveID: Int = 0) {
            self.node = node; self.vel = vel; self.rotVel = rotVel; self.halfH = halfH; self.waveID = waveID
        }
    }

    var reindeer: SKNode?
    var reindeerDir: CGFloat = 1
    var santaDropAcc: CGFloat = 0
    var santaFlightCount = 0
    var santaDropActiveThisFlight = false
    var droppedGifts: [DroppedGift] = []
    final class ChristmasTree {
        let node: SKNode
        var onDock: Bool
        weak var windowPile: Pile?
        var windowOffsetX: CGFloat = 0
        var anchorFrac: CGFloat
        var baseScale: CGFloat
        var targetScale: CGFloat
        var currentScale: CGFloat
        var targetX: CGFloat
        var targetY: CGFloat
        var giftsHung: [SKNode] = []
        var lastWaveID: Int = -1
        var hungInWave: Int = 0
        var tapCombo: Int = 0
        var lastTapTime: CGFloat = -10
        var falling = false
        var vx: CGFloat = 0
        var vy: CGFloat = 0
        var rotVel: CGFloat = 0
        var removing = false
        init(node: SKNode, onDock: Bool, anchorFrac: CGFloat, baseScale: CGFloat, x: CGFloat, y: CGFloat) {
            self.node = node; self.onDock = onDock; self.anchorFrac = anchorFrac
            self.baseScale = baseScale; self.targetScale = baseScale; self.currentScale = baseScale
            self.targetX = x; self.targetY = y
        }
    }

    var treeRoot = SKNode()
    var cannonRoot = SKNode()
    var trees: [ChristmasTree] = []
    var draggedTree: ChristmasTree?
    var treeDownPos = CGPoint.zero
    var treeDragOffset = CGPoint.zero
    var meteorAcc: CGFloat = 18.0
    var snowfallEnabled = true
    var playsFlightJingle = true
    // AppKit 使用全局左下原点，窗口列表和 Dock 使用全局左上原点。
    var desktopFrame = CGRect.zero
    var displayBounds = CGRect.zero
    var localMouse: CGPoint {
        let m = NSEvent.mouseLocation
        return CGPoint(x: m.x - desktopFrame.minX, y: m.y - desktopFrame.minY)
    }
    let companions = CompanionRoster()
    var companionDrag: CompanionDrag?
    var draggedBuddy: SnowBuddy? { companionDrag?.pet as? SnowBuddy }
    var draggedUmbrella: UmbrellaWalker? { companionDrag?.pet as? UmbrellaWalker }
    var destinationAt: ((CGPoint) -> DesktopWorld?)?
    var hasFullscreenApp = false
    var hiddenForFullscreen: Bool { hasFullscreenApp && !Cfg.showOverFullscreen }
    var onFullscreenChange: ((Bool) -> Void)?
    var onDockStatusChange: (() -> Void)?
    var onAmbientStatusChange: (() -> Void)?
    static let dockID = -2

    // 可扩展世界通用状态 & 雨日童话专属实体
    var rainTexture: SKTexture?
    var waterBeadTexture: SKTexture?
    var rainRippleTexture: SKTexture?
    let rainWorldRoot = SKNode()
    var rainFlood: RainFloodOverlay?
    var nextDockVisit: CGFloat = 0
    let walkerSpacing = WalkerSpacing()
    var rainIdlePollAcc: CGFloat = 0
    var cachedRainIdleSeconds: Double = 0
    var mouseCaptureAcc: CGFloat = 0
    var edgeTrickles: [EdgeTrickle] = []
    var edgeTricklePool: [EdgeTrickle] = []
    var bounceDrops: [BounceDrop] = []
    var bounceDropPool: [BounceDrop] = []
    var activeRipples: [ActiveRipple] = []
    var rippleNodePool: [SKSpriteNode] = []
    var windowWetness: [Int: CGFloat] = [:]
    let lightningOverlay = SKSpriteNode()
    var lightningCooldown: CGFloat = 24.0
    var activeSplashes = 0
    var focusAlpha: CGFloat = 1.0
    var focusOverrideUntil: CGFloat = 0
    var isFocusFaded = false
    var focusPollAcc: CGFloat = 0
    var rainEvapAcc: CGFloat = 0

    // 圣诞桌面卡通伙伴群（6 位原创角色：小萌狗、小企鹅、小麋鹿、姜饼人、北极熊、圣诞小精灵）
    typealias BuddyKind = WinterSpecies
    enum BuddyAction { case stroll, idle, throwBall, buildSnowman }
    final class SnowBuddy: CompanionInstance {
        let kind: BuddyKind
        let pawF: SKNode
        var speed: CGFloat
        var prefersDock: Bool {
            get { onDock }
            set { onDock = newValue }
        }
        var groundSide: CGFloat   // -1 偏左屏幕底部, +1 偏右屏幕底部
        var hasParachute = false
        var parachuteNode: SKNode?
        var wallSide: Int = 0     // -1 吸附在屏幕左边, +1 吸附在屏幕右边, 0 未吸附
        var wallTimer: CGFloat = 0
        var wallClimbDir: CGFloat = 1
        var wallCooldown: CGFloat = 6.0
        var jellyWobbleT: CGFloat = 0
        var action: BuddyAction = .stroll
        var timer: CGFloat
        var snowmanCooldown: CGFloat
        var falling: Bool {
            get { airborne }
            set { airborne = newValue }
        }
        var lastThrowT: CGFloat = -10
        var reactionIndex = 0
        var treeCooldown: CGFloat
        var snowmanInteractCooldown: CGFloat
        var peerCooldown: CGFloat
        var tapCount = 0
        var lastTapT: CGFloat = -10
        var ladderNode: SKNode?
        var ladderStart = CGPoint.zero
        var ladderEnd = CGPoint.zero
        var ladderProgress: CGFloat = -1
        var ladderTargetPrefersDock = false
        var ladderCooldown: CGFloat = 2.0
        var cannonCooldown: CGFloat = 11.0
        var cannonActiveUntil: CGFloat = -10
        var lastShotT: CGFloat = -10

        init(kind: BuddyKind, root: SKNode, body: SKNode, pawF: SKNode,
             x: CGFloat, y: CGFloat, dir: CGFloat, speed: CGFloat,
             prefersDock: Bool, groundSide: CGFloat, offset: CGFloat) {
            self.kind = kind
            self.pawF = pawF
            self.speed = speed
            self.groundSide = groundSide
            self.timer = 1.6 + offset
            self.snowmanCooldown = 5.0 + offset * 4.0
            self.treeCooldown = 2.0 + offset
            self.snowmanInteractCooldown = 3.0 + offset
            self.peerCooldown = 5.0 + offset
            super.init(species: .winter(kind), root: root, body: body, x: x, y: y, dir: dir)
            self.prefersDock = prefersDock
        }
    }

    /// Called when the user swipes to another Space: the whole window list changes at
    /// once, which must not be mistaken for windows closing or being dragged.
    func noteSpaceChange() {
        spaceGraceUntil = t + 1.0
    }

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        tex = makeFlakeTexture()
        sparkleTex = makeSparkleFlakeTexture()
        ballTex = makeSnowballTexture()
        speckTex = makeSpeckTexture()
        bulbTex = makeBulbTexture()
        nightSky.zPosition = -5
        addChild(nightSky)
        layoutNightSky()
        addChild(world)
        treeRoot.zPosition = 5.5
        world.addChild(treeRoot)
        cannonRoot.zPosition = 8.6
        world.addChild(cannonRoot)
        garlandRoot.zPosition = 20
        addChild(garlandRoot)
        resetGround()
        let weather = Cfg.ambientTheme.makeLayer()
        activeWeather = weather
        weather.install(in: self)
        pollWindows(dt: 1.0 / 60.0)
    }

    override func willMove(from view: SKView) {
        cancelInteractions()
        activeWeather?.detach(from: self)
        activeWeather = nil
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard tex != nil else { return }
        dockRect = nil
        dockGlassRect = nil
        dockAcc = 1.0
        layoutNightSky()
        resetGround()
        activeWeather?.resize(in: self)
    }

    /// Thin atmospheric band along the top edge only: gives the garland and theme a backdrop
    /// while leaving the working area of the desktop untouched.
    func layoutNightSky() {
        // 极夜星河启用桌面壁纸层时，前景层绝不叠加任何暗色遮罩，避免影响菜单栏与软件窗口配色
        if Cfg.ambientTheme.isAurora && backdropRoot != nil {
            nightSky.isHidden = true
            return
        }
        nightSky.isHidden = false
        let bandH = max(120, size.height * 0.20)
        let img = NSImage(size: NSSize(width: 4, height: 256), flipped: false) { r in
            guard let ctx = NSGraphicsContext.current?.cgContext,
                  let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: Cfg.ambientTheme.skyTopColors as CFArray,
                                     locations: [0, 0.55, 1]) else { return false }
            ctx.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: r.height), options: [])
            return true
        }
        nightSky.texture = SKTexture(image: img)
        nightSky.size = CGSize(width: size.width, height: bandH)
        nightSky.anchorPoint = CGPoint(x: 0, y: 1)
        nightSky.position = CGPoint(x: 0, y: size.height)
    }

    func resetGround() {
        for b in balls where b.pile === ground { b.drop(vel: .zero) }
        ground?.remove()
        let g = Pile(minX: 0, topY: 0, width: size.width, maxH: Cfg.groundPileMax, parent: world)
        g.allowMoundGrowth = !hasFullscreenApp && Cfg.ambientTheme.isWinter
        g.body.isHidden = hasFullscreenApp || !Cfg.ambientTheme.isWinter
        g.shade.isHidden = hasFullscreenApp || !Cfg.ambientTheme.isWinter
        g.rim.isHidden = hasFullscreenApp || !Cfg.ambientTheme.isWinter
        ground = g
    }

    func clearAll() {
        while !flakes.isEmpty { recycle(at: flakes.count - 1) }
        for sweeper in sweepers {
            sweeper.node.removeAllActions()
            sweeper.node.removeFromParent()
            sweeper.frostedNode?.removeAllActions()
            sweeper.frostedNode?.removeFromParent()
        }
        sweepers.removeAll()
        groundOutsideDockCrop?.removeFromParent()
        groundOutsideDockCrop = nil
        groundInsideDockCrop?.removeFromParent()
        groundInsideDockCrop = nil
        cleanupActive = false
        cleanupGraceUntil = t
        reindeer?.removeAllActions()
        reindeer?.removeFromParent()
        reindeer = nil
        for g in droppedGifts {
            g.node.removeAllActions()
            g.node.removeFromParent()
        }
        droppedGifts.removeAll()
        cannonRoot.removeAllChildren()
        clearRainEntities()
        activeBall = nil
        dragBall = nil
        for b in balls {
            removeDecor(stackOf: b)
            b.node.removeFromParent()
        }
        balls.removeAll()
        for p in piles.values { p.clear() }
        dockPile?.clear()
        ground?.clear()
        for p in piles.values { p.redraw() }
        dockPile?.redraw()
        ground?.redraw()
    }

    // MARK: Flake pool

    func obtain() -> Flake {
        if let f = pool.popLast() {
            f.node.isHidden = false
            flakes.append(f)
            return f
        }
        let f = Flake(texture: tex!)
        world.addChild(f.node)
        flakes.append(f)
        return f
    }

    func recycle(at i: Int) {
        let f = flakes[i]
        f.node.isHidden = true
        flakes.swapAt(i, flakes.count - 1)
        flakes.removeLast()
        pool.append(f)
    }

    func trimFlakesToTarget() {
        let target = Cfg.effectiveTargetFlakes
        var normal = 0
        for i in flakes.indices.reversed() where !flakes[i].isClump {
            normal += 1
            if normal > target {
                recycle(at: i)
            }
        }
    }

    func spawnFlake(y: CGFloat? = nil, burst: Bool = false) {
        let f = obtain()
        let r = CGFloat.random(in: 0...1)
        let li = r < 0.28 ? 0 : (r < 0.62 ? 1 : 2)   // 28% far, 34% middle, 38% near (richer mid/near snow)
        let L = layers[li]
        if Cfg.ambientTheme.isRain {
            // 雨日让约 35% 雨丝穿过前台大窗口直落底部水面，避免大窗口在顶部吞掉绝大多数雨丝导致“看起来没在下雨”
            f.inFront = Cfg.flakesInFront && ((li == 0 && CGFloat.random(in: 0...1) < 0.65) || (li == 1 && CGFloat.random(in: 0...1) < 0.45))
        } else {
            f.inFront = Cfg.flakesInFront && li == 0 && CGFloat.random(in: 0...1) < Cfg.inFrontFraction
        }
        f.isClump = false
        f.ignoreID = -1
        f.canSettle = false
        f.settleBelowY = .greatestFiniteMagnitude
        f.discardOnLanding = false
        f.phase = rnd(0, 6.28)
        f.node.zPosition = L.z
        configureFlakeForCurrentWorld(f, layerIndex: li, burst: burst, keepPosition: false)
        if let customY = y {
            f.node.position.y = customY
            applyWorldParticleVisual(to: f, atY: customY)
        }
    }

    func spawnClump(at p: CGPoint, vel: CGVector, sourceID: Int,
                    canSettle: Bool = false, settleBelowY: CGFloat = .greatestFiniteMagnitude,
                    discardOnLanding: Bool = false) {
        let f = obtain()
        f.isClump = true
        f.sparkle = false
        f.node.texture = tex
        f.node.zRotation = 0
        f.inFront = false
        f.size = rnd(2.5, 5)
        f.vel = vel
        f.ignoreID = sourceID
        f.ignoreUntil = t + 0.35
        f.canSettle = canSettle
        f.settleBelowY = settleBelowY
        f.discardOnLanding = discardOnLanding
        f.node.alpha = 0.95
        f.baseAlpha = 0.95
        let visual = f.size * 2.2
        f.baseVisualSize = visual
        f.node.size = CGSize(width: visual, height: visual)
        f.node.zPosition = 6
        f.node.position = p
    }

    // Turn a pile into falling clumps; vel is the window's velocity, so faster drags fling snow farther
    func release(_ p: Pile, vel: CGVector, id: Int) {
        let fling = CGVector(dx: max(-900, min(900, vel.dx * 0.5)),
                             dy: max(-300, min(500, vel.dy * 0.4)))
        // Snowballs and intact snowmen sitting on this surface drop smoothly onto whatever lies below
        for b in balls where b.pile === p {
            b.drop(vel: CGVector(dx: fling.dx * 0.35 + rnd(-20, 20),
                                 dy: max(-60, min(140, fling.dy * 0.25)) + rnd(10, 45)),
                   keepStack: true, burst: false)
        }
        let total = p.total
        guard total > 0.5 else { p.clear(); return }
        let budget = CGFloat(max(0, Cfg.maxClumps - flakes.count + Cfg.targetFlakes))
        let k = min(1, budget / max(1, total / 3.5))
        for c in 0..<p.count where p.h[c] > 0.6 {
            var amount = p.h[c] / 3.5 * k
            while amount > 0 {
                if amount < 1 && CGFloat.random(in: 0...1) > amount { break }
                spawnClump(at: CGPoint(x: p.colX(c) + rnd(-1.5, 1.5), y: p.topY + rnd(0, p.h[c])),
                           vel: CGVector(dx: fling.dx + rnd(-40, 40), dy: fling.dy + rnd(10, 80)),
                           sourceID: id, canSettle: true, settleBelowY: p.topY)
                amount -= 1
            }
        }
        p.clear()
    }

    // MARK: Per-frame update

    func applyFullscreenSceneVisibility(_ isFS: Bool) {
        if isFS {
            applyDockFrame(nil, error: "全屏应用中程序坞已隐藏", trusted: dockTracker.isTrusted)
            cancelInteractions()
            // 窗口台面和 Dock 即将移除，先让站在上面的伙伴离开，避免悬空或继承遮挡状态。
            for u in umbrellaWalkers where u.onDock || u.windowPile != nil {
                u.leavePlatform()
                u.vy = -20
            }
            cannonRoot.removeAllChildren()
            cannonRoot.isHidden = true
            for b in buddies {
                b.ladderNode?.removeFromParent()
                b.ladderNode = nil
                b.ladderProgress = -1
                removeParachute(b, floatAway: false)
                b.cannonActiveUntil = -10
                b.windowPile = nil
                b.falling = false
                b.vx = 0; b.vy = 0; b.wallSide = 0
                b.body.position = .zero; b.body.zRotation = 0; b.pawF.zRotation = 0
                b.root.isHidden = true
            }
            draggedTree = nil
            treeRoot.isHidden = true
            dragBall = nil
            activeBall = nil
            for i in balls.indices.reversed() where balls[i].falling || balls[i].shooter != nil {
                removeDecor(stackOf: balls[i])
                balls[i].node.removeFromParent()
                balls.remove(at: i)
            }
            for b in balls { b.node.isHidden = true }
            for i in droppedGifts.indices.reversed() where !droppedGifts[i].resting {
                droppedGifts[i].node.removeAllActions()
                droppedGifts[i].node.removeFromParent()
                droppedGifts.remove(at: i)
            }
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
            ground?.allowMoundGrowth = false
            ground?.body.isHidden = true
            ground?.shade.isHidden = true
            ground?.rim.isHidden = true
            for i in flakes.indices.reversed() where flakes[i].isClump {
                recycle(at: i)
            }
            for (_, p) in piles { p.remove() }
            piles.removeAll()
            lastRect.removeAll()
            order.removeAll()
            visibleWindows.removeAll()
            for entry in windowGarlands.values { entry.node.removeFromParent() }
            windowGarlands.removeAll()
            reindeer?.removeAllActions()
            reindeer?.removeFromParent()
            reindeer = nil
            view?.window?.ignoresMouseEvents = true
        } else {
            ground?.allowMoundGrowth = Cfg.ambientTheme.isWinter
            ground?.body.isHidden = !Cfg.ambientTheme.isWinter
            ground?.shade.isHidden = !Cfg.ambientTheme.isWinter
            ground?.rim.isHidden = !Cfg.ambientTheme.isWinter
            syncWorldVisibility()
            dockAcc = 1.0
            updateDock()
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = CGFloat(lastT > 0 && currentTime > lastT ? min(currentTime - lastT, 1.0 / 20.0) : 1.0 / 60.0)
        lastT = currentTime
        t += dt
        pollAcc += dt
        if Double(pollAcc) >= Cfg.pollInterval {
            pollWindows(dt: pollAcc)
            pollAcc = 0
        }
        stepFocusFade(dt)
        activeWeather?.step(in: self, dt: dt)
        updateMouseCapture(dt: dt)
    }

    // MARK: Dragging & snowmen

    /// The overlay normally lets every click through. Only while the mouse is over a snowball (or dragging one)
    /// does it catch clicks, so you can grab the ball without clicking the window underneath.
    func giftAt(_ m: CGPoint) -> Int? {
        for i in droppedGifts.indices.reversed() {
            let g = droppedGifts[i]
            guard !g.claimed else { continue }
            let dx = m.x - g.node.position.x
            let dy = m.y - g.node.position.y
            if dx * dx + dy * dy <= 22 * 22 { return i }
        }
        return nil
    }

    func updateMouseCapture(dt: CGFloat = 1.0) {
        guard let w = view?.window else { return }
        let isDragging = companionDrag != nil || draggedTree != nil || dragBall != nil
        // 非拖拽时按 ~15Hz 节流查询鼠标位置，大幅减少每帧 WindowServer IPC
        if !isDragging {
            mouseCaptureAcc += dt
            guard mouseCaptureAcc >= 0.065 else { return }
            mouseCaptureAcc = 0
        }
        // 若拖拽中意外丢失 mouseUp（例如切换桌面、锁屏、快捷键切焦点），自动释放拖拽状态，防止透明层持续吃掉点击
        if NSEvent.pressedMouseButtons == 0 {
            // 物理按键状态可能先于排队中的 mouseUp 更新，给正常点击留出事件派发时间。
            if let drag = companionDrag {
                drag.missingMouseUpTime += dt
                if drag.missingMouseUpTime > 0.12 { moveCompanion(to: drag.target, released: true) }
            }
            if draggedTree != nil { draggedTree = nil }
            if let b = dragBall { b.dragging = false; dragBall = nil }
        }
        if hasFullscreenApp {
            if !w.ignoresMouseEvents { w.ignoresMouseEvents = true }
            return
        }
        let m = localMouse
        let overPanel = (NSApp.delegate as? AppDelegate)?.isPointOverSettings(NSEvent.mouseLocation) ?? false
        if Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora {
            let capture = draggedUmbrella != nil || (!overPanel && umbrellaAt(m) != nil)
            if w.ignoresMouseEvents == capture { w.ignoresMouseEvents = !capture }
            return
        }
        let hitBall = Cfg.snowballsEnabled && ballAt(m) != nil
        let hitBuddy = buddyAt(m) != nil
        let hitGift = giftAt(m) != nil
        let hitTree = treeAt(m) != nil
        let capture = dragBall != nil || draggedBuddy != nil || draggedTree != nil || (!overPanel && (hitBall || hitBuddy || hitGift || hitTree))
        if w.ignoresMouseEvents == capture { w.ignoresMouseEvents = !capture }
    }

    /// The visible, resting snowball under a point (top of a stack first)
    func ballAt(_ m: CGPoint) -> Snowball? {
        var best: Snowball?
        for b in balls where !b.falling && !b.node.isHidden {
            let dx = m.x - b.x, dy = m.y - b.y
            if dx * dx + dy * dy <= (b.r + 2) * (b.r + 2), best == nil || b.y > best!.y { best = b }
        }
        return best
    }

    func above(_ b: Snowball) -> Snowball? { balls.first { $0.below === b } }

    func base(of b: Snowball) -> Snowball {
        var x = b
        while let y = x.below { x = y }
        return x
    }

    /// Balls in a stack from the bottom up
    func stack(from base: Snowball) -> [Snowball] {
        var out = [base]
        while let a = above(out.last!), out.count < 10 { out.append(a) }
        return out
    }

    override func mouseDown(with event: NSEvent) {
        let m = event.location(in: self)
        if Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora {
            if let u = umbrellaAt(m) { beginCompanionDrag(u, at: m) }
            return
        }
        if let buddy = buddyAt(m) {
            beginCompanionDrag(buddy, at: m)
            return
        }
        if let gi = giftAt(m) {
            let g = droppedGifts[gi]
            g.claimed = true
            let gx = g.node.position.x, gy = g.node.position.y
            droppedGifts.remove(at: gi)
            g.node.run(.sequence([.group([.scale(to: 1.5, duration: 0.14), .fadeOut(withDuration: 0.22)]), .removeFromParent()]))
            spawnBurstParticles(at: CGPoint(x: gx, y: gy + 10), hearts: true)
            let prize = makeMiniPrizeNode(kind: Int.random(in: 0...3))
            prize.position = CGPoint(x: gx, y: gy + 10); prize.zPosition = 13; prize.setScale(0.2)
            world.addChild(prize)
            let rise = SKAction.moveBy(x: 0, y: 42, duration: 0.55); rise.timingMode = .easeOut
            prize.run(.sequence([.group([.scale(to: 1.2, duration: 0.25), rise]), .wait(forDuration: 0.9), .fadeOut(withDuration: 0.35), .removeFromParent()]))
            return
        }
        if let tr = treeAt(m) {
            draggedTree = tr
            tr.falling = false
            treeDownPos = m
            treeDragOffset = CGPoint(x: tr.node.position.x - m.x, y: tr.node.position.y - m.y)
            return
        }
        guard Cfg.snowballsEnabled, let b = ballAt(m) else { return }
        if b.below == nil && above(b) != nil {
            // Grabbing the base of a stacked snowman moves the entire snowman together
            b.pile = nil
            b.slideVx = 0
            b.dragging = true
            for (idx, x) in stack(from: b).enumerated() { x.node.zPosition = 8.0 + CGFloat(idx) * 0.3 }
        } else {
            // Grabbing an upper ball unstacks anything above it
            var a = above(b)
            while let x = a {
                a = above(x)
                x.drop(vel: CGVector(dx: rnd(-50, 50), dy: rnd(40, 100)))
            }
            removeDecor(stackOf: b)
            b.pile = nil
            b.below = nil
            b.slideVx = 0
            b.dragging = true
            b.node.zPosition = 8                 // in front while dragging
        }
        dragBall = b
        activeBall = nil
        dragOffset = CGPoint(x: b.x - m.x, y: b.y - m.y)
        dragTarget = m
        dragVel = .zero
    }

    func cancelInteractions() {
        cancelCompanionDrag()
        dragBall?.dragging = false
        dragBall = nil
        draggedTree = nil
        view?.window?.ignoresMouseEvents = true
    }

    override func mouseDragged(with event: NSEvent) {
        let m = event.location(in: self)
        if companionDrag != nil {
            moveCompanion(to: m, released: false)
            return
        }
        if let tr = draggedTree {
            tr.node.position = CGPoint(x: m.x + treeDragOffset.x, y: m.y + treeDragOffset.y)
            return
        }
        dragTarget = m
    }

    override func mouseUp(with event: NSEvent) {
        if companionDrag != nil {
            moveCompanion(to: event.location(in: self), released: true)
            return
        }
        if let tr = draggedTree {
            draggedTree = nil
            let m = event.location(in: self)
            if hypot(m.x - treeDownPos.x, m.y - treeDownPos.y) < 8 {
                triggerTreeTap(tr)
            } else {
                let curP = tr.node.position
                if let dr = dockRect, dr.width > 80,
                   m.x >= dr.minX - 36 && m.x <= dr.maxX + 36 && (m.y >= dr.maxY * 0.42 && curP.y <= dr.maxY + 42) {
                    tr.onDock = true
                    tr.windowPile = nil
                    tr.baseScale = 0.84
                    tr.targetScale = tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.14)
                    let inset: CGFloat = 12
                    let usable = max(10, dr.width - inset * 2)
                    tr.anchorFrac = max(0.0, min(1.0, (m.x - (dr.minX + inset)) / usable))
                    tr.targetX = dr.minX + inset + usable * tr.anchorFrac
                    tr.targetY = dr.maxY + Cfg.dockTopOffset - 1
                    tr.falling = false
                } else {
                    var placedOnWindow = false
                    for item in order {
                        guard let wp = piles[item.id], wp.width > 70,
                              curP.x >= wp.minX + 16 && curP.x <= wp.minX + wp.width - 16,
                              abs(curP.y - wp.topY) < 28,
                              let c = wp.col(at: curP.x), !wp.occ[c] else { continue }
                        tr.onDock = false
                        tr.windowPile = wp
                        tr.windowOffsetX = curP.x - wp.minX
                        tr.baseScale = 0.80
                        tr.targetScale = tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.14)
                        tr.targetX = curP.x
                        tr.targetY = wp.topY - 1
                        tr.falling = false
                        placedOnWindow = true
                        break
                    }
                    if !placedOnWindow {
                        tr.onDock = false
                        tr.windowPile = nil
                        tr.baseScale = 1.12
                        tr.targetScale = tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.14)
                        tr.targetX = max(36, min(size.width - 36, curP.x))
                        tr.targetY = 2
                        tr.anchorFrac = tr.targetX / max(1, size.width)
                        if curP.y > 14 {
                            tr.falling = true; tr.vx = 0; tr.vy = 0; tr.rotVel = 0
                        }
                    }
                }
            }
            return
        }
        guard let b = dragBall else { return }
        dragBall = nil
        b.dragging = false
        if above(b) == nil, let target = stackTarget(for: b) {
            b.below = target
            b.vel = .zero
            let st = stack(from: base(of: b))
            for (i, x) in st.enumerated() { x.node.zPosition = 6.5 + CGFloat(i) * 0.3 }
            if st.count == 3 { makeSnowman(st) }
        } else {
            for (idx, x) in stack(from: b).enumerated() { x.node.zPosition = 6.5 + CGFloat(idx) * 0.3 }
            // Let go: drops intact (even a full snowman) and lands on any lower window / Dock / ground
            b.drop(vel: CGVector(dx: max(-600, min(600, dragVel.dx * 0.5)),
                                 dy: max(-400, min(400, dragVel.dy * 0.5))),
                   keepStack: true, burst: false)
        }
    }

    @inline(__always) func applyVerticalFade(to f: Flake, atY y: CGFloat) {
        let hNorm = max(0, min(1, y / max(1, size.height)))
        let fadeT = min(1, hNorm / 0.75)
        let factor = 0.45 + 0.55 * fadeT
        let vis = f.baseVisualSize * factor
        f.node.size = CGSize(width: vis, height: vis)
        let tw: CGFloat = f.sparkle ? (0.62 + 0.38 * sin(t * 4.2 + f.phase * 3.0)) : 1.0
        f.node.alpha = f.baseAlpha * factor * tw
    }

    func rescaleFlakeSpeeds(from oldSpeed: CGFloat, to newSpeed: CGFloat) {
        guard oldSpeed > 0.01 else { return }
        let ratio = newSpeed / oldSpeed
        for f in flakes where !f.isClump {
            f.vel.dy *= ratio
        }
    }

    func stepFlakes(_ dt: CGFloat) {
        let isRain = Cfg.ambientTheme.isRain
        let airFraction = isRain ? max(0, 1 - (rainFlood?.currentHeight ?? 0) / max(size.height, 1)) : 1
        let gust = (14 * sin(t * 0.11) + 9 * sin(t * 0.37 + 1.3) + 6 * sin(t * 0.9 + 0.4)) * Cfg.gustScale
        let wind = Cfg.windBias * 150 + gust
        var normal = 0
        var i = flakes.count - 1
        while i >= 0 {
            let f = flakes[i]
            var p = f.node.position
            let prevY = p.y

            if f.isClump {
                f.vel.dy -= Cfg.gravity * dt
                f.vel.dx *= max(0, 1 - 1.2 * dt)
                p.x += (f.vel.dx + Cfg.windBias * 55) * dt
                p.y += f.vel.dy * dt
            } else {
                let sway = sin(t * f.swayFreq + f.phase) * f.swayAmp
                let vx = wind * f.windFactor + sway
                p.x += vx * dt
                p.y += f.vel.dy * dt
                if isRain {
                    f.node.zRotation = atan2(vx, max(60, -f.vel.dy))
                }
                if p.x < -40 { p.x += size.width + 80 } else if p.x > size.width + 40 { p.x -= size.width + 80 }
            }

            var gone = false
            var hitWindowID: Int? = nil
            var hitSurfaceY: CGFloat = p.y
            let depositScale: CGFloat = isRain ? 0.22 : 1.0
            let deposit = !f.discardOnLanding && (f.canSettle || (!cleanupActive && t >= cleanupGraceUntil))
            func canLand(on pile: Pile) -> Bool {
                !f.canSettle || pile.topY < f.settleBelowY - 0.5
            }
            func ignores(_ id: Int) -> Bool {
                f.isClump && f.ignoreID == id && (f.canSettle || t < f.ignoreUntil)
            }

            if !hasFullscreenApp && p.y < prevY {
                // 只有仍在撑伞的角色会在伞顶拦截雨滴。
                if isRain && Cfg.rainUmbrellaEnabled && !umbrellaWalkers.isEmpty {
                    for u in umbrellaWalkers where u.carriesUmbrella && !u.root.isHidden && !u.dragging {
                        let canopyY = u.y + u.body.position.y + 56
                        if abs(p.x - u.x) < 24 && prevY >= canopyY && p.y < canopyY {
                            hitSurfaceY = canopyY
                            gone = true
                            break
                        }
                    }
                }
                // Dock
                if !gone, let d = dockPile, canLand(on: d), let c = d.col(at: p.x), !ignores(DesktopWorld.dockID) {
                    let s = d.surface(c)
                    if prevY >= s && p.y < s {
                        if deposit {
                            d.add(at: c, amount: (f.isClump ? 1.6 : f.size * 0.16 * depositScale) * Cfg.dockGain)
                            if !isRain && !f.isClump, let g = ground, let gc = g.col(at: p.x), !g.occ[gc] {
                                g.add(at: gc, amount: f.size * 0.15)
                            }
                        }
                        if !f.isClump { Stats.shared.addFlakeLanded() }
                        hitSurfaceY = s
                        gone = true
                    }
                }
                // Window tops (front to back)
                if !gone && !f.inFront {
                    for item in order {
                        guard let pile = piles[item.id] else { continue }
                        if !canLand(on: pile) || ignores(item.id) { continue }
                        guard let c = pile.col(at: p.x), !pile.occ[c] else { continue }
                        let s = pile.surface(c)
                        if prevY >= s && p.y < s {
                            if deposit { pile.add(at: c, amount: f.isClump ? 1.6 : f.size * 0.16 * depositScale) }
                            if !f.isClump { Stats.shared.addFlakeLanded() }
                            hitWindowID = item.id
                            hitSurfaceY = s
                            gone = true
                            break
                        }
                    }
                }
                // Bottom surface: 雨日落进底部活水水面，冬日落进地面雪堆
                if !gone {
                    if isRain {
                        let waterY = rainFlood?.surfaceY(at: p.x, time: t) ?? 8
                        if prevY >= waterY && p.y < waterY {
                            hitSurfaceY = waterY
                            if !f.isClump { Stats.shared.addFlakeLanded() }
                            gone = true
                        }
                    } else if let g = ground, canLand(on: g), let c = g.col(at: p.x), p.y < g.surface(c) {
                        if deposit && !g.occ[c] { g.add(at: c, amount: f.isClump ? 1.6 : f.size * 0.12) }
                        if !f.isClump { Stats.shared.addFlakeLanded() }
                        hitSurfaceY = g.surface(c)
                        gone = true
                    }
                }
            }
            let landed = gone
            if !gone {
                if !f.inFront && !f.canSettle {
                    for item in order where item.rect.contains(p) { gone = true; break }
                }
                if p.y < -20 { gone = true }
                if f.isClump && (p.x < -80 || p.x > size.width + 80) { gone = true }
            }

            if gone {
                if landed && !f.isClump {
                    if isRain {
                        handleRainImpact(at: p, windowID: hitWindowID, surfaceTopY: hitSurfaceY)
                    } else if f.sparkle {
                        spawnSnowGlint(at: CGPoint(x: p.x, y: p.y + 1))
                    }
                }
                recycle(at: i)
            } else {
                if !f.isClump {
                    if !isRain {
                        applyWorldParticleVisual(to: f, atY: p.y)
                        if f.sparkle {
                            f.node.zRotation += dt * 0.5
                        }
                    }
                }
                f.node.position = p
                if !f.isClump { normal += 1 }
            }
            i -= 1
        }

        if snowfallEnabled {
            let deficit = min(14, Int(CGFloat(Cfg.effectiveTargetFlakes) * airFraction) - normal)
            if deficit > 0 { for _ in 0..<deficit { spawnFlake() } }
        }
    }

    /// Small themed flash where a crystal flake / petal touches the surface (capped so it stays cheap).
    func spawnSnowGlint(at pt: CGPoint) {
        guard activeGlints < 24, let bt = bulbTex else { return }
        activeGlints += 1
        let g = SKSpriteNode(texture: bt)
        g.size = CGSize(width: 14, height: 14)
        g.color = Cfg.ambientTheme.glintColor
        g.colorBlendFactor = 1
        g.blendMode = .add
        g.alpha = 0.9
        g.setScale(0.35)
        g.position = pt
        g.zPosition = 5.3
        world.addChild(g)
        g.run(.sequence([
            .group([.scale(to: 1.15, duration: 0.18), .fadeAlpha(to: 0.75, duration: 0.18)]),
            .group([.scale(to: 0.6, duration: 0.5), .fadeOut(withDuration: 0.5)]),
            .removeFromParent(),
        ])) { [weak self] in self?.activeGlints -= 1 }
    }
}
