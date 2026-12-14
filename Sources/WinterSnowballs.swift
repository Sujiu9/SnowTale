import AppKit
import SpriteKit

extension DesktopWorld {
    func stepDrag(_ b: Snowball, _ dt: CGFloat) {
        let target = CGPoint(x: dragTarget.x + dragOffset.x, y: dragTarget.y + dragOffset.y)
        if dt > 0 {
            let v = CGVector(dx: (target.x - b.x) / dt, dy: (target.y - b.y) / dt)
            // Frame-rate independent exponential smoothing (matches 60Hz feel on 120Hz ProMotion)
            let blend = 1 - pow(0.7, dt * 60)
            dragVel = CGVector(dx: dragVel.dx * (1 - blend) + v.dx * blend,
                               dy: dragVel.dy * (1 - blend) + v.dy * blend)
        }
        b.specks.zRotation -= (target.x - b.x) / b.r
        b.x = target.x
        b.y = target.y
        lastMouse = localMouse
    }

    /// A ball dropped just above another ball (that isn't already a full snowman) gets stacked on it
    func stackTarget(for b: Snowball) -> Snowball? {
        var best: Snowball?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in balls where c !== b && !c.falling && !c.dragging && !c.node.isHidden {
            guard above(c) == nil, stack(from: base(of: c)).count < 3 else { continue }
            let dx = abs(b.x - c.x), dy = b.y - c.y
            guard dx < c.r * 0.9 + b.r * 0.3, dy > 0, dy < c.r + b.r + 30 else { continue }
            if dx < bestDist { best = c; bestDist = dx }
        }
        return best
    }

    func removeDecor(stackOf b: Snowball) {
        for x in stack(from: base(of: b)) {
            x.decor?.removeFromParent()
            x.decor = nil
        }
    }

    /// Three stacked balls become a snowman: face and scarf on the head, buttons and stick arms on the body
    func makeSnowman(_ st: [Snowball]) {
        let body = st[1], head = st[2]
        removeDecor(stackOf: head)
        let R = head.r

        let h = SKNode()
        h.zPosition = 0.5
        for sx in [-1.0, 1.0] as [CGFloat] {
            let eye = SKShapeNode(circleOfRadius: max(1, R * 0.09))
            eye.fillColor = NSColor(calibratedWhite: 0.08, alpha: 1)
            eye.strokeColor = .clear
            eye.position = CGPoint(x: sx * R * 0.3, y: R * 0.22)
            h.addChild(eye)
        }
        let nose = CGMutablePath()
        nose.move(to: CGPoint(x: R * 0.02, y: R * 0.06))
        nose.addLine(to: CGPoint(x: R * 0.75, y: -R * 0.04))
        nose.addLine(to: CGPoint(x: R * 0.02, y: -R * 0.12))
        nose.closeSubpath()
        let carrot = SKShapeNode(path: nose)
        carrot.fillColor = NSColor(calibratedRed: 0.96, green: 0.52, blue: 0.13, alpha: 1)
        carrot.strokeColor = .clear
        h.addChild(carrot)
        for k in 0..<5 {
            let a = CGFloat.pi * (1.2 + 0.15 * CGFloat(k))
            let dot = SKShapeNode(circleOfRadius: max(0.7, R * 0.05))
            dot.fillColor = NSColor(calibratedWhite: 0.1, alpha: 1)
            dot.strokeColor = .clear
            dot.position = CGPoint(x: cos(a) * R * 0.42, y: sin(a) * R * 0.42 - R * 0.05)
            h.addChild(dot)
        }
        let red = NSColor(calibratedRed: 0.82, green: 0.16, blue: 0.18, alpha: 1)
        let scarf = SKShapeNode(rect: CGRect(x: -R * 0.85, y: -R * 0.98, width: R * 1.7, height: R * 0.3),
                                cornerRadius: R * 0.12)
        scarf.fillColor = red
        scarf.strokeColor = .clear
        h.addChild(scarf)
        let tail = SKShapeNode(rect: CGRect(x: R * 0.3, y: -R * 1.55, width: R * 0.28, height: R * 0.7),
                               cornerRadius: R * 0.08)
        tail.fillColor = red
        tail.strokeColor = .clear
        tail.zRotation = -0.15
        h.addChild(tail)

        // Cute little top hat
        let hatDark = NSColor(calibratedWhite: 0.14, alpha: 1)
        let brim = SKShapeNode(rectOf: CGSize(width: R * 1.55, height: max(2.2, R * 0.22)), cornerRadius: R * 0.08)
        brim.fillColor = hatDark
        brim.strokeColor = .clear
        brim.position = CGPoint(x: 0, y: R * 0.88)
        h.addChild(brim)
        let crown = SKShapeNode(rectOf: CGSize(width: R * 1.0, height: R * 0.85), cornerRadius: R * 0.1)
        crown.fillColor = hatDark
        crown.strokeColor = .clear
        crown.position = CGPoint(x: 0, y: R * 1.32)
        h.addChild(crown)
        let band = SKShapeNode(rectOf: CGSize(width: R * 1.02, height: max(1.6, R * 0.18)))
        band.fillColor = red
        band.strokeColor = .clear
        band.position = CGPoint(x: 0, y: R * 1.03)
        h.addChild(band)

        head.node.addChild(h)
        head.decor = h
        Stats.shared.addSnowman()

        let B = body.r
        let bd = SKNode()
        bd.zPosition = 0.5
        for k in 0..<3 {
            let btn = SKShapeNode(circleOfRadius: max(0.8, B * 0.07))
            btn.fillColor = NSColor(calibratedWhite: 0.08, alpha: 1)
            btn.strokeColor = .clear
            btn.position = CGPoint(x: 0, y: B * (0.35 - 0.33 * CGFloat(k)))
            bd.addChild(btn)
        }
        let brown = NSColor(calibratedRed: 0.42, green: 0.28, blue: 0.16, alpha: 1)
        for sx in [-1.0, 1.0] as [CGFloat] {
            let arm = CGMutablePath()
            arm.move(to: CGPoint(x: sx * B * 0.85, y: B * 0.15))
            arm.addLine(to: CGPoint(x: sx * B * 1.75, y: B * 0.65))
            arm.move(to: CGPoint(x: sx * B * 1.4, y: B * 0.45))
            arm.addLine(to: CGPoint(x: sx * B * 1.55, y: B * 0.85))
            let stick = SKShapeNode(path: arm)
            stick.strokeColor = brown
            stick.lineWidth = max(1.2, B * 0.09)
            stick.lineCap = .round
            bd.addChild(stick)
        }
        body.node.addChild(bd)
        body.decor = bd
    }

    // MARK: Snowballs

    /// Is the mouse inside the snow band of this pile (a bit below the edge up to a bit above the snow)?
    func mouseOver(_ p: Pile, _ m: CGPoint) -> Bool {
        guard let c = p.col(at: m.x), !p.occ[c] else { return false }
        return m.y >= p.topY - 6 && m.y <= p.topY + p.h[c] + 14
    }

    /// Which snow surface is the mouse hovering over? Dock first, then windows front to back, then the ground.
    func surfaceUnderMouse(_ m: CGPoint) -> Pile? {
        // Hovering over a snowball counts as hovering over the snow it sits on. Without this, a big ball
        // stops rolling as soon as the cursor rises above the thin snow band, which makes pushing jerky.
        for b in balls where !b.falling && !b.dragging && !b.node.isHidden && b.below == nil {
            guard let p = b.pile, abs(m.x - b.x) < b.r + 8 else { continue }
            if m.y >= p.topY - 6 && m.y <= p.topY + 2 * b.r + 8 { return p }
        }
        if let d = dockPile, mouseOver(d, m) { return d }
        if let dr = dockRect, dr.contains(m) { return nil }
        for item in order {
            if let p = piles[item.id], mouseOver(p, m) { return p }
            if item.rect.contains(m) { return nil }      // over a window's content
        }
        if let g = ground, mouseOver(g, m) { return g }
        return nil
    }

    func updateRolling() {
        let m = localMouse
        let dx = m.x - lastMouse.x
        lastMouse = m

        // If cursor is actively pushing a ball across a window/Dock edge, keep the push alive past the rim
        let p: Pile
        if let cur = activeBall, let cp = cur.pile, !cur.falling, above(cur) == nil,
           abs(m.y - cp.topY) < max(42, cur.r * 2 + 12), abs(m.x - (cur.x - dx)) < cur.r + 36 {
            p = cp
        } else if let found = surfaceUnderMouse(m) {
            p = found
        } else {
            activeBall = nil
            return
        }
        guard abs(dx) > 0.2 else { return }

        // Keep rolling the current ball, pick up a resting one under the mouse, or start a new one
        if let b = activeBall, b.pile === p, above(b) == nil, abs(b.x - (m.x - dx)) < b.r + 32 {
            // keep it
        } else if let b = balls.first(where: { !$0.falling && $0.pile === p && abs($0.x - m.x) < $0.r + 10 }) {
            guard above(b) == nil else { activeBall = nil; return }   // don't roll the bottom of a snowman
            activeBall = b
        } else if let c = p.col(at: m.x), !p.occ[c], p.h[c] > 1.5 {
            let b = Snowball(body: ballTex!, specks: speckTex!)
            b.x = m.x
            b.pile = p
            b.y = p.topY + b.r - 1.5
            b.layout()
            world.addChild(b.node)
            balls.append(b)
            activeBall = b
            trimBalls()
        } else {
            activeBall = nil
            return
        }
        guard let b = activeBall else { return }

        let oldX = b.x
        if p === ground {
            let lo = p.minX + b.r, hi = p.minX + p.width - b.r
            let newX = lo < hi ? min(max(m.x, lo), hi) : b.x
            let moved = newX - b.x
            guard abs(moved) > 0.01 else { return }
            roll(b, on: p, to: newX)
            push(from: b, oldX: oldX, dir: moved > 0 ? 1 : -1, on: p)
        } else {
            // Window & Dock surfaces: allow rolling right off the left/right edges!
            let rollX = min(max(m.x, p.minX - 2), p.minX + p.width + 2)
            let moved = rollX - b.x
            let dir: CGFloat = abs(moved) > 0.01 ? (moved > 0 ? 1 : -1) : (dx > 0 ? 1 : -1)
            if abs(moved) > 0.01 {
                roll(b, on: p, to: rollX)
                push(from: b, oldX: oldX, dir: dir, on: p)
            }
            if m.x < p.minX + 1 || m.x > p.minX + p.width - 1 {
                let offLeft = m.x < p.minX + 1
                b.x = offLeft ? (p.minX - 2) : (p.minX + p.width + 2)
                activeBall = nil
                let vx = max(-220, min(220, dx * 20)) + (offLeft ? -45 : 45)
                b.drop(vel: CGVector(dx: vx, dy: 8), keepStack: true, burst: false)
            }
        }
    }

    /// Roll a ball to newX: it picks up snow from the columns it passes over and grows
    func roll(_ b: Snowball, on p: Pile, to newX: CGFloat) {
        let moved = newX - b.x
        guard abs(moved) > 0.01 else { return }
        if b.r < Cfg.ballMaxRadius {
            var collected: CGFloat = 0
            let from = min(b.x, newX) - b.r * 0.8
            let to = max(b.x, newX) + b.r * 0.8
            let frac = min(0.6, 0.6 * abs(moved) / (1.6 * b.r))
            if let c0 = p.col(at: max(from, p.minX)), let c1 = p.col(at: min(to, p.minX + p.width - 0.1)), c0 <= c1 {
                for c in c0...c1 where !p.occ[c] {
                    let take = p.h[c] * frac
                    p.h[c] -= take
                    collected += take
                }
                p.dirty = true
            }
            // Ball area grows by the snow area it picked up
            let area = CGFloat.pi * b.r * b.r + collected * Cfg.colW * 0.8
            b.r = min(Cfg.ballMaxRadius, (area / .pi).squareRoot())
        }
        b.x = newX
        b.specks.zRotation -= moved / b.r     // roll
    }

    /// The moving ball pushes any ball it touches in front of it; that ball can push the next one, and so on.
    /// A ball pushed past the end of a surface falls off.
    func push(from b: Snowball, oldX: CGFloat, dir: CGFloat, on p: Pile) {
        // Look for balls ahead of where the pusher *was*: after a fast mouse move it may already have
        // jumped past a ball, and that ball must still be pushed instead of being passed through.
        let ahead = balls
            .filter { $0 !== b && !$0.falling && !$0.dragging && $0.below == nil && $0.pile === p && ($0.x - oldX) * dir > 0 }
            .sorted { abs($0.x - oldX) < abs($1.x - oldX) }
        var pusher = b
        for o in ahead {
            let need = pusher.x + dir * (pusher.r + o.r)     // where o must be to just touch the pusher
            guard (need - o.x) * dir > 0 else { break }       // not touching: the chain stops here
            let lo = p === ground ? (p.minX + o.r) : p.minX
            let hi = p === ground ? (p.minX + p.width - o.r) : (p.minX + p.width)
            if need < lo || need > hi {
                o.x = need
                o.drop(vel: CGVector(dx: dir * 140, dy: 25), keepStack: true, burst: false)
            } else {
                roll(o, on: p, to: need)
            }
            pusher = o
        }
    }

    func trimBalls() {
        while balls.count > Cfg.maxBalls,
              let i = balls.firstIndex(where: { !$0.falling && !$0.dragging && $0.decor == nil && $0 !== activeBall }) {
            balls[i].node.removeFromParent()
            balls.remove(at: i)
        }
    }

    func shatterStack(_ baseBall: Snowball, on p: Pile) {
        let st = stack(from: base(of: baseBall))
        removeDecor(stackOf: baseBall)
        for (idx, part) in st.enumerated() {
            if idx == 0 {
                splat(part, on: p)
            } else {
                poof(part)
            }
            part.below = nil
            part.pile = nil
            if part !== baseBall {
                part.markedForRemoval = true
            }
        }
    }

    func stepBalls(_ dt: CGFloat) {
        var i = balls.count - 1
        while i >= 0 {
            let b = balls[i]
            if b.markedForRemoval {
                b.node.removeFromParent()
                balls.remove(at: i)
                i -= 1
                continue
            }
            var gone = false
            if b.falling {
                if (b.burstOnLand || b.shooter != nil), b.decor != nil {
                    b.decor?.removeFromParent(); b.decor = nil
                }
                b.node.zPosition = 6.5
                let prevBottom = b.y - b.r
                b.vel.dy -= Cfg.gravity * dt
                b.x += b.vel.dx * dt
                b.y += b.vel.dy * dt
                if b.decor == nil && above(b) == nil {
                    b.specks.zRotation -= b.vel.dx * dt / b.r
                }
                if b.vel.dy < 0, let p = landingSurface(x: b.x, from: prevBottom, to: b.y - b.r) {
                    let fallDist = b.dropStartY - (p.topY + b.r)
                    let shouldShatter: Bool = {
                        if b.burstOnLand || b.shooter != nil { return true }
                        if p === ground { return true }
                        if p === dockPile { return fallDist > 95 || abs(b.vel.dy) > 250 }
                        return false
                    }()
                    if shouldShatter {
                        shatterStack(b, on: p)
                        gone = true
                    } else if above(b) == nil, b.decor == nil,
                              let target = stackTarget(for: b),
                              abs(target.y - (p.topY + target.r)) < 60 {
                        // Rolled off a higher window directly onto another resting snowball -> stack!
                        b.falling = false
                        b.pile = nil
                        b.below = target
                        b.vel = .zero
                        let st = stack(from: base(of: b))
                        for (idx, x) in st.enumerated() { x.node.zPosition = 6.5 + CGFloat(idx) * 0.3 }
                        if st.count == 3 { makeSnowman(st) }
                    } else {
                        // Rolled/dropped onto a window below (or gently set on Dock): land intact!
                        b.falling = false
                        b.pile = p
                        b.slideVx = max(-170, min(170, b.vel.dx * 0.42))
                        b.vel = .zero
                        b.y = p.topY + b.r - 1.5
                        for (idx, x) in stack(from: b).enumerated() { x.node.zPosition = 6.5 + CGFloat(idx) * 0.3 }
                        for _ in 0..<5 {
                            spawnClump(at: CGPoint(x: b.x + rnd(-b.r, b.r), y: p.topY + 2),
                                       vel: CGVector(dx: rnd(-70, 70), dy: rnd(30, 100)),
                                       sourceID: -3, discardOnLanding: true)
                        }
                    }
                } else if b.shooter != nil, Cfg.christmasTreesEnabled, let hitTree = treeAt(CGPoint(x: b.x, y: b.y)) {
                    // 雪球砸中圣诞树：溅起雪雾并晃动圣诞树
                    triggerTreeTap(hitTree)
                    poof(b)
                    gone = true
                } else if b.shooter != nil, let hitSnowman = balls.first(where: { $0 !== b && !$0.falling && $0.decor != nil && hypot(b.x - $0.x, b.y - $0.y) < $0.r + b.r + 4 }) {
                    // 炮弹雪球砸中雪人：震散雪人并爆开雪雾
                    for part in stack(from: base(of: hitSnowman)) {
                        removeDecor(stackOf: part)
                        part.drop(vel: CGVector(dx: rnd(-120, 120), dy: rnd(90, 210)), keepStack: false, burst: true)
                    }
                    poof(b)
                    gone = true
                } else if b.shooter != nil, let hitBuddy = buddies.first(where: { $0 !== b.shooter && !$0.falling && $0.wallSide == 0 && t - $0.lastShotT > 0.7 && abs(b.x - $0.x) < 22 && abs(b.y - ($0.y + 18)) < 26 }) {
                    // 炮弹雪球打中其他卡通伙伴：惊跳冒星花！
                    hitBuddy.vy = 200
                    hitBuddy.falling = true
                    spawnBurstParticles(at: CGPoint(x: hitBuddy.x, y: hitBuddy.y + 30), hearts: false)
                    poof(b)
                    gone = true
                } else if b.y < -b.r * 2 || b.x < -100 || b.x > size.width + 100 {
                    gone = true
                }
            } else if b.dragging {
                // position is set by stepDrag
            } else if let under = b.below {
                if !balls.contains(where: { $0 === under }) {
                    b.drop(vel: .zero, keepStack: false, burst: false)
                } else {
                    b.x = under.x
                    b.y = under.y + under.r + b.r * 0.82   // stays stacked even while base falls/slides/drags
                    b.node.isHidden = under.node.isHidden
                }
            } else if let p = b.pile {
                if abs(b.slideVx) > 2 {
                    let nextX = b.x + b.slideVx * dt
                    if above(b) == nil && b.decor == nil { b.specks.zRotation -= (nextX - b.x) / b.r }
                    b.x = nextX
                    b.slideVx *= max(0, 1 - 6.5 * dt)
                } else {
                    b.slideVx = 0
                }
                if p !== ground && (b.x < p.minX || b.x > p.minX + p.width) {
                    // Rolled past the edge of a window or Dock onto whatever is below
                    b.drop(vel: CGVector(dx: b.slideVx, dy: 5), keepStack: true, burst: false)
                } else {
                    if p === ground {
                        b.x = min(max(b.x, p.minX + b.r), p.minX + p.width - b.r)
                    }
                    if let c = p.col(at: b.x) {
                        b.node.isHidden = p.occ[c]     // hidden behind a window in front
                    } else {
                        b.node.isHidden = true
                    }
                    b.y = p.topY + b.r - 1.5           // sits slightly sunk into the snow
                }
            } else {
                b.drop(vel: .zero)                 // lost its support (e.g. the ball below was removed)
            }
            if gone {
                b.node.removeFromParent()
                balls.remove(at: i)
            } else {
                b.layout()
            }
            i -= 1
        }
        // Clean up any upper snowman balls marked for removal when their base shattered this frame
        for j in balls.indices.reversed() where balls[j].markedForRemoval {
            balls[j].node.removeFromParent()
            balls.remove(at: j)
        }
        // Sync upper tiers of stacked snowmen in bottom-up order so they never lag 1 frame behind a moving/falling base
        for baseBall in balls where baseBall.below == nil && above(baseBall) != nil {
            var cur = baseBall
            while let nxt = above(cur) {
                nxt.x = cur.x
                nxt.y = cur.y + cur.r + nxt.r * 0.82
                nxt.node.isHidden = cur.node.isHidden
                nxt.layout()
                cur = nxt
            }
        }
    }

    /// First surface a falling ball hits between two heights: the Dock, then window tops (front to back),
    /// then the bottom of the screen. Returns nil if it hits nothing this frame.
    func landingSurface(x: CGFloat, from top: CGFloat, to bottom: CGFloat) -> Pile? {
        func crosses(_ p: Pile) -> Bool {
            guard let c = p.col(at: x), !p.occ[c] else { return false }
            let s = p.surface(c)
            return top >= s && bottom < s
        }
        if let d = dockPile, crosses(d) { return d }
        for item in order {
            if let p = piles[item.id], crosses(p) { return p }
        }
        // The ground catches everything that reaches the bottom, even where a window covers it
        if let g = ground, let c = g.col(at: x), bottom < g.surface(c) { return g }
        return nil
    }

    /// A falling ball bursts where it lands: its snow becomes a mound on that surface, plus a puff of powder
    func splat(_ b: Snowball, on p: Pile) {
        if let c0 = p.col(at: b.x) {
            let snow = CGFloat.pi * b.r * b.r * 0.7 / Cfg.colW     // ball area -> total column height
            let half = max(2, Int(b.r * 1.4 / Cfg.colW))
            var sum: CGFloat = 0
            for o in -half...half { sum += 1 - abs(CGFloat(o)) / CGFloat(half + 1) }
            for o in -half...half {
                let i = c0 + o
                guard i >= 0, i < p.count, !p.occ[i] else { continue }
                let w = (1 - abs(CGFloat(o)) / CGFloat(half + 1)) / sum
                p.h[i] = min(p.caps[i], p.h[i] + snow * w)
            }
            p.dirty = true
        }
        for _ in 0..<min(14, Int(b.r * 0.6) + 2) {
            spawnClump(at: CGPoint(x: b.x + rnd(-b.r, b.r), y: b.y - b.r * 0.5 + rnd(0, b.r * 0.5)),
                       vel: CGVector(dx: b.vel.dx * 0.2 + rnd(-90, 90), dy: rnd(60, 180)),
                       sourceID: -3)
        }
    }

    /// A falling snowball bursts into loose snow when it hits the ground
    func poof(_ b: Snowball) {
        let n = min(40, Int(b.r * 1.6))
        for _ in 0..<n {
            spawnClump(at: CGPoint(x: b.x + rnd(-b.r, b.r), y: b.y + rnd(-b.r * 0.5, b.r * 0.5)),
                       vel: CGVector(dx: b.vel.dx * 0.3 + rnd(-90, 90), dy: rnd(40, 170)),
                       sourceID: -3, discardOnLanding: true)
        }
    }

    // Read all window frames (macOS origin is top-left, SpriteKit is bottom-left, so flip y)
}
