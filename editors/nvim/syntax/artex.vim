" Vim syntax file for Artex (.ax) — classic regex highlighting.
" Source of truth for the token surface: compiler/selfhost/lexer.ax (generic
" lexer; keywords are parser-level) + docs/tour + compiler/examples.
" The tree-sitter grammar (editors/tree-sitter-artex, artex-qe47) supersedes
" this when its parser is built; this file is the no-build fallback.

if exists('b:current_syntax')
  finish
endif

" ── definitions ─────────────────────────────────────────────────────────────
syn keyword axDefine   fn use enum struct effect handler macro spec iops
syn keyword axVis      pub
" fn name / handler name — color the defined identifier
syn match   axFunction /\%(\<fn\s\+\)\@<=[a-z_][A-Za-z0-9_]*/
syn match   axFunction /\%(\<handler\s\+\)\@<=[A-Za-z_][A-Za-z0-9_]*/

" ── control & effects ───────────────────────────────────────────────────────
syn keyword axKeyword  let match with try handle resume perform raise as in for
syn keyword axCond     if else
syn keyword axRepeat   while break continue return

" ── grades & refinements (opt-in verification surface) ──────────────────────
syn keyword axGrade    lin aff ghost defect
syn keyword axWhere    where

" ── types & constructors ────────────────────────────────────────────────────
syn keyword axType     i64 f64 Str Dyn Bool Unit
" Capitalized identifiers are constructors/types (AX0017 reserves the case)
syn match   axCtor     /\<[A-Z][A-Za-z0-9_]*\>/

" ── literals ────────────────────────────────────────────────────────────────
syn keyword axBoolean  true false
syn match   axNumber   /\<\d\+\%(\.\d\+\)\?\>/

" ── strings: escapes + ${} interpolation ────────────────────────────────────
" Cooked escapes are \" \\ \n \t \$ (lexer.ax); others stay verbatim but we
" color any backslash pair as an escape for readability.
syn region  axString   start=/"/ skip=/\\\\\|\\"/ end=/"/ contains=axEscape,axInterp
syn match   axEscape   /\\./ contained
syn region  axInterp   matchgroup=axInterpDelim start=/\${/ end=/}/ contained contains=axInterpBrace
syn region  axInterpBrace start=/{/ end=/}/ contained transparent contains=axInterpBrace

" ── comments ────────────────────────────────────────────────────────────────
syn keyword axTodo     TODO FIXME XXX NOTE contained
syn match   axComment  "//.*$" contains=axTodo,@Spell

" ── operators & punctuation worth surfacing ─────────────────────────────────
syn match   axOperator /->\|=>\||>\|::\|\.\./

" ── highlight links ─────────────────────────────────────────────────────────
hi def link axDefine       Keyword
hi def link axVis          StorageClass
hi def link axFunction     Function
hi def link axKeyword      Statement
hi def link axCond         Conditional
hi def link axRepeat       Repeat
hi def link axGrade        StorageClass
hi def link axWhere        Keyword
hi def link axType         Type
hi def link axCtor         Structure
hi def link axBoolean      Boolean
hi def link axNumber       Number
hi def link axString       String
hi def link axEscape       SpecialChar
hi def link axInterpDelim  Special
hi def link axComment      Comment
hi def link axTodo         Todo
hi def link axOperator     Operator

let b:current_syntax = 'artex'
