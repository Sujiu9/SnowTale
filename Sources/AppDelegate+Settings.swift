import Cocoa
import SpriteKit
import UniformTypeIdentifiers

extension AppDelegate {
    // MARK: - 设置面板窗口与事件

    func openSettings() {
        guard let p = settingsPanel, let button = statusItem.button, let bw = button.window else { return }
        refreshSettingsView()
        p.contentView?.needsLayout = true
        p.contentView?.layoutSubtreeIfNeeded()
        if let fit = p.contentView?.fittingSize {
            p.setContentSize(NSSize(width: SettingsPanelController.width, height: ceil(fit.height) + 4))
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
            if let self = self, self.settingsShown, let w = event.window, self.overlays.contains(where: { w === $0.window }) {
                self.closeSettings()
            }
            return event
        }
    }

    func removeDismissMonitors() {
        if let m = globalClickMonitor { NSEvent.removeMonitor(m); globalClickMonitor = nil }
        if let m = localEventMonitor { NSEvent.removeMonitor(m); localEventMonitor = nil }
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
        p.setFrame(NSRect(x: round(oldX), y: round(newY), width: SettingsPanelController.width, height: h), display: true)
        cv.layoutSubtreeIfNeeded()
    }

    // 保留菜单、场景与测试调用的入口，控件引用只由面板及各分区持有。
    func buildSettingsView() -> NSView { settings.buildSettingsView(for: self) }
    func refreshSettingsView() { settings.refreshSettingsView(for: self) }
    func refreshAmbientUI() { settings.refreshAmbientUI(for: self) }
    func refreshStatsLabels() { settings.refreshStatsLabels() }
    func refreshMusicUI() { settings.winter.refreshMusicUI() }
    func rebuildTrackList() { settings.winter.rebuildTrackList() }
    func refreshBuddyUI() { settings.winter.refreshBuddyUI() }

    // MARK: - 天气调节

    func applySnowfall(_ v: Double) {
        let oldSpeed = Cfg.fallSpeed
        Cfg.targetFlakes = Int(round(v))
        settings.refreshIntensity()
        if Cfg.ambientTheme.isWinter {
            scenes.forEach { $0.rescaleFlakeSpeeds(from: oldSpeed, to: Cfg.fallSpeed) }
        } else {
            scenes.forEach { $0.trimFlakesToTarget() }
        }
        if Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled {
            syncRainAudio()
        }
    }

    func applyRainSpeed(_ v: Double) {
        let oldSpeed = max(0.05, Cfg.rainFallSpeed)
        Cfg.rainFallSpeed = CGFloat(v)
        settings.refreshRainSpeed()
        if Cfg.ambientTheme.isRain {
            scenes.forEach { $0.rescaleFlakeSpeeds(from: oldSpeed, to: Cfg.rainFallSpeed) }
        }
    }

    func applyFlakeSize(_ v: Double) {
        let oldScale = max(0.01, Cfg.flakeSizeScale)
        Cfg.flakeSizeScale = CGFloat(v)
        let ratio = Cfg.flakeSizeScale / oldScale
        for scene in scenes {
            for f in scene.flakes where !f.isClump {
                f.size *= ratio
                f.baseVisualSize *= ratio
                scene.applyWorldParticleVisual(to: f, atY: f.node.position.y)
            }
        }
        settings.refreshSize()
    }

    func applyWind(_ raw: Double) {
        var v = CGFloat(raw)
        if abs(v) < 0.05 { v = 0 }
        Cfg.windBias = v
        settings.refreshWind()
    }

    func applyDrift(_ v: Double) {
        Cfg.driftDepth = CGFloat(round(v))
        settings.refreshDepth()
        scenes.forEach { $0.syncDriftDepth() }
    }

    // MARK: - 冬日场景

    func applyTwinkle(_ v: Double) {
        Cfg.garlandTwinkle = CGFloat(v)
        settings.winter.refreshTwinkle()
    }

    func applyPlowSpeed(_ v: Double) {
        Cfg.plowSpeedScale = CGFloat(v)
        settings.winter.refreshPlowSpeed()
        if Cfg.plowLivePreview && Cfg.ambientTheme.isWinter {
            for scene in scenes where !scene.isPaused { scene.updatePlowSpeedLive(spawnIfIdle: false) }
            speedPreviewTimer?.invalidate()
            speedPreviewTimer = Timer.scheduledTimer(withTimeInterval: 0.32, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, Cfg.plowLivePreview, Cfg.ambientTheme.isWinter else { return }
                    for scene in self.scenes where !scene.isPaused { scene.updatePlowSpeedLive(spawnIfIdle: true) }
                    self.refreshStatsLabels()
                }
            }
        }
    }

    func addTreeNow() {
        for scene in scenes where !scene.isPaused { scene.addExtraTree() }
        settings.winter.refreshTrees(enabled: true)
    }

    func clearTreesNow() {
        scenes.forEach { $0.clearTreesOneByOne() }
    }

    func toggleDockHoverDropSnow() {
        Cfg.dockHoverDropSnow.toggle()
        settings.winter.refreshDockDrop()
    }

    func startAuroraScreensaverNow() {
        closeSettings()
        auroraSaver.start()
    }

    func cycleScreensaverIdle() {
        let options = [0, 30, 60, 180, 300, 600]
        let idx = options.firstIndex(of: Cfg.screensaverIdleSeconds) ?? 0
        Cfg.screensaverIdleSeconds = options[(idx + 1) % options.count]
        settings.refreshIdle()
    }

    func selectPlowStyle(_ idx: Int) {
        Cfg.plowStyle = max(0, min(3, idx))
        settings.winter.refreshPlowStyle()
        if Cfg.plowLivePreview {
            for scene in scenes where !scene.isPaused { scene.previewPlowStyle() }
            refreshStatsLabels()
        }
    }

    func togglePlowLivePreview() {
        Cfg.plowLivePreview.toggle()
        settings.winter.refreshPlowPreview()
    }

    func toggleSantaWithReindeer() {
        Cfg.santaWithReindeer.toggle()
        settings.winter.refreshSanta()
    }

    func toggleChristmasTrees() {
        Cfg.christmasTreesEnabled.toggle()
        settings.winter.refreshTrees()
        scenes.forEach { $0.rebuildTrees() }
    }

    func selectChristmasTreePlacement(_ idx: Int) {
        Cfg.christmasTreePlacement = max(0, min(2, idx))
        if !Cfg.christmasTreesEnabled {
            Cfg.christmasTreesEnabled = true
        }
        settings.winter.refreshTrees()
        scenes.forEach { $0.rebuildTrees() }
    }

    func adjustBuddy(_ kind: DesktopWorld.BuddyKind, delta: Int) {
        let index = kind.rawValue
        if delta > 0 && Cfg.buddyCounts.reduce(0, +) >= 14 { return }
        let count = Cfg.buddyCounts[index]
        Cfg.buddyCounts[index] = delta < -1 ? 0 : max(0, min(3, count + delta))
        if delta > 0 { Cfg.dockBuddyEnabled = true }
        if !Cfg.buddyCounts.contains(where: { $0 > 0 }) { Cfg.dockBuddyEnabled = false }
        syncWinterBuddies(animated: true)
        refreshBuddyUI()
    }

    func toggleDockBuddy() {
        Cfg.dockBuddyEnabled.toggle()
        syncWinterBuddies()
        refreshBuddyUI()
    }

    // MARK: - 音乐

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
        settings.winter.refreshShuffle()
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

    // MARK: - 快捷操作

    func toggleGarlands() {
        Cfg.garlandsEnabled.toggle()
        settings.winter.refreshGarlands()
        scenes.forEach { $0.rebuildGarlands() }
    }

    func selectGarlandPreset(_ idx: Int) {
        Cfg.garlandPreset = idx
        if !Cfg.garlandsEnabled {
            Cfg.garlandsEnabled = true
        }
        settings.winter.refreshGarlands()
        scenes.forEach { $0.rebuildGarlands() }
    }

    func toggleSnowOnWindows() {
        let next = !Cfg.snowOnWindows
        scenes.forEach { $0.setSnowOnWindows(next) }
        settings.winter.setWindowSnow(next)
        settings.rain.setWindowFlow(next)
    }

    func toggleSnowOnDock() {
        let next = !Cfg.snowOnDock
        scenes.forEach { $0.setSnowOnDock(next) }
        settings.winter.setDockSnow(next)
        settings.rain.setDockRain(next)
        refreshSettingsView()
    }

    func handleCol3Toggle() {
        if Cfg.ambientTheme.isWinter {
            toggleAutoClear()
        } else if Cfg.ambientTheme.isRain {
            toggleRainUmbrellas()
        }
    }

    func handleCol3Action() {
        if Cfg.ambientTheme.isWinter {
            sweepNow()
        } else if Cfg.ambientTheme.isRain {
            spawnExtraUmbrellaNow()
        }
    }

    func handleCol4Toggle() {
        if Cfg.ambientTheme.isWinter {
            toggleSnowballs()
        } else if Cfg.ambientTheme.isRain {
            toggleRainIdleFlood()
        }
    }

    func handleCol4Action() {
        if Cfg.ambientTheme.isWinter {
            buildSnowmanNow()
        } else if Cfg.ambientTheme.isRain {
            toggleRainFloodPreview()
        }
    }

    func toggleAutoClear() {
        Cfg.autoClear.toggle()
        settings.winter.refreshAutoClear()
    }

    func toggleSnowballs() {
        let next = !Cfg.snowballsEnabled
        scenes.forEach { $0.setSnowballsEnabled(next) }
        settings.winter.setSnowballs(next)
    }

    func buildSnowmanNow() {
        guard scenes.contains(where: { !$0.isPaused }) else { return }
        if !Cfg.snowballsEnabled {
            Cfg.snowballsEnabled = true
            settings.winter.setSnowballs(true)
        }
        for scene in scenes where !scene.isPaused { scene.buildRandomSnowman() }
        refreshStatsLabels()
    }

    func shakeItOffNow() {
        guard !Cfg.ambientTheme.isAurora else { return }
        for scene in scenes where !scene.isPaused {
            if Cfg.ambientTheme.isRain { scene.shakeRainOff() } else { scene.shakeItOff() }
        }
    }

    func snowBurstNow() {
        guard !Cfg.ambientTheme.isAurora else { return }
        for scene in scenes where !scene.isPaused {
            if Cfg.ambientTheme.isRain { scene.triggerRainDownpour() } else { scene.snowBurst() }
        }
    }

    // MARK: - 极夜星河

    @objc func triggerMeteorShower() {
        guard Cfg.ambientTheme.isAurora else { return }
        scenes.forEach { $0.shower() }
    }

    func summonAuroraWhale() {
        guard Cfg.ambientTheme.isAurora else { return }
        scenes.forEach { $0.auroraLayer?.summonWhaleSoon() }
    }

    func nudgeAuroraMeteors() {
        guard Cfg.ambientTheme.isAurora else { return }
        scenes.forEach { $0.auroraLayer?.nudgeMeteorSoon() }
    }

    // MARK: - 雨日场景

    func toggleRainUmbrellas() {
        Cfg.rainUmbrellaEnabled.toggle()
        scenes.forEach { $0.syncUmbrellaWalkersCount() }
        refreshAmbientUI()
    }

    func spawnExtraUmbrellaNow() {
        guard !stopRequested else { return }
        if !Cfg.rainUmbrellaEnabled {
            Cfg.rainUmbrellaEnabled = true
        }
        if Cfg.rainUmbrellaCount < Cfg.rainBuddyLimit {
            Cfg.rainUmbrellaCount += 1
        }
        distributeWalkers()
        refreshAmbientUI()
    }

    func selectRainBuddyPack(_ idx: Int) {
        Cfg.rainBuddyPack = max(0, min(3, idx))
        distributeWalkers()
        refreshAmbientUI()
    }

    func openCustomCompanionMenu(from anchor: NSView) {
        Cfg.rainBuddyPack = 3
        distributeWalkers()
        refreshAmbientUI()

        let menu = NSMenu()
        let header = NSMenuItem(title: "勾选自选伙伴（可多选）", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        let selected = Set(Cfg.customCompanionIDs)
        for kind in RainSpecies.allCases {
            let item = NSMenuItem(title: kind.displayName, action: #selector(toggleCustomCompanionItem(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = kind.identifier
            item.state = selected.contains(kind.identifier) ? .on : .off
            menu.addItem(item)
        }

        let imported = LocalCompanionStore.shared.orderedIDs
        if !imported.isEmpty {
            menu.addItem(.separator())
            for cid in imported {
                guard let desc = LocalCompanionStore.shared.descriptor(for: cid) else { continue }
                let fullID = "custom:\(cid)"
                let item = NSMenuItem(title: "🧩 \(desc.name)", action: #selector(toggleCustomCompanionItem(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = fullID
                item.state = selected.contains(fullID) ? .on : .off
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())
        let importItem = NSMenuItem(title: "➕ 导入本地桌宠文件夹…", action: #selector(importLocalCompanionFolder), keyEquivalent: "")
        importItem.target = self
        menu.addItem(importItem)

        let openDirItem = NSMenuItem(title: "📂 打开桌宠存放目录", action: #selector(openCompanionsDirectory), keyEquivalent: "")
        openDirItem.target = self
        menu.addItem(openDirItem)

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: anchor.bounds.height + 4), in: anchor)
    }

    @objc func toggleCustomCompanionItem(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        var list = Cfg.customCompanionIDs
        if let idx = list.firstIndex(of: id) {
            if list.count > 1 { list.remove(at: idx) }
        } else {
            list.append(id)
        }
        Cfg.customCompanionIDs = list
        Cfg.rainBuddyPack = 3
        distributeWalkers()
        refreshAmbientUI()
    }

    @objc func importLocalCompanionFolder() {
        closeSettings()
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "导入桌宠"
        panel.message = "选择包含 manifest.json 与 PNG 贴图的本地桌宠文件夹"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let desc = try LocalCompanionStore.shared.importFolder(from: url)
            let fullID = "custom:\(desc.id)"
            if !Cfg.customCompanionIDs.contains(fullID) {
                Cfg.customCompanionIDs = Cfg.customCompanionIDs + [fullID]
            }
            Cfg.rainBuddyPack = 3
            distributeWalkers()
            refreshAmbientUI()
        } catch {
            let alert = NSAlert()
            alert.messageText = "导入桌宠失败"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    @objc func openCompanionsDirectory() {
        let dir = LocalCompanionStore.shared.ensureDirectoryExists()
        NSWorkspace.shared.open(dir)
    }

    @objc func toggleRainBuddySfx() {
        Cfg.rainBuddySfxEnabled.toggle()
        if Cfg.rainBuddySfxEnabled {
            BuddySFXEngine.shared.playBuddyGreet()
        } else {
            BuddySFXEngine.shared.stop()
        }
        refreshAmbientUI()
    }

    func adjustUmbrellaCount(_ delta: Int) {
        Cfg.rainUmbrellaCount = max(0, min(Cfg.rainBuddyLimit, Cfg.rainUmbrellaCount + delta))
        if Cfg.rainUmbrellaCount > 0 && !Cfg.rainUmbrellaEnabled {
            Cfg.rainUmbrellaEnabled = true
        }
        distributeWalkers()
        refreshAmbientUI()
    }

    func toggleRainIdleFlood() {
        Cfg.rainIdleFloodEnabled.toggle()
        refreshAmbientUI()
    }

    func selectRainFloodSeconds(_ idx: Int) {
        guard settings.rain.rainFloodOptions.indices.contains(idx) else { return }
        Cfg.rainIdleFloodSeconds = settings.rain.rainFloodOptions[idx]
        if !Cfg.rainIdleFloodEnabled { Cfg.rainIdleFloodEnabled = true }
        refreshAmbientUI()
    }

    func toggleRainFloodPreview() {
        guard !stopRequested else { return }
        scenes.forEach { $0.toggleFloodPreview() }
        refreshAmbientUI()
    }

    func toggleRainAudio() {
        Cfg.rainAudioEnabled.toggle()
        syncRainAudio()
        refreshAmbientUI()
    }

    func applyRainAudioVolume(_ v: Double) {
        Cfg.rainAudioVolume = Float(v)
        if Cfg.ambientTheme.isRain && Cfg.rainAudioEnabled {
            syncRainAudio()
        }
    }

    func toggleRainLightning() {
        Cfg.rainLightningEnabled.toggle()
        refreshAmbientUI()
    }

    func triggerLightningNow() {
        for (i, scene) in scenes.filter({ !$0.isPaused }).enumerated() {
            scene.triggerLightning(manual: true, audible: i == 0)
        }
    }

    // MARK: - 显示与其他设置

    func selectSweepInterval(_ idx: Int) {
        guard settings.winter.sweepOptions.indices.contains(idx) else { return }
        Cfg.sweepInterval = CGFloat(settings.winter.sweepOptions[idx] * 60)
        settings.winter.refreshIntervals()
    }

    func selectReindeerInterval(_ idx: Int) {
        guard settings.winter.reindeerOptions.indices.contains(idx) else { return }
        Cfg.reindeerInterval = CGFloat(settings.winter.reindeerOptions[idx] * 60)
        settings.winter.refreshIntervals()
    }

    func toggleShowOverFullscreen() {
        Cfg.showOverFullscreen.toggle()
        settings.refreshFullscreen()
        syncRendering()
    }

    func toggleSaveBattery() {
        Cfg.saveBattery.toggle()
        settings.refreshBattery()
        for overlay in overlays { overlay.view.preferredFramesPerSecond = targetFrameRate() }
        if Cfg.saveBattery {
            scenes.forEach { $0.trimFlakesToTarget() }
        }
    }

    @objc func toggleLogin() {
        let on = !loginEnabled()
        settings.setLoginSelected(on)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            self.setLogin(on)
            DispatchQueue.main.async {
                self.settings.setLoginSelected(self.loginEnabled())
            }
        }
    }

    func selectAmbientTheme(_ theme: AmbientTheme) {
        guard Cfg.ambientTheme != theme else { return }
        Cfg.ambientTheme = theme
        rebuildOverlays()
        refreshStatusTitle()
        refreshAmbientUI()
        refitSettingsPanelKeepingTop()
    }

    func toggleFocusAutoFade() {
        Cfg.focusAutoFade.toggle()
        refreshAmbientUI()
    }

    @objc func sweepNow() {
        for scene in scenes where !scene.isPaused && !scene.cleanupActive { scene.startCleanup(force: true) }
        refreshStatsLabels()
    }

    @objc func flyNow() {
        for scene in scenes where !scene.isPaused { scene.startReindeer() }
    }

    @objc func summonSantaNow() {
        for scene in scenes where !scene.isPaused { scene.startReindeer(forceWithSanta: true) }
    }

    @objc func toggleJingle() {
        Cfg.jingle.toggle()
        settings.winter.refreshJingle()
    }
}
