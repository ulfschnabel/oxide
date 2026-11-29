# CZstd

The decompressor of [zstd](https://github.com/facebook/zstd) 1.5.7 (BSD license, see LICENSE):
`lib/zstd.h`, `lib/zstd_errors.h`, the decompression sources from `lib/common` and
`lib/decompress`, unchanged. No assembly (`ZSTD_DISABLE_ASM`), no legacy formats.

RustDesk hosts compress clipboard text with zstd (`hbb_common/src/compress.rs`).

Source: zstd-1.5.7.tar.gz from the GitHub release, sha256
eb33e51f49a15e023950cd7825ca74a4a2b43db8354825ac24fc1b7ee09e6fa3.
