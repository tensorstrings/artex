; indents.scm — minimal indentation hints for Artex (nvim-treesitter indent).

[
  (block)
  (arguments)
  (parameters)
  (array_expression)
  (tuple_expression)
  (tuple_type)
  (tuple_pattern)
  (match_expression)
  (enum_declaration)
  (struct_declaration)
  (effect_declaration)
  (handler_declaration)
  (structure_declaration)
  (instance_declaration)
] @indent.begin

[
  ")"
  "]"
  "}"
] @indent.branch

[
  (line_comment)
  (block_comment)
  (doc_comment)
  (string)
] @indent.auto
