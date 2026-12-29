; highlights.scm — Neovim tree-sitter captures for Artex (artex-qe47).
; Grammar: editors/tree-sitter-artex. Later patterns override earlier ones,
; so generic rules come first and specific ones last.

; ── identifiers (generic; refined below) ────────────────────────────────────
(identifier) @variable

; capitalized identifiers are constructors/types (AX0017 reserves the case)
((identifier) @constructor
  (#match? @constructor "^[A-Z]"))

(type_identifier) @type
(constructor_identifier) @constructor

((type_identifier) @type.builtin
  (#any-of? @type.builtin "i64" "f64" "f32" "Str" "Dyn" "Bool" "Unit" "Never"))

; ── comments ────────────────────────────────────────────────────────────────
(line_comment) @comment
(block_comment) @comment
(doc_comment) @comment.documentation

; ── literals ────────────────────────────────────────────────────────────────
(integer) @number
(float) @number.float
(boolean) @boolean

(string) @string
(string_content) @string
(escape_sequence) @string.escape
(interpolation
  "${" @string.special
  "}" @string.special)

; ── keywords ────────────────────────────────────────────────────────────────
[
  "let"
  "var"
  "effect"
  "handler"
  "for"
  "macro"
  "notation"
  "structure"
  "instance"
  "law"
  "where"
  "performs"
  "with"
  "try"
  "handle"
  "gr"
  "lemma"
  "implement"
  "by"
  "when"
  "carry"
  "to"
  "using"
  "decreases"
  "within"
  "assert"
  "unfold"
  "defer"
] @keyword

"fn" @keyword.function
[
  "enum"
  "struct"
  "type"
] @keyword.type

[
  "if"
  "else"
  "match"
] @keyword.conditional

"while" @keyword.repeat
(break_expression) @keyword.repeat
(continue_expression) @keyword.repeat
"return" @keyword.return
(for_statement
  [
    "for"
    "in"
  ] @keyword.repeat)

(use_declaration "use" @keyword.import)
(use_path "as" @keyword.import)

[
  "defect"
  "strict"
  "extern"
  "release"
  (visibility)
  (grade)
  (borrow)
  (function_modifier)
] @keyword.modifier
(operation_grade "ghost" @keyword.modifier)

(cast_expression "as" @keyword.operator)
(carry_declaration "as" @keyword)

; ── functions ───────────────────────────────────────────────────────────────
(function_definition
  name: (identifier) @function)
(lemma_definition
  name: (identifier) @function)
(implement_declaration
  [specification: (identifier) function: (identifier) lemma: (identifier)] @function)
(carry_declaration
  [lemma: (identifier) function: (identifier) using: (identifier) name: (identifier)] @function)
(macro_definition
  name: (identifier) @function.macro)
(instance_operation
  name: (identifier) @function)
(operation_signature
  name: (identifier) @function)
(handler_arm
  name: (identifier) @function)

(call_expression
  function: (identifier) @function.call)
(call_expression
  function: (scoped_identifier
    name: (identifier) @function.call))
((call_expression
  function: (identifier) @constructor)
  (#match? @constructor "^[A-Z]"))

; the directed perform `recv.op(args)`
(method_call_expression
  method: (identifier) @function.method.call)

; `resume` / `raise` read as control keywords (the regex file's choice)
((call_expression
  function: (identifier) @keyword)
  (#any-of? @keyword "resume" "raise"))

; ── parameters, fields, modules ─────────────────────────────────────────────
(parameter
  name: (identifier) @variable.parameter)
(handler_arm
  (identifier) @variable.parameter)
(type_parameter
  name: (identifier) @type
  bound: (identifier)? @type)
(for_statement
  cursor: (identifier) @variable.parameter)
(try_expression
  binding: (identifier) @variable.parameter)
(with_expression
  binding: (identifier) @variable.parameter)

(field_expression
  field: (identifier) @variable.member)
; positional tuple access, `t.0`
(field_expression
  field: (integer) @variable.member)
(field_declaration
  name: (identifier) @variable.member)
(named_argument
  name: (identifier) @variable.member)
(field_pattern
  name: (identifier) @variable.member)

(use_path
  (identifier) @module)
(use_list
  (identifier) @variable)
(scoped_identifier
  path: (identifier) @module)

; `@ocap { .. }` / `@inbounds { .. }` — annotation macros
(at_expression
  "@" @attribute
  name: (identifier) @attribute)

; the wildcard pattern
((identifier) @variable.builtin
  (#eq? @variable.builtin "_"))
((identifier) @variable.builtin
  (#eq? @variable.builtin "result"))

; `performs !Alloc`
(alloc_free_assertion "Alloc" @type)

; ── operators & punctuation ─────────────────────────────────────────────────
[
  "+"
  "-"
  "*"
  "/"
  "%"
  "=="
  "!="
  "<"
  ">"
  "<="
  ">="
  "&"
  "^"
  "~"
  "<<"
  ">>"
  "&&"
  "||"
  "!"
  "->"
  "=>"
  "="
  ":="
  ".."
  "..="
  "|"
] @operator

[
  "("
  ")"
  "["
  "]"
  "{"
  "}"
] @punctuation.bracket

[
  ","
  ":"
  "::"
  "."
] @punctuation.delimiter

(module_identifier) @module
