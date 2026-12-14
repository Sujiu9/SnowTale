import Cocoa

@MainActor final class RainSettingsSection {

    private var rainStudioCardView: NSView?
    private var rainSoundSwitch: ToggleSwitchView?
    private var rainVolumeSlider: FestiveSliderView?
    private var rainLightningPill: PillButton?
    private var rainUmbrellaCountLabel: NSTextField?
    private var rainUmbrellaSwitch: ToggleSwitchView?
    private var rainBuddyPackPills: [PillButton] = []
    private var rainBuddySfxSwitch: ToggleSwitchView?
    private var rainBuddyDockSwitch: ToggleSwitchView?
    private var rainIdleFloodSwitch: ToggleSwitchView?
    private var rainFloodPills: [PillButton] = []
    let rainFloodOptions = [0, 15, 20, 45, 90]
    private var rainFloodPreviewPill: PillButton?
    private var tideLifeSwitch: ToggleSwitchView?
    private var rainFloodSlider: FestiveSliderView?
    private var rainFloodValue: NSTextField?
    private var rainWindowFlowRowView: NSView?
    private var rainWindowFlowSwitch: ToggleSwitchView?
    private var rainDockRowView: NSView?
    private var rainDockSwitch: ToggleSwitchView?
    private var rainSurfaceCardView: NSView?

    func addStudioCard(to leftCol: NSStackView, app: AppDelegate, addDisplayRow: (NSStackView) -> Void) {
        // 3B-alt. 雨日童话专属卡片（窗外雨声合成器 + 远雷闪电 + 雨天伙伴 + 空闲涨水游鱼）
        let rainCard = CardView()
        let rainStack = NSStackView()
        rainStack.orientation = .vertical
        rainStack.alignment = .leading
        rainStack.spacing = 6.5
        rainStack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        rainStack.translatesAutoresizingMaskIntoConstraints = false
        rainStack.setHuggingPriority(.required, for: .vertical)
        rainCard.addSubview(rainStack)
        NSLayoutConstraint.activate([
            rainStack.topAnchor.constraint(equalTo: rainCard.topAnchor),
            rainStack.bottomAnchor.constraint(equalTo: rainCard.bottomAnchor),
            rainStack.leadingAnchor.constraint(equalTo: rainCard.leadingAnchor),
            rainStack.trailingAnchor.constraint(equalTo: rainCard.trailingAnchor),
        ])

        addSoundControls(to: rainStack, app: app)
        addBuddyControls(to: rainStack, app: app)
        addDisplayRow(rainStack)
        addTideControls(to: rainStack, app: app)

        leftCol.addArrangedSubview(rainCard)
        rainCard.widthAnchor.constraint(equalTo: leftCol.widthAnchor).isActive = true
        rainStudioCardView = rainCard
    }

    private func addSoundControls(to rainStack: NSStackView, app: AppDelegate) {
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
        rsSw.onTap = { [weak app] in app?.toggleRainAudio() }
        rainSoundSwitch = rsSw
        rsHeader.addArrangedSubview(rsTitle)
        rsHeader.addArrangedSubview(rsSp)
        rsHeader.addArrangedSubview(rsSw)
        rainStack.addArrangedSubview(rsHeader)
        rsHeader.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let rVolRow = NSStackView()
        rVolRow.orientation = .horizontal
        rVolRow.alignment = .centerY
        rVolRow.spacing = 6
        let rVolLo = makeLabel("🔈", size: 10, color: PanelTheme.subText)
        let rVolS = FestiveSliderView(min: 0, max: 1, value: Double(Cfg.rainAudioVolume),
                                      symbol: "cloud.rain.fill",
                                      colors: [PanelTheme.accentCyan, PanelTheme.accentMint],
                                      iconTint: NSColor(calibratedRed: 0.08, green: 0.34, blue: 0.56, alpha: 1))
        rVolS.onChange = { [weak app] v in app?.applyRainAudioVolume(v) }
        rainVolumeSlider = rVolS
        let rVolHi = makeLabel("🔊", size: 10, color: PanelTheme.subText)
        rVolRow.addArrangedSubview(rVolLo)
        rVolRow.addArrangedSubview(rVolS)
        rVolRow.addArrangedSubview(rVolHi)
        rainStack.addArrangedSubview(rVolRow)
        rVolRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let sfxRow = NSStackView()
        sfxRow.orientation = .horizontal
        sfxRow.alignment = .centerY
        sfxRow.spacing = 5
        let sfxSw = ToggleSwitchView()
        sfxSw.onTint = PanelTheme.accentGold
        sfxSw.setSymbol("bell.fill")
        sfxSw.isOn = Cfg.rainBuddySfxEnabled
        sfxSw.toolTip = "控制点击、打招呼、落水和拖拽音效，不影响雨声与远雷"
        sfxSw.onTap = { [weak app] in app?.toggleRainBuddySfx() }
        rainBuddySfxSwitch = sfxSw
        let sfxSp = NSView(); sfxSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        sfxRow.addArrangedSubview(makeLabel("🔔 小精灵音效", size: 10.2, weight: .semibold, color: PanelTheme.accentGold))
        sfxRow.addArrangedSubview(sfxSw)
        sfxRow.addArrangedSubview(sfxSp)
        let dockWalk = ToggleSwitchView()
        dockWalk.onTint = PanelTheme.accentMint
        dockWalk.setSymbol("pawprint.fill")
        dockWalk.isOn = Cfg.rainBuddyDockEnabled
        dockWalk.toolTip = "伙伴会主动跳上底部 Dock 散步，也可以拖上去。与落雨溅水开关独立。"
        dockWalk.onTap = { [weak app] in
            Cfg.rainBuddyDockEnabled.toggle()
            app?.scenes.forEach { $0.dockAcc = 1 }
            app?.refreshAmbientUI()
        }
        rainBuddyDockSwitch = dockWalk
        sfxRow.addArrangedSubview(makeLabel("Dock 散步", size: 10.2, weight: .semibold))
        sfxRow.addArrangedSubview(dockWalk)
        rainStack.addArrangedSubview(sfxRow)
        sfxRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let thunderRow = NSStackView()
        thunderRow.orientation = .horizontal
        thunderRow.alignment = .centerY
        thunderRow.spacing = 5
        let boltNowBtn = PillButton(title: "⚡ 闪电", size: 9.8, weight: .semibold,
                                    bg: PanelTheme.accentGold.withAlphaComponent(0.28),
                                    radius: 9, height: 23)
        boltNowBtn.onTap = { [weak app] in app?.triggerLightningNow() }
        let downpourBtn = PillButton(title: "🌧️ 倾盆阵雨", size: 9.8, weight: .semibold,
                                     bg: PanelTheme.accentCyan.withAlphaComponent(0.26),
                                     radius: 9, height: 23)
        downpourBtn.onTap = { [weak app] in app?.snowBurstNow() }
        let autoBoltBtn = PillButton(title: "⛈️ 自动闪", size: 9.5, weight: .medium,
                                     bg: NSColor(calibratedWhite: 1, alpha: 0.06),
                                     activeBg: PanelTheme.accentCyan.withAlphaComponent(0.36),
                                     showDot: true, radius: 9, height: 23)
        autoBoltBtn.onTap = { [weak app] in app?.toggleRainLightning() }
        rainLightningPill = autoBoltBtn
        let thSp = NSView(); thSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        thunderRow.addArrangedSubview(boltNowBtn)
        thunderRow.addArrangedSubview(downpourBtn)
        thunderRow.addArrangedSubview(thSp)
        thunderRow.addArrangedSubview(autoBoltBtn)
        rainStack.addArrangedSubview(thunderRow)
        thunderRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true
    }

    private func addBuddyControls(to rainStack: NSStackView, app: AppDelegate) {
        // 雨天伙伴总开关 + 数量调节
        let umbRow = NSStackView()
        umbRow.orientation = .horizontal
        umbRow.alignment = .centerY
        umbRow.spacing = 4.5
        let umbLbl = makeLabel("🐾 雨天伙伴（3位）", size: 10.2, weight: .semibold)
        rainUmbrellaCountLabel = umbLbl
        let umbSp = NSView(); umbSp.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let umbMinus = PillButton(title: "−", size: 10.5, weight: .bold, bg: NSColor(calibratedWhite: 1, alpha: 0.08), radius: 7, height: 20)
        umbMinus.onTap = { [weak app] in app?.adjustUmbrellaCount(-1) }
        let umbPlus = PillButton(title: "+", size: 10.5, weight: .bold, bg: PanelTheme.accentCyan.withAlphaComponent(0.32), radius: 7, height: 20)
        umbPlus.onTap = { [weak app] in app?.adjustUmbrellaCount(1) }
        let umbSw = ToggleSwitchView()
        umbSw.onTint = PanelTheme.accentGold
        umbSw.setSymbol("pawprint.fill")
        umbSw.isOn = Cfg.rainUmbrellaEnabled
        umbSw.onTap = { [weak app] in app?.toggleRainUmbrellas() }
        rainUmbrellaSwitch = umbSw
        umbRow.addArrangedSubview(umbLbl)
        umbRow.addArrangedSubview(umbSp)
        umbRow.addArrangedSubview(umbMinus)
        umbRow.addArrangedSubview(umbPlus)
        umbRow.addArrangedSubview(umbSw)
        rainStack.addArrangedSubview(umbRow)
        umbRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let packRow = NSStackView()
        packRow.orientation = .horizontal
        packRow.alignment = .centerY
        packRow.spacing = 4
        let packLbl = makeLabel("阵容", size: 9.2, color: PanelTheme.subText)
        packLbl.setContentHuggingPriority(.required, for: .horizontal)
        packRow.addArrangedSubview(packLbl)
        let packPills = NSStackView()
        packPills.orientation = .horizontal
        packPills.distribution = .fillEqually
        packPills.spacing = 4
        rainBuddyPackPills.removeAll()
        for (idx, title) in ["🌈 混搭", "🐱 萌宠", "✨ 吉卜力", "⭐ 自选"].enumerated() {
            let p = PillButton(title: title, size: 8.4, weight: .semibold,
                               bg: NSColor(calibratedWhite: 1, alpha: 0.05),
                               activeBg: PanelTheme.accentGold.withAlphaComponent(0.36),
                               radius: 7, height: 19, padX: 4)
            p.onTap = { [weak app, weak p] in
                if idx == 3, let anchor = p {
                    app?.openCustomCompanionMenu(from: anchor)
                } else {
                    app?.selectRainBuddyPack(idx)
                }
            }
            packPills.addArrangedSubview(p)
            rainBuddyPackPills.append(p)
        }
        packRow.addArrangedSubview(packPills)
        rainStack.addArrangedSubview(packRow)
        packRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true
    }

    private func addTideControls(to rainStack: NSStackView, app: AppDelegate) {
        // 底部水洼与空闲涨水总开关（关闭即彻底隐藏底部水面，不强行常驻）
        let floodHeader = NSStackView()
        floodHeader.orientation = .horizontal
        floodHeader.alignment = .centerY
        let flTitle = makeLabel("🌊 底部水洼与空闲涨水", size: 10.2, weight: .semibold)
        let flSw = ToggleSwitchView()
        flSw.onTint = PanelTheme.accentMint
        flSw.setSymbol("drop.fill")
        flSw.isOn = Cfg.rainIdleFloodEnabled
        flSw.onTap = { [weak app] in app?.toggleRainIdleFlood() }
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
            p.onTap = { [weak app] in app?.selectRainFloodSeconds(idx) }
            flPills.addArrangedSubview(p)
            rainFloodPills.append(p)
        }
        floodIntRow.addArrangedSubview(flPills)
        rainStack.addArrangedSubview(floodIntRow)
        floodIntRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let heightRow = NSStackView()
        heightRow.orientation = .horizontal
        heightRow.alignment = .centerY
        heightRow.spacing = 6
        let tide = FestiveSliderView(min: 5, max: 100, value: Double(Cfg.rainFloodPercent),
                                     symbol: "water.waves", colors: [PanelTheme.accentCyan, PanelTheme.accentMint],
                                     iconTint: NSColor(calibratedRed: 0.08, green: 0.34, blue: 0.56, alpha: 1))
        tide.toolTip = "相对各自屏幕的高度，100% 覆盖全屏。可在体验涨水时实时调节。"
        let value = makeLabel("\(Cfg.rainFloodPercent)%", size: 10, weight: .semibold, color: PanelTheme.accentCyan)
        value.alignment = .right
        value.widthAnchor.constraint(equalToConstant: 34).isActive = true
        tide.onChange = { [weak value] number in
            Cfg.rainFloodPercent = max(5, min(100, Int(number.rounded())))
            value?.stringValue = "\(Cfg.rainFloodPercent)%"
        }
        rainFloodSlider = tide
        rainFloodValue = value
        heightRow.addArrangedSubview(makeLabel("潮水高度", size: 9.5, color: PanelTheme.subText))
        heightRow.addArrangedSubview(tide)
        heightRow.addArrangedSubview(value)
        rainStack.addArrangedSubview(heightRow)
        heightRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true

        let floodBtn = PillButton(title: "🌊 预览涨潮", size: 10, weight: .semibold,
                                  bg: PanelTheme.accentCyan.withAlphaComponent(0.24),
                                  activeBg: PanelTheme.accentMint.withAlphaComponent(0.42),
                                  showDot: true, radius: 9, height: 24)
        floodBtn.onTap = { [weak app] in app?.toggleRainFloodPreview() }
        rainFloodPreviewPill = floodBtn
        let lifeToggle = ToggleSwitchView()
        lifeToggle.onTint = PanelTheme.accentMint
        lifeToggle.setSymbol("fish.fill")
        lifeToggle.toolTip = "涨潮时显示热带鱼、海龟、水母、小虾和章鱼，关闭后保留海床、水波与气泡"
        lifeToggle.onTap = { [weak app] in
            Cfg.tideLifeEnabled.toggle()
            app?.refreshAmbientUI()
        }
        tideLifeSwitch = lifeToggle
        let previewRow = NSStackView(views: [floodBtn, makeLabel("海洋生物", size: 10, weight: .semibold), lifeToggle])
        previewRow.orientation = .horizontal
        previewRow.alignment = .centerY
        previewRow.spacing = 8
        floodBtn.setContentHuggingPriority(.defaultLow, for: .horizontal)
        rainStack.addArrangedSubview(previewRow)
        previewRow.widthAnchor.constraint(equalTo: rainStack.widthAnchor, constant: -20).isActive = true
    }

    func addSurfaceCard(to root: NSStackView, app: AppDelegate) {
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
        shakeBtn.onTap = { [weak app] in app?.shakeItOffNow() }
        let rwSw = ToggleSwitchView()
        rwSw.onTint = PanelTheme.accentCyan
        rwSw.setSymbol("drop.fill")
        rwSw.isOn = Cfg.snowOnWindows
        rwSw.onTap = { [weak app] in app?.toggleSnowOnWindows() }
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
        rdSw.onTap = { [weak app] in app?.toggleSnowOnDock() }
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
    }

    // MARK: - 控件状态同步

    func setVisible(_ visible: Bool) {
        rainStudioCardView?.isHidden = !visible
        rainSurfaceCardView?.isHidden = !visible
        rainWindowFlowRowView?.isHidden = !visible
        rainDockRowView?.isHidden = !visible
    }

    func setWindowFlow(_ enabled: Bool) { rainWindowFlowSwitch?.isOn = enabled }
    func setDockRain(_ enabled: Bool) { rainDockSwitch?.isOn = enabled }

    func refresh(previewActive: Bool) {
        setWindowFlow(Cfg.snowOnWindows)
        setDockRain(Cfg.snowOnDock)
        rainSoundSwitch?.isOn = Cfg.rainAudioEnabled
        rainVolumeSlider?.doubleValue = Double(Cfg.rainAudioVolume)
        rainLightningPill?.isSelectedState = Cfg.rainLightningEnabled
        let activeUmbrellas = Cfg.rainUmbrellaEnabled ? Cfg.rainUmbrellaCount : 0
        rainUmbrellaCountLabel?.stringValue = "🐾 雨天伙伴（\(activeUmbrellas)位）"
        rainUmbrellaSwitch?.isOn = Cfg.rainUmbrellaEnabled
        for (idx, p) in rainBuddyPackPills.enumerated() {
            p.isSelectedState = (idx == Cfg.rainBuddyPack)
        }
        rainBuddySfxSwitch?.isOn = Cfg.rainBuddySfxEnabled
        rainBuddyDockSwitch?.isOn = Cfg.rainBuddyDockEnabled
        rainIdleFloodSwitch?.isOn = Cfg.rainIdleFloodEnabled
        rainFloodSlider?.doubleValue = Double(Cfg.rainFloodPercent)
        rainFloodValue?.stringValue = "\(Cfg.rainFloodPercent)%"
        for (idx, p) in rainFloodPills.enumerated() {
            p.isSelectedState = (rainFloodOptions[idx] == Cfg.rainIdleFloodSeconds)
        }
        rainFloodPreviewPill?.isSelectedState = previewActive
        rainFloodPreviewPill?.setTitle(previewActive ? "🌊 结束预览" : "🌊 预览涨潮")
        tideLifeSwitch?.isOn = Cfg.tideLifeEnabled
    }
}
