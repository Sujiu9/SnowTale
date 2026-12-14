import Cocoa

@MainActor final class AuroraSettingsSection {
    private let mint = AmbientTheme.aurora.accentColor
    private var cards: [CardView] = []
    private var palettePills: [PresetPill] = []
    private var refreshControls: [() -> Void] = []

    func addCards(left: NSStackView, right: NSStackView, app: AppDelegate,
                  addDisplayRow: (NSStackView) -> Void) {
        cards.removeAll()
        palettePills.removeAll()
        refreshControls.removeAll()
        let theme = AmbientTheme.aurora
        let light = makeCard(in: left, title: theme.weatherSectionTitle)
        addPalette(to: light)
        addSlider(to: light, meta: theme.intensityMeta, symbol: "sun.max.fill",
                  value: { Cfg.auroraBrightness }) { Cfg.auroraBrightness = $0 }
        addSlider(to: light, meta: theme.sizeMeta, symbol: "arrow.up.and.down",
                  range: Cfg.auroraHeightRange, value: { Cfg.auroraHeight }) { Cfg.auroraHeight = $0 }
        addSlider(to: light, meta: ("飞舞速度", "舒缓", "轻快"), symbol: "wind",
                  range: Cfg.auroraSpeedRange, multiplier: true, value: { Cfg.auroraSpeed }) { Cfg.auroraSpeed = $0 }
        addDisplayRow(light)

        let sky = makeCard(in: right, title: "🏮 星灯与伙伴")
        addSlider(to: sky, meta: theme.depthMeta, symbol: "sparkles",
                  value: { Cfg.auroraStars }) { Cfg.auroraStars = $0 }
        addSlider(to: sky, meta: ("流星频率", "关闭", "频繁"), symbol: "star.fill",
                  range: Cfg.auroraMeteorRange, multiplier: true,
                  value: { Cfg.auroraMeteorRate }) { [weak app] v in
            let wasOff = Cfg.auroraMeteorRate <= 0.01
            Cfg.auroraMeteorRate = v
            if wasOff && v > 0.01 { app?.nudgeAuroraMeteors() }
        }
        addRow(to: sky, views: [
            toggle("弯月", symbol: "moon.fill", value: { Cfg.auroraMoon }) { Cfg.auroraMoon.toggle() },
            toggle("孔明灯", symbol: "flame.fill", value: { Cfg.auroraWhale }) { [weak app] in
                Cfg.auroraWhale.toggle()
                if Cfg.auroraWhale { app?.summonAuroraWhale() }
            },
        ])
        addRow(to: sky, views: [
            toggle("鼠标星尘", symbol: "cursorarrow", value: { Cfg.auroraTrails }) { Cfg.auroraTrails.toggle() },
            toggle("窗口停落", symbol: "macwindow", value: { Cfg.auroraIdle }) { Cfg.auroraIdle.toggle() },
        ])
        let buddies = toggle("星夜伙伴", symbol: "pawprint.fill", value: { Cfg.auroraBuddies }) { [weak app] in
            Cfg.auroraBuddies.toggle()
            app?.distributeWalkers()
        }
        addFullWidth(buddies, to: sky)
        let shower = ActionStripButton(icon: "🌠", title: "召唤流星雨", accent: mint)
        shower.onTap = { [weak app] in app?.triggerMeteorShower() }
        addFullWidth(shower, to: sky)
    }

    func setVisible(_ visible: Bool) {
        cards.forEach { $0.isHidden = !visible }
        guard visible else { return }
        refreshPalette()
        refreshControls.forEach { $0() }
    }

    private func makeCard(in column: NSStackView, title: String) -> NSStackView {
        let card = CardView(border: mint.withAlphaComponent(0.22))
        cards.append(card)
        column.addArrangedSubview(card)
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 7
        stack.edgeInsets = NSEdgeInsets(top: 9, left: 10, bottom: 9, right: 10)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            card.widthAnchor.constraint(equalTo: column.widthAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
        ])
        stack.addArrangedSubview(makeLabel(title, size: 11, weight: .bold, color: mint))
        return stack
    }

    private func addFullWidth(_ view: NSView, to stack: NSStackView) {
        stack.addArrangedSubview(view)
        view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -20).isActive = true
    }

    private func addRow(to stack: NSStackView, views: [NSView]) {
        let row = NSStackView(views: views)
        row.orientation = .horizontal
        row.distribution = .fillEqually
        row.spacing = views.count == 2 ? 14 : 5
        addFullWidth(row, to: stack)
    }

    private func addPalette(to stack: NSStackView) {
        let gold = mint
        let emerald = PanelTheme.accentMint
        let ice = PanelTheme.accentCyan
        let sakura = NSColor(calibratedRed: 1.0, green: 0.58, blue: 0.78, alpha: 1)
        let presets: [(String, [NSColor])] = [
            ("暖金", [gold, NSColor(calibratedRed: 1.0, green: 0.72, blue: 0.24, alpha: 1), .white]),
            ("翠萤", [emerald, NSColor(calibratedRed: 0.22, green: 0.92, blue: 0.78, alpha: 1), gold]),
            ("冰蓝", [ice, .systemBlue, .white]),
            ("樱粉", [sakura, .systemPink, PanelTheme.accentViolet]),
            ("幻彩", [gold, emerald, ice, sakura]),
        ]
        for (index, preset) in presets.enumerated() {
            let pill = PresetPill(title: preset.0, dots: preset.1, activeColor: preset.1[0])
            pill.onTap = { [weak self] in
                Cfg.auroraPalette = index
                self?.refreshPalette()
            }
            palettePills.append(pill)
        }
        addRow(to: stack, views: palettePills)
    }

    private func refreshPalette() {
        for (index, pill) in palettePills.enumerated() { pill.isSelectedState = index == Cfg.auroraPalette }
    }

    private func addSlider(to stack: NSStackView, meta: (String, String, String), symbol: String,
                           range: ClosedRange<CGFloat> = 0...1, multiplier: Bool = false,
                           value: @escaping () -> CGFloat, set: @escaping (CGFloat) -> Void) {
        let (row, slider, badge) = makeSettingsSliderRow(
            title: meta.0, min: Double(range.lowerBound), max: Double(range.upperBound), value: Double(value()),
            leftHint: meta.1, rightHint: meta.2, symbol: symbol,
            colors: [NSColor(calibratedRed: 1.0, green: 0.68, blue: 0.24, alpha: 1), mint, PanelTheme.accentMint],
            iconTint: NSColor(calibratedRed: 0.14, green: 0.24, blue: 0.46, alpha: 1)
        ) { [weak self] number in
            set(CGFloat(number))
            self?.refreshControls.forEach { $0() }
        }
        refreshControls.append {
            let current = value()
            slider.doubleValue = Double(current)
            badge.stringValue = multiplier ? String(format: " %.2f× ", current) : " \(Int((current * 100).rounded()))% "
        }
        addFullWidth(row, to: stack)
    }

    private func toggle(_ title: String, symbol: String, value: @escaping () -> Bool,
                        action: @escaping @MainActor () -> Void) -> NSStackView {
        let control = ToggleSwitchView()
        control.onTint = mint
        control.setSymbol(symbol)
        control.toolTip = title
        control.onTap = { [weak control] in
            action()
            control?.isOn = value()
        }
        refreshControls.append { control.isOn = value() }
        let row = NSStackView(views: [makeLabel(title, size: 10.5, weight: .semibold), NSView(), control])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 4
        return row
    }
}
