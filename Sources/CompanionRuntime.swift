import SpriteKit

/// 实例跟着角色跨屏移动。物种只决定绘制和动作，UUID 才是互动和记忆的身份。
@MainActor class CompanionInstance: Identifiable {
    let id = UUID()
    let species: CompanionSpecies
    let mind: CompanionMind

    let root: SKNode
    let body: SKNode
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var dir: CGFloat
    var airborne = false
    var onDock = false
    // 保留到下次支撑检测；否则窗口销毁时弱引用提前归零，会直接瞬移到地面。
    var windowPile: Pile?
    var manuallyPlaced = false
    weak var drag: CompanionDrag?
    var dragging: Bool { drag != nil }

    init(species: CompanionSpecies, root: SKNode, body: SKNode, x: CGFloat, y: CGFloat, dir: CGFloat) {
        self.species = species
        self.mind = CompanionMind(species: species)
        self.root = root
        self.body = body
        self.x = x
        self.y = y
        self.dir = dir
        renderPosition()
    }

    func renderPosition() {
        root.position = CGPoint(x: x, y: y)
    }

    func reparent(to parent: SKNode) {
        guard root.parent !== parent else { return }
        root.removeFromParent()
        parent.addChild(root)
    }

    func walk(_ distance: CGFloat) {
        x += dir * distance
    }

    func advanceX(_ dt: CGFloat, drift: CGFloat = 0) {
        x += (vx + drift) * dt
    }

    @discardableResult
    func advanceY(_ dt: CGFloat, ceiling: CGFloat, restitution: CGFloat) -> Bool {
        y += vy * dt
        guard vy > 0, y > ceiling else { return false }
        y = ceiling
        vy *= -restitution
        return true
    }

    /// 返回撞到的边；地面行走直接转身，空中还会反弹。
    enum Edge { case left, right }
    @discardableResult
    func constrainX(_ left: CGFloat, _ right: CGFloat, restitution: CGFloat? = nil) -> Edge? {
        let edge: Edge
        if x <= left { edge = .left }
        else if x >= right { edge = .right }
        else { return nil }
        x = left > right ? (left + right) / 2 : (edge == .left ? left : right)
        dir = edge == .left ? 1 : -1
        if let restitution { vx = dir * abs(vx) * restitution }
        return edge
    }

    func leavePlatform() {
        windowPile = nil
        onDock = false
        root.isHidden = false
        airborne = true
    }

    func land(at height: CGFloat, dock: Bool = false, window: Pile? = nil) {
        y = height
        onDock = dock
        windowPile = window
        airborne = false
        vx = 0
        vy = 0
    }
}

extension DesktopWorld {
    /// 雨天的可站立 Dock 与积雪层无关；潮位以下的窗口不能落脚。
    func landCompanion(_ pet: CompanionInstance, from previousY: CGFloat, dock: CGRect?,
                       floor: CGFloat, waterLevel: CGFloat? = nil) -> Bool {
        guard pet.vy < 0 else { return false }
        let rain = waterLevel != nil
        func crosses(_ height: CGFloat, tolerance: CGFloat) -> Bool {
            previousY >= height - (rain ? 2 : 4) && pet.y <= height + tolerance
        }
        if let dock, pet.x >= dock.minX + 12, pet.x <= dock.maxX - 12,
           crosses(dock.maxY, tolerance: rain ? 2 : 0) {
            pet.land(at: dock.maxY, dock: true)
            return true
        }
        let inset: CGFloat = rain ? 14 : 16
        for item in order {
            guard let p = piles[item.id], p.width > (rain ? 90 : 60),
                  p.topY > (waterLevel ?? -.infinity), crosses(p.topY, tolerance: rain ? 4 : 0),
                  pet.x >= p.minX + inset, pet.x <= p.minX + p.width - inset,
                  let col = p.col(at: pet.x), !p.occ[col] else { continue }
            pet.land(at: p.topY, window: p)
            return true
        }
        guard pet.y <= floor else { return false }
        pet.land(at: floor)
        return true
    }

    func supportedWindow(for pet: CompanionInstance) -> Pile? {
        guard let pile = pet.windowPile else { return nil }
        guard pile.width > 60, piles.values.contains(where: { $0 === pile }) else {
            pet.leavePlatform()
            return nil
        }
        return pile
    }
}
