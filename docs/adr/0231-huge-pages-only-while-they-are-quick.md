# ADR-0231: Huge pages only while they are quick

- Status: Accepted
- Date: 2026-12-27
- Tags: runtime, memory, performance. Amends ADR-0218 (decision 2)

## Context

Since ADR-0218 a program without the collector takes its cells from windows of 32 MB and asks for huge pages (2 MB) in
them. With such pages at hand that is a large gain. When memory is fragmented, the kernel searches and moves
memory at every first touch before it gives up. `bench/binary_trees` (300 MB of cells) then took 2 to 7 s, nearly all in the
kernel, against 0.4 s before ADR-0218. A machine that has been up for days under load is in that state.

## Decision

1. A 32 MB window is used in steps of 2 MB. Each step asks for its huge page, touches it and takes the time.
2. After two steps that took over 1 ms the program asks for no more. It goes on with pages of 4 KB.

## Evidence

`binary_trees 15`, all versions side by side on a loaded machine with fragmented memory:

| version | time |
|---|---|
| before ADR-0218 | 0.29 to 0.54 s |
| ADR-0218 | 2.2 to 3.9 s |
| now | 0.14 to 0.42 s |

With free huge pages ADR-0218 took 0.08 to 0.22 s, so they are worth asking for.

## Alternatives

- **Never ask.** Gives up the gain on a quiet machine.
- **Read `/proc/buddyinfo` first.** It costs a file read in every program, and the state changes while a program runs.
- **Leave it to the system's `defrag` setting.** `madvise`, a common default, is the one that stalls.
