# ADR-0224: Our own backend on Apple Silicon

Status: accepted; runs on Apple Silicon in CI. Issue artex-afz0.5. Follows ADR-0212, ADR-0219 and ADR-0222.

## Decision

On Apple Silicon our own backend compiles programs, the JIT's libraries and the compiler itself, as on x86-64 Linux, and
is the default. `--backend=llvm` still uses LLVM's `opt` and `llc` there. LLVM is needed only for that, and for `lli`,
which starts the checked-in seed once.

- `own.ax` reads the IR, lowers it and gives values their places for both processors. The target is one number in its
  context (`w_arm`): it chooses the registers and the argument rules.
- `owa.ax` is its last stage for arm64 and writes a Mach-O object. The stage is a parameter of `ow_compile_by`.
- `a64.ax` encodes the instructions.
- `macho.ax` (ADR-0222) links and signs, and takes objects of either backend.

## Choices

- **Registers.** x0 to x13 and x19 to x28 hold values: 24, where x86-64 has 12. x14 to x17 are scratch. As on
  x86-64, a value that lives across a call is in a register the call keeps or in a stack slot, so the collector sees it.
- **Variable arguments go on the stack**, all of them, as Apple's rules say. The number of fixed ones is read from the
  type in the call.
- **No thread-local storage.** An access is a call through a descriptor on a Mac. Artex starts no threads, and every
  such variable is private to its module, so our modules use plain globals and can still be linked with LLVM's.
- **Constants** in `and`, `or` and `xor` are encoded when they are one run of ones. Repeated patterns go through a register.
- **A branch reaches 1 MB.** A function that needs more is refused by name. The largest programs here do not come near it.
- **An object file is written and read back** instead of linking in memory. The whole compiler takes 1 s.

## Consequences

- A Mac needs LLVM for its first build only. The restricted launcher's sandbox no longer reads or runs any toolchain.
- A Linux machine builds a Mac program without LLVM: `AX_HOST=darwin-arm64 axc build x.ax`. The signature needs SHA-256,
  which comes from OpenSSL there.

## Evidence

All on x86-64 Linux; Mac programs ran on an emulated CPU (Unicorn) with stand-ins for system functions.

- `scripts/ax-own-test.py --part forms`: 41,384 instructions encoded as LLVM's assembler encodes them.
- Random IR (arithmetic, floating point, memory, calls with up to 13 arguments, large frames): 9,000 programs gave the same
  results as our x86-64 code. Wrong instructions planted by hand were noticed.
- 135 native programs (examples, demos, documentation snippets): 130 gave the output and exit status of the Linux build; the
  other 5 need sockets or the clock, which have no stand-in.
- The x86-64 output of own.ax for the compiler is byte for byte what it was.
- The bootstrap, all of it on the emulated CPU: the seed under `lli` wrote a Mac compiler, that compiler wrote the IR the
  Linux compiler writes for a Mac, and the program made from it wrote itself again with the collector on, byte for byte.

The macOS CI job then ran all of it on a real Mac: the bootstrap with its fixpoint, the smoke tests, the packaged toolchain and
the compiler's tests. It found four faults that emulation could not show:

- `lli` has no thread-local variables on a Mac: it runs a copy of the seed with plain ones.
- `lli` does not make loops of self-calls, and a Mac allows 64 MB of stack: `opt` makes the loops first.
- The header of a library counted one load command too many, so it was not a valid file.
- A library looked for one of the program's names in libSystem.

`ax-own-test.py --part forms` now also has LLVM read a program and a library that we write for a Mac.
