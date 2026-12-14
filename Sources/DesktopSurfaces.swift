import AppKit
import SpriteKit

extension DesktopWorld {
    func pollWindows(dt: CGFloat) {
        // Display bounds in the same top-left global coordinates CGWindowBounds uses,
        // so each window is size-checked against the screen it actually sits on
        let myDisplay = displayBounds
        var displays: [CGRect] = []
        var dispCount: UInt32 = 0
        var dispIDs = [CGDirectDisplayID](repeating: 0, count: 16)
        if CGGetActiveDisplayList(16, &dispIDs, &dispCount) == .success {
            displays = (0..<Int(dispCount)).map { CGDisplayBounds(dispIDs[$0]) }
        }
        if displays.isEmpty { displays = [myDisplay] }
        var newOrder: [(id: Int, rect: CGRect)] = []
        var newOccluders: [(rawIdx: Int, rect: CGRect)] = []
        var newRawIdx: [Int: Int] = [:]
        var foundFullscreen = false
        var menuBarVisible = false
        var dockWindowOnScreen = false
        let autoHideDock = DockTracker.isAutoHideEnabled()
        if runningAppCache.count > 96 {
            runningAppCache = runningAppCache.filter { !$0.value.isTerminated }
        }
        if let info = WindowSnapshots.shared.windows() {
            // 先检查主屏顶部菜单栏与程序坞层是否处于显示状态（原生全屏空间下无 Dock 窗口，菜单栏也会在刘海下隐退或收起，可精准区分全屏应用与桌面）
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
            for (rawIdx, w) in info.enumerated() {
                guard let layerN = w[kCGWindowLayer as String] as? NSNumber,
                      let pidN = w[kCGWindowOwnerPID as String] as? NSNumber, pidN.int32Value != myPID,
                      let numN = w[kCGWindowNumber as String] as? NSNumber,
                      let bd = w[kCGWindowBounds as String] as? NSDictionary,
                      let b = CGRect(dictionaryRepresentation: bd as CFDictionary) else { continue }
                if let onscreen = w[kCGWindowIsOnscreen as String] as? Bool, !onscreen { continue }
                if let store = w[kCGWindowStoreType as String] as? NSNumber, store.intValue == 0 { continue }
                let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
                if alpha < 0.05 || b.width < 80 || b.height < 40 { continue }
                // Windows living on another display never collect snow in this overlay
                if !b.intersects(myDisplay) { continue }

                let pid = pidN.int32Value
                let app: NSRunningApplication? = {
                    if let cached = runningAppCache[pid], !cached.isTerminated { return cached }
                    if let fresh = NSRunningApplication(processIdentifier: pid) {
                        runningAppCache[pid] = fresh
                        return fresh
                    }
                    runningAppCache.removeValue(forKey: pid)
                    return nil
                }()
                if let app = app, (app.isTerminated || app.isHidden) { continue }

                let bid = app?.bundleIdentifier ?? ""
                let bidLower = bid.lowercased()
                let owner = (w[kCGWindowOwnerName as String] as? String) ?? ""
                let layer = layerN.intValue
                let flippedRect = CGRect(x: b.minX - myDisplay.minX, y: myDisplay.maxY - b.maxY, width: b.width, height: b.height)

                let isSystemChrome = bid == "com.apple.dock" || bid == "com.apple.controlcenter"
                    || bid == "com.apple.notificationcenterui" || bid == "com.apple.screencaptureui"
                    || bid == "com.apple.WindowManager" || bid == "com.apple.systemuiserver"
                    || bid.contains("wallpaper")
                    || owner == "Dock" || owner == "程序坞" || owner == "Wallpaper" || owner == "Window Server"
                    || owner == "screencaptureui" || owner == "Screenshot" || owner == "截屏"
                    || owner == "WindowManager" || owner == "ControlCenter" || owner == "控制中心"
                    || owner == "NotificationCenter" || owner == "通知中心"
                if isSystemChrome { continue }

                let isQuickLook = bidLower.contains("quicklook") || owner.contains("QuickLook")
                // Floating panels (including Finder Spacebar QLPreviewPanel at layer 3) and QuickLook windows
                // never get snow or garlands on top, but always occlude normal windows behind them!
                if isQuickLook || (layer > 0 && layer <= 19) {
                    if layer >= 0 && layer <= 19 && alpha >= 0.15 && b.width >= 100 && b.height >= 60 {
                        newOccluders.append((rawIdx: rawIdx, rect: flippedRect))
                    }
                    continue
                }
                guard layer == 0 else { continue }
                // Only standard foreground apps (.regular) get window snow & garlands (filters XPC / input-method / helper shells across macOS 13–27+)
                if let app = app, app.activationPolicy != .regular { continue }

                func overlap(_ d: CGRect) -> CGFloat {
                    let i = d.intersection(b)
                    return i.isNull ? 0 : i.width * i.height
                }
                let host = displays.max(by: { overlap($0) < overlap($1) }) ?? myDisplay
                // 刘海屏（Notch MacBook）原生全屏窗口在相机刘海下方约 35~38pt 展开（如 1710×1072），贴底且顶部接近菜单栏高度，需一并识别为全屏应用
                let notchSafeTop = max(56.0, host.height * 0.055)
                let reachesBottom = b.maxY >= host.maxY - 2.0
                let reachesTop = (b.minY - host.minY) <= notchSafeTop
                let keepExistingFS = hasFullscreenApp && t >= spaceGraceUntil
                let isNativeFullscreen = b.width >= host.width * 0.99 && reachesBottom && reachesTop
                    && (b.height >= host.height * 0.99 || !autoHideDock || !dockWindowOnScreen || !menuBarVisible || keepExistingFS)
                if isNativeFullscreen && host == myDisplay {
                    let isFinderDesktop = (bid == "com.apple.finder" || owner == "Finder" || owner == "访达") && menuBarVisible && dockWindowOnScreen
                    if !isFinderDesktop {
                        foundFullscreen = true
                        newOccluders.append((rawIdx: rawIdx, rect: flippedRect))
                    }
                    continue
                }
                // Fullscreen or maximized windows act as the backdrop: no pile on top,
                // no ground occlusion, so the snow falls through and collects at the bottom —
                // but they still occlude smaller windows (e.g. Stickies) behind them!
                if b.width >= host.width * 0.92 && b.height >= host.height * 0.85 {
                    newOccluders.append((rawIdx: rawIdx, rect: flippedRect))
                    continue
                }
                let wid = numN.intValue
                newOrder.append((id: wid, rect: flippedRect))
                newRawIdx[wid] = rawIdx
                newOccluders.append((rawIdx: rawIdx, rect: flippedRect))
            }
        }

        if foundFullscreen {
            newOrder.removeAll()
            newRawIdx.removeAll()
        }

        if foundFullscreen != hasFullscreenApp {
            hasFullscreenApp = foundFullscreen
            onFullscreenChange?(foundFullscreen)
            applyFullscreenSceneVisibility(foundFullscreen)
        }

        // During a Space switch the whole list swaps out at once; departing windows
        // vanish silently (no snow burst) and arriving ones must not look "dragged"
        let spaceSwitching = t < spaceGraceUntil

        // Closed / minimized windows (or Snow on Windows disabled): drop snow / rain
        let alive = Cfg.snowOnWindows ? Set(newOrder.map { $0.id }) : Set<Int>()
        for (id, pile) in piles where !alive.contains(id) {
            if !spaceSwitching {
                if Cfg.ambientTheme.isRain {
                    flingRainFromWindow(id: id, vel: .zero)
                } else {
                    release(pile, vel: .zero, id: id)
                }
            }
            pile.remove()
            piles[id] = nil
            lastRect[id] = nil
        }

        if Cfg.snowOnWindows {
            // 紧贴窗口顶部左右圆角肩部内缘，避免积雪与底层蓝灰阴影悬空凸出窗口圆角
            let winInset: CGFloat
            if #available(macOS 26.0, *) {
                winInset = 10.0
            } else {
                winInset = 6.5
            }
            for item in newOrder {
                let id = item.id, r = item.rect
                let pileMinX = r.minX + winInset
                let pileW = max(24, r.width - winInset * 2)
                if let pile = piles[id], let old = lastRect[id] {
                    if spaceSwitching {
                        pile.minX = pileMinX
                        pile.topY = r.maxY
                    } else if abs(old.width - r.width) > 0.5 {
                        // Width changed: drop the snow and start a new pile
                        release(pile, vel: .zero, id: id)
                        pile.remove()
                        piles[id] = Pile(minX: pileMinX, topY: r.maxY, width: pileW, maxH: Cfg.windowPileMax, parent: world)
                    } else if abs(old.minX - r.minX) > 0.3 || abs(old.maxY - r.maxY) > 0.3 {
                        // Window dragged: fling the snow/water off
                        let v = CGVector(dx: (r.minX - old.minX) / dt, dy: (r.maxY - old.maxY) / dt)
                        pile.minX = pileMinX
                        pile.topY = r.maxY
                        if Cfg.ambientTheme.isRain {
                            flingRainFromWindow(id: id, vel: v)
                            pile.clear()
                        } else {
                            release(pile, vel: v, id: id)
                        }
                        // Fast window yank or buddy/gift/tree stranded past the edge: drop onto whatever is below
                        let speed = hypot(v.dx, v.dy)
                        for buddy in buddies where buddy.windowPile === pile && !buddy.falling {
                            if buddy.x < pileMinX + 12 || buddy.x > pileMinX + pileW - 12 || speed > 260 {
                                buddy.leavePlatform()
                                buddy.vx = max(-220, min(220, v.dx * 0.25))
                                buddy.vy = max(0, min(160, v.dy * 0.2))
                            }
                        }
                        for g in droppedGifts where g.resting && g.restingPile === pile {
                            if g.node.position.x < pileMinX + 6 || g.node.position.x > pileMinX + pileW - 6 || speed > 220 {
                                g.resting = false
                                g.bounced = false
                                g.restingPile = nil
                                g.node.isHidden = false
                                g.vel = CGVector(dx: max(-180, min(180, v.dx * 0.2)), dy: 20)
                            }
                        }
                        for tr in trees where !tr.falling && !tr.removing && tr.windowPile === pile {
                            if speed > 320 {
                                tr.windowPile = nil
                                tr.node.isHidden = false
                                tr.falling = true
                                tr.vx = max(-160, min(160, v.dx * 0.2))
                                tr.vy = 40
                            }
                        }
                    }
                } else {
                    piles[id] = Pile(minX: pileMinX, topY: r.maxY, width: pileW, maxH: Cfg.windowPileMax, parent: world)
                }
                lastRect[id] = r
            }
        }
        visibleWindows = newOrder
        order = Cfg.snowOnWindows ? newOrder : []
        frontOccluders = newOccluders
        orderRawIdx = newRawIdx

        // 鼠标靠近底部程序坞时加密轮询（~11Hz），让 Dock 放大时圣诞树与积雪丝滑跟随
        dockAcc += dt
        let dockPollInterval: CGFloat = localMouse.y < 150 ? 0.09 : 0.45
        if dockAcc >= dockPollInterval {
            dockAcc = 0
            if needsDockTracking { updateDock() }
        }

        computeOcclusion()
        syncWindowGarlands()
        for p in piles.values { p.redraw() }
        dockPile?.redraw()
        ground?.redraw()
    }

    var needsDockTracking: Bool {
        Cfg.snowOnDock || (Cfg.ambientTheme.isWinter
            ? Cfg.christmasTreesEnabled || Cfg.dockBuddyEnabled
            : Cfg.rainUmbrellaEnabled && Cfg.rainBuddyDockEnabled)
    }

    func updateDock() {
        dockTracker.fetchFrame { [weak self] f, err, trusted in
            guard let self = self else { return }
            self.applyDockFrame(f, error: err, trusted: trusted)
        }
    }

    func applyDockFrame(_ f: CGRect?, error: String, trusted: Bool) {
        guard needsDockTracking else { return }
        let autoHiddenOffscreen = DockTracker.isAutoHideEnabled() && localMouse.y > 96
        let effectiveF = f.flatMap { frame -> CGRect? in
            guard !hasFullscreenApp, !autoHiddenOffscreen,
                  displayBounds.contains(CGPoint(x: frame.midX, y: frame.midY)) else { return nil }
            return frame.offsetBy(dx: -displayBounds.minX, dy: -displayBounds.minY)
        }
        var r: CGRect? = nil
        var glass: CGRect? = nil
        var estimated = false
        var status: String
        if let f = effectiveF {
            // f 是外层 Dock 毛玻璃胶囊区域（顶部左上原点坐标），转换为场景左下原点坐标
            let rawBottomY = size.height - f.maxY
            let rawTopY = size.height - f.minY
            var glassTopY = rawTopY - 4.0
            if let screen = view?.window?.screen {
                let reserved = screen.visibleFrame.minY - screen.frame.minY
                if reserved > 10 && reserved <= rawTopY + 2 {
                    glassTopY = reserved - 4.0
                }
            }
            let glassBottomY = max(5.0, rawBottomY + 5.0)
            if f.width > f.height && rawBottomY < 40 && glassTopY > 12 {
                let gRect = CGRect(x: f.minX, y: glassBottomY, width: f.width, height: max(12, glassTopY - glassBottomY))
                // 鼠标悬停在 Dock 上触发图标放大时，若未开启“Dock 放大震落积雪”，保持积雪宽度稳定不裁边
                if !Cfg.dockHoverDropSnow, dockRect != nil, dockGlassRect != nil {
                    let m = localMouse
                    if gRect.insetBy(dx: -36, dy: -26).contains(m) {
                        return
                    }
                }
                glass = gRect
                // 顶部积雪内收紧贴两侧圆角肩部：完整覆盖最左 Finder 与最右废纸篓/最小化窗口，同时绝不悬空
                let snowInset: CGFloat
                if #available(macOS 26.0, *) {
                    snowInset = 8.0
                } else {
                    snowInset = 6.5
                }
                r = CGRect(x: gRect.minX + snowInset, y: gRect.minY,
                           width: max(60, gRect.width - snowInset * 2), height: gRect.height)
                status = "已精准定位 x=\(Int(gRect.minX)) 宽度=\(Int(gRect.width)) 顶部=\(Int(gRect.maxY))"
            } else {
                status = "已忽略（不在屏幕底部或已自动隐藏），区域 = \(f)"
            }
        } else if !hasFullscreenApp && !autoHiddenOffscreen && !trusted, let screen = view?.window?.screen {
            let reserved = screen.visibleFrame.minY - screen.frame.minY
            if reserved > 20 {
                let estW = Self.estimateFullDockWidth(screenWidth: size.width)
                let estX = (size.width - estW) * 0.5
                let gRect = CGRect(x: estX - 8, y: 5.0, width: estW + 16, height: max(12, reserved - 9))
                glass = gRect
                r = CGRect(x: estX, y: 5.0, width: estW, height: gRect.height)
                estimated = true
                status = "智能估算整条 Dock x=\(Int(estX)) 宽度=\(Int(estW)) 顶部=\(Int(reserved - 4))"
            } else {
                status = "未找到：\(error)"
            }
        } else {
            status = hasFullscreenApp ? "已隐藏（全屏应用中）" : (autoHiddenOffscreen ? "已隐藏（自动隐藏程序坞）" : "未找到：\(error)")
        }
        // Log only when the status changes, so the terminal doesn't get flooded
        let key = status.components(separatedBy: " x=").first ?? status
        if key != lastDockStatus {
            print("❄︎ 程序坞：" + status)
            lastDockStatus = key
        }
        if estimated != dockIsEstimated {
            dockIsEstimated = estimated
            onDockStatusChange?()
        }
        if let old = dockRect, let r = r,
           abs(old.minX - r.minX) < 0.5, abs(old.width - r.width) < 0.5, abs(old.maxY - r.maxY) < 0.5,
           (Cfg.snowOnDock == (dockPile != nil)) {
            dockGlassRect = glass
            return
        }
        if dockRect == nil && r == nil && (dockPile == nil || !Cfg.snowOnDock) {
            dockGlassRect = nil
            return
        }
        // Dock 尺寸变化（应用放大/打开新应用）：若进入全屏则静默隐藏 Dock 积雪与雪球，否则按配置震散或平滑保留
        let prevDockPile = dockPile
        if let p = prevDockPile {
            if hasFullscreenApp || autoHiddenOffscreen || t < spaceGraceUntil {
                for j in balls.indices.reversed() where base(of: balls[j]).pile === p {
                    removeDecor(stackOf: balls[j])
                    balls[j].node.removeFromParent()
                    balls.remove(at: j)
                }
            } else if Cfg.dockHoverDropSnow || r == nil || !Cfg.snowOnDock {
                // 震落全部 Dock 积雪以及停在 Dock 上的所有雪球与雪人（含三层雪人上层球）
                let shakeVel = Cfg.dockHoverDropSnow ? CGVector(dx: rnd(-70, 70), dy: 210) : .zero
                for b in balls where !b.falling && !b.dragging && base(of: b).pile === p {
                    removeDecor(stackOf: b)
                    b.drop(vel: CGVector(dx: rnd(-115, 115), dy: rnd(130, 250)))
                }
                release(p, vel: shakeVel, id: DesktopWorld.dockID)
            }
            p.remove()
            dockPile = nil
        }
        dockRect = r
        dockGlassRect = glass
        if r == nil && (groundOutsideDockCrop != nil || groundInsideDockCrop != nil) {
            for idx in sweepers.indices where sweepers[idx].frostedNode != nil {
                let swNode = sweepers[idx].node
                swNode.removeFromParent()
                swNode.zPosition = 500
                world.addChild(swNode)
                sweepers[idx].frostedNode?.removeFromParent()
                sweepers[idx].frostedNode = nil
                sweepers[idx].frostedWave = nil
            }
            groundOutsideDockCrop?.removeFromParent()
            groundOutsideDockCrop = nil
            groundInsideDockCrop?.removeFromParent()
            groundInsideDockCrop = nil
        }
        computeOcclusion()
        if let r = r, Cfg.snowOnDock {
            let newPile = Pile(minX: r.minX, topY: r.maxY + Cfg.dockTopOffset, width: r.width,
                               maxH: Cfg.dockPileMax, parent: world)
            if !Cfg.dockHoverDropSnow, let oldP = prevDockPile {
                newPile.copySnow(from: oldP)
                for b in balls where b.pile === oldP {
                    b.pile = newPile
                    b.y = newPile.topY + b.r - 1.5
                    b.x = max(newPile.minX + b.r, min(newPile.minX + newPile.width - b.r, b.x))
                    b.layout()
                }
            }
            dockPile = newPile
            if prevDockPile == nil {
                for buddy in buddies where buddy.prefersDock && buddy.windowPile == nil && !buddy.falling && !buddy.dragging && buddy.wallSide == 0 {
                    buddy.x = max(newPile.minX + 18, min(newPile.minX + newPile.width - 18, buddy.x))
                    buddy.y = newPile.topY
                    buddy.root.position = CGPoint(x: buddy.x, y: buddy.y)
                }
            }
        }
        if trees.isEmpty { rebuildTrees() } else { syncTreeTargets() }
    }

    /// 根据系统 com.apple.dock 配置与当前运行中普通应用数，精确估算整条 Dock 的实际宽度（免辅助功能权限即可覆盖全宽）
    static func estimateFullDockWidth(screenWidth: CGFloat) -> CGFloat {
        let dock = UserDefaults(suiteName: "com.apple.dock")
        let tileSize = CGFloat((dock?.object(forKey: "tilesize") as? Double) ?? 52)
        let showRecents = (dock?.object(forKey: "show-recents") as? Bool) ?? true
        let persApps = (dock?.array(forKey: "persistent-apps") as? [[String: Any]]) ?? []
        let persOthers = (dock?.array(forKey: "persistent-others") as? [[String: Any]]) ?? []
        let recentApps = showRecents ? ((dock?.array(forKey: "recent-apps") as? [[String: Any]]) ?? []) : []

        var knownBundles = Set<String>(["com.apple.finder"])
        for item in persApps + recentApps {
            if let td = item["tile-data"] as? [String: Any], let bid = td["bundle-identifier"] as? String {
                knownBundles.insert(bid)
            }
        }
        var extraRunning = 0
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            if let bid = app.bundleIdentifier, !knownBundles.contains(bid) {
                extraRunning += 1
                knownBundles.insert(bid)
            }
        }
        let totalTiles = 1 + persApps.count + recentApps.count + extraRunning + persOthers.count + 1
        let seps = (recentApps.count + extraRunning > 0) ? 2 : 1
        // 严格对齐 macOS Dock 胶囊顶面宽度（覆盖到两侧圆角边缘，不悬空）
        let rawW = CGFloat(max(6, totalTiles)) * (tileSize + 6.4) + CGFloat(seps) * 14.0 + 22.0
        return max(340, min(screenWidth - 40, rawW))
    }

    // Parts of a window top hidden behind a front window get no snow and aren't drawn
    func computeOcclusion() {
        for item in order {
            guard let p = piles[item.id] else { continue }
            let myRaw = orderRawIdx[item.id] ?? Int.max
            for c in 0..<p.count {
                let pt = CGPoint(x: p.colX(c), y: p.topY + 1)
                var o = pt.x < 0 || pt.x > size.width || pt.y > size.height
                if !o {
                    for occ in frontOccluders {
                        if occ.rawIdx >= myRaw { break }
                        if occ.rect.contains(pt) { o = true; break }
                    }
                }
                if o != p.occ[c] {
                    p.occ[c] = o
                    if o { p.h[c] = 0 }
                    p.dirty = true
                }
            }
        }
        if let g = ground {
            let newGap: (minX: CGFloat, maxX: CGFloat, maxH: CGFloat)? = {
                guard let gr = dockGlassRect ?? dockRect else { return nil }
                return (gr.minX, gr.maxX, max(5.5, gr.minY + 0.5))
            }()
            let gapChanged = (g.dockGapZone == nil) != (newGap == nil)
                || (g.dockGapZone != nil && newGap != nil && (abs(g.dockGapZone!.minX - newGap!.minX) > 0.5 || abs(g.dockGapZone!.maxX - newGap!.maxX) > 0.5))
            if gapChanged {
                g.dockGapZone = newGap
                g.caps = (0..<g.count).map { i in
                    let edgeDist = min(CGFloat(i) + 0.5, CGFloat(g.count - i) - 0.5) * Cfg.colW
                    let t = min(1, edgeDist / (g.maxH * 2.2))
                    return g.maxH * t.squareRoot()
                }
                g.applyDockGapCap()
            }
            for c in 0..<g.count {
                let x = g.colX(c)
                let pt = CGPoint(x: x, y: 1)
                var o = false
                for item in visibleWindows where item.rect.contains(pt) { o = true; break }
                if o != g.occ[c] {
                    g.occ[c] = o
                    if o { g.h[c] = 0 }
                    g.dirty = true
                }
            }
        }
    }

    /// Shrinks & softens falling flakes as they descend below the top 25% sky band (45% size & alpha at bottom)
}
