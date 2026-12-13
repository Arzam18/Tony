# Tony

UCI chess engine in T. The compiler is `t.lua`. It emits native code for macOS and Linux (arm64, x86_64), Windows (x86_64), and Android Bionic (arm64).

The engine is `tony.t`: bitboards, Chess960, PVS, quiescence, transposition table, Lazy SMP, Syzygy, Polyglot, NNUE.

You can find it on Lichess under the name [`TonyEngine`](https://lichess.org/@/TonyEngine)

Here are its current ratings:

[![Lichess bullet](https://lichess-shield.vercel.app/api?username=TonyEngine&format=bullet)](https://lichess.org/@/TonyEngine/perf/bullet)
[![Lichess blitz](https://lichess-shield.vercel.app/api?username=TonyEngine&format=blitz)](https://lichess.org/@/TonyEngine/perf/blitz)
[![Lichess rapid](https://lichess-shield.vercel.app/api?username=TonyEngine&format=rapid)](https://lichess.org/@/TonyEngine/perf/rapid)

## Download

- [Windows x86_64 AVX2](https://github.com/cturan/Tony/releases/download/2.1/tony-2.1-windows-x86_64-avx2.exe)
- [Windows x86_64 AVX](https://github.com/cturan/Tony/releases/download/2.1/tony-2.1-windows-x86_64-avx.exe)
- [macOS Apple silicon](https://github.com/cturan/Tony/releases/download/2.1/tony-2.1-macos-arm64-neon)

Other builds are on the [releases page](https://github.com/cturan/Tony/releases).

## Build

Lua 5.4 or newer. Download [`netv5.tnns`](https://github.com/cturan/Tony/releases/download/2.1/netv5.tnns) from the releases page into this directory first (or omit `--gom netv5.tnns` and pass `EvalFile` at runtime).

```sh
lua t.lua tony.t --arch macos --cpu arm64 --instruction neon --gom netv5.tnns --pgo pgo.uci --output tony
lua t.lua tony.t --arch linux --cpu x86_64 --instruction avx2 --gom netv5.tnns --pgo pgo.uci --output tony
lua t.lua tony.t --arch windows --cpu x86_64 --instruction avx2 --gom netv5.tnns --pgo pgo.uci --output tony.exe
lua t.lua tony.t --arch android --cpu arm64 --instruction neon --gom netv5.tnns --output tony-android-arm64
```

For the Android Bionic build, `--instruction neon` selects the ARMv8-A baseline;
Tony's runtime feature detection can select its optional DotProd and i8mm kernels
on supporting devices. See [ANDROID-BIONIC.md](ANDROID-BIONIC.md) for the
Android workflow and ELF validation details. The Android cross-target command
intentionally omits `--pgo`, because the current PGO pass executes the generated
binary on the build host.

`--instruction` sets the instruction set. x86_64: `sse2`, `avx`, `avx2`, `avx512`, `avx512bw` (or `auto` for runtime dispatch). arm64: `neon`, `scalar`.

`--pgo pgo.uci` runs a short profiling pass to optimize branch layout and hot paths. It requires a macOS or Linux host (cross-compiling Windows with PGO works from Linux x86_64 or macOS with Rosetta 2). When building natively on Windows, omit `--pgo pgo.uci` or use the prebuilt binaries above.

All release binaries (macOS, Linux, Windows; `neon`, `sse2`, `avx`, `avx2`, `avx512`, `avx512bw`) go to `release/` (built with PGO):

```
./release.sh
```

## Run

`netv5.tnns` is embedded in the binaries. Another network file can be loaded with:

```text
setoption name EvalFile value netv5.tnns
```

Options: `Threads`, `Hash`, `MultiPV`, `Ponder`, `EvalFile`, `SyzygyPath`, `SyzygyProbeDepth`, `Book`, `OwnBook`, `BookDepth`, `UCI_Chess960`, `UCI_ShowWDL`.

## License

MIT, see [LICENSE](LICENSE).

## Credits & Acknowledgements

All code in this repository is written from scratch. The following works
informed the design:

- **Search, pruning, NNUE:** ideas from the chess programming literature and
  open-source engines, especially [Stockfish](https://github.com/official-stockfish/Stockfish),
  and [Triumviratus](https://github.com/Tors3/Triumviratus) for the material input experts.
- **Syzygy probing:** inspired by Ronald de Man's tablebase code. The Syzygy
  tablebases themselves are his work.
- **NNUE training data:** positions were sampled from three sources: the
  [Lichess open database](https://database.lichess.org/) (CC0), games
  published by the [Lc0](https://github.com/LeelaChessZero/lc0) project, and
  this engine's own self-play. All positions were relabeled with
  [TonyZero](https://huggingface.co/cturan/TonyZero), a 2B-parameter MCTS
  model. Trained with [bullet](https://github.com/jw1912/bullet).
- **T compiler SSA backend:** implements algorithms from
  - Braun et al. (2013), *Simple and Efficient Construction of Static Single Assignment Form*
  - Cooper, Harvey & Kennedy (2001), *A Simple, Fast Dominance Algorithm*
  - Wimmer & Franz (2010), *Linear Scan Register Allocation on SSA Form*
  - Granlund & Montgomery (1994), *Division by Invariant Integers using Multiplication*
