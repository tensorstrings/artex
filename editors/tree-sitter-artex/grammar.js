// tree-sitter-artex — a Tree-sitter grammar for the Artex language (.ax).
//
// Ground truth: compiler/selfhost/parse.ax (recursive descent) and
// compiler/selfhost/lexer.ax (token surface). The executable spec is the repo
// corpus — every tracked .ax file must parse without ERROR/MISSING nodes
// (see corpus-check.sh). Where parse.ax is loose (it skips signature tails up
// to the body brace), this grammar names the shapes the corpus actually uses:
// `-> T`, `where PRED`, `performs op (where P), ..`, `defect (<=) k`, `<Row>`.
//
// Precedence ladder mined from parse.ax (low → high):
//   pipe `->`  <  `||`  <  `&&`  <  comparisons  <  `+ -`  <  `* / %`
//   <  `!` / `@ann`  <  `as` cast  <  unary `-`  <  postfix `.f` `.op()` `[i]`  <  call
//   (`-x as T` is `(-x) as T`, `!x as T` is `!(x as T)`: ADR-0184)
//
// Deliberate coarseness (documented in README.md):
//   * Blocks list statements; the trailing expression is not distinguished
//     from expression statements (Artex has no separators — same shape).
//   * The pipe RHS is any expression (parse.ax restricts it to a call/name).
//   * `for x in lo..hi` keeps the bounds as two children of for_statement
//     rather than a range node (ranges are loop-header-only syntax, ADR-0116).

const PREC = {
  pipe: 1,
  or: 2,
  and: 3,
  cmp: 4,
  bitor: 5,
  bitxor: 6,
  bitand: 7,
  shift: 8,
  add: 9,
  mul: 10,
  unary: 11,
  cast: 12,
  neg: 13,
  postfix: 14,
  call: 15,
};

module.exports = grammar({
  name: 'artex',

  word: $ => $.identifier,

  extras: $ => [
    /\s/,
    $.line_comment,
    $.block_comment,
    $.doc_comment,
  ],

  // src/scanner.c; the order is its enum TokenType.
  externals: $ => [
    $._continuing_paren,
    $._continuing_bracket,
    '(',
    ')',
    '[',
    'return',
    $._arm_minus,
  ],

  conflicts: $ => [
    [$._assert_arguments, $.paren_expression],
    [$._assert_arguments, $.tuple_expression],
  ],

  rules: {
    // ─── module surface: declarations only (parse_defs) ────────────────────
    source_file: $ => repeat($._declaration),

    _declaration: $ => choice(
      $.use_declaration,
      $.function_definition,
      $.lemma_definition,
      $.implement_declaration,
      $.carry_declaration,
      $.type_alias_declaration,
      $.constant_declaration,
      $.enum_declaration,
      $.struct_declaration,
      $.effect_declaration,
      $.handler_declaration,
      $.macro_definition,
      $.structure_declaration,
      $.instance_declaration,
      $.notation_declaration,
    ),

    visibility: $ => 'pub',

    // `use m` / `use a::b` / `use a::b::{x, y}` / `use a as f` (skip_use)
    use_declaration: $ => seq(optional($.visibility), 'use', field('path', $.use_path)),
    use_path: $ => seq(
      $.identifier,
      repeat(seq('::', choice($.identifier, $.use_list))),
      optional(seq('as', field('alias', $.identifier))),
    ),
    use_list: $ => seq('{', commaSep($.identifier), '}'),

    // fn NAME [T: Bound, ..] ( params ) -> T <Row> where P performs .. defect .. { body }
    // `pure fn` / `spec fn` (ADR-0161): the prefix words are keywords only here.
    function_definition: $ => seq(
      optional($.visibility),
      optional(field('modifier', $.function_modifier)),
      'fn',
      field('name', $.identifier),
      optional(field('type_parameters', $.type_parameters)),
      field('parameters', $.parameters),
      optional(seq('->', optional($._type_prefix), field('return_type', $._type))),
      repeat($._signature_clause),
      field('body', $.block),
    ),
    function_modifier: $ => choice('pure', 'spec'),

    // `lemma NAME(params) where POST decreases E { steps }` (parse_lemma, ADR-0161).
    // No generic header and no return type; an empty body is legal.
    lemma_definition: $ => seq(
      optional($.visibility),
      'lemma',
      field('name', $.identifier),
      field('parameters', $.parameters),
      repeat($._signature_clause),
      field('body', $.block),
    ),

    // `implement SPEC by FN [when COND] using LEMMA` (parse_implement, ADR-0195)
    implement_declaration: $ => seq(
      'implement',
      field('specification', $.identifier),
      'by',
      field('function', $.identifier),
      optional(seq('when', field('condition', $._expression))),
      'using',
      field('lemma', $.identifier),
    ),

    // `carry LEMMA to FN using LEMMA as NAME` (ADR-0195)
    carry_declaration: $ => seq(
      'carry',
      field('lemma', $.identifier),
      'to',
      field('function', $.identifier),
      'using',
      field('using', $.identifier),
      'as',
      field('name', $.identifier),
    ),

    // `type Name = T` (parse_alias_def, ADR-0149)
    type_alias_declaration: $ => seq(
      optional($.visibility),
      'type',
      field('name', alias($.identifier, $.type_identifier)),
      '=',
      field('type', $._type),
    ),

    // `let LIMIT = 10`, `pub let LIMIT: i64 = 10` (consts.ax, ADR-0226)
    constant_declaration: $ => seq(
      optional($.visibility),
      'let',
      field('name', alias($.identifier, $.constant)),
      optional(seq(':', field('type', $._type))),
      '=',
      field('value', $._expression),
    ),

    _signature_clause: $ => choice(
      $.effect_row,
      $.where_clause,
      $.performs_clause,
      $.defect_clause,
      $.decreases_clause,
    ),

    where_clause: $ => seq('where', field('predicate', $._expression)),

    // `performs op (where P), op` — an empty list declares a pure fn;
    // `performs <= op, ..` is a fn-typed param's strict row (ADR-0093).
    // `performs (Net, E)` in a parameter's type, where a comma would end the parameter (ADR-0266).
    performs_clause: $ => prec.right(seq(
      'performs',
      optional('<='),
      optional(choice(
        commaSep1(choice(
          prec.right(seq(optional($._qualifier), $.identifier, optional($._effect_types), optional($.where_clause))),
          $.alloc_free_assertion,
        )),
        seq('(', commaSep1(seq(optional($._qualifier), $.identifier, optional($._effect_types))), ')'),
      )),
    )),
    // `State[Str]` in a row and after a handler's `for` (ADR-0298)
    _effect_types: $ => seq('[', commaSep1($._type), ']'),
    // `performs !Alloc` - the body allocates nothing (collect_row, ADR-0153)
    alloc_free_assertion: $ => seq('!', 'Alloc'),

    defect_clause: $ => seq('defect', optional('<='), field('value', $.integer)),

    // `decreases E` - the termination measure (ADR-0161)
    decreases_clause: $ => seq('decreases', field('measure', $._expression)),

    // `-> T <Cost, CastFail>` (history/kernel-era effect row annotation)
    effect_row: $ => seq('<', commaSep1($._type), '>'),

    type_parameters: $ => seq('[', commaSep($.type_parameter), ']'),
    type_parameter: $ => seq(
      field('name', $.identifier),
      optional(seq(':', $._bounds)),
    ),
    // `T: Ord + Show` (ADR-0245)
    _bounds: $ => seq(field('bound', $.identifier), repeat(seq('+', field('bound', $.identifier)))),

    parameters: $ => seq('(', commaSep($.parameter), ')'),
    parameter: $ => seq(
      field('name', $.identifier),
      optional(seq(':', optional($._type_prefix), field('type', $._type))),
      optional($.where_clause),
      // `y: i64 = 2` - a default value (ADR-0196)
      optional(seq('=', field('default', $._expression))),
    ),
    // What may stand between a `:` or `->` and the type. The parser skips a signature type
    // loosely (skip_type / skip_to_brace), so a prefix it does not know, or a grade on a
    // return or field type, still parses; the checker refuses it by name (AX0005).
    _type_prefix: $ => choice(
      $.grade,
      $.borrow,
      alias($.identifier, $.unknown_type_prefix),
    ),
    // `xs: ref List[T]` / `xs: mut List[T]` - a borrowed parameter (parse_def_body)
    borrow: $ => choice('ref', 'mut'),
    // lin/aff/ghost, plus the counted intervals gr[n] / gr[a..b] / gr[*] (ADR-0127 L2 —
    // keywords are normalization points of the one interval form).
    grade: $ => choice('lin', 'aff', 'ghost', $.grade_interval),
    grade_interval: $ => seq(
      'gr', '[',
      choice('*', $.integer, seq($.integer, '..', $.integer)),
      ']',
    ),

    // ─── types (skip_type territory: shapes the corpus writes) ─────────────
    _type: $ => choice(
      $.function_type,
      $.tuple_type,
      $.generic_type,
      seq(optional($._qualifier), alias($.identifier, $.type_identifier)),
    ),
    // `a::b::` before a name of another module (ADR-0249)
    _qualifier: $ => repeat1(seq(alias($.identifier, $.module_identifier), '::')),
    generic_type: $ => prec(1, seq(
      optional($._qualifier),
      field('name', alias($.identifier, $.type_identifier)),
      continuingBracket($),
      commaSep1($.generic_argument),
      ']',
    )),
    // a generic argument is a type or a type-level DIM TERM (ADR-0129): a linear
    // `+`/`-`/`*` combination over nat params and integers (`N - 1`, `2 * N + 1`).
    // The arithmetic tail is flat (no precedence — the compiler normalizes), which
    // keeps a lone `N`/`4` parsing exactly as before.
    generic_argument: $ => seq(
      choice($._type, $.integer),
      repeat(seq(
        choice('+', '-', '*'),
        choice($.integer, alias($.identifier, $.type_identifier)),
      )),
    ),
    // `(Dyn, Dyn) -> Dyn performs E` — a function-typed param, with an
    // optional row variable / strict row (rh1a, ADR-0093).
    function_type: $ => prec.right(1, seq(
      '(', commaSep($._type), ')',
      '->', $._type,
      optional($.performs_clause),
    )),

    // `(i64, Str)` - with no `->` after the `)` it is a tuple, not a function (paren_is_fn)
    tuple_type: $ => seq('(', commaSep($._type), ')'),

    // ─── data declarations ─────────────────────────────────────────────────
    // `enum List[T] { Nil, Cons(T, List[T]) }` — polymorphic data (ADR-0130 era);
    // variants may name their payload fields: `W2(a: i64, b: i64)` (widector).
    enum_declaration: $ => seq(
      optional($.visibility),
      'enum',
      field('name', alias($.identifier, $.type_identifier)),
      optional(field('type_parameters', $.type_parameters)),
      '{', commaSep($.enum_variant), '}',
    ),
    enum_variant: $ => seq(
      field('name', alias($.identifier, $.constructor_identifier)),
      optional(seq('(', commaSep1(choice($.field_declaration, $._type)), ')')),
    ),

    // `struct Pair[T] { a: T, b: T }` — generic params ride the same
    // type_parameters as fn (ADR-0130 era polymorphic data).
    // `extern struct V { x: f32 }` - a layout of raw memory (ADR-0241)
    struct_declaration: $ => seq(
      optional($.visibility),
      optional('extern'),
      'struct',
      field('name', alias($.identifier, $.type_identifier)),
      optional(field('type_parameters', $.type_parameters)),
      optional(seq('release', field('release', $.identifier))),
      '{', commaSep($.field_declaration), '}',
    ),
    field_declaration: $ => seq(
      field('name', $.identifier),
      ':',
      optional($._type_prefix),
      field('type', $._type),
    ),

    // ─── effects & handlers ────────────────────────────────────────────────
    // `strict effect E { .. }` (ADR-0126): the bare-op default flips to gr[1] inside.
    effect_declaration: $ => seq(
      optional($.visibility),
      optional('strict'),
      'effect',
      field('name', alias($.identifier, $.type_identifier)),
      optional(field('type_parameters', $.type_parameters)),
      '{', repeat(seq($.operation_signature, optional(','))), '}',
    ),
    // `ask() -> i64` / `ghost fail(e: T)` / `gr[*] sample(d: Dist) -> f64` /
    // `gr[2] flip2() -> i64` / `gr[1..3] pick() -> i64` (the full ADR-0008 set, ADR-0126 S1)
    operation_signature: $ => seq(
      optional($.operation_grade),
      field('name', $.identifier),
      field('parameters', $.parameters),
      optional(seq('->', field('return_type', $._type))),
    ),
    operation_grade: $ => choice(
      'ghost', 'aff', 'lin',
      $.grade_interval,
    ),

    // `handler H for E { .. }` / `handler H(a: T) for E { .. }` (ADR-0216) / `handler H: E { .. }` — parse.ax skips the head
    // to the brace, so both spellings are surface (the `:` form is ADR-0134-era).
    handler_declaration: $ => seq(
      optional($.visibility),
      'handler',
      field('name', alias($.identifier, $.type_identifier)),
      optional(field('parameters', $.parameters)),
      choice('for', ':'),
      optional($._qualifier), field('effect', alias($.identifier, $.type_identifier)),
      optional($._effect_types),
      '{', repeat(seq($.handler_arm, optional(','))), '}',
    ),
    handler_arm: $ => seq(
      field('name', $.identifier),
      '(', commaSep($.identifier), ')',
      '=>',
      field('body', $._expression),
    ),

    // ─── metaprogramming surface ───────────────────────────────────────────
    macro_definition: $ => seq(
      optional($.visibility),
      'macro',
      field('name', $.identifier),
      '(', commaSep($.identifier), ')',
      '=',
      field('template', $._expression),
    ),

    notation_declaration: $ => seq(
      'notation',
      field('operator', $.identifier),
      '=',
      field('function', $.identifier),
    ),

    // `structure Monoid { law assoc: .. op sigs .. }` (ADR-0072)
    structure_declaration: $ => seq(
      optional($.visibility),
      'structure',
      field('name', alias($.identifier, $.type_identifier)),
      optional(seq(':', $._bounds)),     // the structures it requires (ADR-0245)
      '{', repeat(choice($.law_declaration, $.operation_default, seq($.operation_signature, optional(',')))), '}',
    ),
    // `le(a: T, b: T) -> Bool = !b.lt(a)`
    operation_default: $ => prec(1, seq($.operation_signature, '=', field('body', $._expression))),
    law_declaration: $ => seq(
      'law',
      field('name', $.identifier),
      ':',
      field('equation', $._expression),
    ),

    // `instance Monoid[i64] { combine(a, b) = a + b }`
    instance_declaration: $ => seq(
      optional($.visibility),
      'instance',
      optional($.type_parameters),       // `instance[T: Ord] Ord[List[T]]`
      field('name', alias($.identifier, $.type_identifier)),
      '[', field('carrier', $._type), ']',
      '{',
      repeat(choice(
        $.law_defect_clause,
        seq($.instance_operation, optional(',')),
      )),
      '}',
    ),
    // `law assoc defect <= 0.001 within 100.0` - a per-law error bound (ldc_at, ADR-0131)
    law_defect_clause: $ => seq(
      'law',
      field('name', $.identifier),
      'defect', '<=',
      field('bound', $.float),
      'within',
      field('within', $.float),
    ),
    instance_operation: $ => seq(
      field('name', $.identifier),
      '(', commaSep($.identifier), ')',
      '=',
      field('body', $._expression),
    ),

    // ─── blocks & statements (parse_stmts) ─────────────────────────────────
    // Blocks are expressions; the trailing expression is the value. There are
    // no separators, so statements and the tail share one repeat.
    block: $ => seq('{', repeat($._statement), '}'),

    _statement: $ => choice(
      $.let_statement,
      $.var_statement,
      $.rebind_statement,
      $.write_statement,
      $.while_statement,
      $.for_statement,
      $.assert_statement,
      alias($._assert_call, $.call_expression),
      $.unfold_statement,
      $.defer_statement,
      $._expression,
    ),

    let_statement: $ => seq(
      'let',
      choice(
        seq('aff', field('name', $.identifier)),
        seq(
          field('name', choice($.identifier, alias('aff', $.identifier))),
          optional(seq(':', field('type', $._type))),
        ),
        // `let (a, b) = e` - tuple destructuring (ADR-0149)
        field('pattern', choice($.tuple_pattern, $.paren_pattern)),
        // `let P(x, ..) = e` - struct destructuring (ADR-0217)
        field('pattern', $.constructor_pattern),
      ),
      '=',
      field('value', $._expression),
    ),

    // `var x := e` / `var x: T := e` — a rebindable local (ADR-0116, ADR-0170)
    var_statement: $ => seq(
      'var',
      field('name', $.identifier),
      optional(seq(':', field('type', $._type))),
      ':=',
      field('value', $._expression),
    ),

    // `x := e` — rebind an in-scope `var`
    rebind_statement: $ => seq(
      field('name', $._name),
      ':=',
      field('value', $._expression),
    ),

    // `p.x := e`, `p[i] := e` - a write to typed raw memory (ADR-0241)
    write_statement: $ => seq(
      field('place', choice($.index_expression, $.field_expression)),
      ':=',
      field('value', $._expression),
    ),

    while_statement: $ => seq(
      'while',
      field('condition', choice($._expression, $.let_condition)),
      optional(seq('where', field('invariant', $._expression))),
      field('body', $.block),
    ),

    // `for x in a..b` / `for x in a..=b` / `for x in xs` — ranges are
    // loop-header-only syntax (ADR-0116), so the bounds live right here.
    for_statement: $ => seq(
      $._for_header,
      optional(seq('where', field('invariant', $._expression))),     // ADR-0230
      field('body', $.block),
    ),
    // the element can have a tuple's or a struct's pattern (ADR-0228)
    _for_header: $ => seq(
      'for',
      choice(
        field('cursor', $.identifier),
        field('pattern', choice($.tuple_pattern, $.paren_pattern, $.constructor_pattern)),
      ),
      'in',
      field('iterable', $._expression),
      optional(seq(choice('..', '..='), field('high', $._expression))),
    ),

    // `PAT = e` after `if let` / `while let` (parse_if_let, parse_while_let; ADR-0149)
    let_condition: $ => seq(
      'let',
      field('pattern', $._pattern),
      '=',
      field('value', $._expression),
    ),

    // `assert P` - a static proof step (ADR-0161). `assert(cond, msg)` is the run-time builtin,
    // an ordinary call. When P opens with `(`, the parser takes the static reading only if a
    // binary operator follows the matching `)` (as_paren_pred). Keeping the call form out of
    // _expression gives the same answer: a call cannot be the operator's left operand.
    assert_statement: $ => seq('assert', field('predicate', $._expression)),
    _assert_call: $ => prec.dynamic(1, seq(
      field('function', alias('assert', $.identifier)),
      field('arguments', alias($._assert_arguments, $.arguments)),
    )),
    _assert_arguments: $ => seq('(', commaSep($._expression), ')'),

    // `unfold f(args)` - unfold a spec function's definition here (ADR-0161)
    unfold_statement: $ => prec(1, seq('unfold', field('call', $._expression))),

    // `defer close(f)`, `defer { .. }` - runs when the block is left (ADR-0267)
    defer_statement: $ => prec(1, seq('defer', field('call', $._expression))),

    // ─── expressions ───────────────────────────────────────────────────────
    // `unfold` and `defer` are keywords only when a name follows them at a statement's start;
    // anywhere else they are ordinary names.
    _name: $ => choice(
      $.identifier,
      alias('unfold', $.identifier),
      alias('defer', $.identifier),
    ),

    // `_continuing_paren` and `_continuing_bracket` (src/scanner.c) are the bracket that continues
    // an expression or a type; the tree shows them as '(' and '['. A `(` or `[` that opens a line
    // starts a new expression, and so does a `(` after a gap behind a `)` (lexer.ax lex_punct);
    // those are the plain '(' and '['. The plain '(' and ')' are in `externals` too, so that the
    // scanner knows when the last token was a `)`. A bracket behind `return` is plain too: it opens the
    // value, so 'return' and '[' are external as well.

    _expression: $ => choice(
      $._name,
      $.scoped_identifier,
      $.integer,
      $.float,
      $.string,
      $.boolean,
      $.unary_expression,
      $.binary_expression,
      $.pipe_expression,
      $.call_expression,
      $.method_call_expression,
      $.field_expression,
      $.index_expression,
      $.unwrap_expression,
      $.cast_expression,
      $.if_expression,
      $.match_expression,
      $.with_expression,
      $.try_expression,
      $.lambda_expression,
      $.block,
      $.array_expression,
      $.comprehension_expression,
      $.dict_expression,
      $.tuple_expression,
      $.paren_expression,
      $.at_expression,
      $.break_expression,
      $.continue_expression,
      $.return_expression,
    ),

    scoped_identifier: $ => prec.left(seq(
      field('path', choice($._name, $.scoped_identifier)),
      '::',
      field('name', $.identifier),
    )),

    unary_expression: $ => choice(
      prec(PREC.neg, seq(field('operator', '-'), field('operand', $._expression))),
      prec(PREC.unary, seq(field('operator', choice('!', '~')), field('operand', $._expression))),
    ),

    binary_expression: $ => {
      const table = [
        [PREC.or, '||'],
        [PREC.and, '&&'],
        [PREC.cmp, choice('==', '!=', '<', '>', '<=', '>=')],
        [PREC.bitor, '|'],
        [PREC.bitxor, '^'],
        [PREC.bitand, '&'],
        [PREC.shift, choice('<<', '>>')],
        [PREC.add, choice('+', '-')],
        [PREC.mul, choice('*', '/', '%')],
      ];
      return choice(...table.map(([p, op]) => prec.left(p, seq(
        field('left', $._expression),
        field('operator', op),
        field('right', $._expression),
      ))));
    },

    // `x -> f(a)` is `f(x, a)` (ADR-0118) — parse-time sugar; here a plain
    // left-associative tier below `||`.
    pipe_expression: $ => prec.left(PREC.pipe, seq(
      field('subject', $._expression),
      '->',
      field('target', $._expression),
    )),

    // Any expression can head a call: `f(x)`, `mk(2)(40)`, `fs[0](1)`, `(r.f)(1)`
    // (parse_id_factor, parse_postfix_tail).
    call_expression: $ => prec(PREC.call, seq(
      field('function', $._expression),
      field('arguments', $.arguments),
    )),
    arguments: $ => seq(continuingParen($), commaSep(choice($.named_argument, $.struct_base, $._expression)), ')'),
    // `P(x: 5, ..p)` - the other fields come from p (ADR-0217)
    struct_base: $ => seq('..', field('value', $._expression)),
    // `P(x: 3, y: 4)` — named struct construction (ADR-0112); `f(1, y: 2)` - a named argument (ADR-0196)
    named_argument: $ => seq(
      field('name', $._name),
      ':',
      field('value', $._expression),
    ),

    // `recv.op(args)` — a DIRECTED perform against the capability `recv`.
    method_call_expression: $ => prec(PREC.call, seq(
      field('receiver', $._expression),
      '.',
      field('method', $.identifier),
      field('arguments', $.arguments),
    )),

    field_expression: $ => prec(PREC.postfix, seq(
      field('receiver', $._expression),
      '.',
      // `t.0` - positional tuple access (ADR-0149)
      field('field', choice($.identifier, $.integer)),
    )),

    // `e?` - the value of an Option/Result, or a perform of `opt_fail` (ADR-0197)
    unwrap_expression: $ => prec(PREC.postfix, seq(field('value', $._expression), '?')),

    // `e[i]` index, or an ADR-0128 slice: `e[a:b]` / `e[:b]` / `e[a:]` / `e[:]`.
    index_expression: $ => prec(PREC.postfix, seq(
      field('receiver', $._expression),
      continuingBracket($),
      choice(
        field('index', commaSep1($._expression)),            // with a comma only in `sizeof[Array[T, 3]]` (ADR-0241)
        seq(
          optional(field('start', $._expression)),
          ':',
          optional(field('end', $._expression)),
        ),
      ),
      ']',
    )),

    // `e as Type` — Schema-as-Cast
    cast_expression: $ => prec.left(PREC.cast, seq(
      field('value', $._expression),
      'as',
      field('type', $._type),
    )),

    // `if c { .. } [else { .. }]` and else-if chains (ADR-0105). The `else` is
    // OPTIONAL (artex-msvc.58): a bare `if` is legal in STATEMENT position, where
    // it is unit-valued; the front end refuses it only when used as a value, which
    // is a typing question this grammar does not answer. `prec.right` binds an
    // `else` to the nearest `if` (the dangling-else rule the parser already has).
    if_expression: $ => prec.right(seq(
      'if',
      field('condition', choice($._expression, $.let_condition)),
      field('consequence', $.block),
      optional(seq(
        'else',
        field('alternative', choice($.block, $.if_expression)),
      )),
    )),

    match_expression: $ => seq(
      'match',
      field('value', $._expression),
      '{', repeat(seq($.match_arm, optional(','))), '}',
    ),
    match_arm: $ => seq(
      field('pattern', $._pattern),
      optional($.guard),
      '=>',
      field('value', $._expression),
    ),
    guard: $ => seq('if', field('condition', $._expression)),

    _pattern: $ => choice(
      $.or_pattern,
      $.constructor_pattern,
      $.tuple_pattern,
      $.paren_pattern,
      seq(optional($._qualifier), $.identifier),
      $.integer,
      $.negative_pattern,
      $.float,
      $.string,
      $.boolean,
    ),
    // at the start of a line, `-1 =>` is the next arm and no subtraction (src/scanner.c)
    negative_pattern: $ => seq(choice('-', $._arm_minus), $.integer),
    or_pattern: $ => prec.left(seq($._pattern, '|', $._pattern)),
    constructor_pattern: $ => seq(
      optional($._qualifier),
      field('name', alias($.identifier, $.constructor_identifier)),
      '(', commaSep(choice($.field_pattern, $.rest_pattern, $._pattern)), ')',
    ),
    // in a struct's pattern: `x: 0`, and `..` for the fields not named (ADR-0217)
    field_pattern: $ => seq(field('name', $.identifier), ':', field('pattern', $._pattern)),
    rest_pattern: $ => '..',
    // `(a, b)` is a tuple pattern; `(p)` is grouping (parse_tup_pat)
    tuple_pattern: $ => seq(
      '(', $._pattern, repeat1(seq(',', $._pattern)), optional(','), ')',
    ),
    paren_pattern: $ => seq('(', $._pattern, optional(','), ')'),

    // `with H { .. }` / `with H(v) { .. }` / directed `with c = H { .. }`
    with_expression: $ => seq(
      'with',
      optional(seq(field('binding', $.identifier), '=')),
      optional($._qualifier), field('handler', alias($.identifier, $.type_identifier)),
      optional(field('arguments', $.arguments)),
      field('body', $.block),
    ),

    // `try { body } handle E(e) => h`
    try_expression: $ => seq(
      'try',
      field('body', $.block),
      'handle',
      field('effect', alias($.identifier, $.type_identifier)),
      '(', field('binding', $.identifier), optional(','), ')',
      '=>',
      field('handler', $._expression),
    ),

    // `fn(params) => body` — a lambda (closure at eval time)
    lambda_expression: $ => seq(
      'fn',
      field('parameters', $.parameters),
      '=>',
      field('body', $._expression),
    ),

    array_expression: $ => seq('[', commaSep($._expression), ']'),

    // `[e for x in xs if c]` (ADR-0228)
    comprehension_expression: $ => seq('[', field('element', $._expression), $.for_clause, repeat(choice($.for_clause, $.if_clause)), ']'),
    for_clause: $ => $._for_header,
    if_clause: $ => seq('if', field('condition', $._expression)),

    // `{"a": 1}` (ADR-0228): the keys are string literals
    dict_expression: $ => seq('{', $.dict_entry, repeat(seq(',', $.dict_entry)), optional(','), '}'),
    dict_entry: $ => seq(field('key', $.string), ':', field('value', $._expression)),

    paren_expression: $ => seq('(', $._expression, ')'),
    // two or more elements, optional trailing comma (parse_tuple, ADR-0149)
    tuple_expression: $ => seq(
      '(', $._expression, repeat1(seq(',', $._expression)), optional(','), ')',
    ),

    // `@name e` — an annotation macro (`@ocap { .. }`, `@inbounds { a + b }`)
    at_expression: $ => prec(PREC.unary, seq(
      '@',
      field('name', $.identifier),
      field('operand', $._expression),
    )),

    break_expression: $ => 'break',
    continue_expression: $ => 'continue',
    // `return v`, or a bare `return` (ADR-0200)
    return_expression: $ => prec.right(seq('return', optional(field('value', $._expression)))),

    // ─── literals ──────────────────────────────────────────────────────────
    boolean: $ => choice('true', 'false'),

    // decimal, lowercase `0x` hex and `0b` binary; a `_` separator needs a digit after it
    // (scan_numrun / scan_hexrun / scan_binrun, ADR-0107, ADR-0149)
    integer: $ => token(choice(
      /0x(_?[0-9a-fA-F])+/,
      /0b(_?[01])+/,
      /[0-9](_?[0-9])*/,
    )),
    // a `.` needs a digit on both sides to make a float (artex-qqb.1); so does an exponent: `1e-7`
    float: $ => token(/[0-9](_?[0-9])*(\.[0-9](_?[0-9])*([eE][+-]?[0-9]+)?|[eE][+-]?[0-9]+)/),

    // Cooked escapes are \" \\ \n \t \r \0 \xNN \u{..} \$ (lexer.ax); any other backslash pair
    // stays verbatim but still tokenizes as an escape node for coloring.
    // `${expr}` is live interpolation — full expressions, nested braces.
    string: $ => seq(
      '"',
      repeat(choice(
        $.string_content,
        $.escape_sequence,
        $.interpolation,
      )),
      '"',
    ),
    // prec 3: must out-rank the comment tokens (prec 1/2), or a `//` inside
    // a string literal lexes as a line comment running past the close quote.
    // The lone `$` stays at default precedence so the (longer) `${` opener
    // wins at equal precedence — lexical prec is compared before length.
    string_content: $ => choice(
      token.immediate(prec(3, /[^"\\$]+/)),
      token.immediate('$'),
    ),
    escape_sequence: $ => token.immediate(/\\(u\{[0-9a-fA-F]*\}|.|\r?\n)/),
    interpolation: $ => seq(
      token.immediate('${'),
      $._expression,
      '}',
    ),

    identifier: $ => /[A-Za-z_][A-Za-z0-9_]*/,

    // ─── comments (lexer.ax: `//` family + nestable `/* */`) ───────────────
    // `///` (but not `////`) is a load-bearing doc token (artex-0tb.14.8).
    // The block-comment token is NON-nesting here (a regex can't count); the
    // corpus uses no nested block comments — noted in README.md.
    doc_comment: $ => token(prec(2, /\/\/\/([^/\n][^\n]*)?/)),
    line_comment: $ => token(prec(1, /\/\/[^\n]*/)),
    // `/* .. */` nests (scan_block_comment). The content token takes everything that neither
    // opens nor closes a level, and out-ranks the `//` tokens so a URL inside stays text.
    block_comment: $ => seq('/*', $._block_comment_tail),
    _block_comment_tail: $ => seq(
      repeat(choice(
        token.immediate(prec(3, /([^*\/]|\/+[^*\/]|\*+[^*\/])+/)),
        alias($._nested_block_comment, $.block_comment),
      )),
      alias(token.immediate(prec(3, /\*+\//)), '*/'),
    ),
    _nested_block_comment: $ => seq(
      alias(token.immediate(prec(3, /\/+\*/)), '/*'),
      $._block_comment_tail,
    ),
  },
});

function continuingParen($) {
  return alias($._continuing_paren, '(');
}

function continuingBracket($) {
  return alias($._continuing_bracket, '[');
}

function commaSep(rule) {
  return optional(commaSep1(rule));
}

// one-or-more, comma-separated, optional trailing comma (ADR-0109)
function commaSep1(rule) {
  return seq(rule, repeat(seq(',', rule)), optional(','));
}
