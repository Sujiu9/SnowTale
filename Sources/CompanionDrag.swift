import SpriteKit

/// macOS 把整段拖动交给按下时的窗口。鼠标采样始终在源屏坐标系中，预览节点使用目标屏坐标。
@MainActor final class CompanionDrag {
    let pet: CompanionInstance
    let down: CGPoint
    let offset: CGPoint
    private let sourceWindow: Pile?
    private let sourceDock: Bool
    private(set) var target: CGPoint
    private(set) var velocity = CGVector.zero
    private var sampledAt: CGFloat
    var missingMouseUpTime: CGFloat = 0

    init(_ pet: CompanionInstance, at point: CGPoint, time: CGFloat) {
        self.pet = pet
        down = point
        offset = CGPoint(x: pet.x - point.x, y: pet.y - point.y)
        sourceWindow = pet.windowPile
        sourceDock = pet.onDock
        target = point
        sampledAt = time
        pet.drag = self
        pet.windowPile = nil
        pet.onDock = false
        pet.airborne = false
        pet.vx = 0
        pet.vy = 0
    }

    func restoreTapSupport(in scene: DesktopWorld) {
        if let sourceWindow {
            pet.windowPile = sourceWindow
            if let window = scene.supportedWindow(for: pet) { pet.y = window.topY }
        } else if sourceDock {
            pet.onDock = true
        }
    }

    func track(_ point: CGPoint, time: CGFloat, released: Bool) {
        let elapsed = time - sampledAt
        if !released {
            let dt = max(1 / 120, min(1 / 30, elapsed))
            let blend = 1 - pow(0.72, dt * 60)
            velocity.dx += ((point.x - target.x) / dt - velocity.dx) * blend
            velocity.dy += ((point.y - target.y) / dt - velocity.dy) * blend
        } else if elapsed > 0.12 {
            velocity = .zero
        }
        target = point
        sampledAt = time
    }

    func place(at point: CGPoint, in scene: DesktopWorld, cancelling: Bool = false) {
        let margin: CGFloat
        let foot: CGFloat
        let head: CGFloat
        switch pet.species {
        case .rain, .custom: (margin, foot, head) = (28, 2, 55)
        case .winter: (margin, foot, head) = cancelling ? (16, 0, 52) : (0, 0, 40)
        }
        let parent = scene.companionParent(for: pet)
        if pet.root.parent !== parent {
            pet.reparent(to: parent)
            if !cancelling { scene.boostFocusVisibility() }
        }
        pet.x = max(margin, min(scene.size.width - margin, point.x + offset.x))
        pet.y = max(foot, min(scene.size.height - head, point.y + offset.y))
        pet.renderPosition()
    }
}

extension DesktopWorld {
    func beginCompanionDrag(_ pet: CompanionInstance, at point: CGPoint) {
        cancelCompanionDrag()
        if let u = pet as? UmbrellaWalker {
            // 空中抓取按可见脚底算偏移，不跳回起跳点。
            u.y += u.body.position.y
            u.body.position.y = 0
            u.renderPosition()
            if u.isPassing { u.behavior = .walk }
        } else if let b = pet as? SnowBuddy {
            removeParachute(b, floatAway: false)
            b.ladderNode?.removeFromParent()
            b.ladderNode = nil
            b.ladderProgress = -1
            b.wallSide = 0
            b.jellyWobbleT = 0.50
        }
        companionDrag = CompanionDrag(pet, at: point, time: t)
    }

    func cancelCompanionDrag() {
        guard let drag = companionDrag else { return }
        // target 可能已经在另一块屏幕上，取消时回到按下时的源屏位置。
        drag.place(at: drag.down, in: self, cancelling: true)
        drag.pet.drag = nil
        drag.pet.body.zRotation = 0
        drag.pet.leavePlatform()
        companionDrag = nil
    }

    func moveCompanion(to m: CGPoint, released: Bool) {
        guard let drag = companionDrag else { return }
        let pet = drag.pet
        let global = CGPoint(x: desktopFrame.minX + m.x, y: desktopFrame.minY + m.y)
        let destination = destinationAt?(global) ?? self
        let point = CGPoint(x: global.x - destination.desktopFrame.minX, y: global.y - destination.desktopFrame.minY)
        drag.track(m, time: t, released: released)
        drag.place(at: point, in: destination)
        guard released else { return }
        companionDrag = nil
        pet.drag = nil
        pet.body.zRotation = 0
        if destination !== self {
            transferCompanion(pet, to: destination)
        } else if hypot(m.x - drag.down.x, m.y - drag.down.y) < 8,
                  hypot(drag.velocity.dx, drag.velocity.dy) < 90 {
            drag.restoreTapSupport(in: self)
            if let b = pet as? SnowBuddy {
                if !b.falling { b.y = buddySurfaceBounds(for: b).topY }
                triggerBuddyReaction(b)
            } else if let u = pet as? UmbrellaWalker {
                triggerUmbrellaReaction(u)
            }
            pet.renderPosition()
            return
        }
        pet.manuallyPlaced = true
        pet.leavePlatform()
        if let b = pet as? SnowBuddy {
            destination.dropWinterBuddy(b, velocity: drag.velocity)
        } else if let u = pet as? UmbrellaWalker {
            destination.dropUmbrella(u, at: point, velocity: drag.velocity)
        }
        pet.renderPosition()
    }

    private func dropWinterBuddy(_ b: SnowBuddy, velocity: CGVector) {
        if (b.x <= 68 || b.x >= size.width - 68) && b.y > 60 {
            attachBuddyToWall(b, side: b.x < size.width * 0.5 ? -1 : 1)
        } else {
            b.vx = max(-950, min(950, velocity.dx * 0.62))
            b.vy = max(-550, min(880, velocity.dy * 0.62))
            b.jellyWobbleT = 0.58
        }
    }

    private func dropUmbrella(_ u: UmbrellaWalker, at point: CGPoint, velocity: CGVector) {
        u.vx = max(-360, min(360, velocity.dx * 0.45))
        u.vy = max(-180, min(260, velocity.dy * 0.45))
        u.dockCooldown = 0
        if let dock = rainDock, point.x >= dock.minX, point.x <= dock.maxX,
           point.y >= dock.minY, point.y <= dock.maxY + 54 {
            u.constrainX(dock.minX + 18, dock.maxX - 18)
            u.land(at: dock.maxY, dock: true)
            u.dockStay = rnd(14, 30)
            u.behavior = .walk
        }
        BuddySFXEngine.shared.playUmbrellaWhoosh()
    }
}
