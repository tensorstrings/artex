# Bootstrap seeds: `axc.ll.gz` and `rt.ll.gz`

The compiler is written in Artex, so the first build needs a compiler that already runs. These two files are that compiler,
as LLVM IR. They play the part of rustc's prebuilt beta.

- **`axc.ll.gz`**: the compiler (what `axc emit` prints for `selfhost/artex.ax`)
- **`rt.ll.gz`**: the runtime (what `axc emit-lib selfhost/rt.ax` prints)

`scripts/rebuild-native.sh` runs the seed once with LLVM's `lli`. No Rust, no C compiler and no linker takes part.

```
seed -> axc_seed -> gen1 -> gen2 -> gen3      gen2 and gen3 must be the same, byte for byte
```

`gen1` is the current source compiled by the seed. `gen2` is the current source compiled by `gen1`, so nothing of the seed
is left in it: any seed that can compile the source gives the same `gen2`.

## Leave them alone

An old seed is not a problem. Do not refresh it with every change: each copy adds 5 MB to the history for good, and two
branches that both change it conflict (ADR-0250).

Refresh it when the compiler's own source is about to use something that the seed cannot compile, for example new syntax or a
new builtin. Then:

1. Add the new thing to the compiler without using it there. `scripts/rebuild-native.sh` still works.
2. Run `scripts/rebuild-native.sh --refresh-seed`, then `scripts/rebuild-native.sh`. The new seed knows the new thing.
3. Now use it. If that is in the same pull request, repeat step 2 at the end.

`scripts/seed-check.sh`, in CI and in the full gate, accepts a changed seed only if it is exactly what the source of that
commit compiles itself to. Both files are always the Linux x86-64 variant, on both hosts: the seed only reads sources and
writes to standard output.

"axc_seed could not compile the source" means that the source has an error or that step 1 was left out.
