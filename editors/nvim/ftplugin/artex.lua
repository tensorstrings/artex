-- ftplugin/artex.lua — start tree-sitter highlighting when the artex parser
-- is available (build it with editors/tree-sitter-artex/build-nvim.sh, which
-- drops editors/nvim/parser/artex.so onto this runtimepath). When the parser
-- is missing, the pcall fails silently and the classic regex syntax file
-- (syntax/artex.vim) stays in charge; when tree-sitter starts, it supersedes
-- the regex highlighting automatically.
pcall(vim.treesitter.start)
