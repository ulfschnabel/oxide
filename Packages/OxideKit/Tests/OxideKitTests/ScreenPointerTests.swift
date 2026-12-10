import CoreGraphics
import Testing

@testable import OxideKit

/// A Mac reports no pointer movement to the app while the right or middle
/// button is down: the screen's pointer position is followed instead.
struct ScreenPointerTests {
    @Test func movesFromWhereThePressWasScreenYUp() {
        let follow = ScreenPointer(view: CGPoint(x: 100, y: 200), screen: CGPoint(x: 500, y: 800), scale: 1)
        // Right 30, and up 40 on the screen: down is +y in the view.
        #expect(follow.viewPoint(screen: CGPoint(x: 530, y: 760)) == CGPoint(x: 130, y: 240))
        #expect(follow.viewPoint(screen: CGPoint(x: 500, y: 800)) == CGPoint(x: 100, y: 200))
    }

    @Test func scalesScreenPointsToViewPoints() {
        // Scaled to match iPad, a view point is 0.77 screen points.
        let follow = ScreenPointer(view: .zero, screen: .zero, scale: 1 / 0.77)
        let p = follow.viewPoint(screen: CGPoint(x: 77, y: -77))
        #expect(abs(p.x - 100) < 0.001 && abs(p.y - 100) < 0.001)
    }
}
