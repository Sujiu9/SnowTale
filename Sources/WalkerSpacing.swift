import Foundation

/// 每屏复用排序与间距缓冲区，不保留离开本屏的伙伴，也不改变阵容顺序。
@MainActor final class WalkerSpacing {
    private var row: [UmbrellaWalker] = []
    private var blocks: [(mean: CGFloat, count: Int)] = []

    func update(_ walkers: [UmbrellaWalker], size: CGSize, dt: CGFloat, greet: (CGPoint) -> Void) {
        guard walkers.count > 1 else { return }
        row.reserveCapacity(walkers.count)
        defer { row.removeAll(keepingCapacity: true) }
        for u in walkers where !u.dragging && !u.root.isHidden && !u.gliding { row.append(u) }
        row.sort { $0.x < $1.x }
        for i in row.indices.dropFirst() {
            planPass(left: row[i - 1], right: row[i], size: size, greet: greet)
        }

        // 飘降时也会被同向风吹到一起，但不让空中的伙伴推着地面伙伴跑。
        row.removeAll(keepingCapacity: true)
        for u in walkers where !u.dragging && !u.isPassing && !u.root.isHidden { row.append(u) }
        row.sort { a, b in a.gliding == b.gliding ? a.y < b.y : !a.gliding }
        var start = 0
        while start < row.count {
            let first = row[start]
            var end = start + 1
            while end < row.count && row[end].gliding == first.gliding && row[end].y - first.y < 36 {
                end += 1
            }
            if end - start > 1 { separate(start..<end, width: size.width, dt: dt) }
            start = end
        }
    }

    // 只考虑正前方即将碰面的邻居。迎面时由一只借道，同向时快的超越慢的。
    private func planPass(left: UmbrellaWalker, right: UmbrellaWalker, size: CGSize, greet: (CGPoint) -> Void) {
        let gap = right.x - left.x
        guard gap < 96, abs(left.y - right.y) < 36, !left.isPassing, !right.isPassing else { return }
        let lv = left.dir * left.forwardSpeed
        let rv = right.dir * right.forwardSpeed
        let closing = lv - rv
        guard closing > 4, gap < 79 + min(16, closing * 0.16) else { return }
        let headOn = lv > 0 && rv < 0
        let goRight = headOn ? rnd(0, closing) < lv : lv > 0
        let passer = goRight ? left : right
        let neighbor = goRight ? right : left
        let runway = goRight ? size.width - 28 - passer.x : passer.x - 28
        if !headOn && neighbor.forwardSpeed > 0 && runway < gap + 45 { return }
        guard passer.hopY < 6, passer.hopVy <= 0 else { return }
        let duration = headOn ? rnd(1.1, 1.42) : rnd(1.42, 1.75)
        let drift = (goRight ? rv : -lv) * duration
        let distance = min(runway, max(92, gap + 68 + drift))
        guard distance > 0 else { return }
        let arc = passer.gait == .waddle ? rnd(43, 51) : rnd(55, 74)
        let lift = min(arc, max(12, size.height - passer.y - 68))
        passer.behavior = .passing(elapsed: 0, duration: duration, distance: distance, lift: lift)
        if headOn && left.greetCooldown <= 0 && right.greetCooldown <= 0 {
            left.greetCooldown = rnd(12, 20)
            right.greetCooldown = rnd(12, 20)
            left.mind.notePeerGreeting(with: right.id)
            right.mind.notePeerGreeting(with: left.id)
            greet(CGPoint(x: neighbor.x, y: neighbor.y + 68))
        }
    }

    // 从坐标扣除间隔，合并逆序段并取均值，再限速靠近目标，避免拥挤区域瞬移。
    private func separate(_ range: Range<Int>, width: CGFloat, dt: CGFloat) {
        row[range].sort { $0.x < $1.x }
        let edge = min(28, width / 2)
        let gap = min(78, (width - 2 * edge) / CGFloat(range.count - 1))
        blocks.removeAll(keepingCapacity: true)
        for (i, u) in row[range].enumerated() {
            var mean = u.x - CGFloat(i) * gap
            var n = 1
            while let last = blocks.last, last.mean > mean {
                blocks.removeLast()
                mean = (mean * CGFloat(n) + last.mean * CGFloat(last.count)) / CGFloat(n + last.count)
                n += last.count
            }
            blocks.append((mean, n))
        }
        var index = 0
        for block in blocks {
            let base = max(edge, min(width - edge - CGFloat(range.count - 1) * gap, block.mean))
            for _ in 0..<block.count {
                let u = row[range.lowerBound + index]
                let delta = base + CGFloat(index) * gap - u.x
                if abs(delta) > 0.01 {
                    let limit = (u.gliding ? 210 : 150) * dt
                    u.x += max(-limit, min(limit, delta))
                    u.root.position.x = u.x
                }
                index += 1
            }
        }
    }
}
