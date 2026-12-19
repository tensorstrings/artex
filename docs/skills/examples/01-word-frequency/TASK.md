# Task 1: word frequencies

**Task.** Write a word-frequency counter. Words are separated by whitespace, compared in lower
case, with leading and trailing punctuation removed. Print the number of distinct words and the
three most frequent words with their counts, most frequent first, ties alphabetical. Read a file
named on the command line, or a built-in sample when none is given. Use typed collections and a
library module separate from `main`, and write tests.

**Files.** `wordfreq.ax` (the library: `words`, `count_words`, `top`), `main.ax`,
`wordfreq_tests.ax`, `colors.txt` (a sample input), `artex.pkg` (marks the unit root).

**Commands and expected output** (run on a copy outside the repository):

```
$ scripts/ax check wordfreq.ax        # also main.ax, wordfreq_tests.ax
ok
$ scripts/ax fmt --check wordfreq.ax main.ax wordfreq_tests.ax
(no output, exit 0)
$ scripts/ax run main.ax
10 distinct words
the 4
dog 2
fox 2
$ axc interp-run main.ax              # AX_STD_DIR=lib/std; same four lines
$ scripts/ax build main.ax && ./main colors.txt
3 distinct words
red 3
blue 2
green 1
$ axc interp-run main.ax colors.txt   # same three-word output
$ scripts/ax test wordfreq_tests.ax   # and axc interp-test: identical
  PASS test_counts
  PASS test_empty
  PASS test_ties_alphabetical
  PASS test_top_order
  PASS test_words
  5 passed, 0 failed
```

All exit 0. `ax test` runs the tests in alphabetical order.

**What the pack was missing.**

1. `scripts/ax run main.ax colors.txt` ignored the argument and printed the sample's counts: `ax
   run` does not pass program arguments (measured: `argv(1)` is `""`), while the built binary and
   `axc interp-run` do. The toolchain skill now says so.
2. Sorting needed `a.word < b.word`; the language skill did not say that `<` orders strings (byte
   by byte). It does now.
