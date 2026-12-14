import Cocoa

/// 面板持有控件，动作通过弱引用回到 AppDelegate；场景始终从当前 overlays 读取。
@MainActor final class SettingsPanelController {
    static let width: CGFloat = 538
    let winter = WinterSettingsSection()
    let rain = RainSettingsSection()
    let aurora = AuroraSettingsSection()

    private var statusBadgeLabel: NSTextField?
    private var statusDot: NSView?
    private var pausePill: PillButton?
    private var flakesStatChip: NSTextField?
    private var snowmenStatChip: NSTextField?
    private var tripsStatChip: NSTextField?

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

    private var fullscreenAvoidPill: PillButton?

    private var axPill: PillButton?
    private var tipLabel: NSTextField?
    private var batteryPill: PillButton?
    private var loginPill: PillButton?
    private var saverIdlePill: PillButton?

    // 桌面世界与雨雪共用控件
    private var panelBackdrop: PanelBackdropView?
    private var panelSnowOverlay: PanelSnowOverlayView?
    private var heroTitleLabel: NSTextField?
    private var chipRowView: NSView?
    private var themePills: [(AmbientTheme, PillButton)] = []
    private var focusFadePill: PillButton?

    private var weatherCardView: NSView?
    private var driftRowView: NSView?
    private var rainSpeedRowView: NSView?
    private var saverBtnView: NSView?
    private var displayPills: [(WeatherDisplayMode, PillButton)] = []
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

    func makePanel(for app: AppDelegate) -> SettingsPanel {
        let content = buildSettingsView(for: app)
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
        return p
    }

    func buildSettingsView(for app: AppDelegate) -> NSView {
        displayPills.removeAll()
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
            outer.widthAnchor.constraint(equalToConstant: Self.width),
            root.topAnchor.constraint(equalTo: outer.topAnchor),
            root.bottomAnchor.constraint(equalTo: outer.bottomAnchor),
            root.leadingAnchor.constraint(equalTo: outer.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: outer.trailingAnchor),
        ])

        addHeader(to: root, app: app)
        addWorldBar(to: root, app: app)
        winter.addQuickActions(to: root, app: app)
        addColumns(to: root, app: app)
        rain.addSurfaceCard(to: root, app: app)
        addFooter(to: root, app: app)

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

        refreshSettingsView(for: app)
        return outer
    }

    private func addColumns(to root: NSStackView, app: AppDelegate) {
        // 3. 三个世界复用同一组双栏，极夜用独立卡片替换雨雪控件。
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

        winter.addMusicCard(to: leftCol, app: app)
        winter.addPartyCard(to: leftCol, app: app) { addDisplayRow(to: $0, app: app) }
        rain.addStudioCard(to: leftCol, app: app) { addDisplayRow(to: $0, app: app) }

        // --- 右栏 (253pt)：天气微调 + 顶部彩灯/雨日落点 ---
        let rightCol = NSStackView()
        rightCol.orientation = .vertical
        rightCol.alignment = .leading
        rightCol.spacing = 8
        rightCol.translatesAutoresizingMaskIntoConstraints = false
        rightCol.setHuggingPriority(.required, for: .vertical)
        rightCol.widthAnchor.constraint(equalToConstant: 253).isActive = true

        addWeatherCard(to: rightCol, app: app)
        winter.addPlowCard(to: rightCol, app: app)
        winter.addGarlandCard(to: rightCol, app: app)
        aurora.addCards(left: leftCol, right: rightCol, app: app) { addDisplayRow(to: $0, app: app) }

        columns.addArrangedSubview(leftCol)
        columns.addArrangedSubview(rightCol)
        root.addArrangedSubview(columns)
    }

    private func addHeader(to root: NSStackView, app: AppDelegate) {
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
        pauseBtn.onTap = { [weak app] in app?.togglePause() }
        pausePill = pauseBtn

        let quitBtn = PillButton(title: "✖", size: 11, weight: .bold,
                                 bg: NSColor(calibratedWhite: 1, alpha: 0.09),
                                 radius: 13, height: 26)
        quitBtn.onTap = { [weak app] in app?.quitApp() }

        let hSpacer = NSView()
        hSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        heroRow.addArrangedSubview(titleCol)
        heroRow.addArrangedSubview(chipRow)
        heroRow.addArrangedSubview(hSpacer)
        heroRow.addArrangedSubview(pauseBtn)
        heroRow.addArrangedSubview(quitBtn)
        root.addArrangedSubview(heroCard)
        heroCard.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true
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

    private func addWorldBar(to root: NSStackView, app: AppDelegate) {
        // 1B. 桌面世界切换条与通用开关
        let worldBarCard = CardView(radius: 12,
                                    bg: NSColor(calibratedRed: 0.12, green: 0.16, blue: 0.30, alpha: 0.84),
                                    border: PanelTheme.accentCyan.withAlphaComponent(0.24))
        let worldRow = NSStackView()
        worldRow.orientation = .horizontal
        worldRow.alignment = .centerY
        worldRow.spacing = 5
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
                               radius: 10, height: 24, padX: 7)
            p.onTap = { [weak app] in app?.selectAmbientTheme(theme) }
            worldRow.addArrangedSubview(p)
            themePills.append((theme, p))
        }

        let wbSpacer = NSView()
        wbSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        worldRow.addArrangedSubview(wbSpacer)

        let fsAvoidBtn = PillButton(title: "🎬 全屏避让", size: 9.8, weight: .medium,
                                    bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                                    activeBg: PanelTheme.accentCyan.withAlphaComponent(0.36),
                                    showDot: true, radius: 9.5, height: 23, padX: 6)
        fsAvoidBtn.toolTip = "开启后，全屏看视频或演示时自动隐藏并暂停渲染"
        fsAvoidBtn.onTap = { [weak app] in app?.toggleShowOverFullscreen() }
        fullscreenAvoidPill = fsAvoidBtn
        worldRow.addArrangedSubview(fsAvoidBtn)

        let ffBtn = PillButton(title: "🧘 专注淡出", size: 9.8, weight: .medium,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentMint.withAlphaComponent(0.36),
                               showDot: true, radius: 9.5, height: 23, padX: 6)
        ffBtn.toolTip = "开启后，敲键盘打字时自动淡出，停手 2.8 秒后恢复"
        ffBtn.onTap = { [weak app] in app?.toggleFocusAutoFade() }
        focusFadePill = ffBtn
        worldRow.addArrangedSubview(ffBtn)

        root.addArrangedSubview(worldBarCard)
        worldBarCard.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -26).isActive = true
    }

    private func addDisplayRow(to stack: NSStackView, app: AppDelegate) {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 5
        row.addArrangedSubview(makeLabel("显示屏", size: 9.5, color: PanelTheme.subText))
        for mode in WeatherDisplayMode.allCases {
            let pill = PillButton(title: mode.title, size: 9.5, weight: .semibold,
                                  bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                                  activeBg: PanelTheme.accentCyan.withAlphaComponent(0.36),
                                  radius: 7, height: 20, padX: 8)
            pill.toolTip = mode == .all ? "伙伴总数不变，可按住伙伴拖到另一块屏幕" : "各世界分别记忆，只有一块屏幕时自动使用主屏"
            pill.onTap = { [weak app] in
                guard let app, Cfg.displayMode != mode else { return }
                Cfg.displayMode = mode
                app.rebuildOverlays()
                app.refreshAmbientUI()
            }
            row.addArrangedSubview(pill)
            displayPills.append((mode, pill))
        }
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(spacer)
        stack.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -20).isActive = true
    }

    private func addWeatherCard(to rightCol: NSStackView, app: AppDelegate) {
        let weatherCard = CardView()
        weatherCardView = weatherCard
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

        let (rsRow, rsSlider, rsBadge) = makeSettingsSliderRow(
            title: "雨滴速度", min: 0.35, max: 1.80, value: Double(Cfg.rainFallSpeed),
            leftHint: "缓落", rightHint: "疾驰",
            symbol: "gauge.with.needle.fill",
            colors: [PanelTheme.accentCyan, PanelTheme.accentMint],
            iconTint: NSColor(calibratedRed: 0.08, green: 0.36, blue: 0.56, alpha: 1)
        ) { [weak app] v in app?.applyRainSpeed(v) }
        rainSpeedSlider = rsSlider; rainSpeedBadge = rsBadge
        weatherStack.addArrangedSubview(rsRow)
        rainSpeedRowView = rsRow

        let (sfRow, sfSlider, sfBadge) = makeSettingsSliderRow(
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
        ) { [weak app] v in app?.applySnowfall(v) }
        snowfallSlider = sfSlider; snowfallBadge = sfBadge
        weatherStack.addArrangedSubview(sfRow)

        let (fszRow, fszSlider, fszBadge) = makeSettingsSliderRow(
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
        ) { [weak app] v in app?.applyFlakeSize(v) }
        flakeSizeSlider = fszSlider; flakeSizeBadge = fszBadge
        weatherStack.addArrangedSubview(fszRow)

        let (wdRow, wdSlider, wdBadge) = makeSettingsSliderRow(
            title: "风力风向", min: -1.0, max: 1.0, value: Double(Cfg.windBias),
            leftHint: "← 左风", rightHint: "右风 →",
            symbol: "wind",
            colors: [PanelTheme.accentMint, PanelTheme.accentCyan],
            iconTint: NSColor(calibratedRed: 0.08, green: 0.42, blue: 0.52, alpha: 1),
            centered: true
        ) { [weak app] v in app?.applyWind(v) }
        windSlider = wdSlider; windBadge = wdBadge
        weatherStack.addArrangedSubview(wdRow)

        let (ddRow, ddSlider, ddBadge) = makeSettingsSliderRow(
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
        ) { [weak app] v in app?.applyDrift(v) }
        driftSlider = ddSlider; driftBadge = ddBadge
        weatherStack.addArrangedSubview(ddRow)
        driftRowView = ddRow

        for r in [rsRow, sfRow, fszRow, wdRow, ddRow] {
            r.widthAnchor.constraint(equalTo: weatherStack.widthAnchor, constant: -20).isActive = true
        }
        rightCol.addArrangedSubview(weatherCard)
        weatherCard.widthAnchor.constraint(equalTo: rightCol.widthAnchor).isActive = true
    }

    private func addFooter(to root: NSStackView, app: AppDelegate) {
        // 4. 底栏（低性能模式 + 开机自启 + 辅助功能精确贴合 Dock 提示）
        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.alignment = .centerY
        footer.spacing = 7
        let batBtn = PillButton(title: "🍃 低性能模式", size: 10, weight: .medium,
                                activeBg: PanelTheme.accentMint.withAlphaComponent(0.32),
                                showDot: true, radius: 12, height: 23)
        batBtn.toolTip = "开启后降为 30fps、减少粒子与特效密度，降低 CPU/GPU 占用"
        batBtn.onTap = { [weak app] in app?.toggleSaveBattery() }
        batteryPill = batBtn

        let logBtn = PillButton(title: "⏻ 开机自启", size: 10, weight: .medium,
                                activeBg: PanelTheme.accentMint.withAlphaComponent(0.32),
                                showDot: true, radius: 12, height: 23)
        logBtn.onTap = { [weak app] in app?.toggleLogin() }
        loginPill = logBtn

        let saverBtn = PillButton(title: "🎄 圣诞屏保", size: 10, weight: .semibold,
                                  bg: PanelTheme.accentViolet.withAlphaComponent(0.34),
                                  radius: 12, height: 23)
        saverBtn.onTap = { [weak app] in app?.startAuroraScreensaverNow() }
        saverBtnView = saverBtn

        let idleBtn = PillButton(title: "⏱ 关", size: 9.5, weight: .medium,
                                 activeBg: PanelTheme.accentCyan.withAlphaComponent(0.32),
                                 showDot: true, radius: 12, height: 23)
        idleBtn.onTap = { [weak app] in app?.cycleScreensaverIdle() }
        saverIdlePill = idleBtn

        let axBtn = PillButton(title: "🎯 精确贴合 Dock（去授权）", size: 10, weight: .semibold,
                               textColor: NSColor(calibratedWhite: 0.08, alpha: 1.0),
                               bg: PanelTheme.accentGold.withAlphaComponent(0.95),
                               activeBg: PanelTheme.accentMint.withAlphaComponent(0.26),
                               showDot: true, radius: 12, height: 23)
        axBtn.onTap = { [weak app] in
            guard let app, let scene = app.overlays.first?.scene else { return }
            if scene.dockTracker.refreshTrust() {
                app.scenes.forEach { $0.dockAcc = 1.0 }
                app.refreshSettingsView()
            } else {
                scene.dockTracker.requestTrustAndOpenSettings()
                app.closeSettings()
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
    }

    // MARK: - 控件状态同步

    func refreshSettingsView(for app: AppDelegate) {
        refreshAmbientUI(for: app)
        if Cfg.ambientTheme.isWinter { winter.refresh() }
        refreshDockStatus(for: app)
        refreshBattery()
        setLoginSelected(app.loginEnabled())
        refreshIdle()
        refreshStatsLabels()
    }

    func refreshAmbientUI(for app: AppDelegate) {
        let theme = Cfg.ambientTheme
        refreshStatus(for: app)
        heroTitleLabel?.stringValue = theme.heroTitle
        chipRowView?.isHidden = !theme.isWinter
        saverBtnView?.isHidden = !theme.isWinter
        saverIdlePill?.isHidden = !theme.isWinter
        panelBackdrop?.applyTheme(theme)
        panelSnowOverlay?.applyTheme(theme)
        for (world, pill) in themePills { pill.isSelectedState = world == theme }
        for (mode, pill) in displayPills { pill.isSelectedState = mode == Cfg.displayMode }
        focusFadePill?.isSelectedState = Cfg.focusAutoFade
        refreshFullscreen()
        weatherCardView?.isHidden = theme.isAurora
        if !theme.isAurora { refreshWeather(for: theme) }
        winter.setVisible(theme.isWinter)
        rain.setVisible(theme.isRain)
        if theme.isRain { rain.refresh(previewActive: app.overlays.first?.scene.isFloodPreviewActive == true) }
        aurora.setVisible(theme.isAurora)

        let needDockAX = !theme.isAurora && app.overlays.first?.scene.needsDockTracking == true
        axPill?.isHidden = !needDockAX
        tipLabel?.isHidden = needDockAX
        switch theme {
        case .winter: tipLabel?.stringValue = "拖动雪球叠三层可成雪人 · 点击小狗互动"
        case .rain: tipLabel?.stringValue = "点击雨天伙伴打招呼，拖动可放飞"
        case .aurora: tipLabel?.stringValue = "关闭自动流星后，仍可手动召唤流星雨"
        }
    }

    private func refreshStatus(for app: AppDelegate) {
        if app.stopRequested {
            statusBadgeLabel?.stringValue = "已暂停"
            statusDot?.layer?.backgroundColor = NSColor.systemGray.cgColor
        } else if app.hiddenForFullscreen {
            statusBadgeLabel?.stringValue = "全屏暂停中"
            statusDot?.layer?.backgroundColor = PanelTheme.accentGold.cgColor
        } else {
            let isFaded = app.overlays.first?.scene.isFocusFaded == true
            let focusNote = isFaded ? " · 专注淡出中" : ""
            statusBadgeLabel?.stringValue = "\(Cfg.ambientTheme.statusVerb)\(focusNote)"
            statusDot?.layer?.backgroundColor = (isFaded ? PanelTheme.accentCyan : PanelTheme.accentMint).cgColor
        }
        pausePill?.setTitle(app.stopRequested ? "▶ 继续" : "⏸ 暂停")
        pausePill?.isSelectedState = app.stopRequested
    }

    private func refreshDockStatus(for app: AppDelegate) {
        guard axPill?.isHidden == false, let scene = app.overlays.first?.scene else { return }
        let trusted = scene.dockTracker.refreshTrust()
        if trusted || !app.scenes.contains(where: { $0.dockIsEstimated }) {
            axPill?.setTitle("✅ 精确贴合 Dock 已开启")
            axPill?.setTextColor(PanelTheme.titleText)
            axPill?.isSelectedState = true
        } else {
            axPill?.setTitle("🎯 精确贴合 Dock（去授权）")
            axPill?.setTextColor(NSColor(calibratedWhite: 0.08, alpha: 1.0))
            axPill?.isSelectedState = false
        }
    }

    private func refreshWeather(for theme: AmbientTheme) {
        driftRowView?.isHidden = !theme.isWinter
        rainSpeedRowView?.isHidden = !theme.isRain
        snowfallSlider?.setSymbol(theme.sfSymbol)
        snowfallSlider?.setTrackSnowVisible(theme.isWinter)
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
        snowfallSlider?.doubleValue = Double(Cfg.targetFlakes)
        flakeSizeSlider?.doubleValue = Double(Cfg.flakeSizeScale)
        windSlider?.doubleValue = Double(Cfg.windBias)
        driftSlider?.doubleValue = Double(Cfg.driftDepth)
        rainSpeedSlider?.doubleValue = Double(Cfg.rainFallSpeed)
        refreshIntensity()
        refreshSize()
        refreshWind()
        refreshDepth()
        refreshRainSpeed()
    }

    func refreshIntensity() {
        snowfallBadge?.stringValue = " \(snowfallLabel(Cfg.targetFlakes)) "
    }

    func refreshSize() {
        flakeSizeBadge?.stringValue = " \(flakeSizeLabel(Cfg.flakeSizeScale)) "
    }

    func refreshWind() {
        if Cfg.windBias == 0 { windSlider?.doubleValue = 0 }
        windBadge?.stringValue = " \(windLabel(Cfg.windBias)) "
    }

    func refreshDepth() {
        driftBadge?.stringValue = " \(Int(round(Cfg.driftDepth))) pt "
    }

    func refreshRainSpeed() {
        rainSpeedBadge?.stringValue = " \(rainSpeedLabel(Cfg.rainFallSpeed)) "
    }

    func refreshIdle() {
        saverIdlePill?.setTitle(idleLabel(Cfg.screensaverIdleSeconds))
        saverIdlePill?.isSelectedState = Cfg.screensaverIdleSeconds > 0
    }

    func refreshFullscreen() { fullscreenAvoidPill?.isSelectedState = !Cfg.showOverFullscreen }
    func refreshBattery() { batteryPill?.isSelectedState = Cfg.saveBattery }
    func setLoginSelected(_ selected: Bool) { loginPill?.isSelectedState = selected }

    func refreshStatsLabels() {
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        flakesStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.flakesToday)) ?? "\(Stats.shared.flakesToday)"
        snowmenStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.snowmenBuilt)) ?? "\(Stats.shared.snowmenBuilt)"
        tripsStatChip?.stringValue = fmt.string(from: NSNumber(value: Stats.shared.plowTrips)) ?? "\(Stats.shared.plowTrips)"
    }

    private func snowfallLabel(_ n: Int) -> String {
        let levels = Cfg.ambientTheme.intensityLevels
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

    private func idleLabel(_ sec: Int) -> String {
        if sec <= 0 { return "⏱ 关" }
        return sec < 60 ? "⏱ \(sec)秒" : "⏱ \(sec / 60)分"
    }
}

@MainActor
func makeSettingsSliderRow(title: String, min: Double, max: Double, value: Double,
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
