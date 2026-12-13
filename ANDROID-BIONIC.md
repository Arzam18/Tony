# Tony 2.1 — Android Bionic ARM64 build

This port adds an Android Bionic target to Tony's existing `t.lua` native-code
compiler. The original chess engine source (`tony.t`) is not rewritten and does
not require a Lua interpreter on the Android device.

## How the build works

- Lua 5.4 or newer runs `t.lua` on the GitHub Actions build host.
- `t.lua` directly generates an AArch64 ELF64 PIE executable for Android.
- The executable uses `/system/bin/linker64`, `libc.so`, and `libm.so` from
  Android Bionic; it is not a glibc Linux binary.
- Baseline code uses ARMv8-A NEON. Tony's existing runtime CPU-feature checks
  select optional DotProd and i8mm kernels when the device advertises them.
- The NNUE is embedded in the executable. The workflow downloads the official
  Tony 2.1 `netv5.tnns` release asset and verifies its expected length and
  `TYKTNNS8` marker before compiling.

## Build locally

Install Lua 5.4 or newer, Python 3, `file`, and an LLVM `llvm-objdump` that can
read AArch64 ELF files. Download the official `netv5.tnns` asset from:

`https://github.com/cturan/Tony/releases/download/2.1/netv5.tnns`

Place it in the repository root and run:

```sh
bash build-android.sh
```

The resulting executable is:

`dist/tony-2.1-android-arm64`

Build details and SHA-256 hashes are written to:

`dist/tony-2.1-android-arm64.BUILD-INFO.txt`

## PGO

The Android cross-target build intentionally omits `--pgo pgo.uci`. Tony's
current PGO mode runs the generated executable during compilation, which is
not possible on a normal x86_64 hosted runner for an AArch64 Android binary.
This does not affect correctness; it means the Android artifact is not
profile-guided by the repository's existing `pgo.uci` pass.

## Validation

The build script verifies ELF64/AArch64/PIE, the Android linker path, Bionic
library names, required Bionic startup and HWCAP imports, and PT_LOAD alignment
of at least 16 KiB. It disassembles only the executable PT_LOAD segment to
confirm baseline NEON instructions, and checks that the generated file contains
the compiler's DotProd and i8mm runtime kernel payloads.

A successful workflow build does not replace a device runtime test. The final
binary still needs UCI startup, NNUE initialization, perft, and search testing
on an Android ARM64 device.
