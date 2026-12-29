# Artex in Neovim — diagnostics via `axc lsp`

The compiler binary is the language server (ADR-0123): `axc lsp` speaks LSP over stdio
and publishes parse/type/grade diagnostics (`error[AXnnnn]`) for the buffer you are
editing — unsaved changes included. v1 is diagnostics-only; hover/go-to-def are
artex-0tb.6.

**Always launch through `scripts/ax lsp`** — the wrapper provides `AX_STD_DIR` (std
imports silently vanish without it), an unlimited stack, and GC arming for the server
process. Spawning the bare binary yields false diagnostics (see artex-ski9).

## Setup (Neovim 0.11+)

Adjust `/path/to/artex` to wherever you cloned the repo:

```lua
-- colors: run editors/tree-sitter-artex/build-nvim.sh once for tree-sitter
-- highlighting (it compiles editors/nvim/parser/artex.so, which the ftplugin
-- auto-starts); the regex syntax file in editors/nvim/ is the no-build fallback
vim.opt.runtimepath:append('/path/to/artex/editors/nvim')

vim.filetype.add { extension = { ax = 'artex' } }

vim.lsp.config['artex'] = {
  cmd = { '/path/to/artex/scripts/ax', 'lsp' },
  filetypes = { 'artex' },
  root_markers = { 'artex.pkg', '.git' },
}
vim.lsp.enable('artex')
```

On 0.10, use the equivalent `vim.lsp.start{ name = 'artex', cmd = {...} }` inside a
`FileType artex` autocmd.

## What to expect

- A squiggle lands ~300–600ms after you stop typing (300ms debounce + the child
  check); opening and saving a file check immediately.
- **One diagnostic at a time**: the front end stops at the first error, same as the
  CLI. Fix it and the next one (if any) appears.
- An error in an imported module is published on *that* file (it need not be open) and
  is cleared when the error moves or you close the importing buffer.
- Diagnostics carry the stable code (`AX0004`, …) and the CLI's `help:` text.
- When the front end accepts the buffer, the findings of [`ax lint`](../reference/tooling.md#the-linter) in it
  appear, all of them, with the rule as their code.

## Troubleshooting

- `:checkhealth vim.lsp` / `:lua vim.print(vim.lsp.get_clients())` — is the client
  attached?
- The server logs skipped/corrupt messages to stderr: start Neovim from a terminal and
  check its output, or wrap `cmd` in a shell that tees fd 2 to a file.
- No diagnostics on a file with std imports → you bypassed `scripts/ax` (see above).
