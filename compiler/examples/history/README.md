# Host-dialect examples (historical)

These examples are written in the RETIRED Rust-host surface dialect (the pre-ilt3 forms:
`<Cost>` row sugar on typed-region fns, `cpu_table[k]` effect tables — ADR-0007/0008 worked
examples). The native `axc` front end is the language now (ADR-0098), and its dialect
diverged deliberately; these files are kept as design history, not as shipped examples.
The shipped examples in `..` are gated natively by `scripts/ax-test.sh`'s examples sweep.
