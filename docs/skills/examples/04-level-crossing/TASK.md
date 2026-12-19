# Task 4: a state machine with an invariant and a broken variant

**Task.** Model a level crossing (a train, a gate, a signal) as a state machine and check with
`std::mc` that the train is never in the crossing while the gate is up. Write a correct signal
that turns green only once the gate is down, and a hasty one that turns green as soon as the train
approaches; show that the checker proves the first (within the model) and finds the bug in the
second. Also check for deadlock and whether the train always gets in.

**File.** `crossing.ax`.

**Commands and expected output** (on a copy outside the repository):

```
$ scripts/ax check crossing.ax
ok
$ scripts/ax run crossing.ax          # axc interp-run: the same; exit status 1 (one violation)
HOLDS safe (6 states, depth 5, exhausted)
HOLDS deadlock (6 states, depth 5, exhausted)
HOLDS train_enters (6 states, depth 5, exhausted)
VIOLATED safe at depth 3 (8 states explored)
  0: X(0, 0, 0)
  1: X(1, 0, 0)
  2: X(1, 0, 1)
  3: X(2, 0, 0)
HOLDS deadlock (8 states, depth 5, exhausted)
```

Reading it: with the careful signal, all 6 reachable states are safe, none is a dead end, and
every run (no fairness assumed) reaches "train in the crossing". With the hasty signal the
shortest bad run is: the train approaches, the signal turns green with the gate still up, the
train enters. These are facts about this model (one train, one gate, these steps), not about any
real controller.

**What the pack was missing.** Nothing.
