import Foundation
import Testing

@testable import OxideKit

/// "Copied on the host: ünïcode 🙂 " twenty times, compressed by the zstd CLI
/// (as a RustDesk host does when that's smaller).
let compressedSample = Data(base64Encoded: "KLUv/QRoZQEANAJDb3BpZWQgb24gdGhlIGhvc3Q6IMO8bsOvY29kZSDwn5mCIAEAs2Qq9QQrFDBN")!
let sampleText = String(repeating: "Copied on the host: ünïcode 🙂 ", count: 20)

struct ClipboardTests {
    @Test func decompressesZstd() throws {
        #expect(try Zstd.decompress(compressedSample) == Data(sampleText.utf8))
        #expect(throws: Zstd.Failure.self) { try Zstd.decompress(Data([1, 2, 3, 4, 5, 6, 7, 8])) }
        #expect(throws: Zstd.Failure.self) { try Zstd.decompress(compressedSample.prefix(20)) }
    }

    @Test func twoFramesAreOneTextButATruncatedSecondFails() throws {
        // "one" and "two two two two", one frame each (16 bytes, then the rest).
        let frames = Data(base64Encoded: "KLUv/QRYGQAAb25l9qEIJCi1L/0EWFUAACB0d28gAQAbjgjkIDAT")!
        #expect(try Zstd.decompress(frames) == Data("onetwo two two two".utf8))
        #expect(throws: Zstd.Failure.self) { try Zstd.decompress(frames.dropLast(3)) }
    }

    @Test func textFromAClipboardMessage() {
        let plain = Hbb_Clipboard.with { $0.format = .text; $0.content = Data("héllo".utf8) }
        #expect(ClipboardText.text(in: plain) == "héllo")
        let compressed = Hbb_Clipboard.with { $0.format = .text; $0.compress = true; $0.content = compressedSample }
        #expect(ClipboardText.text(in: compressed) == sampleText)
        let html = Hbb_Clipboard.with { $0.format = .html; $0.content = Data("<b>x</b>".utf8) }
        #expect(ClipboardText.text(in: html) == nil)
        let broken = Hbb_Clipboard.with { $0.format = .text; $0.compress = true; $0.content = Data([9, 9, 9]) }
        #expect(ClipboardText.text(in: broken) == nil)
    }

    @Test func textFromSeveralFormatsIsTheTextOne() {
        let multi = Hbb_MultiClipboards.with {
            $0.clipboards = [
                .with { $0.format = .html; $0.content = Data("<b>bold</b>".utf8) },
                .with { $0.format = .text; $0.content = Data("bold".utf8) },
            ]
        }
        #expect(ClipboardText.text(in: multi) == "bold")
        #expect(ClipboardText.text(in: Hbb_MultiClipboards.with {
            $0.clipboards = [.with { $0.format = .imagePng; $0.content = Data([1]) }]
        }) == nil)
    }

    @Test func clipboardMessageIsPlainUTF8Text() {
        let message = Input.clipboard("naïve 🙂")
        guard case .clipboard(let clip)? = message.union else { Issue.record("not a clipboard message"); return }
        #expect(clip.format == .text)
        #expect(!clip.compress)
        #expect(clip.content == Data("naïve 🙂".utf8))
    }

    @Test func pasteShortcutFollowsTheHost() {
        func shortcut(_ platform: HostPlatform) -> (UInt32?, [Hbb_ControlKey]) {
            let m = Input.pasteShortcut(for: platform)
            if case .chr(let c)? = m.keyEvent.union { return (c, m.keyEvent.modifiers) }
            return (nil, m.keyEvent.modifiers)
        }
        #expect(shortcut(.windows) == (UInt32(("v" as Unicode.Scalar).value), [.control]))
        #expect(shortcut(.linux) == (UInt32(("v" as Unicode.Scalar).value), [.control]))
        #expect(shortcut(.macOS) == (UInt32(("v" as Unicode.Scalar).value), [.meta]))
    }

    @Test(arguments: [true, false]) func loginAsksForTheClipboardOrNot(share: Bool) async {
        let host = FakeHost()
        let session = Session(transport: host, host: "h", password: "p", shareClipboard: share)
        host.host(hashMessage())
        host.host(loginOK())
        Task { await session.run() }
        _ = await events(session, count: 1)
        let login = host.received.first { if case .loginRequest = $0.union { true } else { false } }
        #expect(login?.loginRequest.option.disableClipboard == (share ? .notSet : .yes))
        await session.close()
    }

    @Test func sessionReportsTheHostsClipboard() async {
        let host = FakeHost()
        let session = Session(transport: host, host: "h", password: "p")
        var single = Hbb_Message()
        single.clipboard = .with { $0.format = .text; $0.compress = true; $0.content = compressedSample }
        var multi = Hbb_Message()
        multi.multiClipboards = .with { $0.clipboards = [.with { $0.format = .text; $0.content = Data("two".utf8) }] }
        var image = Hbb_Message()
        image.clipboard = .with { $0.format = .imagePng; $0.content = Data([1, 2]) }
        host.host(hashMessage())
        host.host(loginOK())
        host.host(single)
        host.host(image)  // not text: nothing to report
        host.host(multi)
        Task { await session.run() }
        let got = await events(session, count: 3)
        #expect(got.dropFirst() == [.clipboard(sampleText), .clipboard("two")])
        await session.close()
    }
}

struct DemoClipboardTests {
    @Test func pastesWhatTheClientSent() {
        var desktop = DemoDesktop()
        desktop.receiveClipboard("pasted text")
        desktop.handle(Input.character("v", modifiers: [.control]).keyEvent)
        #expect(desktop.text == "pasted text")
        desktop.handle(Input.character("v", modifiers: [.meta]).keyEvent)
        #expect(desktop.text == "pasted textpasted text")
    }

    @Test func copiesItsText() {
        var desktop = DemoDesktop()
        desktop.handle(Input.text("hello demo").keyEvent)
        #expect(desktop.takeCopied() == nil)
        desktop.handle(Input.character("c", modifiers: [.control]).keyEvent)
        #expect(desktop.takeCopied() == "hello demo")
        #expect(desktop.takeCopied() == nil)
    }

    @Test func demoHostSendsWhatItCopied() async throws {
        let (client, end) = DemoLink.pair()
        let host = DemoHost()
        Task { await host.serve(end) }
        let session = Session(transport: client, host: DemoHost.address, password: DemoHost.password)
        Task { await session.run() }
        var events = session.events.makeAsyncIterator()
        while let e = await events.next() { if case .loggedIn = e { break } }
        try await session.send(Input.clipboard("from the phone"))
        try await session.send(Input.character("v", modifiers: [.control]))
        try await session.send(Input.character("c", modifiers: [.control]))
        var copied: String?
        let deadline = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < deadline, let e = await events.next() {
            if case .clipboard(let text) = e { copied = text; break }
        }
        #expect(copied == "from the phone")
        await session.close()
    }
}
