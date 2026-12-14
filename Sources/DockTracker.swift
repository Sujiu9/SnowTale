import Cocoa

// MARK: - Find the Dock (uses macOS CoreDock live geometry, with Accessibility fallback)

private typealias CoreDockGetRectFn = @convention(c) (UnsafeMutablePointer<CGRect>) -> Void
private typealias CoreDockGetOrientationFn = @convention(c) (UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Void
private typealias CoreDockGetAutoHideFn = @convention(c) () -> Bool

private let dynamicCoreDockGetRect: CoreDockGetRectFn? = {
    let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
    guard let sym = dlsym(rtldDefault, "CoreDockGetRect") else { return nil }
    return unsafeBitCast(sym, to: CoreDockGetRectFn.self)
}()

private let dynamicCoreDockGetOrientation: CoreDockGetOrientationFn? = {
    let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
    guard let sym = dlsym(rtldDefault, "CoreDockGetOrientationAndPinning") else { return nil }
    return unsafeBitCast(sym, to: CoreDockGetOrientationFn.self)
}()

private let dynamicCoreDockGetAutoHide: CoreDockGetAutoHideFn? = {
    let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
    guard let sym = dlsym(rtldDefault, "CoreDockGetAutoHideEnabled") else { return nil }
    return unsafeBitCast(sym, to: CoreDockGetAutoHideFn.self)
}()

@MainActor final class DockTracker {
    nonisolated static func isAutoHideEnabled() -> Bool {
        if let fn = dynamicCoreDockGetAutoHide {
            return fn()
        }
        return UserDefaults(suiteName: "com.apple.dock")?.bool(forKey: "autohide") ?? false
    }
    private(set) var isTrusted = false
    private var warned = false
    private var fetching = false
    private let queue = DispatchQueue(label: "winter.dock-tracker", qos: .utility)

    init() {
        isTrusted = AXIsProcessTrusted()
    }

    @discardableResult
    func refreshTrust() -> Bool {
        isTrusted = AXIsProcessTrusted()
        return isTrusted
    }

    func requestTrustAndOpenSettings() {
        if refreshTrust() { return }
        let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        isTrusted = AXIsProcessTrustedWithOptions(opts)
        if isTrusted { return }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Asynchronously query the Dock icon area frame so Accessibility IPC never blocks the 60fps main loop.
    func fetchFrame(_ completion: @escaping @MainActor (CGRect?, String, Bool) -> Void) {
        guard !fetching else { return }
        fetching = true
        let wasWarned = warned
        queue.async { [weak self] in
            let (rect, err, nowTrusted, shouldWarn) = Self.queryFrame(wasWarned: wasWarned)
            Task { @MainActor in
                guard let self = self else { return }
                self.fetching = false
                self.isTrusted = nowTrusted
                if shouldWarn {
                    self.warned = true
                    print("❄︎ 想精确贴合程序坞：请到「系统设置 → 隐私与安全性 → 辅助功能」勾选本应用（目前将按屏幕底部估算程序坞区域）。")
                }
                completion(rect, err, nowTrusted)
            }
        }
    }

    /// Frame of the outer Dock glass pill (global macOS coordinates, origin top-left); nil if unavailable or not bottom Dock
    nonisolated private static func queryFrame(wasWarned: Bool) -> (CGRect?, String, Bool, Bool) {
        if let getRect = dynamicCoreDockGetRect, let getOri = dynamicCoreDockGetOrientation {
            var cdRect = CGRect.zero
            var ori: Int32 = 0
            var pin: Int32 = 0
            getRect(&cdRect)
            getOri(&ori, &pin)
            // ori == 2 means bottom Dock; cdRect is the exact live outer Dock pill frame (no permissions needed)
            if ori == 2, cdRect.width > 60, cdRect.height > 16 {
                return (cdRect, "", true, false)
            }
        }

        let isTrusted = AXIsProcessTrusted()
        if !isTrusted {
            return (nil, "未获得辅助功能权限", false, !wasWarned)
        }
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            return (nil, "未找到程序坞进程", true, false)
        }
        let axApp = AXUIElementCreateApplication(dock.processIdentifier)
        var childrenRef: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(axApp, kAXChildrenAttribute as CFString, &childrenRef)
        guard err == .success, let children = childrenRef as? [AXUIElement] else {
            return (nil, "无法读取程序坞子元素（AXError \(err.rawValue)）", true, false)
        }
        var roles: [String] = []
        for child in children {
            var roleRef: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef)
            let role = (roleRef as? String) ?? "?"
            roles.append(role)
            guard role == kAXListRole else { continue }
            var posRef: CFTypeRef?
            var sizeRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(child, kAXPositionAttribute as CFString, &posRef) == .success,
                  AXUIElementCopyAttributeValue(child, kAXSizeAttribute as CFString, &sizeRef) == .success,
                  let pv = posRef, let sv = sizeRef,
                  CFGetTypeID(pv) == AXValueGetTypeID(), CFGetTypeID(sv) == AXValueGetTypeID() else { continue }
            var pos = CGPoint.zero
            var sz = CGSize.zero
            AXValueGetValue(pv as! AXValue, .cgPoint, &pos)
            AXValueGetValue(sv as! AXValue, .cgSize, &sz)
            return (CGRect(x: pos.x - Cfg.dockPad, y: pos.y, width: sz.width + 2 * Cfg.dockPad, height: sz.height), "", true, false)
        }
        return (nil, "程序坞子元素中没有 AXList（角色：\(roles)）", true, false)
    }
}
