import AppKit
import SpriteKit

@MainActor final class DesktopOverlay {
    let window: OverlayWindow
    let view: OverlaySKView
    let scene: SnowScene
    let displayID: NSNumber?
    let scale: CGFloat

    init(screen: NSScreen, fps: Int) {
        displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        scale = screen.backingScaleFactor
        let frame = screen.frame
        window = OverlayWindow(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                               backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.sharingType = Cfg.allowScreenCapture ? .readOnly : .none
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        view = OverlaySKView(frame: CGRect(origin: .zero, size: frame.size))
        view.allowsTransparency = true
        view.preferredFramesPerSecond = fps
        view.ignoresSiblingOrder = true
        window.contentView = view
        window.setFrame(frame, display: false)
        scene = SnowScene(size: frame.size)
        scene.scaleMode = .resizeFill
        scene.desktopFrame = frame
        scene.displayBounds = CGRect(x: frame.minX, y: (NSScreen.screens.first?.frame.maxY ?? frame.maxY) - frame.maxY,
                                     width: frame.width, height: frame.height)
        scene.lastMouse = scene.localMouse
    }

    func matches(_ screen: NSScreen) -> Bool {
        displayID == screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            && scene.desktopFrame == screen.frame && scale == screen.backingScaleFactor
            && scene.displayBounds.minY == (NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY) - screen.frame.maxY
    }

    func retire() {
        view.isPaused = true
        window.ignoresMouseEvents = true
        window.orderOut(nil)
        view.presentScene(nil)
        window.close()
    }
}

extension AppDelegate {
    private var selectedScreens: [NSScreen] {
        let screens = NSScreen.screens
        guard let primary = screens.first else { return [] }
        switch Cfg.displayMode {
        case .primary: return [primary]
        case .secondary: return [screens.dropFirst().first ?? primary]
        case .all: return screens
        }
    }

    func rebuildOverlays() {
        let screens = selectedScreens
        guard !screens.isEmpty else { return }
        overlays.forEach { $0.retire() }
        overlays = screens.map { DesktopOverlay(screen: $0, fps: targetFrameRate()) }
        if Cfg.ambientTheme.isRain { distributeWalkers(initial: true) }
        for overlay in overlays {
            let scene = overlay.scene
            scene.destinationAt = { [weak self] point in
                self?.overlays.first {
                    $0.scene.desktopFrame.contains(point) && !$0.scene.hasFullscreenApp && !$0.view.isPaused
                }?.scene
            }
            overlay.view.presentScene(scene)
            scene.onFullscreenChange = { [weak self] _ in self?.syncRendering() }
            scene.onDockStatusChange = { [weak self] in
                if self?.settingsShown == true { self?.refreshSettingsView() }
            }
            scene.onAmbientStatusChange = { [weak self] in
                if self?.settingsShown == true { self?.refreshAmbientUI() }
            }
        }
        syncWinterBuddies()
        syncRendering()
    }

    // 数量按整个桌面统计。只补缺少的伙伴，不重排用户已经拖到另一块屏幕的伙伴。
    func syncWinterBuddies(animated: Bool = false) {
        guard Cfg.ambientTheme.isWinter, !overlays.isEmpty else { return }
        let targets = scenes
        if Cfg.dockBuddyEnabled && !Cfg.buddyCounts.contains(where: { $0 > 0 }) {
            Cfg.buddyCounts = Array(repeating: 1, count: SnowScene.BuddyKind.allCases.count)
        }
        for kind in SnowScene.BuddyKind.allCases {
            let desired = Cfg.dockBuddyEnabled ? Cfg.buddyCounts[kind.rawValue] : 0
            let owners = targets.flatMap { scene in
                scene.buddies.filter { $0.kind == kind }.map { _ in scene }
            }
            for owner in owners.dropFirst(desired).reversed() {
                owner.removeBuddy(kind: kind, animated: animated && !owner.isPaused)
            }
            if desired > owners.count {
                for _ in owners.count..<desired {
                    guard let owner = targets.min(by: { $0.buddies.count < $1.buddies.count }) else { break }
                    let nth = owner.buddies.filter { $0.kind == kind }.count
                    let buddy = owner.spawnSingleBuddy(kind: kind, nth: nth, animatePop: animated && !owner.isPaused)
                    buddy.root.isHidden = owner.hasFullscreenApp
                }
            }
        }
    }

    // 总数和阵容属于整个桌面。各场景保留分到的角色，即使临时进入全屏也不会重复生成。
    func distributeWalkers(initial: Bool = false) {
        let roster = UmbrellaWalker.roster(forPack: Cfg.rainBuddyPack)
        for (index, overlay) in overlays.enumerated() {
            let scene = overlay.scene
            let styles = stride(from: index, to: Cfg.rainUmbrellaCount, by: overlays.count).map { roster[$0 % roster.count] }
            let old = scene.assignedStyles ?? []
            scene.assignedStyles = styles
            if !initial {
                if old.starts(with: styles) || styles.starts(with: old) {
                    scene.syncUmbrellaWalkersCount()
                } else {
                    scene.rebuildUmbrellaWalkers()
                }
            }
        }
    }

    func syncRainAudio() {
        RainAudioEngine.shared.sync(enabled: Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled
                                    && !suspended && !stopRequested && !hiddenForFullscreen,
                                    volume: Cfg.rainAudioVolume, intensity: Float(Cfg.intensityFraction))
    }

    func syncRendering() {
        let active = !suspended && !stopRequested
        var monitorFullscreen = false
        var assignedJingle = false
        for overlay in overlays {
            let scene = overlay.scene
            let hidden = scene.hiddenForFullscreen
            monitorFullscreen = monitorFullscreen || hidden
            let render = active && !hidden
            scene.playsFlightJingle = render && !assignedJingle
            assignedJingle = assignedJingle || render
            if render {
                if !overlay.window.isVisible { overlay.window.orderFrontRegardless() }
                overlay.view.isPaused = false
                scene.isPaused = false
            } else {
                scene.cancelInteractions()
                scene.isPaused = true
                overlay.view.isPaused = true
                overlay.window.orderOut(nil)
            }
        }
        // 暂停的 SKView 不执行 update；用同一套逐屏窗口判断检测退出全屏。
        if active && monitorFullscreen {
            if fullscreenTimer == nil {
                fullscreenTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                    MainActor.assumeIsolated {
                        guard let self, !self.suspended, !self.stopRequested else { return }
                        for scene in self.scenes where scene.hasFullscreenApp { scene.pollWindows(dt: 0.5) }
                    }
                }
            }
        } else {
            fullscreenTimer?.invalidate()
            fullscreenTimer = nil
        }
        syncAppNapAssertion(active: active && !hiddenForFullscreen)
        if !active { BuddySFXEngine.shared.stop() }
        if suspended { RainAudioEngine.shared.stop() } else { syncRainAudio() }
        refreshStatusTitle()
        if settingsShown { refreshSettingsView() }
    }

    @objc func spaceChanged() {
        guard !suspended else { return }
        scenes.forEach { $0.noteSpaceChange(); $0.dockAcc = 1 }
        syncRendering()
    }

    @objc func suspendRendering() {
        suspended = true
        recoveryGeneration += 1
        syncRendering()
    }

    @objc func resumeRendering() {
        suspended = false
        screensChanged()
    }

    @objc func screensChanged() {
        guard !suspended else { return }
        let screens = selectedScreens
        if screens.count != overlays.count || !zip(overlays, screens).allSatisfy({ $0.matches($1) }) {
            rebuildOverlays()
        } else {
            for overlay in overlays {
                let scene = overlay.scene
                scene.lastT = 0
                scene.dockAcc = 1
                scene.noteSpaceChange()
                scene.pollWindows(dt: 1.0 / 60)
                if Cfg.ambientTheme.isWinter { scene.rebuildGarlands() }
                overlay.window.setFrame(scene.desktopFrame, display: true)
                if !stopRequested && !scene.hiddenForFullscreen {
                    overlay.window.orderFrontRegardless()
                }
            }
            syncRendering()
        }
        verifyRenderingAfterWake()
    }

    // 外接屏有时晚于唤醒通知就绪。只在显示器变化或确实没有下一帧时重建一次。
    func verifyRenderingAfterWake() {
        recoveryGeneration += 1
        let generation = recoveryGeneration
        let times = scenes.map(\.lastT)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, self.recoveryGeneration == generation, !self.suspended, !self.stopRequested else { return }
            let screens = self.selectedScreens
            let stalled = zip(self.overlays, times).contains { overlay, time in
                !overlay.scene.hiddenForFullscreen && overlay.scene.lastT == time
            }
            if stalled || screens.count != self.overlays.count || !zip(self.overlays, screens).allSatisfy({ $0.matches($1) }) {
                self.rebuildOverlays()
            }
        }
    }
}
