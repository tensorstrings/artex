# ADR-0222: No clang on Apple Silicon

Status: accepted; not yet run on a Mac. Issue artex-afz0.5. Follows ADR-0212 and ADR-0219. ADR-0224 replaced `opt` and
`llc` by our own backend as the default; the linker described here is in use.

## Decision

On Apple Silicon LLVM's `opt` and `llc` compile a program and `macho.ax`, our own linker, writes the file. No C
compiler, no system linker, no `codesign` and no SDK. `--backend=llvm` is the default there; `--backend=own` is refused
until own.ax has an arm64 encoder, and then becomes the default as on Linux.

`macho.ax` reads the objects `llc` writes (arm64 Mach-O) into the tables of `link.ax` and writes one of two files:

- a program: `axc build`, and the compiler itself (`axc mac-exe out in.o ..`);
- a library for `dlopen`: the JIT (`axc mac-lib out in.o ..`). Its names `ax_..` come from the program that loads it.

The rebuild has LLVM compile the seed. Then `lli` runs the seed once, and the seed links itself.

## Choices

- **Rebase and bind opcodes, not chained fixups.** Every dyld for these machines reads both. The opcodes are simpler.
- **One word per imported address**, bound at the start. No lazy binding.
- **All global names are exported**, as clang's `-export_dynamic` did, since loaded code calls the runtime.
- **The signature** is the ad-hoc one Apple's own linker writes. The system refuses an unsigned program. Its SHA-256 is
  `CC_SHA256` of libSystem, because Artex has no bit operations. On another system OpenSSL's is used.
- **Refused by name**: thread-local data that is not zero, constructors, common and absolute symbols, and an `ax_` name
  that nothing defines.
- **Nothing is dropped** from the objects, as before on this system.

## Consequences

- A Mac needs LLVM 17 or newer (`brew install llvm`) instead of the Xcode Command Line Tools, also for the JIT.
- The restricted launcher's build sandbox may read Homebrew's packages (`/opt/homebrew/Cellar`, `/opt/homebrew/opt`)
  and run the programs in LLVM's directory. It no longer reads the Xcode toolchain and the SDK.
- A Linux machine can build a Mac program: `AX_HOST=darwin-arm64 axc build x.ax`, with LLVM and OpenSSL.

## Evidence

The checks ran on Linux: programs built for the Mac, run on an emulated CPU (Unicorn) by a loader that applies
the rebase and bind opcodes and checks every page hash. System functions were stand-ins. Of 134 native programs (examples,
demos, documentation snippets) 129 gave the output and exit status of the Linux build; the other 5 need sockets or
the clock, which the stand-ins do not have. The whole compiler, linked this way, emitted a test program byte for byte as
on Linux. dyld, the kernel's signature check, `lli` running the seed there, the JIT libraries and the sandbox launcher are not
covered by this; the macOS CI job is their test.
