; locals.scm — scopes and definitions for Artex (artex-qe47).

; ── scopes ──────────────────────────────────────────────────────────────────
[
  (function_definition)
  (lemma_definition)
  (lambda_expression)
  (block)
  (for_statement)
  (while_statement)
  (if_expression)
  (match_arm)
  (handler_arm)
  (try_expression)
  (instance_operation)
  (macro_definition)
] @local.scope

; ── definitions ─────────────────────────────────────────────────────────────
(function_definition
  name: (identifier) @local.definition.function)
(lemma_definition
  name: (identifier) @local.definition.function)
(macro_definition
  name: (identifier) @local.definition.macro)
(type_alias_declaration
  name: (type_identifier) @local.definition.type)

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

; names a pattern binds: a lowercase name binds, an uppercase one is a constructor
((tuple_pattern
  (identifier) @local.definition.var)
  (#match? @local.definition.var "^[a-z]"))
((paren_pattern
  (identifier) @local.definition.var)
  (#match? @local.definition.var "^[a-z]"))
((constructor_pattern
  (identifier) @local.definition.var)
  (#match? @local.definition.var "^[a-z]"))
((field_pattern
  pattern: (identifier) @local.definition.var)
  (#match? @local.definition.var "^[a-z]"))
((match_arm
  pattern: (identifier) @local.definition.var)
  (#match? @local.definition.var "^[a-z]"))

(use_path
  alias: (identifier) @local.definition.import)
(use_list
  (identifier) @local.definition.import)

; ── references ──────────────────────────────────────────────────────────────
(identifier) @local.reference
