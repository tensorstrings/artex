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
//   <  unary `- !` / `@ann`  <  `as` cast  <  postfix `.f` `.op()` `[i]`  <  call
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
  add: 5,
  mul: 6,
  unary: 7,
  cast: 8,
  postfix: 9,
  call: 10,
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

  rules: {
    // ─── module surface: declarations only (parse_defs) ────────────────────
    source_file: $ => repeat($._declaration),

    _declaration: $ => choice(
      $.use_declaration,
      $.function_definition,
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
    use_declaration: $ => seq('use', field('path', $.use_path)),
    use_path: $ => seq(
      $.identifier,
      repeat(seq('::', choice($.identifier, $.use_list))),
      optional(seq('as', field('alias', $.identifier))),
    ),
    use_list: $ => seq('{', commaSep($.identifier), '}'),

    // fn NAME [T: Bound, ..] ( params ) -> T <Row> where P performs .. defect .. { body }
    function_definition: $ => seq(
      optional($.visibility),
      'fn',
      field('name', $.identifier),
      optional(field('type_parameters', $.type_parameters)),
      field('parameters', $.parameters),
      optional(seq('->', field('return_type', $._type))),
      repeat($._signature_clause),
      field('body', $.block),
    ),

    _signature_clause: $ => choice(
      $.effect_row,
      $.where_clause,
      $.performs_clause,
      $.defect_clause,
    ),

    where_clause: $ => seq('where', field('predicate', $._expression)),

    // `performs op (where P), op` — an empty list declares a pure fn;
    // `performs <= op, ..` is a fn-typed param's strict row (ADR-0093).
    performs_clause: $ => prec.right(seq(
      'performs',
      optional('<='),
      optional(commaSep1(prec.right(seq($.identifier, optional($.where_clause))))),
    )),

    defect_clause: $ => seq('defect', optional('<='), field('value', $.integer)),

    // `-> T <Cost, CastFail>` (history/kernel-era effect row annotation)
    effect_row: $ => seq('<', commaSep1($._type), '>'),

    type_parameters: $ => seq('[', commaSep($.type_parameter), ']'),
    type_parameter: $ => seq(
      field('name', $.identifier),
      optional(seq(':', field('bound', $.identifier))),
    ),

    parameters: $ => seq('(', commaSep($.parameter), ')'),
    parameter: $ => seq(
      field('name', $.identifier),
      optional(seq(':', optional($.grade), field('type', $._type))),
      optional($.where_clause),
    ),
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
      $.generic_type,
      alias($.identifier, $.type_identifier),
    ),
    generic_type: $ => prec(1, seq(
      field('name', alias($.identifier, $.type_identifier)),
      '[',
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
    function_type: $ => prec.right(seq(
      '(', commaSep($._type), ')',
      '->', $._type,
      optional($.performs_clause),
    )),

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
    struct_declaration: $ => seq(
      optional($.visibility),
      'struct',
      field('name', alias($.identifier, $.type_identifier)),
      optional(field('type_parameters', $.type_parameters)),
      optional(seq('release', field('release', $.identifier))),
      '{', commaSep($.field_declaration), '}',
    ),
    field_declaration: $ => seq(
      field('name', $.identifier),
      ':',
      field('type', $._type),
    ),

    // ─── effects & handlers ────────────────────────────────────────────────
    // `strict effect E { .. }` (ADR-0126): the bare-op default flips to gr[1] inside.
    effect_declaration: $ => seq(
      optional($.visibility),
      optional('strict'),
      'effect',
      field('name', alias($.identifier, $.type_identifier)),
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

    // `handler H for E { .. }` / `handler H: E { .. }` — parse.ax skips the head
    // to the brace, so both spellings are surface (the `:` form is ADR-0134-era).
    handler_declaration: $ => seq(
      optional($.visibility),
      'handler',
      field('name', alias($.identifier, $.type_identifier)),
      choice('for', ':'),
      field('effect', alias($.identifier, $.type_identifier)),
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
      '{', repeat(choice($.law_declaration, seq($.operation_signature, optional(',')))), '}',
    ),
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
      field('name', alias($.identifier, $.type_identifier)),
      '[', field('carrier', $._type), ']',
      '{', repeat(seq($.instance_operation, optional(','))), '}',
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
      $.while_statement,
      $.for_statement,
      $._expression,
    ),

    let_statement: $ => seq(
      'let',
      choice(
        seq('aff', field('name', $.identifier)),
        field('name', choice($.identifier, alias('aff', $.identifier))),
      ),
      '=',
      field('value', $._expression),
    ),

    // `var x := e` — a rebindable local (ADR-0116)
    var_statement: $ => seq(
      'var',
      field('name', $.identifier),
      ':=',
      field('value', $._expression),
    ),

    // `x := e` — rebind an in-scope `var`
    rebind_statement: $ => seq(
      field('name', $.identifier),
      ':=',
      field('value', $._expression),
    ),

    while_statement: $ => seq(
      'while',
      field('condition', $._expression),
      optional(seq('where', field('invariant', $._expression))),
      field('body', $.block),
    ),

    // `for x in a..b` / `for x in a..=b` / `for x in xs` — ranges are
    // loop-header-only syntax (ADR-0116), so the bounds live right here.
    for_statement: $ => seq(
      'for',
      field('cursor', $.identifier),
      'in',
      field('iterable', $._expression),
      optional(seq(choice('..', '..='), field('high', $._expression))),
      field('body', $.block),
    ),

    // ─── expressions ───────────────────────────────────────────────────────
    _expression: $ => choice(
      $.identifier,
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
      $.cast_expression,
      $.if_expression,
      $.match_expression,
      $.with_expression,
      $.try_expression,
      $.lambda_expression,
      $.block,
      $.array_expression,
      $.paren_expression,
      $.at_expression,
      $.break_expression,
      $.continue_expression,
    ),

    scoped_identifier: $ => prec.left(seq(
      field('path', choice($.identifier, $.scoped_identifier)),
      '::',
      field('name', $.identifier),
    )),

    unary_expression: $ => prec(PREC.unary, seq(
      field('operator', choice('-', '!')),
      field('operand', $._expression),
    )),

    binary_expression: $ => {
      const table = [
        [PREC.or, '||'],
        [PREC.and, '&&'],
        [PREC.cmp, choice('==', '!=', '<', '>', '<=', '>=')],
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

    // Only a (possibly qualified) NAME can head a call (parse_id_factor).
    call_expression: $ => prec(PREC.call, seq(
      field('function', choice($.identifier, $.scoped_identifier)),
      field('arguments', $.arguments),
    )),
    arguments: $ => seq('(', commaSep(choice($.named_argument, $._expression)), ')'),
    // `P(x: 3, y: 4)` — named struct construction (ADR-0112)
    named_argument: $ => seq(
      field('name', $.identifier),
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
      field('field', $.identifier),
    )),

    // `e[i]` index, or an ADR-0128 slice: `e[a:b]` / `e[:b]` / `e[a:]` / `e[:]`.
    index_expression: $ => prec(PREC.postfix, seq(
      field('receiver', $._expression),
      '[',
      choice(
        field('index', $._expression),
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
      field('condition', $._expression),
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
      $.identifier,
      $.integer,
    ),
    or_pattern: $ => prec.left(seq($._pattern, '|', $._pattern)),
    constructor_pattern: $ => seq(
      field('name', alias($.identifier, $.constructor_identifier)),
      '(', commaSep($._pattern), ')',
    ),

    // `with H { .. }` / directed `with c = H { .. }`
    with_expression: $ => seq(
      'with',
      optional(seq(field('binding', $.identifier), '=')),
      field('handler', alias($.identifier, $.type_identifier)),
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

    paren_expression: $ => seq('(', $._expression, ')'),

    // `@name e` — an annotation macro (`@ocap { .. }`, `@inbounds { a + b }`)
    at_expression: $ => prec(PREC.unary, seq(
      '@',
      field('name', $.identifier),
      field('operand', $._expression),
    )),

    break_expression: $ => 'break',
    continue_expression: $ => 'continue',

    // ─── literals ──────────────────────────────────────────────────────────
    boolean: $ => choice('true', 'false'),

    // decimal + `_` separators (ADR-0107), and lowercase `0x` hex
    integer: $ => token(choice(
      /0x[0-9a-fA-F_]+/,
      /[0-9][0-9_]*/,
    )),
    // a `.` needs a digit on both sides to make a float (artex-qqb.1)
    float: $ => token(/[0-9][0-9_]*\.[0-9][0-9_]*/),

    // Cooked escapes are \" \\ \n \t \$ (lexer.ax); any other backslash pair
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
    escape_sequence: $ => token.immediate(/\\(.|\r?\n)/),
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
    block_comment: $ => token(/\/\*([^*]|\*+[^/*])*\*+\//),
  },
});

function commaSep(rule) {
  return optional(commaSep1(rule));
}

// one-or-more, comma-separated, optional trailing comma (ADR-0109)
function commaSep1(rule) {
  return seq(rule, repeat(seq(',', rule)), optional(','));
}
