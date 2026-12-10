import Testing

@testable import OxideKit

/// On a Mac the right, middle and side buttons come from the one GameController
/// mouse, shared by every session window.
struct MouseButtonRouterTests {
    final class Window {
        var front = false
        var got: [(MouseButton, Bool)] = []
    }

    func add(_ w: Window, to router: MouseButtonRouter) -> MouseButtonRouter.Token {
        router.add(accepts: { w.front }) { w.got.append(($0, $1)) }
    }

    @Test func aPressGoesToTheWindowUnderThePointerWhicheverOpenedFirst() {
        let router = MouseButtonRouter()
        let first = Window(), second = Window()
        _ = add(first, to: router)
        _ = add(second, to: router)
        first.front = true
        router.button(.right, pressed: true)
        router.button(.right, pressed: false)
        #expect(first.got.map(\.0) == [.right, .right])
        #expect(first.got.map(\.1) == [true, false])
        #expect(second.got.isEmpty)
    }

    @Test func closingTheNewestWindowLeavesTheOthersTheirButtons() {
        let router = MouseButtonRouter()
        let first = Window(), second = Window()
        _ = add(first, to: router)
        let token = add(second, to: router)
        router.remove(token)
        first.front = true
        router.button(.right, pressed: true)
        #expect(first.got.count == 1)
    }

    @Test func theReleaseGoesWhereThePressWentWhereverThePointerIsThen() {
        let router = MouseButtonRouter()
        let first = Window(), second = Window()
        _ = add(first, to: router)
        _ = add(second, to: router)
        first.front = true
        router.button(.middle, pressed: true)
        first.front = false
        second.front = true
        router.button(.middle, pressed: false)
        #expect(first.got.map(\.1) == [true, false])
        #expect(second.got.isEmpty)
    }

    @Test func aPressAfterALostReleaseLetsGoOfTheOldOneFirst() {
        // The app went inactive with the button down: its release never came.
        let router = MouseButtonRouter()
        let first = Window(), second = Window()
        _ = add(first, to: router)
        _ = add(second, to: router)
        first.front = true
        router.button(.right, pressed: true)
        first.front = false
        second.front = true
        router.button(.right, pressed: true)
        router.button(.right, pressed: false)
        #expect(first.got.map(\.1) == [true, false])
        #expect(second.got.map(\.1) == [true, false])
    }

    @Test func releaseAllLetsGoOfEveryHeldButton() {
        let router = MouseButtonRouter()
        let first = Window()
        _ = add(first, to: router)
        first.front = true
        router.button(.right, pressed: true)
        router.button(.middle, pressed: true)
        router.releaseAll()
        #expect(first.got.filter { !$0.1 }.map(\.0).sorted { $0.rawValue < $1.rawValue } == [.right, .middle])
        router.button(.right, pressed: false)  // the late release goes nowhere
        #expect(first.got.count == 4)
    }

    @Test func aPressOutsideEverySessionGoesNowhere() {
        let router = MouseButtonRouter()
        let first = Window()
        _ = add(first, to: router)
        router.button(.right, pressed: true)
        router.button(.right, pressed: false)
        #expect(first.got.isEmpty)
    }
}
