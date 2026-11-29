import CZstd
import Foundation

/// zstd frames, as RustDesk compresses clipboard content (hbb_common/src/compress.rs).
public enum Zstd {
    public enum Failure: Error, Equatable {
        case corrupt(String)
        case tooLarge
    }

    /// The most a frame may expand to (RustDesk's own cap is 256 MiB; text is far smaller).
    public static let maxOutput = 64 << 20

    public static func decompress(_ data: Data) throws -> Data {
        guard let stream = ZSTD_createDStream() else { throw Failure.corrupt("no stream") }
        defer { ZSTD_freeDStream(stream) }
        ZSTD_initDStream(stream)
        var output = Data()
        var chunk = [UInt8](repeating: 0, count: ZSTD_DStreamOutSize())
        var finished = false
        try data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            var input = ZSTD_inBuffer(src: raw.baseAddress, size: raw.count, pos: 0)
            while true {
                let (result, produced) = chunk.withUnsafeMutableBytes { buffer -> (Int, Int) in
                    var out = ZSTD_outBuffer(dst: buffer.baseAddress, size: buffer.count, pos: 0)
                    let result = ZSTD_decompressStream(stream, &out, &input)
                    return (result, out.pos)
                }
                if ZSTD_isError(result) != 0 { throw Failure.corrupt(String(cString: ZSTD_getErrorName(result))) }
                output.append(contentsOf: chunk[..<produced])
                guard output.count <= maxOutput else { throw Failure.tooLarge }
                finished = result == 0  // the last frame so far is complete
                // Stop once all input is used and nothing more came out.
                if input.pos == input.size, produced < chunk.count { break }
            }
        }
        guard finished else { throw Failure.corrupt("truncated") }
        return output
    }
}

/// The text in a host's clipboard message (other formats aren't shared).
public enum ClipboardText {
    public static func text(in clipboard: Hbb_Clipboard) -> String? {
        guard clipboard.format == .text else { return nil }
        let content: Data
        if clipboard.compress {
            guard let decompressed = try? Zstd.decompress(clipboard.content) else { return nil }
            content = decompressed
        } else {
            content = clipboard.content
        }
        return String(data: content, encoding: .utf8)
    }

    /// The text entry of a host's several formats (Windows sends HTML, RTF and text together).
    public static func text(in clipboards: Hbb_MultiClipboards) -> String? {
        clipboards.clipboards.lazy.compactMap { text(in: $0) }.first
    }
}
