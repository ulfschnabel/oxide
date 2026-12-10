import CoreGraphics

/// Follows the pointer by its position on the screen (y up, screen points)
/// from a known pair: where it was in the view (y down, view points) and on
/// the screen at the same moment. For a Mac, which tells an app nothing about
/// the pointer while its right or middle button is down.
public struct ScreenPointer: Sendable {
    public let view: CGPoint
    public let screen: CGPoint
    /// View points per screen point (1, or 1/0.77 when scaled to match iPad).
    public let scale: CGFloat

    public init(view: CGPoint, screen: CGPoint, scale: CGFloat) {
        self.view = view
        self.screen = screen
        self.scale = scale
    }

    public func viewPoint(screen now: CGPoint) -> CGPoint {
        CGPoint(x: view.x + (now.x - screen.x) * scale,
                y: view.y - (now.y - screen.y) * scale)
    }
}
