import AppKit
import SpriteKit

extension DesktopWorld {
    func boostFocusVisibility(seconds: CGFloat = 4.0) {
        focusOverrideUntil = max(focusOverrideUntil, t + seconds)
        if isFocusFaded {
            isFocusFaded = false
            onAmbientStatusChange?()
        }
        focusAlpha = 1.0
        applyFocusAlpha()
    }

    // MARK: - 专注退避

    func stepFocusFade(_ dt: CGFloat) {
        if !Cfg.focusAutoFade || t < focusOverrideUntil {
            if isFocusFaded {
                isFocusFaded = false
                onAmbientStatusChange?()
            }
            if focusAlpha < 0.999 {
                focusAlpha = min(1.0, focusAlpha + dt * 2.8)
                applyFocusAlpha()
            }
            return
        }

        focusPollAcc += dt
        if focusPollAcc >= 0.25 {
            focusPollAcc = 0
            let sinceKey = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
            let typingNow = sinceKey >= 0 && sinceKey < 2.8
            if typingNow != isFocusFaded {
                isFocusFaded = typingNow
                onAmbientStatusChange?()
            }
        }

        let target: CGFloat = isFocusFaded ? 0.18 : 1.0
        let rate: CGFloat = isFocusFaded ? 2.1 : 1.15
        if abs(focusAlpha - target) > 0.002 {
            focusAlpha += (target - focusAlpha) * min(1.0, dt * rate)
            applyFocusAlpha()
        }
    }

    private func applyFocusAlpha() {
        world.alpha = focusAlpha
        garlandRoot.alpha = focusAlpha
        nightSky.alpha = 0.35 + 0.65 * focusAlpha
    }
}
