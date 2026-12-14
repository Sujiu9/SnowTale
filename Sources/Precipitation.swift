import AppKit
import SpriteKit

extension DesktopWorld {
    /// 严格按当前世界切换冬日/雨日专属实体，互不串戏
    func syncWorldVisibility() {
        let isW = Cfg.ambientTheme.isWinter && !hasFullscreenApp
        // 全屏避让由桌面覆盖层负责隐藏和暂停，切换空间时保留原有阵容。
        let showsWalkers = Cfg.ambientTheme.isRain || Cfg.ambientTheme.isAurora

        if !isW {
            garlandRoot.isHidden = true
            for entry in windowGarlands.values { entry.node.removeFromParent() }
            windowGarlands.removeAll()
            treeRoot.isHidden = true
            cannonRoot.removeAllChildren()
            cannonRoot.isHidden = true
            if draggedBuddy != nil { cancelCompanionDrag() }
            draggedTree = nil; dragBall = nil; activeBall = nil
            for b in buddies {
                b.ladderNode?.removeFromParent(); b.ladderNode = nil; b.ladderProgress = -1
                removeParachute(b, floatAway: false)
                b.root.isHidden = true
            }
            for b in balls { b.node.isHidden = true }
            for g in droppedGifts { g.node.isHidden = true }
            if cleanupActive {
                for sw in sweepers {
                    sw.node.removeAllActions(); sw.node.removeFromParent()
                    sw.frostedNode?.removeAllActions(); sw.frostedNode?.removeFromParent()
                }
                sweepers.removeAll()
                groundOutsideDockCrop?.removeFromParent(); groundOutsideDockCrop = nil
                groundInsideDockCrop?.removeFromParent(); groundInsideDockCrop = nil
                cleanupActive = false
            }
            if let r = reindeer { r.removeAllActions(); r.removeFromParent(); reindeer = nil }
        } else {
            garlandRoot.isHidden = !Cfg.garlandsEnabled
            if Cfg.garlandsEnabled { rebuildGarlands() }
            treeRoot.isHidden = !Cfg.christmasTreesEnabled
            if Cfg.christmasTreesEnabled && trees.isEmpty { rebuildTrees() }
            cannonRoot.isHidden = false
            for b in buddies { b.root.isHidden = !Cfg.dockBuddyEnabled }
            for b in balls { b.node.isHidden = false }
            for g in droppedGifts { g.node.isHidden = false }
            syncTreeTargets()
        }

        rainWorldRoot.isHidden = !showsWalkers
        if showsWalkers {
            if rainWorldRoot.parent == nil { world.addChild(rainWorldRoot) }
            syncUmbrellaWalkersCount()
            for u in umbrellaWalkers { u.applyThemeAccessory(Cfg.ambientTheme) }
        }
        if !Cfg.ambientTheme.isRain {
            clearRainEntities(keepWalkers: Cfg.ambientTheme.isAurora)
        }

    }

    func preparePrecipitation(_ theme: AmbientTheme) {
        boostFocusVisibility(seconds: 4.5)

        layoutNightSky()
        syncWorldVisibility()

        for p in piles.values {
            p.applyTheme(theme)
            p.updateMaxH(Cfg.windowPileMax)
            if theme.isRain { p.clear() }
            p.dirty = true; p.redraw()
        }
        if let d = dockPile {
            d.applyTheme(theme)
            d.updateMaxH(Cfg.dockPileMax)
            if theme.isRain { d.clear() }
            d.dirty = true; d.redraw()
        }
        if let g = ground {
            g.applyTheme(theme)
            g.updateMaxH(Cfg.groundPileMax)
            g.body.isHidden = hasFullscreenApp || !theme.isWinter
            g.shade.isHidden = hasFullscreenApp || !theme.isWinter
            g.rim.isHidden = hasFullscreenApp || !theme.isWinter
            if !theme.isWinter { g.clear() }
            g.dirty = true; g.redraw()
        }

        let targetCount = Cfg.effectiveTargetFlakes
        var normalIdx = 0
        for i in flakes.indices.reversed() {
            let f = flakes[i]
            if f.isClump { recycle(at: i); continue }
            if normalIdx >= targetCount { recycle(at: i); continue }
            normalIdx += 1
            configureFlakeForCurrentWorld(f, layerIndex: normalIdx % 3, burst: false, keepPosition: true)
        }
        while normalIdx < targetCount {
            spawnFlake(y: rnd(0, size.height))
            normalIdx += 1
        }
    }

    func configureFlakeForCurrentWorld(_ f: Flake, layerIndex li: Int, burst: Bool, keepPosition: Bool = false) {
        let L = layers[max(0, min(layers.count - 1, li))]
        f.node.colorBlendFactor = 0
        f.node.blendMode = .alpha
        f.visualAspect = 1.0
        f.spinSpeed = 0

        if Cfg.ambientTheme.isWinter {
            f.size = CGFloat.random(in: L.size) * Cfg.flakeSizeScale
            let speedMul: CGFloat = burst ? rnd(1.15, 1.55) : 1.0
            f.vel = CGVector(dx: burst ? rnd(-35, 35) : 0, dy: -CGFloat.random(in: L.speed) * Cfg.fallSpeed * speedMul)
            f.swayAmp = CGFloat.random(in: L.sway)
            f.swayFreq = rnd(0.6, 1.6)
            f.windFactor = L.wind
            f.sparkle = (li == 2 && CGFloat.random(in: 0...1) < 0.75) || (li == 1 && CGFloat.random(in: 0...1) < 0.35)
            f.node.texture = f.sparkle ? sparkleTex : tex
            f.node.zRotation = f.sparkle ? rnd(0, 1.05) : 0
            f.baseAlpha = CGFloat.random(in: L.alpha)
            f.baseVisualSize = f.size * 2.2 * (f.sparkle ? 1.95 : 1.25)
        } else {
            f.size = CGFloat.random(in: L.size) * Cfg.flakeSizeScale
            let speedMul: CGFloat = burst ? rnd(5.2, 6.8) : rnd(4.4, 5.8)
            f.vel = CGVector(dx: 0, dy: -CGFloat.random(in: L.speed) * (Cfg.rainFallSpeed * 1.75) * speedMul)
            f.swayAmp = 0
            f.swayFreq = 0.5
            f.windFactor = L.wind * 0.55
            f.sparkle = false
            f.node.texture = rainTexture ?? tex
            f.visualAspect = 12.0
            f.baseAlpha = CGFloat.random(in: 0.38...0.78)
            f.baseVisualSize = max(2.2, min(4.2, f.size * 0.72))
            f.node.zRotation = 0
        }

        if !keepPosition {
            let spawnY = size.height + rnd(2, 30)
            f.node.position = CGPoint(x: rnd(-40, size.width + 40), y: spawnY)
        }
        applyWorldParticleVisual(to: f, atY: f.node.position.y)
    }

    @inline(__always) func applyWorldParticleVisual(to f: Flake, atY y: CGFloat) {
        let hNorm = max(0, min(1, y / max(1, size.height)))
        let fadeT = min(1, hNorm / 0.75)
        let factor: CGFloat = Cfg.ambientTheme.isRain ? (0.82 + 0.18 * fadeT) : (0.45 + 0.55 * fadeT)
        let visW = f.baseVisualSize * factor
        let visH = visW * f.visualAspect
        f.node.size = CGSize(width: visW, height: visH)
        let tw: CGFloat = f.sparkle ? (0.62 + 0.38 * sin(t * 4.2 + f.phase * 3.0)) : 1.0
        f.node.alpha = f.baseAlpha * factor * tw
    }
}
