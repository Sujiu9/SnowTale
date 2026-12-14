import Cocoa
import SpriteKit

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    var overlays: [DesktopOverlay] = []
    var scene: DesktopWorld { overlays[0].scene }
    var scenes: [DesktopWorld] { overlays.map(\.scene) }
    var statusItem: NSStatusItem!
    var statusIconView: RotatingSnowflakeView?
    var settingsPanel: SettingsPanel?
    var globalClickMonitor: Any?
    var localEventMonitor: Any?
    var statsTimer: Timer?
    var fullscreenTimer: Timer?
    var idleTimer: Timer?
    let auroraSaver = AuroraScreensaverController()
    var hiddenForFullscreen: Bool { !Cfg.showOverFullscreen && overlays.allSatisfy { $0.scene.hasFullscreenApp } }
    var stopRequested = false
    var suspended = false
    var recoveryGeneration = 0
    private var activityToken: NSObjectProtocol?
    private var lastStatusClickT: TimeInterval = 0
    var speedPreviewTimer: Timer?
    let settings = SettingsPanelController()
    nonisolated static let loginLabel = "com.snowtale.desktop"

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

    func targetFrameRate() -> Int {
        Cfg.saveBattery ? 30 : 60
    }

    func syncAppNapAssertion(active: Bool) {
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
        LocalCompanionStore.shared.reload()
        rebuildOverlays()
        guard !overlays.isEmpty else { return }

        HolidayPlayer.shared.onStateChange = { [weak self] in
            if self?.settingsShown == true { self?.refreshMusicUI() }
        }

        setupStatusItem()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)

        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            ws.addObserver(self, selector: #selector(suspendRendering), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification, NSWorkspace.didWakeNotification] {
            ws.addObserver(self, selector: #selector(resumeRendering), name: name, object: nil)
        }
        ws.addObserver(self, selector: #selector(spaceChanged),
                       name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        idleTimer = Timer.scheduledTimer(timeInterval: 5.0, target: self, selector: #selector(checkIdleScreensaver), userInfo: nil, repeats: true)
    }

    @objc func checkIdleScreensaver() {
        guard !Cfg.ambientTheme.isAurora, !suspended, Cfg.screensaverIdleSeconds > 0, !auroraSaver.isActive else { return }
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

    // MARK: - 菜单栏与快捷菜单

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
        settingsPanel = settings.makePanel(for: self)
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

        if Cfg.ambientTheme.isRain {
            let sfxItem = NSMenuItem(title: "🔔 雨日小精灵音效", action: #selector(toggleRainBuddySfx), keyEquivalent: "")
            sfxItem.target = self
            sfxItem.state = Cfg.rainBuddySfxEnabled ? .on : .off
            menu.addItem(sfxItem)
        } else if Cfg.ambientTheme.isAurora {
            let shower = NSMenuItem(title: "🌠 召唤流星雨", action: #selector(triggerMeteorShower), keyEquivalent: "")
            shower.target = self
            menu.addItem(shower)
        }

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
        for overlay in overlays { overlay.window.sharingType = Cfg.allowScreenCapture ? .readOnly : .none }
    }

    func refreshStatusTitle() {
        let theme = Cfg.ambientTheme
        let state = stopRequested ? "已暂停" : (hiddenForFullscreen ? "全屏暂停中" : theme.statusVerb)
        statusItem?.button?.toolTip = "\(theme.title) · \(state)"
        statusIconView?.setSymbol(theme.sfSymbol)
        statusIconView?.setSpinning(theme.isWinter && !stopRequested && !hiddenForFullscreen, dimmed: stopRequested)
    }

    @objc func togglePause() {
        stopRequested.toggle()
        if stopRequested || suspended { syncRendering() } else { screensChanged() }
    }

    @objc func quitApp() {
        Stats.shared.flush()
        closeSettings()
        NSApp.terminate(nil)
    }
}
