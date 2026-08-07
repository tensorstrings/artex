#!/usr/bin/env bash
# build-nvim.sh — compile the Artex tree-sitter parser for Neovim (artex-qe47).
# Produces editors/nvim/parser/artex.so (a local binary artifact, gitignored);
# editors/nvim/ftplugin/artex.lua picks it up via the runtimepath.
set -eu

GRAMMAR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="$GRAMMAR_DIR/../nvim/parser"

mkdir -p "$OUT_DIR"
cd "$GRAMMAR_DIR"   # the CLI resolves grammar.js from cwd
# src/ (generated C) is NOT vendored — the repo carries no C (ADR-0124 spirit);
# generate is idempotent and ~1s.
npx --yes tree-sitter-cli@latest generate
npx --yes tree-sitter-cli@latest build -o "$OUT_DIR/artex.so"
echo "built $OUT_DIR/artex.so"
