; locals.scm — scopes and definitions for Artex (artex-qe47).

; ── scopes ──────────────────────────────────────────────────────────────────
[
  (function_definition)
  (lambda_expression)
  (block)
  (for_statement)
  (while_statement)
  (match_arm)
  (handler_arm)
  (try_expression)
  (instance_operation)
  (macro_definition)
] @local.scope

; ── definitions ─────────────────────────────────────────────────────────────
(function_definition
  name: (identifier) @local.definition.function)
(macro_definition
  name: (identifier) @local.definition.macro)

(parameter
  name: (identifier) @local.definition.parameter)
(handler_arm
  (identifier) @local.definition.parameter)

(let_statement
  name: (identifier) @local.definition.var)
(var_statement
  name: (identifier) @local.definition.var)
(for_statement
  cursor: (identifier) @local.definition.var)
(with_expression
  binding: (identifier) @local.definition.var)
(try_expression
  binding: (identifier) @local.definition.var)

(use_path
  alias: (identifier) @local.definition.import)
(use_list
  (identifier) @local.definition.import)

; ── references ──────────────────────────────────────────────────────────────
(identifier) @local.reference
