import Cocoa
import SpriteKit

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: OverlayWindow!
    var scene: SnowScene!
    var statusItem: NSStatusItem!
    var statusIconView: RotatingSnowflakeView?
    var settingsPanel: SettingsPanel?
    var globalClickMonitor: Any?
    var localEventMonitor: Any?
    var statsTimer: Timer?
    var fullscreenTimer: Timer?
    var idleTimer: Timer?
    let auroraSaver = AuroraScreensaverController()
    var hiddenForFullscreen = false
    var stopRequested = false
    var pauseGeneration = 0
    private var activityToken: NSObjectProtocol?
    private var lastStatusClickT: TimeInterval = 0
    private var speedPreviewTimer: Timer?
    nonisolated static let loginLabel = "com.snowtale.desktop"

    // Dashboard controls
    private var statusBadgeLabel: NSTextField?
    private var statusDot: NSView?
    private var pausePill: PillButton?
    private var flakesStatChip: NSTextField?
    private var snowmenStatChip: NSTextField?
    private var tripsStatChip: NSTextField?

    private var winToggle: StripTogglePill?
    private var dockToggle: StripTogglePill?
    private var plowToggle: StripTogglePill?
    private var ballsToggle: StripTogglePill?

    private var trackTitleLabel: NSTextField?
    private var trackSubLabel: NSTextField?
    private var trackListStack: NSStackView?
    private var trackRowViews: [PillButton] = []
    private var playPausePill: PillButton?
    private var shufflePill: PillButton?
    private var volumeSlider: FestiveSliderView?

    private var snowfallSlider: FestiveSliderView?
    private var snowfallBadge: NSTextField?
    private var flakeSizeSlider: FestiveSliderView?
    private var flakeSizeBadge: NSTextField?
    private var windSlider: FestiveSliderView?
    private var windBadge: NSTextField?
    private var driftSlider: FestiveSliderView?
    private var driftBadge: NSTextField?
    private var rainSpeedSlider: FestiveSliderView?
    private var rainSpeedBadge: NSTextField?

    private var garlandSwitch: ToggleSwitchView?
    private var presetPills: [PresetPill] = []
    private var twinkleSlider: FestiveSliderView?
    private var twinkleBadge: NSTextField?

    private var jinglePill: PillButton?
    private var santaPill: PillButton?
    private var deerIntervalPills: [PillButton] = []
    private let reindeerOptions: [Int] = [1, 5, 10, 30]
    private var treeSwitch: ToggleSwitchView?
    private var treePlacementPills: [PillButton] = []
    private var buddySwitch: ToggleSwitchView?
    private var buddyHeaderLabel: NSTextField?
    private var buddyChips: [BuddyStepperChip] = []
    private var dockDropSwitch: ToggleSwitchView?

    private var plowStylePills: [PresetPill] = []
    private var plowPreviewPill: PillButton?
    private var plowSpeedSlider: FestiveSliderView?
    private var plowSpeedBadge: NSTextField?
    private var sweepIntervalPills: [PillButton] = []
    private let sweepOptions: [Int] = [1, 3, 5, 10]
    private var fullscreenAvoidPill: PillButton?

    private var axPill: PillButton?
    private var tipLabel: NSTextField?
    private var batteryPill: PillButton?
    private var loginPill: PillButton?
    private var saverIdlePill: PillButton?

    // 可扩展桌面世界与雨日童话控件
    private var panelBackdrop: PanelBackdropView?
    private var panelSnowOverlay: PanelSnowOverlayView?
    private var heroTitleLabel: NSTextField?
    private var chipRowView: NSView?
    private var themePills: [PillButton] = []
    private var focusFadePill: PillButton?
    private var winActBtn: ActionStripButton?
    private var dockActBtn: ActionStripButton?
    private var plowActBtn: ActionStripButton?
    private var ballsActBtn: ActionStripButton?
    private var pairGridView: NSView?
    private var driftRowView: NSView?
    private var rainSpeedRowView: NSView?
    private var saverBtnView: NSView?
    private var musicCardView: NSView?
    private var partyCardView: NSView?
    private var rainStudioCardView: NSView?
    private var rainSoundSwitch: ToggleSwitchView?
    private var rainVolumeSlider: FestiveSliderView?
    private var rainLightningPill: PillButton?
    private var rainUmbrellaCountLabel: NSTextField?
    private var rainUmbrellaSwitch: ToggleSwitchView?
    private var rainIdleFloodSwitch: ToggleSwitchView?
    private var rainFloodPills: [PillButton] = []
    private let rainFloodOptions: [Int] = [0, 15, 20, 45, 90]
    private var rainFloodPreviewPill: PillButton?
    private var rainWindowFlowRowView: NSView?
    private var rainWindowFlowSwitch: ToggleSwitchView?
    private var rainDockRowView: NSView?
    private var rainDockSwitch: ToggleSwitchView?
    private var rainSurfaceCardView: NSView?
    private var plowCardView: NSView?
    private var garlandCardView: NSView?
    private var garlandHeaderView: NSView?
    private var garlandPresetsView: NSView?
    private var garlandTwinkleView: NSView?
    private var dockDropRowView: NSView?
    private var weatherTitleLabel: NSTextField?
    private var intensityTitleLabel: NSTextField?
    private var intensityLeftHint: NSTextField?
    private var intensityRightHint: NSTextField?
    private var sizeTitleLabel: NSTextField?
    private var sizeLeftHint: NSTextField?
    private var sizeRightHint: NSTextField?
    private var depthTitleLabel: NSTextField?
    private var depthLeftHint: NSTextField?
    private var depthRightHint: NSTextField?

    nonisolated var loginPlistURL: URL {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
        return dir.appendingPathComponent("\(AppDelegate.loginLabel).plist")
    }

    nonisolated func loginEnabled() -> Bool {
        FileManager.default.fileExists(atPath: loginPlistURL.path)
    }

    nonisolated func setLogin(_ on: Bool) {
        let fm = FileManager.default
        let plist = loginPlistURL
        if on {
            try? fm.createDirectory(at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
            var exe = Bundle.main.executablePath ?? ""
            if exe.hasPrefix("/Volumes/") {
                let sysAppExe = "/Applications/SnowTale.app/Contents/MacOS/WinterIsComing"
                let userAppExe = fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications/SnowTale.app/Contents/MacOS/WinterIsComing").path
                if fm.isExecutableFile(atPath: sysAppExe) { exe = sysAppExe }
                else if fm.isExecutableFile(atPath: userAppExe) { exe = userAppExe }
            }
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0">
            <dict>
            	<key>Label</key>
            	<string>\(AppDelegate.loginLabel)</string>
            	<key>ProgramArguments</key>
            	<array>
            		<string>\(xmlEscaped(exe))</string>
            	</array>
            	<key>RunAtLoad</key>
            	<true/>
            	<key>KeepAlive</key>
            	<false/>
            	<key>LimitLoadToSessionType</key>
            	<string>Aqua</string>
            </dict>
            </plist>
            """
            try? xml.write(to: plist, atomically: true, encoding: .utf8)
            launchctl(["enable", "gui/\(getuid())/\(AppDelegate.loginLabel)"])
            launchctl(["bootstrap", "gui/\(getuid())", plist.path])
        } else {
            launchctl(["disable", "gui/\(getuid())/\(AppDelegate.loginLabel)"])
            try? fm.removeItem(at: plist)
        }
    }

    nonisolated func xmlEscaped(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    nonisolated func launchctl(_ args: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run(); p.waitUntilExit() } catch {}
    }

    private func targetFrameRate() -> Int {
        Cfg.saveBattery ? 30 : 60
    }

    private func syncAppNapAssertion(active: Bool) {
        if active {
            if activityToken == nil {
                activityToken = ProcessInfo.processInfo.beginActivity(
                    options: [.userInitiatedAllowingIdleSystemSleep],
                    reason: "SnowTale desktop weather overlay")
            }
        } else if let token = activityToken {
            ProcessInfo.processInfo.endActivity(token)
            activityToken = nil
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Cfg.loadAmbientPrefs()
        guard let screen = NSScreen.screens.first else { return }
        window = OverlayWindow(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                               backing: .buffered, defer: false)
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.sharingType = Cfg.allowScreenCapture ? .readOnly : .none
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        let view = OverlaySKView(frame: NSRect(origin: .zero, size: screen.frame.size))
        view.allowsTransparency = true
        view.preferredFramesPerSecond = targetFrameRate()
        view.ignoresSiblingOrder = true
        scene = SnowScene(size: screen.frame.size)
        scene.scaleMode = .resizeFill
        scene.onFullscreenChange = { [weak self] isFS in
            self?.handleFullscreenState(isFS)
        }
        scene.onDockStatusChange = { [weak self] in
            if self?.settingsShown == true { self?.refreshSettingsView() }
        }
        scene.onAmbientStatusChange = { [weak self] in
            if self?.settingsShown == true { self?.refreshAmbientUI() }
        }
        view.presentScene(scene)
        window.contentView = view
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()

        HolidayPlayer.shared.onStateChange = { [weak self] in
            if self?.settingsShown == true { self?.refreshMusicUI() }
        }

        setupStatusItem()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)

        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            ws.addObserver(self, selector: #selector(suspendRendering), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification, NSWorkspace.didWakeNotification] {
            ws.addObserver(self, selector: #selector(resumeRendering), name: name, object: nil)
        }
        ws.addObserver(self, selector: #selector(spaceChanged),
                       name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        syncAppNapAssertion(active: true)
        idleTimer = Timer.scheduledTimer(timeInterval: 5.0, target: self, selector: #selector(checkIdleScreensaver), userInfo: nil, repeats: true)
    }

    @objc func checkIdleScreensaver() {
        guard Cfg.screensaverIdleSeconds > 0, !auroraSaver.isActive else { return }
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
        if idle >= Double(Cfg.screensaverIdleSeconds) {
            closeSettings()
            auroraSaver.start()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        syncAppNapAssertion(active: false)
        Cfg.saveAmbientPrefs()
        RainAudioEngine.shared.stop()
        auroraSaver.stop()
        Stats.shared.flush()
    }

    @objc func spaceChanged() {
        scene.noteSpaceChange()
        scene.dockAcc = 1.0
        guard !scene.isPaused, !stopRequested, !hiddenForFullscreen else { return }
        window.orderFrontRegardless()
        (window.contentView as? SKView)?.isPaused = false
        refreshStatusTitle()
    }

    @objc func suspendRendering() {
        syncAppNapAssertion(active: false)
        (window.contentView as? SKView)?.isPaused = true
    }

    @objc func resumeRendering() {
        guard !scene.isPaused, !stopRequested, !hiddenForFullscreen else { return }
        syncAppNapAssertion(active: true)
        window.orderFrontRegardless()
        (window.contentView as? SKView)?.isPaused = false
        refreshStatusTitle()
    }

    func handleFullscreenState(_ isFullscreen: Bool) {
        if !Cfg.showOverFullscreen && isFullscreen && !stopRequested {
            guard !hiddenForFullscreen else { return }
            hiddenForFullscreen = true
            (window.contentView as? SKView)?.isPaused = true
            window.orderOut(nil)
            startFullscreenMonitor()
            refreshStatusTitle()
            if settingsShown { refreshSettingsView() }
        } else if (!isFullscreen || Cfg.showOverFullscreen) && hiddenForFullscreen {
            hiddenForFullscreen = false
            stopFullscreenMonitor()
            if !stopRequested {
                scene.isPaused = false
                (window.contentView as? SKView)?.isPaused = false
                window.orderFrontRegardless()
            }
            refreshStatusTitle()
            if settingsShown { refreshSettingsView() }
        }
    }

    func startFullscreenMonitor() {
        fullscreenTimer?.invalidate()
        fullscreenTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                let fs = self.detectFullscreenWindow()
                if !fs || Cfg.showOverFullscreen {
                    self.handleFullscreenState(fs)
                }
            }
        }
    }

    func stopFullscreenMonitor() {
        fullscreenTimer?.invalidate()
        fullscreenTimer = nil
    }

    func detectFullscreenWindow() -> Bool {
        let myDisplay = CGDisplayBounds(CGMainDisplayID())
        let myPID = getpid()
        let autoHideDock = DockTracker.isAutoHideEnabled()
        guard let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        var menuBarVisible = false
        var dockWindowOnScreen = false
        for w in info {
            guard let layerN = w[kCGWindowLayer as String] as? NSNumber,
                  let bd = w[kCGWindowBounds as String] as? NSDictionary,
                  let b = CGRect(dictionaryRepresentation: bd as CFDictionary) else { continue }
            let onscreen = (w[kCGWindowIsOnscreen as String] as? Bool) ?? true
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            let owner = (w[kCGWindowOwnerName as String] as? String) ?? ""
            let layer = layerN.intValue
            if onscreen && layer == 24 && alpha >= 0.5 && owner == "Window Server" && b.intersects(myDisplay) && b.minY <= myDisplay.minY + 2 {
                menuBarVisible = true
            } else if onscreen && layer == 20 && (owner == "Dock" || owner == "程序坞") && b.intersects(myDisplay) {
                dockWindowOnScreen = true
            }
        }
        let notchSafeTop = max(56.0, myDisplay.height * 0.055)
        for w in info {
            guard let layerN = w[kCGWindowLayer as String] as? NSNumber, layerN.intValue == 0,
                  let pidN = w[kCGWindowOwnerPID as String] as? NSNumber, pidN.int32Value != myPID,
                  let bd = w[kCGWindowBounds as String] as? NSDictionary,
                  let b = CGRect(dictionaryRepresentation: bd as CFDictionary) else { continue }
            if let onscreen = w[kCGWindowIsOnscreen as String] as? Bool, !onscreen { continue }
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            if alpha < 0.05 { continue }
            let reachesBottom = b.maxY >= myDisplay.maxY - 2.0
            let reachesTop = (b.minY - myDisplay.minY) <= notchSafeTop
            let isNativeFS = b.intersects(myDisplay) && b.width >= myDisplay.width * 0.99 && reachesBottom && reachesTop
                && (b.height >= myDisplay.height * 0.99 || !autoHideDock || !dockWindowOnScreen || !menuBarVisible)
            if isNativeFS {
                let app = NSRunningApplication(processIdentifier: pidN.int32Value)
                let bid = app?.bundleIdentifier ?? ""
                let owner = (w[kCGWindowOwnerName as String] as? String) ?? ""
                let isDesktopShell = ((bid == "com.apple.finder" || owner == "Finder" || owner == "访达") && menuBarVisible && dockWindowOnScreen)
                    || bid == "com.apple.dock" || bid.contains("wallpaper") || bid == "com.apple.WindowManager"
                    || bid == "com.apple.screencaptureui" || bid.lowercased().contains("quicklook")
                    || owner == "Dock" || owner == "程序坞" || owner == "Wallpaper"
                if !isDesktopShell && (app?.activationPolicy == .regular || app == nil) { return true }
            }
        }
        return false
    }

    // MARK: - 菜单栏图标与设置面板

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: 26)
        if let btn = statusItem.button {
            btn.title = ""
            btn.target = self
            btn.action = #selector(statusClicked)
            btn.sendAction(on: [.leftMouseDown, .rightMouseDown])
            let icon = RotatingSnowflakeView(frame: btn.bounds)
            icon.autoresizingMask = [.width, .height]
            btn.addSubview(icon)
            statusIconView = icon
        }
        refreshStatusTitle()

        let content = buildSettingsView()
        content.layoutSubtreeIfNeeded()
        let size = content.fittingSize

        let p = SettingsPanel(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
        p.hidesOnDeactivate = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.isReleasedWhenClosed = false
        p.animationBehavior = .none
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        p.contentView = content
        settingsPanel = p
        installDismissMonitors()
    }

    var settingsShown: Bool { settingsPanel?.isVisible == true }

    func isPointOverSettings(_ pt: NSPoint) -> Bool {
        guard let p = settingsPanel, p.isVisible else { return false }
        return p.frame.contains(pt)
    }

    @objc func statusClicked() {
        let now = CACurrentMediaTime()
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseDown
        let isDoubleClick = (event?.clickCount ?? 1) >= 2 || (now - lastStatusClickT) < max(0.48, NSEvent.doubleClickInterval)
        if isRightClick || isDoubleClick {
            lastStatusClickT = 0
            closeSettings()
            showStatusQuickMenu()
            return
        }
        lastStatusClickT = now
        if settingsShown { closeSettings() } else { openSettings() }
    }

    func showStatusQuickMenu() {
        let menu = NSMenu()
        let pauseItem = NSMenuItem(title: stopRequested ? "▶ 继续" : "⏸ 暂停", action: #selector(togglePause), keyEquivalent: "")
        pauseItem.target = self
        menu.addItem(pauseItem)

        let focusItem = NSMenuItem(title: Cfg.focusAutoFade ? "✓ 🧘 专注淡出（打字隐退）" : "🧘 专注淡出（打字隐退）",
                                   action: #selector(toggleFocusFadeAction), keyEquivalent: "")
        focusItem.target = self
        menu.addItem(focusItem)

        let captureItem = NSMenuItem(title: Cfg.allowScreenCapture ? "✓ 📸 允许截图/录屏" : "📸 允许截图/录屏",
                                     action: #selector(toggleAllowScreenCaptureAction), keyEquivalent: "")
        captureItem.target = self
        menu.addItem(captureItem)

        menu.addItem(.separator())
        for theme in AmbientTheme.allCases {
            let mark = (theme == Cfg.ambientTheme) ? "✓ " : ""
            let item = NSMenuItem(title: "\(mark)\(theme.emoji) \(theme.title)",
                                  action: #selector(selectThemeFromMenu(_:)), keyEquivalent: "")
            item.tag = theme.rawValue
            item.target = self
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出 SnowTale", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let btn = self.statusItem.button else { return }
            self.statusItem.menu = menu
            btn.performClick(nil)
            self.statusItem.menu = nil
        }
    }

    @objc func selectThemeFromMenu(_ sender: NSMenuItem) {
        if let theme = AmbientTheme(rawValue: sender.tag) {
            selectAmbientTheme(theme)
        }
    }

    @objc func toggleFocusFadeAction() {
        toggleFocusAutoFade()
    }

    @objc func toggleAllowScreenCaptureAction() {
        Cfg.allowScreenCapture.toggle()
        Cfg.saveAmbientPrefs()
        window.sharingType = Cfg.allowScreenCapture ? .readOnly : .none
    }

    func openSettings() {
        guard let p = settingsPanel, let button = statusItem.button, let bw = button.window else { return }
        refreshSettingsView()
        p.contentView?.needsLayout = true
        p.contentView?.layoutSubtreeIfNeeded()
        if let fit = p.contentView?.fittingSize {
            p.setContentSize(NSSize(width: 538, height: ceil(fit.height) + 4))
            p.contentView?.layoutSubtreeIfNeeded()
        }
        let b = bw.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = bw.screen ?? NSScreen.main
        let vis = screen?.visibleFrame ?? .zero
        let size = p.frame.size
        var x = b.midX - size.width / 2
        if vis.width > 0 { x = max(vis.minX + 6, min(x, vis.maxX - size.width - 6)) }
        var y = b.minY - 6 - size.height
        if vis.height > 0 { y = max(vis.minY + 6, y) }
        p.setFrameOrigin(NSPoint(x: round(x), y: round(y)))

        p.alphaValue = 1
        p.orderFrontRegardless()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.statusItem.button?.highlight(self.settingsShown)
        }
        statsTimer?.invalidate()
        statsTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshStatsLabels()
            }
        }
    }

    func closeSettings() {
        statsTimer?.invalidate()
        statsTimer = nil
        statusItem.button?.highlight(false)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.statusItem.button?.highlight(self.settingsShown)
        }
        guard let p = settingsPanel, p.isVisible else { return }
        p.orderOut(nil)
    }

    func installDismissMonitors() {
        removeDismissMonitors()
        let mouseDown: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseDown) { [weak self] _ in
            guard let self = self, self.settingsShown else { return }
            self.closeSettings()
        }
        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: mouseDown) { [weak self] event in
            if let self = self, self.settingsShown, let w = event.window, w === self.window {
                self.closeSettings()
            }
            return event
        }
    }

    func removeDismissMonitors() {
        if let m = globalClickMonitor { NSEvent.removeMonitor(m); globalClickMonitor = nil }
        if let m = localEventMonitor { NSEvent.removeMonitor(m); localEventMonitor = nil }
    }

    // MARK: - 原创「暖夜圣诞」Bento 面板构建

    private func sliderRow(title: String, min: Double, max: Double, value: Double,
                           leftHint: String, rightHint: String,
                           symbol: String, colors: [NSColor], iconTint: NSColor,
                           centered: Bool = false, hasSnow: Bool = false,
                           onLabels: ((NSTextField, NSTextField, NSTextField) -> Void)? = nil,
                           onChange: @escaping (Double) -> Void) -> (NSView, FestiveSliderView, NSTextField) {
        let wrap = NSStackView()
        wrap.orientation = .vertical
        wrap.alignment = .leading
        wrap.spacing = 2.5
        wrap.translatesAutoresizingMaskIntoConstraints = false

        let top = NSStackView()
        top.orientation = .horizontal
        top.alignment = .centerY
        top.translatesAutoresizingMaskIntoConstraints = false
        let name = makeLabel(title, size: 11, weight: .semibold)
        let badge = makeLabel("", size: 9.5, weight: .semibold, color: colors.last ?? PanelTheme.accentGold)
        badge.alignment = .right
        badge.wantsLayer = true
        badge.layer?.backgroundColor = (colors.last ?? PanelTheme.accentGold).withAlphaComponent(0.18).cgColor
        badge.layer?.cornerRadius = 5
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        top.addArrangedSubview(name)
        top.addArrangedSubview(spacer)
        top.addArrangedSubview(badge)

        let slider = FestiveSliderView(min: min, max: max, value: value, symbol: symbol,
                                       colors: colors, iconTint: iconTint,
                                       centered: centered, hasSnowInTrack: hasSnow)
        slider.onChange = onChange

        let hints = NSStackView()
        hints.orientation = .horizontal
        hints.translatesAutoresizingMaskIntoConstraints = false
        let lh = makeLabel(leftHint, size: 8.5, color: PanelTheme.subText)
        let rh = makeLabel(rightHint, size: 8.5, color: PanelTheme.subText)
        onLabels?(name, lh, rh)
        let hSpacer = NSView()
        hSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        hints.addArrangedSubview(lh)
        hints.addArrangedSubview(hSpacer)
        hints.addArrangedSubview(rh)

        wrap.addArrangedSubview(top)
        wrap.addArrangedSubview(slider)
        wrap.addArrangedSubview(hints)
        NSLayoutConstraint.activate([
            top.widthAnchor.constraint(equalTo: wrap.widthAnchor),
            slider.widthAnchor.constraint(equalTo: wrap.widthAnchor),
            hints.widthAnchor.constraint(equalTo: wrap.widthAnchor),
        ])
        return (wrap, slider, badge)
    }

    private func inlineStatChip(icon: String) -> (CardView, NSTextField) {
        let chip = CardView(radius: 9, bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                            border: PanelTheme.accentGold.withAlphaComponent(0.18))
        let ic = makeLabel(icon, size: 10)
        let num = makeLabel("0", size: 10, weight: .bold)
        let row = NSStackView(views: [ic, num])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 4
        row.edgeInsets = NSEdgeInsets(top: 3, left: 6.5, bottom: 3, right: 7.5)
        row.translatesAutoresizingMaskIntoConstraints = false
        chip.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: chip.topAnchor),
            row.bottomAnchor.constraint(equalTo: chip.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: chip.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: chip.trailingAnchor),
        ])
        return (chip, num)
    }

    func buildSettingsView() -> NSView {
        let outer = PanelBackdropView(frame: .zero)
        panelBackdrop = outer

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 8
        root.edgeInsets = NSEdgeInsets(top: 24, left: 13, bottom: 11, right: 13)
        root.translatesAutoresizingMaskIntoConstraints = false
        outer.addSubview(root)
        NSLayoutConstraint.activate([
            outer.widthAnchor.constraint(equalToConstant: 538),
            root.topAnchor.constraint(equalTo: outer.topAnchor),
            root.bottomAnchor.constraint(equalTo: outer.bottomAnchor),
            root.leadingAnchor.constraint(equalTo: outer.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: outer.trailingAnchor),
        ])

        // 1. 顶部圣诞贺卡标题栏（标题 + 统计 + 暂停/继续 + 退出）
        let heroCard = CardView(radius: 12,
                                bg: NSColor(calibratedRed: 0.16, green: 0.20, blue: 0.38, alpha: 0.88),
                                border: PanelTheme.accentGold.withAlphaComponent(0.42))
        let heroRow = NSStackView()
        heroRow.orientation = .horizontal
        heroRow.alignment = .centerY
        heroRow.spacing = 8
        heroRow.edgeInsets = NSEdgeInsets(top: 8.5, left: 11, bottom: 8.5, right: 10)
        heroRow.translatesAutoresizingMaskIntoConstraints = false
        heroCard.addSubview(heroRow)
        NSLayoutConstraint.activate([
            heroRow.topAnchor.constraint(equalTo: heroCard.topAnchor),
            heroRow.bottomAnchor.constraint(equalTo: heroCard.bottomAnchor),
            heroRow.leadingAnchor.constraint(equalTo: heroCard.leadingAnchor),
            heroRow.trailingAnchor.constraint(equalTo: heroCard.trailingAnchor),
        ])

        let titleTf = makeLabel("🎄 SnowTale", size: 15.5, weight: .bold)
        heroTitleLabel = titleTf
        let sDot = NSView()
        sDot.wantsLayer = true
        sDot.layer?.cornerRadius = 3.5
        sDot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([sDot.widthAnchor.constraint(equalToConstant: 7), sDot.heightAnchor.constraint(equalToConstant: 7)])
        statusDot = sDot
        let sLbl = makeLabel("正在飘雪", size: 10, weight: .medium, color: PanelTheme.subText)
        statusBadgeLabel = sLbl
        let statusLine = NSStackView(views: [sDot, sLbl])
        statusLine.orientation = .horizontal
        statusLine.alignment = .centerY
        statusLine.spacing = 5
        let titleCol = NSStackView(views: [titleTf, statusLine])
        titleCol.orientation = .vertical
        titleCol.alignment = .leading
        titleCol.spacing = 1.5

        let (c1, n1) = inlineStatChip(icon: "❄️")
        let (c2, n2) = inlineStatChip(icon: "⛄")
        let (c3, n3) = inlineStatChip(icon: "🚜")
        flakesStatChip = n1; snowmenStatChip = n2; tripsStatChip = n3
        let chipRow = NSStackView(views: [c1, c2, c3])
        chipRow.orientation = .horizontal
        chipRow.spacing = 5
        chipRowView = chipRow

        let pauseBtn = PillButton(title: "⏸ 暂停", size: 11, weight: .semibold,
                                  textColor: .white,
                                  bg: PanelTheme.accentRed.withAlphaComponent(0.92),
                                  activeBg: PanelTheme.accentMint.withAlphaComponent(0.92),
                                  radius: 13, height: 26)
        pauseBtn.onTap = { [weak self] in self?.togglePause() }
        pausePill = pauseBtn

        let quitBtn = PillButton(title: "✖", size: 11, weight: .bold,
                                 bg: NSColor(calibratedWhite: 1, alpha: 0.09),
                                 radius: 13, height: 26)
        quitBtn.onTap = { [weak self] in self?.quitApp() }

        let hSpacer = NSView()
        hSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        heroRow.addArrangedSubview(titleCol)
        heroRow.addArrangedSubview(chipRow)
        heroRow.addArrangedSubview(hSpacer)
        heroRow.addArrangedSubview(pauseBtn)
        heroRow.addArrangedSubview(quitBtn)
        root.addArrangedSubview(heroCard)
        heroCard.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true

        // 1B. 可扩展桌面世界切换条（冬日童话 / 雨日童话）+ 专注淡出开关
        let worldBarCard = CardView(radius: 12,
                                    bg: NSColor(calibratedRed: 0.12, green: 0.16, blue: 0.30, alpha: 0.84),
                                    border: PanelTheme.accentCyan.withAlphaComponent(0.24))
        let worldRow = NSStackView()
        worldRow.orientation = .horizontal
        worldRow.alignment = .centerY
        worldRow.spacing = 6
        worldRow.edgeInsets = NSEdgeInsets(top: 7, left: 10, bottom: 7, right: 10)
        worldRow.translatesAutoresizingMaskIntoConstraints = false
        worldBarCard.addSubview(worldRow)
        NSLayoutConstraint.activate([
            worldRow.topAnchor.constraint(equalTo: worldBarCard.topAnchor),
            worldRow.bottomAnchor.constraint(equalTo: worldBarCard.bottomAnchor),
            worldRow.leadingAnchor.constraint(equalTo: worldBarCard.leadingAnchor),
            worldRow.trailingAnchor.constraint(equalTo: worldBarCard.trailingAnchor),
        ])

        let themeLbl = makeLabel("🌍 桌面世界", size: 10.5, weight: .bold, color: PanelTheme.accentGold)
        themeLbl.setContentHuggingPriority(.required, for: .horizontal)
        worldRow.addArrangedSubview(themeLbl)

        themePills.removeAll()
        for theme in AmbientTheme.allCases {
            let p = PillButton(title: "\(theme.emoji) \(theme.title)", size: 10.5, weight: .semibold,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                               activeBg: theme.accentColor.withAlphaComponent(0.38),
                               showDot: true, radius: 10, height: 24)
            p.onTap = { [weak self] in self?.selectAmbientTheme(theme) }
            worldRow.addArrangedSubview(p)
            themePills.append(p)
        }

        let wbSpacer = NSView()
        wbSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        worldRow.addArrangedSubview(wbSpacer)

        let fsAvoidBtn = PillButton(title: "🎬 全屏避让", size: 9.8, weight: .medium,
                                    bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                                    activeBg: PanelTheme.accentCyan.withAlphaComponent(0.36),
                                    showDot: true, radius: 9.5, height: 23)
        fsAvoidBtn.toolTip = "开启后，全屏看视频或演示时自动隐藏并暂停渲染"
        fsAvoidBtn.onTap = { [weak self] in self?.toggleShowOverFullscreen() }
        fullscreenAvoidPill = fsAvoidBtn
        worldRow.addArrangedSubview(fsAvoidBtn)

        let ffBtn = PillButton(title: "🧘 专注淡出", size: 9.8, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentMint.withAlphaComponent(0.36),
                               showDot: true, radius: 9.5, height: 23)
        ffBtn.toolTip = "开启后，敲键盘打字时自动淡出，停手 2.8 秒后恢复"
        ffBtn.onTap = { [weak self] in self?.toggleFocusAutoFade() }
        focusFadePill = ffBtn
        worldRow.addArrangedSubview(ffBtn)

        root.addArrangedSubview(worldBarCard)
        worldBarCard.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true

        // 2. 四列垂直对齐开关+动作条：每列上方是开关，正下方是对应动作
        let pairGrid = NSStackView()
        pairGrid.orientation = .horizontal
        pairGrid.distribution = .fillEqually
        pairGrid.spacing = 7

        func makePairColumn(_ toggle: StripTogglePill, _ actionBtn: ActionStripButton) -> NSStackView {
            let col = NSStackView(views: [toggle, actionBtn])
            col.orientation = .vertical
            col.alignment = .centerX
            col.spacing = 5
            toggle.widthAnchor.constraint(equalTo: col.widthAnchor).isActive = true
            actionBtn.widthAnchor.constraint(equalTo: col.widthAnchor).isActive = true
            return col
        }

        let wTog = StripTogglePill(icon: "🏠", title: "窗口积雪", accent: PanelTheme.accentCyan)
        wTog.onTap = { [weak self] in self?.toggleSnowOnWindows() }
        let wAct = ActionStripButton(icon: "💨", title: "摇落积雪", accent: PanelTheme.accentCyan)
        wAct.onTap = { [weak self] in self?.shakeItOffNow() }

        let dTog = StripTogglePill(icon: "🏔️", title: "Dock 积雪", accent: PanelTheme.accentRed)
        dTog.onTap = { [weak self] in self?.toggleSnowOnDock() }
        let dAct = ActionStripButton(icon: "🌨️", title: "暴雪爆发", accent: PanelTheme.accentRed)
        dAct.onTap = { [weak self] in self?.snowBurstNow() }

        let pTog = StripTogglePill(icon: "🚜", title: "自动铲雪", accent: PanelTheme.accentGold)
        pTog.onTap = { [weak self] in self?.handleCol3Toggle() }
        let pAct = ActionStripButton(icon: "🚜", title: "立即铲雪", accent: PanelTheme.accentGold)
        pAct.onTap = { [weak self] in self?.handleCol3Action() }

        let bTog = StripTogglePill(icon: "⛄", title: "雪球雪人", accent: PanelTheme.accentMint)
        bTog.onTap = { [weak self] in self?.handleCol4Toggle() }
        let bAct = ActionStripButton(icon: "⛄", title: "堆个雪人", accent: PanelTheme.accentMint)
        bAct.onTap = { [weak self] in self?.handleCol4Action() }

        winToggle = wTog; dockToggle = dTog; plowToggle = pTog; ballsToggle = bTog
        winActBtn = wAct; dockActBtn = dAct; plowActBtn = pAct; ballsActBtn = bAct
        for col in [makePairColumn(wTog, wAct),
                    makePairColumn(dTog, dAct),
                    makePairColumn(pTog, pAct),
                    makePairColumn(bTog, bAct)] {
            pairGrid.addArrangedSubview(col)
        }
        root.addArrangedSubview(pairGrid)
        pairGrid.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true
        pairGridView = pairGrid

        // 3. 双栏主体（左 248pt：圣诞八音盒 + 圣诞派对伙伴；右 253pt：天气微调 + 铲雪车 + 彩灯全屏）
        let columns = NSStackView()
        columns.orientation = .horizontal
        columns.alignment = .top
        columns.spacing = 9
        columns.translatesAutoresizingMaskIntoConstraints = false

        // --- 左栏 (248pt) ---
        let leftCol = NSStackView()
        leftCol.orientation = .vertical
        leftCol.alignment = .leading
        leftCol.spacing = 8
        leftCol.translatesAutoresizingMaskIntoConstraints = false
        leftCol.setHuggingPriority(.required, for: .vertical)
        leftCol.widthAnchor.constraint(equalToConstant: 248).isActive = true

        // 3A. 圣诞八音盒卡片（正版 CC-BY 圣诞音乐 + 鸣谢 + 本地导入）
        let musicCard = CardView()
        let musicStack = NSStackView()
        musicStack.orientation = .vertical
        musicStack.alignment = .leading
        musicStack.spacing = 7
        musicStack.setHuggingPriority(.required, for: .vertical)
        musicStack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        musicStack.translatesAutoresizingMaskIntoConstraints = false
        musicCard.addSubview(musicStack)
        NSLayoutConstraint.activate([
            musicStack.topAnchor.constraint(equalTo: musicCard.topAnchor),
            musicStack.bottomAnchor.constraint(equalTo: musicCard.bottomAnchor),
            musicStack.leadingAnchor.constraint(equalTo: musicCard.leadingAnchor),
            musicStack.trailingAnchor.constraint(equalTo: musicCard.trailingAnchor),
        ])

        let mHeader = NSStackView()
        mHeader.orientation = .horizontal
        mHeader.alignment = .centerY
        mHeader.spacing = 5
        let mTag = makeLabel("🎵 圣诞八音盒", size: 11, weight: .bold, color: PanelTheme.accentGold)
        let addBtn = PillButton(title: "+ 本地", size: 9.5, weight: .semibold,
                                bg: PanelTheme.accentMint.withAlphaComponent(0.24),
                                radius: 8, height: 19)
        addBtn.onTap = { [weak self] in self?.importLocalMusic() }
        let mSp = NSView()
        mSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        mHeader.addArrangedSubview(mTag)
        mHeader.addArrangedSubview(mSp)
        mHeader.addArrangedSubview(addBtn)
        musicStack.addArrangedSubview(mHeader)
        mHeader.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        let tTitle = makeLabel("", size: 11.5, weight: .bold)
        let tSub = makeLabel("", size: 9.2, color: PanelTheme.subText)
        trackTitleLabel = tTitle
        trackSubLabel = tSub
        let tBox = NSStackView(views: [tTitle, tSub])
        tBox.orientation = .vertical
        tBox.alignment = .leading
        tBox.spacing = 1
        musicStack.addArrangedSubview(tBox)
        tTitle.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        let controlsRow = NSStackView()
        controlsRow.orientation = .horizontal
        controlsRow.alignment = .centerY
        controlsRow.spacing = 7
        let prevBtn = PillButton(title: "⏮", size: 10.5, weight: .bold, radius: 12, height: 24)
        prevBtn.onTap = { HolidayPlayer.shared.prevTrack() }
        let playBtn = PillButton(title: "▶", size: 11.5, weight: .bold,
                                 textColor: NSColor(calibratedWhite: 0.08, alpha: 1.0),
                                 bg: PanelTheme.accentGold,
                                 activeBg: PanelTheme.accentMint,
                                 radius: 14, height: 28)
        playBtn.onTap = { HolidayPlayer.shared.togglePlay() }
        playPausePill = playBtn
        let nextBtn = PillButton(title: "⏭", size: 10.5, weight: .bold, radius: 12, height: 24)
        nextBtn.onTap = { HolidayPlayer.shared.nextTrack() }
        let shufBtn = PillButton(title: "🔀", size: 10.5, weight: .medium,
                                 activeBg: PanelTheme.accentMint.withAlphaComponent(0.35),
                                 radius: 12, height: 24)
        shufBtn.onTap = { [weak self] in self?.toggleShuffle() }
        shufflePill = shufBtn
        let cSpL = NSView()
        cSpL.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let cSpR = NSView()
        cSpR.setContentHuggingPriority(.defaultLow, for: .horizontal)
        controlsRow.addArrangedSubview(cSpL)
        controlsRow.addArrangedSubview(prevBtn)
        controlsRow.addArrangedSubview(playBtn)
        controlsRow.addArrangedSubview(nextBtn)
        controlsRow.addArrangedSubview(shufBtn)
        controlsRow.addArrangedSubview(cSpR)
        musicStack.addArrangedSubview(controlsRow)
        controlsRow.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        let volRow = NSStackView()
        volRow.orientation = .horizontal
        volRow.alignment = .centerY
        volRow.spacing = 6
        let volLo = makeLabel("🔈", size: 10, color: PanelTheme.subText)
        let volS = FestiveSliderView(min: 0, max: 1, value: Double(HolidayPlayer.shared.volume),
                                     symbol: "music.note",
                                     colors: [PanelTheme.accentAmber, PanelTheme.accentGold],
                                     iconTint: NSColor(calibratedRed: 0.25, green: 0.16, blue: 0.04, alpha: 1))
        volS.onChange = { v in HolidayPlayer.shared.volume = Float(v) }
        volumeSlider = volS
        let volHi = makeLabel("🔊", size: 10, color: PanelTheme.subText)
        volRow.addArrangedSubview(volLo)
        volRow.addArrangedSubview(volS)
        volRow.addArrangedSubview(volHi)
        musicStack.addArrangedSubview(volRow)
        volRow.widthAnchor.constraint(equalTo: musicStack.widthAnchor, constant: -20).isActive = true

        leftCol.addArrangedSubview(musicCard)
        musicCard.widthAnchor.constraint(equalTo: leftCol.widthAnchor).isActive = true
        musicCardView = musicCard

        // 3B. 圣诞伙伴与场景装饰卡片（驯鹿 + 圣诞老人驾车 + 圣诞树 + 6 位桌面宠伙伴）
        let partyCard = CardView()
        let partyStack = NSStackView()
        partyStack.orientation = .vertical
        partyStack.alignment = .leading
        partyStack.spacing = 7.0
        partyStack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        partyStack.translatesAutoresizingMaskIntoConstraints = false
        partyStack.setHuggingPriority(.required, for: .vertical)
        partyCard.addSubview(partyStack)
        NSLayoutConstraint.activate([
            partyStack.topAnchor.constraint(equalTo: partyCard.topAnchor),
            partyStack.bottomAnchor.constraint(equalTo: partyCard.bottomAnchor),
            partyStack.leadingAnchor.constraint(equalTo: partyCard.leadingAnchor),
            partyStack.trailingAnchor.constraint(equalTo: partyCard.trailingAnchor),
        ])
        let partyTag = makeLabel("🎅 圣诞伙伴与装饰", size: 11, weight: .bold, color: PanelTheme.accentGold)
        partyTag.setContentHuggingPriority(.required, for: .vertical)
        partyStack.addArrangedSubview(partyTag)

        let deerTop = NSStackView()
        deerTop.orientation = .horizontal
        deerTop.spacing = 5
        deerTop.alignment = .centerY
        let summonSantaBtn = PillButton(title: "🎅 圣诞老人驾临", size: 10, weight: .semibold,
                                        bg: PanelTheme.accentRed.withAlphaComponent(0.85),
                                        radius: 10, height: 23)
        summonSantaBtn.onTap = { [weak self] in self?.summonSantaNow() }
        let jingleBtn = PillButton(title: "🔔 铃声", size: 9.8, weight: .medium,
                                   activeBg: PanelTheme.accentGold.withAlphaComponent(0.35),
                                   showDot: true, radius: 10, height: 23)
        jingleBtn.onTap = { [weak self] in self?.toggleJingle() }
        jinglePill = jingleBtn
        let dSpacer = NSView()
        dSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        deerTop.addArrangedSubview(summonSantaBtn)
        deerTop.addArrangedSubview(dSpacer)
        deerTop.addArrangedSubview(jingleBtn)
        partyStack.addArrangedSubview(deerTop)
        deerTop.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        // 圣诞树开关 + 增加/清除按钮
        let treeTopRow = NSStackView()
        treeTopRow.orientation = .horizontal
        treeTopRow.alignment = .centerY
        treeTopRow.spacing = 4
        let treeLbl = makeLabel("🎄 圣诞树", size: 10.5, weight: .semibold)
        let addTreeBtn = PillButton(title: "+ 加树", size: 9, weight: .semibold,
                                    bg: PanelTheme.accentMint.withAlphaComponent(0.28),
                                    radius: 7, height: 19)
        addTreeBtn.onTap = { [weak self] in self?.addTreeNow() }
        let clearTreeBtn = PillButton(title: "清除", size: 9, weight: .medium,
                                      bg: PanelTheme.accentRed.withAlphaComponent(0.26),
                                      radius: 7, height: 19)
        clearTreeBtn.onTap = { [weak self] in self?.clearTreesNow() }
        let tSp = NSView()
        tSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let tSw = ToggleSwitchView()
        tSw.onTint = PanelTheme.accentMint
        tSw.isOn = Cfg.christmasTreesEnabled
        tSw.onTap = { [weak self] in self?.toggleChristmasTrees() }
        treeSwitch = tSw
        treeTopRow.addArrangedSubview(treeLbl)
        treeTopRow.addArrangedSubview(tSp)
        treeTopRow.addArrangedSubview(addTreeBtn)
        treeTopRow.addArrangedSubview(clearTreeBtn)
        treeTopRow.addArrangedSubview(tSw)
        partyStack.addArrangedSubview(treeTopRow)
        treeTopRow.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        // 圣诞伙伴团总开关 + 6 位角色自由留/加增减胶囊（点 − 移出 / 点中切留去 / 点 + 增员）
        let pupRow = NSStackView()
        pupRow.orientation = .horizontal
        pupRow.alignment = .centerY
        pupRow.spacing = 6
        let totalB = Cfg.buddyCounts.reduce(0, +)
        let pupT1 = makeLabel("🐾 圣诞伙伴团（\(totalB)位）", size: 10.5, weight: .semibold)
        buddyHeaderLabel = pupT1
        let pupT2 = makeLabel("点 −/+ 选留加，拖拽甩飞开伞/吸侧壁", size: 8.5, color: PanelTheme.subText)
        let pupTextCol = NSStackView(views: [pupT1, pupT2])
        pupTextCol.orientation = .vertical
        pupTextCol.alignment = .leading
        pupTextCol.spacing = 1
        let pupSw = ToggleSwitchView()
        pupSw.onTint = PanelTheme.accentGold
        pupSw.isOn = Cfg.dockBuddyEnabled
        pupSw.onTap = { [weak self] in self?.toggleDockBuddy() }
        buddySwitch = pupSw
        let pupSp = NSView()
        pupSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        pupRow.addArrangedSubview(pupTextCol)
        pupRow.addArrangedSubview(pupSp)
        pupRow.addArrangedSubview(pupSw)
        partyStack.addArrangedSubview(pupRow)
        pupRow.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        let buddyRowsStack = NSStackView()
        buddyRowsStack.orientation = .vertical
        buddyRowsStack.spacing = 4
        buddyRowsStack.alignment = .leading
        buddyChips.removeAll()
        let buddyGroups: [[(SnowScene.BuddyKind, String)]] = [
            [(.puppy, "🐶"), (.penguin, "🐧"), (.reindeer, "🦌")],
            [(.gingerbread, "🧁"), (.polarBear, "🐻‍❄️"), (.elf, "🧝")],
        ]
        for group in buddyGroups {
            let row = NSStackView()
            row.orientation = .horizontal
            row.distribution = .fillEqually
            row.spacing = 4
            for (kind, emoji) in group {
                let cnt = Cfg.buddyCounts.indices.contains(kind.rawValue) ? Cfg.buddyCounts[kind.rawValue] : 1
                let chip = BuddyStepperChip(icon: emoji, count: cnt)
                chip.onDelta = { [weak self] delta in self?.adjustBuddy(kind, delta: delta) }
                row.addArrangedSubview(chip)
                buddyChips.append(chip)
            }
            buddyRowsStack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: buddyRowsStack.widthAnchor).isActive = true
        }
        partyStack.addArrangedSubview(buddyRowsStack)
        buddyRowsStack.widthAnchor.constraint(equalTo: partyStack.widthAnchor, constant: -20).isActive = true

        leftCol.addArrangedSubview(partyCard)
        partyCard.widthAnchor.constraint(equalTo: leftCol.widthAnchor).isActive = true
        partyCardView = partyCard

        // 3B-alt. 雨日童话专属卡片（窗外雨声合成器 + 远雷闪电 + 撑伞伙伴 + 空闲涨水游鱼）
        let rainCard = CardView()
        let rainStack = NSStackView()
        rainStack.orientation = .vertical
        rainStack.alignment = .leading
        rainStack.spacing = 8.0
        rainStack.edgeInsets = NSEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        rainStack.translatesAutoresizingMaskIntoConstraints = false
        rainStack.setHuggingPriority(.required, for: .vertical)
        rainCard.addSubview(rainStack)
        NSLayoutConstraint.activate([
            rainStack.topAnchor.constraint(equalTo: rainCard.topAnchor),
            rainStack.bottomAnchor.constraint(equalTo: rainCard.bottomAnchor),
            rainStack.leadingAnchor.constraint(equalTo: rainCard.leadingAnchor),
            rainStack.trailingAnchor.constraint(equalTo: rainCard.trailingAnchor),
        ])

        // 窗外雨声与雷鸣
        let rsHeader = NSStackView()
        rsHeader.orientation = .horizontal
        rsHeader.alignment = .centerY
        let rsTitle = makeLabel("🎧 窗外雨声与远雷", size: 11, weight: .bold, color: PanelTheme.accentCyan)
        let rsSp = NSView(); rsSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let rsSw = ToggleSwitchView()
        rsSw.onTint = PanelTheme.accentCyan
        rsSw.setSymbol("speaker.wave.2.fill")
        rsSw.isOn = Cfg.rainAudioEnabled
        rsSw.onTap = { [weak self] in self?.toggleRainAudio() }
        rainSoundSwitch = rsSw
        rsHeader.addArrangedSubview(rsTitle)
        rsHeader.addArrangedSubview(rsSp)
        rsHeader.addArrangedSubview(rsSw)
        rainStack.addArrangedSubview(rsHeader)
        rsHeader.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let rsSub = makeLabel("实时算法合成雨声，随雨势强弱自然变化", size: 8.8, color: PanelTheme.subText)
        rainStack.addArrangedSubview(rsSub)

        let rVolRow = NSStackView()
        rVolRow.orientation = .horizontal
        rVolRow.alignment = .centerY
        rVolRow.spacing = 6
        let rVolLo = makeLabel("🔈", size: 10, color: PanelTheme.subText)
        let rVolS = FestiveSliderView(min: 0, max: 1, value: Double(Cfg.rainAudioVolume),
                                      symbol: "cloud.rain.fill",
                                      colors: [PanelTheme.accentCyan, PanelTheme.accentMint],
                                      iconTint: NSColor(calibratedRed: 0.08, green: 0.34, blue: 0.56, alpha: 1))
        rVolS.onChange = { [weak self] v in self?.applyRainAudioVolume(v) }
        rainVolumeSlider = rVolS
        let rVolHi = makeLabel("🔊", size: 10, color: PanelTheme.subText)
        rVolRow.addArrangedSubview(rVolLo)
        rVolRow.addArrangedSubview(rVolS)
        rVolRow.addArrangedSubview(rVolHi)
        rainStack.addArrangedSubview(rVolRow)
        rVolRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let thunderRow = NSStackView()
        thunderRow.orientation = .horizontal
        thunderRow.alignment = .centerY
        thunderRow.spacing = 5
        let boltNowBtn = PillButton(title: "⚡ 闪电", size: 9.8, weight: .semibold,
                                    bg: PanelTheme.accentGold.withAlphaComponent(0.28),
                                    radius: 9, height: 23)
        boltNowBtn.onTap = { [weak self] in self?.triggerLightningNow() }
        let downpourBtn = PillButton(title: "🌧️ 倾盆阵雨", size: 9.8, weight: .semibold,
                                     bg: PanelTheme.accentCyan.withAlphaComponent(0.26),
                                     radius: 9, height: 23)
        downpourBtn.onTap = { [weak self] in self?.snowBurstNow() }
        let autoBoltBtn = PillButton(title: "⛈️ 自动闪", size: 9.5, weight: .medium,
                                     bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                                     activeBg: PanelTheme.accentCyan.withAlphaComponent(0.36),
                                     showDot: true, radius: 9, height: 23)
        autoBoltBtn.onTap = { [weak self] in self?.toggleRainLightning() }
        rainLightningPill = autoBoltBtn
        let thSp = NSView(); thSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        thunderRow.addArrangedSubview(boltNowBtn)
        thunderRow.addArrangedSubview(downpourBtn)
        thunderRow.addArrangedSubview(thSp)
        thunderRow.addArrangedSubview(autoBoltBtn)
        rainStack.addArrangedSubview(thunderRow)
        thunderRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        // 撑伞小伙伴总开关 + 数量调节（一键开关，不再强行常驻）
        let umbRow = NSStackView()
        umbRow.orientation = .horizontal
        umbRow.alignment = .centerY
        umbRow.spacing = 4.5
        let umbLbl = makeLabel("🌂 撑伞伙伴（3位）", size: 10.2, weight: .semibold)
        rainUmbrellaCountLabel = umbLbl
        let umbSp = NSView(); umbSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let umbMinus = PillButton(title: "−", size: 10.5, weight: .bold, bg: NSColor(calibratedWhite: 1, alpha: 0.08), radius: 7, height: 20)
        umbMinus.onTap = { [weak self] in self?.adjustUmbrellaCount(-1) }
        let umbPlus = PillButton(title: "+", size: 10.5, weight: .bold, bg: PanelTheme.accentCyan.withAlphaComponent(0.32), radius: 7, height: 20)
        umbPlus.onTap = { [weak self] in self?.adjustUmbrellaCount(1) }
        let umbSw = ToggleSwitchView()
        umbSw.onTint = PanelTheme.accentGold
        umbSw.setSymbol("umbrella.fill")
        umbSw.isOn = Cfg.rainUmbrellaEnabled
        umbSw.onTap = { [weak self] in self?.toggleRainUmbrellas() }
        rainUmbrellaSwitch = umbSw
        umbRow.addArrangedSubview(umbLbl)
        umbRow.addArrangedSubview(umbSp)
        umbRow.addArrangedSubview(umbMinus)
        umbRow.addArrangedSubview(umbPlus)
        umbRow.addArrangedSubview(umbSw)
        rainStack.addArrangedSubview(umbRow)
        umbRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let umbHint = makeLabel("8款吉卜力伙伴 · 点击互动 · 拖起滑翔", size: 8.6, color: PanelTheme.subText)
        rainStack.addArrangedSubview(umbHint)

        // 底部水洼与空闲涨水总开关（关闭即彻底隐藏底部水面，不强行常驻）
        let floodHeader = NSStackView()
        floodHeader.orientation = .horizontal
        floodHeader.alignment = .centerY
        let flTitle = makeLabel("🌊 底部水洼与空闲涨水", size: 10.2, weight: .semibold)
        let flSw = ToggleSwitchView()
        flSw.onTint = PanelTheme.accentMint
        flSw.setSymbol("drop.fill")
        flSw.isOn = Cfg.rainIdleFloodEnabled
        flSw.onTap = { [weak self] in self?.toggleRainIdleFlood() }
        rainIdleFloodSwitch = flSw
        let flHSp = NSView(); flHSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        floodHeader.addArrangedSubview(flTitle)
        floodHeader.addArrangedSubview(flHSp)
        floodHeader.addArrangedSubview(flSw)
        rainStack.addArrangedSubview(floodHeader)
        floodHeader.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let floodIntRow = NSStackView()
        floodIntRow.orientation = .horizontal
        floodIntRow.alignment = .centerY
        floodIntRow.spacing = 4
        let flLbl = makeLabel("涨潮", size: 9.2, color: PanelTheme.subText)
        flLbl.setContentHuggingPriority(.required, for: .horizontal)
        floodIntRow.addArrangedSubview(flLbl)
        let flPills = NSStackView()
        flPills.orientation = .horizontal
        flPills.distribution = .fillProportionally
        flPills.spacing = 3
        rainFloodPills.removeAll()
        for (idx, secs) in rainFloodOptions.enumerated() {
            let title = secs == 0 ? "不涨潮" : "\(secs)秒"
            let p = PillButton(title: title, size: 8.8, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentCyan.withAlphaComponent(0.42),
                               radius: 7, height: 19, padX: 5)
            p.onTap = { [weak self] in self?.selectRainFloodSeconds(idx) }
            flPills.addArrangedSubview(p)
            rainFloodPills.append(p)
        }
        floodIntRow.addArrangedSubview(flPills)
        rainStack.addArrangedSubview(floodIntRow)
        floodIntRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let floodBtn = PillButton(title: "🌊 体验涨水游鱼（再点退潮）", size: 10, weight: .semibold,
                                  bg: PanelTheme.accentCyan.withAlphaComponent(0.24),
                                  activeBg: PanelTheme.accentMint.withAlphaComponent(0.42),
                                  showDot: true, radius: 9, height: 24)
        floodBtn.onTap = { [weak self] in self?.toggleRainFloodPreview() }
        rainFloodPreviewPill = floodBtn
        rainStack.addArrangedSubview(floodBtn)
        floodBtn.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        leftCol.addArrangedSubview(rainCard)
        rainCard.widthAnchor.constraint(equalTo: leftCol.widthAnchor).isActive = true
        rainStudioCardView = rainCard

        // --- 右栏 (253pt)：天气微调 + 顶部彩灯/雨日落点 ---
        let rightCol = NSStackView()
        rightCol.orientation = .vertical
        rightCol.alignment = .leading
        rightCol.spacing = 8
        rightCol.translatesAutoresizingMaskIntoConstraints = false
        rightCol.setHuggingPriority(.required, for: .vertical)
        rightCol.widthAnchor.constraint(equalToConstant: 253).isActive = true

        let weatherCard = CardView()
        let weatherStack = NSStackView()
        weatherStack.orientation = .vertical
        weatherStack.alignment = .leading
        weatherStack.spacing = 6.5
        weatherStack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        weatherStack.translatesAutoresizingMaskIntoConstraints = false
        weatherStack.setHuggingPriority(.required, for: .vertical)
        weatherCard.addSubview(weatherStack)
        NSLayoutConstraint.activate([
            weatherStack.topAnchor.constraint(equalTo: weatherCard.topAnchor),
            weatherStack.bottomAnchor.constraint(equalTo: weatherCard.bottomAnchor),
            weatherStack.leadingAnchor.constraint(equalTo: weatherCard.leadingAnchor),
            weatherStack.trailingAnchor.constraint(equalTo: weatherCard.trailingAnchor),
        ])
        let wTitleLbl = makeLabel("🌨️ 天气微调", size: 11, weight: .bold, color: PanelTheme.accentGold)
        weatherTitleLabel = wTitleLbl
        weatherStack.addArrangedSubview(wTitleLbl)

        let (rsRow, rsSlider, rsBadge) = sliderRow(
            title: "雨滴速度", min: 0.35, max: 1.80, value: Double(Cfg.rainFallSpeed),
            leftHint: "缓落", rightHint: "疾驰",
            symbol: "gauge.with.needle.fill",
            colors: [PanelTheme.accentCyan, PanelTheme.accentMint],
            iconTint: NSColor(calibratedRed: 0.08, green: 0.36, blue: 0.56, alpha: 1)
        ) { [weak self] v in self?.applyRainSpeed(v) }
        rainSpeedSlider = rsSlider; rainSpeedBadge = rsBadge
        weatherStack.addArrangedSubview(rsRow)
        rainSpeedRowView = rsRow

        let (sfRow, sfSlider, sfBadge) = sliderRow(
            title: "下雪强度", min: 40, max: 950, value: Double(Cfg.targetFlakes),
            leftHint: "微雪", rightHint: "暴雪",
            symbol: "snowflake",
            colors: [NSColor(calibratedRed: 0.36, green: 0.68, blue: 0.90, alpha: 1),
                     NSColor(calibratedRed: 0.78, green: 0.90, blue: 0.98, alpha: 1)],
            iconTint: NSColor(calibratedRed: 0.14, green: 0.34, blue: 0.68, alpha: 1),
            hasSnow: true,
            onLabels: { [weak self] t, l, r in
                self?.intensityTitleLabel = t
                self?.intensityLeftHint = l
                self?.intensityRightHint = r
            }
        ) { [weak self] v in self?.applySnowfall(v) }
        snowfallSlider = sfSlider; snowfallBadge = sfBadge
        weatherStack.addArrangedSubview(sfRow)

        let (fszRow, fszSlider, fszBadge) = sliderRow(
            title: "雪花大小", min: 0.55, max: 1.65, value: Double(Cfg.flakeSizeScale),
            leftHint: "细雪", rightHint: "鹅毛",
            symbol: "circle.hexagongrid.fill",
            colors: [PanelTheme.accentViolet, PanelTheme.accentCyan],
            iconTint: NSColor(calibratedRed: 0.22, green: 0.26, blue: 0.64, alpha: 1),
            onLabels: { [weak self] t, l, r in
                self?.sizeTitleLabel = t
                self?.sizeLeftHint = l
                self?.sizeRightHint = r
            }
        ) { [weak self] v in self?.applyFlakeSize(v) }
        flakeSizeSlider = fszSlider; flakeSizeBadge = fszBadge
        weatherStack.addArrangedSubview(fszRow)

        let (wdRow, wdSlider, wdBadge) = sliderRow(
            title: "风力风向", min: -1.0, max: 1.0, value: Double(Cfg.windBias),
            leftHint: "← 左风", rightHint: "右风 →",
            symbol: "wind",
            colors: [PanelTheme.accentMint, PanelTheme.accentCyan],
            iconTint: NSColor(calibratedRed: 0.08, green: 0.42, blue: 0.52, alpha: 1),
            centered: true
        ) { [weak self] v in self?.applyWind(v) }
        windSlider = wdSlider; windBadge = wdBadge
        weatherStack.addArrangedSubview(wdRow)

        let (ddRow, ddSlider, ddBadge) = sliderRow(
            title: "积雪厚度", min: 10, max: 48, value: Double(Cfg.driftDepth),
            leftHint: "薄霜", rightHint: "深雪",
            symbol: "mountain.2.fill",
            colors: [NSColor(calibratedRed: 0.62, green: 0.80, blue: 0.96, alpha: 1), .white],
            iconTint: NSColor(calibratedRed: 0.14, green: 0.30, blue: 0.60, alpha: 1),
            onLabels: { [weak self] t, l, r in
                self?.depthTitleLabel = t
                self?.depthLeftHint = l
                self?.depthRightHint = r
            }
        ) { [weak self] v in self?.applyDrift(v) }
        driftSlider = ddSlider; driftBadge = ddBadge
        weatherStack.addArrangedSubview(ddRow)
        driftRowView = ddRow

        for r in [rsRow, sfRow, fszRow, wdRow, ddRow] {
            r.widthAnchor.constraint(equalTo: weatherStack.widthAnchor, constant: -20).isActive = true
        }
        rightCol.addArrangedSubview(weatherCard)
        weatherCard.widthAnchor.constraint(equalTo: rightCol.widthAnchor).isActive = true

        // 铲雪小推车自定义卡片（4 款圣诞涂装 + 推车速度 + 清扫间隔）
        let plowCard = CardView()
        let plowStack = NSStackView()
        plowStack.orientation = .vertical
        plowStack.alignment = .leading
        plowStack.spacing = 6.5
        plowStack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        plowStack.translatesAutoresizingMaskIntoConstraints = false
        plowCard.addSubview(plowStack)
        NSLayoutConstraint.activate([
            plowStack.topAnchor.constraint(equalTo: plowCard.topAnchor),
            plowStack.bottomAnchor.constraint(equalTo: plowCard.bottomAnchor),
            plowStack.leadingAnchor.constraint(equalTo: plowCard.leadingAnchor),
            plowStack.trailingAnchor.constraint(equalTo: plowCard.trailingAnchor),
        ])
        let plowHeader = NSStackView()
        plowHeader.orientation = .horizontal
        plowHeader.alignment = .centerY
        let plowTitle = makeLabel("🚜 铲雪车涂装与速度", size: 11, weight: .bold, color: PanelTheme.accentGold)
        let previewBtn = PillButton(title: "调配实时出车", size: 9.2, weight: .medium,
                                    activeBg: PanelTheme.accentMint.withAlphaComponent(0.28),
                                    showDot: true, radius: 8, height: 19)
        previewBtn.onTap = { [weak self] in self?.togglePlowLivePreview() }
        plowPreviewPill = previewBtn
        let plSp = NSView()
        plSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        plowHeader.addArrangedSubview(plowTitle)
        plowHeader.addArrangedSubview(plSp)
        plowHeader.addArrangedSubview(previewBtn)
        plowStack.addArrangedSubview(plowHeader)
        plowHeader.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        let plowStylesRow = NSStackView()
        plowStylesRow.orientation = .horizontal
        plowStylesRow.distribution = .fillEqually
        plowStylesRow.spacing = 5
        let plowDefs: [(String, [NSColor], NSColor)] = [
            ("经典黄", [NSColor(calibratedRed: 0.96, green: 0.72, blue: 0.14, alpha: 1), .black], PanelTheme.accentGold),
            ("圣诞红", [NSColor(calibratedRed: 0.84, green: 0.14, blue: 0.18, alpha: 1), .white], PanelTheme.accentRed),
            ("姜饼糖", [NSColor(calibratedRed: 0.64, green: 0.36, blue: 0.18, alpha: 1), NSColor(calibratedRed: 0.95, green: 0.25, blue: 0.30, alpha: 1), .white], PanelTheme.accentMint),
            ("冰晶雪", [NSColor(calibratedRed: 0.38, green: 0.74, blue: 0.98, alpha: 1), .white], PanelTheme.accentCyan),
        ]
        plowStylePills.removeAll()
        for (idx, item) in plowDefs.enumerated() {
            let p = PresetPill(title: item.0, dots: item.1, activeColor: item.2)
            p.onTap = { [weak self] in self?.selectPlowStyle(idx) }
            plowStylesRow.addArrangedSubview(p)
            plowStylePills.append(p)
        }
        plowStack.addArrangedSubview(plowStylesRow)
        plowStylesRow.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        let (psRow, psSlider, psBadge) = sliderRow(
            title: "推车速度", min: 0.5, max: 2.2, value: Double(Cfg.plowSpeedScale),
            leftHint: "悠闲", rightHint: "疾风",
            symbol: {
                if #available(macOS 14.0, *) { return "gauge.with.dots.needle.67percent" }
                return "speedometer"
            }(),
            colors: [PanelTheme.accentRed, PanelTheme.accentGold],
            iconTint: NSColor(calibratedRed: 0.55, green: 0.16, blue: 0.10, alpha: 1)
        ) { [weak self] v in self?.applyPlowSpeed(v) }
        plowSpeedSlider = psSlider; plowSpeedBadge = psBadge
        plowStack.addArrangedSubview(psRow)
        psRow.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        let sweepRow = NSStackView()
        sweepRow.orientation = .horizontal
        sweepRow.spacing = 4
        sweepRow.alignment = .centerY
        let swLbl = makeLabel("自动间隔", size: 9.5, color: PanelTheme.subText)
        swLbl.setContentHuggingPriority(.required, for: .horizontal)
        sweepRow.addArrangedSubview(swLbl)
        let swPillsRow = NSStackView()
        swPillsRow.orientation = .horizontal
        swPillsRow.distribution = .fillEqually
        swPillsRow.spacing = 4
        sweepIntervalPills.removeAll()
        for (idx, mins) in sweepOptions.enumerated() {
            let p = PillButton(title: "\(mins)分", size: 9.5, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentGold.withAlphaComponent(0.45),
                               radius: 7, height: 19)
            p.onTap = { [weak self] in self?.selectSweepInterval(idx) }
            swPillsRow.addArrangedSubview(p)
            sweepIntervalPills.append(p)
        }
        sweepRow.addArrangedSubview(swPillsRow)
        plowStack.addArrangedSubview(sweepRow)
        sweepRow.widthAnchor.constraint(equalTo: plowStack.widthAnchor, constant: -20).isActive = true

        rightCol.addArrangedSubview(plowCard)
        plowCard.widthAnchor.constraint(equalTo: rightCol.widthAnchor).isActive = true
        plowCardView = plowCard

        // 顶部彩灯（冬日） / 窗口与 Dock 落雨（雨日）卡片
        let garlandCard = CardView()
        let garlandStack = NSStackView()
        garlandStack.orientation = .vertical
        garlandStack.alignment = .leading
        garlandStack.spacing = 6.5
        garlandStack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        garlandStack.translatesAutoresizingMaskIntoConstraints = false
        garlandStack.setHuggingPriority(.required, for: .vertical)
        garlandCard.addSubview(garlandStack)
        NSLayoutConstraint.activate([
            garlandStack.topAnchor.constraint(equalTo: garlandCard.topAnchor),
            garlandStack.bottomAnchor.constraint(equalTo: garlandCard.bottomAnchor),
            garlandStack.leadingAnchor.constraint(equalTo: garlandCard.leadingAnchor),
            garlandStack.trailingAnchor.constraint(equalTo: garlandCard.trailingAnchor),
        ])

        let gHeader = NSStackView()
        gHeader.orientation = .horizontal
        gHeader.alignment = .centerY
        let gTitle = makeLabel("✨ 顶部彩灯", size: 11, weight: .bold, color: PanelTheme.accentGold)
        let gSpacer = NSView()
        gSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let gSwitch = ToggleSwitchView()
        gSwitch.onTint = PanelTheme.accentGold
        gSwitch.isOn = Cfg.garlandsEnabled
        gSwitch.onTap = { [weak self] in self?.toggleGarlands() }
        garlandSwitch = gSwitch
        gHeader.addArrangedSubview(gTitle)
        gHeader.addArrangedSubview(gSpacer)
        gHeader.addArrangedSubview(gSwitch)
        garlandStack.addArrangedSubview(gHeader)
        gHeader.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true
        garlandHeaderView = gHeader

        let presetsRow = NSStackView()
        presetsRow.orientation = .horizontal
        presetsRow.distribution = .fillEqually
        presetsRow.spacing = 5
        let presetDefs: [(String, [NSColor])] = [
            ("经典", [.systemRed, .systemYellow, .systemGreen, .systemBlue]),
            ("暖光", [NSColor(calibratedRed: 1, green: 0.85, blue: 0.5, alpha: 1),
                    NSColor(calibratedRed: 1, green: 0.72, blue: 0.3, alpha: 1),
                    NSColor(calibratedRed: 1, green: 0.92, blue: 0.7, alpha: 1)]),
            ("冰晶", [NSColor(calibratedRed: 0.6, green: 0.86, blue: 1, alpha: 1),
                    NSColor(calibratedRed: 0.35, green: 0.68, blue: 1, alpha: 1),
                    .white]),
            ("糖果", [.systemPink, .systemMint, .systemRed, .white]),
        ]
        presetPills.removeAll()
        for (idx, item) in presetDefs.enumerated() {
            let pill = PresetPill(title: item.0, dots: item.1, activeColor: PanelTheme.accentCyan)
            pill.onTap = { [weak self] in self?.selectGarlandPreset(idx) }
            presetsRow.addArrangedSubview(pill)
            presetPills.append(pill)
        }
        garlandStack.addArrangedSubview(presetsRow)
        presetsRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true
        garlandPresetsView = presetsRow

        let (twRow, twSlider, twBadge) = sliderRow(
            title: "闪烁频率", min: 0.0, max: 1.0, value: Double(Cfg.garlandTwinkle),
            leftHint: "慢呼吸", rightHint: "派对",
            symbol: "sparkles",
            colors: [NSColor(calibratedRed: 0.98, green: 0.52, blue: 0.24, alpha: 1), PanelTheme.accentGold],
            iconTint: NSColor(calibratedRed: 0.55, green: 0.24, blue: 0.04, alpha: 1)
        ) { [weak self] v in self?.applyTwinkle(v) }
        twinkleSlider = twSlider; twinkleBadge = twBadge
        garlandStack.addArrangedSubview(twRow)
        twRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true
        garlandTwinkleView = twRow

        // Dock 放大是否震落积雪与雪球开关（默认关闭，防止鼠标轻触 Dock 误震落雪球）
        let ddDockRow = NSStackView()
        ddDockRow.orientation = .horizontal
        ddDockRow.alignment = .centerY
        ddDockRow.spacing = 6
        let ddt1 = makeLabel("🧲 Dock 放大震落积雪", size: 10.5, weight: .semibold)
        let ddt2 = makeLabel("关闭后触碰 Dock 不掉雪球", size: 8.5, color: PanelTheme.subText)
        let ddCol = NSStackView(views: [ddt1, ddt2])
        ddCol.orientation = .vertical
        ddCol.alignment = .leading
        ddCol.spacing = 0.5
        let ddSw = ToggleSwitchView()
        ddSw.onTint = PanelTheme.accentViolet
        ddSw.isOn = Cfg.dockHoverDropSnow
        ddSw.onTap = { [weak self] in self?.toggleDockHoverDropSnow() }
        dockDropSwitch = ddSw
        let ddSp = NSView()
        ddSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        ddDockRow.addArrangedSubview(ddCol)
        ddDockRow.addArrangedSubview(ddSp)
        ddDockRow.addArrangedSubview(ddSw)
        garlandStack.addArrangedSubview(ddDockRow)
        ddDockRow.widthAnchor.constraint(equalTo: garlandStack.widthAnchor, constant: -20).isActive = true
        dockDropRowView = ddDockRow

        rightCol.addArrangedSubview(garlandCard)
        garlandCard.widthAnchor.constraint(equalTo: rightCol.widthAnchor).isActive = true
        garlandCardView = garlandCard

        columns.addArrangedSubview(leftCol)
        columns.addArrangedSubview(rightCol)
        root.addArrangedSubview(columns)

        // 3C. 雨日专属通栏落雨交互条（左：小窗口流水；右：Dock 落雨溅水），让左右两栏底边齐平无空洞
        let rainSurfaceCard = CardView()
        let rainSurfaceRow = NSStackView()
        rainSurfaceRow.orientation = .horizontal
        rainSurfaceRow.alignment = .centerY
        rainSurfaceRow.spacing = 10
        rainSurfaceRow.edgeInsets = NSEdgeInsets(top: 8, left: 11, bottom: 8, right: 11)
        rainSurfaceRow.translatesAutoresizingMaskIntoConstraints = false
        rainSurfaceCard.addSubview(rainSurfaceRow)
        NSLayoutConstraint.activate([
            rainSurfaceRow.topAnchor.constraint(equalTo: rainSurfaceCard.topAnchor),
            rainSurfaceRow.bottomAnchor.constraint(equalTo: rainSurfaceCard.bottomAnchor),
            rainSurfaceRow.leadingAnchor.constraint(equalTo: rainSurfaceCard.leadingAnchor),
            rainSurfaceRow.trailingAnchor.constraint(equalTo: rainSurfaceCard.trailingAnchor),
        ])

        let rwRow = NSStackView()
        rwRow.orientation = .horizontal
        rwRow.alignment = .centerY
        rwRow.spacing = 6
        let rwT1 = makeLabel("🏠 小窗口流水", size: 10.5, weight: .semibold)
        let rwT2 = makeLabel("窗顶弹跳并顺两侧流下", size: 8.4, color: PanelTheme.subText)
        let rwCol = NSStackView(views: [rwT1, rwT2])
        rwCol.orientation = .vertical
        rwCol.alignment = .leading
        rwCol.spacing = 0.5
        let shakeBtn = PillButton(title: "💨 甩落", size: 9, weight: .semibold,
                                  bg: PanelTheme.accentCyan.withAlphaComponent(0.22),
                                  radius: 7.5, height: 20)
        shakeBtn.onTap = { [weak self] in self?.shakeItOffNow() }
        let rwSw = ToggleSwitchView()
        rwSw.onTint = PanelTheme.accentCyan
        rwSw.setSymbol("drop.fill")
        rwSw.isOn = Cfg.snowOnWindows
        rwSw.onTap = { [weak self] in self?.toggleSnowOnWindows() }
        rainWindowFlowSwitch = rwSw
        let rwSp = NSView()
        rwSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        rwRow.addArrangedSubview(rwCol)
        rwRow.addArrangedSubview(rwSp)
        rwRow.addArrangedSubview(shakeBtn)
        rwRow.addArrangedSubview(rwSw)
        rainWindowFlowRowView = rwRow

        let surfaceDiv = NSView()
        surfaceDiv.wantsLayer = true
        surfaceDiv.layer?.backgroundColor = NSColor(calibratedWhite: 1, alpha: 0.10).cgColor
        surfaceDiv.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            surfaceDiv.widthAnchor.constraint(equalToConstant: 1),
            surfaceDiv.heightAnchor.constraint(equalToConstant: 24),
        ])

        let rdRow = NSStackView()
        rdRow.orientation = .horizontal
        rdRow.alignment = .centerY
        rdRow.spacing = 6
        let rdT1 = makeLabel("🏔️ Dock 落雨溅水", size: 10.5, weight: .semibold)
        let rdT2 = makeLabel("雨滴在 Dock 顶面溅起水花", size: 8.4, color: PanelTheme.subText)
        let rdCol = NSStackView(views: [rdT1, rdT2])
        rdCol.orientation = .vertical
        rdCol.alignment = .leading
        rdCol.spacing = 0.5
        let rdSw = ToggleSwitchView()
        rdSw.onTint = PanelTheme.accentCyan
        rdSw.setSymbol("drop.fill")
        rdSw.isOn = Cfg.snowOnDock
        rdSw.onTap = { [weak self] in self?.toggleSnowOnDock() }
        rainDockSwitch = rdSw
        let rdSp = NSView()
        rdSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        rdRow.addArrangedSubview(rdCol)
        rdRow.addArrangedSubview(rdSp)
        rdRow.addArrangedSubview(rdSw)
        rainDockRowView = rdRow

        rainSurfaceRow.addArrangedSubview(rwRow)
        rainSurfaceRow.addArrangedSubview(surfaceDiv)
        rainSurfaceRow.addArrangedSubview(rdRow)
        rwRow.widthAnchor.constraint(equalToConstant: 256).isActive = true
        rdRow.widthAnchor.constraint(equalToConstant: 213).isActive = true

        root.addArrangedSubview(rainSurfaceCard)
        rainSurfaceCard.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true
        rainSurfaceCardView = rainSurfaceCard

        // 4. 底栏（低性能模式 + 开机自启 + 辅助功能精确贴合 Dock 提示）
        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.alignment = .centerY
        footer.spacing = 7
        let batBtn = PillButton(title: "🍃 低性能模式", size: 10, weight: .medium,
                                activeBg: PanelTheme.accentMint.withAlphaComponent(0.32),
                                showDot: true, radius: 12, height: 23)
        batBtn.toolTip = "开启后降为 30fps、减少粒子与特效密度，降低 CPU/GPU 占用"
        batBtn.onTap = { [weak self] in self?.toggleSaveBattery() }
        batteryPill = batBtn

        let logBtn = PillButton(title: "⏻ 开机自启", size: 10, weight: .medium,
                                activeBg: PanelTheme.accentMint.withAlphaComponent(0.32),
                                showDot: true, radius: 12, height: 23)
        logBtn.onTap = { [weak self] in self?.toggleLogin() }
        loginPill = logBtn

        let saverBtn = PillButton(title: "🎄 圣诞屏保", size: 10, weight: .semibold,
                                  bg: PanelTheme.accentViolet.withAlphaComponent(0.34),
                                  radius: 12, height: 23)
        saverBtn.onTap = { [weak self] in self?.startAuroraScreensaverNow() }
        saverBtnView = saverBtn

        let idleBtn = PillButton(title: "⏱ 关", size: 9.5, weight: .medium,
                                 activeBg: PanelTheme.accentCyan.withAlphaComponent(0.32),
                                 showDot: true, radius: 12, height: 23)
        idleBtn.onTap = { [weak self] in self?.cycleScreensaverIdle() }
        saverIdlePill = idleBtn

        let axBtn = PillButton(title: "🎯 精确贴合 Dock（去授权）", size: 10, weight: .semibold,
                               textColor: NSColor(calibratedWhite: 0.08, alpha: 1.0),
                               bg: PanelTheme.accentGold.withAlphaComponent(0.95),
                               activeBg: PanelTheme.accentMint.withAlphaComponent(0.26),
                               showDot: true, radius: 12, height: 23)
        axBtn.onTap = { [weak self] in
            guard let self = self else { return }
            if self.scene.dockTracker.refreshTrust() {
                self.scene.dockAcc = 1.0
                self.refreshSettingsView()
            } else {
                self.scene.dockTracker.requestTrustAndOpenSettings()
                self.closeSettings()
            }
        }
        axPill = axBtn

        let tipTf = makeLabel("拖动雪球叠三层可成雪人 · 点击小狗互动", size: 9.5, color: PanelTheme.subText)
        tipLabel = tipTf

        let fSp = NSView()
        fSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        footer.addArrangedSubview(batBtn)
        footer.addArrangedSubview(logBtn)
        footer.addArrangedSubview(saverBtn)
        footer.addArrangedSubview(idleBtn)
        footer.addArrangedSubview(fSp)
        footer.addArrangedSubview(tipTf)
        footer.addArrangedSubview(axBtn)
        root.addArrangedSubview(footer)
        footer.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true

        // 覆盖全屏面板的透明雪点星尘与飘雪层（透传鼠标，不遮挡点击，让整张面板充满冬日氛围）
        let snowOverlay = PanelSnowOverlayView(frame: .zero)
        panelSnowOverlay = snowOverlay
        outer.addSubview(snowOverlay)
        NSLayoutConstraint.activate([
            snowOverlay.topAnchor.constraint(equalTo: outer.topAnchor),
            snowOverlay.bottomAnchor.constraint(equalTo: outer.bottomAnchor),
            snowOverlay.leadingAnchor.constraint(equalTo: outer.leadingAnchor),
            snowOverlay.trailingAnchor.constraint(equalTo: outer.trailingAnchor),
        ])

        refreshSettingsView()
        return outer
    }

    // MARK: - 控件状态同步

    func refreshSettingsView() {
        if stopRequested {
            statusBadgeLabel?.stringValue = "已暂停"
            statusDot?.layer?.backgroundColor = NSColor.systemGray.cgColor
            pausePill?.setTitle("▶ 继续")
            pausePill?.isSelectedState = true
        } else if hiddenForFullscreen {
            statusBadgeLabel?.stringValue = "全屏暂停中"
            statusDot?.layer?.backgroundColor = PanelTheme.accentGold.cgColor
            pausePill?.setTitle("⏸ 暂停")
            pausePill?.isSelectedState = false
        } else {
            let focusNote = scene.isFocusFaded ? " · 专注淡出中" : ""
            statusBadgeLabel?.stringValue = "\(Cfg.ambientTheme.statusVerb)\(focusNote)"
            statusDot?.layer?.backgroundColor = (scene.isFocusFaded ? PanelTheme.accentCyan : PanelTheme.accentMint).cgColor
            pausePill?.setTitle("⏸ 暂停")
            pausePill?.isSelectedState = false
        }

        refreshAmbientUI()

        winToggle?.isOn = Cfg.snowOnWindows
        dockToggle?.isOn = Cfg.snowOnDock
        plowToggle?.isOn = Cfg.ambientTheme.isWinter ? Cfg.autoClear : Cfg.rainUmbrellaEnabled
        ballsToggle?.isOn = Cfg.ambientTheme.isWinter ? Cfg.snowballsEnabled : Cfg.rainIdleFloodEnabled

        snowfallSlider?.doubleValue = Double(Cfg.targetFlakes)
        snowfallBadge?.stringValue = " \(snowfallLabel(Cfg.targetFlakes)) "

        flakeSizeSlider?.doubleValue = Double(Cfg.flakeSizeScale)
        flakeSizeBadge?.stringValue = " \(flakeSizeLabel(Cfg.flakeSizeScale)) "

        windSlider?.doubleValue = Double(Cfg.windBias)
        windBadge?.stringValue = " \(windLabel(Cfg.windBias)) "

        driftSlider?.doubleValue = Double(Cfg.driftDepth)
        driftBadge?.stringValue = " \(Int(round(Cfg.driftDepth))) pt "

        for (idx, pill) in plowStylePills.enumerated() {
            pill.isSelectedState = (idx == Cfg.plowStyle)
        }
        plowPreviewPill?.isSelectedState = Cfg.plowLivePreview
        plowSpeedSlider?.doubleValue = Double(Cfg.plowSpeedScale)
        plowSpeedBadge?.stringValue = String(format: " %.1fx ", Cfg.plowSpeedScale)

        garlandSwitch?.isOn = Cfg.garlandsEnabled
        for (idx, pill) in presetPills.enumerated() {
            pill.isSelectedState = (idx == Cfg.garlandPreset)
        }
        twinkleSlider?.doubleValue = Double(Cfg.garlandTwinkle)
        twinkleBadge?.stringValue = " \(twinkleLabel(Cfg.garlandTwinkle)) "

        jinglePill?.isSelectedState = Cfg.jingle
        santaPill?.isSelectedState = Cfg.santaWithReindeer
        for (idx, pill) in sweepIntervalPills.enumerated() {
            pill.isSelectedState = (CGFloat(sweepOptions[idx] * 60) == Cfg.sweepInterval)
        }
        for (idx, pill) in deerIntervalPills.enumerated() {
            pill.isSelectedState = (CGFloat(reindeerOptions[idx] * 60) == Cfg.reindeerInterval)
        }
        treeSwitch?.isOn = Cfg.christmasTreesEnabled
        for (idx, pill) in treePlacementPills.enumerated() {
            pill.isSelectedState = (idx == Cfg.christmasTreePlacement)
        }
        buddySwitch?.isOn = Cfg.dockBuddyEnabled
        refreshBuddyUI()
        dockDropSwitch?.isOn = Cfg.dockHoverDropSnow
        fullscreenAvoidPill?.isSelectedState = !Cfg.showOverFullscreen

        let trusted = scene.dockTracker.refreshTrust()
        let needDockAX = (Cfg.snowOnDock || Cfg.christmasTreesEnabled || Cfg.dockBuddyEnabled)
        axPill?.isHidden = !needDockAX
        tipLabel?.isHidden = needDockAX
        if trusted || !scene.dockIsEstimated {
            axPill?.setTitle("✅ 精确贴合 Dock 已开启")
            axPill?.setTextColor(PanelTheme.titleText)
            axPill?.isSelectedState = true
        } else {
            axPill?.setTitle("🎯 精确贴合 Dock（去授权）")
            axPill?.setTextColor(NSColor(calibratedWhite: 0.08, alpha: 1.0))
            axPill?.isSelectedState = false
        }

        batteryPill?.isSelectedState = Cfg.saveBattery
        loginPill?.isSelectedState = loginEnabled()
        saverIdlePill?.setTitle(idleLabel(Cfg.screensaverIdleSeconds))
        saverIdlePill?.isSelectedState = Cfg.screensaverIdleSeconds > 0
        refreshMusicUI()
        refreshStatsLabels()
    }

    func rebuildTrackList() {
        guard let stack = trackListStack else { return }
        for v in stack.arrangedSubviews {
            stack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        trackRowViews.removeAll()
        let tracks = HolidayPlayer.shared.tracks
        // 最多展示 5 首（优先展示当前播放附近），紧凑排列
        let start = max(0, min(HolidayPlayer.shared.currentIndex - 2, max(0, tracks.count - 5)))
        let end = min(tracks.count, start + 5)
        for idx in start..<end {
            let t = tracks[idx]
            let row = PillButton(title: "\(idx + 1). \(t.title)", size: 10.5, weight: .medium,
                                 bg: NSColor(calibratedWhite: 1, alpha: 0.04),
                                 activeBg: PanelTheme.accentCyan.withAlphaComponent(0.24),
                                 showDot: true, radius: 7, height: 22)
            row.onTap = { HolidayPlayer.shared.playTrack(at: idx) }
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            trackRowViews.append(row)
        }
    }

    func refreshMusicUI() {
        let p = HolidayPlayer.shared
        let track = p.currentTrack
        trackTitleLabel?.stringValue = track.title
        trackSubLabel?.stringValue = p.isPlaying ? "正在播放 · \(track.subtitle)" : track.subtitle
        playPausePill?.setTitle(p.isPlaying ? "⏸" : "▶")
        playPausePill?.isSelectedState = p.isPlaying
        shufflePill?.isSelectedState = p.isShuffle
        volumeSlider?.doubleValue = Double(p.volume)
        let start = max(0, min(p.currentIndex - 2, max(0, p.tracks.count - 5)))
        if trackRowViews.count != min(5, p.tracks.count) {
            rebuildTrackList()
        }
        for (offset, row) in trackRowViews.enumerated() {
            let idx = start + offset
            if p.tracks.indices.contains(idx) {
                row.setTitle("\(idx + 1). \(p.tracks[idx].title)")
                row.isSelectedState = (idx == p.currentIndex)
            }
        }
    }

    func refreshStatsLabels() {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        flakesStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.flakesToday)) ?? "\(Stats.shared.flakesToday)"
        snowmenStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.snowmenBuilt)) ?? "\(Stats.shared.snowmenBuilt)"
        tripsStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.plowTrips)) ?? "\(Stats.shared.plowTrips)"
    }

    private func snowfallLabel(_ n: Int) -> String {
        let levels: [String] = Cfg.ambientTheme.isWinter
            ? ["微雪", "小雪", "中雪", "大雪", "暴雪"]
            : ["稀疏", "轻柔", "适中", "密集", "倾盆"]
        switch n {
        case ..<140: return levels[0]
        case ..<280: return levels[1]
        case ..<460: return levels[2]
        case ..<700: return levels[3]
        default: return levels[4]
        }
    }

    private func rainSpeedLabel(_ s: CGFloat) -> String {
        let tag: String
        switch s {
        case ..<0.60: tag = "缓落"
        case ..<0.95: tag = "适中"
        case ..<1.35: tag = "急促"
        default: tag = "疾驰"
        }
        return String(format: "%@ %.1fx", tag, s)
    }

    private func flakeSizeLabel(_ s: CGFloat) -> String {
        let meta = Cfg.ambientTheme.sizeMeta
        switch s {
        case ..<0.75: return meta.left
        case ..<0.95: return "轻盈"
        case ..<1.18: return "适中"
        case ..<1.42: return "偏大"
        default: return meta.right
        }
    }

    private func windLabel(_ w: CGFloat) -> String {
        if abs(w) < 0.08 { return "无风" }
        let dir = w < 0 ? "左风" : "右风"
        return abs(w) > 0.55 ? "强\(dir)" : dir
    }

    private func twinkleLabel(_ t: CGFloat) -> String {
        switch t {
        case ..<0.25: return "慢呼吸"
        case ..<0.55: return "微暖"
        case ..<0.80: return "欢快"
        default: return "派对"
        }
    }

    // MARK: - 交互动作

    func applySnowfall(_ v: Double) {
        let oldSpeed = Cfg.fallSpeed
        Cfg.targetFlakes = Int(round(v))
        snowfallBadge?.stringValue = " \(snowfallLabel(Cfg.targetFlakes)) "
        if Cfg.ambientTheme.isWinter {
            scene.rescaleFlakeSpeeds(from: oldSpeed, to: Cfg.fallSpeed)
        } else {
            scene.trimFlakesToTarget()
        }
        if Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled {
            RainAudioEngine.shared.sync(enabled: true, volume: Cfg.rainAudioVolume, intensity: Float(Cfg.intensityFraction))
        }
    }

    func applyRainSpeed(_ v: Double) {
        let oldSpeed = max(0.05, Cfg.rainFallSpeed)
        Cfg.rainFallSpeed = CGFloat(v)
        rainSpeedBadge?.stringValue = " \(rainSpeedLabel(Cfg.rainFallSpeed)) "
        if Cfg.ambientTheme.isRain {
            scene.rescaleFlakeSpeeds(from: oldSpeed, to: Cfg.rainFallSpeed)
        }
    }

    func applyFlakeSize(_ v: Double) {
        let oldScale = max(0.01, Cfg.flakeSizeScale)
        Cfg.flakeSizeScale = CGFloat(v)
        let ratio = Cfg.flakeSizeScale / oldScale
        for f in scene.flakes where !f.isClump {
            f.size *= ratio
            f.baseVisualSize *= ratio
            scene.applyWorldParticleVisual(to: f, atY: f.node.position.y)
        }
        flakeSizeBadge?.stringValue = " \(flakeSizeLabel(Cfg.flakeSizeScale)) "
    }

    func applyWind(_ raw: Double) {
        var v = CGFloat(raw)
        if abs(v) < 0.05 { v = 0; windSlider?.doubleValue = 0 }
        Cfg.windBias = v
        windBadge?.stringValue = " \(windLabel(v)) "
    }

    func applyDrift(_ v: Double) {
        Cfg.driftDepth = CGFloat(round(v))
        driftBadge?.stringValue = " \(Int(Cfg.driftDepth)) pt "
        scene.syncDriftDepth()
    }

    func applyTwinkle(_ v: Double) {
        Cfg.garlandTwinkle = CGFloat(v)
        twinkleBadge?.stringValue = " \(twinkleLabel(Cfg.garlandTwinkle)) "
    }

    func applyPlowSpeed(_ v: Double) {
        Cfg.plowSpeedScale = CGFloat(v)
        plowSpeedBadge?.stringValue = String(format: " %.1fx ", Cfg.plowSpeedScale)
        if Cfg.plowLivePreview && !scene.isPaused {
            scene.updatePlowSpeedLive(spawnIfIdle: false)
            speedPreviewTimer?.invalidate()
            speedPreviewTimer = Timer.scheduledTimer(withTimeInterval: 0.32, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self = self, Cfg.plowLivePreview, !self.scene.isPaused else { return }
                    self.scene.updatePlowSpeedLive(spawnIfIdle: true)
                    self.refreshStatsLabels()
                }
            }
        }
    }

    func addTreeNow() {
        guard !scene.isPaused else { return }
        scene.addExtraTree()
        treeSwitch?.isOn = true
    }

    func clearTreesNow() {
        scene.clearTreesOneByOne()
    }

    func toggleDockHoverDropSnow() {
        Cfg.dockHoverDropSnow.toggle()
        dockDropSwitch?.isOn = Cfg.dockHoverDropSnow
    }

    func startAuroraScreensaverNow() {
        closeSettings()
        auroraSaver.start()
    }

    private func idleLabel(_ sec: Int) -> String {
        if sec <= 0 { return "⏱ 关" }
        return sec < 60 ? "⏱ \(sec)秒" : "⏱ \(sec / 60)分"
    }

    func cycleScreensaverIdle() {
        let options = [0, 30, 60, 180, 300, 600]
        let idx = options.firstIndex(of: Cfg.screensaverIdleSeconds) ?? 0
        Cfg.screensaverIdleSeconds = options[(idx + 1) % options.count]
        saverIdlePill?.setTitle(idleLabel(Cfg.screensaverIdleSeconds))
        saverIdlePill?.isSelectedState = Cfg.screensaverIdleSeconds > 0
    }

    func selectPlowStyle(_ idx: Int) {
        Cfg.plowStyle = max(0, min(3, idx))
        for (i, pill) in plowStylePills.enumerated() { pill.isSelectedState = (i == Cfg.plowStyle) }
        if Cfg.plowLivePreview && !scene.isPaused {
            scene.previewPlowStyle()
            refreshStatsLabels()
        }
    }

    func togglePlowLivePreview() {
        Cfg.plowLivePreview.toggle()
        plowPreviewPill?.isSelectedState = Cfg.plowLivePreview
    }

    func toggleSantaWithReindeer() {
        Cfg.santaWithReindeer.toggle()
        santaPill?.isSelectedState = Cfg.santaWithReindeer
    }

    func toggleChristmasTrees() {
        Cfg.christmasTreesEnabled.toggle()
        treeSwitch?.isOn = Cfg.christmasTreesEnabled
        scene.setChristmasTrees(Cfg.christmasTreesEnabled, placement: Cfg.christmasTreePlacement)
    }

    func selectChristmasTreePlacement(_ idx: Int) {
        Cfg.christmasTreePlacement = max(0, min(2, idx))
        if !Cfg.christmasTreesEnabled {
            Cfg.christmasTreesEnabled = true
            treeSwitch?.isOn = true
        }
        for (i, pill) in treePlacementPills.enumerated() {
            pill.isSelectedState = (i == Cfg.christmasTreePlacement)
        }
        scene.setChristmasTrees(Cfg.christmasTreesEnabled, placement: Cfg.christmasTreePlacement)
    }

    func refreshBuddyUI() {
        let activeTotal = Cfg.dockBuddyEnabled ? Cfg.buddyCounts.reduce(0, +) : 0
        buddyHeaderLabel?.stringValue = "🐾 圣诞伙伴团（\(activeTotal)位）"
        buddySwitch?.isOn = Cfg.dockBuddyEnabled
        for (idx, chip) in buddyChips.enumerated() where Cfg.buddyCounts.indices.contains(idx) {
            chip.count = Cfg.dockBuddyEnabled ? Cfg.buddyCounts[idx] : 0
        }
    }

    func adjustBuddy(_ kind: SnowScene.BuddyKind, delta: Int) {
        if delta < -1 {
            // 中间一键清零该角色
            let cur = Cfg.buddyCounts[kind.rawValue]
            for _ in 0..<cur { scene.adjustBuddyCount(kind: kind, delta: -1) }
        } else {
            scene.adjustBuddyCount(kind: kind, delta: delta)
        }
        refreshBuddyUI()
    }

    func toggleDockBuddy() {
        Cfg.dockBuddyEnabled.toggle()
        scene.setDockBuddyEnabled(Cfg.dockBuddyEnabled)
        refreshBuddyUI()
    }

    private func activateApp() {
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func showMusicCredits() {
        closeSettings()
        let alert = NSAlert()
        alert.messageText = "内置圣诞配乐与开源鸣谢"
        alert.informativeText = HolidayPlayer.creditsText
        alert.addButton(withTitle: "好的")
        activateApp()
        alert.runModal()
    }

    func toggleShuffle() {
        HolidayPlayer.shared.isShuffle.toggle()
        shufflePill?.isSelectedState = HolidayPlayer.shared.isShuffle
    }

    func importLocalMusic() {
        closeSettings()
        let panel = NSOpenPanel()
        panel.title = "选择本地圣诞歌曲（MP3 / M4A / WAV）"
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.mp3, .mpeg4Audio, .wav, .aiff, .audio]
        activateApp()
        panel.begin { res in
            if res == .OK && !panel.urls.isEmpty {
                HolidayPlayer.shared.addLocalFiles(panel.urls)
            }
        }
    }

    func toggleGarlands() {
        Cfg.garlandsEnabled.toggle()
        garlandSwitch?.isOn = Cfg.garlandsEnabled
        scene.rebuildGarlands()
    }

    func selectGarlandPreset(_ idx: Int) {
        Cfg.garlandPreset = idx
        if !Cfg.garlandsEnabled {
            Cfg.garlandsEnabled = true
            garlandSwitch?.isOn = true
        }
        for (i, pill) in presetPills.enumerated() { pill.isSelectedState = (i == idx) }
        scene.rebuildGarlands()
    }

    func toggleSnowOnWindows() {
        let next = !Cfg.snowOnWindows
        scene.setSnowOnWindows(next)
        winToggle?.isOn = next
        rainWindowFlowSwitch?.isOn = next
    }

    func toggleSnowOnDock() {
        let next = !Cfg.snowOnDock
        scene.setSnowOnDock(next)
        dockToggle?.isOn = next
        rainDockSwitch?.isOn = next
        refreshSettingsView()
    }

    func handleCol3Toggle() {
        if Cfg.ambientTheme.isWinter {
            toggleAutoClear()
        } else {
            toggleRainUmbrellas()
        }
    }

    func handleCol3Action() {
        if Cfg.ambientTheme.isWinter {
            sweepNow()
        } else {
            spawnExtraUmbrellaNow()
        }
    }

    func handleCol4Toggle() {
        if Cfg.ambientTheme.isWinter {
            toggleSnowballs()
        } else {
            toggleRainIdleFlood()
        }
    }

    func handleCol4Action() {
        if Cfg.ambientTheme.isWinter {
            buildSnowmanNow()
        } else {
            toggleRainFloodPreview()
        }
    }

    func toggleAutoClear() {
        Cfg.autoClear.toggle()
        plowToggle?.isOn = Cfg.autoClear
    }

    func toggleSnowballs() {
        let next = !Cfg.snowballsEnabled
        scene.setSnowballsEnabled(next)
        ballsToggle?.isOn = next
    }

    func buildSnowmanNow() {
        guard !scene.isPaused else { return }
        if !Cfg.snowballsEnabled {
            Cfg.snowballsEnabled = true
            ballsToggle?.isOn = true
        }
        scene.buildRandomSnowman()
        refreshStatsLabels()
    }

    func shakeItOffNow() {
        guard !scene.isPaused else { return }
        if Cfg.ambientTheme.isRain { scene.shakeRainOff() } else { scene.shakeItOff() }
    }

    func snowBurstNow() {
        guard !scene.isPaused else { return }
        if Cfg.ambientTheme.isRain { scene.triggerRainDownpour() } else { scene.snowBurst() }
    }

    func toggleRainUmbrellas() {
        Cfg.rainUmbrellaEnabled.toggle()
        Cfg.saveAmbientPrefs()
        scene.syncUmbrellaWalkersCount()
        refreshAmbientUI()
    }

    func spawnExtraUmbrellaNow() {
        guard !scene.isPaused else { return }
        if !Cfg.rainUmbrellaEnabled {
            Cfg.rainUmbrellaEnabled = true
        }
        if Cfg.rainUmbrellaCount < 8 {
            Cfg.rainUmbrellaCount += 1
        } else {
            scene.spawnUmbrellaWalker(fromTop: true)
        }
        Cfg.saveAmbientPrefs()
        scene.syncUmbrellaWalkersCount()
        refreshAmbientUI()
    }

    func adjustUmbrellaCount(_ delta: Int) {
        Cfg.rainUmbrellaCount = max(0, min(8, Cfg.rainUmbrellaCount + delta))
        if Cfg.rainUmbrellaCount > 0 && !Cfg.rainUmbrellaEnabled {
            Cfg.rainUmbrellaEnabled = true
        }
        Cfg.saveAmbientPrefs()
        scene.syncUmbrellaWalkersCount()
        refreshAmbientUI()
    }

    func toggleRainIdleFlood() {
        Cfg.rainIdleFloodEnabled.toggle()
        Cfg.saveAmbientPrefs()
        refreshAmbientUI()
    }

    func selectRainFloodSeconds(_ idx: Int) {
        guard rainFloodOptions.indices.contains(idx) else { return }
        Cfg.rainIdleFloodSeconds = rainFloodOptions[idx]
        if !Cfg.rainIdleFloodEnabled { Cfg.rainIdleFloodEnabled = true }
        Cfg.saveAmbientPrefs()
        refreshAmbientUI()
    }

    func toggleRainFloodPreview() {
        guard !scene.isPaused else { return }
        scene.toggleFloodPreview()
        refreshAmbientUI()
    }

    func toggleRainAudio() {
        Cfg.rainAudioEnabled.toggle()
        RainAudioEngine.shared.sync(enabled: Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled && !scene.isPaused,
                                    volume: Cfg.rainAudioVolume,
                                    intensity: Float(Cfg.intensityFraction))
        refreshAmbientUI()
    }

    func applyRainAudioVolume(_ v: Double) {
        Cfg.rainAudioVolume = Float(v)
        Cfg.saveAmbientPrefs()
        if Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled {
            RainAudioEngine.shared.sync(enabled: true, volume: Cfg.rainAudioVolume, intensity: Float(Cfg.intensityFraction))
        }
    }

    func toggleRainLightning() {
        Cfg.rainLightningEnabled.toggle()
        Cfg.saveAmbientPrefs()
        refreshAmbientUI()
    }

    func triggerLightningNow() {
        guard !scene.isPaused else { return }
        scene.triggerLightning(manual: true)
    }

    func selectSweepInterval(_ idx: Int) {
        guard sweepOptions.indices.contains(idx) else { return }
        Cfg.sweepInterval = CGFloat(sweepOptions[idx] * 60)
        for (i, pill) in sweepIntervalPills.enumerated() { pill.isSelectedState = (i == idx) }
    }

    func selectReindeerInterval(_ idx: Int) {
        guard reindeerOptions.indices.contains(idx) else { return }
        Cfg.reindeerInterval = CGFloat(reindeerOptions[idx] * 60)
        for (i, pill) in deerIntervalPills.enumerated() { pill.isSelectedState = (i == idx) }
    }

    func toggleShowOverFullscreen() {
        Cfg.showOverFullscreen.toggle()
        fullscreenAvoidPill?.isSelectedState = !Cfg.showOverFullscreen
        handleFullscreenState(scene.hasFullscreenApp)
    }

    func toggleSaveBattery() {
        Cfg.saveBattery.toggle()
        batteryPill?.isSelectedState = Cfg.saveBattery
        (window.contentView as? SKView)?.preferredFramesPerSecond = targetFrameRate()
        if Cfg.saveBattery {
            scene.trimFlakesToTarget()
        }
    }

    @objc func quitApp() {
        Stats.shared.flush()
        closeSettings()
        NSApp.terminate(nil)
    }

    @objc func toggleLogin() {
        let on = !loginEnabled()
        loginPill?.isSelectedState = on
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            self.setLogin(on)
            DispatchQueue.main.async {
                self.loginPill?.isSelectedState = self.loginEnabled()
            }
        }
    }

    func refitSettingsPanelKeepingTop() {
        guard let p = settingsPanel, p.isVisible, let cv = p.contentView else { return }
        let oldTop = p.frame.maxY
        let oldX = p.frame.minX
        cv.needsLayout = true
        cv.layoutSubtreeIfNeeded()
        let fit = cv.fittingSize
        let h = ceil(fit.height) + 4
        let vis = (p.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        var newY = oldTop - h
        if vis.height > 0 { newY = max(vis.minY + 6, newY) }
        p.setFrame(NSRect(x: round(oldX), y: round(newY), width: 538, height: h), display: true)
        cv.layoutSubtreeIfNeeded()
    }

    func refreshAmbientUI() {
        let theme = Cfg.ambientTheme
        let isW = theme.isWinter

        heroTitleLabel?.stringValue = theme.heroTitle
        chipRowView?.isHidden = !isW
        pairGridView?.isHidden = !isW
        driftRowView?.isHidden = !isW
        rainSpeedRowView?.isHidden = isW
        saverBtnView?.isHidden = !isW
        saverIdlePill?.isHidden = !isW
        panelBackdrop?.applyTheme(theme)
        panelSnowOverlay?.applyTheme(theme)

        for (idx, pill) in themePills.enumerated() {
            pill.isSelectedState = (idx == theme.rawValue)
        }
        focusFadePill?.isSelectedState = Cfg.focusAutoFade
        fullscreenAvoidPill?.isSelectedState = !Cfg.showOverFullscreen

        // 同步滑块与开关图标（彻底清理雨日残留的雪花图标）
        snowfallSlider?.setSymbol(isW ? "snowflake" : "cloud.rain.fill")
        snowfallSlider?.setTrackSnowVisible(isW)
        rainWindowFlowSwitch?.isOn = Cfg.snowOnWindows
        rainDockSwitch?.isOn = Cfg.snowOnDock

        // 雨日专属面板控件同步
        rainSoundSwitch?.isOn = Cfg.rainAudioEnabled
        rainVolumeSlider?.doubleValue = Double(Cfg.rainAudioVolume)
        rainLightningPill?.isSelectedState = Cfg.rainLightningEnabled
        let activeUmbrellas = Cfg.rainUmbrellaEnabled ? Cfg.rainUmbrellaCount : 0
        rainUmbrellaCountLabel?.stringValue = "🌂 撑伞伙伴（\(activeUmbrellas)位）"
        rainUmbrellaSwitch?.isOn = Cfg.rainUmbrellaEnabled
        rainIdleFloodSwitch?.isOn = Cfg.rainIdleFloodEnabled
        for (idx, p) in rainFloodPills.enumerated() {
            p.isSelectedState = (rainFloodOptions[idx] == Cfg.rainIdleFloodSeconds)
        }
        rainFloodPreviewPill?.isSelectedState = scene.isFloodPreviewActive
        rainFloodPreviewPill?.setTitle(scene.isFloodPreviewActive ? "🌊 正在涨水游鱼（点此退潮）" : "🌊 体验涨水游鱼（再点退潮）")

        // 同步天气微调滑块文案
        weatherTitleLabel?.stringValue = theme.weatherSectionTitle
        intensityTitleLabel?.stringValue = theme.intensityMeta.title
        intensityLeftHint?.stringValue = theme.intensityMeta.left
        intensityRightHint?.stringValue = theme.intensityMeta.right
        sizeTitleLabel?.stringValue = theme.sizeMeta.title
        sizeLeftHint?.stringValue = theme.sizeMeta.left
        sizeRightHint?.stringValue = theme.sizeMeta.right
        depthTitleLabel?.stringValue = theme.depthMeta.title
        depthLeftHint?.stringValue = theme.depthMeta.left
        depthRightHint?.stringValue = theme.depthMeta.right
        snowfallBadge?.stringValue = " \(snowfallLabel(Cfg.targetFlakes)) "
        flakeSizeBadge?.stringValue = " \(flakeSizeLabel(Cfg.flakeSizeScale)) "
        rainSpeedSlider?.doubleValue = Double(Cfg.rainFallSpeed)
        rainSpeedBadge?.stringValue = " \(rainSpeedLabel(Cfg.rainFallSpeed)) "

        // 严格切换冬日卡片与雨日卡片（精简低频装饰微调，保留全部核心开关）
        musicCardView?.isHidden = !isW
        partyCardView?.isHidden = !isW
        rainStudioCardView?.isHidden = isW
        plowCardView?.isHidden = true
        garlandCardView?.isHidden = !isW
        garlandHeaderView?.isHidden = !isW
        garlandPresetsView?.isHidden = !isW
        garlandTwinkleView?.isHidden = true
        dockDropRowView?.isHidden = true
        rainSurfaceCardView?.isHidden = isW
        rainWindowFlowRowView?.isHidden = isW
        rainDockRowView?.isHidden = isW

        if !stopRequested && !hiddenForFullscreen {
            let focusNote = scene.isFocusFaded ? " · 专注淡出中" : ""
            statusBadgeLabel?.stringValue = "\(theme.statusVerb)\(focusNote)"
            statusDot?.layer?.backgroundColor = (scene.isFocusFaded ? PanelTheme.accentCyan : PanelTheme.accentMint).cgColor
        }
    }

    func selectAmbientTheme(_ theme: AmbientTheme) {
        scene.applyAmbientTheme(theme, animated: true)
        refreshStatusTitle()
        refreshAmbientUI()
        refitSettingsPanelKeepingTop()
    }

    func toggleFocusAutoFade() {
        Cfg.focusAutoFade.toggle()
        Cfg.saveAmbientPrefs()
        refreshAmbientUI()
    }

    func refreshStatusTitle() {
        let spinning = !stopRequested && !hiddenForFullscreen
        statusIconView?.setSymbol(Cfg.ambientTheme.sfSymbol)
        statusIconView?.setSpinning(spinning && Cfg.ambientTheme == .winter, dimmed: stopRequested)
    }

    @objc func togglePause() {
        pauseGeneration += 1
        let generation = pauseGeneration
        if !scene.isPaused && !stopRequested {
            stopRequested = true
            scene.snowfallEnabled = false
            scene.clearAll()
            RainAudioEngine.shared.sync(enabled: false, volume: 0, intensity: Float(Cfg.intensityFraction))
            (window.contentView as? SKView)?.isPaused = false
            refreshStatusTitle()
            refreshSettingsView()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                guard let self = self,
                      self.pauseGeneration == generation,
                      self.stopRequested else { return }
                self.scene.clearAll()
                self.scene.isPaused = true
                (self.window.contentView as? SKView)?.isPaused = true
                self.window.orderOut(nil)
                self.syncAppNapAssertion(active: false)
            }
        } else {
            stopRequested = false
            hiddenForFullscreen = false
            stopFullscreenMonitor()
            scene.clearAll()
            scene.snowfallEnabled = true
            scene.isPaused = false
            scene.syncWorldVisibility()
            syncAppNapAssertion(active: true)
            (window.contentView as? SKView)?.isPaused = false
            window.orderFrontRegardless()
            refreshStatusTitle()
            refreshSettingsView()
        }
    }

    @objc func sweepNow() {
        guard !scene.isPaused, !scene.cleanupActive else { return }
        scene.startCleanup(force: true)
        refreshStatsLabels()
    }

    @objc func flyNow() {
        guard !scene.isPaused else { return }
        scene.startReindeer()
    }

    @objc func summonSantaNow() {
        guard !scene.isPaused else { return }
        scene.startReindeer(forceWithSanta: true)
    }

    @objc func toggleJingle() {
        Cfg.jingle.toggle()
        jinglePill?.isSelectedState = Cfg.jingle
    }

    @objc func screensChanged() {
        guard let screen = NSScreen.screens.first else { return }
        window.setFrame(screen.frame, display: true)
        (window.contentView as? SKView)?.preferredFramesPerSecond = targetFrameRate()
        if !scene.isPaused && !stopRequested && !hiddenForFullscreen {
            window.orderFrontRegardless()
            (window.contentView as? SKView)?.isPaused = false
        }
    }
}
