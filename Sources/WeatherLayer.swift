import SpriteKit

/// Each display owns its renderer. Display polling, focus and input stay in DesktopWorld.
@MainActor protocol WeatherLayer: AnyObject {
    var theme: AmbientTheme { get }
    func install(in world: DesktopWorld)
    func resize(in world: DesktopWorld)
    func step(in world: DesktopWorld, dt: CGFloat)
    func detach(from world: DesktopWorld)
}

extension AmbientTheme {
    @MainActor func makeLayer() -> any WeatherLayer {
        switch self {
        case .winter: return WinterWeather()
        case .rain: return RainWeather()
        case .aurora: return AuroraWeather()
        }
    }
}

final class WinterWeather: WeatherLayer {
    let theme = AmbientTheme.winter

    func install(in world: DesktopWorld) {
        world.preparePrecipitation(theme)
        resize(in: world)
    }

    func resize(in world: DesktopWorld) {
        world.rebuildGarlands()
        world.rebuildTrees()
    }

    func step(in world: DesktopWorld, dt: CGFloat) {
        world.stepGarlands(dt)
        world.stepFlakes(dt)
        world.stepSantaGifts(dt)
        if !world.hasFullscreenApp {
            world.stepTrees(dt)
            world.stepBuddies(dt)
            world.stepDockHoverShake()
            if Cfg.snowballsEnabled {
                if let ball = world.dragBall { world.stepDrag(ball, dt) } else { world.updateRolling() }
            } else {
                world.dragBall = nil
                world.activeBall = nil
            }
            world.stepBalls(dt)
        }
        world.stepMeteor(dt)
        if world.cleanupActive {
            world.stepCleanup(dt)
        } else if !world.hasFullscreenApp {
            world.cleanupCheckAcc += dt
            guard world.cleanupCheckAcc >= 1 else { return }
            world.cleanupCheckAcc = 0
            if Cfg.autoClear && (world.groundFullness() >= Cfg.cleanupThreshold ||
                world.t - world.lastSweepT >= Cfg.sweepInterval) {
                world.startCleanup()
            }
            if !world.cleanupActive, world.reindeer == nil, world.t - world.lastReindeerT >= Cfg.reindeerInterval {
                world.startReindeer()
            }
        }
    }

    func detach(from world: DesktopWorld) {
        world.garlandRoot.removeAllChildren()
        world.treeRoot.removeAllChildren()
        world.cannonRoot.removeAllChildren()
    }
}

final class RainWeather: WeatherLayer {
    let theme = AmbientTheme.rain

    func install(in world: DesktopWorld) {
        world.installRain()
        world.preparePrecipitation(theme)
    }

    func resize(in world: DesktopWorld) { world.resizeRain() }

    func step(in world: DesktopWorld, dt: CGFloat) {
        world.stepRain(dt)
        world.stepFlakes(dt)
    }

    func detach(from world: DesktopWorld) {
        // Manually placed companions still belong to the roster until the new display takes them.
        world.rainFlood?.life.clear()
        world.rainFlood?.root.removeFromParent()
        world.rainFlood = nil
        world.lightningOverlay.removeFromParent()
        world.rainWorldRoot.removeFromParent()
    }
}

@MainActor final class WindowSnapshots {
    typealias List = [[String: Any]]
    static let shared = WindowSnapshots()
    private let read: () -> List?
    private var lastRead: TimeInterval?
    private var cached: List?

    init(read: @escaping () -> List? = {
        CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? List
    }) {
        self.read = read
    }

    func invalidate() { lastRead = nil }

    func windows(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> List? {
        if let lastRead, now >= lastRead, now - lastRead < Cfg.pollInterval { return cached }
        lastRead = now
        cached = read()
        return cached
    }
}
