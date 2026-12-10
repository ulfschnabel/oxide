import Foundation

/// The Mac's right, middle and side buttons come from GameController's mouse.
/// There is one per mouse, and each button holds one handler, so every session
/// window shares it: a press goes to the session that accepts it (the pointer
/// is over its picture in the front window), its release to the same session,
/// wherever the pointer is by then, so nothing stays down on a host.
public final class MouseButtonRouter {
    public struct Token: Hashable, Sendable {
        fileprivate let id = UUID()
    }

    private struct Target {
        let accepts: () -> Bool
        let handle: (MouseButton, Bool) -> Void
    }

    private var targets: [Token: Target] = [:]
    /// Who got each button that is down.
    private var pressedBy: [MouseButton: Token] = [:]

    public init() {}

    /// A session window: `accepts` says whether a press now is for it,
    /// `handle` gets the button and whether it is down.
    public func add(accepts: @escaping () -> Bool, handle: @escaping (MouseButton, Bool) -> Void) -> Token {
        let token = Token()
        targets[token] = Target(accepts: accepts, handle: handle)
        return token
    }

    public func remove(_ token: Token) {
        targets[token] = nil
        pressedBy = pressedBy.filter { $0.value != token }
    }

    /// Lets go of every held button, for when their releases won't arrive
    /// (the app goes inactive: GameController stops reporting).
    public func releaseAll() {
        let held = pressedBy
        pressedBy = [:]
        for (button, token) in held { targets[token]?.handle(button, false) }
    }

    public func button(_ button: MouseButton, pressed: Bool) {
        if pressed {
            // Down again without an up: its release was lost (the app was
            // inactive). Let go of it first.
            if let stale = pressedBy.removeValue(forKey: button) {
                targets[stale]?.handle(button, false)
            }
            guard let (token, target) = targets.first(where: { $0.value.accepts() }) else { return }
            pressedBy[button] = token
            target.handle(button, true)
        } else if let token = pressedBy.removeValue(forKey: button) {
            targets[token]?.handle(button, false)
        }
    }
}
