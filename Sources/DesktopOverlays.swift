import AppKit
import SpriteKit

@MainActor final class DesktopOverlay {
    let window: OverlayWindow
    let view: OverlaySKView
    let scene: DesktopWorld
    let backdropWindow: OverlayWindow?
    let backdropView: OverlaySKView?
    let backdropScene: SKScene?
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
        scene = DesktopWorld(size: frame.size)
        scene.scaleMode = .resizeFill
        scene.desktopFrame = frame
        scene.displayBounds = CGRect(x: frame.minX, y: (NSScreen.screens.first?.frame.maxY ?? frame.maxY) - frame.maxY,
                                     width: frame.width, height: frame.height)
        scene.lastMouse = scene.localMouse

        // 极夜星河：双层分离——极光、星河、月亮、星鲸独立渲染在桌面壁纸层（所有软件窗口与菜单栏之后），
        // 彻底不干扰白底/深底应用与顶栏文字；小精灵、流星、鼠标星尘保留在前景互动层。
        if Cfg.ambientTheme.isAurora {
            let bw = OverlayWindow(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                                   backing: .buffered, defer: false)
            bw.isReleasedWhenClosed = false
            bw.hidesOnDeactivate = false
            bw.becomesKeyOnlyIfNeeded = false
            bw.isOpaque = false
            bw.backgroundColor = .clear
            bw.hasShadow = false
            bw.ignoresMouseEvents = true
            bw.sharingType = Cfg.allowScreenCapture ? .readOnly : .none
            bw.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
            bw.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            let bv = OverlaySKView(frame: CGRect(origin: .zero, size: frame.size))
            bv.allowsTransparency = true
            bv.preferredFramesPerSecond = fps
            bv.ignoresSiblingOrder = true
            bw.contentView = bv
            bw.setFrame(frame, display: false)
            let bs = SKScene(size: frame.size)
            bs.scaleMode = .resizeFill
            bs.backgroundColor = .clear
            bv.presentScene(bs)
            backdropWindow = bw
            backdropView = bv
            backdropScene = bs
            scene.backdropRoot = bs
        } else {
            backdropWindow = nil
            backdropView = nil
            backdropScene = nil
        }
    }

    func setPreferredFPS(_ fps: Int) {
        view.preferredFramesPerSecond = fps
        backdropView?.preferredFramesPerSecond = fps
    }

    func setSharingType(_ type: NSWindow.SharingType) {
        window.sharingType = type
        backdropWindow?.sharingType = type
    }

    func syncFrame() {
        window.setFrame(scene.desktopFrame, display: true)
        backdropWindow?.setFrame(scene.desktopFrame, display: true)
    }

    func setActive(_ active: Bool) {
        if active {
            if let bw = backdropWindow, !bw.isVisible { bw.orderFrontRegardless() }
            backdropView?.isPaused = false
            backdropScene?.isPaused = false
            if !window.isVisible { window.orderFrontRegardless() }
            view.isPaused = false
            scene.isPaused = false
        } else {
            scene.cancelInteractions()
            scene.isPaused = true
            view.isPaused = true
            window.orderOut(nil)
            backdropScene?.isPaused = true
            backdropView?.isPaused = true
            backdropWindow?.orderOut(nil)
        }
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
        backdropView?.isPaused = true
        backdropWindow?.orderOut(nil)
        backdropView?.presentScene(nil)
        backdropWindow?.close()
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
        WindowSnapshots.shared.invalidate()
        let screens = selectedScreens
        guard !screens.isEmpty else { return }
        let previous = overlays
        previous.forEach { $0.scene.cancelCompanionDrag(); $0.retire() }
        overlays = screens.map { DesktopOverlay(screen: $0, fps: targetFrameRate()) }
        // 分辨率变化或唤醒重建时，按显示器 ID 找回手动放置的伙伴，不依赖屏幕枚举顺序。
        for overlay in overlays {
            guard let id = overlay.displayID, let old = previous.first(where: { $0.displayID == id }) else { continue }
            overlay.scene.restorePlacedCompanions(from: old.scene)
        }
        if Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora { distributeWalkers(initial: true) }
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
        if Cfg.dockBuddyEnabled && !Cfg.buddyCounts.contains(where: { $0 > 0 }) {
            Cfg.buddyCounts = Array(repeating: 1, count: DesktopWorld.BuddyKind.allCases.count)
        }
        CompanionRoster.distribute(CompanionRoster.winterSelection, across: scenes,
                                   enabled: Cfg.dockBuddyEnabled, animated: animated)
    }

    // 总数和阵容属于整个桌面。各场景保留分到的角色，即使临时进入全屏也不会重复生成。
    func distributeWalkers(initial: Bool = false) {
        guard Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora else { return }
        let enabled = Cfg.ambientTheme.isRain ? Cfg.rainUmbrellaEnabled : Cfg.auroraBuddies
        CompanionRoster.distribute(CompanionRoster.rainSelection, across: scenes,
                                   enabled: enabled, initial: initial)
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
            overlay.setActive(render)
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
        WindowSnapshots.shared.invalidate()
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
        WindowSnapshots.shared.invalidate()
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
                overlay.syncFrame()
                if !stopRequested && !scene.hiddenForFullscreen {
                    overlay.setActive(true)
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
