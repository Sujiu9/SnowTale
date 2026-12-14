import SpriteKit

@MainActor final class TideSwimmer {
    let root = SKNode()
    let species: TideSpecies
    let sprite: SKSpriteNode
    let art: TideArtwork
    private var pose = -1
    let lane: CGFloat
    let scale: CGFloat
    let speed: CGFloat
    var x: CGFloat
    var y: CGFloat
    var dir: CGFloat
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var phase = rnd(0, .pi * 2)
    var escape: CGFloat = 0
    var bubbleDelay = rnd(1, 5)
    var opacity: CGFloat = 0

    var isShrimp: Bool { species == .shrimp }

    init(slot: Int, width: CGFloat, height: CGFloat) {
        let types = TideSpecies.allCases
        species = types[slot % types.count]
        let offset = (CGFloat(slot) * 0.618 + 0.48).truncatingRemainder(dividingBy: 1)
        switch species {
        case .shrimp: lane = rnd(0.01, 0.08); speed = rnd(9, 17)
        case .octopus: lane = rnd(0.08, 0.19); speed = rnd(10, 16)
        case .mandarin: lane = rnd(0.17, 0.32); speed = rnd(17, 26)
        case .jelly: lane = rnd(0.55, 0.78); speed = rnd(6, 12)
        case .turtle: lane = rnd(0.61, 0.85); speed = rnd(18, 29)
        default: lane = 0.23 + offset * 0.59; speed = rnd(25, 49)
        }
        scale = rnd(0.93, 1.16)
        // 新一批同种生物从不同水域出现，避免两只慢速的虾或水母一直叠在一起。
        let group = CGFloat(slot / types.count)
        let start = CGFloat(slot % types.count) * 0.382 + group * 0.47 + 0.4
        x = width * (0.08 + 0.84 * start.truncatingRemainder(dividingBy: 1))
        y = 12 + max(0, height - 36) * lane
        dir = Bool.random() ? 1 : -1
        art = TideArtwork.forSpecies(species)
        sprite = SKSpriteNode(texture: art.texture, size: art.size)
        root.addChild(sprite)
        root.zPosition = 4.81 + scale * 0.025
        root.alpha = 0
    }

    func swim(dt: CGFloat, time: CGFloat, width: CGFloat, height: CGFloat, mouse: CGPoint?, neighbors: [TideSwimmer]) {
        escape = max(0, escape - dt)
        if let mouse, escape == 0, hypot(mouse.x - x, mouse.y - y) < 72 {
            escape = 1.4
            let away: CGFloat = x >= mouse.x ? 1 : -1
            // 虾受惊时面朝来处，屈腹倒弹；鱼转身向前冲。
            dir = isShrimp ? -away : away
            switch species {
            case .shrimp: vx = away * 205; vy = 115
            case .jelly: vx = away * 12; vy = 36
            case .turtle: vx = away * 54; vy = -30
            case .octopus: vx = away * 72; vy = 65
            default: vx = away * 125; vy = y > mouse.y ? 54 : -54
            }
        }
        let burst = max(0, (escape - 0.8) / 0.6)
        let cruising = 0.94 + 0.18 * sin(time * 1.3 + lane * 18)
        var horizontal = dir * speed * cruising
        let s = scale * min(1, max(0.12, (height - 14) / 88))
        let radius = max(6, art.size.height * s * 0.57)
        let low = radius + 2
        let high = max(low, height - 11 - radius)
        let swaying = sin(time * 0.85 + 16 * lane) * (isShrimp ? 4 : min(38, height * 0.09))
        let drift = isShrimp ? 0 : sin(time * 0.24 + lane * 9) * 0.1
        let ideal = low + (high - low) * (lane + drift) + swaying
        var vertical = (ideal - y) * 1.7

        let cadence: CGFloat
        switch species {
        case .shrimp:
            horizontal *= max(0, sin(time * 2.1 + lane * 90) + 0.45)
            cadence = 5.4
        case .jelly:
            vertical += 32 * cos(phase)
            horizontal *= 0.65 + sin(time * 0.45) * 0.4
            cadence = 2.6
        case .turtle:
            horizontal *= 0.95 + 0.40 * sin(phase)
            vertical += 7 * sin(phase)
            cadence = 2.25
        case .octopus:
            let jet = pow(max(0, sin(phase)), 3)
            horizontal *= 0.32 + jet * 2.8
            vertical += 32 * jet
            cadence = 2.9
        case .mandarin:
            horizontal *= 0.78 + 0.48 * cos(time * 1.1)
            cadence = 5.5
        default:
            cadence = 4.5 + abs(vx) * 0.1
        }
        for other in neighbors where other !== self {
            let dx = other.x - x, dy = other.y - y
            guard abs(dx) < 150 && abs(dy) < 75 else { continue }
            // 预测半秒内的接近距离，用实际精灵尺寸决定让出的水层。
            let relative = other.vx - vx
            let lead = dx * relative < 0 ? abs(relative) * 0.55 : 0
            let clearance = min(high - low, (art.size.height + other.art.size.height) * s * 0.68)
            let proximity = min(1, max(0, (92 + lead - abs(dx)) / 38))
            if proximity > 0 && abs(dy) < clearance {
                let goDown = dy > 0 || (dy == 0 && dx > 0)
                vertical += (goDown ? -1 : 1) * (clearance - abs(dy)) * 6 * proximity
            } else if species.isFish && species == other.species && dir == other.dir {
                horizontal += (other.vx - horizontal) * 0.16
                vertical += dy * 0.3
            }
        }
        let margin = min(art.size.width * s * 0.62, width / 2)
        if burst > 0 {
            horizontal = isShrimp ? -dir * 160 * burst : dir * speed * (1 + 2 * burst)
        }
        if (x < margin + 12 && horizontal < 0) || (x > width - margin - 12 && horizontal > 0) {
            dir = x < width / 2 ? 1 : -1
            horizontal = dir * speed
            escape = min(escape, 0.8)
        }
        vx += (horizontal - vx) * min(1, dt * 5)
        vy += (max(-65, min(65, vertical)) - vy) * min(1, dt * 4)
        x = max(margin, min(width - margin, x + vx * dt))
        y = max(low, min(high, y + vy * dt))
        phase = (phase + dt * cadence * (1 + burst)).truncatingRemainder(dividingBy: 2 * .pi)
        let turn = isShrimp ? dir : max(-1, min(1, vx / max(1, speed * 0.5)))
        root.xScale = species == .jelly ? s : s * (turn < 0 ? -1 : 1) * max(0.45, abs(turn))
        root.yScale = s
        root.position = CGPoint(x: x, y: y)
        let tilt = species == .jelly ? 0.08 * sin(time * 1.3 + lane * 8) : dir * max(-0.24, min(0.24, vy * 0.006))
        root.zRotation = tilt + 0.035 * sin(phase)
        let frame = Int(phase / (2 * .pi) * CGFloat(art.poses.count)) % art.poses.count
        let next = Cfg.saveBattery ? frame - frame % 2 : frame
        if next != pose {
            sprite.warpGeometry = art.poses[next]
            pose = next
        }
        root.alpha = opacity * min(1, 0.54 + 0.44 * scale) * min(1, max(0, (height - 20) / 16))
    }
}

@MainActor final class TideLife {
    private(set) var swimmers: [TideSwimmer] = []
    private var arrival: CGFloat = 0
    private var ambientBubble: CGFloat = 0
    private let texture = makeRainBubbleTexture()
    private var bubbles: [SKSpriteNode] = []

    func clear() {
        for creature in swimmers { creature.root.removeFromParent() }
        swimmers.removeAll()
        for bubble in bubbles { bubble.removeFromParent() }
        bubbles.removeAll()
        arrival = 0
        ambientBubble = 0
    }

    func step(parent: SKNode, dt: CGFloat, time: CGFloat, width: CGFloat, height: CGFloat, mouse: CGPoint?, active: Bool) {
        guard height > 20 else {
            if !swimmers.isEmpty || !bubbles.isEmpty { clear() }
            return
        }
        let economical = Cfg.saveBattery
        let capacity = min(22, 3 + Int(width * max(0, height - 30) / 54_000))
        let target = active && Cfg.tideLifeEnabled && height >= 30
            ? (economical ? max(3, capacity / 2) : capacity) : 0
        arrival -= dt
        if swimmers.count < target && arrival <= 0 {
            let swimmer = TideSwimmer(slot: swimmers.count, width: width, height: height)
            parent.addChild(swimmer.root)
            swimmers.append(swimmer)
            arrival = rnd(0.14, 0.27)
        }
        for (index, swimmer) in swimmers.enumerated() {
            let change: CGFloat = index < target ? 1.6 : -3
            swimmer.opacity = min(1, max(0, swimmer.opacity + change * dt))
            swimmer.swim(dt: dt, time: time, width: width, height: height, mouse: mouse, neighbors: swimmers)
            if !economical && swimmer.species.isFish && swimmer.opacity > 0.7 {
                swimmer.bubbleDelay -= dt
                if swimmer.bubbleDelay <= 0 {
                    addBubble(parent, x: swimmer.x + swimmer.art.size.width * 0.45 * swimmer.root.xScale,
                              y: swimmer.y, diameter: rnd(3, 5))
                    swimmer.bubbleDelay = rnd(3, 8)
                }
            }
        }
        while swimmers.count > target, let last = swimmers.last, last.opacity <= 0 {
            last.root.removeFromParent()
            swimmers.removeLast()
        }

        // 气泡只在水下存活，退潮时根据实时水位消失，不继续向桌面上方冒。
        ambientBubble -= dt
        if ambientBubble <= 0 && height > 26 {
            addBubble(parent, x: rnd(0.03, 0.97) * width, y: rnd(4, height * 0.34), diameter: rnd(3.8, 7.2))
            ambientBubble = economical ? 0.8 : rnd(0.27, 0.55)
        }
        for i in bubbles.indices.reversed() {
            let bubble = bubbles[i]
            bubble.position.y += dt * (48 + 5 * bubble.size.width)
            bubble.position.x += dt * sin(time * 3 + bubble.size.width * 5) * 10
            let remaining = height - 10 - bubble.position.y
            if remaining <= 0 {
                bubble.removeFromParent()
                bubbles.remove(at: i)
            } else {
                bubble.alpha = min(0.8, remaining / 15)
            }
        }
    }

    private func addBubble(_ parent: SKNode, x: CGFloat, y: CGFloat, diameter: CGFloat) {
        guard bubbles.count < (Cfg.saveBattery ? 10 : 32) else { return }
        let node = SKSpriteNode(texture: texture, size: CGSize(width: diameter, height: diameter))
        node.position = CGPoint(x: x, y: y)
        node.zPosition = 4.75
        parent.addChild(node)
        bubbles.append(node)
    }
}
